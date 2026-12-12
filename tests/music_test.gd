extends SceneTree

const Sound = preload("res://sound.gd")

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	await process_frame
	await _test_station_music()
	await _test_street_music()
	await _test_sogo_music()
	await _test_supply_music()
	await _test_dinghe_music()
	await _test_boss_music()
	await _test_late_street_music()
	await _test_late_boss_music()
	await _test_ending_music()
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
	sound.set_street_mix(true, 0, 1.0, 0.5)
	_expect(station.get_sync_stream_volume(1) > quiet_bass, "wave one adds bass")
	var busy_drums := station.get_sync_stream_volume(2)
	sound.set_street_mix(false, 1, 1.0, 0.5)
	_expect(station.get_sync_stream_volume(2) < busy_drums, "walking between waves softens drums")
	var quiet_guitar := station.get_sync_stream_volume(3)
	sound.set_street_mix(true, 1, 0.24, 0.5)
	_expect(station.get_sync_stream_volume(3) > quiet_guitar, "wave two adds guitar")
	var tense_pulse := station.get_sync_stream_volume(5)
	sound.set_street_mix(true, 2, 0.30, 0.5)
	_expect(station.get_sync_stream_volume(4) > -20.0
		and station.get_sync_stream_volume(5) == tense_pulse, "final wave adds reinforcement and low-health pulse persists")
	sound.set_street_mix(true, 2, 0.35, 0.5)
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


func _test_street_music() -> void:
	var sound := Sound.new()
	root.add_child(sound)
	var music := sound.get_node("Music") as AudioStreamPlayer
	var melody_paths: Array[String] = []
	for stop in ["station", "plaza", "night_market"]:
		sound.set_scene(1, stop)
		var score := music.stream as AudioStreamSynchronized
		_expect(score != null and score.stream_count == 6, "%s plays six synchronized stems" % stop)
		if score == null:
			continue
		var melody := score.get_sync_stream(0) as AudioStreamOggVorbis
		melody_paths.append(melody.resource_path)
		_expect(melody.get_length() >= 60.0 and melody.get_length() <= 90.0,
			"%s has a complete 60–90 second arrangement" % stop)
		_expect(_has_matched_stems(score), "%s keeps its six stems on the same loop" % stop)
		await create_timer(0.20).timeout
		var playback := music.get_stream_playback()
		var position := music.get_playback_position()
		sound.set_street_mix(true, 2, 0.24, 0.5)
		_expect(music.get_stream_playback() == playback and music.get_playback_position() >= position
			and score.get_sync_stream_volume(4) > -20.0 and score.get_sync_stream_volume(5) > -20.0,
			"%s keeps playing as the final wave and heartbeat join" % stop)
	_expect(melody_paths.size() == 3 and melody_paths[0] != melody_paths[1] and melody_paths[1] != melody_paths[2]
		and melody_paths[0] != melody_paths[2], "all three streets have distinct melodies")
	sound.queue_free()


