class_name LiftSim
extends RefCounted
## Simulazione completa dell'impianto, indipendente dalla grafica.

const HAND := 0
const SCREW := 1
const WRENCH := 2
const CUT := 3
const METER := 4
const JUMP := 5
const KEY := 6
const SPARE := 7
const OIL := 8

const G := 9.81
const DT := 1.0 / 240.0

var pl: Plant
var net := Net.new()
var parts := {}
var order: Array[Part] = []
var events: Array[Dictionary] = []
var board: Board
var time := 0.0

# Meccanica
var yc := 0.0
var vc := 0.0
var ac := 0.0
var yw := 0.0
var vw := 0.0
var vs := 0.0          # velocita' periferica puleggia
var vm := 0.0          # velocita' lato motore riportata al cavo
var ang_sheave := 0.0
var ang_motor := 0.0
var jt := 0.0
var jf := 0.0
var jb := 0.0
var js := 0.0
var player_load := 0.0
var hand_force := 0.0  # forza sul volantino riportata al cavo
var brake_open := 0.0  # 0 chiuso .. 1 aperto
var gov_trip := false
var sg_on := false
var sg_up := 0.0
var slip_v := 0.0
var t_motor := 22.0
var t_brake := 22.0
var t_gear := 24.0
var motor_i := 0.0
var motor_hz := 0.0
var motor_torque := 0.0
var car_dmg := 0.0
var last_impact := 0.0
var max_speed := 0.0

# Inverter
var inv_f := 0.0
var inv_on := false
var inv_fault := ""
var inv_oc := 0.0

# Porte
var dp := 0.0
var dv := 0.0
var lp := PackedFloat64Array()
var lkey := PackedByteArray()   # 1 = tenuta aperta a mano/cuneo
var door_blocked := false
var hand_door := 0

var ballast := 0
var battery := 1.0
var probe_a := "PE"
var probe_b := "PE"
var jumpers: Array[Dictionary] = []
var _jn := 0
var _acc := 0.0
var _lt := 0
var pressed := {}      # id pulsante -> tempo residuo

var leads: Array = []        # [apparecchio, nodo, id filo]
var _jfree: Array[int] = []  # elementi di ponticelli tolti, da riusare
var _brd_in := {}            # ingresso logico -> morsetto della scheda

# Freno di fune e volo
var grip_on := false
var fly := false
var fly_t := 0.0
var fly_x := 0.0
var fly_z := 0.0
var fly_rot := Vector3.ZERO   # beccheggio, imbardata, rollio

# Scorciatoie per i componenti ripetuti a ogni piano
var _mag: Array[Part] = []
var _kv: Array[Part] = []
var _lock: Array[Part] = []
var _lop: Array[Part] = []
var _dw: Array[Part] = []
var _rope: Array[Part] = []
var _wedge: Array[Part] = []
var _hot := false                  # qualche filo sta scaldando o raffreddando
var _over: Array[Part] = []        # si bruciano per sovratensione
var _wires: Array[Part] = []
var ix := {}                       # nome -> indici dei nodi, piano per piano

func _init(plant: Plant = null) -> void:
	pl = plant if plant else Plant.casa()
	lp.resize(pl.floors)
	lkey.resize(pl.floors)
	yw = pl.travel
	_build()
	_index()
	board = Board.new(self)
	for p in order:
		apply(p)
	for i in 12:
		_electric(1.0 / 60.0)
	board.presync(0)

# ------------------------------------------------------------------ costruzione

func _index() -> void:
	for i in pl.floors:
		_mag.append(P("MAG%d" % i)); _kv.append(P("KV%dC" % i)); _lock.append(P("LOCK%d" % i))
		_lop.append(P("LOP%d" % i)); _dw.append(P("DW%d" % i))
	for i in pl.ropes:
		_rope.append(P("ROPE%d" % i))
	for p in order:
		if p.els.is_empty():
			continue
		if p.kind == "wire":
			_wires.append(p)
		elif p.vmax > 0.0 and p.kind != "inverter":
			_over.append(p)
	for k: String in ["LP", "LM", "LD", "BUI", "BDI", "CB"]:
		var a := PackedInt32Array()
		for i in pl.floors:
			a.append(net.node_ix.get(k + str(i), 0))
		ix[k] = a

func add(id: String, kind: String, name: String, loc: String, desc := "") -> Part:
	var p := Part.new()
	p.id = id
	p.kind = kind
	p.name = name
	p.loc = loc
	p.desc = desc
	parts[id] = p
	order.append(p)
	return p

func P(id: String) -> Part:
	return parts[id]

func wire(id: String, a: String, b: String, name: String, loc: String, r := 0.02) -> Part:
	var p := add(id, "wire", name, loc, "Conduttore elettrico. Si può tagliare con la tronchese o scollegare dal morsetto con il cacciavite.")
	p.els.append(net.add(id, a, b, r))
	p.pol.append(1)
	p.node = a
	return p

func contact(id: String, a: String, b: String, kind: String, name: String, loc: String, desc: String, closed := true) -> Part:
	var p := add(id, kind, name, loc, desc)
	p.els.append(net.add(id, a, b, 0.02, closed))
	p.pol.append(1)
	p.base = closed
	p.node = a
	return p

func load_el(p: Part, a: String, b: String, r: float, vmax: float) -> Part:
	p.els.append(net.add(p.id if p.els.is_empty() else p.id + "#" + str(p.els.size()), a, b, r))
	p.pol.append(1)
	p.vmax = vmax
	p.node = a
	return p

