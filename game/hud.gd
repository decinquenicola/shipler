class_name Hud
extends CanvasLayer
## Interfaccia di gioco: mirino, suggerimenti, attrezzi, scheda componente, diagnostica.

const TOOLS := ["Mani", "Cacciavite", "Chiave inglese", "Tronchese", "Multimetro", "Ponticelli", "Chiave triangolare", "Ricambi", "Oliatore"]
const AMBER := Color(1.0, 0.72, 0.25)
const INK := Color(0.93, 0.93, 0.90)

var root: Control
var cross: Control
var title: Label
var status: Label
var acts: Label
var bar: HBoxContainer
var slots: Array = []
var log_box: VBoxContainer
var vign: ColorRect
var meter: Label
var health: ProgressBar
var card: PanelContainer
var card_body: VBoxContainer
var card_part: Part
var card_live: Label
var diag: Label
var diag_p: PanelContainer
var main: Node
var fly_l: Label
var fade_r: ColorRect

static func style(c: Color, r := 8, pad := 14, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_content_margin_all(pad)
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(1)
	return s

static func theme_() -> Theme:
	var t := Theme.new()
	t.default_font_size = 18
	t.set_color("font_color", "Label", INK)
	for k in ["normal", "hover", "pressed", "focus", "disabled"]:
		t.set_stylebox(k, "Button", style({"normal": Color(0.13, 0.15, 0.17, 0.92), "hover": Color(0.23, 0.25, 0.27, 0.96), "pressed": Color(0.42, 0.28, 0.06, 1), "focus": Color(0, 0, 0, 0), "disabled": Color(0.10, 0.11, 0.12, 0.6)}[k], 6, 10, AMBER if k == "focus" else Color.TRANSPARENT))
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", AMBER)
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.5, 0.5))
	t.set_stylebox("panel", "PanelContainer", style(Color(0.055, 0.065, 0.075, 0.93), 10, 18, Color(1, 1, 1, 0.08)))
	return t

func lab(txt: String, size: int, col := INK, parent: Node = null) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent:
		parent.add_child(l)
	return l

func setup(m: Node) -> void:
	main = m
	layer = 5
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme_()
	add_child(root)
	vign = ColorRect.new()
	vign.set_anchors_preset(Control.PRESET_FULL_RECT)
	vign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = "shader_type canvas_item; uniform float k=0.0; void fragment(){ float d=distance(UV,vec2(0.5)); COLOR=vec4(0.45,0.0,0.0,smoothstep(0.25,0.8,d)*k);}"
	vign.material = sm
	root.add_child(vign)
	cross = Control.new()
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.draw.connect(func():
		var on: bool = main.target != null
		cross.draw_circle(Vector2.ZERO, 5.0 if on else 2.5, Color(0, 0, 0, 0.45), true, -1, true)
		cross.draw_circle(Vector2.ZERO, 3.6 if on else 1.7, AMBER if on else Color(1, 1, 1, 0.85), true, -1, true))
	root.add_child(cross)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.anchor_left = 0.5; v.anchor_right = 0.5; v.anchor_top = 1.0; v.anchor_bottom = 1.0
	v.offset_left = -450; v.offset_right = 450; v.offset_top = -190; v.offset_bottom = -78
	v.alignment = BoxContainer.ALIGNMENT_END
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)
	title = lab("", 23, INK, v)
	status = lab("", 16, Color(1.0, 0.55, 0.35), v)
	acts = lab("", 17, AMBER, v)
	for l in [title, status, acts]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar = HBoxContainer.new()
	bar.anchor_left = 0.5; bar.anchor_right = 0.5; bar.anchor_top = 1.0; bar.anchor_bottom = 1.0
	bar.offset_left = -640; bar.offset_right = 640; bar.offset_top = -62; bar.offset_bottom = -18
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 6)
	root.add_child(bar)
	for i in 9:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", style(Color(0.05, 0.06, 0.07, 0.62), 6, 9))
		var l := lab("%d  %s" % [i + 1, TOOLS[i]], 14, Color(0.72, 0.72, 0.70), p)
		bar.add_child(p)
		slots.append([p, l])
	log_box = VBoxContainer.new()
	log_box.anchor_top = 1.0; log_box.anchor_bottom = 1.0
	log_box.offset_left = 26; log_box.offset_right = 800; log_box.offset_top = -330; log_box.offset_bottom = -84
	log_box.alignment = BoxContainer.ALIGNMENT_END
	log_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(log_box)
	meter = lab("", 24, Color(0.55, 1.0, 0.75), root)
	meter.anchor_left = 1.0; meter.anchor_right = 1.0; meter.anchor_top = 1.0; meter.anchor_bottom = 1.0
	meter.offset_left = -560; meter.offset_right = -28; meter.offset_top = -190; meter.offset_bottom = -80
	meter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	health = ProgressBar.new()
	health.show_percentage = false
	health.anchor_top = 1.0; health.anchor_bottom = 1.0
	health.offset_left = 26; health.offset_right = 206; health.offset_top = -44; health.offset_bottom = -36
	health.add_theme_stylebox_override("background", style(Color(0, 0, 0, 0.5), 4, 0))
	health.add_theme_stylebox_override("fill", style(Color(0.80, 0.22, 0.16), 4, 0))
	health.visible = false
	root.add_child(health)
	fly_l = lab("", 22, INK, root)
	fly_l.anchor_left = 0.5; fly_l.anchor_right = 0.5
	fly_l.offset_left = -450; fly_l.offset_right = 450; fly_l.offset_top = 40
	fly_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fade_r = ColorRect.new()
	fade_r.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_r.color = Color(1, 1, 1, 0)
	root.add_child(fade_r)
	diag_p = PanelContainer.new()
	diag_p.offset_left = 26; diag_p.offset_top = 34
	diag_p.visible = false
	root.add_child(diag_p)
	diag = lab("", 15, INK, diag_p)
	card = PanelContainer.new()
	card.anchor_left = 1.0; card.anchor_right = 1.0; card.anchor_bottom = 1.0
	card.offset_left = -560; card.offset_right = -24; card.offset_top = 24; card.offset_bottom = -84
	card.visible = false
	root.add_child(card)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(sc)
	card_body = VBoxContainer.new()
	card_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_body.add_theme_constant_override("separation", 8)
	sc.add_child(card_body)

