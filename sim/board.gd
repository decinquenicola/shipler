class_name Board
extends RefCounted
## Scheda di manovra: vede l'impianto SOLO attraverso i suoi morsetti di ingresso.

enum S { OFF, BOOT, SYNC, IDLE, OPENING, OPEN, CLOSING, RUN, INSP, FAULT }
const SNAME := ["SPENTA", "AVVIO", "SINCRONIZZ.", "PRONTO", "APERTURA", "PORTE APERTE", "CHIUSURA", "MARCIA", "ISPEZIONE", "GUASTO"]
const CODES := {
	"E01": "Catena sicurezze aperta in marcia", "E02": "Freno non aperto", "E03": "Motore surriscaldato",
	"E04": "Guasto inverter", "E05": "Porta non si chiude", "E06": "Zona di piano non rilevata",
	"E07": "Contattore non conforme", "E08": "Velocità anomala / encoder", "E09": "Tempo di corsa superato",
	"E10": "Porta non si apre", "E11": "Catena sicurezze aperta (cabina ferma)", "E12": "Sovraccarico"}

var sim: LiftSim
var s: S = S.OFF
var t := 0.0
var calls: Array[bool] = []
var up: Array[bool] = []
var dn: Array[bool] = []
var n := 0          # numero di piani
var low := 0        # primo magnete che si incontra scendendo oltre il finecorsa KSU
var dir := 0
var target := -1
var est := 0.0
var synced := false
var f_ref := 0.0
var v_set := 0.0
var a_set := 0.0
var integ := 0.0
var ds := 0
var dt_ := 0.0
var run_dir := 0
var code := ""
var history: Array[String] = []
var faults := 0
var blocked := false
var door_obstructed := false
var dwell := 0.0
var retry := 0
var kse_prev := false
var v_enc := 0.0
var enc_ok := false
var run_t := 0.0
var bad_v := 0.0
var sync_up := false
var relevels := 0
var stuck := 0.0
var rst_prev := false

func _init(sm: LiftSim) -> void:
	sim = sm
	n = sim.pl.floors
	low = int(sim.pl.zone / sim.pl.pitch)
	for a in [calls, up, dn]:
		a.resize(n)

func presync(f: int) -> void:
	synced = true
	est = sim.pl.fy[f]
	s = S.IDLE
	t = 0.0

func reset() -> void:
	_outputs_off()
	_clear()
	s = S.OFF
	synced = false
	blocked = false
	faults = 0
	code = ""

func _clear() -> void:
	for i in n:
		calls[i] = false
		up[i] = false
		dn[i] = false
	dir = 0
	target = -1
	retry = 0

func has_calls() -> bool:
	return true in calls or true in up or true in dn

func floor_est() -> int:
	return sim.pl.near(est)

func _rel(id: String, on: bool) -> void:
	var p := sim.P(id)
	if p.base != on:
		sim.set_base(id, on)
		sim.ev("relay", id)

func _outputs_off() -> void:
	for id in ["RSH", "RSB", "RDO", "RDC", "RVE", "RVU", "RVD"]:
		_rel(id, false)
	ds = 0
	f_ref = 0.0
	v_set = 0.0
	a_set = 0.0
	integ = 0.0

func _go(ns: S) -> void:
	s = ns
	t = 0.0

func fault(c: String, hard := false) -> void:
	_outputs_off()
	code = c
	stuck = 0.0
	history.push_front("%s %s" % [c, CODES[c]])
	if history.size() > 12:
		history.pop_back()
	sim.ev("log", "Scheda: %s - %s" % [c, CODES[c]])
	faults += 1
	if hard or faults > 6:
		blocked = true
	target = -1
	_go(S.FAULT)