func _build() -> void:
	# --- Alimentazione di rete, 400/230 V trifase
	var s3 := sqrt(3.0) / 2.0
	net.add_src("SRC1", "PE", "L1", 0.05, 230.0, 0.0)
	net.add_src("SRC2", "PE", "L2", 0.05, -115.0, -230.0 * s3)
	net.add_src("SRC3", "PE", "L3", 0.05, -115.0, 230.0 * s3)
	wire("W_N", "N", "PE", "Neutro di rete (N)", "PANEL")
	wire("W_M0", "M0", "PE", "Zero volt 24 V (M0)", "PANEL")

	var qs := add("QS", "breaker", "Interruttore generale (JH)", "PANEL", "Seziona le tre fasi di potenza. La luce di cabina è a monte e resta accesa.")
	for i in 3:
		qs.els.append(net.add("QS%d" % i, "L%d" % (i + 1), "U%d" % (i + 1), 0.01 * pl.r_pow))
		qs.pol.append(1)
	qs.st.on = true
	var f1 := add("F1", "breaker", "Magnetotermico motore 3P C16", "PANEL", "Protegge la linea di potenza dell'inverter e del motore.")
	for i in 3:
		f1.els.append(net.add("F1%d" % i, "U%d" % (i + 1), "M%d" % (i + 1), 0.02 * pl.r_pow))
		f1.pol.append(1)
	f1.st.on = true
	f1.prop("amp", "Taratura", 16.0, 6.0, 63.0, 1.0, "A", SCREW)
	var fc := contact("FC", "U1", "C1", "breaker", "Magnetotermico comandi C6", "PANEL", "Alimenta trasformatore 110 V, alimentatore 24 V e operatore porte.")
	fc.st.on = true
	fc.prop("amp", "Taratura", 6.0, 2.0, 32.0, 1.0, "A", SCREW)
	var fl := contact("FL", "L1", "LX", "breaker", "Magnetotermico luce C10", "PANEL", "Linea luce separata: cabina, vano e sala macchina.")
	fl.st.on = true
	fl.prop("amp", "Taratura", 10.0, 2.0, 32.0, 1.0, "A", SCREW)

	# --- 110 V catena delle sicurezze
	var t1 := add("T1", "load", "Trasformatore 230/110 V", "PANEL", "Alimenta la catena delle sicurezze e le bobine dei contattori.")
	load_el(t1, "C1", "N", 900.0, 300.0)
	net.add_src("T1S", "PE", "K0", 1.5, 0.0)
	contact("F110", "K0", "K1", "fuse", "Fusibile catena sicurezze 2 A", "PANEL", "Interviene se il 110 V va in corto.").rated = 2.0

	# --- 24 V
	var psu := add("PSU", "load", "Alimentatore 24 V DC 10 A", "PANEL", "Alimenta scheda, bus, pulsantiere e segnali.")
	load_el(psu, "C1", "N", 700.0, 300.0)
	net.add_src("PSUS", "M0", "P24R", 0.12, 0.0)
	contact("F24", "P24R", "P24", "fuse", "Fusibile 24 V 6 A", "PANEL", "Protegge il bus a 24 V.").rated = 6.0

	# --- Scheda di manovra
	wire("W_BRD", "P24", "BP", "Alimentazione scheda (+24)", "PANEL")
	var brd := add("BRD", "board", "Scheda di manovra", "PANEL", "Il cervello dell'impianto: chiamate, livellamento, porte, codici guasto.")
	load_el(brd, "BP", "M0", 50.0, 38.0)
	brd.prop("VKN", "Velocità nominale VKN", 1.0, 0.2, 3.0, 0.05, "m/s", HAND)
	brd.prop("ACC", "Accelerazione", 0.7, 0.2, 2.5, 0.05, "m/s²", HAND)
	brd.prop("DEC", "Decelerazione calcolata", 0.6, 0.2, 2.5, 0.05, "m/s²", HAND)
	brd.prop("VKI", "Velocità ispezione VKI", 0.3, 0.1, 0.8, 0.05, "m/s", HAND)
	brd.prop("DWELL", "Tempo porte aperte", 4.0, 1.0, 20.0, 0.5, "s", HAND)
	brd.prop("VCHK", "Controllo velocità (0=no)", 1.0, 0.0, 1.0, 1.0, "", HAND)
	contact("RSTB", "BP", "RSTI", "button", "Pulsante RESET scheda", "PANEL", "Cancella i guasti bloccanti e riavvia la manovra.", false)
	net.add("RSTR", "RSTI", "M0", 4700.0)
	for r: Array in [["RSH", "K21", "KSH1", "Relè RSH (marcia)", "Comanda la bobina del contattore principale SH."],
			["RSB", "K21", "KSB1", "Relè RSB (freno)", "Comanda la bobina del contattore freno SB."],
			["RDO", "P24", "DO", "Relè RDO (apri porte)", "Comando di apertura all'operatore porte."],
			["RDC", "P24", "DC", "Relè RDC (chiudi porte)", "Comando di chiusura all'operatore porte."],
			["RVE", "P24", "VE1", "Relè RVE (abilita inverter)", "Consenso di marcia all'inverter."],
			["RVU", "P24", "VU1", "Relè RVU (salita)", "Senso di marcia in salita."],
			["RVD", "P24", "VD1", "Relè RVD (discesa)", "Senso di marcia in discesa."]]:
		contact(r[0], r[1], r[2], "relay", r[3], "PANEL", r[4], false)

	# --- Contattori
	wire("W_SHC", "KSH1", "KSH2", "Filo bobina SH", "PANEL")
	wire("W_SBC", "KSB1", "KSB2", "Filo bobina SB", "PANEL")
	var shc := add("SHC", "load", "Bobina contattore SH", "PANEL", "Bobina 110 V del contattore principale.")
	load_el(shc, "KSH2", "PE", 1500.0, 170.0)
	var sbc := add("SBC", "load", "Bobina contattore SB", "PANEL", "Bobina 110 V del contattore freno.")
	load_el(sbc, "KSB2", "PE", 1500.0, 170.0)
	var sh := add("SH", "contactor", "Contattore principale SH", "PANEL", "Collega l'inverter al motore. Premendo l'armatura a mano si chiude anche senza comando.")
	for i in 3:
		sh.els.append(net.add("SH%d" % i, "W%d" % (i + 1), "TA%d" % (i + 1), 0.02 * pl.r_pow, false))
		sh.pol.append(1)
	sh.els.append(net.add("SHB", "B1", "B2", 0.02, false)); sh.pol.append(1)
	sh.els.append(net.add("SHF", "P24", "ISH", 0.05, true)); sh.pol.append(-1)
	sh.base = false
	net.add("ISHR", "ISH", "M0", 4700.0)
	var sb := add("SB", "contactor", "Contattore freno SB", "PANEL", "Alimenta la bobina del freno, in serie con SH.")
	sb.els.append(net.add("SBB", "M1", "B1", 0.02, false)); sb.pol.append(1)
	sb.els.append(net.add("SBF", "P24", "ISB", 0.05, true)); sb.pol.append(-1)
	sb.base = false
	net.add("ISBR", "ISB", "M0", 4700.0)

	# --- Inverter
	var vf := add("VF", "inverter", "Inverter VVVF 7,5 kW", "PANEL", "Regola tensione e frequenza del motore, quindi la velocità.")
	for i in 3:
		vf.els.append(net.add("VFI%d" % i, "M%d" % (i + 1), "N", 2400.0))
		vf.pol.append(1)
	vf.vmax = 300.0
	vf.node = "M1"
	vf.prop("FMAX", "Frequenza massima", 60.0, 10.0, 150.0, 1.0, "Hz", HAND)
	vf.prop("RAMP", "Rampa massima", 1.5, 0.1, 5.0, 0.1, "m/s²", HAND)
	vf.prop("IMAX", "Corrente massima", 32.0, 5.0, 80.0, 1.0, "A", HAND)
	vf.prop("REV", "Inverti senso (0/1)", 0.0, 0.0, 1.0, 1.0, "", HAND)
	for i in 3:
		net.add_src("VFO%d" % i, "N", "W%d" % (i + 1), 0.15 * pl.r_pow, 0.0, 0.0, false)
	for r: Array in [["W_VE", "VE1", "VEN", "Filo abilitazione inverter"], ["W_VU", "VU1", "VUP", "Filo comando salita"], ["W_VD", "VD1", "VDN", "Filo comando discesa"]]:
		wire(r[0], r[1], r[2], r[3], "PANEL")
		net.add(r[2] + "R", r[2], "M0", 4700.0)
	net.add("VREFR", "BP", "VR1", 1000.0)
	wire("W_VR", "VR1", "VR2", "Filo riferimento velocità", "PANEL")
	net.add("VR2R", "VR2", "M0", 100000.0)

	# --- Motore, freno, sensori macchina
	for i in 3:
		var wm := wire("W_M%d" % (i + 1), "TA%d" % (i + 1), "T%d" % (i + 1), "Fase motore " + "UVW"[i], "MOTOR", 0.02 * pl.r_pow)
		if pl.r_pow < 1.0:
			wm.imax = pl.i_wire
			wm.rated = pl.i2t
	var mot := add("MOTOR", "motor", "Motore asincrono trifase 5,5 kW", "MACHINE", "4 poli, 1440 giri/min. Se resta bloccato sotto tensione gli avvolgimenti si bruciano.")
	for i in 3:
		mot.els.append(net.add("MW%d" % i, "T%d" % (i + 1), "MS", 100.0))
		mot.pol.append(1)
	mot.node = "T1"
	wire("W_BR", "B2", "B3", "Filo bobina freno", "BRAKE")
	var bc := add("BCOIL", "load", "Bobina del freno", "MACHINE", "Alimentata, vince le molle e apre le ganasce. Senza tensione il freno è chiuso.")
	load_el(bc, "B3", "N", 440.0, 300.0)
	wire("W_KB", "P24", "KB1", "Filo contatto freno", "BRAKE")
	contact("KB", "KB1", "IKB", "sensor", "Microinterruttore freno (KB)", "MACHINE", "Dice alla scheda che il freno si è aperto.", false)
	net.add("IKBR", "IKB", "M0", 4700.0)
	wire("W_TH", "P24", "TH1", "Filo termistore motore", "MOTOR")
	contact("KTHM", "TH1", "ITH", "sensor", "Termistore motore (KTHM)", "MACHINE", "Apre se gli avvolgimenti superano 130 gradi.")
	net.add("ITHR", "ITH", "M0", 4700.0)
	wire("W_EN", "P24", "EN1", "Filo encoder", "MOTOR")
	var enc := add("ENC", "load", "Encoder motore (IG)", "MACHINE", "Conta i giri: da qui la scheda ricava posizione e velocità.")
	load_el(enc, "EN1", "M0", 400.0, 38.0)

	# --- Catena delle sicurezze
	_chain("JHM", "K1", "K2", "Stop sala macchina (JHM)", "PANEL", "stop", "Pulsante a fungo: apre la catena.")
	if pl.grip:
		_chain("KRG", "K2G", "K3", "Contatto freno di fune (KRG)", "MACHINE", "latch", "Apre quando il freno di fune stringe. Riarmo manuale.")
	_chain("KBV", "K2", "K2G" if pl.grip else "K3", "Contatto limitatore (KBV)", "MACHINE", "latch", "Apre in sovravelocità. Va riarmato a mano.")
	_chain("KSSBV", "K3", "K4", "Contatto tenditore (KSSBV)", "PIT", "sensor", "Apre se la fune del limitatore si allenta o si rompe.")
	_chain("JHSG", "K4", "K5", "Stop di fossa (JHSG)", "PIT", "stop", "Da premere prima di entrare in fossa.")
	_chain("KP", "K5", "K6", "Contatto ammortizzatore (KP)", "PIT", "sensor", "Apre se l'ammortizzatore è compresso.")
	_chain("KNEU", "K6", "K7", "Extracorsa inferiore (KNE-U)", "SHAFT", "sensor", "Ferma tutto se la cabina scende oltre il piano terra.")
	_chain("KNEO", "K7", "K8", "Extracorsa superiore (KNE-O)", "SHAFT", "sensor", "Ferma tutto se la cabina sale oltre l'ultimo piano.")
	_tc("TC_K8", "K8", "K9", "catena, andata")
	_chain("JHC", "K9", "K10", "Stop tetto cabina (JHC)", "CARTOP", "stop", "Da premere appena si sale sul tetto.")
	_chain("KF", "K10", "K11", "Contatto paracadute (KF)", "CARTOP", "latch", "Apre quando il paracadute morde le guide. Riarmo manuale.")
	_tc("TC_K11", "K11", "K12", "catena, ritorno")
	for i in range(pl.floors - 1, -1, -1):
		var a := "K12" if i == pl.floors - 1 else "KV%d" % (i + 1)
		_chain("KV%dC" % i, a, "KV%d" % i, "Contatto serratura piano %s (KV)" % pl.names[i], "FLOOR%d" % i, "sensor", "Chiuso solo con la porta di piano chiusa e bloccata.")
	_tc("TC_K18", "KV0", "K19", "catena porte")
	_chain("KTC", "K19", "K20", "Contatto porta cabina (KTC)", "CARTOP", "sensor", "Chiuso solo con le porte di cabina chiuse.")
	_tc("TC_K20", "K20", "K21", "fine catena")
	for r in [["RK1", "K1"], ["RK12", "K12"], ["RK18", "KV0"], ["RK21", "K21"]]:
		net.add(r[0], r[1], "PE", 60000.0)

	# --- Cavo flessibile, segnali
	_tc("TC_P", "P24", "P24C", "+24 V")
	_tc("TC_M", "M0C", "M0", "0 V")
	net.add("DATAR", "BP", "DATA", 1000.0)
	_tc("TC_D", "DATA", "DATAC", "bus dati")
	_tc("TC_L", "LC0", "LC", "luce cabina")
	_tc("TC_N", "NC", "N", "neutro")
	_tc("TC_DL", "C1", "DL", "operatore porte 230 V")
	_tc("TC_DO", "DO", "DOC", "apri porte")
	_tc("TC_DC", "DC", "DCC", "chiudi porte")
	_tc("TC_PH", "PHCC", "PHC", "fotocellula")
	_tc("TC_KSE", "KSEC", "KSEI", "sensore piano")
	_tc("TC_REC", "RECC", "REC", "ispezione")
	_tc("TC_RUP", "RUPC", "RUP", "ispezione su")
	_tc("TC_RDN", "RDNC", "RDN", "ispezione giù")
	_tc("TC_KL", "KLC", "KLV", "pesacarico")
	for n in ["PHC", "KSEI", "REC", "RUP", "RDN", "KLV"]:
		net.add(n + "R", n, "M0", 4700.0)
	add("TCABLE", "harness", "Cavo flessibile di cabina", "SHAFT", "Piattina con 18 conduttori fra quadro e cabina. Tagliandola si perde tutto insieme.")

	# --- Tetto di cabina
	contact("KSE", "P24C", "KSEC", "sensor", "Sensore magnetico di piano (KSE)", "CARTOP", "Legge i magneti nel vano: zona porte e correzione quota.", false)
	contact("JREC", "P24C", "RECC", "toggle", "Selettore ispezione (JREC)", "CARTOP", "NORMALE / ISPEZIONE. In ispezione si muove solo dai pulsanti del tetto.")
	contact("BRU", "P24C", "RUPC", "button", "Ispezione: SALITA", "CARTOP", "Tenere premuto per salire in ispezione.", false)
	contact("BRD_", "P24C", "RDNC", "button", "Ispezione: DISCESA", "CARTOP", "Tenere premuto per scendere in ispezione.", false)
	contact("KL", "P24C", "KLC", "sensor", "Pesacarico (KL-V)", "CARTOP", "Apre quando il carico supera la soglia.").prop("LIM", "Soglia sovraccarico", 690.0, 80.0, 2000.0, 10.0, "kg", SCREW)
	contact("PHS", "P24C", "PHCC", "sensor", "Barriera a infrarossi porte", "CARTOP", "Se qualcosa attraversa la soglia le porte si riaprono.")
	wire("W_DOP", "DL", "DLA", "Alimentazione operatore porte", "CARTOP")
	var dop := add("DOP", "load", "Operatore porte (scheda VVVF)", "CARTOP", "Muove le porte di cabina, che trascinano quelle di piano.")
	load_el(dop, "DLA", "NC", 900.0, 300.0)
	dop.prop("VEL", "Velocità porte", 0.45, 0.1, 2.0, 0.05, "", SCREW)
	dop.prop("FORCE", "Limite di forza", 150.0, 50.0, 1200.0, 10.0, "N", SCREW)
	net.add("DOCR", "DOC", "M0C", 4700.0)
	net.add("DCCR", "DCC", "M0C", 4700.0)
	add("DMOT", "mech", "Motore porte", "CARTOP", "Motorino dell'operatore. Se è rotto le porte si muovono solo a mano.")
	add("DBELT", "belt", "Cinghia porte", "CARTOP", "Cinghia dentata: tagliata, le porte restano ferme.")
	add("SKATE", "mech", "Pattino di trascinamento", "CARTOP", "Aggancia la serratura di piano e trascina la porta. Rimosso, si apre solo la porta di cabina.")

	# --- Cabina
	wire("W_LC", "LC", "LC1", "Filo luce cabina", "CARTOP")
	for i in 2:
		load_el(add("LAMP%d" % i, "lamp", "Lampada cabina %d" % (i + 1), "CAR", "Pannello LED 230 V."), "LC1", "NC", 2900.0, 300.0)
	load_el(add("FAN", "load", "Ventilatore cabina", "CARTOP", "Ricambio d'aria."), "LC1", "NC", 2100.0, 300.0)
	wire("W_CP", "P24C", "CPP", "Bottoniera cabina +24", "COP")
	wire("W_CM", "CPM", "M0C", "Bottoniera cabina 0 V", "COP")
	wire("W_CD", "DATAC", "CPD", "Bottoniera cabina bus dati", "COP")
	load_el(add("COP", "load", "Scheda bottoniera cabina", "COP", "Legge i pulsanti di cabina e pilota spie e display."), "CPP", "CPM", 300.0, 38.0)
	net.add("CPDR", "CPD", "CPM", 100000.0)
	for i in pl.floors:
		contact("C%d" % i, "CPP", "CB%d" % i, "button", "Pulsante cabina: piano " + pl.names[i], "COP", "Prenota la corsa.", false)
		net.add("CBR%d" % i, "CB%d" % i, "CPM", 10000.0)
	for r in [["CDO", "Pulsante apri porte", "Tiene aperte le porte."], ["CDC", "Pulsante chiudi porte", "Anticipa la chiusura."], ["CAL", "Pulsante allarme", "Suona la campana, anche senza corrente (batteria)."]]:
		contact(r[0], "CPP", r[0] + "I", "button", r[1], "COP", r[2], false)
		net.add(r[0] + "R", r[0] + "I", "CPM", 10000.0)
	add("BATT", "mech", "Batteria di emergenza 12 V", "CARTOP", "Luce di emergenza e campana d'allarme.")

	# --- Montante di vano e piani
	for i in range(pl.floors - 1, -1, -1):
		for k: Array in [["P", "P24", "+24"], ["M", "M0", "0 V"], ["D", "DATA", "bus"]]:
			var up: String = k[1] if i == pl.floors - 1 else "%s_%d" % [k[1], i + 1]
			wire("RIS%d%s" % [i, k[0]], up, "%s_%d" % [k[1], i], "Montante %s verso piano %s" % [k[2], pl.names[i]], "FLOOR%d" % i, pl.r_riser)
	for i in pl.floors:
		var L := "FLOOR%d" % i
		var fn := pl.names[i]
		wire("LW%dP" % i, "P24_%d" % i, "LP%d" % i, "Pulsantiera piano %s, +24" % fn, "LOP%d" % i)
		wire("LW%dM" % i, "LM%d" % i, "M0_%d" % i, "Pulsantiera piano %s, 0 V" % fn, "LOP%d" % i)
		wire("LW%dD" % i, "DATA_%d" % i, "LD%d" % i, "Pulsantiera piano %s, bus dati" % fn, "LOP%d" % i)
		load_el(add("LOP%d" % i, "load", "Scheda pulsantiera piano " + fn, "LOP%d" % i, "Nodo del bus: legge i pulsanti e accende spie e display."), "LP%d" % i, "LM%d" % i, 400.0, 38.0)
		net.add("LDR%d" % i, "LD%d" % i, "LM%d" % i, 100000.0)
		if i < pl.floors - 1:
			contact("BU%d" % i, "LP%d" % i, "BUI%d" % i, "button", "Chiamata in salita, piano " + fn, L, "Chiama l'ascensore per salire.", false)
			net.add("BUR%d" % i, "BUI%d" % i, "LM%d" % i, 10000.0)
		if i > 0:
			contact("BD%d" % i, "LP%d" % i, "BDI%d" % i, "button", "Chiamata in discesa, piano " + fn, L, "Chiama l'ascensore per scendere.", false)
			net.add("BDR%d" % i, "BDI%d" % i, "LM%d" % i, 10000.0)
		add("LCOV%d" % i, "cover", "Frontalino pulsantiera piano " + fn, L, "Svitandolo si accede a scheda e fili.")
		add("JBOX%d" % i, "cover", "Scatola di derivazione piano " + fn, L, "Morsetti del montante e della serratura.")
		add("LOCK%d" % i, "lock", "Serratura porta piano " + fn, L, "Tiene chiusa la porta quando la cabina non c'è. Si sblocca con la chiave triangolare.")
		add("LDOOR%d" % i, "ldoor", "Porta di piano " + fn, L, "Due ante ad apertura centrale, trascinate dalla porta di cabina.")
		add("DW%d" % i, "mech", "Contrappeso autochiusura piano " + fn, L, "Richiude da solo la porta di piano se la cabina se ne va.")
		add("MAG%d" % i, "magnet", "Magnete di piano " + fn, "SHAFT", "Definisce la quota di fermata. Spostandolo l'ascensore si ferma fuori livello.").prop("OFS", "Spostamento", 0.0, -30.0, 30.0, 1.0, "cm", WRENCH)

	# --- Finecorsa di rallentamento
	wire("W_KSU", "P24", "KSU1", "Filo rallentamento basso", "PIT")
	contact("KSU", "KSU1", "KSUI", "sensor", "Rallentamento inferiore (KSU)", "SHAFT", "Aperto vicino al piano terra: serve alla corsa di sincronizzazione.")
	net.add("KSUR", "KSUI", "M0", 4700.0)
	wire("W_KSO", "P24", "KSO1", "Filo rallentamento alto", "MACHINE")
	contact("KSO", "KSO1", "KSOI", "sensor", "Rallentamento superiore (KSO)", "SHAFT", "Aperto vicino all'ultimo piano.")
	net.add("KSOR", "KSOI", "M0", 4700.0)

	# --- Luci 230 V
	contact("SWC", "LX", "LC0", "toggle", "Interruttore luce cabina", "PANEL", "Toglie corrente a luce e ventilatore di cabina.")
	contact("SWS", "LX", "LS", "toggle", "Interruttore luce vano", "PANEL", "Accende le lampade del vano corsa.")
	contact("SWM", "LX", "LM_", "toggle", "Interruttore luce sala macchina", "MACHINE", "Accanto alla porta.")
	for i in pl.floors + 1:
		load_el(add("SLAMP%d" % i, "lamp", "Lampada vano %d" % (i + 1), "SHAFT", "Plafoniera stagna del vano corsa."), "LS", "N", 1400.0, 300.0)
	for i in 2:
		load_el(add("MLAMP%d" % i, "lamp", "Lampada sala macchina %d" % (i + 1), "MACHINE", "Plafoniera 230 V."), "LM_", "N", 1000.0, 300.0)

	# --- Meccanica
	for i in pl.ropes:
		add("ROPE%d" % i, "rope", "Fune di trazione %d" % (i + 1), "MACHINE", ("Fune d'acciaio da %d mm, carico di rottura %d kN." % [11 if pl.ropes == 5 else 16, pl.rope_break / 1000.0]) + " Una sola basta a reggere la cabina.")
	add("SHEAVE", "sheave", "Puleggia di trazione", "MACHINE", "Muove le funi per attrito. Con olio nelle gole le funi slittano.")
	add("SHAFT", "shaft", "Albero lento dell'argano", "MACHINE", "Regge puleggia, cabina e contrappeso: oltre due tonnellate.")
	if pl.gear:
		add("GEAR", "gear", "Riduttore a vite senza fine", "MACHINE", "Rapporto 39:1. Senza olio si surriscalda e i denti cedono: il freno non serve più a nulla.")
	for i in 4:
		add("BOLT%d" % i, "bolt", "Bullone basamento %d" % (i + 1), "MACHINE", "Fissa l'argano al telaio. Se mancano tutti, l'argano si ribalta.")
	var brk := add("BRK", "brake", "Freno a ganasce", "MACHINE", "Le molle chiudono, la bobina apre. Agisce sull'albero veloce.")
	brk.prop("SPR", "Precarico molle", 100.0, 0.0, 150.0, 5.0, "%", WRENCH)
	if pl.brakes.size() > 1:
		add("BRK2", "brake", "Freno a disco B", "MACHINE", "Gemello del freno A, con molle proprie. Condividono la bobina.").prop("SPR", "Precarico molle", 100.0, 0.0, 150.0, 5.0, "%", WRENCH)
	add("BLEV", "lever", "Leva di sblocco freno", "MACHINE", "Apre il freno a mano per la manovra di emergenza.")
	add("WHEEL", "wheel", "Volantino", "MACHINE", "Con il freno aperto muove la cabina a mano.")
	var gov := add("GOV", "governor", "Limitatore di velocità", "MACHINE", "In sovravelocità apre la catena, poi blocca la sua fune e fa scattare il paracadute.")
	gov.prop("VEL", "Intervento elettrico", 1.25, 0.2, 9.0, 0.05, "m/s", WRENCH)
	gov.prop("VMEC", "Intervento meccanico", 1.45, 0.2, 9.0, 0.05, "m/s", WRENCH)
	add("GROPE", "grope", "Fune del limitatore", "SHAFT", "Collega cabina e limitatore. Se manca, il paracadute non scatta.")
	if pl.grip:
		add("RGRIP", "gripper", "Freno di fune", "MACHINE", "Se la cabina sale troppo veloce, il limitatore lo fa scattare e stringe le funi. Riarmo manuale.")
	if pl.comp:
		add("CROPE", "grope", "Funi di compensazione", "SHAFT", "Appese sotto cabina e contrappeso, bilanciano il peso delle funi di trazione: quasi 800 kg da un capo all'altro della corsa.")
		add("CTENS", "mech", "Tenditore funi di compensazione", "PIT", "Puleggia guidata in fossa: tiene tese le funi di compensazione.")
	if pl.tape:
		add("TAPE", "belt", "Nastro di posizione", "SHAFT", "Banda codificata lungo tutto il vano: dopo un blackout la scheda sa subito a che altezza si trova la cabina.")
	add("GTENS", "mech", "Peso tenditore limitatore", "PIT", "Tiene tesa la fune del limitatore.")
	for i in 2:
		add("SG%d" % i, "wedge", "Cunei paracadute " + ["sinistro", "destro"][i], "CARBOT", "Mordono la guida e fermano la cabina in caduta.")
	add("SGL", "mech", "Leveraggio paracadute", "CARTOP", "Trasmette lo strappo della fune del limitatore ai cunei.")
	add("SHOES", "mech", "Pattini guida cabina", "CARTOP", "Consumati, fanno vibrare la cabina.")
	add("RAILS", "rail", "Guide di cabina", "SHAFT", "Profili a T in acciaio.")
	add("CWT", "cwt", "Contrappeso", "SHAFT", "Bilancia la cabina più metà della portata.").prop("MASS", "Massa totale", 1065.0, 165.0, 1665.0, 50.0, "kg", WRENCH)
	for i in 2:
		add("BUFC%d" % i, "buffer", "Ammortizzatore cabina %d" % (i + 1), "PIT", "Ultima difesa in fondo alla fossa.")
	add("BUFW", "buffer", "Ammortizzatore contrappeso", "PIT", "Sotto il contrappeso.")
	add("CDOOR", "cdoor", "Porte di cabina", "CAR", "Due ante ad apertura centrale.")
	add("CAR", "car", "Cabina", "CAR", "630 kg, 8 persone.")
	add("LOAD", "ballast", "Zavorra di prova", "CAR", "Pesi da 100 kg per simulare i passeggeri.")
	add("HATCH", "cover", "Botola del tetto di cabina", "CAR", "Porta sul tetto della cabina.")
	add("PDOOR", "cover", "Porta del quadro", "PANEL", "Dentro ci sono parti in tensione.")
	add("CCOV", "cover", "Pannello bottoniera di cabina", "COP", "Svitandolo si accede a scheda e fili.")
	add("XBOX", "cover", "Scatola morsetti tetto cabina", "CARTOP", "Arrivo del cavo flessibile.")
	if pl.arcade:
		for i in 3:
			add("CG%d" % i, "glass", "Vetro di cabina " + ["posteriore", "sinistro", "destro"][i], "CAR", "Vetro stratificato. Se si rompe, davanti hai il vuoto.")
		for i in pl.floors:
			add("VG%d" % i, "glass", "Vetro del vano, piano " + pl.names[i], "SHAFT", "Lastra panoramica del vano esterno.")
		P("BRD").prop("STOP", "Frenata al piano (0=no)", 1.0, 0.0, 1.0, 1.0, "", HAND)
		P("VF").prop("BOOST", "Spinta extra", 100.0, 100.0, 1000.0, 50.0, "%", HAND)
	for id: String in pl.txt:
		P(id).name = pl.txt[id][0]
		P(id).desc = pl.txt[id][1]
	for k: String in pl.props:
		var q: Dictionary = P(k.get_slice(".", 0)).props[k.get_slice(".", 1)]
		var v: Array = pl.props[k]
		q.val = v[0]; q.def = v[0]; q.min = v[1]; q.max = v[2]; q.step = v[3]
	_leads()

