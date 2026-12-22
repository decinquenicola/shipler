class_name World
extends Node3D
## Costruisce il livello, collega ogni mesh al suo componente simulato e ne anima lo stato.

const L_WORLD := 1
const L_PICK := 2
const L_BODY := 4
# livelli visivi, usati per decidere quale lampada fa ombra su cosa
const V_SHELL := 1     # involucro dell'edificio
const V_DOOR := 2      # porte di piano
const V_LIFT := 4      # cabina, vano, sala macchina
var mr := Vector3(0, 20, 0)          # origine sala macchina
var panel_pos := Vector3(2.35, 20, -1.9)
var panel_rot := 0.0
var fy: Array[float] = []
var top := 0                         # indice dell'ultimo piano
# Misure che cambiano da un edificio all'altro
var car_x := 0.56          # mezza larghezza utile della cabina
var car_z := Vector2(-0.52, 0.975)
var car_h := 2.0
var door_w := 0.62         # mezza larghezza della zona fra le porte
var head_y := 19.8         # intradosso della soletta sopra il vano
var cab_z := -0.42
var vol_fog := true
var cam_far := 220.0
var pit_clear := 1.6       # sotto questa quota della cabina non si scende in fossa
var lcov_org := Vector3(0.72, 1.10, 1.314)
var ccov_org := Vector3(0.546, 1.25, 0.5)
var ccov_piv := 0.113
var bolt_y := 0.398
var door_ang := {"N_entrydoor": -1.75, "N_mrdoor": -1.56}
var spawn := Vector3(0.4, 0.05, 6.8)
var spawn_yaw := 0.0
var fill_max := 1.0        # quanto la luce del sole entra dal vano

var sim: LiftSim
var car: Node3D
var cw: Node3D
var car_body: StaticBody3D       # statico e spostato a ogni tick: un corpo cinematico resterebbe indietro di un passo
var car_shapes := {}
var land_bodies: Array = []
var nodes := {}          # id componente -> Array[MeshInstance3D]
var named := {}          # nodi non interattivi per nome
var terms := {}          # nodo elettrico -> Part morsetto
var wires := {}          # id filo -> Array[Dictionary]
var extra := {}          # parti solo di gioco (porte, interruttori, scalette)
var doors := {}          # nome -> {node, open, ang, body}
var hall_on: Array[bool] = []
var hall_lights: Array = []
var stair_lights: Array = []
var shaft_lights: Array = []
var mr_lights: Array = []
var car_light: Light3D
var car_emerg: Light3D
var car_fill: OmniLight3D
var hall_fill: Array = []
var sun: DirectionalLight3D
var env: WorldEnvironment
var gi: VoxelGI
var probes: Array[ReflectionProbe] = []
var labels := {}
var ropes: Array = []
var gov_ropes: Array = []
var tcable := {}
var cw_blocks: Array = []
var weights: Array = []
var leds := {}
var mats_lamp := {}
var _st := {}
var _shapes := {}
var bake_mode := false
var overlay_hover: StandardMaterial3D
var overlay_burn: StandardMaterial3D
var overlay_rope: ShaderMaterial
var hover_part: Part
var prev_y := 0.0
var car_dy := 0.0
var sag := 0.0

signal progress(txt: String, f: float)

# ------------------------------------------------------------------ costruzione

func build(s: LiftSim) -> void:
	sim = s
	fy = s.pl.fy
	top = s.pl.floors - 1
	hall_on.resize(s.pl.floors)
	hall_on.fill(true)
	_materials()
	await _tick("Edificio", 0.05)
	_building()
	await _tick("Vano corsa", 0.25)
	_shaft()
	await _tick("Cabina", 0.4)
	_car()
	await _tick("Porte di piano", 0.5)
	_doors()
	await _tick("Sala macchina", 0.6)
	_machine()
	_panel()
	await _tick("Cablaggi", 0.7)
	_wiring()
	await _tick("Funi e luci", 0.85)
	_ropes()
	_lights()
	_environment()
	_signs()
	for p in sim.order:
		refresh(p)
	apply_state(true)
	await _tick("Pronto", 1.0)

func _tick(t: String, f: float) -> void:
	progress.emit(t, f)
	if is_inside_tree():
		await get_tree().process_frame

func _materials() -> void:
	overlay_hover = StandardMaterial3D.new()
	overlay_hover.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	overlay_hover.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	overlay_hover.albedo_color = Color(1.0, 0.72, 0.2, 0.075)
	overlay_hover.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	overlay_burn = StandardMaterial3D.new()
	overlay_burn.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	overlay_burn.albedo_color = Color(0.02, 0.015, 0.01, 0.72)
	overlay_burn.roughness = 1.0

func _load(n: String) -> Node3D:
	return (load("res://assets/models/%s.glb" % n) as PackedScene).instantiate()

