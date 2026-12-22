extends Node3D
## Avvio, menu, ciclo di gioco, interazioni.

enum M { LOADING, MENU, PLAY, PAUSE, DEAD }
const SAVES := {"casa": "user://salvataggio.json", "torre": "user://salvataggio-torre.json"}
const CFG := "user://impostazioni.cfg"
const REACH := 2.3

var mode := M.LOADING
var level := ""
var busy := false             # un caricamento e' in corso
var sim: LiftSim
var world: World
var player: Player
var hud: Hud
var menu: Menu
var sfx: Sfx
var target: Part
var target_mesh: MeshInstance3D
var target_pos := Vector3.ZERO
var actions: Array = []
var jump_from := ""
var jump_vis: Array = []
var slow := 0.0
var t := 0.0
var menu_cam: Camera3D
var menu_t := 0.0
var demo_t := 3.0
var last_state := -1
var args := {}
var leaving := false
var fps_l: Label
var fps_t := 0.0
var fps_n := 0
var set_ := {"quality": 3, "res": 1200, "full": true, "vsync": true, "fps": true, "gi": 1, "sens": 1.0, "vol": 0.8, "fov": 78.0, "level": "casa"}

## Fino alla 0.1 il gioco si chiamava in un altro modo e Godot tiene i dati in una cartella con il nome del gioco:
## al primo avvio si copiano salvataggio e opzioni di allora. Gli originali restano dove sono.
func _import_old() -> void:
	var old := OS.get_user_data_dir().get_base_dir().path_join("Elevator Sim")
	if not DirAccess.dir_exists_absolute(old):
		return
	for f: String in [CFG, SAVES.casa]:
		var src := old.path_join(f.trim_prefix("user://"))
		if not FileAccess.file_exists(f) and FileAccess.file_exists(src):
			DirAccess.copy_absolute(src, ProjectSettings.globalize_path(f))

func _ready() -> void:
	_import_old()
	get_tree().auto_accept_quit = false
	_args()
	_input_map()
	_load_settings()
	sfx = Sfx.new()
	add_child(sfx)
	_fps_counter()
	menu = Menu.new()
	add_child(menu)
	menu.setup(self)
	menu.show_loading("Preparazione", 0.0)
	await get_tree().process_frame
	menu_cam = Camera3D.new()
	menu_cam.fov = 52.0
	menu_cam.near = 0.05
	menu_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(menu_cam)
	hud = Hud.new()
	add_child(hud)
	hud.setup(self)
	hud.visible = false
	var want: String = args.get("level", "casa" if args.has("bake") or _testing() else set_.level)
	await _load_level(want if SAVES.has(want) else "casa")
	if leaving:
		return
	if args.has("bake"):
		_bake()
		return
	get_window().size_changed.connect(_apply_resolution)
	to_menu()
	if args.has("tour") or args.has("smoke-test") or args.has("play") or args.has("playtest") or args.has("perf"):
		var h := Harness.new()
		add_child(h)
		h.run(self, args)

## Costruisce un livello, dopo aver liberato del tutto quello precedente.
func _load_level(id: String) -> void:
	if level == id or busy:
		return
	busy = true
	mode = M.LOADING
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.visible = false
	hud.close_card()
	menu.show_loading("Preparazione", 0.0)
	await get_tree().process_frame
	if world:
		_free_level()
		for i in 3:
			await get_tree().process_frame
	if leaving:
		return
	level = id
	set_.level = id
	var s := LiftSim.new(Plant.by_id(id))
	var w: World = Tower.new() if id == "torre" else World.new()
	w.bake_mode = args.has("bake")
	add_child(w)
	w.progress.connect(func(txt: String, f: float): if not leaving: menu.show_loading(txt, f))
	sim = s
	world = w
	await w.build(s)
	if leaving:
		return
	if w is Tower:
		w.glass_break = _glass_fx
		w.streamed.connect(_missing_jumpers)
	player = Player.new()
	add_child(player)
	player.setup(w)
	player.place(w.spawn, w.spawn_yaw)
	player.damaged.connect(_on_hurt)
	player.died.connect(_on_death)
	player.stepped.connect(func(metal: bool): sfx.at(("mstep%d" % (randi() % 3)) if metal else ("step%d" % (randi() % 4)), player.global_position, -13.0))
	set_tool(0, true)
	menu_cam.far = w.cam_far
	menu_t = 0.0
	demo_t = 3.0
	last_state = -1
	apply_settings()
	busy = false

func _free_level() -> void:
	sfx.silence()
	_clear_jumpers()
	target = null
	target_mesh = null
	actions.clear()
	for f in get_tree().get_nodes_in_group("effetti"):
		f.queue_free()
	player.queue_free()
	world.release()
	world.queue_free()
	sim.board = null   # simulatore e scheda si tengono a vicenda
	player = null
	world = null
	sim = null

