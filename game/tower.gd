class_name Tower
extends World
## Il grattacielo: 51 fermate, vano panoramico in facciata, sala macchina sul tetto.
## Solo i 5 piani attorno a chi guarda esistono in dettaglio (gli "Slot"): seguono il giocatore
## su e giu' e vengono ricollegati ai componenti del piano giusto. Gli altri sono istanze leggere.

const SAMPLE := 7                 # piano con cui si costruisce uno slot prima di assegnarlo
const SLOTS := 5
const ROOF_Y := 178.5
const MR_Y := 180.5
const LEAF := 0.55                # corsa delle ante
const AMBERC := Color(1.6, 0.35, 0.08)
const ACCENTS := [Color(0.16, 0.30, 0.42), Color(0.45, 0.20, 0.10), Color(0.13, 0.34, 0.24), Color(0.42, 0.33, 0.12), Color(0.30, 0.17, 0.36)]

class Slot:
	var f := -1
	var root: Node3D
	var areas: Array = []         # [Area3D, mesh, id con {f} e {g}, livello di selezione]
	var names := {}               # nome con {f} -> nodo
	var wires := {}               # id con {f} -> [intero, tagliato, scollegato]
	var glass: Array = []         # collisioni del vetro del vano
	var shards: MeshInstance3D
	var leaves: Array = []        # collisioni delle ante
	var typ: Array = []           # finiture: [mesh del piano tipo, mesh dell'atrio]
	var typ_body: Array = []
	var va: Array = []            # allestimenti: [mesh, corpo]
	var accent: StandardMaterial3D
	var hall: StandardMaterial3D
	var lamp: StandardMaterial3D
	var l_shaft: OmniLight3D
	var l_stair: Array = []
	var l_fill: Array = []
	var signs: Array = []

var slots: Array[Slot] = []
var lod_off := {}                 # "modulo:piano" nascosto
var lod := {}                     # nome del modulo -> MultiMesh
var city: City
var sky_mat: ShaderMaterial
var mr_parts: Array = []          # tutto cio' che il decollo spazza via
var mr_bodies: Array = []
var ruins: Node3D
var debris: Array = []
var cg_shards: Array = []
var car_glass: Array = []
var comp_ropes: Array = []
var comp_arcs: Array = []
var hall_pool: Array = []
var pit_light: OmniLight3D
var pit_lamp_g := 0.0
var _eye := Vector3(0, 1.7, 0)
var _from_out := false
var _wrecked := false
var glass_break: Callable        # effetto sonoro e visivo, collegato dal gioco

func _init() -> void:
	mr = Vector3(0, MR_Y, 0)
	panel_pos = Vector3(2.79, MR_Y, 1.6)
	panel_rot = -PI / 2
	car_x = 1.03
	car_z = Vector2(-0.98, 0.975)
	car_h = 2.25
	door_w = 0.80
	head_y = 180.2
	cab_z = 0.75
	vol_fog = false
	cam_far = 9000.0
	lcov_org = Vector3(0.92, 1.10, 1.314)
	ccov_org = Vector3(0.996, 1.30, 0.58)
	ccov_piv = 0.1675
	bolt_y = 0.423
	door_ang = {"N_entrydoor": -1.55, "N_mrdoor": 1.56}
	spawn = Vector3(8.0, 0.05, -15.0)
	spawn_yaw = 2.62

func g_id(t: String, f: int) -> String:
	return t.replace("{f}", str(f)).replace("{g}", str(f + 1))

func t_id(s: String) -> String:
	return s.replace(str(SAMPLE + 1), "{g}").replace(str(SAMPLE), "{f}")

# ------------------------------------------------------------------ edificio

func _solid(parent: Node3D, mi: MeshInstance3D, body: StaticBody3D) -> void:
	var c := CollisionShape3D.new()
	c.shape = trishape(mi.mesh)
	c.position = mi.position
	body.add_child(c)

func _shell(mi: MeshInstance3D) -> void:
	mi.layers = V_SHELL
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if String(mi.name).contains("glass"):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _building() -> void:
	var pr := _load("props")
	var ar := _load("t_arredi")
	for c in ar.get_children():
		c.owner = null
		ar.remove_child(c)
		pr.add_child(c)
	ar.free()
	for c in pr.get_children():
		if c is MeshInstance3D:
			named["prop_" + String(c.name)] = c
	Mats.dress(pr, false)
	named["props"] = pr
	var r := _load("t_cima")
	add_child(r)
	Mats.dress(r, true)
	var body := _static_body(self, "Edificio")
	var mrb := _static_body(self, "Attico")
	mr_bodies.append(mrb)
	for mi: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		_shell(mi)
		if n.begins_with("N_"):
			named[n] = mi
			_swing_door(n, mi)
			if n == "N_mrdoor":
				mr_parts.append(mi)
			continue
		var top_ := n.contains("MR_") or n in ["NC_topframe", "glass_top", "topfront"]
		if top_:
			mr_parts.append(mi)
		if not n.begins_with("NC_") and n != "mrstair":      # sulla scaletta si cammina su una rampa
			_solid(self, mi, mrb if top_ else body)
		if n.begins_with("COL_"):
			mi.queue_free()
	# terreno senza fine: chi cade dal tetto atterra
	var gb := _static_body(self, "Terreno")
	add_box(gb, Vector3(-9000, -3.4, -9000), Vector3(9000, -0.36, -1.9))
	add_box(gb, Vector3(-9000, -3.4, 1.35), Vector3(9000, -0.36, 9000))
	add_box(gb, Vector3(-9000, -3.4, -1.9), Vector3(-2.1, -0.36, 1.35))
	add_box(gb, Vector3(1.8, -3.4, -1.9), Vector3(9000, -0.36, 1.35))
	var solo := _static_body(self, "SoloGiocatore")
	solo.collision_layer = L_BODY
	mr_bodies.append(solo)
	add_box(solo, mr + Vector3(-1.85, 0, -0.42), mr + Vector3(0.40, 1.5, 1.45))
	add_box(solo, mr + Vector3(1.17, 0, -0.62), mr + Vector3(1.40, 0.6, -0.18))
	var pb := _static_body(self, "Quadro")
	mr_bodies.append(pb)
	pb.position = panel_pos
	pb.rotation.y = panel_rot
	add_box(pb, Vector3(-0.56, 0, 0), Vector3(0.56, 1.95, 0.02))
	add_box(pb, Vector3(-0.56, 0, 0), Vector3(-0.54, 1.95, 0.32))
	add_box(pb, Vector3(0.54, 0, 0), Vector3(0.56, 1.95, 0.32))
	add_box(pb, Vector3(-0.56, 0, 0), Vector3(0.56, 0.1, 0.32))
	city = City.new()
	add_child(city)
	city.build(named)
	_modules()
	for f in fy.size():
		var h := Part.new()
		h.id = "HL%d" % f
		h.kind = "hswitch"
		h.name = "Interruttore luci piano " + sim.pl.names[f]
		h.desc = "Accende e spegne le luci del piano. Non dipende dal quadro ascensore."
		extra[h.id] = h
	var g := Part.new()
	g.id = "GOTO"
	g.kind = "goto"
	g.name = "Vai al piano…"
	g.desc = "Per spostarsi subito fra i piani senza fare le scale a piedi."
	extra.GOTO = g
	_ruins()