func box_shape(size: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = size
	return b

func add_box(body: Node, a: Vector3, b: Vector3) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	c.shape = box_shape((b - a).abs())
	c.position = (a + b) * 0.5
	body.add_child(c)
	return c

func _static_body(parent: Node, n := "Corpo") -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = n
	b.collision_layer = L_WORLD
	b.collision_mask = 0
	parent.add_child(b)
	return b

func _building() -> void:
	var r := _load("building")
	add_child(r)
	Mats.dress(r, true)
	var body := _static_body(self, "Edificio")
	for mi: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		if n.begins_with("N_"):
			named[n] = mi
			_swing_door(n, mi)
			continue
		if not n.begins_with("NC_"):
			var c := CollisionShape3D.new()
			c.shape = mi.mesh.create_trimesh_shape()
			c.position = mi.position
			body.add_child(c)
		if n.begins_with("COL_"):
			mi.queue_free()
			continue
		mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		mi.layers = V_SHELL
		if n.begins_with("NC_far") or n.begins_with("NC_skirt") or n.begins_with("ground") or n.begins_with("NC_mat"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if n.begins_with("glass"):
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# corpi solidi in sala macchina
	var solo := _static_body(self, "SoloGiocatore")   # ferma il giocatore ma non lo sguardo
	solo.collision_layer = L_BODY
	add_box(solo, mr + Vector3(-0.45, 0, -1.1), mr + Vector3(0.72, 1.1, 0.95))
	add_box(solo, mr + Vector3(-0.92, 0, -0.60), mr + Vector3(-0.68, 0.6, -0.20))
	add_box(body, panel_pos + Vector3(-0.56, 0, 0), panel_pos + Vector3(0.56, 1.95, 0.02))
	add_box(body, panel_pos + Vector3(-0.56, 0, 0), panel_pos + Vector3(-0.54, 1.95, 0.32))
	add_box(body, panel_pos + Vector3(0.54, 0, 0), panel_pos + Vector3(0.56, 1.95, 0.32))
	add_box(body, panel_pos + Vector3(-0.56, 0, 0), panel_pos + Vector3(0.56, 0.1, 0.32))
	# occlusori: solai e nucleo
	for i in 6:
		_occ(Vector3(1, fy[i] - 0.11, 4.65), Vector3(13.8, 0.14, 6.6))
		_occ(Vector3(4.6, fy[i] - 0.11, -1.55), Vector3(6.6, 0.14, 5.4))
		_occ(Vector3(-1.05, fy[i] + 1.6, 0), Vector3(0.12, 3.1, 2.2))
		_occ(Vector3(1.05, fy[i] + 1.6, 0), Vector3(0.12, 3.1, 2.2))
	_occ(Vector3(0, 9, -1.2), Vector3(1.9, 20, 0.12))
	_occ(Vector3(-3.7, 9.5, -1.6), Vector3(0.12, 19, 5.2))
	_occ(Vector3(3.5, 19.9, 5.4), Vector3(9, 0.12, 5))

	var pr := _load("props")
	for c in pr.get_children():
		if c is MeshInstance3D:
			named["prop_" + String(c.name)] = c
	Mats.dress(pr, false)
	named["props"] = pr
	for i in 6:
		_put("radiator", Vector3(3.5, fy[i], 7.9) if i else Vector3(6.2, fy[i], 7.9), PI)
		_put("radiator", Vector3(7.93, fy[i], 1.5), -PI / 2)
		_put("extinguisher", Vector3(-1.35, fy[i] + 0.75, 1.42), 0.0)
		var sw := _put("wall_switch", Vector3(-1.32, fy[i] + 1.1, 1.306), -PI / 2)
		_extra("HL%d" % i, "hswitch", "Interruttore luci piano " + sim.pl.names[i], "Accende e spegne le luci del piano. Non dipende dal quadro ascensore.", sw)
	_put("boxes", Vector3(6.6, 0, -3.2), 0.4); _put("boxes", Vector3(-5.2, 6.4, 2.4), 1.2); _put("bucket", Vector3(5.6, 0, -3.5), 0.0)
	_put("bucket", Vector3(6.9, 9.6, 6.6), 0.7); _put("boxes", Vector3(7.0, 12.8, -3.4), 2.0); _put("bucket", mr + Vector3(3.1, 0, 2.2), 0.3)

func _put(n: String, pos: Vector3, ry: float, parent: Node = self) -> MeshInstance3D:
	var o: MeshInstance3D = (named["prop_" + n] as MeshInstance3D).duplicate()
	o.position = pos
	o.rotation.y = ry
	o.layers = V_LIFT if parent != self else V_DOOR
	parent.add_child(o)
	return o

func _occ(c: Vector3, s: Vector3) -> void:
	var o := OccluderInstance3D.new()
	var b := BoxOccluder3D.new()
	b.size = s
	o.occluder = b
	o.position = c
	add_child(o)

func _swing_door(n: String, mi: MeshInstance3D) -> void:
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	b.collision_layer = L_WORLD
	b.collision_mask = 0
	mi.add_child(b)
	var ab := mi.mesh.get_aabb()
	add_box(b, ab.position, ab.end)
	doors[n] = {"node": mi, "open": 0.0, "want": 0.0, "ang": door_ang[n]}
	_extra(n, "sdoor", "Porta d'ingresso" if n == "N_entrydoor" else "Porta sala macchina", "Apri o chiudi.", mi)

func _extra(id: String, kind: String, name_: String, desc: String, mi: MeshInstance3D) -> Part:
	var p := Part.new()
	p.id = id
	p.kind = kind
	p.name = name_
	p.desc = desc
	extra[id] = p
	pick(mi, p)
	return p

## Forma di collisione di una mesh: la stessa mesh ripetuta usa una forma sola.
func trishape(m: Mesh, both := false) -> ConcavePolygonShape3D:
	var k := [m, both]
	if not _shapes.has(k):
		var c := m.create_trimesh_shape()
		c.backface_collision = both
		_shapes[k] = c
	return _shapes[k]

## Rende selezionabile una mesh.
func pick(mi: MeshInstance3D, p: Part, grow := 0.004) -> void:
	var a := Area3D.new()
	a.collision_layer = L_PICK
	a.collision_mask = 0
	a.monitoring = false
	a.monitorable = false
	a.set_meta("part", p)
	a.set_meta("mesh", mi)
	var c := CollisionShape3D.new()
	var ab := mi.mesh.get_aabb()
	var mx := maxf(ab.size.x, maxf(ab.size.y, ab.size.z))
	if mx < 0.16 or p.kind in ["wire", "term", "ladder", "cwt"]:   # telai vuoti al centro: scatola intera
		c.shape = box_shape(ab.size + Vector3.ONE * grow * 2.0)
		c.position = ab.get_center()
	else:
		c.shape = trishape(mi.mesh, true)
	a.add_child(c)
	mi.add_child(a)
	if not nodes.has(p.id):
		nodes[p.id] = []
	nodes[p.id].append(mi)

## Registra le mesh P__<id> di un modello; '#' viene sostituito dall'indice di piano.
func register(root: Node, idx := -1) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.layers = V_DOOR if idx >= 0 else V_LIFT
		var sz := mi.mesh.get_aabb().size
		if maxf(sz.x, maxf(sz.y, sz.z)) < 0.07:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if n.begins_with("P__"):
			var id := n.substr(3).get_slice("___", 0)
			if idx >= 0:
				id = id.replace("#", str(idx))
			if id in ["BD0", "BU%d" % top] and idx in [0, top]:   # agli estremi c'e' un solo pulsante
				mi.queue_free()
				continue
			if not sim.parts.has(id):
				push_error("mesh senza componente: " + id)
				continue
			pick(mi, sim.P(id))
			named[n.replace("#", str(idx)) if idx >= 0 else n] = mi
		else:
			named[n + (str(idx) if idx >= 0 else "")] = mi
	for e in root.find_children("mk_*", "", true, false):
		named[String(e.name) + (str(idx) if idx >= 0 else "")] = e

func _reparent(child: Node3D, to: Node3D) -> void:
	var t := child.position - to.position
	child.get_parent().remove_child(child)
	to.add_child(child)
	child.position = t

func _shaft() -> void:
	var r := _load("shaft")
	add_child(r)
	Mats.dress(r, false)
	register(r)
	cw = Node3D.new()
	add_child(cw)
	var cwm: MeshInstance3D = named["P__CWT"]
	cwm.reparent(cw, false)
	var blk: MeshInstance3D = named["cw_block"]
	for i in 30:
		var b: MeshInstance3D = blk if i == 0 else blk.duplicate()
		if i == 0:
			b.reparent(cw, false)
		else:
			cw.add_child(b)
		b.position = Vector3(0, -0.23 + i * 0.068, -0.88)
		cw_blocks.append(b)
	var cb := AnimatableBody3D.new()
	cb.sync_to_physics = false
	cb.collision_layer = L_BODY
	cb.collision_mask = 0
	cw.add_child(cb)
	add_box(cb, Vector3(-0.56, -0.38, -0.96), Vector3(0.56, 2.3, -0.80))
	var lad := named["ladder"] as MeshInstance3D
	_extra("LADDER", "ladder", "Scaletta di fossa", "Per scendere in fossa e risalire.", lad)

func _car() -> void:
	car = _load("car")
	add_child(car)
	Mats.dress(car, false)
	register(car)
	for n in ["P__C0", "P__C1", "P__C2", "P__C3", "P__C4", "P__C5", "P__CDO", "P__CDC", "P__CAL"]:
		_reparent(named[n], named["P__CCOV"])
	car_body = StaticBody3D.new()
	car_body.collision_layer = L_WORLD
	car_body.collision_mask = 0
	car.add_child(car_body)
	var b := car_body
	add_box(b, Vector3(-0.585, -0.30, -0.535), Vector3(0.585, 0, 0.985))
	add_box(b, Vector3(-0.60, 0, -0.55), Vector3(-0.55, 2.19, 0.90))
	add_box(b, Vector3(0.55, 0, -0.55), Vector3(0.60, 2.19, 0.90))
	add_box(b, Vector3(-0.6, 0, -0.55), Vector3(0.6, 2.19, -0.50))
	add_box(b, Vector3(-0.6, 0, 0.86), Vector3(-0.40, 2.19, 0.90))
	add_box(b, Vector3(0.40, 0, 0.86), Vector3(0.6, 2.19, 0.90))
	add_box(b, Vector3(-0.6, 2.05, 0.86), Vector3(0.6, 2.40, 0.95))
	add_box(b, Vector3(-0.05, 2.15, -0.535), Vector3(0.585, 2.195, 0.90))
	add_box(b, Vector3(-0.585, 2.15, 0.0), Vector3(-0.05, 2.195, 0.90))
	add_box(b, Vector3(-0.585, 2.15, -0.535), Vector3(-0.05, 2.195, -0.45))
	car_shapes.hatch = add_box(b, Vector3(-0.5, 2.15, -0.45), Vector3(-0.05, 2.195, 0.0))
	car_shapes.dl = add_box(b, Vector3(-0.42, 0, 0.915), Vector3(0, 2.1, 0.945))
	car_shapes.dr = add_box(b, Vector3(0, 0, 0.915), Vector3(0.42, 2.1, 0.945))
	for mi: MeshInstance3D in car.find_children("S_*", "MeshInstance3D", true, false):
		pick(mi, sim.P("CAR"))
	pick(named["handrail"], sim.P("CAR"))
	# zavorra: pedana e pesi
	var pal := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.74, 0.018, 0.40)
	pal.mesh = bm
	pal.material_override = Mats.get_mat("plate")
	pal.position = Vector3(0.16, 0.009, -0.29)
	car.add_child(pal)
	pick(pal, sim.P("LOAD"))
	for i in 14:
		var w := _put("weight", Vector3([0.34, -0.02][i % 2], 0.018 + 0.205 * (i / 4), [-0.39, -0.195][(i / 2) % 2]), 0.0, car)
		pick(w, sim.P("LOAD"))
		weights.append(w)

func _doors() -> void:
	for i in 6:
		var r := _load("doors")
		r.position.y = fy[i]
		add_child(r)
		Mats.dress(r, false)
		register(r, i)
		for n in ["P__BU%d", "P__BD%d"]:
			var m: MeshInstance3D = named[n % i] if named.has(n % i) else null
			if m:
				_reparent(m, named["P__LCOV%d" % i])
		var b := AnimatableBody3D.new()
		b.sync_to_physics = false
		b.collision_layer = L_WORLD
		b.collision_mask = 0
		b.position.y = fy[i]
		add_child(b)
		var a := add_box(b, Vector3(-0.42, 0, 1.045), Vector3(0, 2.1, 1.075))
		var c := add_box(b, Vector3(0, 0, 1.045), Vector3(0.42, 2.1, 1.075))
		add_box(b, Vector3(-0.88, -0.035, 1.015), Vector3(0.88, 0, 1.33))
		land_bodies.append([a, c])

func _machine() -> void:
	var r := _load("machine")
	r.position = mr
	add_child(r)
	Mats.dress(r, false)
	register(r)

func _panel() -> void:
	var r := _load("panel")
	r.position = panel_pos
	r.rotation.y = panel_rot
	add_child(r)
	Mats.dress(r, false)
	register(r)
	var i := 0
	for l: Array in [["24V", Color(0.1, 1, 0.2)], ["KNE", Color(0.1, 1, 0.2)], ["KV", Color(0.1, 1, 0.2)], ["KTC", Color(0.1, 1, 0.2)], ["SH", Color(1, 0.8, 0.1)], ["SB", Color(1, 0.8, 0.1)], ["KSE", Color(0.3, 0.6, 1)], ["ERR", Color(1, 0.08, 0.05)]]:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.0028
		s.height = 0.0056
		s.radial_segments = 10
		s.rings = 5
		m.mesh = s
		m.position = Vector3((i % 4) * 0.026, -(i / 4) * 0.026, 0.002)
		named["mk_leds"].add_child(m)
		leds[l[0]] = [m, l[1]]
		var t := text(named["mk_leds"], l[0], m.position + Vector3(0, -0.009, 0.001), 0.0065, Color(0.9, 0.95, 0.9))
		t.visibility_range_end = 2.0
		i += 1

# ------------------------------------------------------------------ testi

func text(parent: Node, s: String, pos: Vector3, h: float, col: Color, glow := false, rot := Vector3.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font_size = 64
	l.pixel_size = h / 64.0 * 1.35
	l.position = pos
	l.rotation = rot
	l.modulate = col
	l.outline_size = 0
	l.shaded = not glow
	l.double_sided = false
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	parent.add_child(l)
	return l

func _signs() -> void:
	var amber := Color(1.6, 0.35, 0.08)
	labels.car = text(car, "T", Vector3(0.5385, 1.735, 0.5), 0.055, amber, true, Vector3(0, -PI / 2, 0))
	labels.car2 = text(car, "", Vector3(0.5385, 1.692, 0.5), 0.013, amber, true, Vector3(0, -PI / 2, 0))
	for n in ["car", "car2"]:
		labels[n].reparent(named["P__CCOV"], true)
	var br := text(car, "Shipler", Vector3(0.5405, 1.82, 0.5), 0.022, Color(0.08, 0.08, 0.09), false, Vector3(0, -PI / 2, 0))
	br.reparent(named["P__CCOV"], true)
	var pl := text(car, "PORTATA 630 kg\n8 PERSONE", Vector3(0.5385, 0.89, 0.5), 0.011, Color(0.05, 0.05, 0.05), false, Vector3(0, -PI / 2, 0))
	pl.reparent(named["P__CCOV"], true)
	for i in 6:
		var b: Node3D = named["P__C%d" % i]
		text(b, sim.pl.names[i], Vector3(-0.0086, 0, 0), 0.018, Color(0.03, 0.03, 0.03), false, Vector3(0, -PI / 2, 0))
		labels["h%d" % i] = text(self, "", Vector3(0, fy[i] + 2.30, 1.3445), 0.048, amber, true)
		labels["l%d" % i] = text(named["P__LCOV%d" % i], "", Vector3(0, 0.085, 0.0050), 0.020, amber, true)
		text(self, "Shipler", Vector3(0.33, fy[i] + 2.115, 1.3265), 0.022, Color(0.10, 0.10, 0.11))
		text(self, sim.pl.names[i], Vector3(-0.83, fy[i] + 1.62, 1.3015), 0.34, Color(0.10, 0.12, 0.15) if i else Color(0.80, 0.80, 0.78))
		text(self, "PIANO TERRA" if i == 0 else "PIANO %d" % i, Vector3(-0.83, fy[i] + 1.36, 1.3015), 0.045, Color(0.10, 0.12, 0.15) if i else Color(0.80, 0.80, 0.78))
		text(self, ("T" if i == 0 else str(i)), Vector3(-3.598, fy[i] + 1.7, 0.65), 0.4, Color(0.25, 0.30, 0.36), false, Vector3(0, PI / 2, 0))
		for k in ["BU", "BD"]:
			if named.has("P__%s%d" % [k, i]):
				text(named["P__%s%d" % [k, i]], "▲" if k == "BU" else "▼", Vector3(0, 0, 0.0075), 0.014, Color(0.03, 0.03, 0.03))
	for k: Array in [["CDO", "◄►"], ["CDC", "►◄"], ["CAL", "ALLARME"]]:
		text(named["P__" + k[0]], k[1], Vector3(-0.0086, 0, 0), 0.012 if k[0] != "CAL" else 0.005, Color(0.03, 0.03, 0.03), false, Vector3(0, -PI / 2, 0))
	_panel_signs()
	text(named["nameplate"], "Shipler  SV-39\n630 kg  1,0 m/s  i=39", Vector3(0, 0, 0.0018), 0.008, Color(0.05, 0.05, 0.05))
	text(named["P__MOTOR"], "MOT 3~ 5,5 kW\n400V 12A 1440/min", Vector3(0, 0.0, -0.22), 0.012, Color(0.9, 0.9, 0.9), false, Vector3(0, PI, 0))
	text(self, "SALA MACCHINA\nVietato l'accesso", mr + Vector3(-1.13, 1.78, 0.68), 0.035, Color(0.05, 0.05, 0.05), false, Vector3(0, -PI / 2, 0)).reparent(doors["N_mrdoor"].node, true)

## Scritte del quadro e delle pulsantiere di servizio, uguali in tutti gli impianti.
func _panel_signs() -> void:
	labels.lcd = text(named["mk_lcd"], "", Vector3(0, 0.0, 0.001), 0.0088, Color(0.35, 1.6, 0.75), true)
	labels.vf = text(named["mk_vf"], "", Vector3(0, 0, 0.001), 0.012, Color(0.35, 1.6, 0.75), true)
	var pd: Node3D = named["P__PDOOR"]
	text(pd, "Shipler", Vector3(0.56, 1.665, 0.0205), 0.034, Color(0.06, 0.16, 0.32))
	text(pd, "QUADRO DI MANOVRA  400 V", Vector3(0.56, 1.60, 0.0185), 0.015, Color(0.08, 0.08, 0.08))
	text(pd, "⚡", Vector3(0.28, 1.55, 0.0195), 0.10, Color(0.03, 0.03, 0.03))
	for id in ["QS", "F1", "FC", "FL", "F110", "F24", "SWC", "SWS", "T1", "PSU"]:
		text(named["P__" + id], id, Vector3(0, -0.0505, 0.034), 0.0085, Color(0.05, 0.05, 0.05)).visibility_range_end = 3.0
	for k: Array in [["JREC", "ISP", 0.036], ["BRU", "SU", 0.030], ["BRD_", "GIÙ", -0.030], ["JHC", "STOP", 0.036]]:
		text(car, k[1], named["P__" + k[0]].position + Vector3(0, k[2], 0.0), 0.012, Color(0.05, 0.05, 0.05))

# ------------------------------------------------------------------ fili e morsetti

static func tube(pts: PackedVector3Array, r: float, seg := 7) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3.ZERO
	var l := 0.0
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if up == Vector3.ZERO:
			up = d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
		up = (up - d * up.dot(d)).normalized()
		var sd := d.cross(up)
		if i > 0:
			l += pts[i].distance_to(pts[i - 1])
		for k in seg + 1:
			var a := TAU * k / seg
			var n := up * cos(a) + sd * sin(a)
			st.set_normal(n)
			st.set_uv(Vector2(float(k) / seg, l))
			st.add_vertex(pts[i] + n * r)
	for i in pts.size() - 1:
		for k in seg:
			var a := i * (seg + 1) + k
			for q in [a, a + seg + 1, a + 1, a + 1, a + seg + 1, a + seg + 2]:
				st.add_index(q)
	return st.commit()

static func curve(a: Vector3, da: Vector3, b: Vector3, db: Vector3, n := 10) -> PackedVector3Array:
	var o := PackedVector3Array()
	for i in n + 1:
		o.append(a.bezier_interpolate(a + da, b + db, b, float(i) / n))
	return o

func node_color(n: String) -> Color:
	n = n.get_slice(":", n.get_slice_count(":") - 1)
	if n == "PE": return Color(0.25, 0.55, 0.10)
	if n in ["N", "NC"]: return Color(0.10, 0.30, 0.75)
	if n.begins_with("P24") or n.begins_with("LP") or n in ["CPP", "BP"]: return Color(0.72, 0.05, 0.04)
	if n.begins_with("M0") or n.begins_with("LM") or n == "CPM": return Color(0.03, 0.07, 0.35)
	if n.begins_with("DATA") or n.begins_with("LD") or n == "CPD": return Color(0.55, 0.25, 0.65)
	if n.begins_with("K") and not n in ["KSEC", "KSEI", "KLC", "KLV", "KSUI", "KSOI", "KSU1", "KSO1"]: return Color(0.90, 0.38, 0.04)
	if n[0] in ["L", "U", "W", "T", "M"] and n.right(1) in ["1", "2", "3"]: return [Color(0.22, 0.11, 0.06), Color(0.04, 0.04, 0.04), Color(0.42, 0.42, 0.43)][int(n.right(1)) - 1]
	return Color(0.80, 0.80, 0.78)

func term_part(n: String) -> Part:
	if not terms.has(n):
		var p := Part.new()
		p.id = "X:" + n
		p.kind = "term"
		p.node = n
		p.name = "Morsetto " + n
		p.desc = "Punto di misura e di ponticello. Con il multimetro si appoggiano i puntali, con i ponticelli si collega a un altro morsetto."
		terms[n] = p
	return terms[n]

func add_wire(id: String, parent: Node3D, pts: PackedVector3Array, r := 0.0022, col = null) -> void:
	var p := sim.P(id)
	var mat := Mats.color(col if col != null else node_color(p.node.trim_suffix("~")), 0.38)
	var a := MeshInstance3D.new()
	a.mesh = tube(pts, r)
	a.material_override = mat
	parent.add_child(a)
	_pick_wire(a, p, pts, r)
	var cut := MeshInstance3D.new()
	var n := pts.size()
	var half := int(n * 0.45)
	var p1 := pts.slice(0, maxi(half, 2))
	var p2 := pts.slice(mini(half + 2, n - 2))
	var am := tube(p1, r)
	p2[0] += Vector3(0.006, -0.004, 0.012)
	var m2 := tube(p2, r)
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m2.surface_get_arrays(0))
	cut.mesh = am
	cut.material_override = mat
	parent.add_child(cut)
	_pick_wire(cut, p, pts, r)
	var off := MeshInstance3D.new()
	var po := pts.duplicate()
	for i in n:
		var k := 1.0 - float(i) / (n - 1)
		po[i] += (Vector3(0.010, -0.018, 0.012)) * k * k
	off.mesh = tube(po, r)
	off.material_override = mat
	parent.add_child(off)
	_pick_wire(off, p, pts, r)
	for m in [a, cut, off]:
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		m.layers = V_LIFT
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if r > 0.003 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 9.0
	if not wires.has(id):
		wires[id] = []
	wires[id].append([a, cut, off])

## I fili corti si prendono con una scatola; quelli lunghi e curvi con una catena di scatolette lungo il percorso.
func _pick_wire(mi: MeshInstance3D, p: Part, pts: PackedVector3Array, r: float) -> void:
	pick(mi, p, 0.0035)
	var sz := mi.mesh.get_aabb().size
	var lens := [sz.x, sz.y, sz.z]
	lens.sort()
	if lens[1] < 0.12:
		return
	var a: Area3D = mi.get_child(mi.get_child_count() - 1)
	a.get_child(0).free()
	var n := pts.size()
	var st := maxi(1, n / 9)
	for i in range(0, n - 1, st):
		var u := pts[i]
		var v := pts[mini(i + st, n - 1)]
		var c := CollisionShape3D.new()
		var w := maxf(r + 0.004, 0.007) * 2.0
		c.shape = box_shape(Vector3(w, u.distance_to(v) + 0.004, w))
		var d := (v - u).normalized()
		var x := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
		c.transform = Transform3D(Basis(x, d, x.cross(d)), (u + v) * 0.5)
		a.add_child(c)

## Morsettiera: ogni voce e' [nodo, filo o "", etichetta opzionale].
func strip(parent: Node3D, org: Vector3, u: Vector3, up: Vector3, items: Array, pitch := 0.0195, depth := 0.036) -> void:
	var n := u.cross(up).normalized()
	var bas := Basis(u, up, n)
	var bm := BoxMesh.new()
	bm.size = Vector3(pitch * 0.92, 0.052, depth)
	var sc := CylinderMesh.new()
	sc.top_radius = 0.0034
	sc.bottom_radius = 0.0034
	sc.height = 0.002
	sc.radial_segments = 12
	sc.rings = 1
	var w := pitch * (items.size() - 1)
	for i in items.size():
		var it: Array = items[i]
		var c := node_color(it[0])
		var pos := org + u * (i * pitch - w * 0.5) + n * depth * 0.5
		var t := MeshInstance3D.new()
		t.mesh = bm
		var grey := Color(0.60, 0.60, 0.58)
		t.material_override = Mats.color(Color(0.16, 0.33, 0.70) if it[0] in ["N", "NC"] else (Color(0.42, 0.62, 0.12) if it[0] == "PE" else (Color(0.86, 0.46, 0.12) if c.r > 0.85 and c.g < 0.5 else grey)), 0.45)
		t.transform = Transform3D(bas, pos)
		t.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		t.layers = V_LIFT
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.visibility_range_end = 9.0
		parent.add_child(t)
		pick(t, term_part(it[0]), 0.0)
		for y in [0.015, -0.015]:
			var s := MeshInstance3D.new()
			s.mesh = sc
			s.material_override = Mats.get_mat("steel")
			s.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, y, depth * 0.5))
			s.visibility_range_end = 3.0
			s.layers = V_LIFT
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			t.add_child(s)
		var l := text(t, it[2] if it.size() > 2 else it[0], Vector3(0, 0, depth * 0.5 + 0.0006), 0.0052, Color(0.03, 0.03, 0.03))
		l.visibility_range_end = 1.8
		if it[1] != "":
			var a := pos - up * 0.018 + n * (depth * 0.5 + 0.001)
			var b := pos - up * 0.085 + n * -0.004
			add_wire(it[1], parent, curve(a, n * 0.018 - up * 0.012, b, up * 0.03 + n * 0.022, 9))

