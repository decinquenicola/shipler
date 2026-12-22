class_name Sfx
extends Node3D
## Suoni posizionali; i cicli seguono la simulazione.

var pool: Array[AudioStreamPlayer3D] = []
var ui: AudioStreamPlayer
var loops := {}
var streams := {}
var next := 0

func _ready() -> void:
	for i in 24:
		var p := AudioStreamPlayer3D.new()
		p.max_distance = 40.0
		p.unit_size = 4.0
		p.attenuation_filter_cutoff_hz = 9000.0
		add_child(p)
		pool.append(p)
	ui = AudioStreamPlayer.new()
	add_child(ui)

func st(n: String) -> AudioStream:
	if not streams.has(n):
		streams[n] = load("res://assets/snd/%s.wav" % n)
	return streams[n]

func at(n: String, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	var p := pool[next]
	next = (next + 1) % pool.size()
	p.stream = st(n)
	p.global_position = pos
	p.volume_db = db
	p.pitch_scale = maxf(pitch * randf_range(0.97, 1.03), 0.05)
	p.play()

func flat(n: String, db := 0.0, pitch := 1.0) -> void:
	ui.stream = st(n)
	ui.volume_db = db
	ui.pitch_scale = pitch
	ui.play()

func loop(id: String, n: String, pos: Vector3, vol: float, pitch := 1.0, unit := 3.0) -> void:
	var p: AudioStreamPlayer3D = loops.get(id)
	if p == null:
		p = AudioStreamPlayer3D.new()
		p.stream = st(n)
		p.max_distance = 45.0
		p.unit_size = unit
		add_child(p)
		loops[id] = p
	p.global_position = pos
	p.volume_db = linear_to_db(clampf(vol, 0.0001, 1.5))
	p.pitch_scale = clampf(pitch, 0.05, 4.0)
	if vol > 0.004 and not p.playing:
		p.play(randf() * 2.0)
	elif vol <= 0.004 and p.playing:
		p.stop()

func silence() -> void:
	for k in loops:
		loops[k].stop()
