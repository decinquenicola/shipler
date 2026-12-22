class_name Mats
extends RefCounted
## Libreria dei materiali PBR: i modelli Blender portano solo il nome.

const T := "res://assets/tex/"
# nome: [texture, metri per ripetizione, tinta, metallo, moltiplicatore ruvidita', forza normale]
const TEX := {
	"brushed": ["brushed", 0.9, Color(0.86, 0.87, 0.88), 0.72, 0.95, 0.4],
	"alu": ["brushed", 0.5, Color(0.80, 0.81, 0.83), 1.0, 1.15, 0.4],
	"steel": ["steel", 0.5, Color(0.78, 0.78, 0.79), 1.0, 0.9, 0.6],
	"steelworn": ["steelworn", 0.6, Color(0.62, 0.60, 0.58), 1.0, 1.1, 1.0],
	"galv": ["steelworn", 0.8, Color(0.86, 0.89, 0.92), 0.85, 1.35, 0.7],
	"iron": ["iron", 0.6, Color(0.55, 0.53, 0.50), 0.6, 1.5, 1.0],
	"magnet": ["iron", 0.3, Color(0.35, 0.35, 0.37), 0.7, 1.2, 0.6],
	"rubber": ["rubber", 0.5, Color(0.55, 0.55, 0.56), 0.0, 1.0, 1.0],
	"plate": ["plate", 0.45, Color(0.85, 0.86, 0.87), 1.0, 1.0, 1.0],
	"concrete": ["concrete2", 1.6, Color(1, 1, 1), 0.0, 1.0, 1.0],
	"concrete2": ["concrete2", 2.4, Color(0.92, 0.90, 0.87), 0.0, 1.0, 1.2],
	"screed": ["concrete", 2.6, Color(0.90, 0.90, 0.92), 0.0, 0.75, 0.6],
	"paint_floor": ["concrete", 2.2, Color(0.62, 0.66, 0.68), 0.0, 0.65, 0.5],
	"render": ["render", 2.2, Color(0.80, 0.79, 0.76), 0.0, 1.0, 0.6],
	"plaster": ["plaster", 2.0, Color(0.84, 0.83, 0.80), 0.0, 1.0, 0.35],
	"terrazzo": ["terrazzo", 0.95, Color(0.66, 0.65, 0.63), 0.0, 0.8, 0.3],
	"stone": ["stone", 1.6, Color(0.95, 0.92, 0.88), 0.0, 0.9, 1.0],
	"marble": ["marble", 1.8, Color(1, 1, 1), 0.0, 1.0, 1.0],
	"ceiling": ["ceiling", 1.2, Color(1, 1, 1), 0.0, 1.0, 1.0],
	"brick": ["brick", 1.7, Color(0.95, 0.90, 0.86), 0.0, 1.0, 1.0],
	"paving": ["paving", 2.6, Color(0.9, 0.9, 0.9), 0.0, 1.0, 1.0],
	"asphalt": ["asphalt", 3.0, Color(0.55, 0.55, 0.57), 0.0, 1.0, 1.0],
	"grass": ["grass", 2.4, Color(0.85, 0.9, 0.75), 0.0, 1.0, 1.0],
}
# nome: [colore, metallo, ruvidita', texture di imperfezioni]
const PLAIN := {
	"paint_machine": [Color(0.20, 0.34, 0.33), 0.0, 0.42, true],
	"paint_motor": [Color(0.16, 0.24, 0.36), 0.0, 0.45, true],
	"paint_yellow": [Color(0.86, 0.60, 0.05), 0.0, 0.42, true],
	"paint_red": [Color(0.66, 0.07, 0.05), 0.0, 0.40, true],
	"paint_black": [Color(0.035, 0.036, 0.04), 0.0, 0.45, true],
	"paint_dark": [Color(0.07, 0.075, 0.085), 0.2, 0.42, true],
	"paint_grey": [Color(0.48, 0.50, 0.52), 0.0, 0.42, true],
	"paint_ral": [Color(0.70, 0.70, 0.66), 0.0, 0.48, true],
	"paint_white": [Color(0.88, 0.88, 0.86), 0.0, 0.40, true],
	"paint_blue": [Color(0.08, 0.22, 0.46), 0.0, 0.42, true],
	"plastic_black": [Color(0.025, 0.025, 0.028), 0.0, 0.48, false],
	"plastic_dgrey": [Color(0.12, 0.125, 0.135), 0.0, 0.5, false],
	"plastic_grey": [Color(0.55, 0.56, 0.57), 0.0, 0.5, false],
	"plastic_white": [Color(0.88, 0.88, 0.86), 0.0, 0.42, false],
	"plastic_red": [Color(0.72, 0.04, 0.03), 0.0, 0.35, false],
	"plastic_green": [Color(0.05, 0.42, 0.16), 0.0, 0.42, false],
	"plastic_blue": [Color(0.05, 0.20, 0.55), 0.0, 0.42, false],
	"plastic_yellow": [Color(0.92, 0.68, 0.04), 0.0, 0.42, false],
	"plastic_brown": [Color(0.25, 0.14, 0.08), 0.0, 0.7, false],
	"pcb": [Color(0.02, 0.20, 0.09), 0.1, 0.32, false],
	"copper": [Color(0.90, 0.48, 0.30), 1.0, 0.32, false],
	"brass": [Color(0.84, 0.66, 0.30), 1.0, 0.30, false],
	"chrome": [Color(0.86, 0.87, 0.88), 1.0, 0.12, false],
	"relay": [Color(0.75, 0.80, 0.84), 0.0, 0.15, false],
	"button": [Color(0.72, 0.73, 0.74), 1.0, 0.35, false],
	"button_yellow": [Color(0.92, 0.70, 0.05), 0.0, 0.35, false],
	"cardboard": [Color(0.55, 0.38, 0.22), 0.0, 0.92, true],
	"tape": [Color(0.70, 0.55, 0.32), 0.0, 0.3, false],
	"wood": [Color(0.36, 0.19, 0.09), 0.0, 0.32, true],
	"glass_black": [Color(0.012, 0.012, 0.015), 0.0, 0.08, false],
	"lcd": [Color(0.05, 0.12, 0.09), 0.0, 0.18, false],
	"rope": [Color(0.38, 0.37, 0.35), 0.9, 0.5, false],
	"wire_red": [Color(0.7, 0.03, 0.03), 0.0, 0.4, false],
	"label_warn": [Color(0.95, 0.78, 0.05), 0.0, 0.5, false],
	"label_volt": [Color(0.96, 0.78, 0.03), 0.0, 0.4, false],
	"led_green": [Color(0.1, 0.9, 0.2), 0.0, 0.3, false],
	"glass_red": [Color(0.25, 0.01, 0.01), 0.0, 0.1, false],
	"oilglass": [Color(0.55, 0.35, 0.05), 0.0, 0.08, false],
	"accent": [Color(0.16, 0.30, 0.42), 0.0, 0.40, true],
	"carpet": [Color(0.13, 0.15, 0.18), 0.0, 0.98, true],
	"fabric": [Color(0.10, 0.14, 0.20), 0.0, 0.95, true],
	"spandrel": [Color(0.055, 0.075, 0.095), 0.35, 0.12, false],
	"facade_glass": [Color(0.10, 0.17, 0.22), 0.75, 0.05, false],
	"leaf": [Color(0.17, 0.27, 0.08), 0.0, 0.85, false],
	"plant": [Color(0.09, 0.20, 0.06), 0.0, 0.55, false],
	"bark": [Color(0.17, 0.12, 0.085), 0.0, 0.95, true],
	"tape_code": [Color(0.78, 0.74, 0.62), 0.1, 0.4, false],
	"window_far": [Color(0.10, 0.13, 0.17), 0.6, 0.08, false],
}
const EMIT := {
	"lamp_hall": Color(1.0, 0.95, 0.87), "lamp_car0": Color(1.0, 0.96, 0.90), "lamp_car1": Color(1.0, 0.96, 0.90),
	"lamp_shaft": Color(1.0, 0.90, 0.74), "lamp_mroom": Color(0.94, 0.97, 1.0), "lamp_emerg": Color(1.0, 0.75, 0.45), "lamp_mast": Color(1.0, 0.06, 0.03)}