func _test_sogo_music() -> void:
	var sound := Sound.new()
	root.add_child(sound)
	var music := sound.get_node("Music") as AudioStreamPlayer
	sound.set_scene(2, "sogo")
	var score := music.stream as AudioStreamSynchronized
	_expect(score != null, "SOGO opens with its own synchronized City Pop score")
	if score == null:
		sound.queue_free()
		return
	_expect(score.stream_count == 6 and _has_matched_stems(score)
		and score.get_length() >= 60.0 and score.get_length() <= 90.0,
		"SOGO has six phase-aligned stems over a full 60–90 second arrangement")
	await create_timer(0.20).timeout
	var playback := music.get_stream_playback()
	var position := music.get_playback_position()
	sound.set_street_mix(true, 0, 1.0, 0.5)
	_expect(score.get_sync_stream_volume(1) > -6.0 and score.get_sync_stream_volume(2) > -6.0
		and score.get_sync_stream_volume(3) < -70.0, "SOGO wave one adds bass and drums")
	sound.set_street_mix(false, 1, 1.0, 0.5)
	_expect(score.get_sync_stream_volume(2) < -15.0, "SOGO relaxes the drum mix between fights")
	sound.set_street_mix(true, 1, 1.0, 0.5)
	_expect(score.get_sync_stream_volume(3) > -6.0 and score.get_sync_stream_volume(4) < -70.0,
		"SOGO wave two adds guitar before its elite enters")
	sound.set_street_mix(true, 1, 0.24, 0.5, true)
	_expect(score.get_sync_stream_volume(4) > -6.0 and score.get_sync_stream_volume(5) > -6.0,
		"SOGO's elite reinforcement and heartbeat can play together")
	sound.set_street_mix(true, 2, 0.30, 0.5)
	_expect(score.get_sync_stream_volume(4) > -6.0 and score.get_sync_stream_volume(5) > -6.0
		and music.get_stream_playback() == playback and music.get_playback_position() >= position,
		"SOGO's final wave reaches the full mix without restarting")
	sound.set_street_mix(false, 3, 0.35, 0.5)
	var volume := music.volume_db
	sound.cue("station_won")
	_expect(score.get_sync_stream_volume(5) < -70.0 and is_equal_approx(volume - music.volume_db, 3.0)
		and music.get_stream_playback() == playback, "SOGO victory ducks the continuing theme and healing removes the pulse")
	sound.set_scene(2, "sogo", true)
	_expect(music.stream == score and music.get_playback_position() > 3.0
		and score.get_sync_stream_volume(4) < -70.0 and score.get_sync_stream_volume(5) < -70.0
		and not (sound.get_node("station_won") as AudioStreamPlayer).playing,
		"SOGO retry skips the intro and clears the previous fight's layers and cue")
	sound.queue_free()


func _test_late_street_music() -> void:
	var sound := Sound.new()
	root.add_child(sound)
	var music := sound.get_node("Music") as AudioStreamPlayer
	sound.set_scene(3, "fight")
	var score := music.stream as AudioStreamSynchronized
	_expect(score != null, "chapter three starts a synchronized street arrangement")
	if score == null:
		sound.queue_free()
		return
	_expect(score.get_length() >= 60.0 and score.get_length() <= 90.0
		and score.stream_count == 6 and _has_matched_stems(score),
		"chapter three street stems share a 60–90 second loop")
	await create_timer(0.23).timeout
	var playback := music.get_stream_playback()
	var position := music.get_playback_position()
	sound.set_street_mix(true, 0, 1.0, 0.5)
	_expect(score.get_sync_stream_volume(1) > -6.0 and score.get_sync_stream_volume(2) > -6.0,
		"chapter three adds bass and drums with its first wave")
	sound.set_street_mix(false, 1, 1.0, 0.5)
	_expect(score.get_sync_stream_volume(1) < -15.0 and score.get_sync_stream_volume(2) < -20.0,
		"chapter three softens the rhythm between waves")
	sound.set_street_mix(true, 1, 0.24, 0.5, true)
	_expect(score.get_sync_stream_volume(3) > -6.0 and score.get_sync_stream_volume(4) > -6.0
		and score.get_sync_stream_volume(5) > -6.0 and music.get_stream_playback() == playback
		and music.get_playback_position() >= position,
		"chapter three adds guitar, elite reinforcement and the low-health pulse without a restart")
	sound.set_street_mix(true, 2, 1.0, 0.5, false, 4)
	_expect(score.get_sync_stream_volume(4) < -70.0, "chapter three leaves headroom before its final wave")
	sound.set_street_mix(true, 3, 1.0, 0.5, false, 4)
	_expect(score.get_sync_stream_volume(4) > -6.0 and music.get_stream_playback() == playback,
		"chapter three's fourth wave adds the full mix on the same phrase")
	sound.set_scene(3, "fight", true)
	_expect(music.stream == score and music.get_playback_position() > 3.0
		and score.get_sync_stream_volume(4) < -70.0 and score.get_sync_stream_volume(5) < -70.0,
		"chapter three restarts from its main phrase with a clean mix")
	sound.queue_free()


