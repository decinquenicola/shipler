extends SceneTree
## Test automatici della simulazione: godot --headless -s tests/run_tests.gd
var ok := 0
var ko := 0
var sim: ElevatorSim
var verbose := OS.get_cmdline_user_args().has("-v")

func check(c: bool, msg: String) -> void:
	if c: ok += 1
	else: ko += 1
	print(("  ok   " if c else "  FAIL ") + msg)

func run(secs: float) -> void:
	for i in int(secs * 60.0):
		sim.step(1.0 / 60.0)
		for e in sim.events:
			if verbose and e.type in ["log", "trip", "break"]: print("     [%.1f] %s %s" % [sim.time, e.type, e.part if e.type != "log" else ""], sim.board.code)
		if not sim.events.is_empty(): logs.append_array(sim.events)
		sim.events.clear()
var logs: Array = []
var _last := ""
func has_log(s: String) -> bool:
	return sim.board.history.any(func(h): return h.begins_with(s))

func st() -> String:
	return "y=%.3f v=%.2f yw=%.2f dp=%.2f stato=%s cod=%s Im=%.1f Tm=%.0f f=%.1f" % [sim.yc, sim.vc, sim.yw, sim.dp, Board.SNAME[sim.board.s], sim.board.code, sim.motor_i, sim.t_motor, sim.inv_f]

func fresh(title: String) -> void:
	print(title)
	sim = ElevatorSim.new()
	sim.events.clear()
	logs.clear()

func do(id: String, a: String) -> void:
	sim.act(sim.P(id), a)

func t00() -> void:
	fresh("Rete elettrica")
	check(absf(sim.net.volt("L1", "L2") - 398.4) < 2.0, "400 V fra le fasi (%.1f)" % sim.net.volt("L1", "L2"))
	check(absf(sim.net.volt("P24", "M0") - 24.0) < 0.5, "24 V sul bus (%.2f)" % sim.net.volt("P24", "M0"))
	check(sim.net.volt("K21") > 100.0, "110 V in fondo alla catena (%.1f)" % sim.net.volt("K21"))
	check(sim.net.volt("P24_0", "M0_0") > 23.0, "24 V al piano terra (%.2f)" % sim.net.volt("P24_0", "M0_0"))
	check(sim.glow("LAMP0") > 0.95, "luce di cabina accesa")

func t01() -> void:
	fresh("Corsa normale T -> 5")
	run(1); sim.press("C5"); run(4)
	var vmx := 0.0; var amx := 0.0
	for i in 20:
		run(1); vmx = maxf(vmx, sim.vc); amx = maxf(amx, absf(sim.ac))
	print("     ", st())
	check(absf(sim.yc - 16.0) < 0.008, "livellamento al piano 5 (errore %.1f mm)" % ((sim.yc - 16.0) * 1000))
	check(absf(vmx - 1.0) < 0.03, "velocita' nominale 1 m/s (%.3f)" % vmx)
	run(3)
	check(sim.lp[5] > 0.9 or sim.dp > 0.5, "porte aperte al 5")
	run(12)
	check(sim.dp < 0.01 and sim.board.s == Board.S.IDLE, "porte richiuse, pronto")
	sim.press("BU0"); sim.press("BD3"); run(45)
	check(absf(sim.yc) < 0.008, "servite chiamate di piano (%.1f mm)" % (sim.yc * 1000))
	check(sim.board.history.is_empty(), "nessun guasto registrato " + str(sim.board.history))

func t02() -> void:
	fresh("Carico pieno 600 kg")
	sim.ballast = 6; sim.press("C3"); run(25); print("     ", st())
	check(absf(sim.yc - 9.6) < 0.01, "arriva a livello con carico")

func t03() -> void:
	fresh("Sovraccarico")
	sim.ballast = 8; sim.press("CDO"); run(6); sim.press("C3"); run(15)
	check(sim.yc < 0.05 and sim.board.code == "E12", "non parte, E12")

func t04() -> void:
	fresh("Porta di piano aperta con chiave")
	do("LDOOR3", "ld_key"); run(2); sim.press("C5"); run(8)
	check(sim.yc < 0.05 and sim.board.code == "E11", "catena aperta: non parte (%s)" % sim.board.code)
	sim.add_jumper("K12", "KV0"); run(25)
	check(sim.yc > 15.0, "con ponticello sulle serrature parte lo stesso")