## Uscita ordinata: prima si libera il livello, poi i materiali condivisi, infine il motore.
func leave() -> void:
	if leaving:
		return
	leaving = true
	mode = M.LOADING
	set_process(false)
	set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if sfx:
		sfx.silence()
	if world:
		world.release()
	if sim:
		sim.board = null   # simulatore e scheda si tengono a vicenda
	for n in get_children():
		n.queue_free()
	sim = null; world = null; player = null; hud = null; menu = null; sfx = null; menu_cam = null; target = null; target_mesh = null
	jump_vis.clear()
	actions.clear()
	await get_tree().process_frame
	Mats.cache.clear()
	for i in 3:
		await get_tree().process_frame
	get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		leave()

func _args() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i].begins_with("--"):
			args[a[i].substr(2)] = a[i + 1] if i + 1 < a.size() and not a[i + 1].begins_with("--") else ""

## Contatore FPS: su un livello proprio, sopra menu e gioco.
func _fps_counter() -> void:
	var c := CanvasLayer.new()
	c.layer = 20
	add_child(c)
	fps_l = Label.new()
	fps_l.position = Vector2(8, 4)
	fps_l.add_theme_font_size_override("font_size", 14)
	fps_l.add_theme_color_override("font_color", Color(0.75, 1.0, 0.78, 0.9))
	fps_l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	fps_l.add_theme_constant_override("outline_size", 4)
	fps_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_l.visible = set_.fps
	c.add_child(fps_l)

func _input_map() -> void:
	for d: Array in [["forward", [KEY_W, KEY_UP]], ["back", [KEY_S, KEY_DOWN]], ["left", [KEY_A, KEY_LEFT]], ["right", [KEY_D, KEY_RIGHT]], ["jump", [KEY_SPACE]], ["run", [KEY_SHIFT]], ["crouch", [KEY_CTRL, KEY_C]]]:
		InputMap.add_action(d[0])
		for k in d[1]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(d[0], e)

# ------------------------------------------------------------------ impostazioni

func _load_settings() -> void:
	var c := ConfigFile.new()
	if c.load(CFG) == OK:
		for k in set_:
			var v = c.get_value("gioco", k, set_[k])
			if typeof(v) == typeof(set_[k]):   # file ritoccato a mano: si tiene il valore predefinito
				set_[k] = v
		set_.quality = clampi(set_.quality, 0, 3)
		set_.gi = clampi(set_.gi, 0, 2)
		set_.sens = clampf(set_.sens, 0.2, 3.0)
		set_.vol = clampf(set_.vol, 0.0, 1.0)
		set_.fov = clampf(set_.fov, 60.0, 100.0)

func save_settings() -> void:
	var c := ConfigFile.new()
	for k in set_:
		c.set_value("gioco", k, set_[k])
	c.save(CFG)

func apply_settings() -> void:
	var q: int = int(set_.quality)
	if args.has("quality"):
		q = int(args.quality)
	var vp := get_viewport()
	var e := world.env.environment
	var R := RenderingServer
	if not _testing():
		_window_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if set_.full else DisplayServer.WINDOW_MODE_MAXIMIZED)
		_apply_vsync(set_.vsync)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(set_.vol, 0.0001)))
	player.cam.fov = set_.fov
	fps_l.visible = set_.fps
	_apply_resolution()
	vp.fsr_sharpness = 0.35
	vp.use_taa = false
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.mesh_lod_threshold = [2.5, 1.5, 1.0, 0.8][q]
	vp.positional_shadow_atlas_size = [2048, 4096, 4096, 8192][q]
	R.directional_shadow_atlas_set_size([2048, 2048, 4096, 8192][q], true)
	R.directional_soft_shadow_filter_set_quality([1, 2, 3, 4][q])
	R.positional_soft_shadow_filter_set_quality([1, 2, 2, 3][q])
	e.ssao_enabled = q >= 1
	# luce indiretta e riflessi: 0 spenti, 1 leggeri, 2 completi
	var gi: int = int(set_.gi)
	e.ssil_enabled = gi == 2 and q >= 2
	e.ssr_enabled = gi >= 1 and q >= 1
	e.ssr_max_steps = 32 if gi < 2 else 80
	e.volumetric_fog_enabled = q >= 3 and world.vol_fog
	e.glow_enabled = true
	R.environment_set_ssao_quality([0, 1, 1, 2][q], true, 0.5, 2, 50, 300)
	R.environment_set_ssil_quality([0, 1, 1, 2][q], true, 0.5, 4, 50, 300)
	R.environment_set_volumetric_fog_volume_size(96, 64)
	R.environment_glow_set_use_bicubic_upscale(q >= 2)
	R.voxel_gi_set_quality(R.VOXEL_GI_QUALITY_HIGH if gi == 2 else R.VOXEL_GI_QUALITY_LOW)
	R.gi_set_use_half_resolution(true)
	if world.gi:
		world.gi.visible = gi >= 1 and world.gi.data != null
	if not _testing():
		save_settings()

func _testing() -> bool:
	return ["tour", "smoke-test", "perf", "playtest", "bake"].any(func(k): return args.has(k))

func _apply_vsync(on: bool) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if on else DisplayServer.VSYNC_DISABLED)