func _test_late_boss_music() -> void:
	var sound := Sound.new()
	root.add_child(sound)
	var music := sound.get_node("Music") as AudioStreamPlayer
	var bosses := ["skater", "mechanic", "boxer", "wind_spirit", "captain", "crane"]
	for index in bosses.size():
		var stop: String = bosses[index]
		sound.set_scene(index + 3, "boss")
		var intro := music.stream as AudioStreamOggVorbis
		var intro_path := "res://assets/audio/%s_intro.ogg" % stop
		_expect(intro != null and intro.resource_path == intro_path and music.playing
			and not intro.loop and absf(intro.get_length() - 1.5) < 0.08,
			"%s plays its own 1.5-second entrance phrase" % stop)
		if intro == null:
			continue
		await process_frame
		music.seek(intro.get_length() - 0.05)
		var deadline := Time.get_ticks_msec() + 800
		while Time.get_ticks_msec() < deadline:
			if music.stream != intro and music.playing and music.get_playback_position() > 0.0:
				break
			await process_frame
		var battle := music.stream as AudioStreamSynchronized
		var lead := battle.get_sync_stream(0) if battle != null and battle.stream_count > 0 else null
		var lead_path := "res://assets/audio/%s_lead.ogg" % stop
		_expect(lead != null and lead.resource_path == lead_path
			and music.playing and music.get_playback_position() > 0.0,
			"%s plays its own battle score after the entrance" % stop)
	var score := music.stream as AudioStreamSynchronized
	_expect(score != null and score.stream_count == 7 and _has_matched_stems(score),
		"the crane plays its matched battle stems and the station reprise")
	if score == null or score.stream_count != 7:
		sound.queue_free()
		return
	_expect(score.get_sync_stream_volume(6) < -70.0, "tier one keeps the reprise quiet")
	var playback := music.get_stream_playback()
	var starting_drums := score.get_sync_stream_volume(2)
	var volume := music.volume_db
	sound.set_chapter_boss_mix(2, true, 1.0, 0.5)
	_expect(score.get_sync_stream_volume(2) > starting_drums
		and score.get_sync_stream_volume(6) < -70.0 and is_equal_approx(volume - music.volume_db, 5.0),
		"tier two adds rhythm, ducks the warning and keeps the reprise quiet")
	sound.set_chapter_boss_mix(3, false, 0.24, 0.5)
	_expect(score.get_sync_stream_volume(6) > -6.0 and score.get_sync_stream_volume(5) > -6.0
		and music.get_stream_playback() == playback and is_equal_approx(music.volume_db, volume),
		"tier three introduces the station melody without cutting the loop")
	sound.set_scene(8, "boss", true)
	_expect(music.stream == score and music.get_playback_position() > 3.0
		and score.get_sync_stream_volume(6) < -70.0 and score.get_sync_stream_volume(5) < -70.0,
		"crane retry skips the intro and removes both reprise and pulse")
	sound.queue_free()


