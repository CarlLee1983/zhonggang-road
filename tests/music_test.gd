extends SceneTree

const Sound = preload("res://sound.gd")

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	await process_frame
	if await _test_music() != true:
		_expect(false, "music smoke test completed")
	print("Music: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _test_music() -> bool:
	var sound := Sound.new()
	root.add_child(sound)
	if not sound.has_method("set_scene"):
		_expect(false, "the sound node can select scene music")
		sound.queue_free()
		return true

	var music := sound.get_node("Music") as AudioStreamPlayer
	var signatures: Dictionary[int, bool] = {}
	var slowest_ms: int = 0
	for chapter in range(1, 9):
		var start_ms: int = Time.get_ticks_msec()
		sound.set_scene(chapter, "fight")
		slowest_ms = maxi(slowest_ms, Time.get_ticks_msec() - start_ms)
		var track := music.stream as AudioStreamWAV
		var data: PackedByteArray = track.data
		_expect(track.loop_mode == AudioStreamWAV.LOOP_FORWARD
			and track.loop_end * 2 == data.size(), "chapter %d loops its full track" % chapter)
		signatures[hash(data)] = true
	_expect(signatures.size() == 8, "all chapters have distinct fight music")

	var fight := music.stream
	sound.set_scene(8, "rest")
	var rest := music.stream as AudioStreamWAV
	_expect(rest.get_length() > fight.get_length()
		and rest.loop_mode == AudioStreamWAV.LOOP_FORWARD, "rest music slows and loops")
	sound.set_scene(8, "boss")
	var boss := music.stream as AudioStreamWAV
	_expect(boss != fight and boss != rest
		and boss.loop_mode == AudioStreamWAV.LOOP_FORWARD, "boss music has its own loop")

	sound.set_scene(8, "fight")
	_expect(music.stream == fight, "revisited music reuses its generated track")
	await create_timer(0.25).timeout
	var position: float = music.get_playback_position()
	sound.set_scene(8, "fight")
	_expect(music.playing and position > 0.0
		and music.get_playback_position() >= position, "the same scene keeps playing")
	sound.set_paused(true)
	await create_timer(0.12).timeout
	position = music.get_playback_position()
	await create_timer(0.12).timeout
	_expect(music.stream_paused and is_equal_approx(music.get_playback_position(), position),
		"pausing holds the playback position")
	sound.set_paused(false)
	await create_timer(0.25).timeout
	_expect(not music.stream_paused and music.get_playback_position() > position,
		"unpausing resumes playback")
	sound.set_paused(true)
	sound.set_scene(8, "rest")
	await create_timer(0.12).timeout
	_expect(music.stream_paused, "changing the scene while paused holds the new track")
	sound.set_paused(false)
	music.seek(rest.get_length() - 0.05)
	await create_timer(0.25).timeout
	_expect(music.playing and music.get_playback_position() < 1.0, "music wraps at the loop seam")

	var hit: AudioStreamPlayer = sound._players["hit"]
	sound.cue("hit")
	_expect(hit.playing, "original hit cue plays")
	var master: int = AudioServer.get_bus_index(&"Master")
	var master_mute: bool = AudioServer.is_bus_mute(master)
	sound.set_quiet(true)
	sound.cue("hit")
	_expect(music.volume_linear == 0.0 and not hit.playing
		and AudioServer.is_bus_mute(master) == master_mute, "quiet only silences game audio")
	sound.set_quiet(false)
	sound.cue("hit")
	_expect(music.volume_linear > 0.0 and hit.playing, "unmuting restores music and cues")

	sound.set_scene(8, "lost")
	_expect(not music.playing, "loss stops background music")
	sound.set_scene(8, "won")
	var finale := music.stream as AudioStreamWAV
	_expect(music.playing and finale.loop_mode == AudioStreamWAV.LOOP_DISABLED,
		"victory starts a one-shot finale")
	print("Slowest first fight track: %d ms" % slowest_ms)
	sound.queue_free()
	await create_timer(0.12).timeout
	return true


func _expect(condition: bool, description: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: " + description)