func _window_mode(w: int) -> void:
	if DisplayServer.window_get_mode() != w:
		DisplayServer.window_set_mode(w)

## Risoluzione del 3D: righe interne scelte nelle opzioni, mai oltre quelle della finestra.
func _apply_resolution() -> void:
	var vp := get_viewport()
	var h := float(get_window().size.y)
	var want := float(set_.res) if int(set_.res) > 0 else h
	if int(set_.quality) == 0:
		want = minf(want, 800.0)
	vp.scaling_3d_scale = clampf(want / maxf(h, 1.0), 0.33, 1.0)
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2

# ------------------------------------------------------------------ stati

func to_menu() -> void:
	mode = M.MENU
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.visible = false
	hud.close_card()
	menu_cam.make_current()
	menu.show_main()

## Avvia una partita nel livello scelto, caricandolo se serve.
func start(id: String, saved: bool) -> void:
	if busy:
		return
	await _load_level(id)
	if leaving or level != id:
		return
	if saved: load_game()
	else: new_game()

func new_game() -> void:
	_clear_jumpers()
	sim.factory()
	world.on_repair()
	world.prev_y = sim.yc
	for d in world.doors.values():
		d.want = 0.0
	world.hall_on.fill(true)
	player.health = 100.0
	_start_pos()
	set_tool(0, true)
	_refresh_all()
	_play()
	if sim.pl.arcade:
		hud.say("Benvenuto. Entra dalla porta a vetri sotto la pensilina: l'ascensore è in facciata, 50 piani fino al tetto.", Hud.AMBER)
	else:
		hud.say("Benvenuto. L'ascensore è in servizio: chiamalo, oppure sali a piedi fino alla sala macchina.", Hud.AMBER)
	hud.say("F1 mostra i comandi. F apre la scheda del componente che guardi.", Hud.INK)

func _play() -> void:
	mode = M.PLAY
	menu.hide_all()
	hud.visible = true
	hud.bar.visible = true
	player.frozen = false
	player.cam.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if not hud.card.visible else Input.MOUSE_MODE_VISIBLE

func pause() -> void:
	if mode == M.PLAY:
		mode = M.PAUSE
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		sfx.silence()
		hud.visible = false
		menu.show_pause()

func resume() -> void:
	_play()

func _start_pos() -> void:
	player.riding = false
	world.stream(world.spawn, true)
	player.place(world.spawn, world.spawn_yaw)

func respawn() -> void:
	player.health = 100.0
	if sim.fly:
		repair_all()
	_start_pos()
	_play()

## Ripara ogni guasto; se la cabina era in volo la rimette nel suo vano.
func repair_all() -> void:
	_clear_jumpers()
	sim.repair_all()
	world.on_repair()
	world.prev_y = sim.yc
	_refresh_all()

## Dopo il decollo: si torna davanti all'edificio, di nuovo intero.
func land() -> void:
	repair_all()
	_start_pos()
	player.health = 100.0
	hud.fade()
	hud.say("Rieccoti a terra. L'edificio e l'ascensore sono di nuovo interi, con le regolazioni di serie.", Hud.AMBER)

func _on_hurt(d: float, why: String) -> void:
	sfx.flat("hurt", -4.0)
	if d > 8.0:
		hud.say(why, Color(1.0, 0.45, 0.35))

func _on_death(why: String) -> void:
	mode = M.DEAD
	player.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.close_card()
	hud.show_target(null, [], "")
	hud.bar.visible = false
	menu.show_dead(why)

func has_save(id := "") -> bool:
	return FileAccess.file_exists(SAVES[id if id != "" else level])

## Il livello salvato per ultimo, oppure "".
func last_save() -> String:
	var best := ""
	var bt := -1
	for id in SAVES:
		if has_save(id):
			var mt := FileAccess.get_modified_time(SAVES[id])
			if mt > bt:
				bt = mt
				best = id
	return best

func save_game() -> bool:
	if sim.fly:
		hud.say("In volo non si può salvare.", Color(1, 0.6, 0.4))
		return false
	var d := {"sim": sim.save_state(), "p": [player.global_position.x, player.global_position.y, player.global_position.z, player.yaw, player.pitch, player.health, player.tool], "halls": world.hall_on, "v": 1}
	var f := FileAccess.open(SAVES[level], FileAccess.WRITE)
	if f == null:
		hud.say("Salvataggio non riuscito: %s" % error_string(FileAccess.get_open_error()), Color(1, 0.4, 0.3))
		return false
	f.store_string(JSON.stringify(d))
	hud.say("Partita salvata", Hud.AMBER)
	return true

func load_game() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVES[level])) if has_save() else null
	if not _valid_save(d):
		var msg := "Il salvataggio non è leggibile."
		if mode == M.PLAY: hud.say(msg, Color(1, 0.4, 0.3))
		else: menu.note(msg)
		return
	_clear_jumpers()
	sim.factory()
	world.on_repair()
	sim.load_state(d.sim)
	for i in world.hall_on.size():
		world.hall_on[i] = d.halls[i]
	world.prev_y = sim.yc
	world.stream(Vector3(d.p[0], d.p[1] + 1.6, d.p[2]), true)
	_missing_jumpers()
	player.health = d.p[5]
	player.place(Vector3(d.p[0], d.p[1] + 0.03, d.p[2]), d.p[3], d.p[4])
	set_tool(int(d.p[6]), true)
	_refresh_all()
	_play()
	hud.say("Partita caricata", Hud.AMBER)