## Moduli esterni ripetuti per tutti i piani.
func _modules() -> void:
	var r := _load("t_esterno")
	for mi: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		var tr: Array[Transform3D] = []
		for f in fy.size():
			tr.append(Transform3D(Basis.IDENTITY, Vector3(0, fy[f], 0)))
		var mesh := City.dressed(mi)
		if mi.name == "X_glass":
			var fm := ShaderMaterial.new()
			fm.shader = load("res://game/facade.gdshader")
			mesh.surface_set_material(0, fm)
		var n := city.scatter(mesh, tr, [])
		n.custom_aabb = AABB(Vector3(-15, -1, -2), Vector3(30, 182, 26))
		if String(mi.name).contains("glass"):
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lod[String(mi.name)] = n.multimesh
	r.free()

func _lod(f: int, covered: bool) -> void:
	for n in ["X_glass", "X_front", "X_sglass"]:
		var on := not covered
		if n == "X_glass" and _from_out and f > 0:   # da fuori i vetri sono specchi, da dentro trasparenti
			on = true
		if n == "X_sglass" and sim.P("VG%d" % f).has("broken"):
			on = false
		lod_off["%s:%d" % [n, f]] = not on
		lod[n].set_instance_transform(f, Transform3D(Basis.IDENTITY if on else Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, fy[f], 0)))

# ------------------------------------------------------------------ slot: un piano in dettaglio

func _make_slot() -> Slot:
	var s := Slot.new()
	var had := {}
	for k in named: had[k] = true
	var had_w := {}
	for k in wires: had_w[k] = true
	var r := Node3D.new()
	add_child(r)
	s.root = r
	s.accent = Mats.get_mat("accent", true).duplicate()
	s.hall = Mats.get_mat("lamp_hall").duplicate()
	s.lamp = Mats.get_mat("lamp_shaft").duplicate()
	# struttura
	var b := _load("t_piano")
	r.add_child(b)
	Mats.dress(b, true)
	var body := _static_body(r)
	var tb := [_static_body(r), _static_body(r)]
	s.typ = [[], []]
	s.typ_body = tb
	var vb := {}
	for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		_shell(mi)
		_lampmat(mi, "lamp_hall", s.hall)
		_lampmat(mi, "accent", s.accent)
		var v := n.find("_V")
		if v >= 0:      # NC_VA_..., COL_VB_...
			var k := n.substr(v + 2, 1)
			if not vb.has(k):
				vb[k] = [[], _static_body(r)]
			if n.begins_with("COL_"):
				_solid(r, mi, vb[k][1])
				mi.queue_free()
			else:
				vb[k][0].append(mi)
			continue
		if n[0] in ["T", "L"] and n[1] == "_":
			var q := 0 if n[0] == "T" else 1
			s.typ[q].append(mi)
			if not n.ends_with("rail"): _solid(r, mi, tb[q])
			continue
		if not n.begins_with("NC_"):
			_solid(r, mi, body)
		if n.begins_with("COL_"):
			mi.queue_free()
	s.va = [vb.A, vb.B, vb.C, vb.L]
	# porte di piano, serrature, bottoniera, scatola di derivazione
	var d := _load("t_porte")
	r.add_child(d)
	Mats.dress(d, false)
	d.find_child("P__SLAMP#", true, false).name = "P__SLAMP%d" % (SAMPLE + 1)
	register(d, SAMPLE)
	for n in ["P__BU%d", "P__BD%d"]:
		_reparent(named[n % SAMPLE], named["P__LCOV%d" % SAMPLE])
	for mi: MeshInstance3D in nodes["SLAMP%d" % (SAMPLE + 1)]:
		_lampmat(mi, "lamp_shaft", s.lamp)
	var vg: MeshInstance3D = named["P__VG%d" % SAMPLE]
	vg.layers = V_SHELL
	vg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.shards = _shards([[Vector3(-1.85, 0.08, -1.60), Vector3(1.55, 0.08, -1.60), 3.32], [Vector3(-1.80, 0.08, -1.60), Vector3(-1.80, 0.08, 1.05), 3.32], [Vector3(1.50, 0.08, -1.60), Vector3(1.50, 0.08, 1.05), 3.32]])
	r.add_child(s.shards)
	var gb := _static_body(r)
	s.glass = [add_box(gb, Vector3(-1.95, 0, -1.72), Vector3(1.65, 3.5, -1.60)), add_box(gb, Vector3(-1.95, 0, -1.72), Vector3(-1.80, 3.5, 1.2)), add_box(gb, Vector3(1.50, 0, -1.72), Vector3(1.65, 3.5, 1.2))]
	var lb := AnimatableBody3D.new()
	lb.sync_to_physics = false
	lb.collision_layer = L_WORLD
	lb.collision_mask = 0
	r.add_child(lb)
	s.leaves = [add_box(lb, Vector3(-0.57, 0, 1.035), Vector3(0, 2.3, 1.08)), add_box(lb, Vector3(0, 0, 1.035), Vector3(0.57, 2.3, 1.08))]
	add_box(lb, Vector3(-1.2, -0.035, 1.012), Vector3(1.2, 0, 1.33))
	_floor_strips(SAMPLE)
	# interruttore, estintore, cartelli
	var sw := _put("wall_switch", Vector3(1.43, 1.1, 1.306), -PI / 2, r)
	sw.layers = V_DOOR
	pick(sw, extra["HL%d" % SAMPLE])
	_put("extinguisher", Vector3(2.55, 0.75, 6.86), PI, r).layers = V_DOOR
	var pl := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.62, 0.40, 0.012)
	pl.mesh = bm
	pl.material_override = Mats.color(Color(0.05, 0.16, 0.30), 0.35)
	pl.position = Vector3(-0.52, 1.52, 6.968)
	pl.layers = V_DOOR
	r.add_child(pl)
	pick(pl, extra.GOTO)
	text(pl, "Vai al piano…", Vector3(0, 0.075, -0.0072), 0.058, Color(1, 1, 1), false, Vector3(0, PI, 0))
	text(pl, "Clicca e scegli la fermata", Vector3(0, -0.075, -0.0072), 0.026, Color(0.85, 0.9, 1.0), false, Vector3(0, PI, 0))
	s.signs = [text(r, "", Vector3(-1.575, 1.70, 1.3035), 0.32, Color(0.92, 0.92, 0.90)), text(r, "", Vector3(-1.575, 1.42, 1.3035), 0.040, Color(0.92, 0.92, 0.90)),
		text(r, "", Vector3(-0.52, 2.10, 6.974), 0.42, Color(0.95, 0.95, 0.93), false, Vector3(0, PI, 0)),
		text(r, "", Vector3(0, 2.56, 1.3315), 0.052, AMBERC, true), text(named["P__LCOV%d" % SAMPLE], "", Vector3(0, 0.085, 0.0062), 0.022, AMBERC, true),
		text(r, "", Vector3(0, 0.9, 12.09), 0.5, Color(0.25, 0.30, 0.36), false, Vector3(0, PI, 0))]
	s.signs[5].position = Vector3(-1.675, 1.75 + 1.7, 12.49)
	text(r, "Shipler", Vector3(0.42, 2.35, 1.3315), 0.024, Color(0.10, 0.10, 0.11))
	for k in ["BU", "BD"]:
		text(named["P__%s%d" % [k, SAMPLE]], "▲" if k == "BU" else "▼", Vector3(0, 0, 0.0085), 0.015, Color(0.03, 0.03, 0.03))
	# luci
	s.l_shaft = _omni(r, Vector3(1.05, 2.92, 0.86), Mats.EMIT.lamp_shaft, 0.0, 5.0, 0.05, V_SHELL | V_DOOR | V_LIFT)
	s.l_stair = [_omni(r, Vector3(-1.67, 3.02, 7.75), Mats.EMIT.lamp_hall, 1.3, 6.0, 0.1), _omni(r, Vector3(-1.67, 1.40, 11.8), Mats.EMIT.lamp_hall, 1.3, 6.0, 0.1)]
	for q: Vector2 in [Vector2(0, 4.2), Vector2(-9, 11), Vector2(9, 11), Vector2(0, 18)]:
		s.l_fill.append(_fill(r, Vector3(q.x, 1.1, q.y), Color(1.0, 0.95, 0.88), 11.0, V_SHELL | V_DOOR))
	_occ_in(r, Vector3(0, -0.15, 12.3), Vector3(27.6, 0.14, 21.6))
	_occ_in(r, Vector3(0, 1.45, 9.85), Vector3(5.9, 2.9, 5.5) * Vector3(0.0, 1, 1) + Vector3(0.1, 0, 0))
	# si stacca dal piano campione: da qui in poi tutto passa per i modelli di nome
	for a: Area3D in r.find_children("*", "Area3D", true, false):
		var p: Part = a.get_meta("part")
		s.areas.append([a, a.get_meta("mesh"), t_id(p.id) if p.id != "GOTO" else "GOTO", a.collision_layer])
		nodes.erase(p.id)
	for k in named.keys():
		if not had.has(k):
			s.names[t_id(k)] = named[k]
			named.erase(k)
	for k in wires.keys():
		if not had_w.has(k):
			s.wires[t_id(k)] = wires[k]
			wires.erase(k)
	return s

