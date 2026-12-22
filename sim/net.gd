class_name Net
extends RefCounted
## Rete elettrica: analisi nodale con fasori (parte reale/immaginaria), risolta in modo sparso
## per componenti connesse. Il nodo 0 ("PE") e' la terra di riferimento.

const GLEAK := 1e-8

var node_ix := {}
var node_names: Array[String] = []
var vr := PackedFloat64Array()
var vi := PackedFloat64Array()

var el_ix := {}
var el_names: Array[String] = []
var ea := PackedInt32Array()
var eb := PackedInt32Array()
var er := PackedFloat64Array()
var eon := PackedByteArray()
var esr := PackedFloat64Array()
var esi := PackedFloat64Array()
var is_src := PackedByteArray()

var topo_dirty := true
var comp_of := PackedInt32Array()
var comp_nodes: Array = []
var comp_els: Array = []
var comp_dirty := {}

func _init() -> void:
	node("PE")

func node(n: String) -> int:
	if node_ix.has(n):
		return node_ix[n]
	var i := node_names.size()
	node_ix[n] = i
	node_names.append(n)
	vr.append(0.0)
	vi.append(0.0)
	return i

func add(n: String, a: String, b: String, r: float, on := true) -> int:
	assert(not el_ix.has(n), "elemento duplicato " + n)
	var i := el_names.size()
	el_ix[n] = i
	el_names.append(n)
	ea.append(node(a))
	eb.append(node(b))
	er.append(r)
	eon.append(1 if on else 0)
	esr.append(0.0)
	esi.append(0.0)
	is_src.append(0)
	topo_dirty = true
	return i

## Sposta un capo dell'elemento su un altro nodo, per inserire un filo in serie.
func split(i: int, from: String, to: String) -> void:
	var a := node(from)
	var b := node(to)
	if ea[i] == a: ea[i] = b
	elif eb[i] == a: eb[i] = b
	else: assert(false, "%s non tocca %s" % [el_names[i], from])
	topo_dirty = true

## Ricollega un elemento dismesso fra altri due nodi, cosi' la rete non cresce a ogni ponticello.
func rewire(i: int, a: String, b: String) -> void:
	ea[i] = node(a)
	eb[i] = node(b)
	eon[i] = 1
	topo_dirty = true

## Generatore: alza il potenziale di b rispetto ad a.
func add_src(n: String, a: String, b: String, r: float, re: float, im := 0.0, on := true) -> int:
	var i := add(n, a, b, r, on)
	esr[i] = re
	esi[i] = im
	is_src[i] = 1
	return i

func set_on(i: int, on: bool) -> void:
	var v := 1 if on else 0
	if eon[i] != v:
		eon[i] = v
		topo_dirty = true

func set_r(i: int, r: float) -> void:
	if absf(er[i] - r) > 0.03 * er[i]:
		er[i] = r
		_touch(i)

func set_emf(i: int, re: float, im := 0.0) -> void:
	if absf(esr[i] - re) + absf(esi[i] - im) > 0.25:
		esr[i] = re
		esi[i] = im
		_touch(i)

func _touch(i: int) -> void:
	if eon[i] == 0 or topo_dirty:
		return
	var c := comp_of[ea[i]] if ea[i] != 0 else comp_of[eb[i]]
	if c >= 0:
		comp_dirty[c] = true

func _find(p: PackedInt32Array, x: int) -> int:
	while p[x] != x:
		p[x] = p[p[x]]
		x = p[x]
	return x

func _rebuild() -> void:
	var n := node_names.size()
	var p := PackedInt32Array()
	p.resize(n)
	for i in n:
		p[i] = i
	for e in ea.size():
		if eon[e] and ea[e] != 0 and eb[e] != 0:
			var x := _find(p, ea[e])
			var y := _find(p, eb[e])
			if x != y:
				p[x] = y
	comp_of.resize(n)
	comp_nodes.clear()
	comp_els.clear()
	comp_dirty.clear()
	var m := {}
	comp_of[0] = -1
	for i in range(1, n):
		var r := _find(p, i)
		if not m.has(r):
			m[r] = comp_nodes.size()
			comp_nodes.append([])
			comp_els.append([])
		comp_of[i] = m[r]
		comp_nodes[m[r]].append(i)
	for e in ea.size():
		if eon[e]:
			var k := ea[e] if ea[e] != 0 else eb[e]
			if k != 0:
				comp_els[comp_of[k]].append(e)
	topo_dirty = false