func _valid_save(d) -> bool:
	if typeof(d) != TYPE_DICTIONARY or typeof(d.get("p")) != TYPE_ARRAY or typeof(d.get("halls")) != TYPE_ARRAY:
		return false
	return d.p.size() == 7 and d.p.all(func(v): return typeof(v) == TYPE_FLOAT) \
		and d.halls.size() >= sim.pl.floors and d.halls.all(func(v): return typeof(v) == TYPE_BOOL) and sim.valid_state(d.get("sim"))

func _refresh_all() -> void:
	for p in sim.order:
		world.refresh(p)

# ------------------------------------------------------------------ input

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and mode == M.PLAY and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.look(e.relative, 0.0022 * set_.sens)
	if mode == M.PAUSE and e.is_action_pressed("ui_cancel"):
		resume()
		get_viewport().set_input_as_handled()
		return
	if mode != M.PLAY:
		return
	if e is InputEventMouseButton and e.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		match e.button_index:
			MOUSE_BUTTON_LEFT: use(0)
			MOUSE_BUTTON_RIGHT: use(1)
			MOUSE_BUTTON_WHEEL_UP: set_tool(player.tool - 1)
			MOUSE_BUTTON_WHEEL_DOWN: set_tool(player.tool + 1)
	if e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.physical_keycode
		if k >= KEY_1 and k <= KEY_9:
			set_tool(k - KEY_1)
			return
		match k:
			KEY_ESCAPE:
				if hud.card.visible: toggle_card()
				else: pause()
			KEY_F: toggle_card()
			KEY_E: use(0)
			KEY_Q: use(1)
			KEY_T, KEY_L:
				player.torch.visible = not player.torch.visible
				sfx.flat("click", -10.0)
			KEY_TAB: hud.diag_p.visible = not hud.diag_p.visible
			KEY_F1: menu.toggle_help()
			KEY_F5: save_game()
			KEY_F9: if has_save(): load_game()
			KEY_R: if sim.fly: land()
			KEY_H: hud.root.visible = not hud.root.visible

func set_tool(i: int, quiet := false) -> void:
	player.set_tool(i)
	hud.set_tool(player.tool)
	if player.tool != LiftSim.JUMP:
		jump_from = ""
	if not quiet:
		sfx.flat("click", -20.0, 0.8)

func toggle_card() -> void:
	if hud.card.visible:
		hud.close_card()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif target:
		hud.open_card(target)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

## Spostamento immediato dal cartello "Vai al piano…".
func go_to(f: int) -> void:
	var q := world.goto_pos(f)
	hud.close_card()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	world.stream(q[0] + Vector3(0, 1.6, 0), true)
	player.place(q[0], q[1])
	hud.fade()

## Azioni disponibili, comprese quelle solo di gioco.
func actions_for(p: Part, tool: int) -> Array:
	if p.kind in ["sdoor", "hswitch", "ladder", "goto"]:   # si usano con qualsiasi attrezzo in mano
		match p.kind:
			"sdoor": return [["sdoor", "Chiudi" if world.doors[p.id].want > 0.5 else "Apri"]]
			"hswitch": return [["hswitch", "Accendi / spegni le luci"]]
			"goto": return [["goto", "Scegli la fermata"]]
			"ladder": return [["pit_up", "Risali al piano terra"] if player.global_position.y < -0.6 else ["pit_dn", "Scendi in fossa"]]
	var r := sim.tool_actions(p, tool)
	if p.id == "HATCH" and p.has("open") and tool == LiftSim.HAND:
		r.push_front(["climb_dn", "Scendi in cabina"] if player.on_roof else ["climb_up", "Sali sul tetto"])
	if r.is_empty() and p.kind == "button":
		r = sim.tool_actions(p, LiftSim.HAND)
	return r

func use(i: int) -> void:
	if target == null or i >= actions.size():
		return
	do_action(target, actions[i][0])

