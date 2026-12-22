class_name Harness
extends Node
## Prove automatiche del gioco vero: schermate, giro del livello, avvio dell'eseguibile.

var m: Node
var views := {
	"menu": null,
	"hall0": [Vector3(0.3, 0.05, 5.4), 0.0, -0.02], "lobby": [Vector3(-3.6, 0.05, 2.6), -2.4, 0.0], "hall3": [Vector3(-3.2, 9.62, 6.6), -0.55, -0.03], "open2": [Vector3(4.0, 6.42, 6.9), 0.75, -0.05],
	"doors": [Vector3(0.25, 0.05, 2.5), 0.05, 0.0], "lop": [Vector3(0.72, 0.05, 1.95), 0.0, -0.75], "stairs": [Vector3(-2.4, 3.25, 1.0), 0.05, -0.1], "stairs2": [Vector3(-3.0, 11.25, -3.6), 2.9, 0.1],
	"car": [Vector3(-0.25, 0.05, 0.62), -0.55, -0.1], "carback": [Vector3(0.3, 0.05, -0.3), 2.8, 0.0], "cop": [Vector3(-0.1, 0.05, 0.45), -1.5, -0.25],
	"mr": [Vector3(-0.75, 20.05, 1.9), -0.75, -0.35], "machine": [Vector3(1.55, 20.05, 0.9), 0.95, -0.55], "machine2": [Vector3(-0.72, 20.05, 0.75), -0.75, -0.65], "panel": [Vector3(2.35, 20.05, -0.75), 0.0, -0.33], "panel_low": [Vector3(2.2, 20.05, -1.05), 0.0, -0.85],
	"cartop": [Vector3(0.1, 2.25, 0.62), 0.25, -0.75], "shaftup": [Vector3(0.1, 2.25, 0.5), 0.6, 0.9], "pit": [Vector3(-0.3, -1.37, 0.66), -0.4, -0.35], "jbox": [Vector3(0.2, 2.25, 0.45), -1.9, 0.05], "govern": [Vector3(-0.35, 20.05, 1.3), 0.45, -0.75],
	"entry_open": [Vector3(0.6, 0.05, 6.2), 3.2, -0.05], "mr_open": [Vector3(-2.6, 20.05, 0.85), -1.5, -0.1], "roof": [Vector3(3.5, 20.05, 6.5), 0.5, 0.0], "outside": [Vector3(-6.0, 0.05, 18.0), -0.45, 0.32], "outside2": [Vector3(12.0, 0.05, 21.0), 0.6, 0.30]}

# punti di vista del grattacielo: [posizione, direzione, inclinazione, quota cabina, porte aperte al piano]
var views_t := {
	"t_menu": null, "t_plaza": [Vector3(8, 0.05, -15), 2.62, 0.12, 0.0], "t_up": [Vector3(4, 0.05, -9), 2.75, 0.95, 24.0], "t_far": [Vector3(-34, 0.05, -40), 3.85, 0.55, 60.0], "t_entry": [Vector3(5.5, 0.05, -4), 3.14, 0.05, 0.0],
	"t_lobby": [Vector3(5.4, 0.05, 3.2), 0.9, 0.0, 0.0], "t_lobby2": [Vector3(9.5, 0.05, 18.0), 0.5, 0.0, 0.0], "t_doors0": [Vector3(0.3, 0.05, 3.6), 0.05, 0.0, 0.0, 0], "t_lop": [Vector3(0.80, 0.05, 2.2), -0.1, -0.5, 0.0],
	"t_hall": [Vector3(4.2, 112.05, 5.4), 0.85, -0.02, 112.0, 32], "t_office": [Vector3(3.6, 119.05, 6.0), -2.2, -0.05, 112.0], "t_site": [Vector3(5.0, 105.05, 6.0), -2.4, -0.05, 112.0], "t_window": [Vector3(12.0, 154.05, 6.0), -1.1, -0.15, 0.0],
	"t_goto": [Vector3(-0.6, 28.05, 5.2), 3.14, 0.0, 0.0], "t_stairs": [Vector3(-1.0, 28.05, 7.9), 2.7, -0.1, 0.0], "t_stairs2": [Vector3(-2.3, 29.8, 11.8), 0.0, 0.1, 0.0],
	"t_car": [Vector3(-0.5, 70.05, 0.6), -0.55, -0.08, 70.0], "t_carview": [Vector3(0.0, 140.05, 0.4), 0.25, -0.25, 140.0], "t_cardown": [Vector3(-0.3, 140.05, -0.6), 0.5, -0.9, 140.0], "t_cop": [Vector3(0.25, 70.05, 0.45), -1.62, -0.25, 70.0], "t_carin": [Vector3(0.2, 70.05, -0.6), 3.0, 0.0, 70.0, 20],
	"t_cartop": [Vector3(0.2, 72.49, -0.65), 2.9, -0.55, 70.0], "t_cartop2": [Vector3(-0.3, 72.49, 0.65), -0.5, -0.65, 70.0], "t_shaftup": [Vector3(0.6, 72.49, -0.7), 2.4, 1.0, 70.0], "t_pit": [Vector3(0.45, -3.17, -0.95), 2.75, -0.15, 40.0], "t_pit2": [Vector3(0.9, -3.17, 0.85), 0.9, -0.2, 40.0],
	"t_mr": [Vector3(1.9, 180.55, 3.9), 0.62, -0.25, 0.0], "t_machine": [Vector3(1.05, 180.55, 0.9), 1.35, -0.4, 0.0], "t_machine2": [Vector3(-0.3, 180.55, 2.35), 0.0, -0.4, 0.0], "t_brake": [Vector3(0.75, 180.55, -0.8), 2.35, -0.45, 0.0], "t_panel": [Vector3(1.6, 180.55, 1.6), -1.57, -0.1, 0.0], "t_gov": [Vector3(0.75, 180.55, -1.15), -2.4, -0.9, 0.0],
	"t_roof": [Vector3(8.0, 178.55, 9.0), 0.55, 0.05, 0.0], "t_roofedge": [Vector3(4.5, 178.55, 2.2), 0.35, -0.35, 0.0], "t_mrdoor": [Vector3(1.0, 178.55, 9.6), 0.0, 0.15, 0.0]}

func wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func shot(path: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)

func run(main: Node, args: Dictionary) -> void:
	m = main
	if args.has("tour"):
		await tour(args.tour, args.get("only", ""))
	elif args.has("perf"):
		await perf(args.perf)
	elif args.has("smoke-test"):
		await smoke()
	elif args.has("playtest"):
		await playtest(args.playtest)
	elif args.has("play"):
		await wait(30)
		m.new_game()
		return
	m.leave()

func fps(n := 60) -> float:
	var t0 := Time.get_ticks_usec()
	await wait(n)
	return n / ((Time.get_ticks_usec() - t0) / 1e6)

func tour(dir: String, only: String) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await wait(40)
	var tw: bool = m.level == "torre"
	if only == "" or ("t_menu" if tw else "menu") in only.split(","):
		await shot(dir + ("/t_menu.png" if tw else "/menu.png"))
	m.new_game()
	m.player.god = true
	m.player.frozen = true
	var sim: LiftSim = m.sim
	if tw:
		await tour_t(dir, only)
		return
	for n in views:
		if views[n] == null or (only != "" and not n in only.split(",")):
			continue
		var v: Array = views[n]
		for id in ["PDOOR", "LCOV0", "CCOV", "XBOX"]:
			var p := sim.P(id)
			p.st.open = (id == "PDOOR" and n.begins_with("panel")) or (id == "XBOX" and n.begins_with("cartop"))
			m.world.refresh(p)
		for dn in m.world.doors:
			m.world.doors[dn].want = 1.0 if n in ["entry_open", "mr_open"] else 0.0
		if n in ["car", "carback", "cop", "doors"]:
			sim.dp = 1.0; sim.lp[0] = 1.0
			sim.press("CDO", 30.0)
		else:
			sim.pressed.erase("CDO"); sim.set_base("CDO", false); sim.dp = 0.0; sim.lp[0] = 0.0
		sim.yc = 9.6 if n == "pit" else 0.0
		sim.yw = 16.0 - sim.yc
		m.player.place(v[0], v[1], v[2])
		await wait(45)
		var f: float = await fps(30)
		await shot("%s/%s.png" % [dir, n])
		print("%-10s %5.1f fps  draw %d  prim %dk" % [n, f, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])

