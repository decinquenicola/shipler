class_name Player
extends CharacterBody3D

const STAND := 1.76
const CROUCH := 1.02
var world: World
var sim: LiftSim
var cam: Camera3D
var shape: CollisionShape3D
var cap: CapsuleShape3D
var torch: SpotLight3D
var yaw := 0.0
var pitch := 0.0
var height := STAND
var riding := false
var on_roof := false
var health := 100.0
var hurt_flash := 0.0
var shake := 0.0
var bob := 0.0
var step_acc := 0.0
var tool := 0
var tools: Array = []
var lcd: Label3D           # display del multimetro
var holder: Node3D
var frozen := false
var prev_vc := 0.0
var swing := 0.0
var god := false
var mantle_t := 0.0
var last_safe := Vector3(-0.4, 0.05, 5.0)

signal damaged(amount: float, why: String)
signal stepped(metal: bool)
signal died(why: String)

func setup(w: World) -> void:
	world = w
	sim = w.sim
	collision_layer = 8
	collision_mask = World.L_WORLD | World.L_BODY
	cap = CapsuleShape3D.new()
	cap.radius = 0.23
	cap.height = STAND
	shape = CollisionShape3D.new()
	shape.shape = cap
	shape.position.y = STAND * 0.5
	add_child(shape)
	floor_snap_length = 0.22
	floor_max_angle = deg_to_rad(50)
	platform_floor_layers = 0
	platform_wall_layers = 0
	cam = Camera3D.new()
	cam.top_level = true
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.near = 0.03
	cam.far = world.cam_far
	cam.fov = 75.0
	add_child(cam)
	torch = SpotLight3D.new()
	torch.spot_range = 16.0
	torch.spot_angle = 32.0
	torch.spot_angle_attenuation = 0.8
	torch.light_energy = 3.5
	torch.light_size = 0.02
	torch.shadow_enabled = true
	torch.position = Vector3(0.12, -0.10, 0.0)
	torch.visible = false
	cam.add_child(torch)
	holder = Node3D.new()
	cam.add_child(holder)
	tools.append(null)
	for i in range(1, 9):
		var m: MeshInstance3D = (world.named["prop_T_%d" % i] as MeshInstance3D).duplicate()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		m.position = [Vector3.ZERO, Vector3(0.17, -0.14, -0.30), Vector3(0.18, -0.15, -0.32), Vector3(0.17, -0.14, -0.30), Vector3(0.17, -0.12, -0.30), Vector3(0.17, -0.13, -0.32), Vector3(0.17, -0.13, -0.30), Vector3(0.19, -0.17, -0.38), Vector3(0.18, -0.14, -0.34)][i]
		m.rotation = [Vector3.ZERO, Vector3(0.12, 0.18, 0), Vector3(0.2, 0.25, 0.5), Vector3(0.15, 0.2, 0.3), Vector3(0.95, -0.25, 0.08), Vector3(0.6, 0.2, 0), Vector3(0.12, 0.15, 0), Vector3(0.3, 0.4, 0), Vector3(0.0, 0.3, 0)][i]
		m.visible = false
		holder.add_child(m)
		tools.append(m)
	lcd = world.text(tools[4], "", Vector3(0, 0.0201, -0.045), 0.015, Color(0.35, 1.7, 0.75), true, Vector3(-PI / 2, 0, 0))

func set_tool(t: int) -> void:
	tool = posmod(t, 9)
	for i in range(1, 9):
		tools[i].visible = i == tool
	swing = 1.0

func look(rel: Vector2, sens: float) -> void:
	yaw = wrapf(yaw - rel.x * sens, -PI, PI)
	pitch = clampf(pitch - rel.y * sens, -1.52, 1.52)

func place(p: Vector3, y := 0.0, x := 0.0) -> void:
	riding = false      # lo ricalcola il prossimo tick: qui non si segue piu' la cabina di prima
	on_roof = false
	global_position = p
	velocity = Vector3.ZERO
	yaw = y
	pitch = x
	reset_physics_interpolation()

func hurt(d: float, why: String) -> void:
	if d < 1.0 or health <= 0.0 or god:
		return
	health -= d
	hurt_flash = 1.0
	shake = maxf(shake, clampf(d / 50.0, 0.1, 1.0))
	damaged.emit(d, why)
	if health <= 0.0:
		health = 0.0
		died.emit(why)

func eye() -> Vector3:
	return cam.global_position

func in_shaft() -> bool:
	return world.in_well(global_position)

func _update_ride() -> void:
	if sim.fly and not riding:   # chi e' rimasto a terra, o e' caduto, non puo' piu' risalire
		on_roof = false
		return
	var r := global_position - Vector3(0, sim.yc, 0)
	var ins := absf(r.x) < world.car_x and r.z > world.car_z.x and r.z < world.car_z.y and r.y > -0.35 and r.y < world.car_h
	var top := absf(r.x) < world.car_x + 0.14 and r.z > world.car_z.x - 0.10 and r.z < world.car_z.y + 0.025 and r.y >= world.car_h and r.y < world.car_h + 1.4
	var now := ins or top
	on_roof = top
	if riding and not now and sim.fly:   # fuori dalla cabina in volo: si passa dal suo riferimento a quello del mondo
		global_position = world.fly_xf() * global_position
		yaw = wrapf(yaw + sim.fly_rot.y, -PI, PI)
		reset_physics_interpolation()
	if now != riding:
		velocity.y += -sim.vc if now else sim.vc
		riding = now