func step(dt: float) -> void:
	if not sim.board_on():
		if s != S.OFF:
			_outputs_off()
			_clear()
			synced = false
			s = S.OFF
		return
	t += dt
	if s == S.OFF:
		code = ""
		blocked = false
		faults = 0
		_go(S.BOOT)
	var rst := sim.hi("RSTI")
	if rst and not rst_prev:
		reset()
		s = S.BOOT
		t = 0.0
	rst_prev = rst

	# --- ingressi
	var normal := sim.hi("REC")
	var safe := sim.net.volt("BRD:K12") > 70.0
	var landings := sim.net.volt("BRD:KV0") > 70.0
	var chain := sim.net.volt("BRD:K21") > 70.0
	var kse := sim.hi("KSEI")
	var phc := sim.hi("PHC")
	enc_ok = sim.P("ENC").usable() and sim.net.volt("EN1", "M0") > 15.0
	v_enc = sim.vm if enc_ok else 0.0
	est += v_enc * dt
	var fast := tape_ok() and absf(v_enc) > 0.6
	if fast and synced:   # in corsa la quota si legge dal nastro, i magneti servono solo per l'arrivo
		est = sim.yc
	elif kse != kse_prev and synced:
		_edge(kse)
	kse_prev = kse
	_read_calls()

	if not normal and s != S.INSP:
		_outputs_off()
		_clear()
		_go(S.INSP)
	if ds > 0:
		_drive(dt, chain)
		if s == S.FAULT:
			return

	match s:
		S.BOOT:
			if t > 2.0:
				_go(S.IDLE)
		S.INSP:
			_insp(normal, chain)
		S.FAULT:
			if not blocked and t > 3.0:
				if chain or (safe and sim.dp > 0.01):
					code = ""
					_go(S.IDLE)
		S.IDLE:
			_idle(dt, safe, chain, kse)
		S.OPENING:
			_rel("RDC", false)
			_rel("RDO", true)
			if sim.dp > 0.985:
				_rel("RDO", false)
				dwell = sim.P("BRD").pv("DWELL")
				_go(S.OPEN)
			elif t > 9.0:
				_rel("RDO", false)
				retry += 1
				if retry > 2:
					retry = 0
					_serve(floor_est())
					fault("E10")
				else:
					dwell = 1.0
					_go(S.OPEN)
		S.OPEN:
			if kse:   # chi preme al piano con le porte aperte e' gia' servito
				_serve(floor_est())
			var cop := sim.cop_data()
			if not phc or (cop and sim.net.volt("CDOI", "CPM") > 12.0):
				dwell = maxf(dwell, 2.0)
			if cop and sim.net.volt("CDCI", "CPM") > 12.0:
				dwell = 0.0
			dwell -= dt
			if not sim.hi("KLV"):
				code = "E12"
				dwell = 1.0
			elif code == "E12":
				code = ""
			if dwell <= 0.0:
				door_obstructed = false
				_go(S.CLOSING)
		S.CLOSING:
			_rel("RDO", false)
			_rel("RDC", true)
			var cop := sim.cop_data()
			var f := floor_est()
			var again: bool = kse and ((up[f] and dir >= 0) or (dn[f] and dir <= 0))
			if door_obstructed or (not phc and sim.dp > 0.05) or again or (cop and sim.net.volt("CDOI", "CPM") > 12.0):
				door_obstructed = false
				_rel("RDC", false)
				_go(S.OPENING)
			elif chain and sim.dp < 0.01:
				_rel("RDC", false)
				retry = 0
				_go(S.IDLE)
			elif t > 10.0:
				_rel("RDC", false)
				retry += 1
				if retry > 3:
					retry = 0
					fault("E05")
				else:
					_go(S.OPENING)
		S.RUN, S.SYNC:
			_run(dt, kse)

func _read_calls() -> void:
	if s == S.INSP or blocked:
		return
	var cop := sim.cop_data()
	var cpm: int = sim.net.node_ix.CPM
	for i in n:
		if cop and sim.net.volt_i(sim.ix.CB[i], cpm) > 12.0:
			calls[i] = true
		if sim._lop[i].usable():
			var lm: int = sim.ix.LM[i]
			var bu := i < n - 1 and sim.net.volt_i(sim.ix.BUI[i], lm) > 12.0
			var bd := i > 0 and sim.net.volt_i(sim.ix.BDI[i], lm) > 12.0
			if (bu or bd) and sim.lop_data(i):
				up[i] = up[i] or bu
				dn[i] = dn[i] or bd

func tape_ok() -> bool:
	return sim.pl.tape and sim.P("TAPE").usable()

func _edge(on: bool) -> void:
	# bordo di un magnete: corregge la posizione stimata
	var d := v_enc if absf(v_enc) > 0.005 else v_set
	if absf(d) < 0.005:
		return
	var side := -0.10 if (d > 0.0) == on else 0.10
	var f := floor_est()
	var q := sim.pl.fy[f] + side
	if absf(q - est) < 0.6:
		est = q

func _serve(f: int) -> void:
	calls[f] = false
	if dir >= 0 or f == n - 1 or not _above(f):
		up[f] = false
	if dir <= 0 or f == 0 or not _below(f):
		dn[f] = false
	if not _above(f) and not _below(f):
		up[f] = false
		dn[f] = false

func _above(f: int) -> bool:
	for i in range(f + 1, n):
		if calls[i] or up[i] or dn[i]:
			return true
	return false

func _below(f: int) -> bool:
	for i in range(0, f):
		if calls[i] or up[i] or dn[i]:
			return true
	return false

