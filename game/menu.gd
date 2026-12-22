class_name Menu
extends CanvasLayer

var main: Node
var root: Control
var page: Control
var help: Control
var note_l: Label

const HELP := [["W A S D", "Muoviti"], ["Mouse", "Guarda"], ["Maiusc", "Corri"], ["Ctrl", "Abbassati"], ["Spazio", "Salta; davanti a un gradino alto ti arrampichi"], ["Clic sinistro / E", "Azione principale con l'attrezzo in mano (tieni premuto per pulsanti e volantino)"], ["Clic destro / Q", "Seconda azione"],
	["1 – 9 / rotella", "Cambia attrezzo"], ["F", "Scheda del componente: misure, regolazioni, tutti gli interventi"], ["T", "Torcia"], ["Tab", "Diagnostica dell'impianto"], ["F5 / F9", "Salva / ricarica"], ["Esc", "Pausa"], ["R", "Durante il decollo: torna a terra e ripara tutto"], ["H", "Nascondi l'interfaccia"]]

func setup(m: Node) -> void:
	main = m
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = Hud.theme_()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

func _clear() -> void:
	if page:
		page.queue_free()
		page = null

func hide_all() -> void:
	_clear()
	if help:
		help.queue_free()
		help = null

func _label(p: Node, t: String, s: int, c := Hud.INK) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", s)
	l.add_theme_color_override("font_color", c)
	p.add_child(l)
	return l

func _button(p: Node, t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(360, 52)
	b.add_theme_font_size_override("font_size", 21)
	b.pressed.connect(func():
		main.sfx.flat("click", -10.0)
		f.call())
	p.add_child(b)
	return b

func _column(shade := 0.80) -> VBoxContainer:
	_clear()
	page = Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(page)
	var g := TextureRect.new()
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(0.03, 0.035, 0.04, shade + 0.14), Color(0.03, 0.035, 0.04, shade * 0.75), Color(0.03, 0.035, 0.04, 0.0)])
	gr.offsets = PackedFloat32Array([0.0, 0.32, 0.72])
	gt.gradient = gr
	g.texture = gt
	g.stretch_mode = TextureRect.STRETCH_SCALE
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_child(g)
	var v := VBoxContainer.new()
	v.anchor_bottom = 1.0
	v.offset_left = 110
	v.offset_right = 640
	v.offset_top = 90
	v.offset_bottom = -60
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	page.add_child(v)
	return v

func _gap(v: Node, h: int) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = h
	v.add_child(c)

func show_loading(t: String, f: float) -> void:
	var v := _column(1.0)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.035, 0.04)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_child(bg)
	page.move_child(bg, 0)
	_label(v, "SHIPLER", 54)
	_label(v, t + "…", 20, Color(0.7, 0.7, 0.68))
	var p := ProgressBar.new()
	p.max_value = 1.0
	p.value = f
	p.show_percentage = false
	p.custom_minimum_size = Vector2(420, 6)
	p.add_theme_stylebox_override("background", Hud.style(Color(1, 1, 1, 0.12), 3, 0))
	p.add_theme_stylebox_override("fill", Hud.style(Hud.AMBER, 3, 0))
	v.add_child(p)

func show_main() -> void:
	var v := _column()
	_label(v, "SHIPLER", 66)
	_label(v, "Due edifici vuoti, due ascensori, tutti i loro segreti.", 20, Color(0.78, 0.78, 0.75))
	_gap(v, 28)
	var last: String = main.last_save()
	if last != "":
		_button(v, "Continua · " + Plant.by_id(last).title, func(): main.start(last, true)).grab_focus()
	var n := _button(v, "Scegli il livello", show_levels)
	if last == "":
		n.grab_focus()
	_button(v, "Opzioni", func(): show_options(show_main))
	_button(v, "Comandi", toggle_help)
	_button(v, "Esci", func(): main.leave())
	note_l = _label(v, "", 16, Color(1.0, 0.55, 0.4))

func show_levels() -> void:
	var v := _column(0.9)
	_label(v, "Scegli il livello", 46)
	for id: String in main.SAVES:
		var p := Plant.by_id(id)
		_gap(v, 16)
		_label(v, p.title, 28, Hud.AMBER)
		_label(v, p.note, 17, Color(0.78, 0.78, 0.75))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		v.add_child(h)
		var b := _button(h, "Nuova partita", func(): main.start(id, false))
		b.custom_minimum_size.x = 215
		if id == main.level: b.grab_focus()
		if main.has_save(id):
			_button(h, "Continua", func(): main.start(id, true)).custom_minimum_size.x = 215
	_gap(v, 22)
	_button(v, "Indietro", show_main)
	note_l = _label(v, "", 16, Color(1.0, 0.55, 0.4))

func note(t: String) -> void:
	if is_instance_valid(note_l):
		note_l.text = t