func tour_t(dir: String, only: String) -> void:
	var sim: LiftSim = m.sim
	for n in views_t:
		if views_t[n] == null or (only != "" and not n in only.split(",")):
			continue
		var v: Array = views_t[n]
		sim.factory()
		sim.yc = v[3]; sim.yw = sim.pl.travel - v[3]; m.world.prev_y = v[3]
		if v.size() > 4:
			sim.lp[v[4]] = 1.0; sim.dp = 1.0; sim.press("CDO", 30.0)
		sim.P("PDOOR").st.open = n == "t_panel"
		sim.P("XBOX").st.open = n == "t_cartop"
		m.world.doors["N_entrydoor"].want = 1.0 if n == "t_entry" else 0.0
		m.world.doors["N_mrdoor"].want = 1.0 if n == "t_mrdoor" else 0.0
		m.world.stream(v[0] + Vector3(0, 1.6, 0), true)
		m._refresh_all()
		m.player.riding = false
		m.player.place(v[0], v[1], v[2])
		await wait(50)
		var f: float = await fps(30)
		await shot("%s/%s.png" % [dir, n])
		print("%-10s %5.1f fps  draw %d  prim %dk" % [n, f, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])

func smoke() -> void:
	await wait(20)
	m.new_game()
	var missing := []
	if m.world is Tower:      # i piani si caricano a gruppi: li percorre tutti
		var seen := {}
		for f: int in range(2, m.sim.pl.floors, 5) + [m.world.top]:
			m.world.stream(Vector3(0, m.world.fy[f] + 1.6, 5), true)
			for id in m.world.nodes: seen[id] = true
			for i in range(f - 2, f + 3):
				if i < m.sim.pl.floors and m.world.slot_at(i) == null: missing.append("piano %d non caricato" % i)
		for p: Part in m.sim.order:
			if not seen.has(p.id): missing.append(p.id)
	else:
		for p: Part in m.sim.order:
			if not m.world.nodes.has(p.id):
				missing.append(p.id)
	print("Componenti senza corpo selezionabile: ", missing)
	m.sim.press("C2", 0.3)
	var f: float = await fps(240)
	print("Fluidità %.0f fps, cabina a %.2f m" % [f, m.sim.yc])
	print("SMOKE OK" if missing.is_empty() and m.sim.yc > 0.5 else "SMOKE FALLITO")

