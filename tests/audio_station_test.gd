extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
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
	_test_old_city_surfaces(main)
	_test_rear_audio(main)
	_test_crowded_arrival(main)
	for stop: String in ["plaza", "night_market", "museum_plaza"]:
		sound.set_scene(1, stop, true)
		var score := street.stream as AudioStreamSynchronized
		sound.set_street_mix(false, 11, 1.0, 1.0, false, 12)
		_expect(score.get_sync_stream_volume(Sound.SCORE_PULSE) < -40, stop + " quiet before guardian")
		sound.set_street_mix(true, 11, 1.0, 1.0, false, 12)
		_expect(score.get_sync_stream_volume(Sound.SCORE_PULSE) > -15, stop + " guardian rhythm")
		sound.set_street_mix(false, 12, 1.0, 1.0, false, 12)
		_expect(score.get_sync_stream_volume(Sound.SCORE_PULSE) < -40, stop + " cleared")
	_test_finales(sound, street)
	_test_district_foley(sound)
	_test_hero_feedback(sound)
	main.queue_free()
	await process_frame
	OS.delay_msec(120)
	await process_frame
	print("Station audio: %d failures" % failures)
	quit(int(failures > 0))


func _test_hero_feedback(sound: Sound) -> void:
	sound.set_scene(1, "station", true)
	for id: String in ["hurt", "guard_chip", "continue", "power_up"]:
		sound.cue(id)
		var player := sound.get_node_or_null(id) as AudioStreamPlayer
		_expect(player != null and player.playing and player.bus == &"Combat", id + " uses combat volume")
		if player == null:
			continue
		var clip := player.stream as AudioStreamWAV
		_expect(clip != null and clip.loop_mode == AudioStreamWAV.LOOP_DISABLED, id + " plays once")
		if id == "hurt":
			_expect(player.volume_db >= sound.get_node("punch").volume_db
				and player.stream.get_length() >= 0.18 and player.stream.get_length() <= 0.24,
				"direct damage has a brief, prominent impact")
		elif id == "guard_chip":
			_expect(player.volume_db < sound.get_node("hurt").volume_db and player.stream.get_length() < 0.15,
				"guard chip is shorter and quieter than direct damage")
		else:
			_expect(player.volume_db > sound.get_node("punch_ready").volume_db and player.stream.get_length() < 0.4,
				id + " stands out above a charged punch without lingering")
		sound.set_quiet(true)
		sound.cue(id)
		_expect(not player.playing, id + " respects mute")
		sound.set_quiet(false)