func _test_ending_music() -> void:
	var sound := Sound.new()
	root.add_child(sound)
	var music := sound.get_node("Music") as AudioStreamPlayer
	sound.set_scene(8, "boss", true)
	sound.set_chapter_boss_mix(3, true, 0.10, 0.5)
	sound.set_scene(8, "won")
	var fanfare := music.stream as AudioStreamOggVorbis
	_expect(fanfare != null and not fanfare.loop and absf(fanfare.get_length() - 3.0) < 0.08,
		"final victory begins with the crane's three-second fanfare")
	if fanfare == null:
		sound.queue_free()
		return
	sound.set_quiet(true)
	await process_frame
	music.seek(fanfare.get_length() - 0.08)
	var deadline := Time.get_ticks_msec() + 800
	while music.stream == fanfare and Time.get_ticks_msec() < deadline:
		await process_frame
	var ending := music.stream as AudioStreamOggVorbis
	_expect(ending != null and not ending.loop and ending.get_length() >= 90.0
		and ending.get_length() <= 120.0 and music.playing
		and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Game")),
		"the full 90–120 second ending starts and progresses while muted")
	if ending == null or ending == fanfare:
		sound.set_quiet(false)
		sound.queue_free()
		return
	sound.set_quiet(false)
	sound.set_paused(true)
	await create_timer(0.10).timeout
	var position := music.get_playback_position()
	await create_timer(0.18).timeout
	_expect(music.stream_paused and is_equal_approx(music.get_playback_position(), position),
		"pausing during the ending holds the original position")
	sound.set_paused(false)
	music.seek(ending.get_length() - 0.08)
	await create_timer(0.22).timeout
	var coda := music.stream as AudioStreamOggVorbis
	_expect(coda != null and coda != ending and coda.loop and music.playing,
		"the ending continues into a looping coda")
	sound.set_scene(1, "title")
	await create_timer(0.20).timeout
	_expect(not music.playing, "restarting stops the coda immediately")
	sound.set_scene(8, "won")
	music.seek(fanfare.get_length() - 0.08)
	sound.set_scene(1, "title")
	sound.set_scene(1, "station")
	await create_timer(0.22).timeout
	var station := music.stream as AudioStreamSynchronized
	_expect(station != null and station.stream_count == 6 and music.playing
		and station.get_sync_stream_volume(4) < -70.0 and station.get_sync_stream_volume(5) < -70.0,
		"restarting during the fanfare clears the ending queue and resets station layers")
	sound.queue_free()


func _test_supply_music() -> void:
	var sound := Sound.new()
	root.add_child(sound)
	var music := sound.get_node("Music") as AudioStreamPlayer
	var atmosphere := sound.get_node("Ambience") as AudioStreamPlayer
	sound.set_scene(1, "river")
	var river := music.stream as AudioStreamOggVorbis
	var river_ambience := atmosphere.stream
	_expect(river != null and river.loop and atmosphere.playing, "the river plays its rest arrangement with flowing water")
	await create_timer(0.24).timeout
	var playback := music.get_stream_playback()
	var position := music.get_playback_position()
	var volume := music.volume_db
	sound.set_shop_open(true)
	_expect(is_equal_approx(volume - music.volume_db, 3.0) and music.get_stream_playback() == playback,
		"opening the shop ducks the score by 3 dB on the same playback")
	await create_timer(0.20).timeout
	sound.set_shop_open(false)
	_expect(is_equal_approx(music.volume_db, volume) and music.get_playback_position() > position,
		"closing the shop restores the room's continuing score")
	sound.set_shop_open(true)
	sound.set_scene(1, "park", true)
	_expect(music.stream != river and atmosphere.stream != river_ambience and atmosphere.playing,
		"returning to the park selects its own rest score and ambience")
	_expect(is_equal_approx(music.volume_db, volume) and music.get_playback_position() >= 5.0,
		"returning to a supply stop clears shop ducking and skips its intro")
	sound.queue_free()


func _test_dinghe_music() -> void:
	var sound := Sound.new()
	root.add_child(sound)
	var music := sound.get_node("Music") as AudioStreamPlayer
	var atmosphere := sound.get_node("Ambience") as AudioStreamPlayer
	sound.set_scene(2, "sogo")
	var street := music.stream
	var street_ambience := atmosphere.stream
	sound.set_scene(2, "dinghe")
	var score := music.stream as AudioStreamOggVorbis
	_expect(score != null and score != street and score.loop and atmosphere.playing
		and atmosphere.stream != street_ambience, "Dinghe crossfades to a separate rest arrangement and local ambience")
	if score == null:
		sound.queue_free()
		return
	await create_timer(0.23).timeout
	var volume := music.volume_db
	var playback := music.get_stream_playback()
	var position := music.get_playback_position()
	sound.set_shop_open(true)
	_expect(is_equal_approx(volume - music.volume_db, 3.0), "Dinghe's shopping mix ducks by 3 dB")
	await create_timer(0.20).timeout
	sound.set_shop_open(false)
	_expect(is_equal_approx(music.volume_db, volume) and music.get_stream_playback() == playback
		and music.get_playback_position() > position, "Dinghe keeps the arrangement running through shopping")
	sound.set_scene(2, "dinghe", true)
	_expect(music.stream == score and music.get_playback_position() >= 5.0
		and is_equal_approx(music.volume_db, volume), "returning to Dinghe starts in the main phrase at full volume")
	sound.queue_free()