## Costo di ogni effetto nel punto di vista indicato.
func perf(n: String) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await wait(20)
	m.new_game()
	m.player.god = true
	m.player.frozen = true
	var v: Array = views[n]
	m.player.place(v[0], v[1], v[2])
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var e: Environment = m.world.env.environment
	var lights: Array = m.world.find_children("*", "Light3D", true, false)
	var meas := func(l: String):
		await wait(12)
		var c := 0.0
		var g := 0.0
		var t0 := Time.get_ticks_usec()
		for i in 20:
			await get_tree().process_frame
			c += RenderingServer.viewport_get_measured_render_time_cpu(vp)
			g += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		print("%-22s %6.1f ms/frame   render cpu %5.1f  gpu %5.1f   script %4.1f  fisica %4.1f  draw %d" % [l, (Time.get_ticks_usec() - t0) / 20000.0, c / 20, g / 20, Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	await wait(20)
	await meas.call("tutto")
	if m.args.get("set", "a") == "c":   # modi di portare 1200 righe sullo schermo reale
		get_window().mode = Window.MODE_FULLSCREEN
		await wait(20)
		var w := get_window()
		print("finestra ", w.size, "  scala ", get_viewport().scaling_3d_scale)
		await meas.call("1200p + FSR2")
		get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR; get_viewport().use_taa = true; await meas.call("1200p + TAA + FSR1")
		get_viewport().use_taa = false; get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT; w.content_scale_size = Vector2i(1920, 1200); await wait(5)
		get_viewport().scaling_3d_scale = 1.0; await meas.call("tutto a 1920x1200")
		return
	if m.args.get("set", "a") == "a":
		m.set_physics_process(false); await meas.call("senza simulazione"); m.set_physics_process(true)
		m.world.gi.visible = false; await meas.call("senza GI"); m.world.gi.visible = true
		e.ssil_enabled = false; await meas.call("senza SSIL"); e.ssil_enabled = true
		e.ssao_enabled = false; await meas.call("senza SSAO"); e.ssao_enabled = true
		e.ssr_enabled = false; await meas.call("senza SSR"); e.ssr_enabled = true
		e.volumetric_fog_enabled = false; await meas.call("senza nebbia vol."); e.volumetric_fog_enabled = true
		m.world.sun.shadow_enabled = false; await meas.call("senza ombre sole"); m.world.sun.shadow_enabled = true
		m.world.set_meta("nosh", true); await meas.call("senza ombre lampade"); m.world.remove_meta("nosh")
		get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; await meas.call("senza FSR2")
		return
	var sun: DirectionalLight3D = m.world.sun
	sun.light_angular_distance = 0.0; await meas.call("sole netto")
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; await meas.call("  + 2 cascate")
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW); await meas.call("  + ombre lampade basse")
	m.world.set_meta("nosh", true); await meas.call("  + senza ombre lampade")
	m.world.set_meta("nolamps", true); await meas.call("  + senza lampade")
	sun.visible = false; m.world.set_meta("nosun", true); await meas.call("  + senza sole")
	e.ssao_enabled = false; e.ssr_enabled = false; e.volumetric_fog_enabled = false; m.world.gi.visible = false; await meas.call("  + senza effetti")
	for t in Mats.cache.values():
		if t is StandardMaterial3D: t.uv1_triplanar = false
	await meas.call("  + senza triplanare")
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; await meas.call("  + senza FSR2")

# ------------------------------------------------------------------ prova di gioco con comandi simulati

var bad := 0

func ck(c: bool, t: String) -> void:
	if not c: bad += 1
	print(("  ok    " if c else "  FAIL  ") + t)

func secs(x: float) -> void:
	for i in int(x * 120.0):
		await get_tree().physics_frame

func key(k: int, hold := 0.05) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await secs(hold)

func aim(p: Vector3) -> void:
	var d: Vector3 = (p - m.player.cam.global_position).normalized()
	m.player.yaw = atan2(-d.x, -d.z)
	m.player.pitch = asin(d.y)
	await get_tree().process_frame
	await secs(0.05)
	if m.args.has("dbg"): print("        mira %s da %s: %s, camera %s" % [p, m.player.global_position, m.target.id if m.target else "-", m.player.cam.global_position])

## Oggetti vivi: il minimo in tre secondi, perche' suoni e messaggi in corso ne aggiungono qualcuno per pochi istanti.
func objects() -> int:
	var n := 1 << 30
	for i in 360:
		await get_tree().physics_frame
		n = mini(n, int(Performance.get_monitor(Performance.OBJECT_COUNT)))
	return n

## Cammina verso un punto con i tasti veri; restituisce false se resta bloccato.
func walk(p: Vector3, near := 0.12, tmax := 9.0) -> bool:
	var pl: Player = m.player
	var n := 0
	Input.action_press("forward")
	while Vector2(p.x - pl.global_position.x, p.z - pl.global_position.z).length() > near and n < tmax * 120:
		pl.yaw = atan2(-(p.x - pl.global_position.x), -(p.z - pl.global_position.z))
		pl.pitch = 0.0
		await get_tree().physics_frame
		n += 1
	Input.action_release("forward")
	await secs(0.15)
	return n < tmax * 120

func until(f: Callable, tmax: float) -> bool:
	for i in int(tmax * 120):
		if f.call(): return true
		await get_tree().physics_frame
	return false

## Guarda il componente e usa l'attrezzo indicato con il tasto dato.
func use_on(id: String, tool := 0, k := KEY_E, hold := 0.05) -> String:
	await key(KEY_1 + tool)
	await aim(m.part_pos(id))
	var got: String = m.target.id if m.target else "nulla"
	await key(k, hold)
	return got

func playtest(which: String) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await wait(20)
	m.new_game()
	await secs(0.5)
	var sim: LiftSim = m.sim
	var pl: Player = m.player
	var w: World = m.world
	if w is Tower:
		await playtest_t(which, sim, pl, w)
		print("PROVA %s: %s" % [which, "OK" if bad == 0 else "%d FALLITI" % bad])
		return
	match which:
		"reach":
			await reach(sim, w)
		"ui":
			var o: String = m.args.get("out", "user://")
			m.to_menu(); await wait(30); await shot(o + "/menu.png")
			m.menu.show_levels(); await wait(10); await shot(o + "/levels.png")
			m.menu.show_options(m.menu.show_main); await wait(10); await shot(o + "/options.png")
			m.menu.toggle_help(); await wait(10); await shot(o + "/help.png")
			m.menu.toggle_help(); m.resume(); await secs(0.2); m.pause(); await wait(10); await shot(o + "/pause.png")
			m.resume()
			pl.place(m.world.panel_pos + Vector3(0.05, 0.05, 1.15)); sim.P("PDOOR").st.open = true; w.refresh(sim.P("PDOOR"))
			await secs(0.3); await aim(m.part_pos("BRD")); m.toggle_card(); await wait(20); await shot(o + "/card.png"); m.toggle_card()
			m.hud.diag_p.visible = true
			sim.act(sim.P("I_VF_M2"), "cut"); w.refresh(sim.P("I_VF_M2")); await use_on("X:K8", 4); await use_on("X:M0", 4, KEY_Q)
			await aim(m.part_pos("I_VF_M2")); await wait(20); await shot(o + "/cut.png"); m.hud.diag_p.visible = false
			pl.hurt(200.0, "Prova"); await wait(20); await shot(o + "/dead.png")
			m.respawn(); await secs(0.2)
			m._apply_vsync(true); ck(DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_ENABLED, "VSync attivo: %.0f fps" % await fps(60))
			m._apply_vsync(false); ck(DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED, "VSync disattivato: %.0f fps" % await fps(60))
		"leak":
			var P := Performance
			var snap := func() -> Array:
				return [int(P.get_monitor(P.OBJECT_COUNT)), int(P.get_monitor(P.OBJECT_NODE_COUNT)), int(P.get_monitor(P.OBJECT_ORPHAN_NODE_COUNT)), int(P.get_monitor(P.OBJECT_RESOURCE_COUNT)), sim.net.el_names.size(), P.get_monitor(P.MEMORY_STATIC) / 1048576.0, P.get_monitor(P.RENDER_VIDEO_MEM_USED) / 1048576.0]
			var first := []
			var last := []
			var nc := int(m.args.get("cycles", "14"))
			for c in nc:
				m.new_game()
				for id in ["W_BR", "ROPE1", "I_VF_M1"]: sim.act(sim.P(id), "cut")
				for k in 6:
					var j := sim.add_jumper("K1", "K%d" % (k + 2)); m._draw_jumper(j)
				for k in 4: m.sparks(Vector3(0, 1, 3)); m.smoke(Vector3(0, 1, 3))
				for id in ["BRD", "VF", "MOTOR", "W_BR"]: m.hud.open_card(sim.P(id)); await secs(0.05)
				m.hud.close_card()
				for t in 9: m.set_tool(t, true)
				for k in 10: m.hud.say("prova %d" % k)
				for l: float in [0.0, 1.0]:
					sim.lp[0] = l; await secs(0.1)
				m._clear_jumpers()
				for j in sim.jumpers.duplicate(): sim.remove_jumper(j)
				sim.press("C2"); await secs(2.0)
				m.pause(); m.menu.show_options(m.menu.show_pause); m.menu.toggle_help(); m.menu.toggle_help(); await secs(0.05)
				m.resume(); sim.repair_all(); m._refresh_all(); m.to_menu()
				await secs(9.0)    # tempo perche' fumo, scintille e messaggi finiscano
				last = snap.call()
				if c in [3, nc - 1]: last[0] = await objects()
				if c == 3: first = last
				if c in [0, 3, nc - 1] or m.args.has("dbg"): print("        giro %2d: oggetti %d nodi %d orfani %d risorse %d elementi rete %d RAM %.1f MB video %.1f MB" % ([c + 1] + last))
			ck(last[0] - first[0] <= 3 and last[1] == first[1] and last[2] == first[2], "oggetti e nodi stabili (%+d, %+d, orfani %+d)" % [last[0] - first[0], last[1] - first[1], last[2] - first[2]])
			ck(last[3] - first[3] <= 2 and last[4] == first[4], "risorse e rete elettrica stabili (%+d, %+d)" % [last[3] - first[3], last[4] - first[4]])
			ck(last[5] - first[5] < 1.0 and last[6] - first[6] < 2.0, "memoria stabile (RAM %+.2f MB, video %+.2f MB)" % [last[5] - first[5], last[6] - first[6]])
		"ride":
			ck(await walk(Vector3(0.70, 0, 2.05)), "cammino fino alla pulsantiera di piano")
			var g := await use_on("BU0")
			ck(g == "BU0" and sim.board.up[0] or sim.dp > 0.0, "premo la chiamata con E (mirato: %s)" % g)
			ck(await until(func(): return sim.lp[0] > 0.95, 8.0), "le porte si aprono")
			ck(await walk(Vector3(0, 0, 1.75)) and await walk(Vector3(0.05, 0, 0.25)), "entro in cabina")
			ck(pl.riding, "il gioco sa che sono in cabina")
			g = await use_on("C3", 0, KEY_E, 0.2)
			ck(g == "C3" and sim.board.calls[3], "premo il 3 in cabina (mirato: %s)" % g)
			ck(await until(func(): return sim.vc > 0.9, 14.0), "la cabina parte e va a %.2f m/s" % sim.vc)
			var e := 0.0
			var ce := 0.0
			for i in 200:
				await get_tree().physics_frame
				e = maxf(e, absf(pl.global_position.y - sim.yc - 0.0))
				ce = maxf(ce, absf(pl.cam.global_position.y - sim.yc - pl.height + 0.12))
			ck(e < 0.04, "resto fermo sul pavimento in corsa (scarto %.3f m, visuale %.3f)" % [e, ce])
			ck(await until(func(): return sim.lp[3] > 0.95, 20.0), "arrivo al 3 e porte aperte, quota %.3f" % sim.yc)
			ck(await walk(Vector3(0, 0, 2.6)), "esco al piano 3")
			ck(absf(pl.global_position.y - 9.6) < 0.05 and not pl.riding, "sono al piano 3, quota %.2f" % pl.global_position.y)
		"stairs":
			ck(await walk(Vector3(-1.9, 0, 2.3)), "davanti alle scale")
			ck(await walk(Vector3(-1.9, 0, 0.8)), "nel vano scale")
			for f in 6:
				var ok: bool = await walk(Vector3(-1.85, 0, 0.55)) and await walk(Vector3(-1.85, 0, -3.5)) and await walk(Vector3(-2.95, 0, -3.5)) and await walk(Vector3(-2.95, 0, 0.55))
				ck(ok and absf(pl.global_position.y - 3.2 * (f + 1)) < 0.9, "rampa %d, quota %.2f" % [f + 1, pl.global_position.y])
			print("        posizione ", pl.global_position)
		"doors":   # attraversa a piedi ogni porta, senza mai spostare il giocatore di peso
			var blocked: bool = not await walk(Vector3(0.88, 0, 8.6), 0.12, 3.0)
			ck(blocked and pl.global_position.z < 8.1, "ingresso chiuso: non si passa (z %.2f)" % pl.global_position.z)
			await walk(Vector3(0.7, 0, 6.9))
			var g := await use_on("N_entrydoor")
			await secs(1.5)
			ck(w.doors["N_entrydoor"].open > 0.99, "apro l'ingresso (mirato: %s)" % g)
			ck(await walk(Vector3(0.75, 0, 7.4)) and await walk(Vector3(0.75, 0, 10.0)), "esco dal palazzo, z %.2f" % pl.global_position.z)
			ck(await walk(Vector3(0.75, 0, 7.4)) and await walk(Vector3(-1.9, 0, 4.0)), "rientro, z %.2f" % pl.global_position.z)
			ck(await walk(Vector3(-1.9, 0, 0.8)), "vano scale")
			for f in 6:
				await walk(Vector3(-1.85, 0, 0.55)); await walk(Vector3(-1.85, 0, -3.5)); await walk(Vector3(-2.95, 0, -3.5)); await walk(Vector3(-2.95, 0, 0.55))
			ck(absf(pl.global_position.y - 20.0) < 0.05, "in cima alle scale, quota %.2f" % pl.global_position.y)
			await walk(Vector3(-2.2, 0, 0.75))
			blocked = not await walk(Vector3(-0.8, 0, 0.75), 0.12, 2.0)
			ck(blocked and pl.global_position.x < -1.2, "sala macchina chiusa: non si passa (x %.2f)" % pl.global_position.x)
			await walk(Vector3(-2.3, 0, 0.75))
			g = await use_on("N_mrdoor")
			await secs(1.5)
			ck(w.doors["N_mrdoor"].open > 0.99, "apro la sala macchina (mirato: %s)" % g)
			ck(await walk(Vector3(-0.75, 0, 0.75)), "entro in sala macchina, x %.2f" % pl.global_position.x)
			ck(await walk(Vector3(-0.7, 0, 1.7)) and await walk(Vector3(1.6, 0, 1.7)) and await walk(Vector3(2.35, 0, -0.7)), "arrivo al quadro a piedi, %s" % pl.global_position)
			g = await use_on("PDOOR"); await secs(0.2)
			ck(sim.P("PDOOR").has("open"), "apro il quadro (mirato: %s)" % g)
			ck(await walk(Vector3(1.6, 0, 1.7)) and await walk(Vector3(-0.7, 0, 1.7)) and await walk(Vector3(-0.75, 0, 0.75)) and await walk(Vector3(-2.3, 0, 0.75)), "esco dalla sala macchina, x %.2f" % pl.global_position.x)
			ck(await walk(Vector3(-2.45, 0, 2.6)), "esco sul tetto, z %.2f" % pl.global_position.z)
		"tamper":
			# quadro: apro, tolgo un fusibile, taglio un filo, misuro, ponticello
			pl.place(m.world.panel_pos + Vector3(0.05, 0.05, 1.15))
			await secs(0.3)
			var g := await use_on("PDOOR")
			await secs(0.3)
			ck(sim.P("PDOOR").has("open"), "apro il quadro (mirato: %s)" % g)
			g = await use_on("F110")
			ck(sim.P("F110").has("removed"), "estraggo il fusibile 110 V (mirato: %s)" % g)
			await secs(0.2)
			ck(sim.net.volt("K21") < 5.0, "la catena delle sicurezze resta senza tensione")
			g = await use_on("F110")
			ck(not sim.P("F110").has("removed"), "lo reinserisco")
			var hit := 0
			var miss := []
			for l: Array in sim.leads:
				await aim(m.part_pos(l[2]))
				if m.target and m.target.id == l[2]: hit += 1
				else: miss.append("%s>%s" % [l[2], m.target.id if m.target else "-"])
			ck(hit > sim.leads.size() * 0.8, "fili interni raggiungibili con il mirino: %d su %d  %s" % [hit, sim.leads.size(), miss])
			pl.place(m.world.panel_pos + Vector3(-0.38, 0.05, 1.0))
			await secs(0.2)
			g = await use_on("I_VF_M2", 3)
			ck(sim.P("I_VF_M2").has("cut"), "taglio una fase dell'inverter (mirato: %s)" % g)
			await secs(0.5)
			ck(sim.inv_fault == "FASE", "l'inverter segnala mancanza fase (%s)" % sim.inv_fault)
			g = await use_on("I_VF_M2", 7)
			await secs(0.5)
			ck(not sim.P("I_VF_M2").has("cut") and sim.inv_fault == "", "lo riparo con i ricambi")
			g = await use_on("X:P24", 4, KEY_E)
			await use_on("X:M0", 4, KEY_Q)
			ck(absf(sim.meter().v - 24.0) < 1.0, "multimetro: %.1f V (mirato: %s)" % [sim.meter().v, g])
		"access":
			# tetto cabina dalla botola, poi fossa
			pl.place(Vector3(0.1, 0.05, 0.3))
			await secs(0.2)
			await use_on("HATCH")
			await secs(0.2)
			ck(sim.P("HATCH").has("open"), "apro la botola")
			await aim(m.part_pos("HATCH"))
			m.use(0)
			await secs(0.6)
			ck(pl.on_roof and pl.global_position.y > 2.0, "salgo sul tetto della cabina, quota %.2f" % pl.global_position.y)
			var g := await use_on("JREC")
			ck(not sim.P("JREC").base, "selettore in ispezione (mirato: %s)" % g)
			await secs(1.0)
			await key(KEY_1)
			await aim(m.part_pos("BRU"))
			sim.press("BRU", 4.0)
			await secs(4.0)
			ck(sim.yc > 0.4 and pl.on_roof and pl.global_position.y > sim.yc + 2.0, "in ispezione salgo con la cabina a %.2f m, io a %.2f" % [sim.yc, pl.global_position.y])
			sim.act(sim.P("JREC"), "flip")
			pl.place(Vector3(0, 0.05, 2.0))
			sim.repair_all(); sim.yc = 9.6; sim.yw = 6.4
			await secs(0.5)
			await use_on("LDOOR0", 6)
			await secs(2.0)
			ck(sim.lp[0] > 0.9, "apro la porta di piano con la chiave triangolare")
			ck(await walk(Vector3(0.1, 0, 1.32), 0.08), "mi affaccio al vano")
			await aim(Vector3(-0.885, 0.75, 0.56))
			g = m.target.id if m.target else "-"
			await key(KEY_E)
			ck(g == "LADDER", "dalla porta aperta vedo la scaletta (mirato: %s)" % g)
			await secs(0.5)
			ck(absf(pl.global_position.y + 1.4) < 0.15, "scendo in fossa, quota %.2f" % pl.global_position.y)
			await use_on("JHSG")
			ck(not sim.P("JHSG").base, "premo lo stop di fossa")
			g = await use_on("LADDER")
			ck(g == "LADDER", "dalla fossa uso la scaletta (mirato: %s)" % g)
			await secs(0.3)
			ck(absf(pl.global_position.y) < 0.1, "risalgo al piano")
		"fall":
			sim.yc = 12.8; sim.yw = 3.2; w.apply_state(true)
			pl.place(Vector3(0, 12.85, 0.2))
			await secs(0.5)
			for i in 5: sim.act(sim.P("ROPE%d" % i), "cut")
			await secs(1.5)
			ck(sim.sg_on and sim.yc > 11.0 and pl.health > 60.0, "funi tagliate: il paracadute tiene a %.2f m, salute %d" % [sim.yc, pl.health])
			for i in 2: sim.act(sim.P("SG%d" % i), "remove")
			var vm := 0.0
			for i in 300:
				await get_tree().physics_frame
				vm = minf(vm, sim.vc)
			ck(vm < -9.0, "senza cunei cade a %.1f m/s" % -vm)
			print("        impatto %.1f m/s, salute %d, in cabina %s, quota %.2f / io %.2f, danni %.2f" % [sim.last_impact, pl.health, pl.riding, sim.yc, pl.global_position.y, sim.car_dmg])
			ck(m.mode == m.M.DEAD, "l'impatto è mortale e compare la schermata")
			await shot(m.args.get("out", "user://") + "/dead.png")
			m.respawn()
			sim.repair_all(); m._refresh_all()
			await secs(1.0)
			sim.press("C1")
			ck(await until(func(): return sim.lp[1] > 0.9, 60.0), "dopo il ripristino torna a funzionare")
		"cards":
			var n := 0
			for p: Part in sim.order + w.extra.values() + w.terms.values():
				m.hud.open_card(p)
				for t in 9:
					n += m.actions_for(p, t).size()
				w.set_hover(p)
				if n % 40 == 0: await get_tree().process_frame
			m.hud.close_card()
			w.set_hover(null)
			ck(n > 500, "aperte %d schede, %d interventi" % [sim.order.size() + w.extra.size() + w.terms.size(), n])
			var none := []
			for p: Part in sim.order:
				var k := p.props.size()
				for t in 9:
					for a: Array in m.actions_for(p, t):
						if a[0] != "none": k += 1
				if k == 0: none.append(p.id)
			print("        senza interventi da integri: ", none)
			# salvataggio e ricarica
			sim.act(sim.P("W_BR"), "cut"); sim.P("BRD").props.VKN.val = 1.6; sim.apply(sim.P("BRD"))
			sim.add_jumper("K1", "K8")
			var had := FileAccess.file_exists(m.SAVES[m.level])
			var old := FileAccess.get_file_as_string(m.SAVES[m.level]) if had else ""
			m.save_game()
			m.new_game()
			ck(not sim.P("W_BR").has("cut"), "nuova partita: impianto integro")
			m.load_game()
			await secs(0.3)
			ck(sim.P("W_BR").has("cut") and absf(sim.P("BRD").pv("VKN") - 1.6) < 0.01 and sim.jumpers.size() == 1 and m.jump_vis.size() == 1, "salvataggio e ricarica conservano filo tagliato, taratura e ponticello")
			var sd: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(m.SAVES[m.level]))
			var cutp: Dictionary = sd.duplicate(true); cutp.p = [1.0]
			var cuts: Dictionary = sd.duplicate(true); cuts.sim.erase("yc")
			ck(m._valid_save(sd) and not (m._valid_save(null) or m._valid_save({}) or m._valid_save(cutp) or m._valid_save(cuts)), "salvataggi rovinati riconosciuti e rifiutati")
			FileAccess.open(m.SAVES[m.level], FileAccess.WRITE).store_string('{"sim": {}, "p": 3')
			m.load_game()
			ck(sim.P("W_BR").has("cut") and m.mode == m.M.PLAY, "con un file illeggibile la partita in corso resta com'e'")
			if had: FileAccess.open(m.SAVES[m.level], FileAccess.WRITE).store_string(old)
			else: DirAccess.remove_absolute(ProjectSettings.globalize_path(m.SAVES[m.level]))
			# opzioni
			var s0: Dictionary = m.set_.duplicate()
			m.set_.fps = false; m.apply_settings(); ck(not m.fps_l.visible, "contatore FPS spento dalle opzioni")
			m.set_.fps = true; m.apply_settings(); ck(m.fps_l.visible and m.fps_l.text.ends_with("FPS"), "contatore FPS acceso: %s" % m.fps_l.text)
			if DisplayServer.get_name() != "headless":
				m._apply_vsync(true); ck(DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_ENABLED, "VSync attivo")
				m._apply_vsync(false); ck(DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED, "VSync disattivato")
			m.set_ = s0
			var o: String = m.args.get("out", "user://")
			m.pause(); await wait(10); await shot(o + "/pause.png")
			m.menu.show_options(m.menu.show_pause); await wait(10); await shot(o + "/options.png")
			m.menu.toggle_help(); await wait(10); await shot(o + "/help.png")
			m.menu.toggle_help(); m.resume()
			pl.place(m.world.panel_pos + Vector3(0.05, 0.05, 1.15)); sim.P("PDOOR").st.open = true; w.refresh(sim.P("PDOOR"))
			await secs(0.3); await aim(m.part_pos("BRD")); m.toggle_card(); await wait(20); await shot(o + "/card.png")
	print("PROVA %s: %s" % [which, "OK" if bad == 0 else "%d FALLITI" % bad])

