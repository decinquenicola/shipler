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
	if only == "" or "menu" in only.split(","):
		await shot(dir + "/menu.png")
	m.new_game()
	m.player.god = true
	m.player.frozen = true
	var sim: ElevatorSim = m.sim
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

func smoke() -> void:
	await wait(20)
	m.new_game()
	var missing := []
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
	var sim: ElevatorSim = m.sim
	var pl: Player = m.player
	var w: World = m.world
	match which:
		"ui":
			var o: String = m.args.get("out", "user://")
			m.to_menu(); await wait(30); await shot(o + "/menu.png")
			m.menu.show_options(m.menu.show_main); await wait(10); await shot(o + "/options.png")
			m.menu.toggle_help(); await wait(10); await shot(o + "/help.png")
			m.menu.toggle_help(); m.resume(); await secs(0.2); m.pause(); await wait(10); await shot(o + "/pause.png")
			m.resume()
			pl.place(World.PANEL_POS + Vector3(0.05, 0.05, 1.15)); sim.P("PDOOR").st.open = true; w.refresh(sim.P("PDOOR"))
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
				if c == 3: first = last
				if c in [0, 3, nc - 1]: print("        giro %2d: oggetti %d nodi %d orfani %d risorse %d elementi rete %d RAM %.1f MB video %.1f MB" % ([c + 1] + last))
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
			pl.place(World.PANEL_POS + Vector3(0.05, 0.05, 1.15))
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
			pl.place(World.PANEL_POS + Vector3(-0.38, 0.05, 1.0))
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
			var had := FileAccess.file_exists(m.SAVE)
			var old := FileAccess.get_file_as_string(m.SAVE) if had else ""
			m.save_game()
			m.new_game()
			ck(not sim.P("W_BR").has("cut"), "nuova partita: impianto integro")
			m.load_game()
			await secs(0.3)
			ck(sim.P("W_BR").has("cut") and absf(sim.P("BRD").pv("VKN") - 1.6) < 0.01 and sim.jumpers.size() == 1 and m.jump_vis.size() == 1, "salvataggio e ricarica conservano filo tagliato, taratura e ponticello")
			var sd: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(m.SAVE))
			var cutp: Dictionary = sd.duplicate(true); cutp.p = [1.0]
			var cuts: Dictionary = sd.duplicate(true); cuts.sim.erase("yc")
			ck(m._valid_save(sd) and not (m._valid_save(null) or m._valid_save({}) or m._valid_save(cutp) or m._valid_save(cuts)), "salvataggi rovinati riconosciuti e rifiutati")
			FileAccess.open(m.SAVE, FileAccess.WRITE).store_string('{"sim": {}, "p": 3')
			m.load_game()
			ck(sim.P("W_BR").has("cut") and m.mode == m.M.PLAY, "con un file illeggibile la partita in corso resta com'e'")
			if had: FileAccess.open(m.SAVE, FileAccess.WRITE).store_string(old)
			else: DirAccess.remove_absolute(ProjectSettings.globalize_path(m.SAVE))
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
			pl.place(World.PANEL_POS + Vector3(0.05, 0.05, 1.15)); sim.P("PDOOR").st.open = true; w.refresh(sim.P("PDOOR"))
			await secs(0.3); await aim(m.part_pos("BRD")); m.toggle_card(); await wait(20); await shot(o + "/card.png")
	print("PROVA %s: %s" % [which, "OK" if bad == 0 else "%d FALLITI" % bad])