func _test_boss_music() -> void:
	var sound := Sound.new()
	root.add_child(sound)
	var music := sound.get_node("Music") as AudioStreamPlayer
	var melodies: Array[AudioStream] = []
	var fanfares: Array[AudioStream] = []
	var intros: Array[AudioStream] = []
	for stop in ["market", "museum", "executive"]:
		var chapter := 2 if stop == "executive" else 1
		sound.set_scene(chapter, stop)
		var intro := music.stream as AudioStreamOggVorbis
		intros.append(intro)
		_expect(intro != null and not intro.loop and absf(intro.get_length() - 1.5) < 0.08,
			"%s opens with a 1.5-second entrance phrase" % stop)
		if intro == null:
			continue
		var deadline := Time.get_ticks_msec() + 2100
		while music.stream == intro and Time.get_ticks_msec() < deadline:
			await process_frame
		var score := music.stream as AudioStreamSynchronized
		_expect(score != null and music.playing, "%s continues into its looping battle score" % stop)
		if score == null:
			continue
		melodies.append(score.get_sync_stream(0))
		_expect(_has_matched_stems(score), "%s keeps its six stems on the same loop" % stop)
		var warnings := {"market": "market_tornado", "museum": "museum_meteors", "executive": "executive_ultimate"}
		var warning := sound.get_node(warnings[stop]) as AudioStreamPlayer
		sound.cue(String(warning.name))
		_expect(warning.playing and warning.bus == &"Combat", "%s plays its own ultimate warning over the score" % stop)
		var calm_drums := score.get_sync_stream_volume(2)
		var playback := music.get_stream_playback()
		var position := music.get_playback_position()
		var volume := music.volume_db
		sound.set_boss_mix(true, true, 0.24, 0.5)
		_expect(score.get_sync_stream_volume(2) > calm_drums and score.get_sync_stream_volume(4) > -20.0
			and score.get_sync_stream_volume(5) > -20.0 and music.get_stream_playback() == playback
			and music.get_playback_position() >= position, "%s layers rage and low health without restarting its score" % stop)
		_expect(is_equal_approx(volume - music.volume_db, 5.0), "%s drops 5 dB during the ultimate warning" % stop)
		sound.set_boss_mix(true, false, 0.30, 0.2)
		_expect(is_equal_approx(volume - music.volume_db, 2.5), "%s starts restoring the score after the warning" % stop)
		sound.set_boss_mix(true, false, 0.35, 0.2)
		_expect(is_equal_approx(volume, music.volume_db) and score.get_sync_stream_volume(5) < -20.0,
			"%s restores volume in 0.4 seconds and releases its pulse at 35%% HP" % stop)
		sound.boss_victory()
		var victory := sound.get_node(stop + "_victory") as AudioStreamPlayer
		fanfares.append(victory.stream)
		_expect(victory.playing and not (victory.stream as AudioStreamOggVorbis).loop,
			"%s has its own victory phrase" % stop)
		if stop == "executive":
			sound.set_scene(3, "fight")
			var street := music.stream as AudioStreamSynchronized
			var lead := street.get_sync_stream(0) if street != null and street.stream_count > 0 else null
			_expect(lead != null and lead.resource_path.ends_with("/mitsukoshi_lead.ogg"),
				"leaving the executive immediately starts the Mitsukoshi score")
		else:
			sound.set_scene(chapter, "park")
		_expect(victory.playing and music.playing and music.volume_db <= -80.0,
			"%s's victory phrase survives the exit while the arriving score starts inaudibly" % stop)
		await create_timer(0.25).timeout
		_expect(victory.playing and music.playing and music.volume_db <= -80.0,
			"%s keeps the arriving score inaudible throughout its victory phrase" % stop)
		if stop == "executive":
			victory.seek(victory.stream.get_length() - 0.08)
			await create_timer(0.75).timeout
			_expect(not victory.playing and music.playing and is_equal_approx(music.volume_db, volume),
				"the arriving score returns to normal volume when the victory phrase ends")
		sound.set_scene(chapter, stop, true)
		sound.set_boss_mix(true, true, 0.20, 0.5)
		sound.set_scene(chapter, "lost")
		sound.cue("lost")
		await create_timer(0.20).timeout
		var loss := sound.get_node("lost") as AudioStreamPlayer
		_expect(loss.playing and not music.playing, "%s fades out to the loss stinger" % stop)
		sound.set_scene(chapter, stop, true)
		await create_timer(0.10).timeout
		_expect(music.stream == score and music.get_playback_position() > 3.0
			and score.get_sync_stream_volume(2) == calm_drums and score.get_sync_stream_volume(4) < -70.0
			and score.get_sync_stream_volume(5) < -70.0 and not loss.playing and not victory.playing
			and is_equal_approx(music.volume_db, volume), "%s retry clears rage, heartbeat, ducking and stingers" % stop)
	_expect(melodies.size() == 3 and melodies.count(melodies.back()) == 1
		and fanfares.count(fanfares.back()) == 1 and intros.count(intros.back()) == 1
		and melodies[0] != melodies[1] and fanfares[0] != fanfares[1] and intros[0] != intros[1],
		"all three bosses have different battle themes, entrance phrases and victories")
	sound.queue_free()