func _occ_in(parent: Node3D, c: Vector3, sz: Vector3) -> void:
	var o := OccluderInstance3D.new()
	var b := BoxOccluder3D.new()
	b.size = sz
	o.occluder = b
	o.position = c
	parent.add_child(o)

func _part_at(t: String, f: int) -> Part:
	if t == "GOTO":
		return extra.GOTO
	if t == "X:KV{g}" and f == top:
		return term_part("K12")
	var id := g_id(t, f)
	if id.begins_with("X:"):
		return term_part(id.substr(2))
	if id.begins_with("HL"):
		return extra[id]
	if (t == "BU{f}" and f == top) or (t == "BD{f}" and f == 0):   # agli estremi c'e' un solo pulsante
		return null
	return sim.P(id)

func _detach(s: Slot) -> void:
	for a: Array in s.areas:
		var p: Part = a[0].get_meta("part")
		if p == hover_part:
			set_hover(null)
		if nodes.has(p.id):
			nodes[p.id].erase(a[1])
			if nodes[p.id].is_empty():
				nodes.erase(p.id)
	for t in s.names: named.erase(g_id(t, s.f))
	for t in s.wires: wires.erase(g_id(t, s.f))
	_lod(s.f, false)

func _assign(s: Slot, f: int) -> void:
	if s.f >= 0:
		_detach(s)
	s.f = f
	s.root.position.y = fy[f]
	var todo := {}
	for a: Array in s.areas:
		var p := _part_at(a[2], f)
		a[0].collision_layer = a[3] if p else 0
		a[1].visible = p != null
		if p == null:
			continue
		a[0].set_meta("part", p)
		nodes.get_or_add(p.id, []).append(a[1])
		todo[p.id] = p
		_st.erase("b" + p.id)
	for t in s.names: named[g_id(t, f)] = s.names[t]
	for t in s.wires: wires[g_id(t, f)] = s.wires[t]
	var lobby := f == 0
	for q in 2:
		for mi in s.typ[q]: mi.visible = (q == 1) == lobby
		s.typ_body[q].collision_layer = L_WORLD if (q == 1) == lobby else 0
	var v: int = 3 if lobby else [0, 2, 0, 1, 2, 0, 2][f % 7]
	for q in 4:
		for mi in s.va[q][0]: mi.visible = q == v
		s.va[q][1].collision_layer = L_WORLD if q == v else 0
	s.accent.albedo_color = ACCENTS[(f / 10) % ACCENTS.size()]
	s.signs[0].text = sim.pl.names[f]
	s.signs[1].text = "PIANO TERRA" if lobby else "PIANO %d" % f
	s.signs[2].text = sim.pl.names[f]
	s.signs[5].text = "%s–%s" % [sim.pl.names[f], sim.pl.names[f + 1] if f < top else "tetto"]
	for id in todo:
		if todo[id].kind not in ["goto", "hswitch", "term"]:
			refresh(todo[id])
	_leaves(s)
	_lod(f, true)
	s.root.reset_physics_interpolation()
	streamed.emit()

signal streamed

func _leaves(s: Slot) -> void:
	var d := sim.lp[s.f] * LEAF
	s.names["P__LDOOR{f}___L"].position.x = -d
	s.names["P__LDOOR{f}___R"].position.x = d
	s.leaves[0].position.x = -0.285 - d
	s.leaves[1].position.x = 0.285 + d

## Tiene in dettaglio i piani attorno all'occhio.
func stream(eye: Vector3, now := false) -> void:
	_eye = eye
	var o := outside(eye)
	if o != _from_out:
		_from_out = o
		for s in slots:
			if s.f >= 0: _lod(s.f, true)
	var e := clampi(floori((eye.y - 0.1) / sim.pl.pitch), 0, top)
	var lo := clampi(e - SLOTS / 2, 0, top - SLOTS + 1)
	var left := SLOTS if now else 1
	for d in SLOTS:
		var f := e + ((d + 1) / 2) * (1 if d % 2 else -1)      # prima il piu' vicino
		if f < lo: f += SLOTS
		elif f >= lo + SLOTS: f -= SLOTS
		if slot_at(f) != null:
			continue
		for s in slots:
			if s.f < lo or s.f >= lo + SLOTS:
				_assign(s, f)
				left -= 1
				break
		if left <= 0:
			return

func slot_at(f: int) -> Slot:
	for s in slots:
		if s.f == f:
			return s
	return null