func _wiring() -> void:
	_panel_strips()
	_car_strips()
	_panel_leads((named["mk_strip0"] as Node3D).get_parent())
	_field_wires()

## Tre file di morsetti nel quadro.
func _panel_strips() -> void:
	var pr := (named["mk_strip0"] as Node3D).get_parent() as Node3D
	var u := Vector3.RIGHT
	var y := Vector3.UP
	strip(pr, named["mk_strip0"].position, u, y, [["L1", ""], ["L2", ""], ["L3", ""], ["N", "W_N"], ["PE", ""], ["U1", ""], ["U2", ""], ["U3", ""], ["M1", ""], ["M2", ""], ["M3", ""], ["W1", ""], ["W2", ""], ["W3", ""],
		["TA1", "W_M1"], ["TA2", "W_M2"], ["TA3", "W_M3"], ["B1", ""], ["B2", "W_BR"], ["C1", ""], ["LX", ""], ["LS", ""], ["K0", ""], ["K1", ""], ["K2", "W_JHM"], ["K2G" if sim.pl.grip else "K3", "W_KBV"], ["K4", "W_KSSBV"], ["K5", "W_JHSG"], ["K6", "W_KP"], ["K7", "W_KNEU"], ["K8", "W_KNEO"],
		["K12", "TC_K11"], ["KV0", "TC_K18", "K18"], ["K21", "TC_K20"], ["KSH1", ""], ["KSH2", "W_SHC"], ["KSB1", ""], ["KSB2", "W_SBC"]])
	strip(pr, named["mk_strip1"].position, u, y, [["P24R", ""], ["P24", ""], ["M0", "W_M0"], ["BP", "W_BRD"], ["DATA", ""], ["ISH", ""], ["ISB", ""], ["IKB", ""], ["KB1", "W_KB"], ["ITH", ""], ["TH1", "W_TH"], ["EN1", "W_EN"], ["KSUI", ""], ["KSU1", "W_KSU"], ["KSOI", ""], ["KSO1", "W_KSO"],
		["VE1", ""], ["VEN", "W_VE"], ["VU1", ""], ["VUP", "W_VU"], ["VD1", ""], ["VDN", "W_VD"], ["VR1", ""], ["VR2", "W_VR"], ["RSTI", ""]])
	strip(pr, named["mk_strip2"].position, u, y, [["P24", "TC_P"], ["M0", "TC_M"], ["DATA", "TC_D"], ["K8", "TC_K8"], ["LC0", "TC_L"], ["N", "TC_N"], ["C1", "TC_DL"], ["DO", "TC_DO"], ["DC", "TC_DC"], ["PHC", "TC_PH"], ["KSEI", "TC_KSE"], ["REC", "TC_REC"], ["RUP", "TC_RUP"], ["RDN", "TC_RDN"], ["KLV", "TC_KL"],
		["P24", "RIS%dP" % top], ["M0", "RIS%dM" % top], ["DATA", "RIS%dD" % top], ["K12", "", "K12"]])