func _pick(f: int) -> int:
	if dir >= 0:
		for i in range(f + 1, n):
			if calls[i] or up[i]:
				return i
		for i in range(n - 1, f, -1):
			if dn[i]:
				return i
		for i in range(f - 1, -1, -1):
			if calls[i] or dn[i]:
				return i
		for i in range(0, f):
			if up[i]:
				return i
	else:
		for i in range(f - 1, -1, -1):
			if calls[i] or dn[i]:
				return i
		for i in range(0, f):
			if up[i]:
				return i
		for i in range(f + 1, n):
			if calls[i] or up[i]:
				return i
		for i in range(n - 1, f, -1):
			if dn[i]:
				return i
	return -1

func _idle(dt: float, safe: bool, chain: bool, kse: bool) -> void:
	if ds > 0:
		return
	if code == "E11" and chain:
		code = ""
	# contattori incollati?
	if not sim.hi("ISH") or not sim.hi("ISB"):
		stuck += dt
		if stuck > 1.0:
			fault("E07", true)
		return
	stuck = 0.0
	if not sim.hi("ITH"):
		if code != "E03" and t > 0.5:
			fault("E03")
		return
	if not synced:
		if not safe:
			if t > 1.0:
				code = "E11"
			return
		if not chain:
			_rel("RDC", t < 9.0)
			if t > 12.0:
				t = 0.0
			return
		_rel("RDC", false)
		if tape_ok():   # il nastro dice subito a che quota siamo: basta raggiungere il piano piu' vicino
			est = sim.yc
			synced = true
			relevels = 0
			return
		sync_up = not sim.hi("KSUI") and (kse or low > 0)
		target = -1
		_start(1 if sync_up else -1)
		_go(S.SYNC)
		return
	var f := floor_est()
	var off := sim.pl.fy[f] - est
	var here: bool = calls[f] or up[f] or dn[f]
	var cop_open := sim.cop_data() and sim.net.volt("CDOI", "CPM") > 12.0
	if kse and absf(off) < 0.09 and (here or cop_open):
		if not sim.door_power():
			if t > 1.0:
				_serve(f)
				fault("E10")
			return
		if absf(off) < 0.015 or relevels > 2:
			relevels = 0
			_serve(f)
			_go(S.OPENING)
			return
	if sim.dp > 0.01 and safe:
		_go(S.CLOSING)
		return
	if not chain:
		if has_calls() and t > 1.5 and code == "":
			code = "E11"
			sim.ev("log", "Scheda: E11 - la catena delle sicurezze è aperta, non parto")
		return
	if absf(off) > 0.015 and (here or not has_calls()) and relevels <= 2:
		relevels += 1
		target = f
		_start(1 if off > 0.0 else -1)
		_go(S.RUN)
		return
	if not has_calls():
		dir = 0
		return
	var n := _pick(f)
	if n < 0:
		dir = 0
		return
	target = n
	dir = signi(n - f)
	relevels = 0
	_start(dir)
	_go(S.RUN)

# --------------------------------------------------------------- azionamento

func _start(d: int) -> void:
	ds = 1
	dt_ = 0.0
	run_dir = d
	run_t = 0.0
	v_set = 0.0
	a_set = 0.0
	integ = 0.0
	bad_v = 0.0
	_rel("RSH", true)

func _finish() -> void:
	ds = 4
	dt_ = 0.0
	_rel("RSB", false)

func _drive(dt: float, chain: bool) -> void:
	dt_ += dt
	run_t += dt
	if not chain:
		if s == S.INSP:
			_outputs_off()
		else:
			fault("E01")
		return
	match ds:
		1:
			f_ref = 0.0
			if not sim.hi("ISH"):
				_rel("RVE", true)
				_rel("RVU", run_dir > 0)
				_rel("RVD", run_dir < 0)
				if dt_ > 0.35:
					_rel("RSB", true)
					ds = 2
					dt_ = 0.0
			elif dt_ > 1.2:
				fault("E07")
		2:
			f_ref = 0.4
			if sim.hi("IKB"):
				ds = 3
				dt_ = 0.0
			elif dt_ > 1.8:
				fault("E02")
		3:
			var v := absf(v_set)
			var hz := 50.0 / sim.pl.v50   # hertz per ogni metro al secondo
			var gain := hz * 1.047 / 50.0
			var ff := v * hz
			if enc_ok:
				var e := (v_set - v_enc) * run_dir
				integ = clampf(integ + e * 14.0 * gain * dt, -5.0, 8.0)
				ff += e * 7.0 * gain + integ
			else:
				ff += 1.2
			f_ref = maxf(ff, -6.0)
			if sim.inv_fault != "" or (not sim.inv_on and dt_ > 0.3):
				fault("E04")
				return
			if not sim.hi("ITH"):
				fault("E03")
				return
			if sim.P("BRD").pv("VCHK") > 0.5:
				if not enc_ok or absf(v_enc - v_set) > maxf(0.35, absf(v_set) * 0.4):
					bad_v += dt
					if bad_v > 1.5:
						fault("E08")
						return
				else:
					bad_v = 0.0
			if run_t > sim.pl.run_max:
				fault("E09", true)
		4:
			f_ref = maxf(f_ref - 40.0 * dt, 0.0)
			if dt_ > 0.45:
				_outputs_off()

