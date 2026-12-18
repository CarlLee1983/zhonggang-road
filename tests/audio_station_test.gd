extends SceneTree

const Combat = preload("res://combat.gd")
const Main = preload("res://main.gd")
const TestGame = preload("res://tests/test_game.gd")
const FRAME := 1.0 / 60.0
const Sound = preload("res://sound.gd")
var failures := 0


func _initialize() -> void:
	await process_frame
	var main := Main.new()
	TestGame.mount(root, main, true)
	var sound := main.sound
	var street := sound.get_node("Music") as AudioStreamPlayer
	var ambience := sound.get_node("Ambience") as AudioStreamPlayer
	for side in ["left", "right"]:
		var id := "station_enter_" + str(side)
		sound.cue(id)
		var entry := sound.get_node_or_null(id) as AudioStreamPlayer
		_expect(entry != null and entry.playing and entry.bus == &"Combat", id)
		if entry != null:
			var clip := entry.stream as AudioStreamWAV
			var data := clip.data
			var left := 0
			var right := 0
			for offset in range(0, data.size() - 3, 4):
				left += absi(data.decode_s16(offset))
				right += absi(data.decode_s16(offset + 2))
			_expect(clip.stereo and (left > 2 * right if side == "left" else right > 2 * left), id + " channel")
	_expect(street.volume_db < Sound.CITY_VOLUME_DB, "arrival steps lower the music")
	sound.set_scene(1, "station", true)
	var walk_db := street.volume_db
	_expect(ambience.playing and ambience.stream.resource_path.ends_with("station_ambience.ogg"), "station ambience")
	sound.set_street_mix(true, 10, 1.0, 0.5, true, 12)
	_expect(street.volume_db == walk_db, "elite keeps street score")
	sound.set_street_mix(true, 11, 1.0, 0.5, false, 12)
	var finale := sound.get_node_or_null("station_finale") as AudioStreamPlayer
	_expect(finale != null and finale.playing and finale.bus == &"Music" and street.volume_db < walk_db - 30.0,
		"wave twelve introduces a dedicated score")
	if finale != null:
		var transport := finale.get_stream_playback()
		sound.set_street_mix(true, 11, 0.2, 0.5, false, 12)
		_expect(finale.get_stream_playback() == transport, "no restart on health changes")
		sound.set_street_mix(false, 12, 0.5, 0.05, false, 12)
		_expect(finale.playing and street.volume_db < walk_db, "gradual return after clear")
		sound.set_street_mix(false, 12, 0.5, 0.5, false, 12)
		_expect(not finale.playing and street.volume_db == walk_db, "walk mix restored")
		sound.set_street_mix(true, 11, 1.0, 0.5, false, 12)
		sound.set_scene(1, "station", true)
		_expect(not finale.playing and street.volume_db == walk_db, "retry restores the walk mix")
		sound.set_street_mix(true, 11, 1.0, 0.5, false, 12)
		sound.set_scene(1, "plaza")
		sound.set_street_mix(true, 11, 1.0, 0.5, false, 12)
		_expect(not finale.playing, "other streets never inherit the finale")
	sound.set_scene(1, "title", true)
	await create_timer(0.55).timeout
	main.show_title()
	_expect(_test_steps(main), "complete station movement simulation")
	for material: String in ["crate", "parcel", "cart"]:
		_expect(_test_collision(main, material), material + " simulation")
	_expect(_test_announcement(main), "complete PA simulation")
	for stop: String in ["plaza", "night_market", "museum_plaza"]:
		sound.set_scene(1, stop, true)
		var score := street.stream as AudioStreamSynchronized
		sound.set_street_mix(false, 11, 1.0, 1.0, false, 12)
		_expect(score.get_sync_stream_volume(Sound.SCORE_PULSE) < -40, stop + " quiet before guardian")
		sound.set_street_mix(true, 11, 1.0, 1.0, false, 12)
		_expect(score.get_sync_stream_volume(Sound.SCORE_PULSE) > -15, stop + " guardian rhythm")
		sound.set_street_mix(false, 12, 1.0, 1.0, false, 12)
		_expect(score.get_sync_stream_volume(Sound.SCORE_PULSE) < -40, stop + " cleared")
	main.queue_free()
	await process_frame
	OS.delay_msec(120)
	await process_frame
	print("Station audio: %d failures" % failures)
	quit(int(failures > 0))


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _playing(sound: Sound, clip: String, bus := &"Combat") -> bool:
	for player: AudioStreamPlayer in sound.get_children():
		if player.playing and player.bus == bus and player.stream.resource_path.ends_with("/station_foley/" + clip + ".wav"):
			return true
	return false