func _car_strips(cop := Vector3(0.6135, 0.82, 0.5)) -> void:
	var u := Vector3.RIGHT
	var y := Vector3.UP
	strip(car, named["mk_xbox"].position + Vector3(0, 0, -0.06), u, Vector3.FORWARD, [["K9", "TC_K8"], ["K11", "TC_K11"], ["K19", "TC_K18"], ["K20", "TC_K20"], ["P24C", "TC_P"], ["M0C", "TC_M"], ["DATAC", "TC_D"], ["LC", "TC_L"], ["NC", "TC_N"], ["DL", "TC_DL"], ["DOC", "TC_DO"], ["DCC", "TC_DC"], ["PHCC", "TC_PH"], ["KSEC", "TC_KSE"], ["RECC", "TC_REC"], ["RUPC", "TC_RUP"], ["RDNC", "TC_RDN"], ["KLC", "TC_KL"]])
	strip(car, named["mk_xbox"].position + Vector3(-0.10, 0, 0.055), u, Vector3.FORWARD, [["LC1", "W_LC"], ["DLA", "W_DOP"], ["K10", "W_JHC"], ["K11", "W_KF"], ["K20", "W_KTC"]])
	strip(car, cop, Vector3.BACK, y, [["CPP", "W_CP"], ["CPM", "W_CM"], ["CPD", "W_CD"]], 0.024, 0.026)

## Morsetti e fili di un piano: scatola nel vano e pulsantiera.
func _floor_strips(i: int) -> void:
	var r := (named["mk_jbox%d" % i] as Node3D).get_parent() as Node3D
	strip(r, named["mk_jbox%d" % i].position, Vector3.BACK, Vector3.UP, [["P24_%d" % i, "RIS%dP" % i, "+24"], ["M0_%d" % i, "RIS%dM" % i, "0V"], ["DATA_%d" % i, "RIS%dD" % i, "BUS"], ["K12" if i == top else "KV%d" % (i + 1), "", "KV+"], ["KV%d" % i, "W_KV%dC" % i, "KV-"]], 0.036, 0.034)
	var k := 0
	for w: Array in [["LP%d", "P"], ["LM%d", "M"], ["LD%d", "D"]]:
		var x := lcov_org.x - 0.024 + 0.024 * k
		var tn: String = w[0] % i
		var t := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.018, 0.016, 0.014)
		t.mesh = bx
		t.material_override = Mats.color(Color(0.05, 0.42, 0.16), 0.42)
		t.position = Vector3(x, 1.10 - 0.072, 1.288)
		r.add_child(t)
		pick(t, term_part(tn), 0.0)
		add_wire("LW%d%s" % [i, w[1]], r, curve(Vector3(x, 1.024, 1.294), Vector3(0, -0.02, 0.012), Vector3(lcov_org.x + 0.008 * (k - 1), 0.978, 1.264), Vector3(0, 0.02, 0.01)))
		k += 1
	var o: Vector3 = (named["P__KV%dC" % i] as Node3D).position
	add_wire("W_KV%dC" % i, (named["P__KV%dC" % i] as Node3D).get_parent(), curve(o + Vector3(-0.028, 0.0, -0.01), Vector3(-0.03, 0.02, -0.02), o + Vector3(-0.20, 0.10, 0.0), Vector3(0.06, 0, 0)), 0.0026)

## Capi lato apparecchio: macchina, vano, tetto di cabina.
func _field_wires() -> void:
	for i in fy.size():
		_floor_strips(i)
	var pr := (named["mk_strip0"] as Node3D).get_parent() as Node3D
	var mroom := (named["frame"] as Node3D).get_parent() as Node3D
	for i in 3:
		var x := 0.40 + 0.04 * i
		add_wire("W_M%d" % (i + 1), mroom, curve(Vector3(x + 0.06, 0.70, 0.61 + 0.02 * i), Vector3(0.16, 0.02, 0), Vector3(0.80 + 0.012 * i, 0.02, 0.62 + 0.012 * i), Vector3(0, 0.35, 0), 16), 0.0048)
	add_wire("W_TH", mroom, curve(Vector3(0.535, 0.745, 0.645), Vector3(0.10, 0.04, 0), Vector3(0.84, 0.02, 0.67), Vector3(0, 0.35, 0), 14), 0.0024, Color(0.8, 0.8, 0.78))
	add_wire("W_BR", mroom, curve(Vector3(0.52, 0.86, 0.35), Vector3(0.14, 0.06, 0), Vector3(0.80, 0.02, 0.40), Vector3(0, 0.45, 0), 16), 0.0034, Color(0.05, 0.05, 0.05))
	add_wire("W_KB", mroom, curve(Vector3(0.695, 0.68, 0.34), Vector3(0.08, 0, 0), Vector3(0.83, 0.02, 0.42), Vector3(0, 0.35, 0), 14), 0.0024, Color(0.8, 0.8, 0.78))
	add_wire("W_EN", mroom, curve(Vector3(0.44, 0.51, -0.455), Vector3(0, -0.08, -0.10), Vector3(0.74, 0.02, -0.40), Vector3(0, 0.3, 0), 14), 0.0026, Color(0.12, 0.12, 0.12))
	add_wire("W_KBV", mroom, curve(Vector3(-0.71, 0.51, -0.25), Vector3(0.05, -0.08, 0.02), Vector3(-0.66, 0.02, -0.12), Vector3(0, 0.25, 0), 12), 0.0026)
	add_wire("W_JHM", pr, curve(Vector3(0.40, 0.815, 0.085), Vector3(0, -0.02, 0.01), Vector3(0.42, 0.735, 0.07), Vector3(0, 0.03, 0.01)))
	_app_wires([["W_JHC", car, "P__JHC", Vector3(0.05, -0.02, -0.03), Vector3(0.12, -0.60, -0.10)], ["W_KF", car, "P__KF", Vector3(0.0, -0.04, 0), Vector3(0.10, -0.19, 0.02)],
			["W_KTC", car, "P__KTC", Vector3(-0.03, 0.0, -0.01), Vector3(-0.12, -0.02, -0.10)], ["W_KP", self, "P__KP", Vector3(0, -0.04, 0), Vector3(-0.10, -0.53, 0.05)],
			["W_KSSBV", self, "P__KSSBV", Vector3(0, 0.035, 0), Vector3(-0.03, 0.45, 0.10)], ["W_JHSG", self, "P__JHSG", Vector3(-0.01, 0.05, 0), Vector3(-0.02, 0.40, 0.03)],
			["W_KNEU", self, "P__KNEU", Vector3(0.01, 0.045, 0), Vector3(0.04, 0.30, 0.05)], ["W_KNEO", self, "P__KNEO", Vector3(0.01, 0.045, 0), Vector3(0.04, 0.30, 0.05)],
			["W_KSU", self, "P__KSU", Vector3(0.01, 0.045, 0), Vector3(0.04, 0.30, 0.05)], ["W_KSO", self, "P__KSO", Vector3(0.01, 0.045, 0), Vector3(0.04, 0.30, 0.05)]])
	add_wire("W_LC", car, curve(Vector3(0.12, 2.20, -0.25), Vector3(0, 0.05, 0.05), Vector3(0.05, 2.20, 0.30), Vector3(0, 0.05, -0.1)), 0.0026)
	add_wire("W_DOP", car, curve(Vector3(0.20, 2.22, 0.82), Vector3(0, -0.02, -0.08), Vector3(0.18, 2.20, -0.10), Vector3(0, 0.04, 0.2), 14), 0.0034, Color(0.05, 0.05, 0.05))