const AVG := {"asphalt": [0.4712, 0.4712, 0.4711], "brick": [0.7243, 0.5806, 0.4184], "brushed": [0.5765, 0.5811, 0.5965], "ceiling": [0.9587, 0.9587, 0.9587], "concrete2": [0.3799, 0.364, 0.3499], "concrete": [0.3908, 0.3785, 0.3599], "grass": [0.3779, 0.4258, 0.1897], "imperf": [0.3277, 0.3288, 0.3341], "iron": [0.2463, 0.2463, 0.2464], "marble": [0.2406, 0.2454, 0.2432], "paving": [0.6273, 0.6074, 0.5558], "plaster": [0.7452, 0.7477, 0.7325], "plate": [0.4692, 0.496, 0.4984], "render": [0.7229, 0.7229, 0.7229], "rubber": [0.1649, 0.1699, 0.1941], "scratch": [0.0369, 0.0369, 0.0369], "screed": [0.636, 0.5958, 0.5296], "steelworn": [0.744, 0.745, 0.7452], "steel": [0.7551, 0.7614, 0.7558], "stone": [0.6981, 0.6387, 0.5869], "terrazzo": [0.7584, 0.7389, 0.7219]}

static var cache := {}

## Colore medio, usato solo per calcolare la luce indiretta.
static func flat(n: String) -> StandardMaterial3D:
	n = n.get_slice(".", 0)
	var m := StandardMaterial3D.new()
	if TEX.has(n):
		var a: Array = AVG[TEX[n][0]]
		m.albedo_color = Color(a[0], a[1], a[2]) * TEX[n][2]
		m.albedo_color.a = 1.0
	elif PLAIN.has(n):
		m.albedo_color = PLAIN[n][0]
	return m