## Conduttori interni del quadro: ogni morsetto d'apparecchio ha il proprio filo fino alla canalina.
func lead(owner: String, n: String, els: Array, i2t := 13000.0) -> void:
	var nn := owner + ":" + n
	for e: String in els:
		net.split(net.el_ix[e], n, nn)
	var p := wire("I_%s_%s" % [owner, n], nn, n, "%s: filo %s" % [P(owner).name, n], "PANEL", 0.008 * (pl.r_pow if i2t > 13000.0 else 1.0))
	p.rated = i2t
	if i2t > 13000.0:
		p.imax = pl.i_wire
	leads.append([owner, n, p.id])
	if P(owner).node == n:
		P(owner).node = nn

func _leads() -> void:
	var pw := pl.i2t
	for i in 3:
		var k := str(i + 1)
		lead("QS", "L" + k, ["QS%d" % i], pw); lead("QS", "U" + k, ["QS%d" % i], pw)
		lead("F1", "U" + k, ["F1%d" % i], pw); lead("F1", "M" + k, ["F1%d" % i], pw)
		lead("VF", "M" + k, ["VFI%d" % i], pw); lead("VF", "W" + k, ["VFO%d" % i], pw)
		lead("SH", "W" + k, ["SH%d" % i], pw); lead("SH", "TA" + k, ["SH%d" % i], pw)
	lead("SH", "B1", ["SHB"]); lead("SH", "B2", ["SHB"]); lead("SB", "M1", ["SBB"]); lead("SB", "B1", ["SBB"])
	lead("FC", "U1", ["FC"]); lead("FC", "C1", ["FC"]); lead("FL", "L1", ["FL"]); lead("FL", "LX", ["FL"])
	lead("F110", "K0", ["F110"]); lead("F110", "K1", ["F110"]); lead("F24", "P24R", ["F24"]); lead("F24", "P24", ["F24"])
	lead("SWC", "LX", ["SWC"]); lead("SWC", "LC0", ["SWC"]); lead("SWS", "LX", ["SWS"]); lead("SWS", "LS", ["SWS"])
	lead("T1", "C1", ["T1"]); lead("T1", "N", ["T1"]); lead("T1", "K0", ["T1S"])
	lead("PSU", "C1", ["PSU"]); lead("PSU", "N", ["PSU"]); lead("PSU", "P24R", ["PSUS"])
	lead("SHC", "KSH2", ["SHC"]); lead("SBC", "KSB2", ["SBC"])
	# scheda: uscite e ritorni della catena in alto, ingressi in basso
	lead("BRD", "K12", ["RK12"]); lead("BRD", "KV0", ["RK18"]); lead("BRD", "K21", ["RSH", "RSB", "RK21"])
	for r: Array in [["KSH1", "RSH"], ["KSB1", "RSB"], ["DO", "RDO"], ["DC", "RDC"], ["VE1", "RVE"], ["VU1", "RVU"], ["VD1", "RVD"], ["DATA", "DATAR"]]:
		lead("BRD", r[0], [r[1]])
	for n in ["ISH", "ISB", "IKB", "ITH", "PHC", "KSEI", "REC", "RUP", "RDN", "KLV", "KSUI", "KSOI"]:
		lead("BRD", n, [n.trim_suffix("I") + "R" if n in ["KSUI", "KSOI"] else n + "R"])
		_brd_in[n] = "BRD:" + n