## Fili corti da un contatto: [filo, genitore, mesh, attacco, arrivo].
func _app_wires(list: Array) -> void:
	for w: Array in list:
		var o: Vector3 = (named[w[2]] as Node3D).position
		add_wire(w[0], w[1], curve(o + w[3], Vector3(0, signf(w[4].y) * 0.08, 0.02), o + w[4], Vector3(0, -signf(w[4].y) * 0.08, 0), 12), 0.0026)

## Fili fra gli apparecchi del quadro e le canaline.
func _panel_leads(pr: Node3D) -> void:
	var pos := {}      # "apparecchio:nodo" -> [partenza, arrivo, direzione, raggio]
	var up := Vector3.UP
	var row := func(o: String, x: float, ns: Array, top: bool, pitch := 0.0, r := 0.0022):
		for k in ns.size():
			var q := x + (k - (ns.size() - 1) * 0.5) * pitch
			pos[o + ":" + ns[k]] = [Vector3(q, 1.664 if top else 1.576, 0.096), Vector3(q, 1.781 if top else 1.454, 0.062), up if top else -up, r]
	row.call("QS", -0.42, ["L1", "L2", "L3"], true, 0.0267, 0.0032); row.call("QS", -0.42, ["U1", "U2", "U3"], false, 0.0267, 0.0032)
	row.call("F1", -0.325, ["U1", "U2", "U3"], true, 0.018, 0.0032); row.call("F1", -0.325, ["M1", "M2", "M3"], false, 0.018, 0.0032)
	row.call("FC", -0.265, ["U1"], true); row.call("FC", -0.265, ["C1"], false); row.call("FL", -0.235, ["L1"], true); row.call("FL", -0.235, ["LX"], false)
	row.call("F110", -0.19, ["K0"], true); row.call("F110", -0.19, ["K1"], false); row.call("F24", -0.155, ["P24R"], true); row.call("F24", -0.155, ["P24"], false)
	row.call("SWC", -0.10, ["LX"], true); row.call("SWC", -0.10, ["LC0"], false); row.call("SWS", -0.06, ["LX"], true); row.call("SWS", -0.06, ["LS"], false)
	for q: Array in [["T1:C1", 0.135], ["T1:N", 0.151], ["T1:K0", 0.180]]:
		pos[q[0]] = [Vector3(q[1], 1.680, 0.105), Vector3(q[1], 1.781, 0.062), up, 0.0022]
	for q: Array in [["PSU:C1", 0.305], ["PSU:N", 0.321], ["PSU:P24R", 0.365]]:
		pos[q[0]] = [Vector3(q[1], 1.683, 0.130), Vector3(q[1], 1.781, 0.062), up, 0.0022]
	# questi escono dal bordo anteriore e girano davanti all'apparecchio, cosi' restano raggiungibili
	for i in 3:
		pos["VF:M%d" % (i + 1)] = [Vector3(-0.440 + 0.032 * i, 1.020, 0.206), Vector3(-0.440 + 0.032 * i, 0.985, 0.083), Vector3(0, -0.6, 0.5), 0.0034, 0.09]
		pos["VF:W%d" % (i + 1)] = [Vector3(-0.306 + 0.032 * i, 1.020, 0.206), Vector3(-0.306 + 0.032 * i, 0.985, 0.083), Vector3(0, -0.6, 0.5), 0.0034, 0.09]
		pos["SH:W%d" % (i + 1)] = [Vector3(-0.413 + 0.022 * i, 0.890, 0.112), Vector3(-0.413 + 0.022 * i, 0.956, 0.064), up, 0.0032]
		pos["SH:TA%d" % (i + 1)] = [Vector3(-0.413 + 0.022 * i, 0.822, 0.112), Vector3(-0.413 + 0.022 * i, 0.742, 0.080), Vector3(0, -0.4, 0.8), 0.0032, 0.055]
	pos["SH:B1"] = [Vector3(-0.347, 0.890, 0.112), Vector3(-0.347, 0.956, 0.064), up, 0.0022]
	pos["SH:B2"] = [Vector3(-0.347, 0.822, 0.112), Vector3(-0.347, 0.742, 0.080), Vector3(0, -0.4, 0.8), 0.0022, 0.055]
	pos["SB:M1"] = [Vector3(-0.253, 0.890, 0.112), Vector3(-0.253, 0.956, 0.064), up, 0.0022]
	pos["SB:B1"] = [Vector3(-0.253, 0.822, 0.112), Vector3(-0.253, 0.742, 0.080), Vector3(0, -0.4, 0.8), 0.0022, 0.055]
	pos["SHC:KSH2"] = [Vector3(-0.330, 0.797, 0.100), Vector3(-0.318, 0.744, 0.064), Vector3(0.8, -0.2, 0.3), 0.0018]
	pos["SBC:KSB2"] = [Vector3(-0.170, 0.797, 0.100), Vector3(-0.158, 0.744, 0.064), Vector3(0.8, -0.2, 0.3), 0.0018]
	var a := ["KSH1", "KSB1", "K21", "KV0", "K12", "DO", "DC", "VE1", "VU1", "VD1", "DATA"]
	var b := ["ISH", "ISB", "IKB", "ITH", "KSUI", "KSOI", "PHC", "KSEI", "REC", "RUP", "RDN", "KLV"]
	for k in a.size():
		var x := -0.045 + 0.043 * k
		pos["BRD:" + a[k]] = [Vector3(x, 1.380, 0.066), Vector3(x + 0.004, 1.416, 0.060), Vector3(0, 0.7, 0.7), 0.0017]
	for k in b.size():
		var x := -0.048 + 0.0395 * k
		pos["BRD:" + b[k]] = [Vector3(x, 1.030, 0.066), Vector3(x + 0.004, 0.994, 0.060), Vector3(0, -0.7, 0.7), 0.0017]
	for l: Array in sim.leads:
		var q: Array = pos[l[0] + ":" + l[1]]
		var d: float = (q[0] as Vector3).distance_to(q[1])
		add_wire(l[2], pr, curve(q[0], (q[2] as Vector3) * d * 0.35 + Vector3(0, 0, 0.006), q[1], Vector3(0, -signf((q[1] - q[0]).y) * d * 0.4 if q.size() < 5 else 0.0, q[4] if q.size() > 4 else 0.012), 10), q[3])

# ------------------------------------------------------------------ funi

func _rope_mat() -> ShaderMaterial:
	if overlay_rope == null:
		overlay_rope = ShaderMaterial.new()
		overlay_rope.shader = load("res://game/rope.gdshader")
	return overlay_rope

func _seg(parent: Node3D, r: float, id := "") -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var pts := PackedVector3Array([Vector3(0, -0.5, 0), Vector3(0, 0.5, 0)])
	m.mesh = tube(pts, r, 10)
	m.material_override = _rope_mat()
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	m.layers = V_LIFT
	parent.add_child(m)
	if id != "":
		var a := Area3D.new()
		a.collision_layer = L_PICK
		a.collision_mask = 0
		a.monitoring = false
		a.monitorable = false
		a.set_meta("part", sim.P(id))
		a.set_meta("mesh", m)
		var c := CollisionShape3D.new()
		c.shape = box_shape(Vector3(r * 2 + 0.006, 1.0, r * 2 + 0.006))
		a.add_child(c)
		m.add_child(a)
		if not nodes.has(id):
			nodes[id] = []
		nodes[id].append(m)
	return m

func _span(m: MeshInstance3D, x: float, z: float, y0: float, y1: float, travel: float) -> void:
	var l := maxf(absf(y1 - y0), 0.01)
	m.position = Vector3(x, (y0 + y1) * 0.5, z)
	m.scale = Vector3(1, l, 1)
	m.set_instance_shader_parameter("len", l)
	m.set_instance_shader_parameter("travel", travel)

func _ropes() -> void:
	var sy := 20.78
	for i in 5:
		var x := -0.052 + 0.026 * i
		var pts := PackedVector3Array()
		for k in 25:
			var a := deg_to_rad(139.9) * k / 24.0
			pts.append(Vector3(x, sy + 0.2615 * sin(a), -0.11 + 0.2615 * cos(a)))
		for k in 9:
			var a := deg_to_rad(lerpf(139.9, 180.0, k / 8.0))
			pts.append(Vector3(x, 20.2 + 0.192 * sin(a), -0.69 + 0.192 * cos(a)))
		var arc := MeshInstance3D.new()
		arc.mesh = tube(pts, 0.0055, 10)
		arc.material_override = _rope_mat()
		arc.layers = V_LIFT
		add_child(arc)
		pick(arc, sim.P("ROPE%d" % i))
		# spezzoni che restano appesi dopo un taglio
		var stub := MeshInstance3D.new()
		stub.mesh = tube(curve(Vector3(x, 2.93, 0.15), Vector3(0, 0.3, 0), Vector3(x * 4.0, 2.76, 0.42 - 0.02 * i), Vector3(0, 0.5, 0.05), 18), 0.0055, 8)
		stub.material_override = _rope_mat()
		stub.visible = false
		stub.layers = V_LIFT
		car.add_child(stub)
		pick(stub, sim.P("ROPE%d" % i))
		ropes.append([_seg(self, 0.0055, "ROPE%d" % i), _seg(self, 0.0055, "ROPE%d" % i), arc, stub, x])
	for z in [-0.25, -0.55]:
		gov_ropes.append(_seg(self, 0.0034, "GROPE"))
	_flat_cable(0.16)