static func tex(n: String) -> Texture2D:
	return load(T + n + ".jpg") if ResourceLoader.exists(T + n + ".jpg") else null

static func get_mat(n: String, world := false) -> Material:
	n = n.get_slice(".", 0)
	var key := n + ("|w" if world else "")
	if cache.has(key):
		return cache[key]
	var m := StandardMaterial3D.new()
	m.resource_name = n
	if TEX.has(n):
		var d: Array = TEX[n]
		m.albedo_texture = tex(d[0] + "_c")
		m.albedo_color = d[2]
		m.metallic = d[3]
		m.roughness_texture = tex(d[0] + "_r")
		m.roughness = minf(d[4], 1.0) if d[4] <= 1.0 else 1.0
		if d[4] > 1.0:
			m.metallic_specular = 0.45
		m.normal_enabled = true
		m.normal_texture = tex(d[0] + "_n")
		m.normal_scale = d[5]
		var ao := tex(d[0] + "_ao")
		if ao:
			m.ao_enabled = true
			m.ao_texture = ao
			m.ao_light_affect = 0.25
		_tri(m, 1.0 / d[1], world)
	elif PLAIN.has(n) and n != "leaf":
		var d: Array = PLAIN[n]
		m.albedo_color = d[0]
		m.metallic = d[1]
		m.roughness = d[2]
		if d[3]:
			m.roughness = minf(1.0, d[2] * 1.7)
			m.roughness_texture = tex("imperf_r")
			m.normal_enabled = true
			m.normal_texture = tex("plaster_n")
			m.normal_scale = 0.12
			_tri(m, 1.4, world)
		if n in ["glass_black", "lcd", "relay", "paint_motor", "paint_machine"]:
			m.clearcoat_enabled = true
			m.clearcoat = 0.4
			m.clearcoat_roughness = 0.15
		if n == "led_green":
			m.emission_enabled = true
			m.emission = d[0]
			m.emission_energy_multiplier = 3.0
	elif EMIT.has(n):
		m.albedo_color = Color(0.9, 0.9, 0.9)
		m.roughness = 0.4
		m.emission_enabled = true
		m.emission = EMIT[n]
		m.emission_energy_multiplier = 0.0
	elif n == "leaf":      # fronde: ciuffi di foglie disegnati su lastrine
		m.albedo_color = Color(0.30, 0.46, 0.15)
		m.roughness = 0.75
		m.albedo_texture = _leaves()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.backlight_enabled = true
		m.backlight = Color(0.16, 0.26, 0.05)
	elif n == "glass" or n == "glass_car":
		m.albedo_color = Color(0.75, 0.85, 0.85, 0.10) if n == "glass" else Color(0.80, 0.90, 0.92, 0.05)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.03
		m.metallic_specular = 0.7
		m.disable_receive_shadows = true   # lastre chiuse: basta la faccia rivolta a chi guarda, senza ombre
	else:
		push_warning("materiale sconosciuto: " + n)
		m.albedo_color = Color(1, 0, 1)
	cache[key] = m
	return m

static func _tri(m: StandardMaterial3D, s: float, world: bool) -> void:
	m.uv1_triplanar = true
	m.uv1_world_triplanar = world
	m.uv1_triplanar_sharpness = 8.0
	m.uv1_scale = Vector3(s, s, s)

static func color(c: Color, rough := 0.4, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var k := "c%s%s%s%s" % [c, rough, metal, emit]
	if cache.has(k):
		return cache[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	cache[k] = m
	return m

static func _leaves() -> Texture2D:
	var im := Image.create(128, 128, true, Image.FORMAT_RGBA8)
	im.fill(Color(0.45, 0.55, 0.30, 0.0))
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for k in 46:
		var c := Vector2(r.randf_range(16, 112), r.randf_range(16, 112))
		var a := r.randf() * TAU
		var l := r.randf_range(9.0, 15.0)
		var col := Color(1, 1, 1).lerp(Color(0.55, 0.65, 0.40), r.randf())
		for y in range(int(c.y - l), int(c.y + l) + 1):
			for x in range(int(c.x - l), int(c.x + l) + 1):
				if x < 0 or y < 0 or x > 127 or y > 127: continue
				var q := (Vector2(x, y) - c).rotated(-a)
				var u := q.x / l
				if absf(u) < 1.0 and absf(q.y) < l * 0.40 * (1.0 - u * u):
					im.set_pixel(x, y, Color(col.r, col.g, col.b, 1.0) * (0.80 if absf(q.y) < 0.8 else 1.0))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

static func dress(root: Node, world: bool) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var o := mi.mesh.surface_get_material(s)
			if o:
				mi.set_surface_override_material(s, get_mat(o.resource_name, world))
