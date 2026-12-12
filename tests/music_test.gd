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

	sound.set_scene(1, "boss")
	var market_music := music.stream as AudioStreamWAV
	var market_volume := music.volume_db
	await create_timer(0.25).timeout
	var market_position := music.get_playback_position()
	sound.set_market_mix(true, true, 0.0)
	var enraged_music := music.stream as AudioStreamWAV
	await create_timer(0.10).timeout
	_expect(enraged_music.data != market_music.data and enraged_music.get_length() == market_music.get_length()
		and music.get_playback_position() >= market_position - 0.04, "market rage changes arrangement at the current musical position")
	_expect(is_equal_approx(market_volume - music.volume_db, 5.0), "tornado warnings duck the market music by 5 dB")
	sound.set_market_mix(true, false, 0.2)
	_expect(is_equal_approx(market_volume - music.volume_db, 2.5), "the market soundtrack fades back after the tell")
	sound.set_market_mix(true, false, 0.2)
	_expect(is_equal_approx(market_volume, music.volume_db), "the market soundtrack restores full volume within 0.4 seconds")
	sound.set_scene(1, "rest")
	sound.set_scene(1, "boss")
	_expect(music.stream == market_music and is_equal_approx(music.volume_db, market_volume), "retrying the market clears rage music and ducking")

	sound.set_scene(1, "museum")
	var museum_music := music.stream as AudioStreamWAV
	_expect(museum_music != market_music and museum_music.data != market_music.data,
		"the museum plays its own battle arrangement")
	if sound.has_method("set_museum_mix"):
		await create_timer(0.25).timeout
		var museum_position := music.get_playback_position()
		sound.set_museum_mix(true, true, 0.0)
		var museum_rage := music.stream as AudioStreamWAV
		await create_timer(0.10).timeout
		_expect(museum_rage.data != museum_music.data and museum_rage.get_length() == museum_music.get_length()
			and music.get_playback_position() >= museum_position - 0.04,
			"museum rage preserves the musical position while changing the arrangement")
		_expect(is_equal_approx(market_volume - music.volume_db, 5.0), "meteor warning ducks the soundtrack")
		sound.set_scene(1, "lost")
		sound.set_scene(1, "rest")
		sound.set_scene(1, "museum")
		_expect(music.stream == museum_music and is_equal_approx(music.volume_db, market_volume),
			"museum retry resets the rage arrangement and ducking")
	else:
		_expect(false, "museum has a rage and warning mix")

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