# ------------------------------------------------------------------ prove del grattacielo

## Porta il giocatore in un punto con i piani gia' caricati attorno.
func put(p: Vector3, yaw := 0.0) -> void:
	m.world.stream(p + Vector3(0, 1.6, 0), true)
	m.player.place(p, yaw)
	await secs(0.35)

## Una rampa e mezza alla volta: dal piano f al successivo, a piedi.
func climb(f: int) -> bool:
	var h: float = m.sim.pl.pitch
	return await walk(Vector3(-1.02, 0, 8.0)) and await walk(Vector3(-1.02, 0, 11.7)) and await walk(Vector3(-2.32, 0, 11.7)) and await walk(Vector3(-2.32, 0, 7.75)) and absf(m.player.global_position.y - h * (f + 1)) < 0.12

func playtest_t(which: String, sim: LiftSim, pl: Player, w: Tower) -> void:
	var g := ""
	pl.damaged.connect(func(d: float, why: String): print("        danno %.0f: %s" % [d, why]))
	match which:
		"t_ride":   # dalla piazza al 50 senza mai spostare il giocatore di peso
			ck(await walk(Vector3(5.5, 0, -2.5), 0.2, 12.0), "dalla piazza alla pensilina")
			var blocked: bool = not await walk(Vector3(5.5, 0, 3.0), 0.12, 2.5)
			ck(blocked and pl.global_position.z < 1.3, "ingresso chiuso: non si passa (z %.2f)" % pl.global_position.z)
			await walk(Vector3(5.5, 0, -0.4))
			g = await use_on("N_entrydoor")
			await secs(1.5)
			ck(w.doors["N_entrydoor"].open > 0.99, "apro l'ingresso (mirato: %s)" % g)
			ck(await walk(Vector3(5.5, 0, 2.6)) and await walk(Vector3(0.95, 0, 2.3), 0.12, 8.0), "attraverso l'atrio fino alla pulsantiera")
			g = await use_on("BU0")
			ck(sim.board.up[0] or sim.dp > 0.0, "chiamo l'ascensore (mirato: %s)" % g)
			ck(await until(func(): return sim.lp[0] > 0.95, 8.0), "le porte si aprono")
			ck(await walk(Vector3(0, 0, 1.9)) and await walk(Vector3(0.2, 0, 0.2)), "entro in cabina")
			ck(pl.riding, "il gioco sa che sono in cabina")
			g = await use_on("C50", 0, KEY_E, 0.2)
			ck(g == "C50" and sim.board.calls[50], "premo il 50 (mirato: %s)" % g)
			ck(await until(func(): return sim.vc > 4.8, 20.0), "la cabina sale a %.2f m/s" % sim.vc)
			var e := 0.0
			var miss := 0
			for i in 1500:
				await get_tree().physics_frame
				e = maxf(e, absf(pl.global_position.y - sim.yc))
				if w.slot_at(sim.pl.near(sim.yc)) == null: miss += 1
			ck(e < 0.06 and miss == 0, "resto fermo sul pavimento (scarto %.3f m), piani sempre caricati (%d mancanti)" % [e, miss])
			ck(await until(func(): return sim.lp[50] > 0.95, 45.0), "arrivo al 50 a porte aperte, quota %.3f" % sim.yc)
			ck(await walk(Vector3(0, 0, 3.2)), "esco al piano 50")
			ck(absf(pl.global_position.y - 175.0) < 0.05 and not pl.riding, "sono al piano 50, quota %.2f" % pl.global_position.y)
		"t_stairs":
			await put(Vector3(-0.5, 0.05, 5.6), 0.0)
			ck(await walk(Vector3(-1.65, 0, 6.3)) and await walk(Vector3(-1.65, 0, 7.6)), "entro nel vano scale dell'atrio")
			for f in 3:
				ck(await climb(f), "rampa %d, quota %.2f" % [f + 1, pl.global_position.y])
			ck(await walk(Vector3(-1.65, 0, 7.6)) and await walk(Vector3(-1.65, 0, 5.8)), "esco al piano 3")
			await walk(Vector3(-0.52, 0, 5.4))
			await key(KEY_1); await aim(Vector3(-0.52, 10.5 + 1.52, 6.96))
			g = m.target.id if m.target else "-"
			await key(KEY_E)
			ck(g == "GOTO" and m.hud.card.visible, "il cartello apre l'elenco dei piani (mirato: %s)" % g)
			m.go_to(48)
			await secs(0.3)
			ck(absf(pl.global_position.y - 168.0) < 0.1 and w.slot_at(48) != null, "vai al piano 48: quota %.2f" % pl.global_position.y)
			ck(await walk(Vector3(-1.65, 0, 6.3)) and await walk(Vector3(-1.65, 0, 7.6)), "di nuovo nelle scale")
			for f in [48, 49, 50]:
				ck(await climb(f), "rampa %d, quota %.2f" % [f + 1, pl.global_position.y])
			ck(await walk(Vector3(-1.65, 0, 7.5)) and await walk(Vector3(-1.65, 0, 5.6)), "esco sul tetto, quota %.2f" % pl.global_position.y)
		"t_doors":  # tetto, sala macchina, quadro: tutto a piedi
			m.go_to(51)
			await secs(0.3)
			ck(absf(pl.global_position.y - 178.5) < 0.1, "sul tetto dal cartello, quota %.2f" % pl.global_position.y)
			ck(await walk(Vector3(1.05, 0, 5.4), 0.12, 6.0), "salgo la scaletta della sala macchina, quota %.2f" % pl.global_position.y)
			var stop: bool = not await walk(Vector3(1.05, 0, 3.6), 0.12, 2.0)
			ck(stop and pl.global_position.z > 4.7, "porta chiusa: non si passa (z %.2f)" % pl.global_position.z)
			await walk(Vector3(1.05, 0, 5.5))
			g = await use_on("N_mrdoor")
			await secs(1.5)
			ck(w.doors["N_mrdoor"].open > 0.99, "apro la sala macchina (mirato: %s)" % g)
			ck(await walk(Vector3(1.05, 0, 3.6)) and await walk(Vector3(1.7, 0, 1.6)), "entro e arrivo al quadro, %s" % pl.global_position)
			g = await use_on("PDOOR"); await secs(0.2)
			ck(sim.P("PDOOR").has("open"), "apro il quadro (mirato: %s)" % g)
			ck(await walk(Vector3(0.8, 0, 1.75)) and await walk(Vector3(0.75, 0, -1.0)), "giro attorno alla macchina, %s" % pl.global_position)
			ck(await walk(Vector3(0.8, 0, 1.75)) and await walk(Vector3(1.05, 0, 3.6)) and await walk(Vector3(1.05, 0, 9.2)), "torno sul tetto, quota %.2f" % pl.global_position.y)
			# un tasto per ogni piano: la cabina ne ha 51
			await put(Vector3(0.1, 0.05, 0.1)); sim.yc = 0.0
			var hit := 0
			for f in 51:
				await aim(m.part_pos("C%d" % f))
				if m.target and m.target.id == "C%d" % f: hit += 1
			ck(hit == 51, "pulsanti di cabina raggiungibili con il mirino: %d su 51" % hit)
		"t_tamper":
			await put(Vector3(1.62, 180.55, 1.65))
			g = await use_on("PDOOR"); await secs(0.3)
			ck(sim.P("PDOOR").has("open"), "apro il quadro (mirato: %s)" % g)
			var hit := 0
			var miss := []
			for l: Array in sim.leads:
				await aim(m.part_pos(l[2]))
				if m.target and m.target.id == l[2]: hit += 1
				else: miss.append("%s>%s" % [l[2], m.target.id if m.target else "-"])
			ck(hit > sim.leads.size() * 0.8, "fili del quadro raggiungibili: %d su %d  %s" % [hit, sim.leads.size(), miss])
			# apparecchi della sala macchina, ognuno visto da vicino
			for q: Array in [[Vector3(0.85, 180.55, 1.0), ["KB", "BCOIL"]], [Vector3(0.85, 180.55, -0.9), ["BRK", "ENC", "RGRIP", "KRG", "GOV", "KBV", "W_KRG"]], [Vector3(-0.3, 180.55, 2.2), ["WHEEL"]], [Vector3(-1.4, 180.55, 3.9), ["SWM"]]]:
				await put(q[0])
				for id in q[1]:
					await aim(m.part_pos(id))
					ck(m.target and m.target.id == id, "%s raggiungibile (mirato: %s)" % [id, m.target.id if m.target else "-"])
			# un piano a caso: bottoniera, scatola dei morsetti, ponticello, vetro
			await put(Vector3(0.95, 24 * 3.5 + 0.05, 2.1))
			g = await use_on("BU24")
			ck(g == "BU24" and sim.board.up[24], "chiamo dal 24 (mirato: %s)" % g)
			sim.board.up[24] = false
			sim.yc = 24 * 3.5 - 2.445; sim.yw = 175.0 - sim.yc; w.prev_y = sim.yc; w.apply_state()
			await put(Vector3(0.70, 24 * 3.5 + 0.08, 0.62))
			sim.act(sim.P("QS"), "off")
			sim.P("JBOX24").st.open = true; w.refresh(sim.P("JBOX24"))
			await key(KEY_1 + LiftSim.JUMP)
			for n in ["KV25", "KV24"]:
				await aim(w.nodes["X:" + n].filter(func(x): return absf(x.global_position.y - 85.35) < 0.3)[0].global_position)
				g = m.target.id if m.target else "-"
				ck(g == "X:" + n, "morsetto %s (mirato: %s)" % [n, g])
				await key(KEY_E)
			ck(sim.jumpers.size() == 1 and m.jump_vis.size() == 1, "ponticello fra i due morsetti del 24: %d nella rete, %d disegnato" % [sim.jumpers.size(), m.jump_vis.size()])
			w.stream(Vector3(0, 120, 0), true); w.stream(Vector3(0, 85, 0), true)
			sim.act(sim.P("VG24"), "smash"); w.refresh(sim.P("VG24"))
			await secs(0.1)
			var s := w.slot_at(24)
			ck(s.shards.visible and not s.names["P__VG{f}"].visible and s.glass[0].disabled, "vetro del vano rotto al 24")
			w.stream(Vector3(0, 10, 0), true)
			ck(w.lod_off["X_sglass:24"] and not w.lod_off["X_sglass:25"], "da lontano manca solo quel vetro")
		"t_access":  # tetto della cabina dalla botola, poi fossa
			await put(Vector3(-0.1, 0.05, 0.0))
			await use_on("HATCH"); await secs(0.2)
			ck(sim.P("HATCH").has("open"), "apro la botola")
			await aim(m.part_pos("HATCH")); m.use(0); await secs(0.6)
			ck(pl.on_roof and pl.global_position.y > 2.3, "salgo sul tetto della cabina, quota %.2f" % pl.global_position.y)
			g = await use_on("JREC")
			ck(not sim.P("JREC").base, "selettore in ispezione (mirato: %s)" % g)
			await secs(1.0)
			sim.press("BRU", 5.0); await secs(5.0)
			ck(sim.yc > 1.0 and pl.on_roof and pl.global_position.y > sim.yc + 2.3, "in ispezione salgo a %.2f m, io a %.2f" % [sim.yc, pl.global_position.y])
			ck(await walk(Vector3(-0.1, 0, 0.55), 0.12, 3.0), "scavalco la traversa del tetto")
			for id in ["XBOX", "FAN", "BATT", "KSE", "DOP", "DMOT", "KF"]:
				await aim(m.part_pos(id))
				ck(m.target and m.target.id == id, "%s raggiungibile dal tetto (mirato: %s)" % [id, m.target.id if m.target else "-"])
			sim.act(sim.P("JREC"), "flip")
			await put(Vector3(0, 0.05, 2.2))
			m.repair_all(); sim.yc = 35.0; sim.yw = 140.0; w.prev_y = 35.0
			await secs(0.5)
			await use_on("LDOOR0", 6); await secs(2.0)
			ck(sim.lp[0] > 0.9, "apro la porta di piano con la chiave triangolare")
			ck(await walk(Vector3(0.1, 0, 1.36), 0.08), "mi affaccio al vano")
			await aim(Vector3(1.375, 0.8, 0.44))
			g = m.target.id if m.target else "-"
			await key(KEY_E)
			ck(g == "LADDER", "vedo la scaletta (mirato: %s)" % g)
			await secs(0.5)
			ck(absf(pl.global_position.y + 3.2) < 0.15, "scendo in fossa, quota %.2f" % pl.global_position.y)
			for id in ["BUFC0", "BUFC1", "KP", "GTENS", "KSSBV"]:
				await aim(m.part_pos(id))
				ck(m.target and m.target.id == id, "%s raggiungibile in fossa (mirato: %s)" % [id, m.target.id if m.target else "-"])
			await walk(Vector3(1.0, 0, -0.4)); await walk(Vector3(1.0, 0, 0.35), 0.2, 3.0)
			g = await use_on("LADDER")
			await secs(0.3)
			ck(absf(pl.global_position.y) < 0.1, "risalgo al piano (mirato: %s)" % g)
		"t_fall":
			sim.yc = 140.0; sim.yw = 35.0; w.prev_y = 140.0; w.apply_state(true)
			await put(Vector3(0, 140.05, 0.1))
			await secs(0.4)
			for i in 8: sim.act(sim.P("ROPE%d" % i), "cut")
			await secs(2.0)
			ck(sim.sg_on and sim.yc > 125.0 and pl.health > 60.0, "funi tagliate: il paracadute tiene a %.1f m, salute %d" % [sim.yc, pl.health])
			for i in 2: sim.act(sim.P("SG%d" % i), "remove")
			var vm := 0.0
			var e := 0.0
			while m.mode == m.M.PLAY and vm > -90.0:
				await get_tree().physics_frame
				vm = minf(vm, sim.vc)
				if sim.last_impact < 1.0: e = maxf(e, absf(pl.global_position.y - sim.yc))
				if sim.yc < -1.5 and absf(sim.vc) < 0.1: break
			ck(vm < -40.0, "senza cunei precipita a %d km/h" % int(-vm * 3.6))
			ck(m.mode == m.M.DEAD, "impatto a %.0f m/s: mortale" % sim.last_impact)
			ck(w.slot_at(0) != null, "a fondo corsa i piani bassi sono caricati (scarto in caduta %.2f m)" % e)
			m.respawn(); m.repair_all()
			await secs(1.0)
			sim.press("C3")
			ck(await until(func(): return sim.lp[3] > 0.9, 60.0), "dopo il ripristino torna a funzionare")
		"t_leak":     # avanti e indietro fra i livelli, con danni, decollo e macerie: niente deve restare
			var P := Performance
			var first := []
			var last := []
			var nc := int(m.args.get("cycles", "5"))
			for c in nc:
				await m._load_level("torre"); m.new_game()
				var t: LiftSim = m.sim
				m.player.place(Vector3(0, 0.05, 0.1)); await secs(0.2)
				t.act(t.P("CG1"), "smash"); m.world.refresh(t.P("CG1")); t.act(t.P("VG2"), "smash"); m.world.refresh(t.P("VG2"))
				m._draw_jumper(t.add_jumper("K12", "K18"))
				m.go_to(30); await secs(0.2); m.go_to(1); await secs(0.2)
				m.player.place(Vector3(0, t.yc + 0.05, 0.1))
				t.act(t.P("BRD"), "prog1"); t.press("C50", 0.3)
				var ok: bool = await until(func(): return t.fly, 30.0)
				await secs(1.0)
				if not ok: ck(false, "decollo al giro %d" % c)
				if c % 2 == 0: m.land()      # a giri alterni si esce dal livello in pieno volo
				t = null
				m.to_menu()
				await m._load_level("casa"); m.new_game(); m.sim.press("C1"); await secs(1.0); m.to_menu()
				await secs(8.0)
				last = [int(P.get_monitor(P.OBJECT_COUNT)), int(P.get_monitor(P.OBJECT_NODE_COUNT)), int(P.get_monitor(P.OBJECT_ORPHAN_NODE_COUNT)), int(P.get_monitor(P.OBJECT_RESOURCE_COUNT)), P.get_monitor(P.MEMORY_STATIC) / 1048576.0, P.get_monitor(P.RENDER_VIDEO_MEM_USED) / 1048576.0]
				last[0] = await objects()
				if c == 1: first = last
				print("        giro %2d: oggetti %d nodi %d orfani %d risorse %d RAM %.1f MB video %.1f MB" % ([c + 1] + last))
			ck(last[0] - first[0] <= 3 and last[1] == first[1] and last[2] == first[2], "oggetti e nodi stabili (%+d, %+d, orfani %+d)" % [last[0] - first[0], last[1] - first[1], last[2] - first[2]])
			ck(last[3] - first[3] <= 2, "risorse stabili (%+d)" % (last[3] - first[3]))
			ck(last[4] - first[4] < 1.5 and last[5] - first[5] < 3.0, "memoria stabile (RAM %+.2f MB, video %+.2f MB)" % [last[4] - first[4], last[5] - first[5]])
		"t_reach":
			await reach(sim, w)
		"t_launch":
			await launch_test(sim, pl, w)
		"t_save":
			sim.act(sim.P("W_BR"), "cut"); sim.P("BRD").props.VKN.val = 7.0; sim.apply(sim.P("BRD"))
			sim.act(sim.P("VG33"), "smash"); w.hall_on[33] = false
			await put(Vector3(3, 33 * 3.5 + 0.05, 5))
			m.save_game()
			m.new_game()
			ck(not sim.P("W_BR").has("cut") and w.hall_on[33], "nuova partita: tutto integro")
			m.load_game(); await secs(0.3)
			ck(sim.P("W_BR").has("cut") and absf(sim.P("BRD").pv("VKN") - 7.0) < 0.01 and sim.P("VG33").has("broken") and not w.hall_on[33], "ricarica: filo, velocita', vetro e luci del 33")
			ck(absf(pl.global_position.y - 115.5) < 0.1 and w.slot_at(33) != null, "sono di nuovo al 33, quota %.2f" % pl.global_position.y)
			# cambio di livello: i salvataggi restano separati e la palazzina e' quella di prima
			await m._load_level("casa")
			m.new_game(); await secs(0.5)
			ck(m.world is not Tower and m.sim.pl.floors == 6 and not m.has_save("casa") or m.has_save("casa"), "passo alla palazzina: %d fermate" % m.sim.pl.floors)
			m.sim.press("C2"); ck(await until(func(): return m.sim.lp[2] > 0.9, 25.0), "l'ascensore della palazzina funziona")
			ck(m.has_save("torre") and m.last_save() == "torre", "il salvataggio della torre e' ancora li'")
			await m.start("torre", true); await secs(0.4)
			ck(m.world is Tower and m.sim.P("W_BR").has("cut") and absf(m.player.global_position.y - 115.5) < 0.1, "Continua: di nuovo nella torre, quota %.2f" % m.player.global_position.y)
			var no := []
			for p: Part in m.sim.order:
				var k := p.props.size()
				for t in 9:
					for a: Array in m.actions_for(p, t):
						if a[0] != "none": k += 1
				if k == 0: no.append(p.id)
			ck(no.is_empty(), "ogni componente ha almeno un intervento o una regolazione %s" % [no])