## Quota e velocita' durante il volo.
func flight(sim: LiftSim, pl: Player) -> void:
	var t := ""
	if sim.fly:
		t = "Quota %d m   %d km/h\nR: torna a terra e rimetti tutto a posto" % [sim.yc, sim.vc * 3.6] if pl.riding else "R: rimetti tutto a posto"
	if fly_l.text != t:
		fly_l.text = t

func fade() -> void:
	fade_r.color.a = 1.0
	create_tween().tween_property(fade_r, "color:a", 0.0, 1.1)

func set_tool(t: int) -> void:
	for i in 9:
		slots[i][0].add_theme_stylebox_override("panel", style(Color(0.36, 0.24, 0.05, 0.92) if i == t else Color(0.05, 0.06, 0.07, 0.62), 6, 9, AMBER if i == t else Color.TRANSPARENT))
		slots[i][1].add_theme_color_override("font_color", Color.WHITE if i == t else Color(0.72, 0.72, 0.70))

func say(t: String, col := INK) -> void:
	for c in log_box.get_children():
		if c.text == t and c.modulate.a > 0.6:
			return
	var l := lab(t, 17, col, log_box)
	if log_box.get_child_count() > 7:
		log_box.get_child(0).queue_free()
	var tw := l.create_tween()
	tw.tween_interval(6.5)
	tw.tween_property(l, "modulate:a", 0.0, 1.5)
	tw.tween_callback(l.queue_free)

static func state_text(p: Part) -> String:
	var a := []
	for k: Array in [["cut", "tagliato"], ["off", "scollegato"], ["broken", "guasto"], ["removed", "smontato"], ["bridge", "ponticellato con un filo"], ["oily", "unto d'olio"], ["dry", "senza olio"], ["loose", "svitato"], ["trip", "scattato"], ["held", "bloccata aperta"]]:
		if p.has(k[0]):
			a.append(k[1])
	var f: int = p.st.get("force", 0)
	if f == 1 and p.has("wedged"): a.append("contatto bloccato chiuso")
	if f == -1: a.append("contatto bloccato aperto")
	if p.st.get("crack", 0.0) > 0.0: a.append("inciso al %d%%" % int(p.st.crack * 100))
	if p.st.get("wear", 0.0) > 0.05: a.append("usura %d%%" % int(p.st.wear * 100))
	if p.kind == "breaker" and not p.st.get("on", true): a.append("aperto")
	if p.kind == "stop" and not p.base: a.append("premuto")
	if p.id == "JREC" and not p.base: a.append("ISPEZIONE")
	return ", ".join(a)