func do_action(p: Part, a: String) -> void:
	match a:
		"none": return
		"panel":
			if not hud.card.visible: toggle_card()
			return
		"wheel_up", "wheel_dn", "door_open", "door_close": return
		"sdoor":
			var d: Dictionary = world.doors[p.id]
			d.want = 0.0 if d.want > 0.5 else 1.0
			sfx.at("tool", target_pos, -14.0, 0.5)
			return
		"hswitch":
			var i := p.idx()
			world.hall_on[i] = not world.hall_on[i]
			sfx.at("switch", target_pos, -8.0)
			return
		"goto":
			hud.open_floors()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			return
		"climb_up":
			player.place(world.roof_pos(), player.yaw, player.pitch)
			sfx.at("mstep0", player.global_position, -6.0)
			return
		"climb_dn":
			player.place(world.cabin_pos(), player.yaw, player.pitch)
			return
		"pit_dn":
			if sim.yc < world.pit_clear:
				hud.say("La cabina è troppo vicina: in fossa verresti schiacciato.", Color(1, 0.6, 0.4))
				return
			player.place(world.pit_pos(), 0.0, 0.0)
			sfx.at("mstep1", player.global_position, -6.0)
			return
		"pit_up":
			if sim.lp[0] < 0.6:
				hud.say("La porta del piano terra è chiusa. Dall'interno si apre con la chiave triangolare.", Color(1, 0.6, 0.4))
				return
			player.place(Vector3(0, 0.05, 1.7), PI, 0.0)
			return
		"jump":
			_jumper(p)
			return
		"touch":
			var v := sim.net.volt(p.node) if p.kind == "term" else sim.live_volts(p)
			if v > 48.0:
				sfx.at("spark", target_pos, 0.0)
				sparks(target_pos)
				player.hurt(clampf(v / 230.0 * 42.0, 8.0, 70.0), "Scossa elettrica: %d V" % v)
			else:
				hud.say("Nessuna scossa (%.0f V)" % v)
			return
	player.swing = 1.0
	sim.act(p, a)
	if a in ["pa", "pb"]:
		sfx.flat("click", -14.0, 1.4)
	if a == "smash":
		player.shake = maxf(player.shake, 0.3)
	world.refresh(p)
	if p.kind in ["wedge", "governor", "latch"]:
		_refresh_all()

func _jumper(p: Part) -> void:
	var have := sim.jumper_at(p.node)
	if jump_from == "" and not have.is_empty():
		for v: Array in jump_vis:
			if v[0] == have:
				v[1].queue_free()
				jump_vis.erase(v)
				break
		sim.remove_jumper(have)
		hud.say("Ponticello rimosso")
		return
	if jump_from == "":
		jump_from = p.node
		hud.say("Primo capo su %s. Ora scegli il secondo morsetto." % p.node, Hud.AMBER)
		sfx.flat("click", -12.0)
		return
	if jump_from == p.node:
		jump_from = ""
		hud.say("Ponticello annullato")
		return
	var ends := world.anchors(jump_from, p.node)
	if ends.is_empty() or ends[0].global_position.distance_to(ends[1].global_position) > 2.6:
		hud.say("Il ponticello è troppo corto per arrivare fin lì.", Color(1, 0.6, 0.4))
		jump_from = ""
		return
	var j := sim.add_jumper(jump_from, p.node)
	hud.say("Ponticello fra %s e %s" % [jump_from, p.node], Hud.AMBER)
	jump_from = ""
	_draw_jumper(j)

func _draw_jumper(j: Dictionary) -> void:
	var ends := world.anchors(j.a, j.b)
	if ends.is_empty() or ends[0].global_position.distance_to(ends[1].global_position) > 2.6:
		return   # morsetti di un piano ora non in dettaglio: si disegna quando ci si arriva
	var a: Node3D = ends[0]
	var b: Node3D = ends[1]
	var par: Node3D = world.car if world.car.is_ancestor_of(a) else world
	var inv := par.global_transform.affine_inverse()
	var na := inv.basis * a.global_basis.z.normalized()
	var nb := inv.basis * b.global_basis.z.normalized()
	var pa := inv * a.global_position + na * 0.022
	var pb := inv * b.global_position + nb * 0.022
	var d := pa.distance_to(pb)
	var m := MeshInstance3D.new()
	m.mesh = World.tube(World.curve(pa, na * (0.04 + d * 0.25), pb, nb * (0.04 + d * 0.25), 22), 0.0026, 8)
	m.material_override = Mats.color(Color(0.80, 0.03, 0.55), 0.35)
	par.add_child(m)
	jump_vis.append([j, m])

func _missing_jumpers() -> void:
	for j in sim.jumpers:
		if not jump_vis.any(func(v): return v[0] == j):
			_draw_jumper(j)

func _clear_jumpers() -> void:
	for v: Array in jump_vis:
		v[1].queue_free()
	jump_vis.clear()
	jump_from = ""

# ------------------------------------------------------------------ ciclo

func _physics_process(dt: float) -> void:
	if world == null or player == null or hud == null or mode in [M.LOADING, M.PAUSE]:
		return
	sim.hand_force = 0.0
	sim.hand_door = 0
	if mode == M.PLAY:
		_target()
		_hold()
	sim.step(dt)
	world.apply_state()
	world.stream(menu_cam.global_position if mode == M.MENU else (Vector3(0, sim.yc + 1.6, 0) if player.riding else player.global_position + Vector3(0, 1.6, 0)))
	if mode == M.PLAY:
		player.tick(dt)
	elif mode == M.MENU:
		sim.player_load = 0.0
		sim.door_blocked = false
	_events()