## Il decollo dall'inizio alla fine, con il giocatore a bordo.
func launch_test(sim: LiftSim, pl: Player, w: Tower) -> void:
	var o: String = m.args.get("out", "")
	await put(Vector3(1.62, 180.55, 1.65))
	await use_on("PDOOR"); await secs(0.2)
	await aim(m.part_pos("BRD"))
	m.toggle_card()
	var acts := []
	for t in 9: for a: Array in m.actions_for(sim.P("BRD"), t): acts.append(a[0])
	ck("prog1" in acts, "la scheda BRD offre il programma DECOLLO")
	m.do_action(sim.P("BRD"), "prog1"); m.toggle_card()
	ck(sim.launch_ready(), "programma caricato")
	await put(Vector3(-0.1, 0.05, 0.0)); await secs(0.3)
	var g := await use_on("C50", 0, KEY_E, 0.2)
	ck(sim.board.calls[50], "premo il 50 (mirato: %s)" % g)
	ck(await until(func(): return sim.fly, 40.0), "sfonda il tetto a %d km/h" % int(sim.vc * 3.6))
	ck(w._wrecked and w.debris.size() > 50 and not (w.mr_parts[0] as Node3D).visible, "sala macchina distrutta, %d macerie" % w.debris.size())
	if o != "": await shot(o + "/fly0.png")
	await secs(1.0)
	ck(pl.riding and pl.health > 95.0, "sono ancora a bordo, salute %d" % pl.health)
	var e := 0.0
	var tilt := 0.0
	for k in 8:
		for i in 240:
			await get_tree().physics_frame
			e = maxf(e, absf(pl.global_position.y - sim.yc))
			tilt = maxf(tilt, w.car.global_basis.y.angle_to(Vector3.UP))
		if o != "":
			pl.yaw = k * 0.8; pl.pitch = -0.25; await wait(3); await shot(o + "/fly%d.png" % (k + 1))
	ck(e < 0.6 and pl.riding, "in volo resto sul pavimento (scarto %.2f m), quota %d m" % [e, sim.yc])
	ck(tilt > 0.02, "la cabina ondeggia (%.1f gradi)" % rad_to_deg(tilt))
	await aim(w.car.global_transform * Vector3(0.99, 1.3, 0.58)); 
	ck(await walk(Vector3(0.3, 0, 0.3), 0.15, 3.0) and await walk(Vector3(-0.5, 0, -0.5), 0.15, 3.0), "in volo cammino nella cabina")
	ck(not m.save_game(), "in volo il salvataggio e' rifiutato")
	await until(func(): return sim.yc > 1500.0, 60.0)
	ck(sim.yc > 1500.0, "sopra le nuvole: %d m dopo %d s" % [sim.yc, sim.fly_t])
	if o != "":
		for k in 4: pl.yaw = k * PI / 2; pl.pitch = -0.35; await wait(4); await shot(o + "/sky%d.png" % k)
	await key(KEY_R); await secs(0.5)
	ck(not sim.fly and not w._wrecked and (w.mr_parts[0] as Node3D).visible and w.debris.is_empty(), "R: a terra, edificio di nuovo intero")
	ck(pl.global_position.distance_to(w.spawn) < 0.3 and absf(sim.yc) < 0.1, "davanti all'ingresso, cabina a %.2f m" % sim.yc)
	sim.press("C4")
	ck(await until(func(): return sim.lp[4] > 0.9, 40.0), "l'ascensore funziona come prima")
	# chi si butta dalla cabina in volo torna nel mondo e cade
	sim.act(sim.P("BRD"), "prog1"); await put(Vector3(-0.1, sim.yc + 0.05, 0.0)); sim.press("C50", 0.3)
	await until(func(): return sim.fly, 40.0)
	await secs(3.0)
	sim.act(sim.P("CG0"), "smash"); w.refresh(sim.P("CG0")); await secs(0.2)
	await walk(Vector3(0, 0, -2.5), 0.1, 2.0)
	ck(not pl.riding, "esco dal vetro rotto a %d m" % pl.global_position.y)
	ck(await until(func(): return m.mode == m.M.DEAD, 40.0), "la caduta e' mortale (quota %.1f)" % pl.global_position.y)
	m.respawn(); await secs(0.5)
	ck(not sim.fly and pl.health > 99.0 and pl.global_position.distance_to(w.spawn) < 0.3, "riparto dall'ingresso con l'edificio intero")

