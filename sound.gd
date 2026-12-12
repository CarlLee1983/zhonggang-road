extends Node

const SAMPLE_RATE: int = 22050
const MUSIC_RATE: int = 12000
const EFFECT_VOLUME_DB: float = -22.0
const MUSIC_VOLUME_DB: float = -24.0

# Each phrase has four bars of eighth notes. Pitches are semitones above the
# tonic and -1 leaves a rest. Bass entries set the root of each bar.
const CHAPTERS: Array[Dictionary] = [
	{"tonic": 67, "bpm": 116, "bass": [0, 5, 9, 7], "lead": [
		0, 2, 4, -1, 7, 4, 2, -1, 0, -1, 4, 7, 9, 7, 4, -1,
		9, 7, 4, -1, 2, 4, 7, -1, 2, -1, 7, 4, 2, 0, -1, -1]},
	{"tonic": 62, "bpm": 120, "bass": [0, 9, 5, 7], "lead": [
		7, -1, 9, 7, 14, -1, 12, -1, 9, 7, -1, 4, 7, -1, 9, -1,
		12, 9, -1, 7, 4, 2, 4, -1, 2, 7, -1, 11, 9, -1, 7, -1]},
	{"tonic": 65, "bpm": 124, "bass": [0, 5, 0, 7], "lead": [
		12, 11, 7, 4, -1, 4, -1, 7, 9, -1, 12, 9, 7, -1, 4, -1,
		0, -1, 4, 7, 11, 12, -1, 16, 14, 12, 11, -1, 7, 2, -1, -1]},
	{"tonic": 64, "bpm": 128, "bass": [0, 2, 5, 7], "lead": [
		4, 4, -1, 2, 0, 2, 4, 7, 2, 2, -1, 5, 9, -1, 5, 2,
		5, -1, 9, 12, -1, 9, 5, 4, 2, 7, 11, -1, 9, 7, 2, -1]},
	{"tonic": 60, "bpm": 112, "bass": [0, 4, 5, 7], "lead": [
		0, -1, 7, -1, 2, -1, 9, -1, 4, 7, 11, -1, 14, 11, 7, -1,
		9, -1, 5, -1, 12, 9, 7, -1, 2, 7, 9, -1, 11, 7, -1, -1]},
	{"tonic": 69, "bpm": 118, "bass": [0, 5, 2, 7], "lead": [
		4, 7, -1, 4, 2, -1, 0, -1, 5, 9, 12, -1, 9, 7, 5, -1,
		2, 5, 9, -1, 12, 9, 14, -1, 11, -1, 7, 2, 7, 11, -1, -1]},
	{"tonic": 58, "bpm": 122, "bass": [0, 9, 2, 7], "lead": [
		12, -1, 7, 12, 16, -1, 14, 9, 12, 9, -1, 4, 7, 9, 12, -1,
		14, -1, 9, 5, 2, -1, 5, 9, 11, 14, 19, -1, 17, 14, 11, -1]},
	{"tonic": 67, "bpm": 126, "bass": [0, 4, 5, 7], "lead": [
		0, 7, 12, -1, 16, 14, 12, 7, 4, 11, 16, -1, 19, 16, 11, -1,
		5, 9, 12, -1, 17, -1, 16, 12, 11, 14, 19, -1, 14, 11, 7, -1]},
]
const BOSS_LEAD: Array[int] = [
	0, 0, -1, 3, 0, -1, 6, 5, 0, 0, 7, -1, 10, 7, 6, -1,
	3, 3, -1, 5, 3, -1, 8, 5, 7, -1, 10, 7, 6, 3, 1, -1,
]
const MUSEUM_LEAD: Array[int] = [
	0, -1, 0, 1, 7, -1, 5, 1, 0, -1, 12, 10, 7, 5, 1, -1,
	0, 0, -1, 3, 6, 5, 3, -1, 1, -1, 7, 6, 3, 1, 0, -1,
]
const FINALE_LEAD: Array[int] = [0, 2, 4, 7, 12, -1, 9, 7, 9, 12, 16, 12, 12, -1, -1, -1]

@onready var _music := AudioStreamPlayer.new()

var _players: Dictionary[String, AudioStreamPlayer] = {}
var _tracks: Dictionary[String, AudioStreamWAV] = {}
var _scene_key: String = ""
var _quiet: bool = false
var _paused: bool = false
var _boss_enraged := false
var _boss_duck_db := 0.0