func _chain(id: String, a: String, b: String, name: String, loc: String, kind: String, desc: String) -> void:
	contact(id, a, id + "~", kind, name, loc, desc)
	wire("W_" + id, id + "~", b, "Filo " + name, loc)

func _tc(id: String, a: String, b: String, name: String) -> void:
	wire(id, a, b, "Cavo flessibile: " + name, "TC", 0.15)

# ------------------------------------------------------------------ utilita'

func ev(type: String, part := "", val := 0.0) -> void:
	events.append({"type": type, "part": part, "val": val})

func hi(n: String) -> bool:
	return net.volt(_brd_in.get(n, n), "M0") > 12.0

func set_base(id: String, on: bool) -> void:
	var p: Part = parts[id]
	if p.base != on:
		p.base = on
		apply(p)

func apply(p: Part) -> void:
	if p.els.is_empty():
		return
	var u := p.usable()
	if p.kind == "breaker":
		u = u and p.st.get("on", true)
	var act := p.acting()
	if p.id == "VF":
		u = not p.has("broken") and not p.has("removed")
	var link: bool = p.st.get("link", true)   # cablaggio comune (cavo flessibile)
	for i in p.els.size():
		var c := (act if p.pol[i] > 0 else not act) and u and link
		if p.has("bridge"):
			c = true
		net.set_on(p.els[i], c)

func brk_part(id: String, why := "") -> void:
	var p: Part = parts[id]
	if p.has("broken"):
		return
	p.st.broken = true
	apply(p)
	ev("break", id)
	if why != "":
		ev("log", why)

func ropes_ok() -> int:
	var n := 0
	for r in _rope:
		if r.usable():
			n += 1
	return n

func suspended() -> bool:
	return ropes_ok() > 0 and not P("SHAFT").has("broken")

func gear_ok() -> bool:
	return not pl.gear or not P("GEAR").has("broken")

func near_floor() -> int:
	return pl.near(yc)

func load_kg() -> float:
	return ballast * 100.0 + player_load

func board_on() -> bool:
	return not P("BRD").has("broken") and not P("BRD").has("removed") and net.volt("BP", "M0") > 17.0

func lop_on(i: int) -> bool:
	return _lop[i].usable() and net.volt_i(ix.LP[i], ix.LM[i]) > 17.0

func lop_data(i: int) -> bool:
	return lop_on(i) and board_on() and net.volt_i(ix.LD[i], ix.LM[i]) > 10.0

func cop_on() -> bool:
	return P("COP").usable() and net.volt("CPP", "CPM") > 17.0

func cop_data() -> bool:
	return cop_on() and board_on() and net.volt("CPD", "CPM") > 10.0

func door_power() -> bool:
	return P("DOP").usable() and net.volt("DLA", "NC") > 170.0

## Luminosita' 0..1 di una lampada.
func glow(id: String) -> float:
	var p: Part = parts[id]
	if not p.usable():
		return 0.0
	return clampf(pow(net.el_volt(p.els[0]) / 230.0, 2.0), 0.0, 1.3)

func emergency_light() -> bool:
	return glow("LAMP0") + glow("LAMP1") < 0.1 and battery > 0.02 and P("BATT").usable()

func alarm() -> bool:
	return P("CAL").acting() and P("CAL").usable() and battery > 0.02 and P("BATT").usable()

func coupled(i: int) -> bool:
	return absf(yc - pl.fy[i]) < 0.14 and P("SKATE").usable() and not fly

# ------------------------------------------------------------------ passo di simulazione

func step(dt: float) -> void:
	_acc += dt
	while _acc >= DT:
		_acc -= DT
		_mech(DT)
		_lt += 1
		if _lt % 4 == 0:
			_logic(DT * 4.0)
		time += DT

func _logic(dt: float) -> void:
	for id in pressed.keys():
		pressed[id] -= dt
		if pressed[id] <= 0.0:
			pressed.erase(id)
			var pp: Part = parts[id]
			if pp.kind == "contactor":
				if pp.st.get("force", 0) == 1 and not pp.has("wedged"):
					pp.st.force = 0
					apply(pp)
			else:
				set_base(id, false)
	_sensors()
	_electric(dt)
	board.step(dt)
	_doors(dt)
	_thermal(dt)

func _sensors() -> void:
	set_base("KB", brake_open > 0.6)
	set_base("KTHM", t_motor < 130.0)
	set_base("KP", yc > pl.y_buf - 0.03 and yw > pl.y_cwbuf - 0.05)
	set_base("KSSBV", P("GROPE").usable() and P("GTENS").usable())
	set_base("KNEU", yc > -0.10)
	set_base("KNEO", yc < pl.travel + 0.10)
	set_base("KSU", yc > pl.zone)
	set_base("KSO", yc < pl.travel - pl.zone)
	set_base("KTC", dp < 0.015)
	set_base("PHS", not door_blocked)
	set_base("KL", load_kg() < P("KL").pv("LIM"))
	var kse := false
	for i in pl.floors:
		if absf(yc - pl.fy[i]) < 0.45 and _mag[i].usable() and absf(yc - pl.fy[i] - _mag[i].pv("OFS") * 0.01) < 0.10:
			kse = true
		var shut := lp[i] < 0.015 and _lock[i].usable()
		if _kv[i].base != shut:
			_kv[i].base = shut
			apply(_kv[i])
	set_base("KSE", kse)
	# Contatti a ritenuta
	set_base("KBV", not P("KBV").has("trip"))
	set_base("KF", not P("KF").has("trip"))
	if pl.grip:
		set_base("KRG", not P("KRG").has("trip"))