func _shape(vt: float, dt: float) -> void:
	# profilo con strappo limitato
	var acc := sim.P("BRD").pv("ACC")
	var dv := vt - v_set
	var slow := absf(vt) < absf(v_set)
	var lim := maxf(3.0, sim.P("BRD").pv("DEC") * 1.5)
	var want := clampf(dv / 0.18, -acc, acc) if not slow else clampf(dv / 0.06, -lim, lim)
	a_set = move_toward(a_set, want, (1.4 * maxf(1.0, acc / 0.7 * 0.5) if not slow else 14.0) * dt)
	v_set += a_set * dt

func _insp(normal: bool, chain: bool) -> void:
	if normal:
		if ds == 0:
			synced = false
			_go(S.IDLE)
		elif ds == 3 or ds == 2:
			_finish()
		return
	_rel("RDC", sim.dp > 0.01 and (sim.hi("RUP") or sim.hi("RDN")))
	var d := (1 if sim.hi("RUP") else 0) - (1 if sim.hi("RDN") else 0)
	if d > 0 and not sim.hi("KSOI"):
		d = 0
	if ds == 0:
		if d != 0 and chain:
			_start(d)
	elif ds == 3:
		if d == run_dir:
			_shape(d * sim.P("BRD").pv("VKI"), 1.0 / 60.0)
		else:
			_finish()
	elif ds < 3 and d != run_dir:
		_outputs_off()

func _run(dt: float, kse: bool) -> void:
	if ds == 0:
		# corsa conclusa
		if s == S.SYNC:
			if synced:
				faults = 0
				_go(S.IDLE)
			else:
				_start(1 if sync_up else -1)
			return
		var f := floor_est()
		if not kse:
			_serve(f)
			calls[f] = false
			up[f] = false
			dn[f] = false
			synced = false
			fault("E06")
			return
		faults = 0
		_go(S.IDLE)
		return
	if ds != 3:
		return
	if s == S.SYNC:
		if sync_up:
			_shape(0.2 if low == 0 else sim.pl.v_sync, dt)
			if (low == 0 and not kse) or (low > 0 and sim.hi("KSUI")):
				sync_up = false
				_finish()
		else:
			_shape(-sim.pl.v_sync if sim.hi("KSUI") else -maxf(0.2, sim.pl.v_sync * 0.4), dt)
			if kse and not sim.hi("KSUI"):
				est = sim.pl.fy[low] + 0.10
				synced = true
				target = 0
				s = S.RUN
		return
	# fermate intermedie nella stessa direzione
	var dec := sim.P("BRD").pv("DEC")
	var stop_d := v_set * v_set / (2.0 * dec) + 0.25
	if dir != 0:
		for k in range(-1, ceili(stop_d / sim.pl.pitch) + 2):
			var i := floor_est() + k * dir
			if i < 0 or i >= n or i == target:
				continue
			var ahead := (sim.pl.fy[i] - est) * dir
			var before := (sim.pl.fy[target] - sim.pl.fy[i]) * dir > 0.0
			if ahead > stop_d and before and (calls[i] or (up[i] and dir > 0) or (dn[i] and dir < 0)):
				target = i
				break
	var d := sim.pl.fy[target] - est
	if sim.pl.arcade and sim.P("BRD").pv("STOP") < 0.5:   # frenata esclusa: tira dritto
		_shape(sim.P("BRD").pv("VKN") * run_dir, dt)
		return
	var ad := absf(d)
	var vmaxx := sim.P("BRD").pv("VKN")
	var v := minf(vmaxx, minf(sqrt(2.0 * dec * ad), 1.5 * ad + 0.012))
	# finecorsa di rallentamento: verso gli estremi mai oltre la velocita' di arresto
	if d < 0.0 and not sim.hi("KSUI") or d > 0.0 and not sim.hi("KSOI"):
		v = minf(v, maxf(0.35, sqrt(2.0 * dec * minf(ad, sim.pl.zone))))
	_shape(v * signf(d), dt)
	if ad < 0.004 and absf(v_set) < 0.06 and dt_ > 0.2:
		_finish()
	elif not enc_ok and kse and absf(sim.pl.fy[target] - est) < 0.4:
		_finish()
