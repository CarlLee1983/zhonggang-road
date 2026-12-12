extends SceneTree

const Sound = preload("res://sound.gd")

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	await process_frame
	await _test_station_music()
	await _test_volume_controls()
	if await _test_music() != true:
		_expect(false, "music smoke test completed")
	print("Music: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _test_station_music() -> void:
	var sound := Sound.new()
	root.add_child(sound)
	sound.set_scene(1, "station")
	var music := sound.get_node("Music") as AudioStreamPlayer
	var station := music.stream as AudioStreamSynchronized
	_expect(station != null, "the station selects a synchronized score")
	if station == null:
		sound.queue_free()
		return
	var melody := station.get_sync_stream(0) as AudioStreamOggVorbis
	_expect(station.stream_count == 6 and melody.get_length() >= 60.0 and melody.get_length() <= 90.0,
		"the station score has six parts and lasts 60–90 seconds")
	for i in station.stream_count:
		var stem := station.get_sync_stream(i) as AudioStreamOggVorbis
		_expect(stem.loop and stem.get_length() == melody.get_length(),
			"station part %d shares the same loop" % i)
	await create_timer(0.25).timeout
	var playback := music.get_stream_playback()
	var position := music.get_playback_position()
	var quiet_bass := station.get_sync_stream_volume(1)
	sound.set_station_mix(true, 0, 1.0, 0.5)
	_expect(station.get_sync_stream_volume(1) > quiet_bass, "wave one adds bass")
	var busy_drums := station.get_sync_stream_volume(2)
	sound.set_station_mix(false, 1, 1.0, 0.5)
	_expect(station.get_sync_stream_volume(2) < busy_drums, "walking between waves softens drums")
	var quiet_guitar := station.get_sync_stream_volume(3)
	sound.set_station_mix(true, 1, 0.24, 0.5)
	_expect(station.get_sync_stream_volume(3) > quiet_guitar, "wave two adds guitar")
	var tense_pulse := station.get_sync_stream_volume(5)
	sound.set_station_mix(true, 2, 0.30, 0.5)
	_expect(station.get_sync_stream_volume(4) > -20.0
		and station.get_sync_stream_volume(5) == tense_pulse, "final wave adds reinforcement and low-health pulse persists")
	sound.set_station_mix(true, 2, 0.36, 0.5)
	_expect(station.get_sync_stream_volume(5) < tense_pulse, "healing releases the low-health pulse")
	_expect(music.get_stream_playback() == playback and music.get_playback_position() >= position,
		"wave and health changes retain the same musical transport")
	var full_volume := music.volume_db
	sound.cue("clear")
	_expect(is_equal_approx(full_volume - music.volume_db, 3.0), "clear cue ducks the station score")
	sound.set_quiet(true)
	await create_timer(0.25).timeout
	_expect(music.get_playback_position() > position, "station position advances while muted")
	sound.set_paused(true)
	await create_timer(0.20).timeout
	position = music.get_playback_position()
	await create_timer(0.20).timeout
	_expect(is_equal_approx(music.get_playback_position(), position), "pause freezes the shared station transport")
	sound.set_quiet(false)
	sound.set_paused(false)
	sound.set_scene(1, "lost")
	sound.cue("lost")
	var loss := sound.get_node("lost") as AudioStreamPlayer
	await create_timer(0.20).timeout
	_expect(not music.playing and loss.playing and absf(loss.stream.get_length() - 2.0) < 0.08,
		"defeat fades the score under a two-second stinger")
	sound.set_scene(1, "station", true)
	await create_timer(0.12).timeout
	_expect(music.get_stream_playback() != playback and absf(music.get_playback_position() - 4.14) < 0.3
		and station.get_sync_stream_volume(1) == quiet_bass and not loss.playing,
		"retry resets the station music and mix")
	music.seek(melody.get_length() - 0.05)
	await create_timer(0.25).timeout
	_expect(music.playing and music.get_playback_position() < 0.5, "the shared station transport wraps at the loop seam")
	sound.queue_free()


func _test_volume_controls() -> void:
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _press("pause_game")
	_expect(main.paused, "P opens the pause menu")
	for channel in 4:
		await _press("west")
		var bus := AudioServer.get_bus_index([&"Game", &"Music", &"Combat", &"Ambience"][channel])
		_expect(main.sound.get_volume(channel) == 90 and AudioServer.get_bus_volume_db(bus) < 0.0,
			"pause menu lowers its selected volume channel %d" % channel)
		await _press("south")
	await _press("mute")
	var game_bus := AudioServer.get_bus_index(&"Game")
	_expect(AudioServer.is_bus_mute(game_bus), "M silences game audio")
	await _press("mute")
	_expect(not AudioServer.is_bus_mute(game_bus) and main.sound.get_volume(0) == 90,
		"unmuting retains the adjusted master volume")
	await _press("pause_game")
	_expect(not main.paused, "P resumes playing")
	main.queue_free()
	await process_frame


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	await process_frame
	await physics_frame
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame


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

	var hit := sound.get_node("punch") as AudioStreamPlayer
	var kick := sound.get_node("kick") as AudioStreamPlayer
	for impact: AudioStreamPlayer in [hit, kick]:
		var variants := impact.stream as AudioStreamRandomizer
		_expect(variants.streams_count == 3
			and variants.playback_mode == AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS,
			"%s has three nonrepeating impact variations" % impact.name)
	sound.cue("punch")
	_expect(hit.playing, "the punch cue plays")
	var master: int = AudioServer.get_bus_index(&"Master")
	var master_mute: bool = AudioServer.is_bus_mute(master)
	sound.set_quiet(true)
	sound.cue("punch")
	var game_bus := AudioServer.get_bus_index(&"Game")
	_expect(AudioServer.is_bus_mute(game_bus) and not hit.playing
		and AudioServer.is_bus_mute(master) == master_mute, "quiet only silences game audio")
	sound.set_quiet(false)
	sound.cue("punch")
	_expect(not AudioServer.is_bus_mute(game_bus) and hit.playing, "unmuting restores music and cues")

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