func _test_finales(sound: Sound, street: AudioStreamPlayer) -> void:
	var station := sound.get_node("station_finale") as AudioStreamPlayer
	var district := sound.get_node("district_finale") as AudioStreamPlayer
	# Simulate each planned layout as well as the route's current wave count.
	for layout in [[0, "station", 12], [1, "plaza", 12], [4, "night_market", 12],
			[28, "museum_plaza", 12], [7, "sogo", 12], [10, "mitsukoshi", 13],
			[13, "chaoma", 14], [16, "chengching", 14], [19, "tunghai_market", 15],
			[22, "providence", 15], [29, "outlet", 15], [25, "port_gate", 15]]:
		var stage: int = layout[0]
		var stop: String = layout[1]
		var waves: int = layout[2]
		var scene: Dictionary = Combat.Route.STOPS[stage]
		var mode: String = scene.get("music", scene.type)
		sound.set_scene(scene.chapter, mode)
		_expect(not station.playing and not district.playing, stop + " stops the previous finale")
		var finale := station if stage == 0 else district
		var current := Station.new(stage).waves.size()
		sound.set_street_mix(true, current - 1, 1.0, 0.5, false, current)
		_expect(finale.playing == Station.has_segments(stage), stop + " current route finale")
		sound.set_scene(scene.chapter, mode, true)
		var transport := street.get_stream_playback()
		var walk_db := street.volume_db
		sound.set_street_mix(true, waves - 2, 1.0, 0.5, true, waves)
		_expect(not finale.playing and street.volume_db == walk_db, stop + " elite keeps the street score")
		sound.set_street_mix(false, waves - 1, 1.0, 0.5, false, waves)
		_expect(not finale.playing, stop + " quiet before guardian")
		sound.set_street_mix(true, waves - 1, 0.25, 0.2, false, waves)
		var score := finale.stream as AudioStreamSynchronized
		_expect(finale.playing and finale.bus == &"Music" and score != null and score.stream_count == 6,
			stop + " introduces a six-part finale")
		if score == null or score.stream_count != 6:
			continue
		var parts := ["lead", "bass", "drums", "guitar", "reinforcement", "pulse"]
		for i in parts.size():
			var stem := score.get_sync_stream(i) as AudioStreamOggVorbis
			_expect(stem != null and stem.loop and is_equal_approx(stem.get_length(), score.get_length())
				and stem.resource_path == "res://assets/audio/%s_%s.ogg" % [stop, parts[i]],
				"%s matched %s loop" % [stop, parts[i]])
		_expect(is_equal_approx(street.volume_db, walk_db + linear_to_db(0.5))
			and score.get_sync_stream_volume(5) == -80.0, stop + " halfway crossfade without pulse at 25%")
		var playback := finale.get_stream_playback()
		sound.set_street_mix(true, waves - 1, 0.24, 0.2, true, waves)
		_expect(street.volume_db < walk_db - 30.0 and score.get_sync_stream_volume(5) == 0.0,
			stop + " completes fade with pulse below 25%")
		var full_db := finale.volume_db
		sound.set_paused(true)
		sound.set_street_mix(false, waves, 1.0, 0.5, false, waves)
		_expect(finale.stream_paused and finale.get_stream_playback() == playback
			and finale.volume_db == full_db, stop + " pause holds the finale")
		sound.set_paused(false)
		sound.set_quiet(true)
		sound.set_street_mix(true, waves - 1, 0.30, 0.5, false, waves)
		_expect(score.get_sync_stream_volume(5) == 0.0 and finale.get_stream_playback() == playback,
			stop + " keeps pulse and position while muted at 30%")
		sound.set_quiet(false)
		sound.set_street_mix(true, waves - 1, 0.35, 0.5, false, waves)
		_expect(score.get_sync_stream_volume(5) == -80.0, stop + " releases pulse at 35%")
		sound.cue("station_enter_right")
		_expect(is_equal_approx(full_db - finale.volume_db, 3.0), stop + " arrival ducks the finale")
		sound.set_street_mix(false, waves, 1.0, 0.1, false, waves)
		_expect(finale.playing and street.volume_db > walk_db - 30.0, stop + " gradual return")
		sound.set_street_mix(false, waves, 1.0, 0.4, false, waves)
		_expect(not finale.playing and street.get_stream_playback() == transport
			and is_equal_approx(street.volume_db, walk_db - 3.0), stop + " returns to the same street playback")
		sound.set_street_mix(true, waves - 1, 1.0, 0.5, false, waves)
		sound.set_scene(scene.chapter, mode, true)
		_expect(not finale.playing and street.volume_db == walk_db, stop + " retry restores normal gain")
		sound.set_street_mix(true, waves - 1, 1.0, 0.5, false, waves)
	for scene in [[5, "bridge"], [1, "river"], [1, "market"], [1, "title"]]:
		sound.set_scene(scene[0], scene[1], true)
		sound.set_street_mix(true, 11, 1.0, 0.5, false, 12)
		_expect(not station.playing and not district.playing, scene[1] + " never uses a street finale")