func tick(dt: float) -> void:
	var acc := (sim.vc - prev_vc) / dt
	prev_vc = sim.vc
	if riding:
		global_position.y += world.car_dy
	_update_ride()
	sim.player_load = 80.0 if riding else 0.0
	var g := 9.81
	if riding:
		g += clampf(acc, -9.81, 60.0)
	sim.door_blocked = not sim.fly and absf(global_position.x) < world.door_w and global_position.z > 0.74 and global_position.z < 1.18 and absf(global_position.y - sim.yc) < 1.2
	if frozen:
		return
	# altezza e spazio sopra la testa
	var head := 99.0
	if in_shaft():
		if on_roof or global_position.y > sim.yc + 1.9:
			head = world.head_y - global_position.y
		elif not riding and global_position.y < sim.yc - 0.3:
			head = sim.yc - 0.32 - global_position.y
	if head < 0.80 and not sim.fly:
		hurt(400.0 * dt + 2.0, "Schiacciato nel vano corsa")
	var want := CROUCH if Input.is_action_pressed("crouch") or head < STAND + 0.04 else STAND
	if want > height and test_move(global_transform, Vector3(0, minf(want - height, 0.12), 0)):
		want = height
	height = move_toward(height, want, dt * 4.0)
	cap.height = height
	shape.position.y = height * 0.5
	# movimento
	var iv := Input.get_vector("left", "right", "forward", "back")
	var sp := 1.7 if height < 1.5 else (4.6 if Input.is_action_pressed("run") else 2.6)
	var dir := Basis(Vector3.UP, yaw) * Vector3(iv.x, 0, iv.y)
	var fl := is_on_floor()
	var k := (14.0 if fl else 2.5) * dt
	velocity.x = lerpf(velocity.x, dir.x * sp, minf(k, 1.0))
	velocity.z = lerpf(velocity.z, dir.z * sp, minf(k, 1.0))
	var fall := velocity.y
	velocity.y -= g * dt
	if mantle_t > 0.0:
		mantle_t -= dt
		velocity.y = 3.4
	if fl and Input.is_action_just_pressed("jump") and g > 4.0:
		velocity.y = 3.5
		if _ledge(dir):
			mantle_t = 0.36
	move_and_slide()
	if is_on_floor() and not fl and fall < -5.5:
		hurt(pow(-fall - 5.0, 2.0) * 2.2, "Caduta da %.1f metri" % (fall * fall / 19.6))
	if is_on_floor() and not in_shaft():
		last_safe = global_position
	if global_position.y < -8.0:
		place(last_safe)
	# passi
	var h := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and h > 0.4:
		step_acc += h * dt
		bob += h * dt * 4.6
		if step_acc > (0.62 if h < 3.2 else 0.95):
			step_acc = 0.0
			stepped.emit(on_roof)

func _ledge(dir: Vector3) -> bool:
	var f := Basis(Vector3.UP, yaw) * Vector3(0, 0, -1)
	var from := global_position + f * 0.55 + Vector3(0, 1.45, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -1.1, 0), World.L_WORLD)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return not r.is_empty() and r.normal.y > 0.7

func frame(dt: float) -> void:
	var p := get_global_transform_interpolated().origin
	shake = move_toward(shake, 0.0, dt * 1.3)
	hurt_flash = move_toward(hurt_flash, 0.0, dt * 0.8)
	swing = move_toward(swing, 0.0, dt * 4.0)
	if riding:
		var rough := 3.0 if sim.P("SHOES").has("broken") else 1.0
		var free := maxf(0.0, absf(sim.vc) - 2.0 * sim.pl.v50) * 0.03
		if sim.fly: free = 0.55 * exp(-sim.fly_t * 0.30)
		shake = maxf(shake, clampf(minf(absf(sim.vc), 5.0) * 0.012 * rough * (0.0 if sim.fly else 1.0) + free, 0.0, 0.55))
		if sim.sg_on and absf(sim.vc) > 0.1:
			shake = maxf(shake, 0.6)
	var s := shake * shake * 0.05
	var b := Vector3(cos(bob) * 0.012, absf(sin(bob)) * 0.018, 0) if height > 1.5 else Vector3.ZERO
	cam.global_position = p + Vector3(0, height - 0.12, 0) + Basis(Vector3.UP, yaw) * b + Vector3(randf_range(-s, s), randf_range(-s, s), randf_range(-s, s))
	cam.global_basis = Basis.from_euler(Vector3(pitch, yaw, 0))
	if sim.fly and riding:   # la vista segue l'inclinazione della cabina in volo
		var o := world.car_body.get_global_transform_interpolated().origin
		cam.global_transform = world.car.get_global_transform_interpolated() * Transform3D(Basis.IDENTITY, -o) * cam.global_transform
	holder.position = Vector3(cos(bob) * 0.004, -absf(sin(bob)) * 0.005 - sin(swing * PI) * 0.05, 0)
	holder.rotation.x = -sin(swing * PI) * 0.35