func _ready() -> void:
	_music.name = "Music"
	_music.bus = &"Master"
	add_child(_music)
	_apply_music_volume()

	# Each note specifies the starting pitch, ending pitch, and duration in seconds.
	_register("hit", [Vector3(310, 115, 0.085)])
	_register("hurt", [Vector3(185, 65, 0.21)])
	_register("station_whoosh", [Vector3(135, 405, 0.13)])
	_register("station_dodge", [Vector3(697, 982, 0.10)])
	_register("street_rear", [Vector3(445, 745, 0.12), Vector3(445, 910, 0.17)])
	_register("street_pulse", [Vector3(165, 66, 0.28)])
	_register("station_defeat", [Vector3(440, 104, 0.10), Vector3(200, 78, 0.15)])
	_register("jump", [Vector3(260, 680, 0.13)])
	_register("clear", [Vector3(523, 523, 0.09), Vector3(784, 784, 0.18)])
	_register("lost", [Vector3(330, 330, 0.12), Vector3(262, 262, 0.12), Vector3(165, 145, 0.26)])
	_register("rest", [Vector3(587, 587, 0.1), Vector3(880, 880, 0.24)])
	_register("paid", [Vector3(880, 880, 0.08), Vector3(1319, 1319, 0.17)])
	_register("declined", [Vector3(196, 135, 0.13)])
	_register("market_roundhouse", [Vector3(295, 420, 0.10), Vector3(330, 540, 0.17)])
	_register("market_tornado", [Vector3(123, 180, 0.26), Vector3(210, 311, 0.22), Vector3(262, 524, 0.43)])
	_register("market_enrage", [Vector3(101, 68, 0.19), Vector3(131, 392, 0.35)])
	_register("market_dodge", [Vector3(490, 850, 0.08)])
	_register("museum_enrage", [Vector3(72, 52, 0.22), Vector3(97, 220, 0.38)])
	_register("museum_stomp", [Vector3(86, 42, 0.18), Vector3(131, 52, 0.12)])
	_register("museum_impact", [Vector3(197, 61, 0.12), Vector3(125, 46, 0.18)])
	_register("museum_meteors", [Vector3(198, 306, 0.19), Vector3(245, 510, 0.24), Vector3(430, 540, 0.26)])
	_register("boss", [Vector3(147, 147, 0.18), Vector3(110, 73, 0.4)])
	_register("won", [Vector3(523, 523, 0.10), Vector3(659, 659, 0.10), Vector3(784, 784, 0.10), Vector3(1047, 1047, 0.24)])


func cue(id: String) -> void:
	var player: AudioStreamPlayer = _players.get(id)
	if player != null and not _quiet:
		player.play()


func set_scene(chapter: int, mode: String) -> void:
	if chapter < 1 or chapter > CHAPTERS.size() or mode not in ["fight", "rest", "boss", "museum", "won", "lost"]:
		return
	var key: String = "%d/%s" % [chapter, mode] if mode in ["fight", "rest", "boss", "museum"] else mode
	if key == _scene_key:
		return
	_scene_key = key
	_boss_enraged = false
	_boss_duck_db = 0.0
	_apply_music_volume()
	_music.stop()
	if mode == "lost":
		_music.stream = null
		return
	if not _tracks.has(key):
		_tracks[key] = _make_track(chapter, mode)
	_music.stream = _tracks[key]
	_music.play()
	_music.stream_paused = _paused


# The alternate arrangement uses the same tempo and loop length, preserving the phrase during the switch.
func set_market_mix(enraged: bool, ultimate_warning: bool, dt: float) -> void:
	_set_boss_mix("1/boss", "market_enraged", enraged, ultimate_warning, dt)


func set_museum_mix(enraged: bool, ultimate_warning: bool, dt: float) -> void:
	_set_boss_mix("1/museum", "museum_enraged", enraged, ultimate_warning, dt)


func _set_boss_mix(scene: String, rage_track: String, enraged: bool, ultimate_warning: bool, dt: float) -> void:
	if _scene_key != scene:
		return
	if enraged != _boss_enraged:
		_boss_enraged = enraged
		var position := _music.get_playback_position()
		if not _tracks.has(rage_track):
			_tracks[rage_track] = _make_track(1, rage_track)
		_music.stream = _tracks[rage_track if enraged else _scene_key]
		_music.play(position)
		_music.stream_paused = _paused
	_boss_duck_db = -5.0 if ultimate_warning else move_toward(_boss_duck_db, 0.0, dt * 12.5)
	_apply_music_volume()


func set_quiet(quiet: bool) -> void:
	_quiet = quiet
	_apply_music_volume()
	if _quiet:
		for player: AudioStreamPlayer in _players.values():
			player.stop()


func set_paused(paused: bool) -> void:
	_paused = paused
	_music.stream_paused = paused


func _apply_music_volume() -> void:
	_music.volume_linear = 0.0 if _quiet else db_to_linear(MUSIC_VOLUME_DB + _boss_duck_db)