func t05() -> void:
	fresh("Stop durante la marcia")
	sim.press("C5"); run(8); do("JHM", "flip"); run(2)
	check(absf(sim.vc) < 0.01 and has_log("E01"), "arresto di emergenza")
	do("JHM", "flip"); run(40); print("     ", st())
	check(absf(sim.yc - sim.FLOOR_Y[sim.near_floor()]) < 0.02, "riparte e torna a livello")

func t06() -> void:
	fresh("Fusibile 24 V estratto")
	do("F24", "remove"); run(1)
	check(not sim.board_on() and not sim.lop_on(2), "scheda e pulsantiere spente")
	do("F24", "remove"); run(30); print("     ", st())
	check(sim.board.synced and absf(sim.yc) < 0.02, "si sincronizza da sola")

func t07() -> void:
	fresh("Corto sul 24 V")
	sim.add_jumper("P24", "M0"); run(3)
	check(sim.P("F24").has("broken"), "il fusibile F24 si fonde")

func t08() -> void:
	fresh("Corto fase-neutro a valle di F1")
	sim.add_jumper("M1", "N"); run(1)
	check(sim.P("F1").st.on == false, "F1 scatta")

func t09() -> void:
	fresh("230 V sul bus 24 V")
	sim.add_jumper("C1", "P24"); run(1)
	check(sim.P("BRD").has("broken"), "la scheda si brucia")

func t10() -> void:
	fresh("Freno")
	sim.press("C5"); do("W_BR", "disc"); run(6); print("     ", st())
	check(has_log("E02") and absf(sim.yc) < 0.02, "bobina scollegata: E02, cabina ferma")

func t11() -> void:
	fresh("Motore guasto: il freno tiene")
	sim.press("C5"); run(9); do("MOTOR", "smash"); run(4)
	var y0 := sim.yc; run(5)
	check(absf(sim.yc - y0) < 0.002 and absf(sim.vc) < 0.01, "cabina ferma a %.2f m" % sim.yc)
	do("BLEV", "lever"); run(3); print("     ", st())
	check(sim.vc > 0.1, "freno aperto a mano: cabina vuota SALE (%.2f m/s)" % sim.vc)

func t12() -> void:
	fresh("Freno aperto con 1000 kg")
	sim.yc = 12.8; sim.yw = 3.2; sim.ballast = 10; do("QS", "toggle_on"); do("BLEV", "lever"); run(12); print("     ", st())
	check(sim.sg_on or sim.P("KBV").has("trip"), "limitatore / paracadute intervengono")

func t13() -> void:
	fresh("Funi tagliate, paracadute sano")
	sim.press("C5"); run(16)
	for i in 5: do("ROPE%d" % i, "cut")
	run(3); print("     ", st())
	check(sim.sg_on and absf(sim.vc) < 0.01 and sim.yc > 8.0, "il paracadute ferma la cabina")
	check(sim.max_speed < 4.0, "velocita' massima %.2f m/s" % sim.max_speed)
	for i in 5: do("ROPE%d" % i, "replace")
	do("BLEV", "lever"); sim.hand_force = 4000.0
	for i in 40:
		run(0.2)
		if not sim.sg_on: break
	sim.hand_force = 0.0; do("BLEV", "lever"); do("GOV", "gov_reset"); run(1); print("     ", st())
	check(not sim.sg_on, "volantino: cunei liberati")
	do("GOV", "gov_reset"); do("KBV", "rearm"); do("KF", "rearm"); run(2)
	sim.press("RSTB"); run(60); sim.press("C2"); run(30); print("     ", st())
	check(absf(sim.yc - 6.4) < 0.02, "riparata, torna in servizio")

func t14() -> void:
	fresh("Funi tagliate, paracadute rimosso: caduta")
	sim.press("C5"); run(16); do("SG0", "remove"); do("SG1", "remove")
	for i in 5: do("ROPE%d" % i, "cut")
	run(4); print("     ", st())
	check(sim.last_impact > 12.0 and sim.yc < 0.0, "schianto in fossa a %.1f m/s" % sim.last_impact)
	check(sim.car_dmg > 0.9, "cabina distrutta")