## Schegge rimaste nel telaio: una corona di triangoli lungo il bordo di ogni lastra.
func _shards(panes: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 9
	for q: Array in panes:
		var u: Vector3 = q[1] - q[0]
		var w := u.length()
		u /= w
		var h: float = q[2]
		var n := u.cross(Vector3.UP)
		for side: Array in [[q[0], u, Vector3.UP, w], [q[0] + Vector3.UP * h, u, Vector3.DOWN, w], [q[0], Vector3.UP, u, h], [q[1], Vector3.UP, -u, h]]:
			var x := 0.0
			while x < side[3]:
				var l := rnd.randf_range(0.06, 0.30)
				var x1 := minf(x + l, side[3])
				st.set_normal(n)
				st.add_vertex(side[0] + side[1] * x)
				st.set_normal(n)
				st.add_vertex(side[0] + side[1] * x1)
				st.set_normal(n)
				st.add_vertex(side[0] + side[1] * (x + l * rnd.randf()) + side[2] * rnd.randf_range(0.04, 0.34) * (2.0 if rnd.randf() < 0.12 else 1.0))
				x = x1
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := Mats.get_mat("glass").duplicate() as StandardMaterial3D
	mat.albedo_color = Color(0.82, 0.92, 0.92, 0.32)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	m.visible = false
	return m

# ------------------------------------------------------------------ vano, cabina, porte, macchina

func _shaft() -> void:
	var r := _load("t_vano")
	add_child(r)
	Mats.dress(r, false)
	register(r)
	cw = Node3D.new()
	add_child(cw)
	(named["P__CWT"] as Node3D).reparent(cw, false)
	var blk: MeshInstance3D = named["cw_block"]
	for i in 40:
		var b: MeshInstance3D = blk if i == 0 else blk.duplicate()
		if i == 0: b.reparent(cw, false)
		else: cw.add_child(b)
		b.position = Vector3(-1.52, -0.21 + i * 0.0795, 0.10)
		cw_blocks.append(b)
	var cb := AnimatableBody3D.new()
	cb.sync_to_physics = false
	cb.collision_layer = L_BODY
	cb.collision_mask = 0
	cw.add_child(cb)
	add_box(cb, Vector3(-1.60, -0.40, -0.63), Vector3(-1.44, 3.2, 0.83))
	_extra("LADDER", "ladder", "Scaletta di fossa", "Per scendere in fossa e risalire.", named["ladder"])

func _car() -> void:
	car = _load("t_cabina")
	add_child(car)
	Mats.dress(car, false)
	register(car)
	for i in 3:
		(named["P__CG%d" % i] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in fy.size():
		_reparent(named["P__C%d" % i], named["P__CCOV"])
	for n in ["P__CDO", "P__CDC", "P__CAL"]:
		_reparent(named[n], named["P__CCOV"])
	# il corpo solido resta sempre dritto nel riferimento del vano: in volo si inclina solo cio' che si vede
	car_body = StaticBody3D.new()
	car_body.collision_layer = L_WORLD
	car_body.collision_mask = 0
	add_child(car_body)
	var b := car_body
	add_box(b, Vector3(-1.05, -0.32, -1.0), Vector3(1.05, 0, 0.985))
	car_glass = [add_box(b, Vector3(-1.05, 0, -1.0), Vector3(1.05, 2.4, -0.95)), add_box(b, Vector3(-1.05, 0, -1.0), Vector3(-1.0, 2.4, 0.34)), add_box(b, Vector3(1.0, 0, -1.0), Vector3(1.05, 2.4, 0.34))]
	add_box(b, Vector3(-1.05, 0, 0.34), Vector3(-1.0, 2.4, 0.90))
	add_box(b, Vector3(1.0, 0, 0.34), Vector3(1.05, 2.4, 0.90))
	for s: float in [-1.0, 1.0]:
		add_box(b, Vector3(s * 0.55, 0, 0.86), Vector3(s * 1.05, 2.4, 0.90))
	add_box(b, Vector3(-1.05, 2.2, 0.86), Vector3(1.05, 2.6, 0.95))
	add_box(b, Vector3(-1.05, 2.4, -0.42), Vector3(1.05, 2.445, 0.90))
	add_box(b, Vector3(-0.42, 2.4, -1.0), Vector3(1.05, 2.445, -0.42))
	add_box(b, Vector3(-1.05, 2.4, -1.0), Vector3(-0.90, 2.445, -0.42))
	add_box(b, Vector3(-0.90, 2.4, -1.0), Vector3(-0.42, 2.445, -0.90))
	car_shapes.hatch = add_box(b, Vector3(-0.90, 2.4, -0.90), Vector3(-0.42, 2.445, -0.42))
	car_shapes.dl = add_box(b, Vector3(-0.57, 0, 0.915), Vector3(0, 2.3, 0.95))
	car_shapes.dr = add_box(b, Vector3(0, 0, 0.915), Vector3(0.57, 2.3, 0.95))
	for mi: MeshInstance3D in car.find_children("S_*", "MeshInstance3D", true, false):
		pick(mi, sim.P("CAR"))
	pick(named["handrail"], sim.P("CAR"))
	for q: Array in [[Vector3(-0.98, 0.14, -0.97), Vector3(0.98, 0.14, -0.97), 2.14], [Vector3(-1.02, 0.14, -0.93), Vector3(-1.02, 0.14, 0.28), 2.14], [Vector3(1.02, 0.14, -0.93), Vector3(1.02, 0.14, 0.28), 2.14]]:
		var m := _shards([q])
		m.layers = V_LIFT
		car.add_child(m)
		cg_shards.append(m)
	# zavorra
	var pal := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.10, 0.018, 0.42)
	pal.mesh = bm
	pal.material_override = Mats.get_mat("plate")
	pal.position = Vector3(0.40, 0.009, -0.72)
	car.add_child(pal)
	pick(pal, sim.P("LOAD"))
	for i in 20:
		var w := _put("weight", Vector3(0.76 - 0.36 * (i % 3), 0.018 + 0.205 * (i / 6), -0.82 + 0.195 * ((i / 3) % 2)), 0.0, car)
		pick(w, sim.P("LOAD"))
		weights.append(w)

func _doors() -> void:
	for i in SLOTS:
		slots.append(_make_slot())

func _machine() -> void:
	var r := _load("t_macchina")
	r.position = mr
	add_child(r)
	Mats.dress(r, false)
	register(r)
	mr_parts.append(r)

func _panel() -> void:
	super()
	mr_parts.append((named["mk_strip0"] as Node3D).get_parent())

func _wiring() -> void:
	_panel_strips()
	_car_strips(Vector3(1.0645, 0.82, 0.58))
	_panel_leads((named["mk_strip0"] as Node3D).get_parent())
	var pr := (named["mk_strip0"] as Node3D).get_parent() as Node3D
	var m := (named["frame"] as Node3D).get_parent() as Node3D
	var grey := Color(0.8, 0.8, 0.78)
	for i in 3:
		add_wire("W_M%d" % (i + 1), m, curve(Vector3(0.10, 1.44 - 0.03 * i, 0.90 + 0.08 * i), Vector3(0.25, 0.04, 0), Vector3(0.74 + 0.02 * i, 0.02, 0.95 + 0.03 * i), Vector3(0, 0.55, 0), 18), 0.0070)
	add_wire("W_TH", m, curve(Vector3(0.005, 1.585, 0.88), Vector3(0.18, 0.05, 0), Vector3(0.71, 0.02, 1.14), Vector3(0, 0.6, 0), 16), 0.0026, grey)
	add_wire("W_BR", m, curve(Vector3(-0.14, 1.55, 0.53), Vector3(0.22, 0.05, 0), Vector3(0.74, 0.02, 0.55), Vector3(0, 0.6, 0), 18), 0.0040, Color(0.05, 0.05, 0.05))
	add_wire("W_KB", m, curve(Vector3(-0.115, 1.51, 0.55), Vector3(0.18, 0.02, 0.02), Vector3(0.77, 0.02, 0.62), Vector3(0, 0.55, 0), 16), 0.0026, grey)
	add_wire("W_EN", m, curve(Vector3(-0.31, 0.975, -0.40), Vector3(0, -0.12, -0.10), Vector3(0.52, 0.02, -0.55), Vector3(0, 0.3, 0), 16), 0.0030, Color(0.12, 0.12, 0.12))
	add_wire("W_KBV", m, curve(Vector3(1.19, 0.505, -0.22), Vector3(-0.05, -0.08, 0.03), Vector3(1.06, 0.02, -0.06), Vector3(0, 0.25, 0), 12), 0.0026)
	add_wire("W_KRG", m, curve(Vector3(0.14, 0.375, 0.15), Vector3(0.06, -0.05, 0), Vector3(0.36, 0.02, 0.10), Vector3(0, 0.2, 0), 12), 0.0026)
	add_wire("W_JHM", pr, curve(Vector3(0.40, 0.815, 0.085), Vector3(0, -0.02, 0.01), Vector3(0.42, 0.735, 0.07), Vector3(0, 0.03, 0.01)))
	var up := Vector3(0.01, 0.045, 0)
	var ub := Vector3(0.04, 0.30, 0.05)
	_app_wires([["W_JHC", car, "P__JHC", Vector3(0.05, -0.02, -0.03), Vector3(0.12, -0.60, -0.10)], ["W_KF", car, "P__KF", Vector3(0, -0.04, 0), Vector3(-0.14, -0.24, 0.02)],
		["W_KTC", car, "P__KTC", Vector3(-0.03, 0, -0.01), Vector3(-0.12, 0.06, -0.12)], ["W_KP", self, "P__KP", Vector3(0, -0.04, 0), Vector3(-0.02, -0.75, 0.04)],
		["W_KSSBV", self, "P__KSSBV", Vector3(0, 0.035, 0), Vector3(-0.03, 0.45, 0.10)], ["W_JHSG", self, "P__JHSG", Vector3(0.01, 0.05, 0), Vector3(0.03, 0.40, 0.0)],
		["W_KNEU", self, "P__KNEU", up, ub], ["W_KNEO", self, "P__KNEO", up, ub], ["W_KSU", self, "P__KSU", up, ub], ["W_KSO", self, "P__KSO", up, ub]])
	add_wire("W_LC", car, curve(Vector3(0.32, 2.47, -0.41), Vector3(0, 0.05, 0.06), Vector3(0.45, 2.45, 0.10), Vector3(0, 0.06, -0.1), 12), 0.0026)
	add_wire("W_DOP", car, curve(Vector3(0.32, 2.48, 0.78), Vector3(0, -0.02, -0.10), Vector3(0.34, 2.46, -0.41), Vector3(0, 0.05, 0.25), 18), 0.0034, Color(0.05, 0.05, 0.05))

# ------------------------------------------------------------------ funi

func _ropes() -> void:
	var c1 := Vector2(-0.31, 1.02)
	var c2 := Vector2(-1.32, 0.36)
	var d := c1 - c2
	var th := d.angle() + acos(-(0.31 - 0.20) / d.length())      # tangente comune fra puleggia e rinvio
	for i in 8:
		var z := 0.15 - 0.077 + 0.022 * i
		var pts := PackedVector3Array()
		for k in 29:
			var a := th * k / 28.0
			pts.append(mr + Vector3(c1.x + 0.311 * cos(a), c1.y + 0.311 * sin(a), z))
		for k in 13:
			var a := lerpf(th, PI, k / 12.0)
			pts.append(mr + Vector3(c2.x + 0.202 * cos(a), c2.y + 0.202 * sin(a), z))
		var arc := MeshInstance3D.new()
		arc.mesh = tube(pts, 0.0065, 8)
		arc.material_override = _rope_mat()
		arc.layers = V_LIFT
		add_child(arc)
		pick(arc, sim.P("ROPE%d" % i))
		var stub := MeshInstance3D.new()
		stub.mesh = tube(curve(Vector3(0, 3.2, z), Vector3(0, 0.45, 0), Vector3(0.35 * cos(i * 1.9), 2.98, z + 0.55 * sin(i * 2.4)), Vector3(0.1 * cos(i * 1.9), 0.55, 0.1), 18), 0.0065, 8)
		stub.material_override = _rope_mat()
		stub.visible = false
		stub.layers = V_LIFT
		car.add_child(stub)
		pick(stub, sim.P("ROPE%d" % i))
		ropes.append([_seg(self, 0.0065, "ROPE%d" % i), _seg(self, 0.0065, "ROPE%d" % i), arc, stub, z])
	for z in [-0.25, -0.55]:
		gov_ropes.append(_seg(self, 0.0040, "GROPE"))
	for i in 4:      # compensazione: due tratti e l'ansa attorno alla ruota di fossa
		var z := 0.55 - 0.036 + 0.024 * i
		comp_ropes.append([_seg(self, 0.0065, "CROPE"), _seg(self, 0.0065, "CROPE"), z])
		var pts := PackedVector3Array()
		for k in 25:
			var a := PI + PI * k / 24.0
			pts.append(Vector3(-1.02 + 0.50 * cos(a), -2.54 + 0.50 * sin(a), z))
		var arc := MeshInstance3D.new()
		arc.mesh = tube(pts, 0.0065, 8)
		arc.material_override = _rope_mat()
		arc.layers = V_LIFT
		add_child(arc)
		pick(arc, sim.P("CROPE"))
		comp_arcs.append(arc)
	_flat_cable(0.18)

# ------------------------------------------------------------------ luci, cielo, cartelli

func _lights() -> void:
	# le lampade vere seguono il piano di chi guarda; gli altri piani hanno solo il riempimento
	for x in [-11.2, -7.6, -4.6, 0.0, 4.6, 7.6, 11.2]:
		for z in [3.9, 9.4, 14.6, 19.8]:
			if absf(x) < 3.2 and z == 9.4:
				continue
			var l := _area(self, Vector3(x, 2.90, z), Vector2(1.13, 0.30), Mats.EMIT.lamp_hall, 5.0, 7.0)
			hall_pool.append(l)
	_lamp_unique("SLAMP0", "lamp_shaft")
	pit_light = _omni(self, Vector3(1.05, -0.75, 0.80), Mats.EMIT.lamp_shaft, 0.0, 5.0, 0.05, V_SHELL | V_DOOR | V_LIFT)
	for i in 2:
		_lamp_unique("MLAMP%d" % i, "lamp_mroom")
		var q: Vector3 = mr + (named["P__MLAMP%d" % i] as Node3D).position
		var l := _area(self, q - Vector3(0, 0.07, 0), Vector2(1.14, 0.1), Mats.EMIT.lamp_mroom, 0.0, 7.5, V_SHELL | V_LIFT)
		mr_lights.append(l)
		_lamp_unique("LAMP%d" % i, "lamp_car%d" % i)
	car_light = _area(car, Vector3(0, 2.37, 0.25), Vector2(1.6, 0.8), Mats.EMIT.lamp_car0, 0.0, 4.5, V_DOOR | V_LIFT)
	car_emerg = _omni(car, Vector3(0.45, 2.33, -0.62), Mats.EMIT.lamp_emerg, 0.0, 3.5, 0.02, V_LIFT)
	car_fill = _fill(car, Vector3(0, 1.0, 0.1), Color(1.0, 0.95, 0.88), 3.2, V_LIFT | V_DOOR)
	mats_lamp["emerg"] = Mats.get_mat("lamp_emerg").duplicate()
	_lampmat(named["emerg"], "lamp_emerg", mats_lamp["emerg"])
	# dentro l'edificio la luce del cielo non passa: due sonde sostituiscono l'ambiente
	_indoor(Vector3(0, 89.0, 12.3), Vector3(27.9, 179.2, 21.9), Vector3(0, -87.4, -8.0), Color(0.80, 0.86, 0.95), 0.34)
	_indoor(Vector3(0.3, 181.95, 1.45), Vector3(5.3, 2.9, 6.6), Vector3(0.6, 0.0, 1.5), Color(0.85, 0.88, 0.92), 0.26)

func _indoor(c: Vector3, size: Vector3, off: Vector3, col: Color, e: float) -> void:
	var rp := ReflectionProbe.new()
	rp.size = size
	rp.position = c
	rp.origin_offset = off
	rp.blend_distance = 0.25
	rp.interior = true
	rp.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	rp.ambient_color = col
	rp.ambient_color_energy = e
	rp.cull_mask = V_SHELL
	rp.max_distance = 30.0
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(rp)

func _environment() -> void:
	super()
	var e := env.environment
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://game/sky.gdshader")
	var to_sun := Vector3(0.52, 0.60, -0.62).normalized()
	sky_mat.set_shader_parameter("sun_dir", to_sun)
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	e.sky = sky
	e.ambient_light_energy = 0.9
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.fog_density = 0.00016
	e.fog_light_color = Color(0.58, 0.69, 0.82)
	e.fog_light_energy = 0.95
	e.fog_sun_scatter = 0.12
	e.fog_aerial_perspective = 0.35
	e.fog_sky_affect = 0.0
	sun.look_at_from_position(to_sun * 400.0, Vector3.ZERO)
	sun.light_energy = 2.8
	sun.shadow_caster_mask = V_SHELL | V_DOOR | V_LIFT
	sun.shadow_bias = 0.04
	gi.free()
	gi = null

func _signs() -> void:
	var rt := Vector3(0, -PI / 2, 0)
	var cv: Node3D = named["P__CCOV"]
	labels.car = text(car, "T", Vector3(0.9885, 1.845, 0.58), 0.062, AMBERC, true, rt)
	labels.car2 = text(car, "", Vector3(0.9885, 1.788, 0.58), 0.014, AMBERC, true, rt)
	var br := text(car, "Shipler", Vector3(0.9915, 1.925, 0.58), 0.022, Color(0.08, 0.08, 0.09), false, rt)
	var pl := text(car, "PORTATA 1350 kg\n18 PERSONE", Vector3(0.9893, 0.84, 0.58), 0.013, Color(0.05, 0.05, 0.05), false, rt)
	for l: Node3D in [labels.car, labels.car2, br, pl]:
		l.reparent(cv, true)
	for i in fy.size():
		var t := text(named["P__C%d" % i], sim.pl.names[i], Vector3(-0.0086, 0, 0), 0.0165, Color(0.03, 0.03, 0.03), false, rt)
		t.visibility_range_end = 4.0
	for k: Array in [["CDO", "◄►"], ["CDC", "►◄"], ["CAL", "ALLARME"]]:
		text(named["P__" + k[0]], k[1], Vector3(-0.0086, 0, 0), 0.011 if k[0] != "CAL" else 0.0045, Color(0.03, 0.03, 0.03), false, rt)
	_panel_signs()
	text(named["nameplate"], "Shipler  GL-1350\n45 kW  5 m/s\n1350 kg  1:1", Vector3(0.0018, 0, 0), 0.0105, Color(0.05, 0.05, 0.05), false, Vector3(0, PI / 2, 0))
	text(self, "SALA MACCHINA\nVietato l'accesso", mr + Vector3(1.05, 1.62, 4.806), 0.045, Color(0.05, 0.05, 0.05)).reparent(doors["N_mrdoor"].node, true)

func build(s: LiftSim) -> void:
	await super(s)
	stream(spawn, true)

# ------------------------------------------------------------------ aggiornamento

func fly_xf() -> Transform3D:
	var piv := Vector3(0, 1.2, 0)
	var b := Basis.from_euler(sim.fly_rot)
	return Transform3D(b, Vector3(sim.fly_x, sim.yc, sim.fly_z) + piv - b * piv) * Transform3D(Basis.IDENTITY, Vector3(0, -sim.yc, 0))

func apply_state(force := false) -> void:
	if force:
		_st.clear()
	var y := sim.yc
	car_dy = y - prev_y
	prev_y = y
	var moved := _chg("y", y)
	if sim.fly:
		car.transform = fly_xf() * Transform3D(Basis.IDENTITY, Vector3(0, y, 0))
		car_body.position.y = y
	elif moved:
		car.transform = Transform3D(Basis.IDENTITY, Vector3(0, y, 0))
		car_body.position.y = y
	if moved:
		car_body.force_update_transform()
	var cwm := _chg("yw", sim.yw)
	if cwm:
		cw.position.y = sim.yw
	if _chg("as", sim.ang_sheave):
		var a := wrapf(sim.ang_sheave, -PI, PI)
		for n in ["P__SHEAVE", "P__SHAFT"]:
			(named[n] as Node3D).rotation.z = a
		(named["deflector"] as Node3D).rotation.z = wrapf(sim.ang_sheave * 0.31 / 0.20, -PI, PI)
	if _chg("am", sim.ang_motor, 1e-4):
		var a := wrapf(sim.ang_motor, -PI, PI)
		for n in ["P__WHEEL", "drum", "P__ENC"]:
			(named[n] as Node3D).rotation.z = a
	var gr := sim.P("GROPE").usable()
	if moved and gr:
		var g := wrapf(-y / 0.15, -PI, PI)
		(named["P__GOV"] as Node3D).rotation.x = g
		(named["gtens_wheel"] as Node3D).rotation.x = g
	var shb := sim.P("SHAFT").has("broken")
	sag = move_toward(sag, 1.0 if shb else 0.0, 0.03)
	if _chg("sag", sag):
		var sh: Node3D = named["P__SHEAVE"]
		sh.position = Vector3(-0.31 + 0.06 * sag, 1.02 - 0.16 * sag, 0.15 - 0.05 * sag)
		sh.rotation.x = 0.26 * sag
	if _chg("bo", sim.brake_open):
		(named["P__BRK"] as Node3D).rotation.z = 0.018 * sim.brake_open
		(named["P__BRK2"] as Node3D).rotation.z = -0.018 * sim.brake_open
	if _chg("lev", 1.0 if sim.P("BLEV").has("held") else 0.0):
		(named["P__BLEV"] as Node3D).rotation.x = -0.5 if sim.P("BLEV").has("held") else 0.0
	if _chg("rg", 1.0 if sim.grip_on else 0.0):
		(named["P__RGRIP"] as Node3D).scale.x = 0.80 if sim.grip_on else 1.0
	# ammortizzatori a olio: gli steli seguono cio' che li schiaccia
	if moved:
		var q := clampf(y - sim.pl.y_buf, -sim.pl.buf_x, 0.0)
		for n in ["buf_pl0", "buf_pl1"]:
			(named[n] as Node3D).position.y = -1.84 + q
	if cwm:
		(named["buf_pl2"] as Node3D).position.y = -1.84 + clampf(sim.yw - sim.pl.y_cwbuf, -sim.pl.cwbuf_x, 0.0)
	# porte
	if _chg("dp", sim.dp):
		var d := sim.dp * LEAF
		(named["P__CDOOR___L"] as Node3D).position.x = -d
		(named["P__CDOOR___R"] as Node3D).position.x = d
		(named["P__SKATE"] as Node3D).position.x = 0.10 + d
		car_shapes.dl.position.x = -0.285 - d
		car_shapes.dr.position.x = 0.285 + d
	for s in slots:
		if s.f >= 0 and _chg("l%d" % s.f, sim.lp[s.f]):
			_leaves(s)
	for n in doors:
		var q: Dictionary = doors[n]
		if q.open != q.want:
			q.open = move_toward(q.open, q.want, 0.012)
			q.node.rotation.y = q.ang * smoothstep(0.0, 1.0, q.open)
	# funi
	var gone := shb or sim.fly
	var mask := 0
	for i in 8:
		if sim.P("ROPE%d" % i).usable():
			mask |= 1 << i
	var tc := sim.P("TCABLE").usable()
	var cr := sim.P("CROPE").usable()
	mask |= (256 if gone else 0) | (512 if gr else 0) | (1024 if tc else 0) | (2048 if cr else 0) | (4096 if sim.fly else 0)
	var rm := _chg("mask", mask)
	if not (moved or cwm or rm):
		return
	for i in 8:
		var r: Array = ropes[i]
		var ok := (mask >> i) & 1 == 1
		if rm:
			r[0].visible = ok and not gone
			r[1].visible = ok and not gone
			r[2].visible = ok and not sim.fly
			r[3].visible = not ok or gone
		if ok and not gone:
			_span(r[0], 0.0, r[4], y + 3.2, mr.y + 1.02, -y)
			_span(r[1], -1.52, r[4], sim.yw + 3.2, mr.y + 0.36, y)
			r[2].set_instance_shader_parameter("travel", y)
	for k in 2:
		gov_ropes[k].visible = gr
		if rm:
			_span(gov_ropes[k], 1.28, [-0.25, -0.55][k], -2.78, mr.y + 0.42, 0.0)
		gov_ropes[k].set_instance_shader_parameter("travel", -y if k == 0 else y)
	for k in 4:
		var r: Array = comp_ropes[k]
		for q in 2:
			r[q].visible = cr
		comp_arcs[k].visible = cr
		if cr:
			_span(r[0], -0.52, r[2], -2.54, y - 0.12, -y)
			_span(r[1], -1.52, r[2], -2.54, sim.yw - 0.38, y)
			comp_arcs[k].set_instance_shader_parameter("travel", y)
	if moved and cr:
		(named["cwheel"] as Node3D).rotation.z = wrapf(y / 0.50, -PI, PI)
	var ytop := 89.5
	var ybot := (y - 0.32 + ytop - 93.1) * 0.5
	tcable.u.visible = tc
	tcable.b.visible = tc
	tcable.a.visible = not sim.fly
	if tc:
		_cab(tcable.a, 1.0, ybot, y - 0.32)
		_cab(tcable.b, 1.36, ybot, ytop)
		tcable.u.position = Vector3(1.18, ybot, cab_z)
	elif not sim.fly:
		_cab(tcable.a, 1.0, y - 2.6, y - 0.32)

func _slow_lamps() -> void:
	pit_lamp_g = sim.glow("SLAMP0")
	_emit("SLAMP0", pit_lamp_g * 4.0)
	pit_light.light_energy = pit_lamp_g * 1.3
	for s in slots:
		if s.f < 0: continue
		var g := sim.glow("SLAMP%d" % (s.f + 1))
		s.lamp.emission_energy_multiplier = g * 4.0
		s.l_shaft.light_energy = g * 1.2
		s.hall.emission_energy_multiplier = 3.2 if hall_on[s.f] else 0.0

func _slow_floors(txt: String) -> void:
	for s in slots:
		if s.f < 0: continue
		var on := sim.lop_data(s.f)
		var t := txt if on else ("--" if sim.lop_on(s.f) else "")
		if s.signs[3].text != t:
			s.signs[3].text = t
			s.signs[4].text = t
		if s.f < top: _btn("BU%d" % s.f, sim.board.up[s.f] and on)
		if s.f > 0: _btn("BD%d" % s.f, sim.board.dn[s.f] and on)

func in_plate(p: Vector3) -> bool:
	return absf(p.x) < 14.0 and p.z > 1.2 and p.z < 23.3 and p.y < ROOF_Y

func _lights_cull(eye: Vector3) -> void:
	var fl := sim.fly
	var well := in_well(eye)
	var r := eye.y - sim.yc
	var in_car := well and r > 0.0 and r < 2.4 or fl
	var plate := in_plate(eye)
	var core := plate and absf(eye.x) < 3.1 and eye.z > 7.0 and eye.z < 12.7
	var ef := clampi(floori((eye.y - 0.1) / sim.pl.pitch), 0, top)
	var in_mr := eye.y > MR_Y - 0.3 and eye.y < 183.5 and eye.x > -2.4 and eye.x < 3.0 and eye.z > -1.9 and eye.z < 4.8
	# lampade dei piani: quelle vicine al piano di chi guarda
	var hall := (plate or well) and not fl and hall_on[ef]
	for l: Light3D in hall_pool:
		l.position.y = fy[ef] + 2.90
		var dd := Vector2(l.position.x - eye.x, l.position.z - eye.z).length()
		_lit(l, hall and (not core or (dd < 6.0 and eye.z < 8.5)) and (dd < 12.0 if plate else (absf(l.position.x) < 5.0 and l.position.z < 9.0)), dd < 5.0 and plate)
	for s in slots:
		if s.f < 0: continue
		var dy := absf(eye.y - fy[s.f] - 1.6)
		for l: OmniLight3D in s.l_fill:
			l.light_energy = 0.75 if hall_on[s.f] else 0.0
			_lit(l, not fl and dy < 9.0 and not (core and s.f != ef), false)
		for l: Light3D in s.l_stair:
			var d := l.global_position.distance_to(eye)
			_lit(l, not fl and (core and d < 7.5 or plate and s.f == ef and d < 9.0), core and d < 4.5)
		_lit(s.l_shaft, not fl and (well and not in_car or sim.lp[s.f] > 0.02 or eye.z < 1.0) and dy < 8.0, well and not in_car and dy < 3.0)
	_lit(pit_light, not fl and eye.y < 4.0 and (well or eye.z < 1.0), well and eye.y < 1.0)
	for l: Light3D in mr_lights:
		_lit(l, in_mr or (eye.y > ROOF_Y and doors["N_mrdoor"].open > 0.02), in_mr)
	var near := eye.distance_to(Vector3(0, sim.yc + 1.2, 0)) < 18.0
	_lit(car_light, in_car or near, in_car)
	_lit(car_emerg, in_car or near, false)
	car_fill.light_energy = car_light.light_energy * 0.22
	_lit(car_fill, in_car or near, false)
	var far := 900.0 if fl or eye.y > 400.0 else (45.0 if plate or in_mr else 260.0)
	if sun.directional_shadow_max_distance != far:
		sun.directional_shadow_max_distance = far
	if sun.visible == has_meta("nosun"):
		sun.visible = not has_meta("nosun")

func update_slow(dt: float, eye: Vector3) -> void:
	super(dt, eye)
	var a := clampf(eye.y / 2400.0, 0.0, 1.0)
	if _chg("alt", a, 0.01):
		sky_mat.set_shader_parameter("alt", a)
		env.environment.fog_density = lerpf(0.00016, 0.00006, a)
	for i in range(debris.size() - 1, -1, -1):
		var d: Array = debris[i]
		d[1] -= dt
		if d[1] <= 0.0:
			d[0].queue_free()
			debris.remove_at(i)

func refresh(p: Part) -> void:
	if p.kind == "glass":
		var broken := p.has("broken")
		if p.loc == "CAR":
			var i := int(p.id.right(1))
			if broken and not cg_shards[i].visible: _glass(car.global_transform * (named["P__CG%d" % i] as MeshInstance3D).mesh.get_aabb().get_center())
			named["P__CG%d" % i].visible = not broken
			cg_shards[i].visible = broken
			car_glass[i].set_deferred("disabled", broken)
		else:
			var s := slot_at(p.idx())
			if s:
				if broken and not s.shards.visible and not sim.fly and _st.has("y"): _glass(Vector3(0, fy[s.f] + 1.7, -1.6))
				s.names["P__VG{f}"].visible = not broken
				s.shards.visible = broken
				for c in s.glass: c.set_deferred("disabled", broken)
			else:
				_lod(p.idx(), false)
		return
	super(p)

func _glass(pos: Vector3) -> void:
	if glass_break.is_valid():
		glass_break.call(pos)

func _mag_pos(p: Part) -> void:
	var s := slot_at(p.idx())
	if s:
		s.names["P__MAG{f}"].position.y = 2.75 + p.pv("OFS") * 0.01

# ------------------------------------------------------------------ decollo

## Cio' che resta attorno al foro: cemento spezzato e travi piegate, nascosti fino al decollo.
func _ruins() -> void:
	ruins = Node3D.new()
	ruins.visible = false
	add_child(ruins)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 12
	for i in 46:
		var a := TAU * i / 46.0 + rnd.randf_range(-0.1, 0.1)
		var k := rnd.randi_range(0, 4)
		var o: MeshInstance3D = (named["prop_chunk%d" % k] as MeshInstance3D).duplicate()
		var rr := rnd.randf_range(1.9, 3.4)
		o.position = Vector3(cos(a) * rr * 0.95 - 0.1, ROOF_Y + rnd.randf_range(-0.05, 0.12), sin(a) * rr + 0.2)
		if o.position.z < 1.5:
			o.position = Vector3(rnd.randf_range(-5.0, 5.0), ROOF_Y + 0.12, rnd.randf_range(1.6, 5.5))
		o.rotation = Vector3(rnd.randf_range(-0.3, 0.3), rnd.randf() * TAU, rnd.randf_range(-0.3, 0.3)) if k < 4 else Vector3(rnd.randf(), rnd.randf() * TAU, rnd.randf_range(0.5, 1.3))
		o.scale = Vector3.ONE * rnd.randf_range(0.5, 1.15)
		o.layers = V_SHELL
		ruins.add_child(o)

func _wreck(on: bool) -> void:
	_wrecked = on
	for n: Node3D in mr_parts:
		n.visible = not on
	for b: StaticBody3D in mr_bodies:
		if on:
			b.set_meta("lay", b.collision_layer)
			b.collision_layer = 0
		elif b.has_meta("lay"):
			b.collision_layer = b.get_meta("lay")
	for n: Node in mr_parts:
		for a in n.find_children("*", "CollisionObject3D", true, false):
			if on:
				if not a.has_meta("lay"): a.set_meta("lay", a.collision_layer)
				a.collision_layer = 0
			elif a.has_meta("lay"):
				a.collision_layer = a.get_meta("lay")
				a.remove_meta("lay")
	ruins.visible = on

func on_launch(v: float) -> void:
	_wreck(true)
	_lod(top, slot_at(top) != null)
	var rnd := RandomNumberGenerator.new()
	for i in 70:
		var k := rnd.randi_range(0, 5)
		var b := RigidBody3D.new()
		b.collision_layer = 0
		b.collision_mask = L_WORLD if i % 2 == 0 else 0
		b.mass = 60.0
		var c := CollisionShape3D.new()
		c.shape = box_shape(Vector3(0.5, 0.25, 0.45))
		b.add_child(c)
		var o: MeshInstance3D = (named["prop_chunk%d" % k] as MeshInstance3D).duplicate()
		o.scale = Vector3.ONE * rnd.randf_range(0.4, 1.3)
		b.add_child(o)
		b.position = Vector3(rnd.randf_range(-2.3, 2.9), rnd.randf_range(180.0, 183.6), rnd.randf_range(-1.8, 4.7))
		b.rotation = Vector3(rnd.randf(), rnd.randf(), rnd.randf()) * TAU
		add_child(b)
		var out := Vector3(b.position.x, 0, b.position.z - 0.3).normalized()
		b.linear_velocity = out * rnd.randf_range(2.0, 13.0) + Vector3.UP * v * rnd.randf_range(0.25, 1.05)
		b.angular_velocity = Vector3(rnd.randf_range(-7, 7), rnd.randf_range(-7, 7), rnd.randf_range(-7, 7))
		debris.append([b, rnd.randf_range(10.0, 16.0)])

func on_repair() -> void:
	if _wrecked:
		_wreck(false)
	for d: Array in debris:
		d[0].queue_free()
	debris.clear()
	_st.clear()
	for f in fy.size():
		_lod(f, slot_at(f) != null)

# ------------------------------------------------------------------ domande sull'edificio

func in_well(p: Vector3) -> bool:
	return p.x > -1.75 and p.x < 1.48 and p.z > -1.60 and p.z < 1.06 and p.y < head_y

func outside(eye: Vector3) -> bool:
	return not (in_plate(eye) or in_well(eye) or (eye.y > MR_Y and eye.y < 183.4 and eye.x > -2.4 and eye.x < 3.0 and eye.z > -1.9 and eye.z < 4.8 and not _wrecked))

func motor_pos() -> Vector3:
	return mr + Vector3(-0.3, 1.0, 0.8)

func goto_pos(f: int) -> Array:
	if f > top:
		return [Vector3(1.0, ROOF_Y + 0.06, 9.4), 0.0]
	return [Vector3(-0.52, fy[f] + 0.05, 5.6), 0.0]

func roof_pos() -> Vector3:
	return Vector3(-0.15, sim.yc + 2.49, -0.45)

func cabin_pos() -> Vector3:
	return Vector3(-0.1, sim.yc + 0.05, -0.1)

func pit_pos() -> Vector3:
	return Vector3(0.45, -3.17, -0.75)

func menu_view(t: float) -> Array:
	var a := 0.55 * sin(t * 0.045) - 0.42
	var h := 66.0 + 34.0 * sin(t * 0.06 - 0.6)
	var d := 46.0
	return [Vector3(sin(a) * d, h, -cos(a) * d), Vector3(-5.0, h + 6.0, 4.0)]