func _test_district_foley(sound: Sound) -> void:
	var signatures := {}
	var music := sound.get_node("Music") as AudioStreamPlayer
	var arrival := sound.get_node("station_enter_left") as AudioStreamPlayer
	for fixture in [[7, "fixture_vending"], [10, "fixture_cone"], [13, "fixture_scooter"],
			[16, "fixture_hydrant"], [19, "fixture_sign"], [22, "fixture_bin"],
			[29, "fixture_cardboard"], [25, "station_crate"]]:
		var stop: Dictionary = Combat.Route.STOPS[fixture[0]]
		var id: String = fixture[1]
		sound.set_scene(stop.chapter, stop.get("music", stop.type), true)
		var music_db := music.volume_db
		sound.cue(id)
		var player := sound.get_node_or_null(id) as AudioStreamPlayer
		_expect(player != null and player.playing and player.bus == &"Combat", id + " plays on contact")
		if player == null:
			continue
		var clip := player.stream as AudioStreamWAV
		_expect(clip != null and clip.loop_mode == AudioStreamWAV.LOOP_DISABLED
			and clip.get_length() > 0.05 and clip.get_length() < 0.7, id + " short one-shot")
		if clip != null:
			signatures[hash(clip.data)] = true
		_expect(music.volume_db == music_db, id + " leaves music gain alone")
		if id != "station_crate":
			var playback := player.get_stream_playback()
			sound.cue(id)
			_expect(player.get_stream_playback() == playback, id + " ignores duplicate contact")
		sound.set_paused(true)
		_expect(player.stream_paused, id + " pauses")
		sound.set_paused(false)
		sound.set_quiet(true)
		sound.cue(id)
		_expect(not player.playing, id + " stops and stays muted")
		sound.set_quiet(false)
		if id != "station_crate":
			sound.set_paused(true)
			sound.cue(id)
			sound.set_paused(false)
			_expect(not player.playing, id + " does not queue during pause")
		sound.cue(id)
		sound.set_scene(2, "dinghe")
		_expect(not player.playing, id + " stops at the next scene")
	_expect(signatures.size() == 8, "each fixture has a distinct material sound")
	sound.set_volume(2, 0)
	_expect(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Combat"))
		and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "combat volume is independent")
	sound.set_volume(2, 100)
	var swing := sound.get_node("station_whoosh") as AudioStreamPlayer
	for action in [[7, "captain_radio"], [16, "nurse_whistle"], [19, "jelly_frost"], [22, "club_command"]]:
		var stop: Dictionary = Combat.Route.STOPS[action[0]]
		var move: String = action[1]
		sound.set_scene(stop.chapter, stop.get("music", stop.type), true)
		sound.cue("station_enter_left")
		var playback := arrival.get_stream_playback()
		sound.cue_district_move(move, 0)
		var player := sound.get_node_or_null(move) as AudioStreamPlayer
		_expect(player != null and player.playing and player.bus == &"Combat"
			and not swing.playing, move + " replaces the generic swing")
		if player == null:
			continue
		_expect(arrival.get_stream_playback() == playback, move + " keeps directional audio")
		var clip := player.stream as AudioStreamWAV
		_expect(clip != null and clip.loop_mode == AudioStreamWAV.LOOP_DISABLED
			and clip.get_length() < 0.45 and not signatures.has(hash(clip.data)), move + " distinct one-shot")
		if clip != null:
			signatures[hash(clip.data)] = true
		sound.set_scene(stop.chapter, stop.get("music", stop.type), true)
		_expect(not player.playing, move + " stops on retry")
	sound.cue_district_move("nurse_whistle", 1)
	var whistle := sound.get_node_or_null("nurse_whistle") as AudioStreamPlayer
	_expect(swing.playing and whistle != null and not whistle.playing, "follow-up strike never calls twice")
	sound.set_scene(2, "sogo", true)
	sound.cue_district_move("coach_dash", 0)
	_expect(swing.playing, "regular charge keeps the swing cue")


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


func _test_old_city_surfaces(main: Main) -> void:
	var game := main.game
	for place in [[1, 4, "tile", "asphalt"], [1, 9, "tile", "tunnel"],
			[4, 3, "asphalt", "tile"], [4, 8, "tile", "tunnel"],
			[28, 3, "tile", "asphalt"], [28, 4, "asphalt", "tile"]]:
		game.reset()
		game.stage = place[0]
		game._load_encounter()
		game.started = true
		var street := game.station
		street.cleared = place[1]
		var boundary: float = street.waves[street.cleared - 1].at
		_expect(main._station_surface(boundary - 1.0) == place[2] and main._station_surface(boundary) == place[3],
			"step boundary at %s" % street.waves[street.cleared - 1].landmark)
		for direction in [1, -1]:
			main.sound.set_scene(1, Combat.Route.STOPS[game.stage].music, true)
			game.hero.pos.x = boundary - direction * 30.0
			game.hero.walk_phase = 0.0
			_walk(main, "east" if direction > 0 else "west", 16)
			var expected: String = place[3] if direction > 0 else place[2]
			_expect(_playing(main.sound, expected + "_1"),
				"step on %s after crossing %d in direction %d" % [expected, boundary, direction])
	game.reset()