func _electric(dt: float) -> void:
	net.set_emf(net.el_ix.T1S, 110.0 * net.el_volt(P("T1").els[0]) / 230.0 if P("T1").usable() else 0.0)
	net.set_emf(net.el_ix.PSUS, 24.0 if P("PSU").usable() and net.el_volt(P("PSU").els[0]) > 150.0 else 0.0)
	_inverter(dt)
	var chg := net.solve()
	# Bobine
	var vsh := net.el_volt(P("SHC").els[0]) if P("SHC").usable() else 0.0
	_coil("SH", vsh)
	_coil("SB", net.el_volt(P("SBC").els[0]) if P("SBC").usable() else 0.0)
	# Protezioni e sovratensioni
	var tripped := false   # la protezione e' piu' veloce del filo che fonde
	for id in ["F1", "FC", "FL"]:
		var p := P(id)
		if not p.st.get("on", true) or not p.usable():
			continue
		var i := 0.0
		for e in p.els:
			i = maxf(i, net.cur(e))
		var inom := p.pv("amp")
		if i > inom * 8.0:
			p.heat = 2.0
		elif i > inom * 1.13:
			p.heat += dt * (pow(i / inom, 2.0) - 1.0) / 40.0
		else:
			p.heat = maxf(0.0, p.heat - dt / 20.0)
		if p.heat >= 1.0:
			p.heat = 0.0
			p.st.on = false
			tripped = true
			apply(p)
			ev("trip", id)
			ev("log", "Scattato: " + p.name)
	for id in ["F110", "F24"]:
		var p := P(id)
		if p.has("bridge") or not p.usable():
			continue
		var i := net.cur(p.els[0])
		p.heat = p.heat + dt * (pow(i / p.rated, 2.0) - 1.5) * 0.6 if i > p.rated * 1.3 else maxf(0.0, p.heat - dt)
		if p.heat > 1.0:
			p.heat = 0.0
			tripped = true
			brk_part(id, "Fuso: " + p.name)
	if chg:
		for p in _over:
			if net.el_volt(p.els[0]) > p.vmax and p.usable():
				ev("spark", p.id)
				brk_part(p.id, "Bruciato per sovratensione: " + p.name)
	if chg or _hot:
		_hot = false
		for p in _wires:
			var iw := net.cur(p.els[0])
			if iw > p.imax and p.usable():
				_hot = true
				if tripped:
					continue
				p.heat += dt * iw * iw / (p.rated if p.rated > 0.0 else 9000.0)
				if p.heat > 1.0:
					p.heat = 0.0
					p.st.cut = true
					apply(p)
					ev("spark", p.id)
					ev("log", "Filo fuso per sovracorrente: " + p.name)
			elif p.heat > 0.0:
				_hot = true
				p.heat = maxf(0.0, p.heat - dt)
	for j in jumpers:
		if net.cur(j.el) > 90.0:
			j.heat += dt * 2.0
			if j.heat > 1.0:
				ev("spark", "")
				ev("log", "Il ponticello si è fuso")
				remove_jumper(j)
				break
	if emergency_light() or alarm():
		battery = maxf(0.0, battery - dt / 1800.0)
	elif net.volt("LC", "NC") > 150.0:
		battery = minf(1.0, battery + dt / 300.0)

func _coil(id: String, v: float) -> void:
	var p := P(id)
	var was := p.acting() and p.usable()
	if v > 75.0:
		p.base = true
	elif v < 40.0:
		p.base = false
	var now := p.acting() and p.usable()
	if was != now or net.eon[p.els[0]] != (1 if now else 0):
		apply(p)
		ev("contactor", id, 1.0 if now else 0.0)

func _inverter(dt: float) -> void:
	var p := P("VF")
	var vin := 9999.0
	var vtop := 0.0
	for i in 3:
		var vph := net.volt("VF:M%d" % (i + 1), "N")
		vin = minf(vin, vph)
		vtop = maxf(vtop, vph)
	var ok := p.usable() and vin > 170.0
	if vtop < 100.0:
		inv_fault = ""
	elif inv_fault == "FASE" and vin >= 170.0:   # tornata la fase, il blocco si cancella da solo
		inv_fault = ""
	elif p.usable() and vin < 170.0:
		inv_fault = "FASE"
	# Rete sulle uscite: i transistor esplodono
	if p.usable() and not inv_on:
		for i in 3:
			if net.volt("VF:W%d" % (i + 1), "N") > 60.0:
				ev("spark", "VF")
				brk_part("VF", "Inverter distrutto: tensione di rete sulle uscite")
				ok = false
				break
	var run := ok and inv_fault == "" and hi("VEN")
	var dir := (1.0 if hi("VUP") else 0.0) - (1.0 if hi("VDN") else 0.0)
	if p.pv("REV") > 0.5:
		dir = -dir
	var ref := 0.0
	if run and dir != 0.0:
		ref = board.f_ref if hi("VR2") and board_on() else 12.0
		ref = clampf(ref, -8.0, p.pv("FMAX")) * dir
	if not run:
		inv_f = 0.0
	else:
		inv_f = move_toward(inv_f, ref, p.pv("RAMP") / pl.v50 * 50.0 * dt)
	if run != inv_on:
		inv_on = run
		for i in 3:
			net.set_on(net.el_ix["VFO%d" % i], run)
	if run:
		var amp := minf(230.0, 14.0 + 216.0 * absf(inv_f) / 50.0) * vin / 230.0
		var s := 1.0 if inv_f >= 0.0 else -1.0
		for i in 3:
			var a := -TAU / 3.0 * i * s
			net.set_emf(net.el_ix["VFO%d" % i], amp * cos(a), amp * sin(a))
		if motor_i > p.pv("IMAX"):
			inv_oc += dt * (motor_i / p.pv("IMAX"))
			if inv_oc > 1.2:
				inv_fault = "SOVRACORRENTE"
				inv_oc = 0.0
				ev("log", "Inverter: blocco per sovracorrente")
		else:
			inv_oc = maxf(0.0, inv_oc - dt)
		if motor_i > pl.i_burn:
			p.heat += dt / 6.0
			if p.heat > 1.0:
				ev("spark", "VF")
				brk_part("VF", "Inverter bruciato per sovracorrente")
		else:
			p.heat = maxf(0.0, p.heat - dt / 10.0)
	var pw := minf(absf(motor_torque * vm / pl.r_sheave * pl.ratio) * 1.25 + 60.0 + motor_i * motor_i * 1.5 * pl.r_pow, pl.p_max) if inv_on else 25.0
	for i in 3:
		net.set_r(p.els[i], 230.0 * 230.0 / (pw / 3.0))

# ------------------------------------------------------------------ meccanica

func _motor_force() -> float:
	var m := P("MOTOR")
	var w := vm / pl.r_sheave * pl.ratio
	motor_torque = 0.0
	motor_i = 0.0
	if not m.usable():
		return 0.0
	# Componenti simmetriche ai morsetti: senso ciclico -> senso di rotazione
	var x := [0, 0, 0]
	var y := [0, 0, 0]
	var ms: int = net.node_ix.MS
	var live := 0.0
	for i in 3:
		var k: int = net.node_ix["T%d" % (i + 1)]
		x[i] = net.vr[k] - net.vr[ms]
		y[i] = net.vi[k] - net.vi[ms]
		live = maxf(live, absf(x[i]) + absf(y[i]))
	if live < 2.0:
		motor_hz = 0.0
		return 0.0
	var c := -0.5
	var s := sqrt(3.0) / 2.0
	# V+ = (Va + a Vb + a2 Vc)/3 ; V- = (Va + a2 Vb + a Vc)/3
	var pr: float = (x[0] + c * x[1] - s * y[1] + c * x[2] + s * y[2]) / 3.0
	var pi_: float = (y[0] + c * y[1] + s * x[1] + c * y[2] - s * x[2]) / 3.0
	var nr: float = (x[0] + c * x[1] + s * y[1] + c * x[2] - s * y[2]) / 3.0
	var ni: float = (y[0] + c * y[1] - s * x[1] + c * y[2] + s * x[2]) / 3.0
	var vp := sqrt(pr * pr + pi_ * pi_)
	var vn := sqrt(nr * nr + ni * ni)
	var f := absf(inv_f) if inv_on else 50.0
	motor_hz = f
	f = maxf(f, pl.f_min)
	var ws := TAU * f / pl.poles
	var sb := clampf(pl.slip * 50.0 / f, pl.slip_min, 4.0)
	var boost := P("VF").pv("BOOST") / 100.0 if pl.arcade and inv_on else 1.0
	var fp := minf((vp / 230.0) / (f / 50.0) * boost, 1.25)
	var fn := minf((vn / 230.0) / (f / 50.0), 1.25)
	if f < 4.0:
		fp = minf(fp, 1.0)
		fn = minf(fn, 1.0)
	var sp := 1.0 - w / ws
	var sn := 1.0 + w / ws
	var tb := pl.torque
	var tp := tb * fp * fp * 2.0 * sp * sb / (sp * sp + sb * sb)
	var tn := tb * fn * fn * 2.0 * sn * sb / (sn * sn + sb * sb)
	motor_torque = tp - tn
	var ip := fp * sqrt(pl.i0 * pl.i0 + pow(pl.ik * sp / sqrt(sp * sp + sb * sb * 1.6), 2.0))
	var iN := fn * sqrt(pl.i0 * pl.i0 + pow(pl.ik * sn / sqrt(sn * sn + sb * sb * 1.6), 2.0))
	motor_i = sqrt(ip * ip + iN * iN)
	return motor_torque * pl.ratio / pl.r_sheave * pl.eta

func brake_capacity() -> float:
	var f := 0.0
	for id in pl.brakes:
		var b := P(id)
		if b.has("broken") or b.has("removed"):
			continue
		var mu := 0.12 if b.has("oily") else 1.0
		mu *= 1.0 - 0.9 * clampf(b.st.get("wear", 0.0), 0.0, 1.0)
		mu *= 1.0 - 0.6 * clampf((t_brake - 200.0) / 250.0, 0.0, 1.0)
		f += pl.brake_n * b.pv("SPR") / 100.0 * mu
	return f * (1.0 - brake_open)