func _hold() -> void:
	if target == null or hud.card.visible:
		return
	var i := 0 if (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_E)) else (1 if (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_physical_key_pressed(KEY_Q)) else -1)
	if i < 0 or i >= actions.size():
		return
	match actions[i][0]:
		"press": sim.press(target.id, 0.12)
		"wheel_up": sim.hand_force = sim.pl.hand_n * clampf(1.0 - sim.vm / 0.22, 0.0, 1.0)
		"wheel_dn": sim.hand_force = -sim.pl.hand_n * clampf(1.0 + sim.vm / 0.22, 0.0, 1.0)
		"door_open": sim.hand_door = 1
		"door_close": sim.hand_door = -1

func _target() -> void:
	var sp := get_world_3d().direct_space_state
	var a := player.cam.global_position
	var b := a - player.cam.global_basis.z * REACH
	var q := PhysicsRayQueryParameters3D.create(a, b, World.L_PICK)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	q.hit_from_inside = false
	var h := sp.intersect_ray(q)
	var p: Part = null
	if not h.is_empty():
		var ia := a
		var ib := b
		if sim.fly and player.riding:   # i solidi della cabina restano nel riferimento del vano
			var inv := world.fly_xf().affine_inverse()
			ia = inv * a
			ib = inv * b
		var w := sp.intersect_ray(PhysicsRayQueryParameters3D.create(ia, ib, World.L_WORLD))
		if w.is_empty() or a.distance_to(h.position) < ia.distance_to(w.position) + 0.075:
			p = h.collider.get_meta("part")
			target_mesh = h.collider.get_meta("mesh")
			target_pos = h.position
	target = p
	world.set_hover(p)
	actions = actions_for(p, player.tool) if p else []

func _process(dt: float) -> void:
	t += dt
	fps_n += 1
	fps_t += dt
	if fps_t >= 0.5:
		fps_l.text = "%d FPS" % roundi(fps_n / fps_t)
		fps_t = 0.0
		fps_n = 0
	if world == null or player == null or hud == null or mode == M.LOADING:
		return
	var eye := player.cam.global_position
	if mode == M.MENU:
		_menu_view(dt)
		eye = menu_cam.global_position
	else:
		player.frame(dt)
	slow -= dt
	if slow <= 0.0:
		slow = 0.05
		if mode != M.PAUSE:
			world.update_slow(0.05, eye)
			_loops(eye)
		if mode == M.PLAY:
			var hint := ""
			if target:
				if target.node != "" and player.tool == LiftSim.JUMP and jump_from != "":
					hint = "(da %s)" % jump_from
				hint += "F: scheda" if target.kind not in ["sdoor", "hswitch", "ladder", "goto"] else ""
			hud.show_target(target, actions, hint)
			hud.flight(sim, player)
			if player.tool == LiftSim.METER:
				var m := sim.meter()
				player.lcd.text = "%.1f V~" % m.v if m.v >= 0.5 else ("0.0  BIP" if m.cont else "0.L")
				hud.meter.text = "%s\nRosso %s   Nero %s" % ["%.1f V" % m.v if m.v >= 0.5 else ("0.0 V   continuità" if m.cont else "0.0 V   circuito aperto"), sim.probe_a.trim_suffix("~"), "terra" if sim.probe_b == "PE" else sim.probe_b.trim_suffix("~")]
			else:
				hud.meter.text = ""
	if mode != M.MENU:
		hud.update(dt, player)

func _menu_view(dt: float) -> void:
	menu_t += dt
	demo_t -= dt
	if demo_t < 0.0:
		demo_t = randf_range(9.0, 16.0)
		if sim.board.s == Board.S.IDLE:
			sim.press("C%d" % (0 if sim.yc > 1.0 else randi_range(1, 3) if world.top < 10 else randi_range(12, 40)), 0.3)
	var v := world.menu_view(menu_t)
	menu_cam.look_at_from_position(v[0], v[1])