## Cavo flessibile piatto: due tratti verticali e l'ansa in basso.
func _flat_cable(rr: float) -> void:
	var mat := Mats.color(Color(0.03, 0.03, 0.035), 0.55)
	for k in ["a", "b"]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.006, 1.0, 0.075)
		m.mesh = b
		m.material_override = mat
		m.layers = V_LIFT
		add_child(m)
		var a := Area3D.new()
		a.collision_layer = L_PICK
		a.collision_mask = 0
		a.monitoring = false
		a.monitorable = false
		a.set_meta("part", sim.P("TCABLE"))
		a.set_meta("mesh", m)
		var c := CollisionShape3D.new()
		c.shape = box_shape(Vector3(0.02, 1.0, 0.08))
		a.add_child(c)
		m.add_child(a)
		nodes.get_or_add("TCABLE", []).append(m)
		tcable[k] = m
	var u := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 17:
		var a := PI + PI * k / 16.0
		for q: Array in [[rr + 0.003, -0.0375], [rr + 0.003, 0.0375], [rr - 0.003, 0.0375], [rr - 0.003, -0.0375], [rr + 0.003, -0.0375]]:
			st.set_uv(Vector2.ZERO)
			st.add_vertex(Vector3(cos(a) * q[0], sin(a) * q[0], q[1]))
	for k in 16:
		for q in 4:
			var i := k * 5 + q
			for j in [i, i + 1, i + 5, i + 1, i + 6, i + 5]:
				st.add_index(j)
	st.generate_normals()
	u.mesh = st.commit()
	var um: StandardMaterial3D = mat.duplicate()
	um.cull_mode = BaseMaterial3D.CULL_DISABLED
	u.material_override = um
	u.layers = V_LIFT
	add_child(u)
	tcable.u = u

# ------------------------------------------------------------------ luci e ambiente

func _lamp_unique(id: String, mname: String) -> void:
	for mi: MeshInstance3D in nodes.get(id, []):
		for s in mi.mesh.get_surface_count():
			var o := mi.mesh.surface_get_material(s)
			if o and o.resource_name.begins_with(mname):
				var m := Mats.get_mat(mname).duplicate() as StandardMaterial3D
				mi.set_surface_override_material(s, m)
				mats_lamp[id] = m

func _area(parent: Node3D, pos: Vector3, size: Vector2, col: Color, e: float, rng: float, casters := V_SHELL | V_DOOR) -> Light3D:
	var l := AreaLight3D.new()
	l.area_size = size
	l.area_range = rng
	l.light_color = col
	l.light_energy = e
	l.position = pos
	l.rotation.x = -PI / 2
	l.shadow_enabled = true
	l.shadow_bias = 0.03
	l.shadow_caster_mask = casters
	l.light_volumetric_fog_energy = 0.5
	parent.add_child(l)
	return l

func _omni(parent: Node3D, pos: Vector3, col: Color, e: float, rng: float, sz := 0.05, casters := V_SHELL) -> Light3D:
	var l := OmniLight3D.new()
	l.omni_range = rng
	l.omni_attenuation = 1.2
	l.light_color = col
	l.light_energy = e
	l.light_size = sz
	l.position = pos
	l.shadow_enabled = true
	l.shadow_bias = 0.04
	l.shadow_caster_mask = casters
	parent.add_child(l)
	return l

## Luce rimbalzata da pavimento e pareti: senza ombre ne' riflessi, costa quasi nulla.
func _fill(parent: Node3D, pos: Vector3, col: Color, rng: float, mask: int) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.omni_range = rng
	l.omni_attenuation = 0.8
	l.light_color = col
	l.light_energy = 0.0
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.light_cull_mask = mask
	l.position = pos
	l.visible = false
	parent.add_child(l)
	return l

func _lights() -> void:
	for i in 6:
		var fl := []
		for q: Vector2 in [Vector2(-1.8, 4.8), Vector2(4.6, 4.6), Vector2(4.6, -1.4)]:
			fl.append(_fill(self, Vector3(q.x, fy[i] + 0.35, q.y), Color(1.0, 0.94, 0.86), 7.5, V_SHELL | V_DOOR))
		hall_fill.append(fl)
		var arr := []
		var y := fy[i] + (2.79 if i < 5 else 2.99)
		for q: Vector2 in [Vector2(0.2, 3.1), Vector2(-3.2, 3.6), Vector2(-1.4, 6.4), Vector2(2.6, 6.2), Vector2(6.2, 4.4), Vector2(3.9, 0.4), Vector2(5.6, -2.6), Vector2(-4.9, -1.5)]:
			var pm := _put("panel_light", Vector3(q.x, y, q.y), 0.0)
			var key := "hall%d" % i
			if not mats_lamp.has(key):
				mats_lamp[key] = Mats.get_mat("lamp_hall").duplicate()
			_lampmat(pm, "lamp_hall", mats_lamp[key])
			arr.append(_area(self, Vector3(q.x, y - 0.02, q.y), Vector2(0.58, 0.58), Mats.EMIT.lamp_hall, 2.9, 7.5))
		hall_lights.append(arr)
	for i in 12:
		var f := i / 2
		var mid := i % 2 == 1
		var y := fy[f] + 2.97 if not mid else (fy[f] + 3.2 + 1.6 - 0.19 if f < 4 else (19.8 if f == 4 else 22.57))
		var p := Vector3(-2.375, y, -3.5 if mid else 0.65)
		if f == 5 and not mid:
			p.y = 19.77
		var pm := _put("stair_light", p, 0.0)
		if not mats_lamp.has("stair"):
			mats_lamp["stair"] = Mats.get_mat("lamp_hall").duplicate()
			mats_lamp["stair"].emission_energy_multiplier = 5.0
		_lampmat(pm, "lamp_hall", mats_lamp["stair"])
		stair_lights.append(_omni(self, p - Vector3(0, 0.12, 0), Mats.EMIT.lamp_hall, 1.5, 6.0, 0.1))
	for i in 7:
		_lamp_unique("SLAMP%d" % i, "lamp_shaft")
		var q: Vector3 = (named["P__SLAMP%d" % i] as Node3D).position
		shaft_lights.append(_omni(self, q + Vector3(0.12, 0, 0), Mats.EMIT.lamp_shaft, 0.0, 5.5, 0.05, V_SHELL | V_DOOR | V_LIFT))
	for i in 2:
		_lamp_unique("MLAMP%d" % i, "lamp_mroom")
		var q: Vector3 = mr + (named["P__MLAMP%d" % i] as Node3D).position
		mr_lights.append(_area(self, q - Vector3(0, 0.06, 0), Vector2(0.1, 1.15), Mats.EMIT.lamp_mroom, 0.0, 7.5, V_SHELL | V_LIFT))
		_lamp_unique("LAMP%d" % i, "lamp_car%d" % i)
	car_light = _area(car, Vector3(0, 2.13, 0.40), Vector2(0.9, 0.6), Mats.EMIT.lamp_car0, 0.0, 4.0, V_DOOR | V_LIFT)
	car_emerg = _omni(car, Vector3(0.27, 2.08, -0.25), Mats.EMIT.lamp_emerg, 0.0, 3.0, 0.02, V_LIFT)
	car_fill = _fill(car, Vector3(0, 1.0, 0.18), Color(1.0, 0.95, 0.88), 2.6, V_LIFT | V_DOOR)
	var rp := ReflectionProbe.new()   # riflessi puliti sull'acciaio della cabina
	rp.size = Vector3(1.14, 2.2, 1.44)
	rp.position = Vector3(0, 1.08, 0.18)
	rp.origin_offset = Vector3(0, 0.25, 0)
	rp.box_projection = true
	rp.interior = true
	rp.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	rp.cull_mask = V_LIFT | V_DOOR
	rp.max_distance = 3.0
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	car.add_child(rp)
	probes.append(rp)
	var em := named["emerg"] as MeshInstance3D
	mats_lamp["emerg"] = Mats.get_mat("lamp_emerg").duplicate()
	_lampmat(em, "lamp_emerg", mats_lamp["emerg"])

func _lampmat(mi: MeshInstance3D, mname: String, m: Material) -> void:
	for s in mi.mesh.get_surface_count():
		var o := mi.mesh.surface_get_material(s)
		if o and o.resource_name.begins_with(mname):
			mi.set_surface_override_material(s, m)

func _environment() -> void:
	env = WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load("res://assets/tex/sky.hdr")
	sky.sky_material = pm
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.background_energy_multiplier = 1.0
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 1.0
	e.ambient_light_energy = 1.0
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.15
	e.glow_enabled = true
	e.glow_intensity = 0.45
	e.glow_bloom = 0.03
	e.glow_hdr_threshold = 1.3
	e.ssao_radius = 0.7
	e.ssao_intensity = 2.0
	e.ssr_max_steps = 96
	e.ssr_fade_in = 0.1
	e.ssil_radius = 3.0
	e.volumetric_fog_density = 0.004
	e.volumetric_fog_length = 24.0
	e.volumetric_fog_ambient_inject = 0.0
	e.volumetric_fog_sky_affect = 0.0
	env.environment = e
	var cam := CameraAttributesPractical.new()
	cam.auto_exposure_enabled = true
	cam.auto_exposure_scale = 0.34
	cam.auto_exposure_speed = 1.6
	cam.auto_exposure_min_sensitivity = 40.0
	cam.auto_exposure_max_sensitivity = 420.0
	env.camera_attributes = cam
	add_child(env)
	sun = DirectionalLight3D.new()
	var to_sun := Vector3(-0.562 * cos(deg_to_rad(47.9)), sin(deg_to_rad(47.9)), 0.827 * cos(deg_to_rad(47.9)))
	sun.look_at_from_position(to_sun * 50.0, Vector3.ZERO)
	sun.light_energy = 2.6
	sun.light_color = Color(1.0, 0.95, 0.87)
	sun.light_angular_distance = 0.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_bias = 0.03
	sun.shadow_caster_mask = V_SHELL
	add_child(sun)
	gi = VoxelGI.new()
	gi.size = Vector3(15.4, 25.6, 13.4)
	gi.position = Vector3(1, 10.7, 1.8)
	gi.subdiv = VoxelGI.SUBDIV_256
	add_child(gi)
	if ResourceLoader.exists("res://assets/gi.res") and not bake_mode:
		gi.data = load("res://assets/gi.res")

# ------------------------------------------------------------------ aggiornamento a ogni tick fisico

