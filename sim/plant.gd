class_name Plant
extends RefCounted
## Dati di un impianto: quote, masse, motore, protezioni. Le leggi fisiche sono le stesse per tutti.

var id := "casa"
var title := "Palazzina"
var note := "6 fermate, argano con riduttore, 1 m/s"

# Piani
var pitch := 3.2
var names: Array[String] = []
var fy: Array[float] = []
var floors := 0
var travel := 0.0

# Masse e trasmissione
var m_car := 750.0
var m_rotor := 2600.0      # inerzia del motore riportata alla puleggia
var m_sheave := 260.0      # puleggia, piu' le funi dove il loro peso conta
var r_sheave := 0.26
var ratio := 39.0
var eta := 0.85
var ropes := 5
var rope_break := 45000.0
var shaft_break := 220000.0
var rope_kg := 0.0         # peso delle funi, kg per metro di dislivello
var gear := true
var comp := false          # funi di compensazione
var grip := false          # freno di fune contro la salita incontrollata
var tape := false          # nastro di posizione assoluto
var arcade := false        # decollo

# Motore: v50 e' la velocita' della cabina a 50 Hz
var v50 := 1.047
var poles := 2.0           # coppie polari
var torque := 125.0        # coppia massima, Nm
var slip := 0.16
var slip_min := 0.05
var i0 := 4.0
var ik := 75.0
var i_nom := 12.0
var i_burn := 60.0         # corrente che distrugge l'inverter
var p_max := 1e9           # potenza massima chiesta alla rete
var r_pow := 1.0           # scala delle resistenze di potenza: cavi piu' grossi, valori piu' bassi
var f_min := 0.8            # frequenza sotto la quale il motore non segue
var r_riser := 0.05         # resistenza del montante fra due piani
var i_wire := 70.0         # oltre questa corrente i fili di potenza scaldano
var i2t := 80000.0

# Freni e sicurezze
var brakes: Array[String] = ["BRK"]
var brake_n := 11000.0     # forza di ogni freno
var wedge_n := 13500.0     # forza di ogni cuneo del paracadute
var grip_n := 0.0
var hand_n := 6500.0
var y_buf := -0.16
var buf_k := 70000.0
var buf_c := 9000.0
var buf_x := 0.42
var y_cwbuf := -0.18
var cwbuf_k := 90000.0
var cwbuf_c := 9000.0
var cwbuf_x := 0.3
var y_top := 17.25         # la testata della cabina tocca la soletta
var zone := 1.2            # distanza dei finecorsa di rallentamento dagli estremi
var run_max := 90.0
var v_sync := 0.4          # discesa alla ricerca del piano terra, senza nastro
var v_burst := 1e9         # oltre questa velocita' la cabina sfonda la soletta
var y_pit := -1.4

var ballast_max := 14
var txt := {}              # id -> [nome, descrizione]
var props := {}            # "ID.CHIAVE" -> [valore, minimo, massimo, passo]

func _floors(n: int, h: float) -> void:
	pitch = h
	floors = n
	for i in n:
		names.append("T" if i == 0 else str(i))
		fy.append(i * h)
	travel = fy[n - 1]

## Piano piu' vicino a una quota.
func near(y: float) -> int:
	return clampi(roundi(y / pitch), 0, floors - 1)

static func by_id(s: String) -> Plant:
	return torre() if s == "torre" else casa()

static func casa() -> Plant:
	var p := Plant.new()
	p._floors(6, 3.2)
	return p