func _loops(eye: Vector3) -> void:
	var mp := world.motor_pos()
	var fr := absf(sim.vm) / sim.pl.v50
	var drv := clampf(sim.motor_i / (sim.pl.i_nom * 1.17), 0.0, 1.4) if sim.motor_i > 0.5 else 0.0
	var kv := 1.0 if sim.pl.gear else 5.0      # la torre corre cinque volte tanto: stessi suoni, altra scala
	sfx.loop("motor", "motor" if sim.pl.gear else "gearless", mp, clampf(fr * 0.55 + drv * 0.25, 0.0, 1.2), clampf(0.25 + fr * 0.85, 0.05, 3.2), 3.2)
	sfx.loop("buzz", "hum", mp, drv * 0.6 if fr < 0.05 else drv * 0.15, 1.0, 2.0)
	sfx.loop("panel", "hum", world.panel_pos + Vector3(0, 1, 0.2), 0.10 if sim.net.volt("C1", "N") > 100.0 else 0.0, 1.0, 1.0)
	var v := absf(sim.vc)
	var cp := (world.fly_xf() * Vector3(0, sim.yc + 1.2, 0)) if sim.fly else Vector3(0, sim.yc + 1.2, 0)
	sfx.loop("ride", "ride", cp, clampf(v / kv * 0.30, 0.0, 0.9) if not sim.fly else 0.0, clampf(0.7 + v / kv * 0.12, 0.05, 2.0), 2.0)
	sfx.loop("wind", "wind", cp, clampf((v / kv - 2.0 / kv * 1.6) * 0.12 * kv * 0.6, 0.0, 1.4), clampf(0.6 + v / kv * 0.05, 0.3, 1.6), 5.0)
	sfx.loop("fan", "fan", cp + Vector3(-0.33, 1.0, 0.4), sim.glow("FAN") * 0.12, 1.0, 1.0)
	sfx.loop("doors", "roll", cp + Vector3(0, 0.9, 1.0), clampf(absf(sim.dv) * 0.55, 0.0, 0.6), 0.8 + absf(sim.dv) * 0.5, 2.0)
	sfx.loop("bell", "bell", cp + Vector3(0, 1.1, 0), 0.7 if sim.alarm() else 0.0, 1.0, 5.0)
	var out := world.outside(eye)
	sfx.loop("outside", "outside", eye + Vector3(0, 2, 0), 0.5 if out else 0.05, 1.0, 6.0)
	sfx.loop("room", "ambient", eye + Vector3(0, 1, 0), 0.0 if out else 0.16, 1.0, 6.0)
	if last_state != sim.board.s:
		if sim.board.s == Board.S.OPENING and last_state != Board.S.CLOSING and last_state != Board.S.OPEN:
			sfx.at("gong", cp + Vector3(0, 0.6, 0.9), -9.0)
		last_state = sim.board.s

func part_pos(id: String) -> Vector3:
	if world.nodes.has(id):
		for mi: MeshInstance3D in world.nodes[id]:
			if is_instance_valid(mi) and mi.is_visible_in_tree():
				if world.nodes[id].size() > 0 and sim.parts.has(id) and sim.P(id).kind == "wire":   # sul filo, non al centro della curva
					var v: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
					return mi.to_global(v[v.size() / 2])
				return mi.to_global(mi.mesh.get_aabb().get_center())
	return world.part_place(sim.P(id)) if sim.parts.has(id) else world.panel_pos

func _events() -> void:
	if sim.events.is_empty():
		return
	var all := false
	for e in sim.events:
		var pos := part_pos(e.part)
		match e.type:
			"log": if mode != M.MENU: hud.say(e.part)
			"relay": sfx.at("relay", pos, -16.0)
			"contactor": sfx.at("contactor", pos, -3.0, 1.0 if e.val > 0.5 else 0.88)
			"brake": sfx.at("brake", pos, -2.0, 1.1 if e.val > 0.5 else 0.92)
			"click": sfx.at("click", pos, -12.0)
			"trip":
				sfx.at("switch", pos, 2.0)
				all = true
			"break": all = true
			"spark":
				sfx.at("spark", pos, 2.0)
				sparks(pos)
				all = true
			"smoke": smoke(pos)
			"launch":
				world.on_launch(e.val)
				_launch_fx()
				if player.riding and player.on_roof:
					player.hurt(500.0, "Schiacciato contro il tetto a %d km/h" % int(e.val * 3.6))
				elif player.riding:
					player.shake = 1.0
				elif player.global_position.distance_to(world.mr) < 7.0:
					player.hurt(500.0, "Travolto dalla cabina in decollo")
				all = true
			"rope":
				sfx.at("rope", pos, 4.0)
				sfx.at("rope", Vector3(0, sim.yc + 2.8, 0.1), 0.0, 0.8)
				if player.riding: player.shake = 0.7
				all = true
			"crash":
				sfx.at("crash", pos, clampf(e.val * 1.2 - 8.0, -10.0, 8.0), clampf(1.2 - e.val * 0.03, 0.6, 1.2))
				var d := pos.distance_to(player.global_position)
				player.shake = maxf(player.shake, clampf(e.val / 10.0 * (1.0 - d / 40.0), 0.0, 1.0))
				if e.part == "CAR":
					if e.val > 3.0: smoke(Vector3(0, sim.yc + 0.1, 0.5))
					if player.riding and mode == M.PLAY:
						player.hurt(pow(maxf(e.val - 2.2, 0.0), 2.0) * 0.95, "Impatto della cabina a %.1f m/s" % e.val)
				all = true
			"governor":
				sfx.at("smash" if e.val > 0.5 else "switch", pos, -2.0, 1.3)
				all = true
			"safety":
				if e.val > 0.0:
					sfx.at("screech", pos, 5.0, 1.0)
					sparks(pos)
				else: sfx.at("smash", pos, -6.0, 0.8)
				all = true
			"door_end": sfx.at("door_end", pos, -11.0)
			"squash": player.hurt(0.9, "Le porte ti stanno schiacciando")
			"tool", "switch", "snip", "saw", "smash": sfx.at(e.type, pos, -4.0)
			"breaker": sfx.at("switch", pos, 0.0)
			"door": sfx.at("tool", pos, -6.0, 0.6)
			"jumper": sfx.flat("click", -8.0, 1.2)
	sim.events.clear()
	if all:
		_refresh_all()