func show_target(p: Part, list: Array, key_hint: String) -> void:
	cross.queue_redraw()
	if p == null:
		title.text = ""
		status.text = ""
		acts.text = ""
		return
	title.text = p.name
	status.text = state_text(p)
	var s := []
	var keys := ["Clic sinistro", "Clic destro"]
	for i in mini(list.size(), 2):
		s.append("%s: %s" % [keys[i], list[i][1]] if list[i][0] != "none" else list[i][1])
	if key_hint != "":
		s.append(key_hint)
	acts.text = "     ".join(s)

# ------------------------------------------------------------------ scheda componente

func open_card(p: Part) -> void:
	card_part = p
	card.visible = true
	rebuild_card()

## Elenco delle fermate del cartello nelle scale.
func open_floors() -> void:
	card_part = null
	card.visible = true
	for c in card_body.get_children():
		c.queue_free()
	card_live = null
	lab("Vai al piano…", 25, AMBER, card_body)
	lab("Ti sposti subito davanti alle scale della fermata scelta.", 16, Color(0.80, 0.80, 0.78), card_body)
	var g := GridContainer.new()
	g.columns = 6
	card_body.add_child(g)
	var pl: Plant = main.sim.pl
	for i in pl.floors + 1:
		var b := Button.new()
		b.text = pl.names[i] if i < pl.floors else "Tetto"
		b.custom_minimum_size = Vector2(76, 40)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): main.go_to(i))
		g.add_child(b)
	var x := Button.new()
	x.text = "Chiudi  (F)"
	x.focus_mode = Control.FOCUS_NONE
	x.pressed.connect(func(): main.toggle_card())
	card_body.add_child(x)

func close_card() -> void:
	card.visible = false
	card_part = null

func rebuild_card() -> void:
	for c in card_body.get_children():
		c.queue_free()
	var p := card_part
	var sim: LiftSim = main.sim
	var t := lab(p.name, 25, AMBER, card_body)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var d := lab(p.desc, 16, Color(0.80, 0.80, 0.78), card_body)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_live = lab("", 16, Color(0.65, 1.0, 0.80), card_body)
	card_live.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	live_card()
	if not p.props.is_empty():
		_head("Regolazioni")
	for k in p.props:
		var q: Dictionary = p.props[k]
		var row := VBoxContainer.new()
		var l := lab("", 16, INK, row)
		var fmt := func(): l.text = "%s: %s %s" % [q.label, str(snappedf(q.val, q.step)), q.unit]
		fmt.call()
		var sl := HSlider.new()
		sl.min_value = q.min
		sl.max_value = q.max
		sl.step = q.step
		sl.value = q.val
		sl.custom_minimum_size.y = 26
		sl.focus_mode = Control.FOCUS_NONE
		sl.value_changed.connect(func(v: float):
			q.val = v
			fmt.call()
			sim.apply(p)
			main.world.refresh(p)
			main.set_tool(int(q.tool), true))
		row.add_child(sl)
		card_body.add_child(row)
	_head("Interventi")
	for tl in 9:
		var list: Array = main.actions_for(p, tl)
		for a: Array in list:
			if a[0] in ["none", "panel", "wheel_up", "wheel_dn", "door_open", "door_close", "climb_up", "climb_dn", "pit_dn", "pit_up"]:
				continue
			var b := Button.new()
			b.text = "%s   ·   %s" % [a[1], TOOLS[tl]]
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.focus_mode = Control.FOCUS_NONE
			b.pressed.connect(func():
				main.set_tool(tl, true)
				main.do_action(p, a[0])
				if card.visible and card_part == p:
					rebuild_card())
			card_body.add_child(b)
	if p.id == "BRD":
		_head("Ultimi guasti")
		lab("\n".join(sim.board.history) if not sim.board.history.is_empty() else "Nessuno", 15, INK, card_body)
	var x := Button.new()
	x.text = "Chiudi  (F)"
	x.focus_mode = Control.FOCUS_NONE
	x.pressed.connect(func(): main.toggle_card())
	card_body.add_child(x)