## Ritorna true se qualcosa e' stato ricalcolato.
func solve() -> bool:
	if topo_dirty:
		_rebuild()
		for c in comp_nodes.size():
			_solve_comp(c)
		return true
	if comp_dirty.is_empty():
		return false
	for c in comp_dirty:
		_solve_comp(c)
	comp_dirty.clear()
	return true

func _solve_comp(c: int) -> void:
	var nodes: Array = comp_nodes[c]
	var els: Array = comp_els[c]
	if els.is_empty():
		for k in nodes:
			vr[k] = 0.0
			vi[k] = 0.0
		return
	var adj := {}
	var leak := {}
	var rr := {}
	var ri := {}
	for k in nodes:
		adj[k] = {}
		leak[k] = GLEAK
		rr[k] = 0.0
		ri[k] = 0.0
	for e: int in els:
		var a := ea[e]
		var b := eb[e]
		if a == b:
			continue
		var g := 1.0 / er[e]
		if a != 0:
			if b != 0:
				adj[a][b] = adj[a].get(b, 0.0) + g
			else:
				leak[a] += g
			rr[a] -= g * esr[e]
			ri[a] -= g * esi[e]
		if b != 0:
			if a != 0:
				adj[b][a] = adj[b].get(a, 0.0) + g
			else:
				leak[b] += g
			rr[b] += g * esr[e]
			ri[b] += g * esi[e]
	# Eliminazione stella-poligono, prima i nodi con meno vicini (reti quasi ad albero).
	var order: Array[int] = []
	var todo := nodes.duplicate()
	while not todo.is_empty():
		var rest: Array = []
		var lim := 1 << 30
		for k: int in todo:
			lim = mini(lim, adj[k].size())
		for k: int in todo:
			var ak: Dictionary = adj[k]
			if ak.size() > maxi(lim, 1):
				rest.append(k)
				continue
			var d: float = leak[k]
			for j in ak:
				d += ak[j]
			var lk: float = leak[k] / d
			for i in ak:
				var gi: float = ak[i]
				var ai: Dictionary = adj[i]
				ai.erase(k)
				leak[i] += gi * lk
				rr[i] += gi / d * rr[k]
				ri[i] += gi / d * ri[k]
				for j in ak:
					if j != i:
						ai[j] = ai.get(j, 0.0) + gi * ak[j] / d
			order.append(k)
			leak[k] = d
		todo = rest
	for q in range(order.size() - 1, -1, -1):
		var k := order[q]
		var sr: float = rr[k]
		var si: float = ri[k]
		var ak: Dictionary = adj[k]
		for j in ak:
			sr += ak[j] * vr[j]
			si += ak[j] * vi[j]
		vr[k] = sr / leak[k]
		vi[k] = si / leak[k]

## Tensione (modulo) fra due nodi.
func volt(a: String, b := "PE") -> float:
	return volt_i(node_ix[a], node_ix[b])

func volt_i(a: int, b: int) -> float:
	var x := vr[a] - vr[b]
	var y := vi[a] - vi[b]
	return sqrt(x * x + y * y)

func el_volt(i: int) -> float:
	return volt_i(ea[i], eb[i])

func cur(i: int) -> float:
	if eon[i] == 0:
		return 0.0
	var x := vr[ea[i]] - vr[eb[i]] + esr[i]
	var y := vi[ea[i]] - vi[eb[i]] + esi[i]
	return sqrt(x * x + y * y) / er[i]

## Prova di continuita': c'e' un percorso di soli conduttori/contatti fra a e b?
func continuity(a: int, b: int) -> bool:
	if a == b:
		return true
	var seen := {a: true}
	var q := [a]
	while not q.is_empty():
		var x: int = q.pop_back()
		for e in ea.size():
			if eon[e] == 0 or er[e] > 5.0 or is_src[e]:
				continue
			var y := -1
			if ea[e] == x:
				y = eb[e]
			elif eb[e] == x:
				y = ea[e]
			if y >= 0 and not seen.has(y):
				if y == b:
					return true
				seen[y] = true
				q.append(y)
	return false