## Ogni componente si puo' davvero toccare? La cabina viene portata a varie altezze e, da tutti i punti in cui
## il giocatore sta in piedi o accovacciato, si cerca una linea di mira libera verso la superficie di ogni parte.
func reach(sim: LiftSim, w: World) -> void:
	var tw := w is Tower
	var top: int = sim.pl.floors - 1
	var fl: Array = [0, 20, top] if tw else range(top + 1)      # nella torre i piani sono tutti uguali
	var re := RegEx.create_from_string("^(W_)?(LDOOR|LOCK|KV|DW|LCOV|BU|BD|LOP|JBOX|MAG|SLAMP|VG|RIS|LW)(\\d+)")
	var todo := {}
	for p: Part in sim.order:
		if p.kind == "cover": p.st.open = true
		var r := re.search(p.id)
		if r and tw and not (int(r.get_string(3)) - (1 if r.get_string(2) == "SLAMP" else 0)) in fl: continue
		todo[p.id] = true
	sim.act(sim.P("QS"), "off")
	sim.ballast = 1
	m._refresh_all()
	m.player.frozen = true
	var tot := todo.size()
	var rf: float = w.car_h + 0.2
	var pit := -3.2 if tw else -1.4
	var mrz := [Vector2(-2.1, -1.6), Vector2(2.5, 4.5), 180.5] if tw else [Vector2(-1.1, -3.0), Vector2(3.6, 3.0), 20.0]
	# [quota cabina, piano, porta di piano aperta]
	var runs := [[sim.pl.travel * 0.5, fl[1], 0.0], [1.0, 0, 0.0], [0.0, 0, 0.0], [2.2 if tw else 1.6, 0, 1.0]]
	for f: int in fl:
		runs.append([w.fy[f], f, 1.0])
		if f > 0:
			runs.append([w.fy[f] - rf + 0.05, f, 0.0])
			runs.append([w.fy[f] - rf + 0.05, f, 1.0])
	if tw:      # contatti di rallentamento, lontani dai piani provati sopra
		for y: float in [15.4, 164.4]: runs.append([y - rf - 1.2, sim.pl.near(y), 0.0])
	var first := true
	var n1 := runs.size()
	runs.append_array(runs.duplicate())      # secondo giro, piu' fitto e a pulsantiera chiusa, solo per cio' che resta
	for k in runs.size():
		var r: Array = runs[k]
		if todo.is_empty(): break
		if k == n1:
			first = true
			print("        dopo il primo giro restano %s" % [todo.keys()])
			sim.P("CCOV").st.open = false      # a pulsantiera aperta i tasti guardano la parete
			m._refresh_all()
		var y0: float = w.fy[r[1]]
		sim.yc = r[0]; sim.yw = sim.pl.travel - sim.yc; sim.vc = 0.0; w.prev_y = sim.yc
		w.stream(Vector3(0, y0 + 1.6, 0), true)
		m.player.place(Vector3(-3.0, y0 + 0.05, 4.0), 0.0)
		for i in 6:
			sim.lp[r[1]] = r[2]
			await get_tree().physics_frame
		var zones := [[Vector2(-0.9, -0.85), Vector2(0.9, 0.8), sim.yc], [Vector2(-0.95, -0.9), Vector2(0.95, 0.95), sim.yc + rf], [Vector2(-1.7, 1.09), Vector2(1.9, 3.0), y0]]      # fino al ciglio della soglia
		if first: zones.append(mrz)
		if r[0] < 3.0: zones.append([Vector2(-1.4, -1.4), Vector2(1.2, 0.95), pit])
		first = false
		for z: Array in zones: await _reach_zone(w, z, todo, 0.25 if k < n1 else 0.12)
	ck(todo.is_empty(), "componenti toccabili: %d su %d   mancano: %s" % [tot - todo.size(), tot, todo.keys()])

