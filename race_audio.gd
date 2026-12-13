extends Node

const Race = preload("res://race.gd")
const SAMPLE_RATE := 16000
const ENGINE_BASE_HZ := 50.0
const GEARS := [0.26, 0.48, 0.70, 0.91, 1.12, 1.45]
const DOWNSHIFT_MARGIN := 0.06
# Each voice specifies onset, duration, starting and ending frequency, tone and noise levels.
const CUES := {
	"tick": [[0.0, 0.13, 520.0, 495.0, 0.19, 0.0]],
	"go": [[0.0, 0.32, 523.0, 523.0, 0.145, 0.0],
		[0.065, 0.32, 784.0, 784.0, 0.145, 0.0], [0.13, 0.32, 1047.0, 1047.0, 0.145, 0.0]],
	"charge": [[0.0, 0.22, 466.0, 466.0, 0.12, 0.0], [0.07, 0.22, 622.0, 622.0, 0.12, 0.0]],
	"turbo": [[0.0, 0.55, 510.0, 1800.0, 0.0, 0.23], [0.0, 0.37, 180.0, 580.0, 0.12, 0.0]],
	"tea": [[0.0, 0.23, 699.0, 699.0, 0.105, 0.0],
		[0.065, 0.23, 932.0, 932.0, 0.105, 0.0], [0.13, 0.23, 1397.0, 1397.0, 0.105, 0.0]],
	"bump": [[0.0, 0.19, 730.0, 170.0, 0.0, 0.28], [0.0, 0.17, 105.0, 43.0, 0.185, 0.0]],
	"pass": [[0.0, 0.27, 1550.0, 430.0, 0.0, 0.19], [0.0, 0.22, 265.0, 136.0, 0.07, 0.0]],
	"lap": [[0.0, 0.3, 440.0, 440.0, 0.13, 0.0],
		[0.095, 0.3, 587.0, 587.0, 0.13, 0.0], [0.19, 0.3, 740.0, 740.0, 0.13, 0.0]],
	"win": [[0.0, 0.44, 523.0, 523.0, 0.15, 0.0], [0.105, 0.44, 659.0, 659.0, 0.15, 0.0],
		[0.21, 0.44, 784.0, 784.0, 0.15, 0.0], [0.315, 0.44, 1047.0, 1047.0, 0.15, 0.0]],
	"finish": [[0.0, 0.42, 523.0, 523.0, 0.13, 0.0], [0.12, 0.42, 392.0, 392.0, 0.13, 0.0]],
}

var _engine: AudioStreamPlayer
var _tire: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _gear := 0
var _cues: Dictionary[String, AudioStreamPlayer] = {}
var _paused := false
var _result_played := false


func _ready() -> void:
	_engine = _make_player("Engine", _make_engine(), &"Ambience")
	_tire = _make_player("Tire", _make_noise(0.42, 0.12, 41), &"Ambience")
	_wind = _make_player("Wind", _make_noise(0.11, 0.026, 19), &"Ambience")
	for cue: String in CUES:
		_cues[cue] = _make_player(cue, _make_cue(CUES[cue]), &"Combat")


func update(race: Race, paused: bool) -> void:
	_set_paused(paused)
	if paused:
		return
	_play_events(race)
	if race.mode != "race":
		_stop_road()
		return
	var pace := clampf(float(race.p.get("v", 0.0)) / Race.V, 0.0, 1.4)
	var sliding := bool(race.p.get("drift", false))
	var boost := float(race.p.get("turbo", 0.0)) > 0.0
	_drive(pace)
	_tire.pitch_scale = 0.95 + pace * 0.65
	_tire.volume_db = linear_to_db(maxf(0.0001, 0.19 * minf(pace * 3.0, 1.0) if sliding else 0.0))
	_wind.pitch_scale = 0.58 + pace * 0.72 + (0.28 if boost else 0.0)
	_wind.volume_db = linear_to_db(maxf(0.0001, 0.095 * pace * pace + (0.08 if boost else 0.0)))
	if not _tire.playing:
		_tire.play()
	if not _wind.playing:
		_wind.play()


func stop() -> void:
	_stop_road()
	for player: AudioStreamPlayer in _cues.values():
		player.stop()
	_set_paused(false)
	_result_played = false


func _set_paused(paused: bool) -> void:
	if _paused == paused:
		return
	_paused = paused
	_engine.stream_paused = paused
	_tire.stream_paused = paused
	_wind.stream_paused = paused
	for player: AudioStreamPlayer in _cues.values():
		player.stream_paused = paused