func _mech(dt: float) -> void:
	if fly:
		_flight(dt)
		return
	# Freno: bobina o leva
	var bv := net.el_volt(P("BCOIL").els[0]) if P("BCOIL").usable() else 0.0
	var want := 1.0 if (bv > 150.0 and P("BRK").pv("SPR") < 140.0) or P("BLEV").has("held") else 0.0
	var prev := brake_open
	brake_open = move_toward(brake_open, want, dt / 0.12)
	if prev < 0.5 and brake_open >= 0.5:
		ev("brake", "BRK", 1.0)
	elif prev > 0.5 and brake_open <= 0.5:
		ev("brake", "BRK", 0.0)

	var mc := pl.m_car + load_kg()
	var mw := P("CWT").pv("MASS")
	var gok := gear_ok()
	var sus := suspended()
	var v0 := vc
	vc -= G * dt
	vw -= G * dt
	var fm := _motor_force()
	var ims := 1.0 / (pl.m_sheave + pl.m_rotor) if gok else 1.0 / pl.m_sheave
	if gok:
		vs = (vs * pl.m_sheave + vm * pl.m_rotor) / (pl.m_sheave + pl.m_rotor) if absf(vs - vm) > 1e-9 else vs
		vs += (fm + hand_force) * ims * dt
		vm = vs
	else:
		vm += (fm + hand_force) / pl.m_rotor * dt
	if pl.rope_kg > 0.0 and sus and not (P("CROPE").usable() and P("CTENS").usable()):   # funi non piu' compensate
		vs -= pl.rope_kg * G * (yw - yc) * ims * dt
		if gok:
			vm = vs
	# Ammortizzatori
	_buffers(dt, mc, mw)
	# Vincoli: funi, trazione, freno, attriti, paracadute (impulsi sequenziali)
	var imc := 1.0 / mc
	var imw := 1.0 / mw
	var slack := yc + yw - pl.travel
	var taut := sus and slack <= 0.0005
	var mu := 0.03 if P("SHEAVE").has("oily") else 0.17
	mu *= 1.0 - 0.7 * clampf(P("SHEAVE").st.get("wear", 0.0), 0.0, 1.0)
	var e := exp(mu * PI)
	var k := 2.0 * (e - 1.0) / (e + 1.0)
	var dryf := 3.0 if pl.gear and P("GEAR").has("dry") else 1.0
	var fgear := (180.0 + 0.24 * absf(jf) / dt) * dryf if gok else 120.0
	if t_gear > 150.0:
		fgear *= 1.6
	var fb := brake_capacity()
	if P("SHAFT").has("broken"):
		fb = 0.0 if not gok else fb
	var fsg := 0.0
	if sg_on:
		for i in 2:
			var w := P("SG%d" % i)
			if w.usable():
				fsg += pl.wedge_n * (0.15 if w.has("oily") else 1.0) * (0.8 if P("RAILS").has("oily") else 1.0)
	var fguide := (40.0 if P("RAILS").has("oily") else 90.0) * (2.5 if P("SHOES").has("broken") else 1.0)
	if grip_on and P("RGRIP").usable() and sus:   # il freno di fune agisce come un freno in piu' sulla puleggia
		fb += pl.grip_n
	if not taut:
		jt = 0.0
		jf = 0.0
	# partenza a caldo con gli impulsi del passo precedente
	jb = clampf(jb, -fb * dt, fb * dt) if gok else 0.0
	js = clampf(js, 0.0, fsg * dt)
	vc += (jt + jf * 0.5 + js) * imc
	vw += (jt - jf * 0.5) * imw
	vs += (jb - jf) * ims
	var jg := 0.0
	var jgu := 0.0
	var jbm := 0.0
	var iF := 1.0 / ((imc + imw) * 0.25 + ims)
	for it in 14:
		if taut:
			var lam := -(vc + vw + minf(slack, 0.0) * 8.0) / (imc + imw)
			var nj := maxf(0.0, jt + lam)
			var d := nj - jt
			jt = nj
			vc += d * imc
			vw += d * imw
			var lim := k * jt
			nj = clampf(jf - ((vc - vw) * 0.5 - vs) * iF, -lim, lim)
			d = nj - jf
			jf = nj
			vc += d * 0.5 * imc
			vw -= d * 0.5 * imw
			vs -= d * ims
		if gok:
			var nb := clampf(jb - vs / ims, -fb * dt, fb * dt)
			vs += (nb - jb) * ims
			jb = nb
		var ng := clampf(jg - vs / ims, -fgear * dt, fgear * dt)
		vs += (ng - jg) * ims
		jg = ng
		var nu := clampf(jgu - vc / imc, -fguide * dt, fguide * dt)
		vc += (nu - jgu) * imc
		jgu = nu
		if fsg > 0.0:
			var n2 := clampf(js - vc / imc, 0.0, fsg * dt)
			vc += (n2 - js) * imc
			js = n2
		else:
			js = 0.0
	if gok:
		vm = vs
	else:
		# il freno agisce solo sull'albero veloce, ormai scollegato
		jbm = clampf(-vm * pl.m_rotor, -(fb + 200.0) * dt, (fb + 200.0) * dt)
		vm += jbm / pl.m_rotor
	slip_v = (vc - vw) * 0.5 - vs if taut else 0.0
	yc += vc * dt
	yw += vw * dt
	if sus and yc + yw < pl.travel:
		var c := (pl.travel - yc - yw)
		yw += c * 0.5
		yc += c * 0.5
	ang_sheave += vs / pl.r_sheave * dt
	ang_motor += vm / pl.r_sheave * pl.ratio * dt
	if yc > pl.y_top and vc > pl.v_burst:
		_launch()
		return
	if yc > pl.y_top:
		if vc > 0.6:
			_impact(vc, "La cabina ha urtato la testata del vano")
		yc = pl.y_top
		vc = minf(vc, 0.0)
	ac = lerpf(ac, (vc - v0) / dt, 0.25)
	max_speed = maxf(max_speed, absf(vc))
	_governor(dt)
	_wear(dt, fb, fgear, sus)

func _buffers(dt: float, mc: float, mw: float) -> void:
	if yc < pl.y_buf:
		if not has_meta("bc"):
			set_meta("bc", true)
			if vc < -0.6:
				_impact(-vc, "La cabina ha colpito gli ammortizzatori a %.1f m/s" % -vc)
		var n := 0
		for i in 2:
			if P("BUFC%d" % i).usable():
				n += 1
		var x := pl.y_buf - yc
		vc += minf((pl.buf_k * x - pl.buf_c * vc) * n / 2.0 / mc * dt, 60.0 * dt + maxf(0.0, -vc) * 0.4)
		if x > pl.buf_x:
			yc = pl.y_buf - pl.buf_x
			if vc < 0.0:
				vc = 0.0
	elif has_meta("bc") and yc > pl.y_buf + 0.05:
		remove_meta("bc")
	if yw < pl.y_cwbuf:
		var x := pl.y_cwbuf - yw
		if vw < -1.0 and not has_meta("bw"):
			set_meta("bw", true)
			ev("crash", "CWT", -vw)
			ev("log", "Il contrappeso ha colpito il suo ammortizzatore")
		if P("BUFW").usable():
			vw += minf((pl.cwbuf_k * x - pl.cwbuf_c * vw) / mw * dt, 60.0 * dt + maxf(0.0, -vw) * 0.4)
		if x > pl.cwbuf_x:
			yw = pl.y_cwbuf - pl.cwbuf_x
			vw = maxf(vw, 0.0)
	elif has_meta("bw") and yw > 0.1:
		remove_meta("bw")

func _impact(v: float, msg: String) -> void:
	last_impact = v
	ev("crash", "CAR", v)
	ev("log", msg)
	if v > 2.5:
		car_dmg = clampf(car_dmg + (v - 2.0) / 9.0, 0.0, 1.0)
		if v > 5.0:
			brk_part("LAMP%d" % (randi() % 2))
			brk_part("SHOES")
			for i in 2:
				brk_part("BUFC%d" % i)
		if v > 9.0:
			brk_part("DMOT")
			brk_part("DOP")
			brk_part("LAMP0")
			brk_part("LAMP1")
			brk_part("COP")
			ev("log", "Cabina distrutta: servono ricambi")

func _governor(dt: float) -> void:
	var gp := P("GOV")
	var ok := gp.usable() and P("GROPE").usable() and P("GTENS").usable()
	if ok and absf(vc) > gp.pv("VEL") and not P("KBV").has("trip"):
		P("KBV").st.trip = true
		ev("governor", "GOV", 0.0)
		ev("log", "Limitatore: intervento elettrico a %.2f m/s" % absf(vc))
	if ok and vc < -gp.pv("VMEC") and not gov_trip:
		gov_trip = true
		P("KBV").st.trip = true
		ev("governor", "GOV", 1.0)
		ev("log", "Limitatore: intervento meccanico, fune bloccata")
	if gov_trip and ok and vc < -0.05 and not sg_on and P("SGL").usable():
		if P("SG0").usable() or P("SG1").usable():
			sg_on = true
			sg_up = yc
			P("KF").st.trip = true
			ev("safety", "SG0", absf(vc))
			ev("log", "Paracadute inserito: i cunei mordono le guide")
	if sg_on:
		if yc > sg_up + 0.05:
			sg_on = false
			js = 0.0
			ev("safety", "SG0", 0.0)
			ev("log", "Cunei del paracadute liberati")
		else:
			sg_up = minf(sg_up, yc)

	if pl.grip and ok and vc > gp.pv("VMEC") and not grip_on and P("RGRIP").usable():
		grip_on = true
		P("KRG").st.trip = true
		ev("safety", "RGRIP", vc)
		ev("log", "Freno di fune: salita troppo veloce, funi bloccate")

func _wear(dt: float, fb: float, fgear: float, sus: bool) -> void:
	# Calore di freno e riduttore
	var pb := minf(absf(jb) / dt, fb) * absf(vm)
	t_brake += (pb / (1500.0 if pl.gear else 30000.0) - (t_brake - 22.0) * 0.012) * dt
	var bk := P("BRK")
	if t_brake > 260.0:
		bk.st.wear = minf(1.0, bk.st.get("wear", 0.0) + dt * (t_brake - 260.0) / 4000.0)
	var dry := pl.gear and P("GEAR").has("dry")
	if pl.gear:
		t_gear += (absf(vm) * (fgear * 0.0009) * (4.0 if dry else 0.35) - (t_gear - 24.0) * 0.006) * dt
	if pl.gear and gear_ok() and t_gear > 165.0:
		var g := P("GEAR")
		g.st.wear = g.st.get("wear", 0.0) + dt * (t_gear - 160.0) / 400.0
		if g.st.wear > 1.0:
			brk_part("GEAR", "Il riduttore ha ceduto: denti della corona strappati")
			ev("crash", "GEAR", 3.0)
	if absf(slip_v) > 0.05:
		var s := P("SHEAVE")
		s.st.wear = minf(1.0, s.st.get("wear", 0.0) + absf(slip_v) * dt * 0.004)
	# Funi: carico ripartito
	var n := ropes_ok()
	if sus and n > 0:
		var ten := (jt + absf(jf) * 0.5) / dt / n
		for r in _rope:
			if r.usable() and ten > pl.rope_break * (1.0 - r.st.get("wear", 0.0)):
				r.st.broken = true
				ev("rope", r.id)
				ev("log", "Spezzata: " + r.name)
		if ropes_ok() == 0:
			ev("log", "Tutte le funi sono cedute: cabina senza sospensione!")
	# Albero e basamento
	var sh := P("SHAFT")
	if sus and not sh.has("broken"):
		var cr: float = sh.st.get("crack", 0.0)
		if 2.0 * jt / dt > pl.shaft_break * pow(1.0 - cr, 2.0):
			brk_part("SHAFT", "L'albero dell'argano si è spezzato: la puleggia è caduta!")
			ev("crash", "SHAFT", 6.0)
	var loose := 0
	for i in 4:
		if P("BOLT%d" % i).has("loose"):
			loose += 1
	if loose == 4 and not sh.has("broken") and sus:
		sh.st.crack = 1.0
		brk_part("SHAFT", "L'argano si è strappato dal basamento!")
		ev("crash", "SHAFT", 8.0)

func _thermal(dt: float) -> void:
	var m := P("MOTOR")
	var loss := pow(motor_i / pl.i_nom, 2.0) * 800.0
	t_motor += (loss - (t_motor - 22.0) * 11.0) / 1400.0 * dt
	if m.usable() and t_motor > 200.0:
		ev("spark", "MOTOR")
		ev("smoke", "MOTOR")
		brk_part("MOTOR", "Motore bruciato: avvolgimenti a %d gradi" % int(t_motor))
	if motor_i > 0.1 and m.usable():
		for i in 3:
			var v := net.el_volt(m.els[i])
			if v > 2.0:
				net.set_r(m.els[i], clampf(v / maxf(motor_i, 0.3), 0.3 * pl.r_pow, 200.0))