## true se il valore e' cambiato davvero: spostare un oggetto fermo costringe a rifare le ombre.
func _chg(k: String, v: float, eps := 1e-5) -> bool:
	if _st.has(k) and absf(_st[k] - v) < eps:
		return false
	_st[k] = v
	return true

func apply_state(force := false) -> void:
	if force:
		_st.clear()
	var y := sim.yc
	car_dy = y - prev_y
	prev_y = y
	var moved := _chg("y", y)
	if moved:
		car.position.y = y
		car_body.force_update_transform()
	var cwm := _chg("yw", sim.yw)
	if cwm:
		cw.position.y = sim.yw
	if _chg("as", sim.ang_sheave):
		var s1 := -sim.ang_sheave
		(named["P__SHEAVE"] as Node3D).rotation.x = wrapf(s1, -PI, PI)
		(named["P__SHAFT"] as Node3D).rotation.x = wrapf(s1, -PI, PI)
		(named["deflector"] as Node3D).rotation.x = wrapf(s1 * 0.26 / 0.19, -PI, PI)
	if _chg("am", sim.ang_motor, 1e-4):
		var a := wrapf(sim.ang_motor, -PI, PI)
		for n in ["P__WHEEL", "drum", "P__ENC"]:
			(named[n] as Node3D).rotation.z = a
	var gr := sim.P("GROPE").usable()
	if moved and gr:
		var g := wrapf(-y / 0.15, -PI, PI)
		(named["P__GOV"] as Node3D).rotation.x = g
		(named["gtens_wheel"] as Node3D).rotation.x = g
	# argano ribaltato
	var shb := sim.P("SHAFT").has("broken")
	sag = move_toward(sag, 1.0 if shb else 0.0, 0.03)
	if _chg("sag", sag):
		(named["P__SHEAVE"] as Node3D).position = Vector3(-0.03 * sag, 0.78 - 0.17 * sag, -0.11 + 0.05 * sag)
		(named["P__SHEAVE"] as Node3D).rotation.z = 0.28 * sag
	if _chg("bo", sim.brake_open):
		(named["P__BRK___2"] as Node3D).rotation.z = 0.022 * sim.brake_open
		(named["P__BRK___3"] as Node3D).rotation.z = -0.022 * sim.brake_open
	if _chg("lev", 1.0 if sim.P("BLEV").has("held") else 0.0):
		(named["P__BLEV"] as Node3D).rotation.x = -0.5 if sim.P("BLEV").has("held") else 0.0
	# porte
	if _chg("dp", sim.dp):
		var d := sim.dp * 0.41
		(named["P__CDOOR___L"] as Node3D).position.x = -d
		(named["P__CDOOR___R"] as Node3D).position.x = d
		(named["P__SKATE"] as Node3D).position.x = 0.10 + d
		car_shapes.dl.position.x = -0.21 - d
		car_shapes.dr.position.x = 0.21 + d
	for i in 6:
		if _chg("l%d" % i, sim.lp[i]):
			var l := sim.lp[i] * 0.41
			(named["P__LDOOR%d___L" % i] as Node3D).position.x = -l
			(named["P__LDOOR%d___R" % i] as Node3D).position.x = l
			land_bodies[i][0].position.x = -0.21 - l
			land_bodies[i][1].position.x = 0.21 + l
	for n in doors:
		var q: Dictionary = doors[n]
		if q.open != q.want:
			q.open = move_toward(q.open, q.want, 0.012)
			q.node.rotation.y = q.ang * smoothstep(0.0, 1.0, q.open)
	# funi
	var mask := 0
	for i in 5:
		if sim.P("ROPE%d" % i).usable():
			mask |= 1 << i
	var tc := sim.P("TCABLE").usable()
	mask |= (32 if shb else 0) | (64 if gr else 0) | (128 if tc else 0)
	var rm := _chg("mask", mask)
	if not (moved or cwm or rm):
		return
	for i in 5:
		var r: Array = ropes[i]
		var ok := (mask >> i) & 1 == 1
		if rm:
			r[0].visible = ok and not shb
			r[1].visible = ok and not shb
			r[2].visible = ok
			r[3].visible = not ok or shb
		if ok and not shb:
			_span(r[0], r[4], 0.15, y + 2.92, 20.78, -y)
			_span(r[1], r[4], -0.88, sim.yw + 2.33, 20.2, y)
			r[2].set_instance_shader_parameter("travel", y)
	for k in 2:
		gov_ropes[k].visible = gr
		if rm:
			_span(gov_ropes[k], -0.80, [-0.25, -0.55][k], -0.98, 20.42, 0.0)
		gov_ropes[k].set_instance_shader_parameter("travel", -y if k == 0 else y)
	# cavo flessibile
	var ytop := 9.4
	var ybot := (y - 0.32 + ytop - 11.6) * 0.5
	tcable.u.visible = tc
	tcable.b.visible = tc
	if tc:
		_cab(tcable.a, 0.58, ybot, y - 0.32)
		_cab(tcable.b, 0.90, ybot, ytop)
		tcable.u.position = Vector3(0.74, ybot, -0.42)
	else:
		_cab(tcable.a, 0.58, y - 1.6, y - 0.32)

func _cab(m: MeshInstance3D, x: float, y0: float, y1: float) -> void:
	m.position = Vector3(x, (y0 + y1) * 0.5, cab_z)
	m.scale = Vector3(1, maxf(y1 - y0, 0.05), 1)

func _set_led(n: String, on: bool) -> void:
	if _st.get("led" + n) == on:
		return
	_st["led" + n] = on
	leds[n][0].material_override = Mats.color(leds[n][1], 0.3, 0.0, 6.0) if on else Mats.color((leds[n][1] as Color).darkened(0.8), 0.3)

## Aggiornamento piu' lento: luci, spie, display, stato visivo.
func update_slow(dt: float, eye: Vector3) -> void:
	var gl := (sim.glow("LAMP0") + sim.glow("LAMP1")) * 0.5
	var flick := 1.0
	if sim.car_dmg > 0.3 and randf() < 0.2:
		flick = randf_range(0.2, 1.0)
	car_light.light_energy = 2.4 * gl * flick
	for i in 2:
		_emit("LAMP%d" % i, sim.glow("LAMP%d" % i) * 3.0 * flick)
		_emit("MLAMP%d" % i, sim.glow("MLAMP%d" % i) * 5.0)
		mr_lights[i].light_energy = sim.glow("MLAMP%d" % i) * 9.0
	var em := sim.emergency_light()
	car_emerg.light_energy = 0.35 if em else 0.0
	mats_lamp["emerg"].emission_energy_multiplier = 3.0 if em else 0.0
	_slow_lamps()
	if not probes.is_empty() and _chg("probe", roundf(gl * 4.0) + (10.0 if em else 0.0) + (100.0 if sim.dp > 0.5 else 0.0)):
		probes[0].position.y = 1.08 + randf() * 0.001   # ricattura i riflessi
	# spie e display
	var b := sim.board
	var bon := sim.board_on()
	_set_led("24V", sim.net.volt("P24", "M0") > 17.0)
	_set_led("KNE", bon and sim.net.volt("BRD:K12") > 70.0)
	_set_led("KV", bon and sim.net.volt("BRD:KV0") > 70.0)
	_set_led("KTC", bon and sim.net.volt("BRD:K21") > 70.0)
	_set_led("SH", bon and not sim.hi("ISH"))
	_set_led("SB", bon and not sim.hi("ISB"))
	_set_led("KSE", bon and sim.hi("KSEI"))
	_set_led("ERR", bon and b.code != "" and fmod(sim.time, 0.8) < 0.5)
	var arrow := "▲" if b.v_set > 0.02 else ("▼" if b.v_set < -0.02 else "")
	var fl := (sim.pl.names[b.floor_est()] if b.synced else "-") if b.code == "" else b.code
	_lab("car", arrow + fl if sim.cop_data() else ("--" if sim.cop_on() else ""))
	_lab("car2", "SOVRACCARICO" if b.code == "E12" else ("ISPEZIONE" if b.s == Board.S.INSP else ("FUORI SERVIZIO" if b.blocked else "")) if sim.cop_data() else "")
	_slow_floors(arrow + fl)
	var cd := sim.cop_data()
	for i in fy.size():
		_btn("C%d" % i, b.calls[i] and cd)
	_btn("CAL", sim.alarm())
	_lab("lcd", "%s\nPOS %s  %5.2fm\nv %+.2f  %s" % [Board.SNAME[b.s], fl, b.est, b.v_enc, b.code if b.code != "" else "OK"] if bon else "")
	var vfon := sim.P("VF").usable() and sim.net.volt("VF:M1", "N") > 100.0
	_lab("vf", ("%5.1f Hz\n%4.1f A" % [absf(sim.inv_f), sim.motor_i] if sim.inv_fault == "" else "ERR\n" + sim.inv_fault.left(9)) if vfon else "")
	# parti mobili minori
	_key("SHx", sim.P("SH").acting() and sim.P("SH").usable(), func(v): named["P__SH"].position.z = 0.127 if v else 0.136)
	_key("SBx", sim.P("SB").acting() and sim.P("SB").usable(), func(v): named["P__SB"].position.z = 0.127 if v else 0.136)
	for id in ["QS", "F1", "FC", "FL"]:
		_key(id, sim.P(id).st.get("on", true), func(v): named["LV_" + id].position.y = 1.632 if v else 1.608)
	for i in weights.size():
		weights[i].visible = i < sim.ballast
		weights[i].get_child(0).collision_layer = L_PICK if i < sim.ballast else 0
	var cwp: Dictionary = sim.P("CWT").props.MASS
	var nb := ceili(cw_blocks.size() * (cwp.val - cwp.min) / (cwp.max - cwp.min))
	_key("cwb", nb, func(v): for i in cw_blocks.size(): cw_blocks[i].visible = i < v)
	_lights_cull(eye)

func _slow_lamps() -> void:
	for i in 7:
		var g := sim.glow("SLAMP%d" % i)
		_emit("SLAMP%d" % i, g * 4.0)
		shaft_lights[i].light_energy = g * 1.3
	for i in 6:
		mats_lamp["hall%d" % i].emission_energy_multiplier = 3.2 if hall_on[i] else 0.0

func _slow_floors(txt: String) -> void:
	for i in fy.size():
		_floor_display(i, txt)