func _walk(main: Main, action: String, frames: int) -> void:
	Input.action_press(action)
	for frame in frames:
		main._physics_process(FRAME)
	Input.action_release(action)


func _test_steps(main: Main) -> bool:
	var sound := main.sound
	main.menu.page = ""
	main._physics_process(FRAME)
	_walk(main, "west", 20)
	_expect(not _playing(sound, "tile_1"), "walking against the station boundary is silent")
	_walk(main, "east", 12)
	_expect(not _playing(sound, "tile_1"), "no early step before half a stride")
	_walk(main, "east", 4)
	_expect(main.game.hero.pos.x > 385.0, "the hero has moved a half stride")
	_expect(_playing(sound, "tile_1"), "first footfall on the old station square")
	_walk(main, "east", 16)
	_expect(_playing(sound, "tile_2"), "alternate footfall on the next half stride")
	sound.set_scene(1, "station", true)
	_expect(not _playing(sound, "tile_1") and not _playing(sound, "tile_2"), "retry stops steps")
	for frame in 36:
		main._physics_process(FRAME)
	_expect(not _playing(sound, "tile_1") and not _playing(sound, "tile_2"), "standing still")
	for place in [[4200, 4, "asphalt_1"], [8400, 8, "tunnel_2"], [8000, 8, "asphalt_1"]]:
		main.game.hero.pos.x = place[0]
		main.game.station.cleared = place[1]
		_walk(main, "west", 15)
		_expect(_playing(sound, place[2]), "ground follows position even after clearing wave %d" % place[1])
		sound.set_scene(1, "station", true)
	main.game.hero.pose = "hurt"
	main.game.hero._pose_time = 0.4
	_walk(main, "east", 18)
	_expect(main.game.hero.pose == "hurt" and not _playing(sound, "asphalt_2"), "no steps while staggered")
	for frame in 10:
		main._physics_process(FRAME)
	main.game.step(FRAME, Vector2.ZERO, false, false, true)
	_walk(main, "east", 20)
	_expect(main.game.hero.height > 0.0 and not _playing(sound, "asphalt_2"), "no step while airborne")
	main.game.state = "lost"
	sound.set_scene(1, "lost")
	_walk(main, "east", 30)
	_expect(not _playing(sound, "asphalt_2") and not _playing(sound, "pa", &"Ambience"), "loss stops station sounds")
	return true


func _test_collision(main: Main, material: String) -> bool:
	var game := main.game
	game.reset()
	main.sound.set_scene(1, "station", true)
	game.station.cleared = 2 if material == "cart" else 0
	game.hero.pos.x = game.station.waves[game.station.cleared].at
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	game.hero.pos = game.cargo_pos - Vector2(70, 0)
	game.enemies[0].pos = game.cargo_pos + Vector2(200, 0)
	var controls := Combat.Controls.new()
	controls.grab_pressed = true
	if material == "parcel":
		controls.grab_down = true
		game.step(FRAME, Vector2.DOWN, false, false, false, -1, false, false, false, controls)
		controls.grab_down = false
	game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
	_expect(not _playing(main.sound, material), material + " silent before contact")
	var impacts := 0
	for frame in 50:
		main._physics_process(FRAME)
		if game.throw_impacts.is_empty():
			continue
		impacts += 1
		_expect(_playing(main.sound, material), material + " contact or break")
		_expect(not main.sound.get_node("team_impact").playing and not main.sound.get_node("museum_impact").playing,
			material + " replaces the generic impact")
		if game.cargo_direction == 0:
			break
		main.sound.set_scene(1, "station", true)
	_expect(impacts == (2 if material == "cart" else 1), material + " expected real throw events")
	return true