func _doors(dt: float) -> void:
	# Operatore: comandi letti ai suoi morsetti, quindi ponticellabili
	var cmd := 0.0
	if door_power() and P("DMOT").usable() and P("DBELT").usable():
		if net.volt("DOC", "M0C") > 12.0:
			cmd = 1.0
		elif net.volt("DCC", "M0C") > 12.0:
			cmd = -1.0
	var spd := P("DOP").pv("VEL")
	var soft := clampf(minf(dp + 0.12, 1.12 - dp) * 5.0, 0.2, 1.0)
	var target := cmd * spd * soft
	if cmd == 0.0:
		target = hand_door * 0.5
	if target < 0.0 and door_blocked and dp < 0.62 and dp > 0.3:
		target = 0.0
		if P("DOP").pv("FORCE") > 400.0:
			ev("squash", "CDOOR", P("DOP").pv("FORCE"))
		elif cmd < 0.0:
			board.door_obstructed = true
	dv = move_toward(dv, target, dt * 2.5)
	if cmd == 0.0 and hand_door == 0:
		dv = 0.0
	var was := dp
	dp = clampf(dp + dv * dt, 0.0, 1.0)
	if (dp == 0.0 and was > 0.0) or (dp == 1.0 and was < 1.0):
		ev("door_end", "CDOOR", dp)
		dv = 0.0
	net.set_r(P("DOP").els[0], 350.0 if absf(dv) > 0.01 else 900.0)
	for i in pl.floors:
		if lp[i] == 0.0 and lkey[i] == 0 and absf(yc - pl.fy[i]) > 0.2 and _lock[i].usable():
			continue   # chiusa, bloccata e senza cabina davanti
		var locked := _lock[i].usable()
		if coupled(i) and dp > 0.0 and lkey[i] == 0:
			lp[i] = maxf(dp, 0.0) if dp > 0.02 or lp[i] > 0.0 else lp[i]
		elif lkey[i] == 1:
			lp[i] = move_toward(lp[i], 1.0, dt * 0.8)
		elif lp[i] > 0.0:
			if coupled(i):
				lp[i] = dp
			elif _dw[i].usable():
				var b := lp[i]
				lp[i] = move_toward(lp[i], 0.0, dt * 0.35)
				if lp[i] == 0.0 and b > 0.0:
					ev("door_end", "LDOOR%d" % i, 0.0)
		elif not locked and not _dw[i].usable():
			lp[i] = move_toward(lp[i], 0.15, dt * 0.05)

# ------------------------------------------------------------------ decollo

const FLY_TOP := 2600.0

## La cabina arriva in cima troppo veloce: sfonda la soletta e si porta via la sala macchina.
func _launch() -> void:
	var v := vc
	last_impact = v
	fly = true
	fly_t = 0.0
	grip_on = false
	ev("launch", "CAR", v)
	ev("log", "La cabina ha sfondato il tetto a %d km/h!" % int(v * 3.6))
	for p in order:
		if p.loc in ["MACHINE", "PANEL", "MOTOR", "BRAKE"] and p.kind != "wire" and p.kind != "cover":
			p.st.broken = true
			p.st.erase("trip")
			apply(p)
	for id in ["TCABLE", "GROPE", "CROPE", "TAPE"]:
		P(id).st.cut = true
	_harness()
	car_dmg = maxf(car_dmg, 0.25)
	jt = 0.0; jf = 0.0; vs = 0.0; vm = 0.0; vw = minf(vw, 0.0)

## Volo: spinta iniziale, poi sale sempre piu' piano fino a galleggiare sopra le nuvole.
func _flight(dt: float) -> void:
	fly_t += dt
	var v0 := vc
	var want := minf((FLY_TOP - yc) * 0.032, 62.0)
	vc = move_toward(vc, want, (14.0 if fly_t < 5.0 else 4.0) * dt)
	yc += vc * dt
	ac = lerpf(ac, (vc - v0) / dt, 0.05)
	max_speed = maxf(max_speed, vc)
	var k := clampf(fly_t / 12.0, 0.0, 1.0)
	fly_x += (5.0 * sin(fly_t * 0.021) + 1.0) * k * dt
	fly_z -= (9.0 + 3.0 * cos(fly_t * 0.017)) * k * dt
	var shock := exp(-fly_t * 0.35)
	fly_rot.x = 0.035 * sin(fly_t * 0.33) * k + 0.16 * shock * sin(fly_t * 1.9)
	fly_rot.z = 0.045 * sin(fly_t * 0.27 + 1.0) * k + 0.13 * shock * sin(fly_t * 2.3 + 0.6)
	fly_rot.y += 0.055 * k * dt
	if yw > pl.y_cwbuf - pl.cwbuf_x:   # il contrappeso, senza funi, precipita in fossa
		vw -= G * dt
		yw += vw * dt
		if yw <= pl.y_cwbuf - pl.cwbuf_x:
			ev("crash", "CWT", -vw)
			yw = pl.y_cwbuf - pl.cwbuf_x
			vw = 0.0

const PROG := {"BRD": {"VKN": 60.0, "ACC": 10.0, "VCHK": 0.0, "STOP": 0.0}, "VF": {"FMAX": 600.0, "RAMP": 12.0, "IMAX": 1500.0, "BOOST": 1000.0}, "GOV": {"VEL": 80.0, "VMEC": 80.0}, "F1": {"amp": 630.0}}

func launch_ready() -> bool:
	return P("BRD").pv("STOP") < 0.5 and P("VF").pv("BOOST") > 500.0

func _program(on: bool) -> void:
	for id: String in PROG:
		for k: String in PROG[id]:
			P(id).props[k].val = PROG[id][k] if on else P(id).props[k].def
		apply(P(id))
	ev("log", "Programma DECOLLO caricato: sali in cabina e premi 50" if on else "Programma normale ripristinato")

# ------------------------------------------------------------------ interazioni

func press(id: String, secs := 0.25) -> void:
	var p := P(id)
	if not p.usable():
		return
	if p.kind == "contactor":
		if p.st.get("force", 0) == 0:
			p.st.force = 1
			apply(p)
			ev("contactor", id, 1.0)
		pressed[id] = secs
		return
	if not pressed.has(id):
		ev("click", id)
	pressed[id] = secs
	set_base(id, true)

func add_jumper(a: String, b: String) -> Dictionary:
	var el: int
	if _jfree.is_empty():
		_jn += 1
		el = net.add("JMP%d" % _jn, a, b, 0.03)
	else:
		el = _jfree.pop_back()
		net.rewire(el, a, b)
	var j := {"a": a, "b": b, "el": el, "heat": 0.0}
	jumpers.append(j)
	ev("jumper", "")
	return j

func remove_jumper(j: Dictionary) -> void:
	if not jumpers.has(j):
		return
	net.set_on(j.el, false)
	_jfree.append(j.el)
	jumpers.erase(j)
	ev("jumper", "")

func jumper_at(n: String) -> Dictionary:
	for j in jumpers:
		if j.a == n or j.b == n:
			return j
	return {}

func meter() -> Dictionary:
	var a: int = net.node_ix[probe_a]
	var b: int = net.node_ix[probe_b]
	var v := net.volt_i(a, b)
	return {"v": v, "cont": v < 0.5 and net.continuity(a, b)}

func live_volts(p: Part) -> float:
	var v := 0.0
	for e in p.els:
		v = maxf(v, maxf(net.volt_i(net.ea[e], 0), net.volt_i(net.eb[e], 0)))
	return v

func tool_actions(p: Part, tool: int) -> Array:
	var r := []
	match tool:
		HAND:
			match p.kind:
				"button": r.append(["press", "Premi"])
				"contactor": r.append(["press", "Premi l'armatura a mano"])
				"breaker": r.append(["toggle_on", "Abbassa leva" if p.st.get("on", true) else "Riarma leva"])
				"fuse": r.append(["remove", "Reinserisci" if p.has("removed") else "Estrai fusibile"])
				"toggle": r.append(["flip", "Commuta"])
				"stop": r.append(["flip", "Premi STOP" if p.base else "Sblocca STOP"])
				"latch": r.append(["rearm", "Riarma contatto"] if p.has("trip") else ["none", "Contatto armato"])
				"governor": r.append(["gov_reset", "Riarma limitatore"] if gov_trip else ["gov_trip", "Fai scattare a mano"])
				"gripper": r.append(["grip_reset", "Riarma il freno di fune"] if grip_on else ["none", "Freno di fune aperto"])
				"lever": r.append(["lever", "Rilascia freno (chiudi)" if p.has("held") else "Apri il freno e blocca la leva"])
				"wheel": r.append(["wheel_up", "Gira: cabina su (tieni)"]); r.append(["wheel_dn", "Gira: cabina giù (tieni)"])
				"cover": r.append(["open", "Chiudi" if p.has("open") else "Apri"])
				"cdoor": r.append(["door_open", "Forza apertura (tieni)"]); r.append(["door_close", "Spingi per chiudere (tieni)"])
				"ldoor":
					var i := p.idx()
					if lkey[i] == 1: r.append(["ld_release", "Lascia richiudere la porta"])
					elif lp[i] > 0.05 or not P("LOCK%d" % i).usable(): r.append(["ld_hold", "Tieni aperta la porta"])
				"ballast": r.append(["bal_add", "Carica 100 kg"]); r.append(["bal_rem", "Scarica 100 kg"])
				"board", "inverter":
					r.append(["panel", "Apri menu parametri"])
					if pl.arcade and p.kind == "board":
						r.append(["prog0", "Togli il programma DECOLLO"] if launch_ready() else ["prog1", "Carica il programma DECOLLO"])
				"wire", "term": r.append(["touch", "Tocca il conduttore"])
		SCREW:
			match p.kind:
				"wire": r.append(["disc", "Ricollega al morsetto" if p.has("off") else "Scollega dal morsetto"])
				"cover": r.append(["open", "Rimonta" if p.has("open") else "Svita e apri"])
				"fuse": r.append(["bridge", "Togli il filo dal portafusibile" if p.has("bridge") else "Sostituisci il fusibile con un filo"])
				"button", "sensor", "stop", "latch", "toggle", "relay", "contactor":
					var f: int = p.st.get("force", 0)
					r.append(["force1", "Libera contatto" if f == 1 else "Blocca chiuso"])
					r.append(["force-1", "Libera contatto" if f == -1 else "Blocca aperto"])
				"magnet", "mech", "lock", "wedge", "load", "lamp", "governor", "gripper", "buffer", "board", "inverter", "motor", "brake":
					r.append(["remove", "Rimonta" if p.has("removed") else "Smonta"])
		WRENCH:
			match p.kind:
				"bolt": r.append(["loose", "Stringi" if p.has("loose") else "Svita"])
				"gear": r.append(["drain", "Scarica l'olio"] if not p.has("dry") else ["none", "Coppa dell'olio vuota"])
				"term", "wire", "cover", "ballast", "harness", "rope", "rail": pass
				"glass": r.append(["smash", "Rompi il vetro"] if not p.has("broken") else ["none", "Vetro rotto"])
				"car": r.append(["dent", "Prendi a colpi la cabina (danni %d%%)" % int(car_dmg * 100)])
				_: r.append(["smash", "Colpisci (danneggia)"])
		CUT:
			match p.kind:
				"wire": r.append(["cut", "Taglia"] if not p.has("cut") else ["none", "Già tagliato"])
				"rope", "grope", "belt", "harness": r.append(["cut", "Taglia"] if p.usable() else ["none", "Già tagliato"])
				"shaft": r.append(["saw", "Incidi con il seghetto (%d%%)" % int(p.st.get("crack", 0.0) * 100)])
		METER:
			if p.kind == "term" or p.node != "":
				r.append(["pa", "Puntale rosso qui"]); r.append(["pb", "Puntale nero qui"])
		JUMP:
			if p.kind == "term":
				r.append(["jump", "Togli ponticello" if not jumper_at(p.node).is_empty() else "Collega ponticello"])
		KEY:
			match p.kind:
				"ldoor", "lock":
					var i := p.idx()
					r.append(["ld_release", "Lascia richiudere la porta"] if lkey[i] == 1 else ["ld_key", "Sblocca e apri la porta"])
				"cover": r.append(["open", "Chiudi" if p.has("open") else "Apri"])
		SPARE:
			if p.kind not in ["term", "ballast", "cover"]:
				if p.pristine() and not (p.kind == "car" and car_dmg > 0.0):
					r.append(["none", "In buono stato"])
				else:
					r.append(["replace", "Ripara / sostituisci"])
		OIL:
			match p.kind:
				"gear": r.append(["fill", "Rabbocca l'olio"] if p.has("dry") else ["none", "Livello olio corretto"])
				"sheave", "brake", "wedge", "rail": r.append(["oil", "Pulisci" if p.has("oily") else "Ungi"])
	return r