func _reach_zone(w: World, z: Array, todo: Dictionary, st: float) -> void:
	var sp: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.20
	cap.height = 0.9
	var x: float = z[0].x
	while x <= z[1].x:
		var zz: float = z[0].y
		while zz <= z[1].y:
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = cap
			q.transform.origin = Vector3(x, z[2] + 0.52, zz)
			q.collision_mask = World.L_WORLD | World.L_BODY
			if sp.intersect_shape(q, 1).is_empty():
				for h: float in [1.64, 0.90]:
					for id: String in todo.keys():
						if w.nodes.has(id) and _sees(sp, w, id, Vector3(x, z[2] + h, zz), 14 if st > 0.2 else 90): todo.erase(id)
			zz += st
		x += st
	await get_tree().process_frame

func _sees(sp: PhysicsDirectSpaceState3D, w: World, id: String, eye: Vector3, dens: int) -> bool:
	for mi in w.nodes[id]:
		if not is_instance_valid(mi) or not mi is MeshInstance3D or not mi.is_visible_in_tree(): continue
		var ab: AABB = mi.global_transform * mi.mesh.get_aabb()
		if ab.grow(2.2).has_point(eye) == false: continue
		var v: PackedVector3Array = mi.mesh.get_meta("pts%d" % dens) if mi.mesh.has_meta("pts%d" % dens) else PackedVector3Array()
		if v.is_empty():
			for s in mi.mesh.get_surface_count():
				var a: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				var st: int = maxi(1, a.size() / dens)
				var c: Vector3 = mi.mesh.get_aabb().get_center()
				v.append(c)
				for i in range(0, a.size(), st):
					v.append(a[i])
					v.append(c.lerp(a[i], 0.6))
			mi.mesh.set_meta("pts%d" % dens, v)
		for p in v:
			var g: Vector3 = mi.global_transform * p
			g.y = clampf(g.y, eye.y - 1.9, eye.y + 1.9) if ab.size.y > 6.0 else g.y      # funi e guide: il tratto davanti agli occhi
			var d := g - eye
			if d.length() > 2.25: continue
			var to: Vector3 = eye + d.normalized() * float(m.REACH)
			var q := PhysicsRayQueryParameters3D.create(eye, to, World.L_PICK)
			q.collide_with_areas = true
			q.collide_with_bodies = false
			var h := sp.intersect_ray(q)
			if h.is_empty() or h.collider.get_meta("part").id != id: continue
			var b := sp.intersect_ray(PhysicsRayQueryParameters3D.create(eye, to, World.L_WORLD))
			if b.is_empty() or eye.distance_to(h.position) < eye.distance_to(b.position) + 0.075: return true
	return false