func _test_announcement(main: Main) -> bool:
	var sound := main.sound
	main.show_title()
	var music := sound.get_node("Music") as AudioStreamPlayer
	var normal_db := music.volume_db
	var arrival := sound.get_node("station_enter_left") as AudioStreamPlayer
	var arrival_db := arrival.volume_db
	for frame in 60:
		main._physics_process(FRAME)
	_expect(not _playing(sound, "pa", &"Ambience"), "no announcement at title")
	main.menu.page = ""
	main._physics_process(FRAME)
	_walk(main, "east", 40)
	_expect(_playing(sound, "pa", &"Ambience"), "first quiet stretch plays a station announcement")
	var pa := sound.get_node_or_null("station_pa") as AudioStreamPlayer
	if pa == null:
		return false
	sound.set_street_mix(false, 0, 1.0, 0.25, false, 12)
	_expect(pa.volume_db == -10.0 and music.volume_db <= normal_db - 3.0, "speech stands above the score")
	sound.set_volume(3, 0)
	sound.set_street_mix(false, 0, 1.0, 0.5, false, 12)
	_expect(music.volume_db == normal_db, "muted announcements leave music alone")
	_expect(AudioServer.is_bus_mute(AudioServer.get_bus_index(pa.bus))
		and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Combat")), "ambience volume leaves combat audible")
	sound.set_volume(3, 100)
	var level := pa.volume_db
	sound.set_paused(true)
	_expect(pa.stream_paused, "pause the voice with the game")
	sound.set_paused(false)
	sound.set_street_mix(true, 0, 1.0, FRAME, false, 12)
	_expect(not pa.stream_paused and pa.volume_db < level and pa.volume_db >= level - 3.0
		and arrival.volume_db == arrival_db, "speech remains intelligible without attenuating arrivals")
	sound.set_quiet(true)
	sound.set_quiet(false)
	sound.set_street_mix(false, 2, 1.0, 60.0, false, 12)
	_expect(not pa.playing, "welcome does not repeat while exploring the first segment")
	sound.set_scene(1, "station", true)
	sound.set_street_mix(false, 3, 1.0, 1.0, false, 12)
	_expect(not pa.playing, "no late welcome on a second segment resume")
	sound.set_street_mix(true, 6, 1.0, 1.0, false, 12)
	_expect(not pa.playing, "train announcement waits through combat")
	sound.set_street_mix(false, 7, 1.0, 1.0, false, 12)
	_expect(_playing(sound, "pa_train", &"Ambience"), "train announcement at the next transit lull")
	sound.set_quiet(true)
	sound.set_quiet(false)
	sound.set_street_mix(false, 8, 1.0, 60.0, false, 12)
	_expect(not pa.playing, "train announcement does not repeat")
	sound.set_scene(1, "station", true)
	sound.set_street_mix(false, 6, 1.0, 0.7, false, 12)
	_expect(_playing(sound, "pa_train", &"Ambience"), "transit checkpoint retry resets the announcement")
	sound.set_street_mix(false, 9, 1.0, 1.0, false, 12)
	_expect(not pa.playing, "no announcement in the final segment")
	sound.set_scene(1, "station", true)
	sound.set_street_mix(false, 0, 1.0, 0.7, false, 12)
	_expect(_playing(sound, "pa", &"Ambience"), "back at the entrance after a retry")
	sound.set_scene(1, "plaza")
	sound.set_street_mix(false, 0, 1.0, 50.0, false, 12)
	_expect(not pa.playing, "leaving the station stops announcements")
	return true