func _make_track(chapter: int, mode: String) -> AudioStreamWAV:
	var score: Dictionary = CHAPTERS[chapter - 1]
	var lead: Array = score["lead"]
	var bass: Array = score["bass"]
	var tonic: int = score["tonic"]
	var bpm: int = score["bpm"]
	match mode:
		"rest":
			bpm = 84
		"boss", "market_enraged":
			lead = BOSS_LEAD
			bass = [0, 0, 3, 7]
			tonic -= 12
			bpm += 20
		"museum", "museum_enraged":
			lead = MUSEUM_LEAD
			bass = [0, 1, 3, 1]
			tonic -= 18
			bpm = 132
		"won":
			lead = FINALE_LEAD
			bass = [0, 0]
			tonic = 67
			bpm = 144

	var samples := PackedByteArray()
	var frames: int = roundi(MUSIC_RATE * 30.0 / bpm)
	var beat_samples: Dictionary[Vector3i, PackedByteArray] = {}
	for step in range(lead.size()):
		var melody: int = tonic + int(lead[step]) if lead[step] >= 0 else -1
		@warning_ignore("integer_division")
		var low: int = tonic - 24 + int(bass[step / 8])
		match mode:
			"rest":
				if step % 4 != 0:
					low = -1
			"boss", "market_enraged":
				low += 12 if step % 4 != 2 else 18
			_:
				if step % 4 == 2:
					low += 7
		var drum := 0
		if mode == "market_enraged":
			drum = 2 if step % 4 == 2 else 1 if step % 4 == 0 else 3
			if melody >= 0 and step % 4 == 3:
				melody += 12
		if mode in ["museum", "museum_enraged"]:
			drum = 1 if step % 4 == 0 else 0
			if mode == "museum_enraged":
				drum = 2 if step % 4 == 2 else 1 if step % 4 == 0 else 3
				if melody >= 0 and step % 4 == 3:
					melody += 12
		var beat := Vector3i(melody, low, drum)
		if not beat_samples.has(beat):
			beat_samples[beat] = _render_beat(beat, frames, mode)
		samples.append_array(beat_samples[beat])
	return _wave(samples, MUSIC_RATE, mode != "won")


func _render_beat(notes: Vector3i, frames: int, mode: String) -> PackedByteArray:
	var samples := PackedByteArray()
	samples.resize(frames * 2)
	var lead_delta: float = _pitch(notes.x) / MUSIC_RATE if notes.x >= 0 else 0.0
	var bass_delta: float = _pitch(notes.y) / MUSIC_RATE if notes.y >= 0 else 0.0
	var lead_gain: float = 0.33
	var bass_gain: float = 0.28
	var pulse_mix: float = 0.4
	if mode == "rest":
		lead_gain = 0.26
		bass_gain = 0.2
		pulse_mix = 0.12
	elif mode == "boss":
		lead_gain = 0.30
		bass_gain = 0.36
		pulse_mix = 0.58
	elif mode in ["market_enraged", "museum_enraged"]:
		lead_gain = 0.29
		bass_gain = 0.40
		pulse_mix = 0.74

	for frame in range(frames):
		var lead: float = sin(TAU * lead_delta * frame)
		lead = lead_gain * lerpf(lead, signf(lead), pulse_mix)
		var bass: float = bass_gain * (1.0 - 4.0 * absf(0.5 - fposmod(bass_delta * frame + 0.25, 1.0)))
		var envelope: float = minf(1.0, minf(frame / 72.0, (frames - 1 - frame) / 500.0))
		var drum := 0.0
		if notes.z != 0:
			var age := float(frame) / MUSIC_RATE
			match notes.z:
				1: drum = 0.22 * sin(TAU * (79.0 * age + 1.6 * (1.0 - exp(-44.0 * age)))) * exp(-31.0 * age)
				2: drum = 0.14 * sin(frame * frame * 0.278) * exp(-37.0 * age)
				3: drum = 0.07 * sin(frame * frame * 0.319) * exp(-115.0 * age)
		samples.encode_s16(frame * 2, roundi((lead + bass + drum) * envelope * 32767.0))
	return samples


func _pitch(note: int) -> float:
	return 440.0 * pow(2.0, (note - 69) / 12.0)


func _register(id: String, notes: Array[Vector3]) -> void:
	var samples := PackedByteArray()
	for note in notes:
		var frame_count: int = roundi(note.z * SAMPLE_RATE)
		var offset: int = samples.size()
		samples.resize(offset + frame_count * 2)
		var phase: float = 0.0
		for frame in range(frame_count):
			var progress: float = float(frame) / float(frame_count - 1)
			phase += TAU * lerpf(note.x, note.y, progress) / SAMPLE_RATE
			var attack: float = minf(float(frame) / (0.004 * SAMPLE_RATE), 1.0)
			var fade: float = 1.0 - progress
			var sine: float = sin(phase)
			var pulse: float = 0.62 * signf(sine) + 0.38 * sine
			samples.encode_s16(offset + frame * 2, roundi(32767.0 * pulse * attack * fade * fade))

	var player := AudioStreamPlayer.new()
	player.bus = &"Master"
	player.stream = _wave(samples, SAMPLE_RATE, false)
	player.volume_db = EFFECT_VOLUME_DB
	player.max_polyphony = 2
	add_child(player)
	_players[id] = player


func _wave(samples: PackedByteArray, sample_rate: int, looping: bool) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.data = samples
	if looping:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		@warning_ignore("integer_division")
		stream.loop_end = samples.size() / 2
	return stream