func _floor_display(i: int, txt: String) -> void:
	var on := sim.lop_data(i)
	var t := txt if on else ("--" if sim.lop_on(i) else "")
	_lab("h%d" % i, t)
	_lab("l%d" % i, t)
	if i < top: _btn("BU%d" % i, sim.board.up[i] and on)
	if i > 0: _btn("BD%d" % i, sim.board.dn[i] and on)

func _key(k: String, v, f: Callable) -> void:
	if _st.get("k" + k) != v:
		_st["k" + k] = v
		f.call(v)

func _emit(id: String, e: float) -> void:
	if mats_lamp.has(id):
		mats_lamp[id].emission_energy_multiplier = e

func _lab(k: String, t: String) -> void:
	if labels[k].text != t:
		labels[k].text = t

func _btn(id: String, on: bool) -> void:
	if _st.get("b" + id) == on or not nodes.has(id):
		return
	_st["b" + id] = on
	for mi: MeshInstance3D in nodes[id]:
		for s in mi.mesh.get_surface_count():
			var o := mi.mesh.surface_get_material(s)
			if o and o.resource_name.begins_with("button"):
				mi.set_surface_override_material(s, Mats.color(Color(1.0, 0.42, 0.10), 0.35, 0.0, 2.2) if on else Mats.get_mat(o.resource_name))

func _lit(l: Light3D, vis: bool, sh: bool) -> void:
	vis = vis and l.light_energy > 0.01 and not has_meta("nolamps")
	sh = sh and vis and not has_meta("nosh")
	if l.visible != vis: l.visible = vis
	if l.shadow_enabled != sh: l.shadow_enabled = sh

func _lights_cull(eye: Vector3) -> void:
	var inside := eye.x > -6.2 and eye.x < 8.2 and eye.z > -4.6 and eye.z < 8.2 and eye.y < 19.6
	var in_well := absf(eye.x) < 1.0 and absf(eye.z) < 1.1 and eye.y < 19.9
	var r := eye.y - sim.yc
	var in_car := in_well and r > 0.0 and r < 2.15
	var in_stair := eye.x < -1.15 and eye.x > -3.7 and eye.z < 1.3
	var ef := clampi(floori((eye.y - 0.2) / 3.2), 0, 5)
	var hatch := sim.P("HATCH").has("open")
	var gap := false           # si vede dentro il vano?
	for i in 6:
		var seen := sim.lp[i] > 0.02 and absf(eye.y - fy[i] - 1.5) < 2.5
		gap = gap or seen
		var near := inside and i == ef and not (in_well and not seen)
		for k in 8:
			var l: Light3D = hall_lights[i][k]
			var dd := Vector2(l.position.x - eye.x, l.position.z - eye.z).length()
			var on := hall_on[i] and near and (not in_stair or k in [0, 1])
			if in_well: on = on and k == 0
			_lit(l, on, dd < 4.2)
		for l: OmniLight3D in hall_fill[i]:
			l.light_energy = 0.55 if hall_on[i] else 0.0
			_lit(l, near and not in_stair, false)
	for i in 12:
		var l: Light3D = stair_lights[i]
		var dy := absf(l.position.y - eye.y)
		var near := inside and eye.x < 0.8 and not in_well or in_stair
		_lit(l, near and dy < (5.0 if in_stair else 2.6), in_stair and dy < 3.6)
	# dal piano il vano si vede solo se la cabina non e' li' davanti; da dentro la cabina solo dalla botola
	var here := absf(sim.yc - fy[ef]) < 1.0
	var see := (not in_car or hatch) if in_well else (gap and not here)
	for i in 7:
		var l: Light3D = shaft_lights[i]
		var dy := absf(l.position.y - eye.y)
		_lit(l, (see and dy < 8.0) or (eye.y > 19.9 and i == 6), see and dy < 3.6 and not in_car)
	for l: Light3D in mr_lights:
		_lit(l, eye.y > 19.3 and eye.x > -3.8 and eye.z < 4.0, true)
	_lit(car_light, in_car or (sim.dp > 0.02 and gap) or (in_well and hatch), in_car or eye.z < 4.0)
	_lit(car_emerg, in_car or gap, false)
	car_fill.light_energy = car_light.light_energy * 0.28
	_lit(car_fill, in_car or (sim.dp > 0.02 and gap), false)
	var far := 34.0 if inside else 90.0
	if sun.directional_shadow_max_distance != far:
		sun.directional_shadow_max_distance = far
	# dentro la cabina chiusa o nel vano il sole non arriva
	var sv := not (in_well and not gap) and not has_meta("nosun")
	if sun.visible != sv:
		sun.visible = sv

## Riflette lo stato di un componente sulla sua mesh.
func refresh(p: Part) -> void:
	if p.kind == "wire":
		for w: Array in wires.get(p.id, []):
			var k := 1 if p.has("cut") else (2 if p.has("off") else 0)
			for i in 3:
				w[i].visible = i == k
				for c in w[i].get_children():
					if c is Area3D:
						c.collision_layer = L_PICK if i == k else 0
		return
	var open := p.has("open")
	match p.id.rstrip("0123456789"):
		"PDOOR": _rot(p, Vector3(0, -2.05 if open else 0.0, 0))
		"HATCH":
			_rot(p, Vector3(0, 0, 1.75 if open else 0.0))
			car_shapes.hatch.set_deferred("disabled", open)
		"XBOX": _rot(p, Vector3(1.9 if open else 0.0, 0, 0))
		"JBOX": _rot(p, Vector3(0, 0, 1.7 if open else 0.0))
		"LCOV": _pivot(p, Vector3(0, -0.13, 0), Vector3(1.9 if open else 0.0, 0, 0), lcov_org)
		"CCOV": _pivot(p, Vector3(0, 0, ccov_piv), Vector3(0, 1.75 if open else 0.0, 0), ccov_org)
		"JREC": _rot(p, Vector3(0, 0, 0.0 if p.base else -0.8))
		"KBV": _rot(p, Vector3(0.35 if p.has("trip") else 0.0, 0, 0))
		"KF": _rot(p, Vector3(0.35 if p.has("trip") else 0.0, 0, 0))
		"MAG":
			_mag_pos(p)
			return
		"SWM", "SWC", "SWS": _rot(p, Vector3(0, 0, 0.0 if p.base else -0.12) if p.id == "SWM" else Vector3(0.0 if p.base else 0.12, 0, 0))
		"BOLT": named["P__" + p.id].position.y = bolt_y + (0.03 if p.has("loose") else 0.0)
	if p.kind == "stop":
		for mi: MeshInstance3D in nodes.get(p.id, []):
			mi.scale = Vector3.ONE if p.base else (Vector3(0.88, 1, 1) if p.id == "JHSG" else Vector3(1, 1, 0.86))
	if p.kind in ["rope", "grope", "harness"]:
		return
	for mi: MeshInstance3D in nodes.get(p.id, []):
		mi.transparency = 0.86 if p.has("removed") else (0.7 if p.has("cut") else 0.0)
		if p != hover_part:
			mi.material_overlay = overlay_burn if p.has("broken") else null

func _mag_pos(p: Part) -> void:
	named["P__" + p.id].position.y = fy[p.idx()] + 2.40 + p.pv("OFS") * 0.01

func _rot(p: Part, r: Vector3) -> void:
	for mi: Node3D in nodes.get(p.id, []):
		mi.rotation = r

func _pivot(p: Part, piv: Vector3, r: Vector3, org: Vector3) -> void:
	for mi: Node3D in nodes.get(p.id, []):
		var b := Basis.from_euler(r)
		mi.transform = Transform3D(b, org + piv - b * piv)

func set_hover(p: Part) -> void:
	if p == hover_part:
		return
	var old := hover_part
	hover_part = p
	if old:
		for mi in nodes.get(old.id, []):
			if is_instance_valid(mi):
				mi.material_overlay = overlay_burn if old.has("broken") else null
	if p:
		if p.kind == "car":   # troppo grande per evidenziarla tutta
			return
		for mi in nodes.get(p.id, []):
			if is_instance_valid(mi):
				mi.material_overlay = overlay_hover

## I due morsetti piu' vicini fra loro che portano questi nodi: lo stesso nodo puo' affacciarsi in piu' scatole.
func anchors(na: String, nb: String) -> Array:
	var best := []
	var bd := 1e9
	for a: Node3D in nodes.get("X:" + na, []):
		for b: Node3D in nodes.get("X:" + nb, []):
			var d := a.global_position.distance_to(b.global_position)
			if d < bd and car.is_ancestor_of(a) == car.is_ancestor_of(b):
				bd = d
				best = [a, b]
	return best

# ------------------------------------------------------------------ domande sull'edificio

## Il punto e' dentro la canna del vano?
func in_well(p: Vector3) -> bool:
	return absf(p.x) < 0.95 and absf(p.z) < 1.08 and p.y < 19.6

func outside(eye: Vector3) -> bool:
	return eye.y > 19.9 and eye.z > 2.8 or absf(eye.x - 1.0) > 7.2 or eye.z > 8.3

## Centro del motore, per i suoni.
func motor_pos() -> Vector3:
	return mr + Vector3(0.44, 0.6, 0.6)

## Dove arriva chi sceglie una fermata dal cartello: [posizione, direzione].
func goto_pos(f: int) -> Array:
	return [Vector3(-1.9, fy[f] + 0.05, 2.3), PI]

func roof_pos() -> Vector3:
	return Vector3(0.15, sim.yc + 2.24, -0.22)

func cabin_pos() -> Vector3:
	return Vector3(0.1, sim.yc + 0.05, 0.3)

func pit_pos() -> Vector3:
	return Vector3(-0.30, -1.37, 0.66)

func menu_view(t: float) -> Array:
	var k := sin(t * 0.10)
	return [Vector3(-0.9 + k * 0.5, 1.55, 5.2 - 0.3 * cos(t * 0.07)), Vector3(-0.75 + k * 0.1, 1.32, 1.2)]

## Posizione di un componente la cui mesh non e' caricata.
func part_place(_p: Part) -> Vector3:
	return panel_pos + Vector3(0, 1, 0.1)

## Trasformazione della cabina rispetto al suo posto normale: serve solo in volo.
func fly_xf() -> Transform3D:
	return Transform3D.IDENTITY

func stream(_eye: Vector3, _now := false) -> void:
	pass

func on_launch(_v: float) -> void:
	pass

func on_repair() -> void:
	pass

func release() -> void:
	if named.has("props"):
		named["props"].free()   # modelli degli arredi, mai entrati in scena