func _has_matched_stems(score: AudioStreamSynchronized) -> bool:
	var length := score.get_length()
	for i in score.stream_count:
		var stem := score.get_sync_stream(i) as AudioStreamOggVorbis
		if stem == null or not stem.loop or not is_equal_approx(stem.get_length(), length):
			return false
	return true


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
	for chapter in range(1, 3):
		var start_ms: int = Time.get_ticks_msec()
		sound.set_scene(chapter, "fight")
		slowest_ms = maxi(slowest_ms, Time.get_ticks_msec() - start_ms)
		var track := music.stream as AudioStreamWAV
		var data: PackedByteArray = track.data
		_expect(track.loop_mode == AudioStreamWAV.LOOP_FORWARD
			and track.loop_end * 2 == data.size(), "chapter %d loops its full track" % chapter)
		signatures[hash(data)] = true
	_expect(signatures.size() == 2, "both early fallback arrangements are distinct")

	var fight := music.stream
	sound.set_scene(2, "rest")
	var rest := music.stream as AudioStreamWAV
	_expect(rest.get_length() > fight.get_length()
		and rest.loop_mode == AudioStreamWAV.LOOP_FORWARD, "rest music slows and loops")
	sound.set_scene(2, "boss")
	var boss := music.stream as AudioStreamWAV
	_expect(boss != fight and boss != rest
		and boss.loop_mode == AudioStreamWAV.LOOP_FORWARD, "boss music has its own loop")

	sound.set_scene(2, "fight")
	_expect(music.stream == fight, "revisited music reuses its generated track")
	await create_timer(0.25).timeout
	var position: float = music.get_playback_position()
	sound.set_scene(2, "fight")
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
	sound.set_scene(2, "rest")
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

	sound.set_scene(8, "lost")
	_expect(not music.playing, "loss stops background music")
	sound.set_scene(2, "won")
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
