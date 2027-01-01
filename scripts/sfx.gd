class_name Sfx
extends Node
## Chiptune sounds, synthesised at start-up so the game ships no audio files.

const RATE := 11025

var muted := false
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _sounds := {}
var _music := AudioStreamPlayer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sounds = {
		"pickup": _seq([660, 880, 1320], 0.06, "square", 0.3),
		"power": _seq([440, 554, 660, 880, 1108], 0.06, "square", 0.3),
		"open": _seq([262, 330, 392, 523, 659, 784], 0.09, "tri", 0.6),
		"clear": _seq([523, 659, 784, 1047, 784, 1047], 0.1, "square", 0.3),
		"hurt": _seq([220, 160, 110, 80], 0.07, "noise", 0.6),
		"dead": _seq([330, 294, 247, 196, 147, 98], 0.16, "square", 0.35),
		"roar": _seq([95, 120, 88, 70, 55], 0.11, "growl", 0.7),
		"beat": _seq([62, 44], 0.07, "tri", 0.9),
		"start": _seq([196, 262, 392], 0.09, "square", 0.3),
	}
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	add_child(_music)
	_music.stream = _make_music()
	_music.volume_db = -9.0


func play(id: String, db := -4.0, pitch := 1.0) -> void:
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _sounds[id]
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


func music(on: bool) -> void:
	if on and not _music.playing:
		_music.play()
	elif not on:
		_music.stop()


func toggle_mute() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)


func _wave(shape: String, phase: float) -> float:
	var f := fposmod(phase, 1.0)
	match shape:
		"square": return 1.0 if f < 0.5 else -1.0
		"tri": return 4.0 * absf(f - 0.5) - 1.0
		"noise": return randf_range(-1, 1) * 0.7 + (0.3 if f < 0.5 else -0.3)
		"growl": return (f * 2.0 - 1.0) * randf_range(0.5, 1.0)
	return 0.0


func _seq(notes: Array, step: float, shape: String, vol: float) -> AudioStreamWAV:
	var n := int(step * RATE)
	var data := PackedByteArray()
	data.resize(n * notes.size() * 2)
	var phase := 0.0
	for i in n * notes.size():
		phase += float(notes[i / n]) / RATE
		var fade := 1.0 - float(i) / (n * notes.size())
		data.encode_s16(i * 2, int(_wave(shape, phase) * vol * fade * 32000))
	return _wav(data)


func _make_music() -> AudioStreamWAV:
	# A creeping minor bass line with a sparse, higher melody over it.
	var bass := [55, 55, 65.4, 55, 51.9, 51.9, 49, 51.9, 55, 55, 65.4, 73.4, 82.4, 77.8, 65.4, 51.9]
	var lead := [0, 220, 0, 261.6, 0, 207.7, 0, 0, 0, 220, 0, 329.6, 311.1, 0, 261.6, 0]
	var n := int(0.3 * RATE)
	var data := PackedByteArray()
	data.resize(n * bass.size() * 2)
	var pb := 0.0
	var pl := 0.0
	for i in n * bass.size():
		var s := i / n
		var env := 1.0 - float(i % n) / n
		pb += float(bass[s]) / RATE
		pl += float(lead[s]) / RATE
		var v := _wave("tri", pb) * 0.6 * env
		if lead[s] > 0:
			v += _wave("square", pl) * 0.09 * env
		data.encode_s16(i * 2, int(v * 30000))
	var wav := _wav(data)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = n * bass.size()
	return wav


func _wav(data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav
