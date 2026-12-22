class_name City
extends Node3D
## La citta' intorno al grattacielo: isolati, strade, fiume, traffico e nuvole. Tutto a istanze.

const CELL := Vector2(138.0, 112.0)   # isolato piu' strada
const MID := Vector2(0.0, 13.0)       # centro dell'isolato della torre
const STREET := 18.0
const R_CITY := 3300.0

var cars: Array[MultiMesh] = []
var car_data: Array = []
var clouds: Array[MeshInstance3D] = []
var _t := 0.0

static func river(p: Vector2) -> float:
	return absf(p.x + p.y * 0.25 - 620.0 + 130.0 * sin(p.y * 0.0021)) - 95.0

func build(props: Dictionary) -> void:
	seed(20)
	_ground()
	var tr: Array[Transform3D] = []
	var col: Array[Color] = []
	var trees: Array[Transform3D] = []
	var nx := int(R_CITY / CELL.x) + 1
	var nz := int(R_CITY / CELL.y) + 1
	for i in range(-nx, nx + 1):
		for j in range(-nz, nz + 1):
			if i == 0 and j == 0:
				continue
			var c := MID + Vector2(i * CELL.x, j * CELL.y)
			var d := c.length()
			if d > R_CITY or river(c) < 75.0:
				continue
			if randf() < 0.07 or (i == 0 and j == -1):   # parchi: uno davanti alla cabina
				for k in 34 if d < 700.0 else 0:
					trees.append(_tree(c + Vector2(randf_range(-55, 55), randf_range(-42, 42))))
				continue
			var core := exp(-pow((c - Vector2(-420, -620)).length() / 520.0, 2.0)) + 0.55 * exp(-pow((c - Vector2(700, 900)).length() / 600.0, 2.0))
			var n := Vector2i(randi_range(2, 4), randi_range(1, 3))
			for a in n.x:
				for b in n.y:
					var w := Vector2((CELL.x - STREET - 8.0) / n.x, (CELL.y - STREET - 8.0) / n.y)
					var p := c + Vector2((a + 0.5) * w.x - (CELL.x - STREET - 8.0) * 0.5, (b + 0.5) * w.y - (CELL.y - STREET - 8.0) * 0.5)
					var h := randf_range(10.0, 30.0) + core * randf_range(15.0, 150.0) * (0.4 + randf())
					if d < 260.0:
						h = minf(h, 46.0)
					var s := w - Vector2(randf_range(2, 9), randf_range(2, 9))
					var tint: Color = [Color(0.56, 0.51, 0.42), Color(0.66, 0.66, 0.63), Color(0.34, 0.20, 0.145), Color(0.30, 0.34, 0.38), Color(0.47, 0.47, 0.46), Color(0.22, 0.29, 0.36)][randi() % (4 if h < 45.0 else 6)]
					tint = tint * randf_range(0.8, 1.15)
					tint.a = 1.0 if h > 60.0 and randf() < 0.7 else 0.0   # facciata tutta in vetro
					tr.append(_box(p, s, 0.0, h)); col.append(tint)
					if d < 1500.0:
						tr.append(_box(p + s * randf_range(-0.2, 0.2), s * randf_range(0.15, 0.4), h, randf_range(2.0, 4.5))); col.append(Color(0.42, 0.42, 0.43, 0.5))
	for x in [-52, -44, -36, 26, 34, 42, 50]:
		for z in [-28, 30, 40, 50]:
			trees.append(_tree(Vector2(x, z)))
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/city.gdshader")
	bm.material = mat
	scatter(bm, tr, col)
	for k in 2:
		var part: Array[Transform3D] = []
		for q in trees.size():
			if q % 2 == k: part.append(trees[q])
		scatter(dressed(props["prop_tree%d" % k]), part, [], 900.0)
	_traffic(props)
	_clouds()

func _box(p: Vector2, s: Vector2, y: float, h: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(s.x, h, s.y)), Vector3(p.x, y + h * 0.5 - 0.3, p.y))

func _tree(p: Vector2) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(1.0, 1.9)), Vector3(p.x, -0.1, p.y))

## Copia di una mesh con i materiali del gioco gia' dentro le superfici.
static func dressed(mi: MeshInstance3D) -> Mesh:
	var m: Mesh = mi.mesh.duplicate()
	for s in m.get_surface_count():
		m.surface_set_material(s, Mats.get_mat(mi.mesh.surface_get_material(s).resource_name))
	return m

func scatter(m: Mesh, tr: Array[Transform3D], col: Array, far := 0.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not col.is_empty()
	mm.mesh = m
	mm.instance_count = tr.size()
	for i in tr.size():
		mm.set_instance_transform(i, tr[i])
		if mm.use_colors:
			mm.set_instance_color(i, col[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.layers = World.V_SHELL
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if far > 0.0:
		n.visibility_range_end = far
	add_child(n)
	return n

func _ground() -> void:
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30000, 30000)
	var m := ShaderMaterial.new()
	m.shader = load("res://game/ground.gdshader")
	m.set_shader_parameter("noise", _noise(0.012, 5))
	pm.material = m
	g.mesh = pm
	g.position.y = -0.37
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.layers = World.V_SHELL
	add_child(g)

func _noise(f: float, oct: int) -> NoiseTexture2D:
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.generate_mipmaps = true
	var n := FastNoiseLite.new()
	n.frequency = f
	n.fractal_octaves = oct
	n.seed = 5
	t.noise = n
	return t

func _clouds() -> void:
	var tex := _noise(0.009, 6)
	for k in 4:
		var m := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(26000, 26000)
		var sm := ShaderMaterial.new()
		sm.shader = load("res://game/clouds.gdshader")
		sm.set_shader_parameter("noise", tex)
		sm.set_shader_parameter("cut", [0.52, 0.56, 0.60, 0.66][k])
		sm.set_shader_parameter("level", k / 3.0)
		sm.render_priority = k - 6
		pm.material = sm
		m.mesh = pm
		m.position.y = 1250.0 + k * 45.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.layers = World.V_SHELL
		add_child(m)
		clouds.append(m)

func _traffic(props: Dictionary) -> void:
	for k in 5:
		var tr: Array[Transform3D] = []
		var data := []
		for q in 26:
			var ns := randf() < 0.5
			var lane := 1.0 if randf() < 0.5 else -1.0
			var line := (randi_range(-3, 2) + 0.5) * (CELL.x if ns else CELL.y) + (MID.x if ns else MID.y) + lane * 3.2
			data.append([ns, lane, line, randf_range(-450, 450), randf_range(8.0, 14.0)])
			tr.append(Transform3D.IDENTITY)
		var n := scatter(dressed(props["prop_car%d" % k]), tr, [], 900.0)
		n.custom_aabb = AABB(Vector3(-500, -1, -500), Vector3(1000, 4, 1000))
		cars.append(n.multimesh)
		car_data.append(data)

func _process(dt: float) -> void:
	_t += dt
	for k in cars.size():
		for q in car_data[k].size():
			var d: Array = car_data[k][q]
			d[3] = wrapf(d[3] + d[4] * dt, -450.0, 450.0)
			var a: float = d[3] * d[1]
			var b := Basis(Vector3.UP, (0.0 if d[1] > 0.0 else PI) if d[0] else (PI * 0.5 if d[1] > 0.0 else -PI * 0.5))
			cars[k].set_instance_transform(q, Transform3D(b, Vector3(d[2], -0.36, a) if d[0] else Vector3(a, -0.36, d[2])))