func sparks(pos: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.amount = 60
	p.lifetime = 0.7
	p.explosiveness = 0.95
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0, 0.6, 0)
	m.spread = 180.0
	m.initial_velocity_min = 0.8
	m.initial_velocity_max = 4.0
	m.gravity = Vector3(0, -9.0, 0)
	m.scale_min = 0.4
	m.scale_max = 1.0
	p.process_material = m
	var q := BoxMesh.new()
	q.size = Vector3(0.004, 0.004, 0.004)
	q.material = Mats.color(Color(1.0, 0.62, 0.20), 0.5, 0.0, 14.0)
	p.draw_pass_1 = q
	p.position = pos
	p.add_to_group("effetti")
	add_child(p)
	p.emitting = true
	var l := OmniLight3D.new()
	l.light_color = Color(0.7, 0.85, 1.0)
	l.light_energy = 6.0
	l.omni_range = 4.0
	p.add_child(l)
	var tw := p.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.25)
	tw.tween_interval(1.0)
	tw.tween_callback(p.queue_free)

func smoke(pos: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.amount = 40
	p.lifetime = 4.0
	p.explosiveness = 0.6
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.25
	m.direction = Vector3.UP
	m.spread = 50.0
	m.initial_velocity_min = 0.2
	m.initial_velocity_max = 0.9
	m.gravity = Vector3(0, 0.15, 0)
	m.damping_min = 0.3
	m.damping_max = 0.6
	m.scale_min = 0.7
	m.scale_max = 1.8
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.5, 0.48, 0.45, 0.35), Color(0.5, 0.5, 0.5, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.4, 0.4)
	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.vertex_color_use_as_albedo = true
	sm.roughness = 1.0
	var tx := GradientTexture2D.new()
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(0.5, 0.0)
	var tg := Gradient.new()
	tg.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	tx.gradient = tg
	sm.albedo_texture = tx
	q.material = sm
	p.draw_pass_1 = q
	p.position = pos
	p.add_to_group("effetti")
	add_child(p)
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(5.5)
	tw.tween_callback(p.queue_free)
	return p

## Decollo: boato, colonna di polvere e scintille dove stava la sala macchina.
func _launch_fx() -> void:
	var at := world.mr
	var d := player.cam.global_position.distance_to(at)
	sfx.flat("boom", clampf(4.0 - d * 0.03, -10.0, 4.0))
	sfx.at("crash", at, 8.0, 0.7)
	sfx.at("glass", at, 4.0, 0.8)
	for i in 5:
		var s := smoke(at + Vector3(randf_range(-2.5, 2.5), randf_range(-1, 2.0), randf_range(-1.5, 4.0)))
		s.amount = 60
		s.lifetime = 5.0
		s.scale = Vector3.ONE
		var pm: ParticleProcessMaterial = s.process_material
		pm.emission_sphere_radius = 2.2
		pm.initial_velocity_min = 2.0
		pm.initial_velocity_max = 15.0
		pm.spread = 75.0
		pm.damping_min = 3.0
		pm.damping_max = 6.0
		pm.scale_min = 6.0
		pm.scale_max = 18.0
	for i in 6:
		sparks(at + Vector3(randf_range(-2, 2), randf_range(0, 2.5), randf_range(-1, 3)))

func _glass_fx(pos: Vector3) -> void:
	sfx.at("glass", pos, 0.0)
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.amount = 160
	p.lifetime = 1.6
	p.explosiveness = 0.97
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.9, 1.0, 0.1)
	m.spread = 180.0
	m.initial_velocity_min = 0.3
	m.initial_velocity_max = 2.4
	m.angular_velocity_min = -400.0
	m.angular_velocity_max = 400.0
	m.gravity = Vector3(0, -9.8, 0)
	m.scale_min = 0.3
	m.scale_max = 1.6
	p.process_material = m
	var q := PrismMesh.new()
	q.size = Vector3(0.035, 0.05, 0.004)
	q.material = Mats.color(Color(0.80, 0.92, 0.94), 0.08, 0.1)
	p.draw_pass_1 = q
	p.position = pos
	p.add_to_group("effetti")
	add_child(p)
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(2.2)
	tw.tween_callback(p.queue_free)

# ------------------------------------------------------------------ calcolo della luce indiretta (solo in sviluppo)

func _bake() -> void:
	var saved := []
	for mi: MeshInstance3D in world.find_children("*", "MeshInstance3D", true, false):
		if mi.gi_mode != GeometryInstance3D.GI_MODE_STATIC or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var o := mi.mesh.surface_get_material(s)
			if o:
				mi.set_surface_override_material(s, Mats.flat(o.resource_name))
	var t0 := Time.get_ticks_msec()
	world.gi.subdiv = VoxelGI.SUBDIV_512 if args.bake == "512" else VoxelGI.SUBDIV_256
	world.gi.bake(world)
	var err := ResourceSaver.save(world.gi.data, "res://assets/gi.res", ResourceSaver.FLAG_COMPRESS)
	print("GI calcolata in %d ms, errore %d" % [Time.get_ticks_msec() - t0, err])
	get_tree().quit()