func act(p: Part, a: String) -> void:
	var fx := "tool"
	match a:
		"none", "panel": return
		"press": press(p.id); return
		"toggle_on":
			p.st.on = not p.st.get("on", true)
			fx = "breaker"
		"remove":
			p.st.removed = not p.has("removed")
			if p.kind == "governor" and not p.has("removed"): gov_trip = false
			if p.kind == "wedge" and p.has("removed") and P("SG0").has("removed") and P("SG1").has("removed"): sg_on = false
		"flip":
			p.base = not p.base
			fx = "switch"
		"rearm":
			if p.id == "KBV" and gov_trip:
				ev("log", "Prima va riarmato il limitatore")
				return
			if p.id == "KF" and sg_on:
				ev("log", "Paracadute ancora inserito: la cabina va sollevata di qualche centimetro")
				return
			if p.id == "KRG" and grip_on:
				ev("log", "Prima va riarmato il freno di fune")
				return
			p.st.trip = false
			fx = "switch"
		"gov_reset":
			gov_trip = false
		"gov_trip":
			gov_trip = true
			P("KBV").st.trip = true
			fx = "switch"
		"grip_reset":
			grip_on = false
			fx = "switch"
		"prog0", "prog1":
			_program(a == "prog1")
			fx = "switch"
		"lever": p.st.held = not p.has("held")
		"open": p.st.open = not p.has("open")
		"disc":
			var hot := live_volts(p)
			p.st.off = not p.has("off")
			if hot > 60.0: ev("spark", p.id, hot)
		"cut":
			if live_volts(p) > 60.0: ev("spark", p.id, live_volts(p))
			p.st.cut = true
			fx = "rope" if p.kind in ["rope", "grope"] else "snip"
			if p.kind == "rope" and ropes_ok() == 0:
				ev("log", "Ultima fune tagliata!")
		"bridge": p.st.bridge = not p.has("bridge")
		"force1", "force-1":
			var f := int(a.trim_prefix("force"))
			p.st.force = 0 if p.st.get("force", 0) == f else f
			p.st.wedged = p.st.force == 1
		"loose": p.st.loose = not p.has("loose")
		"drain": p.st.dry = true
		"fill": p.st.dry = false
		"oil": p.st.oily = not p.has("oily")
		"saw":
			p.st.crack = minf(1.0, p.st.get("crack", 0.0) + 0.1)
			fx = "saw"
		"dent":
			fx = "smash"
			car_dmg = minf(1.0, car_dmg + 0.1)
		"smash":
			fx = "smash"
			brk_part(p.id, "Danneggiato: " + p.name)
		"ld_key", "ld_hold":
			lkey[p.idx()] = 1
			fx = "door"
		"ld_release":
			lkey[p.idx()] = 0
			fx = "door"
		"bal_add": ballast = mini(ballast + 1, pl.ballast_max)
		"bal_rem": ballast = maxi(ballast - 1, 0)
		"pa": probe_a = p.node; return
		"pb": probe_b = p.node; return
		"replace": replace(p)
	if p.kind == "harness":
		_harness()
	apply(p)
	ev(fx, p.id)

func _harness() -> void:
	var ok := P("TCABLE").usable()
	for p in order:
		if p.loc == "TC":
			p.st.link = ok
			apply(p)

func replace(p: Part) -> void:
	for k in ["cut", "off", "broken", "removed", "force", "wedged", "bridge", "oily", "dry", "crack", "loose", "wear", "trip"]:
		p.st.erase(k)
	p.heat = 0.0
	match p.kind:
		"motor": t_motor = 22.0
		"brake": t_brake = 22.0
		"gear": t_gear = 24.0
		"governor": gov_trip = false
		"gripper": grip_on = false
		"inverter": inv_fault = ""
		"car": car_dmg = 0.0
		"wedge": pass
		"rope", "shaft": _rehang()
	apply(p)

## Rimesse funi o albero, il contrappeso torna alla quota coerente con la cabina.
func _rehang() -> void:
	if suspended():
		vc = 0.0
		vw = 0.0
		vs = 0.0
		vm = 0.0
		jt = 0.0
		jf = 0.0
		yw = pl.travel - yc

func repair_all() -> void:
	for p in order:
		var on = p.st.get("on")
		p.st.erase("held")
		replace(p)
		if on != null:
			p.st.on = true
		for k in p.props:
			p.props[k].val = p.props[k].def
		if p.kind in ["stop", "toggle"]:
			p.base = true
		p.st.erase("link")
	_harness()
	for j in jumpers.duplicate():
		remove_jumper(j)
	car_dmg = 0.0
	gov_trip = false
	sg_on = false
	grip_on = false
	if fly:
		yc = 0.0
	fly = false
	fly_t = 0.0
	fly_x = 0.0
	fly_z = 0.0
	fly_rot = Vector3.ZERO
	inv_fault = ""
	battery = 1.0
	for i in pl.floors:
		lkey[i] = 0
	vc = 0.0; vw = 0.0; vs = 0.0; vm = 0.0
	yc = clampf(yc, 0.0, pl.travel)
	yw = pl.travel - yc
	for p in order:
		apply(p)
	board.reset()
	ev("log", "Impianto ripristinato")

# ------------------------------------------------------------------ salvataggio

func save_state() -> Dictionary:
	var ps := {}
	for p in order:
		var pr := {}
		for k in p.props:
			if p.props[k].val != p.props[k].def:
				pr[k] = p.props[k].val
		var d := {"st": p.st.duplicate(), "pr": pr}
		if p.kind in ["stop", "toggle"]:
			d.base = p.base
		ps[p.id] = d
	var js_ := []
	for j in jumpers:
		js_.append([j.a, j.b])
	return {"plant": pl.id, "fly": fly, "grip": grip_on, "parts": ps, "jumpers": js_, "yc": yc, "yw": yw, "dp": dp, "lp": Array(lp), "lkey": Array(lkey), "ballast": ballast,
		"tm": t_motor, "tb": t_brake, "tg": t_gear, "gov": gov_trip, "sg": sg_on, "dmg": car_dmg, "batt": battery, "invf": inv_fault, "time": time}

## Un salvataggio rovinato o ritoccato male va rifiutato intero, prima di toccare l'impianto.
func valid_state(d) -> bool:
	if typeof(d) != TYPE_DICTIONARY:
		return false
	var num := func(v) -> bool: return typeof(v) in [TYPE_INT, TYPE_FLOAT]
	var ref := save_state()
	if d.get("fly", false) == true:
		return false
	if d.get("plant", "casa") != pl.id:   # i salvataggi piu' vecchi sono tutti della palazzina
		return false
	ref.erase("plant")
	ref.erase("grip")
	ref.erase("fly")
	for k in ref:
		if not d.has(k) or (typeof(d[k]) != typeof(ref[k]) and not (num.call(d[k]) and num.call(ref[k]))):
			return false
	if absf(d.yc) > pl.travel + 20.0 or absf(d.yw) > pl.travel + 20.0:
		return false
	for k in ["lp", "lkey"]:
		if d[k].size() != pl.floors or not d[k].all(num):
			return false
	for q in d.parts.values():
		if typeof(q) != TYPE_DICTIONARY or typeof(q.get("st")) != TYPE_DICTIONARY or typeof(q.get("pr")) != TYPE_DICTIONARY or typeof(q.get("base", true)) != TYPE_BOOL:
			return false
		if not q.pr.values().all(num) or not q.st.values().all(func(v): return typeof(v) == TYPE_BOOL or num.call(v)):
			return false
	return d.jumpers.all(func(j): return typeof(j) == TYPE_ARRAY and j.size() == 2 and net.node_ix.has(j[0]) and net.node_ix.has(j[1]))

func load_state(d: Dictionary) -> void:
	for id in d.parts:
		if not parts.has(id):
			continue
		var p := P(id)
		p.st = d.parts[id].st.duplicate()
		if p.st.has("force"):
			p.st.force = int(p.st.force)
		for k in d.parts[id].pr:
			if p.props.has(k):
				p.props[k].val = clampf(d.parts[id].pr[k], p.props[k].min, p.props[k].max)
		if d.parts[id].has("base"):
			p.base = d.parts[id].base
	for j in jumpers.duplicate():
		remove_jumper(j)
	for j in d.jumpers:
		add_jumper(j[0], j[1])
	yc = d.yc; yw = d.yw; dp = d.dp
	for i in pl.floors:
		lp[i] = d.lp[i]
		lkey[i] = int(d.lkey[i])
	ballast = int(d.ballast)
	t_motor = d.tm; t_brake = d.tb; t_gear = d.tg
	grip_on = d.get("grip", false) == true and pl.grip
	gov_trip = d.gov; sg_on = d.sg; car_dmg = d.dmg; battery = d.batt; inv_fault = d.invf
	sg_up = yc
	time = d.time
	for p in order:
		apply(p)
	for i in 12:
		_electric(1.0 / 60.0)
	events.clear()
	board.reset()
	if absf(yc - pl.fy[near_floor()]) < 0.02 and not sg_on:
		board.presync(near_floor())

## Impianto come appena collaudato, cabina al piano terra.
func factory() -> void:
	repair_all()
	ballast = 0
	yc = 0.0
	yw = pl.travel
	dp = 0.0
	dv = 0.0
	for i in pl.floors:
		lp[i] = 0.0
	for p in order:
		p.st.erase("open")
	time = 0.0
	max_speed = 0.0
	last_impact = 0.0
	for i in 12:
		_electric(1.0 / 60.0)
	board.reset()
	board.presync(0)
	events.clear()