func _head(t: String) -> void:
	card_body.add_child(HSeparator.new())
	lab(t, 18, AMBER, card_body)

func live_card() -> void:
	if card_part == null or not is_instance_valid(card_live):
		return
	var p := card_part
	var sim: LiftSim = main.sim
	var s := []
	var stx := state_text(p)
	s.append("Stato: " + (stx if stx != "" else "integro"))
	if not p.els.is_empty():
		for i in mini(p.els.size(), 5):
			var e := p.els[i]
			s.append("%s → %s   %.1f V   %.2f A   %s" % [sim.net.node_names[sim.net.ea[e]].trim_suffix("~"), sim.net.node_names[sim.net.eb[e]].trim_suffix("~"), sim.net.el_volt(e), sim.net.cur(e), "chiuso" if sim.net.eon[e] else "aperto"])
	elif p.kind == "term":
		s.append("Tensione verso terra: %.1f V" % sim.net.volt(p.node))
	match p.kind:
		"motor": s.append("Avvolgimenti %d °C, corrente %.1f A, coppia %.0f Nm" % [sim.t_motor, sim.motor_i, sim.motor_torque])
		"brake": s.append("Tamburo %d °C, forza frenante %d N, %s" % [sim.t_brake, sim.brake_capacity(), "aperto" if sim.brake_open > 0.5 else "chiuso"])
		"gear": s.append("Olio %d °C" % sim.t_gear)
		"inverter": s.append("Uscita %.1f Hz, corrente %.1f A %s" % [sim.inv_f, sim.motor_i, sim.inv_fault])
		"board": s.append("Stato %s, posizione %.3f m, codice %s" % [Board.SNAME[sim.board.s], sim.board.est, sim.board.code if sim.board.code != "" else "nessuno"])
		"governor": s.append("Velocità cabina %.2f m/s, %s" % [absf(sim.vc), "SCATTATO" if sim.gov_trip else "armato"])
		"rope": s.append("Tiro per fune %.1f kN" % ((sim.jt / LiftSim.DT) / maxi(sim.ropes_ok(), 1) / 1000.0))
		"sheave": s.append("Slittamento funi %.2f m/s" % absf(sim.slip_v))
		"car": s.append("Danni %d%%, carico %d kg" % [sim.car_dmg * 100, sim.load_kg()])
		"ballast": s.append("Carico in cabina %d kg" % sim.load_kg())
	card_live.text = "\n".join(s)

func update(dt: float, pl: Player) -> void:
	(vign.material as ShaderMaterial).set_shader_parameter("k", clampf(pl.hurt_flash * 0.8 + (1.0 - pl.health / 100.0) * 0.55, 0.0, 1.0))
	health.visible = pl.health < 99.5
	health.value = pl.health
	if card.visible:
		live_card()
	var sim: LiftSim = main.sim
	if diag_p.visible:
		diag.text = "DIAGNOSTICA IMPIANTO\nCabina      %6.2f m   %+5.2f m/s   %+5.2f m/s²\nScheda      %s  %s\nInverter    %5.1f Hz  %s\nMotore      %5.1f A   %4d °C\nFreno       %s   %4d °C\nRiduttore   %4d °C   %s\nFuni        %d su %d   slittamento %.2f\nCatena      %.0f V\nCarico      %d kg\nParacadute  %s\nPorte       %d%%\nFPS %d" % [
			sim.yc, sim.vc, sim.ac, Board.SNAME[sim.board.s], sim.board.code, sim.inv_f, sim.inv_fault, sim.motor_i, sim.t_motor, "aperto" if sim.brake_open > 0.5 else "chiuso", sim.t_brake, sim.t_gear, "OK" if sim.gear_ok() else "ROTTO",
			sim.ropes_ok(), sim.pl.ropes, absf(sim.slip_v), sim.net.volt("K21"), sim.load_kg(), "INSERITO" if sim.sg_on else "libero", sim.dp * 100, Engine.get_frames_per_second()]