static func torre() -> Plant:
	var p := Plant.new()
	p.id = "torre"
	p.title = "Grattacielo"
	p.note = "51 fermate, cabina panoramica in vetro, 5 m/s"
	p._floors(51, 3.5)
	p.m_car = 2100.0
	p.m_rotor = 1500.0
	p.m_sheave = 2300.0
	p.r_sheave = 0.31
	p.ratio = 1.0
	p.eta = 0.97
	p.ropes = 8
	p.rope_break = 90000.0
	p.shaft_break = 700000.0
	p.rope_kg = 4.4
	p.gear = false
	p.comp = true
	p.grip = true
	p.tape = true
	p.arcade = true
	p.poles = 20.0
	p.v50 = TAU * 50.0 / p.poles * p.r_sheave
	p.torque = 11200.0
	p.slip = 0.06
	p.slip_min = 0.03
	p.i0 = 18.0
	p.ik = 450.0
	p.i_nom = 100.0
	p.i_burn = 700.0
	p.p_max = 110000.0
	p.r_pow = 0.1
	p.i_wire = 420.0
	p.i2t = 3.0e6
	p.brakes = ["BRK", "BRK2"]
	p.brake_n = 17000.0
	p.wedge_n = 34000.0
	p.grip_n = 32000.0
	p.hand_n = 24000.0
	p.y_buf = -0.30
	p.buf_k = 20000.0
	p.buf_c = 26000.0
	p.buf_x = 1.55
	p.y_cwbuf = -0.30
	p.cwbuf_k = 20000.0
	p.cwbuf_c = 16000.0
	p.cwbuf_x = 1.4
	p.y_top = p.travel + 2.0
	p.zone = 13.0
	p.f_min = 0.15
	p.r_riser = 0.006
	p.run_max = 200.0
	p.v_sync = 1.2
	p.v_burst = 14.0
	p.y_pit = -3.2
	p.ballast_max = 20
	p.props = {"F1.amp": [160.0, 50.0, 630.0, 5.0], "BRD.VKN": [5.0, 0.2, 60.0, 0.1], "BRD.ACC": [1.0, 0.2, 10.0, 0.1], "BRD.DEC": [0.9, 0.2, 10.0, 0.1], "BRD.VKI": [0.5, 0.1, 1.0, 0.05],
		"VF.FMAX": [60.0, 10.0, 600.0, 5.0], "VF.RAMP": [2.0, 0.1, 12.0, 0.1], "VF.IMAX": [320.0, 50.0, 1500.0, 10.0], "GOV.VEL": [5.75, 0.2, 80.0, 0.05], "GOV.VMEC": [6.25, 0.2, 80.0, 0.05],
		"KL.LIM": [1485.0, 80.0, 4000.0, 10.0], "CWT.MASS": [2700.0, 600.0, 9000.0, 100.0], "DOP.VEL": [0.55, 0.1, 2.0, 0.05]}
	p.txt = {
		"F1": ["Magnetotermico motore 3P 160 A", "Protegge la linea di potenza dell'inverter e del motore."],
		"VF": ["Inverter rigenerativo 55 kW", "Regola tensione e frequenza del motore, quindi la velocità. In frenata restituisce energia alla rete."],
		"MOTOR": ["Motore gearless a magneti permanenti 45 kW", "40 poli, 150 giri/min: muove la puleggia direttamente, senza riduttore."],
		"BRK": ["Freno a disco A", "Due freni indipendenti sul disco della puleggia: le molle chiudono, la bobina apre. Ne basta uno per tenere la cabina."],
		"SHEAVE": ["Puleggia di trazione", "Diametro 62 cm, muove otto funi per attrito. Con olio nelle gole le funi slittano."],
		"SHAFT": ["Albero della puleggia", "Regge puleggia, cabina e contrappeso: oltre sette tonnellate."],
		"WHEEL": ["Volantino di manovra", "Con il freno aperto muove la cabina a mano, attraverso un ingranaggio di soccorso."],
		"CWT": ["Contrappeso", "Bilancia la cabina più il 45% della portata. Più è pesante, più la cabina tende a salire."],
		"CAR": ["Cabina panoramica", "1350 kg, 18 persone, tre lati in vetro."],
		"KP": ["Contatto ammortizzatore (KP)", "Apre se l'ammortizzatore a olio è compresso."],
		"BUFC0": ["Ammortizzatore a olio cabina 1", "Corsa di un metro e mezzo: frena la cabina senza farla rimbalzare."],
		"BUFC1": ["Ammortizzatore a olio cabina 2", "Corsa di un metro e mezzo: frena la cabina senza farla rimbalzare."],
		"BUFW": ["Ammortizzatore a olio contrappeso", "Sotto il contrappeso."],
		"KNEO": ["Extracorsa superiore (KNE-O)", "Ferma tutto se la cabina sale oltre l'ultimo piano."],
		"TCABLE": ["Cavo flessibile di cabina", "Piattina con 18 conduttori, appesa a metà vano. Tagliandola si perde tutto insieme."]}
	return p