func _play_events(race: Race) -> void:
	if race.mode == "ready":
		_result_played = false
		return
	if race.mode == "finish":
		if _result_played:
			return
		for result in ["win", "finish"]:
			if race.events.has(result):
				_cues["lap"].stop()
				_cues[result].play()
				_result_played = true
				break
		return
	_result_played = false
	for event in race.events:
		var player: AudioStreamPlayer = _cues.get(event)
		if player != null:
			player.play()


func _stop_road() -> void:
	_engine.stop()
	_tire.stop()
	_wind.stop()
	_gear = 0


func _drive(pace: float) -> void:
	while _gear < GEARS.size() - 1 and pace >= GEARS[_gear]:
		_gear += 1
	while _gear > 0 and pace < GEARS[_gear - 1] - DOWNSHIFT_MARGIN:
		_gear -= 1
	var start: float = GEARS[_gear - 1] - DOWNSHIFT_MARGIN if _gear > 0 else 0.0
	var rev := clampf(inverse_lerp(start, GEARS[_gear], pace), 0.0, 1.0)
	var frequency := ENGINE_BASE_HZ + rev * (54.0 if _gear > 0 else 85.0) + _gear * 7.0
	_engine.pitch_scale = frequency / ENGINE_BASE_HZ
	_engine.volume_db = lerpf(-27.0, -18.0, minf(pace * 3.0, 1.0))
	if not _engine.playing:
		_engine.play()


func _make_player(track_name: String, track: AudioStreamWAV, bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = track_name
	player.bus = bus
	player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	player.stream = track
	add_child(player)
	return player


func _make_engine() -> AudioStreamWAV:
	# Four cycles of the fundamental and two of the exhaust form a seamless loop.
	var frames := roundi(SAMPLE_RATE * 4.0 / ENGINE_BASE_HZ)
	var samples := PackedByteArray()
	samples.resize(frames * 2)
	for frame in frames:
		var phase := TAU * ENGINE_BASE_HZ * frame / SAMPLE_RATE
		var sample := 0.43 * sin(phase) + 0.28 * sin(phase * 2.0)
		sample += 0.13 * sin(phase * 3.0) + 0.06 * sin(phase * 5.0) + 0.10 * sin(phase * 0.5)
		samples.encode_s16(frame * 2, roundi(32767.0 * sample))
	return _wave(samples, frames)


func _make_noise(fast_rate: float, slow_rate: float, seed_value: int) -> AudioStreamWAV:
	var frames := SAMPLE_RATE
	var blend_frames := roundi(SAMPLE_RATE * 0.05)
	var noise := PackedFloat32Array()
	noise.resize(frames + blend_frames)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var fast := 0.0
	var slow := 0.0
	for frame in noise.size():
		var white := rng.randf_range(-1.0, 1.0)
		fast = lerpf(fast, white, fast_rate)
		slow = lerpf(slow, white, slow_rate)
		noise[frame] = (fast - slow) * 1.8

	var samples := PackedByteArray()
	samples.resize(frames * 2)
	for frame in frames:
		var sample := noise[frame]
		if frame < blend_frames:
			sample = lerpf(noise[frames + frame], sample, float(frame) / blend_frames)
		samples.encode_s16(frame * 2, roundi(32767.0 * clampf(sample, -1.0, 1.0)))
	return _wave(samples, frames)


func _make_cue(voices: Array) -> AudioStreamWAV:
	var mix := PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 172
	for voice: Array in voices:
		var offset := roundi(voice[0] * SAMPLE_RATE)
		var length := roundi(voice[1] * SAMPLE_RATE)
		if offset + length > mix.size():
			mix.resize(offset + length)
		var phase := 0.0
		var smoothed := 0.0
		var tone_level: float = voice[4]
		var noise_level: float = voice[5]
		for frame in length:
			var progress := float(frame) / length
			var frequency := lerpf(voice[2], voice[3], progress)
			phase += frequency / SAMPLE_RATE
			var tone := (4.0 * absf(fposmod(phase, 1.0) - 0.5) - 1.0) * tone_level
			var noise := 0.0
			if noise_level > 0.0:
				var white := rng.randf_range(-1.0, 1.0)
				smoothed = lerpf(smoothed, white, minf(1.0, TAU * frequency / SAMPLE_RATE))
				noise = smoothed * noise_level * 1.8
			var attack := minf(frame / (0.012 * SAMPLE_RATE), 1.0)
			var fade := 1.0 - progress
			mix[offset + frame] += (tone + noise) * attack * fade * fade

	var samples := PackedByteArray()
	samples.resize(mix.size() * 2)
	for frame in mix.size():
		samples.encode_s16(frame * 2, roundi(32767.0 * clampf(mix[frame], -1.0, 1.0)))
	return _wave(samples)


func _wave(samples: PackedByteArray, loop_frames: int = 0) -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = SAMPLE_RATE
	wave.data = samples
	if loop_frames > 0:
		wave.loop_end = loop_frames
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return wave