func t15() -> void:
	fresh("Riduttore senza olio")
	do("GEAR", "drain")
	for i in 8:
		sim.press("C5"); run(30); sim.press("C0"); run(30)
		if sim.P("GEAR").has("broken"): break
	print("     ", st(), " Tg=%.0f" % sim.t_gear)
	check(sim.P("GEAR").has("broken"), "i denti cedono")

func t16() -> void:
	fresh("Riduttore rotto: freno inutile")
	sim.press("C2"); run(20); do("GEAR", "smash"); run(6); print("     ", st())
	check(absf(sim.yc - 6.4) > 1.0, "cabina fuori controllo")

func t17() -> void:
	fresh("Fasi invertite")
	do("W_M1", "disc"); do("W_M2", "disc"); sim.add_jumper("TA1", "T2"); sim.add_jumper("TA2", "T1")
	sim.press("C3"); run(6); print("     ", st(), " max=%.2f" % sim.max_speed)
	check(has_log("E08") or has_log("E01") or has_log("E04"), "gira al contrario, la scheda se ne accorge " + str(sim.board.history))

func t18() -> void:
	fresh("Fase motore scollegata")
	do("W_M3", "disc"); sim.press("C3"); run(8); print("     ", st())
	check(sim.board.history.size() > 0, "marcia anomala rilevata: " + str(sim.board.history))

func t19() -> void:
	fresh("Marcia diretta dalla rete, senza inverter")
	do("VF", "remove")
	for i in 3: sim.add_jumper("M%d" % (i + 1), "T%d" % (i + 1))
	do("BLEV", "lever"); run(6); print("     ", st())
	check(absf(sim.vc) > 0.9 or sim.yc > 5.0, "gira a 50 Hz di rete (%.2f m/s)" % sim.max_speed)
	run(25); print("     ", st())

func t20() -> void:
	fresh("Rotore bloccato: brucia")
	do("VF", "remove"); sim.P("F1").props.amp.val = 63.0; sim.P("BRK").props.SPR.val = 150.0
	for i in 3: sim.add_jumper("M%d" % (i + 1), "T%d" % (i + 1))
	run(25); print("     ", st())
	check(sim.P("MOTOR").has("broken"), "avvolgimenti bruciati")

func t21() -> void:
	fresh("Velocita' 2 m/s")
	sim.P("BRD").props.VKN.val = 2.0; sim.P("VF").props.FMAX.val = 110.0; sim.P("BRD").props.VCHK.val = 0.0
	sim.press("C5"); run(8)
	check(sim.P("KBV").has("trip"), "il limitatore interviene")

func t22() -> void:
	fresh("Velocita' 2 m/s con limitatore ritarato")
	sim.P("BRD").props.VKN.val = 2.0; sim.P("VF").props.FMAX.val = 110.0
	sim.P("GOV").props.VEL.val = 3.0; sim.P("GOV").props.VMEC.val = 3.5
	sim.press("C5"); run(16); print("     ", st(), " max=%.2f" % sim.max_speed)
	check(sim.max_speed > 1.8 and absf(sim.yc - 16.0) < 0.02, "viaggia a %.2f m/s e livella" % sim.max_speed)

func t23() -> void:
	fresh("Magnete spostato di 6 cm")
	sim.P("MAG2").props.OFS.val = 6.0; sim.press("C2"); run(18); print("     ", st())
	check(sim.yc - 6.4 > 0.03, "si ferma fuori livello (%.1f cm)" % ((sim.yc - 6.4) * 100))

func t24() -> void:
	fresh("Magnete rimosso")
	do("MAG2", "remove"); sim.press("C2"); run(40); print("     ", st())
	check(has_log("E06"), "E06 zona di piano non rilevata")

func t25() -> void:
	fresh("Montante tagliato al piano 3")
	do("RIS3P", "cut"); run(1)
	check(sim.lop_on(4) and not sim.lop_on(3) and not sim.lop_on(0), "spenti solo i piani dal 3 in giu'")