func show_pause() -> void:
	var v := _column()
	_label(v, "Pausa", 54)
	_gap(v, 18)
	_button(v, "Riprendi", main.resume).grab_focus()
	_button(v, "Salva", func():
		note("Partita salvata" if main.save_game() else "In volo non si può salvare."))
	_button(v, "Ripristina tutto l'impianto", func():
		if main.sim.fly: main.land()
		else: main.repair_all()
		main.resume())
	_button(v, "Opzioni", func(): show_options(show_pause))
	_button(v, "Comandi", toggle_help)
	_button(v, "Torna al menu", main.to_menu)
	note_l = _label(v, "", 16, Hud.AMBER)

func show_dead(why: String) -> void:
	var v := _column(0.86)
	_label(v, "Infortunio grave", 54, Color(1.0, 0.42, 0.32))
	_label(v, why, 22)
	_gap(v, 18)
	_button(v, "Riprendi dall'ingresso", main.respawn).grab_focus()
	_button(v, "Torna al menu", main.to_menu)

func show_options(back: Callable) -> void:
	var v := _column(0.9)
	var s: Dictionary = main.set_
	_label(v, "Opzioni", 46)
	_gap(v, 6)
	_choice(v, "Qualità grafica", ["Bassa", "Media", "Alta", "Ultra"], int(s.quality), func(i): s.quality = i)
	_choice(v, "Luce indiretta e riflessi", ["Spenti", "Leggeri", "Completi"], int(s.gi), func(i): s.gi = i)
	var rs := [720, 900, 1080, 1200, 0]
	_choice(v, "Risoluzione 3D", ["720p", "900p", "1080p", "1200p", "Nativa"], maxi(rs.find(int(s.res)), 0), func(i): s.res = rs[i])
	_slider(v, "Campo visivo", 60, 100, 1, s.fov, func(x): return "%d°" % x, func(x): s.fov = x)
	_slider(v, "Sensibilità mouse", 0.2, 3.0, 0.05, s.sens, func(x): return "%.2f" % x, func(x): s.sens = x)
	_slider(v, "Volume", 0.0, 1.0, 0.05, s.vol, func(x): return "%d%%" % roundi(x * 100), func(x): s.vol = x)
	_choice(v, "Schermo", ["Finestra", "Schermo intero"], 1 if s.full else 0, func(i): s.full = i == 1)
	_choice(v, "VSync (sincronia verticale)", ["Disattivato", "Attivo"], 1 if s.vsync else 0, func(i): s.vsync = i == 1)
	_choice(v, "Contatore FPS", ["Nascosto", "Visibile"], 1 if s.fps else 0, func(i): s.fps = i == 1)
	_gap(v, 10)
	_button(v, "Indietro", back).grab_focus()

func _choice(v: Node, t: String, items: Array, cur: int, f: Callable) -> void:
	_label(v, t, 17, Color(0.78, 0.78, 0.75))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)
	var g := ButtonGroup.new()
	for i in items.size():
		var b := Button.new()
		b.text = items[i]
		b.toggle_mode = true
		b.button_group = g
		b.button_pressed = i == cur
		b.custom_minimum_size.x = 96
		b.pressed.connect(func():
			f.call(i)
			main.apply_settings())
		h.add_child(b)

func _slider(v: Node, t: String, a: float, b: float, st: float, cur: float, fmt: Callable, f: Callable) -> void:
	var l := _label(v, "%s: %s" % [t, fmt.call(cur)], 17, Color(0.78, 0.78, 0.75))
	var s := HSlider.new()
	s.min_value = a
	s.max_value = b
	s.step = st
	s.value = cur
	s.custom_minimum_size = Vector2(430, 24)
	s.value_changed.connect(func(x: float):
		l.text = "%s: %s" % [t, fmt.call(x)]
		f.call(x)
		main.apply_settings())
	v.add_child(s)

func toggle_help() -> void:
	if help:
		help.queue_free()
		help = null
		return
	help = PanelContainer.new()
	help.anchor_left = 1.0; help.anchor_right = 1.0; help.anchor_top = 0.5; help.anchor_bottom = 0.5
	help.offset_left = -860; help.offset_right = -60; help.offset_top = -330; help.offset_bottom = 330
	root.add_child(help)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	help.add_child(v)
	_label(v, "Comandi", 28, Hud.AMBER)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 6)
	v.add_child(g)
	for r: Array in HELP:
		_label(g, r[0], 17, Hud.AMBER)
		var l := _label(g, r[1], 17)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 520
	_label(v, "Prima di lavorare: apri l'interruttore generale (JH) o premi uno STOP.\nPer salire sul tetto: apri la botola in cabina, oppure la porta di piano con la chiave triangolare.", 16, Color(0.8, 0.8, 0.78)).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
