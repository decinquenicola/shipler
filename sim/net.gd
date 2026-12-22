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

# Analisi della rete: si rifa' solo se cambiano i collegamenti, non quando un contatto si apre
# (un elemento aperto resta nella struttura con conduttanza zero).
var topo_dirty := true
var group_of := PackedInt32Array()    # nodo -> gruppo indipendente, -1 per la terra
var groups: Array[Group] = []
var dirty := {}                       # gruppi da ricalcolare
var inc: Array[PackedInt32Array] = [] # elementi attaccati a ogni nodo
var _loc := PackedInt32Array()        # nodo -> indice nel suo gruppo

class Group:
	var nodes := PackedInt32Array()
	var els := PackedInt32Array()
	var la := PackedInt32Array()      # capi locali di ogni elemento, -1 = terra
	var lb := PackedInt32Array()
	var slot := PackedInt32Array()    # posizione della conduttanza fra i due capi
	var order := PackedInt32Array()   # ordine di eliminazione
	var start := PackedInt32Array()   # order[q] ha i vicini start[q]..start[q + 1]
	var nb := PackedInt32Array()
	var sl := PackedInt32Array()
	var pair := PackedInt32Array()    # conduttanze aggiornate da ogni coppia di vicini
	var nslot := 0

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
		_touch(i)

func set_r(i: int, r: float) -> void:
	if absf(er[i] - r) > 0.03 * er[i]:
		er[i] = r
		if eon[i]: _touch(i)

func set_emf(i: int, re: float, im := 0.0) -> void:
	if absf(esr[i] - re) + absf(esi[i] - im) > 0.25:
		esr[i] = re
		esi[i] = im
		if eon[i]: _touch(i)

func _touch(i: int) -> void:
	if topo_dirty:
		return
	var g := group_of[ea[i]] if ea[i] != 0 else group_of[eb[i]]
	if g >= 0:
		dirty[g] = true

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
	inc.clear()
	inc.resize(n)
	for e in ea.size():
		inc[ea[e]].append(e)
		if eb[e] != ea[e]:
			inc[eb[e]].append(e)
		if ea[e] != 0 and eb[e] != 0:
			var x := _find(p, ea[e])
			var y := _find(p, eb[e])
			if x != y:
				p[x] = y
	group_of.resize(n)
	_loc.resize(n)
	groups.clear()
	dirty.clear()
	var m := {}
	group_of[0] = -1
	for i in range(1, n):
		var r := _find(p, i)
		if not m.has(r):
			m[r] = groups.size()
			groups.append(Group.new())
		var g: Group = groups[m[r]]
		group_of[i] = m[r]
		_loc[i] = g.nodes.size()
		g.nodes.append(i)
	for e in ea.size():
		var k := ea[e] if ea[e] != 0 else eb[e]
		if k != 0 and ea[e] != eb[e]:
			groups[group_of[k]].els.append(e)
	for i in groups.size():
		_analyse(groups[i])
		dirty[i] = true
	topo_dirty = false

## Decide l'ordine di eliminazione stella-poligono, prima i nodi con meno vicini (reti quasi ad albero).
func _analyse(g: Group) -> void:
	var n := g.nodes.size()
	var adj: Array[Dictionary] = []
	adj.resize(n)
	for k in n:
		adj[k] = {}
	for e in g.els:
		var a := _loc[ea[e]] if ea[e] != 0 else -1
		var b := _loc[eb[e]] if eb[e] != 0 else -1
		g.la.append(a)
		g.lb.append(b)
		var s := -1
		if a >= 0 and b >= 0:
			if adj[a].has(b):
				s = adj[a][b]
			else:
				s = g.nslot
				g.nslot += 1
				adj[a][b] = s
				adj[b][a] = s
		g.slot.append(s)
	var todo := range(n)
	while not todo.is_empty():
		var rest := []
		var lim := 1 << 30
		for k: int in todo:
			lim = mini(lim, adj[k].size())
		for k: int in todo:
			var ak := adj[k]
			if ak.size() > maxi(lim, 1):
				rest.append(k)
				continue
			g.order.append(k)
			g.start.append(g.nb.size())
			var v := ak.keys()
			for i in v.size():
				var x: int = v[i]
				g.nb.append(x)
				g.sl.append(ak[x])
				adj[x].erase(k)
				for j in range(i + 1, v.size()):
					var y: int = v[j]
					if not adj[x].has(y):
						adj[x][y] = g.nslot
						adj[y][x] = g.nslot
						g.nslot += 1
					g.pair.append(adj[x][y])
		todo = rest
	g.start.append(g.nb.size())

## Ritorna true se qualcosa e' stato ricalcolato.
func solve() -> bool:
	if topo_dirty:
		_rebuild()
	if dirty.is_empty():
		return false
	for i in dirty:
		_solve_group(groups[i])
	dirty.clear()
	return true

func _solve_group(g: Group) -> void:
	var n := g.nodes.size()
	var c := PackedFloat64Array()
	c.resize(g.nslot)
	var leak := PackedFloat64Array()
	leak.resize(n)
	leak.fill(GLEAK)
	var rr := PackedFloat64Array()
	rr.resize(n)
	var ri := PackedFloat64Array()
	ri.resize(n)
	for q in g.els.size():
		var e := g.els[q]
		if eon[e] == 0:
			continue
		var a := g.la[q]
		var b := g.lb[q]
		var y := 1.0 / er[e]
		if a < 0:
			leak[b] += y
		elif b < 0:
			leak[a] += y
		else:
			c[g.slot[q]] += y
		if is_src[e]:
			if a >= 0:
				rr[a] -= y * esr[e]
				ri[a] -= y * esi[e]
			if b >= 0:
				rr[b] += y * esr[e]
				ri[b] += y * esi[e]
	var order := g.order
	var start := g.start
	var nb := g.nb
	var sl := g.sl
	var pair := g.pair
	var p := 0
	for q in n:
		var k := order[q]
		var t0 := start[q]
		var t1 := start[q + 1]
		var d := leak[k]
		for t in range(t0, t1):
			d += c[sl[t]]
		var lk := leak[k] / d
		var ar := rr[k] / d
		var ai := ri[k] / d
		for t in range(t0, t1):
			var gi := c[sl[t]]
			if gi == 0.0:
				p += t1 - t - 1
				continue
			var i := nb[t]
			leak[i] += gi * lk
			rr[i] += gi * ar
			ri[i] += gi * ai
			var gd := gi / d
			for u in range(t + 1, t1):
				c[pair[p]] += gd * c[sl[u]]
				p += 1
		leak[k] = d
	var nodes := g.nodes
	for q in range(n - 1, -1, -1):
		var k := order[q]
		var sr := rr[k]
		var si := ri[k]
		for t in range(start[q], start[q + 1]):
			var gi := c[sl[t]]
			if gi != 0.0:
				var j := nodes[nb[t]]
				sr += gi * vr[j]
				si += gi * vi[j]
		vr[nodes[k]] = sr / leak[k]
		vi[nodes[k]] = si / leak[k]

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
	if topo_dirty:
		_rebuild()
	var seen := {a: true}
	var q := [a]
	while not q.is_empty():
		var x: int = q.pop_back()
		for e in inc[x]:
			if eon[e] == 0 or er[e] > 5.0 or is_src[e]:
				continue
			var y := eb[e] if ea[e] == x else ea[e]
			if not seen.has(y):
				if y == b:
					return true
				seen[y] = true
				q.append(y)
	return false