func t26() -> void:
	fresh("Bulloni del basamento svitati")
	sim.press("C4"); run(20)
	for i in 4: do("BOLT%d" % i, "loose")
	run(3); print("     ", st())
	check(sim.P("SHAFT").has("broken") and sim.sg_on, "argano strappato, paracadute salva la cabina")

func t27() -> void:
	fresh("Salvataggio")
	do("W_KTC", "cut"); sim.add_jumper("K19", "K20"); sim.P("BRD").props.DWELL.val = 9.0; sim.press("C1"); run(20)
	var d = JSON.parse_string(JSON.stringify(sim.save_state()))
	check(sim.valid_state(d), "salvataggio riconosciuto valido")
	fresh("  ricarico"); sim.load_state(d); run(5)
	check(sim.P("W_KTC").has("cut") and sim.jumpers.size() == 1 and absf(sim.yc - 3.2) < 0.02, "stato ripristinato")
	sim.repair_all(); run(30); sim.press("C4"); run(30); print("     ", st())
	check(sim.jumpers.is_empty() and absf(sim.yc - 12.8) < 0.02, "ripristina tutto")

func t28() -> void:
	fresh("Pulsante di piano tenuto premuto mentre le porte si aprono")
	run(1); sim.press("BU0", 3.0); run(5); sim.press("C3"); run(30); print("     ", st())
	check(absf(sim.yc - 9.6) < 0.01, "la cabina riparte comunque")

func t29() -> void:
	fresh("Fili interni del quadro")
	check(sim.leads.size() > 60 and sim.leads.all(func(l): return sim.net.eon[sim.P(l[2]).els[0]] == 1), "%d conduttori interni collegati" % sim.leads.size())
	do("I_VF_M2", "cut"); run(1)
	check(sim.inv_fault == "FASE", "senza una fase l'inverter va in blocco")
	sim.replace(sim.P("I_VF_M2")); run(1); sim.press("C2"); run(20)
	check(absf(sim.yc - 6.4) < 0.01, "riparato il filo, l'ascensore riparte")
	do("I_BRD_KSEI", "disc"); run(1)
	check(not sim.hi("KSEI"), "scollegato l'ingresso, la scheda non vede piu' i magneti")
	do("I_T1_K0", "disc"); run(1); sim.press("C4"); run(8)
	check(sim.net.volt("K21") < 5.0 and absf(sim.yc - 6.4) < 0.01, "senza 110 V la catena resta aperta e non si parte")

func t30() -> void:
	fresh("Corto fra fase e terra a valle di F1")
	sim.add_jumper("M1", "PE"); run(2)
	check(not sim.P("F1").st.on and sim.P("I_F1_M1").usable(), "scatta il magnetotermico prima che il filo fonda")

func t31() -> void:
	fresh("Salvataggi rovinati")
	var good = JSON.parse_string(JSON.stringify(sim.save_state()))
	var broken := {
		"vuoto": func(d): d.clear(), "senza porte": func(d): d.erase("lp"), "porte incomplete": func(d): d.lp = [0, 0],
		"morsetto inesistente": func(d): d.jumpers = [["ZZZ", "K1"]], "testo al posto della quota": func(d): d.yc = "alto",
		"componenti in elenco": func(d): d.parts = [], "stato mancante": func(d): d.parts.BRD = {}, "quota assurda": func(d): d.yc = 1e9}
	for k in broken:
		var d: Dictionary = good.duplicate(true)
		broken[k].call(d)
		check(not sim.valid_state(d), "rifiutato: " + k)
	check(not sim.valid_state(null) and sim.valid_state(good), "file illeggibile rifiutato, quello buono accettato")
	good.parts.BRD.pr = {"VKN": 9999.0}
	sim.load_state(good)
	check(sim.P("BRD").pv("VKN") <= sim.P("BRD").props.VKN.max, "regolazioni riportate nei limiti (%.1f)" % sim.P("BRD").pv("VKN"))

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var k := int(a[0]) if a.size() > 0 else 0
	var m := int(a[1]) if a.size() > 1 else 1
	var t0 := Time.get_ticks_usec()
	for i in 32:
		if i % m == k:
			call("t%02d" % i)
	print("Gruppo %d: %.1f s   OK %d   FALLITI %d" % [k, (Time.get_ticks_usec() - t0) / 1e6, ok, ko])
	quit(1 if ko else 0)