func _test_rear_audio(main: Main) -> void:
	var left := main.sound.get_node("station_enter_left") as AudioStreamPlayer
	var right := main.sound.get_node("station_enter_right") as AudioStreamPlayer
	var game := main.game
	for stop in [0, 1, 4, 28]:
		for blocked in [false, true]:
			game.reset()
			game.stage = stop
			game._load_encounter()
			main._set_scene_music(true)
			game.started = true
			var street := game.station
			street.cleared = street.waves.size() - 2
			game.hero.pos.x = street.waves[street.cleared].at
			main.camera_x = Station.camera_target(game.hero.pos.x, street.world_right)
			main._physics_process(FRAME)
			_expect(street.rear_pending, "rear notice before arrival")
			if blocked:
				game.hero.pos.x = street.hero_left()
			for tick in 180:
				left.stop()
				right.stop()
				var before := game.enemies.size()
				main._physics_process(FRAME)
				if not street.rear_pending:
					_expect(game.enemies.size() == before + 1, "queued enemy appears")
					if game.enemies.size() > before:
						var dx: float = game.enemies.back().pos.x - game.hero.pos.x
						_expect((dx > 0.0) == blocked and absf(dx) >= 450.0 and absf(dx) <= 700.0,
							"rear arrival keeps its distance even when the left edge is blocked")
						_expect(left.playing == (dx < 0.0) and right.playing == (dx > 0.0),
							"footsteps match actual arrival side at %d" % stop)
					break
				if before == game.enemies.size():
					_expect(not left.playing and not right.playing, "no steps before an arrival")
			_expect(not street.rear_pending, "delayed arrival eventually joins at %d" % stop)
	game.reset()


func _test_crowded_arrival(main: Main) -> void:
	var game := main.game
	var left := main.sound.get_node("station_enter_left") as AudioStreamPlayer
	var right := main.sound.get_node("station_enter_right") as AudioStreamPlayer
	game.reset()
	game.started = true
	main._set_scene_music(true)
	var street := game.station
	street.cleared = street.waves.size() - 2
	var anchor: float = street.waves[street.cleared].at
	game.hero.pos.x = anchor
	main.camera_x = anchor - 520.0
	main._physics_process(FRAME)
	game.enemies.clear()
	# Stand in all candidate lanes on both sides, below the five-enemy cap.
	for x in [anchor - 450.0, anchor + 570.0]:
		for y in [550.0, 650.0]:
			var blocker := Combat.Fighter.new(Vector2(x, y), 60, 1, 1)
			blocker.pose = "hurt"
			blocker._pose_time = 1.0
			game.enemies.append(blocker)
	left.stop()
	right.stop()
	game._arrival_delay = 0.0
	street.rear_notice = 0.0
	for tick in 6:
		main._physics_process(FRAME)
		_expect(street.rear_from_left(anchor) and street.rear_pending and game.enemies.size() == 4
			and not left.playing and not right.playing, "no room on either side keeps the reinforcement queued and silent")
	game.enemies.resize(2)
	main._physics_process(FRAME)
	_expect(game.hero.pos.x == anchor and not street.rear_pending and game.enemies.size() == 3
		and right.playing and not left.playing, "blocked left lanes redirect only the arrival and sound to the right")
	if game.enemies.size() == 3:
		var dx: float = game.enemies.back().pos.x - anchor
		_expect(dx >= 450.0 and dx <= 700.0, "collision fallback maintains clearance")
	game.reset()
