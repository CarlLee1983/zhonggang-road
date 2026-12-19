extends SceneTree

const Sound = preload("res://sound.gd")
const Route = preload("res://route.gd")
const Station = preload("res://station.gd")
const PERITUNE := "res://assets/audio/peritune/"
# Indexed by Route.STOPS' stable ID. Entry and retry bars refer to the named
# source at its own tempo. The route itself selects the chapter and scene key.
const ROUTE_MUSIC := [
	["station", "battle_fun", 0, 4], ["plaza", "battle_fun", 8, 12],
	["river", "chinatown", 0, 4], ["market", "rapid5", 16, 20],
	["night_market", "cyberpunk_city", 8, 12], ["park", "chinatown", 4, 8],
	["museum", "rapid5", 24, 28], ["sogo", "cyberpunk_city", 24, 28],
	["dinghe", "chinatown", 8, 12], ["executive", "rapid5", 8, 12],
	["mitsukoshi", "cyberpunk_city", 16, 20], ["top_city", "chinatown", 12, 16],
	["skater", "rapid5", 28, 32], ["chaoma", "battle_fun", 24, 28],
	["chaoma_crossing", "chinatown", 16, 20], ["mechanic", "rapid5", 48, 52],
	["chengching", "battle_fun", 32, 36], ["veterans", "chinatown", 2, 6],
	["boxer", "rapid5", 36, 40], ["tunghai_market", "cyberpunk_city", 32, 36],
	["metropolitan", "chinatown", 20, 24], ["wind_spirit", "rapid5", 56, 60],
	["providence", "battle_fun", 40, 44], ["shalu", "chinatown", 24, 20],
	["captain", "rapid5", 64, 68], ["port_gate", "cyberpunk_city", 64, 68],
	["warehouse", "chinatown", 6, 10], ["crane", "rapid5", 72, 76],
	["museum_plaza", "battle_fun", 16, 20], ["outlet", "cyberpunk_city", 56, 60],
	["tunghai_market", "cyberpunk_city", 40, 44],
]
const BAR_TOLERANCE_SECONDS := 0.15
const BPM := {"battle_fun": 148.0, "cyberpunk_city": 138.0, "chinatown": 132.0, "rapid5": 180.0}
const WARNINGS := {"market": "market_tornado", "museum": "museum_meteors", "executive": "executive_ultimate"}

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	await process_frame
	_test_strike_mix()
	await _test_route_music()
	await _test_station_transport()
	await _test_shop_mix()
	await _test_boss_cues()
	await _test_crane_reprise()
	await _test_ending_music()
	await _test_volume_controls()
	if await _test_music() != true:
		_expect(false, "music smoke test completed")
	print("Music: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _test_strike_mix() -> void:
	var sound := Sound.new()
	root.add_child(sound)
	var punch := sound.get_node("punch") as AudioStreamPlayer
	var kick := sound.get_node("kick") as AudioStreamPlayer
	_expect(punch.volume_db > -18.0 and kick.volume_db >= punch.volume_db, "contacts cut through the score")
	for id in ["heavy_hit", "boss_hit", "ko_pop", "ko_blast", "ko_stamp", "ko_reward"]:
		var player := sound.get_node_or_null(id) as AudioStreamPlayer
		if player == null:
			_expect(false, "missing combat sound " + id)
			continue
		_expect(player.bus == &"Combat", id + " follows effects volume")
		sound.cue(id)
		_expect(player.playing, id + " plays")
		if id == "ko_blast":
			_expect(player.stream.get_length() > 0.4 and player.stream.get_length() < 0.52,
				"the final blast tails off before the victory cue")
			_expect(player.volume_db > sound.get_node("ko_pop").volume_db, "the final blast leads the chain")
		sound.set_paused(true)
		_expect(player.stream_paused, id + " pauses with the game")
		sound.set_paused(false)
		sound.set_quiet(true)
		sound.cue(id)
		_expect(not player.playing, id + " obeys mute")
		sound.set_quiet(false)
	sound.queue_free()


func _test_route_music() -> void:
	var sound := Sound.new()
	root.add_child(sound)
	var music := sound.get_node("Music") as AudioStreamPlayer
	var ambience := sound.get_node("Ambience") as AudioStreamPlayer
	var previous_scores: Array[AudioStreamSynchronized] = []
	_expect(Route.ORDER.size() == 31 and Route.STOPS.size() == ROUTE_MUSIC.size(),
		"the music map covers all 31 stops on the actual route")
	for id: int in Route.ORDER:
		var stop: Dictionary = Route.STOPS[id]
		var expected: Array = ROUTE_MUSIC[id]
		var location: String = expected[0]
		var track: String = expected[1]
		var chapter: int = stop.chapter
		var mode: String = stop.get("music", stop.type)
		var main_path := PERITUNE + track + ".ogg"
		var is_boss: bool = stop.type == "boss"
		var entry_ms := Time.get_ticks_msec()
		sound.set_scene(chapter, mode)
		_expect(ambience.playing and ambience.stream.resource_path == "res://assets/audio/%s_ambience.ogg" % location,
			"%s uses its local ambience" % location)
		if is_boss:
			var intro := music.stream as AudioStreamOggVorbis
			_expect(intro != null and music.playing and not intro.loop
				and absf(intro.get_length() - 1.5) < 0.08
				and intro.resource_path == "res://assets/audio/%s_intro.ogg" % location,
				"%s opens with its own 1.5-second intro" % location)
			if intro == null:
				continue
			if location == "market":
				await _test_natural_boss_intro(music, intro, entry_ms)
			else:
				await _end_clip(music)
			entry_ms = Time.get_ticks_msec()
		await create_timer(0.08).timeout
		_expect(_at_bar(music, expected[2], track, entry_ms), "%s enters on bar %d of %s" % [location, expected[2], track])
		var active_stream := music.stream
		var score := active_stream as AudioStreamSynchronized
		if stop.type == "rest":
			var rest := active_stream as AudioStreamOggVorbis
			_expect(rest != null and rest.loop and rest.resource_path == main_path,
				"%s keeps Chinatown looping during supply" % location)
		else:
			_expect(_has_matched_stems(score, track), "%s uses the matched %s score and accents" % [location, track])
			if score == null or score.stream_count != 3:
				continue
			_expect(score not in previous_scores, "%s keeps separate adaptive levels" % location)
			previous_scores.append(score)
			if is_boss:
				_expect(score.get_sync_stream_volume(0) == -12.0 and score.get_sync_stream_volume(1) == -14.0,
					"%s opens Rapid5 at its calibrated gain and tier one rhythm" % location)
			else:
				_test_street_mix(sound, music, score, Station.new(id).waves.size(), location, track)
		var retry_ms := Time.get_ticks_msec()
		sound.set_scene(chapter, mode, true)
		await create_timer(0.08).timeout
		_expect(music.stream == active_stream and _at_bar(music, expected[3], track, retry_ms),
			"%s retries directly on bar %d" % [location, expected[3]])
		if score != null:
			_expect(score.get_sync_stream_volume(1) == (-14.0 if is_boss else -80.0)
				and score.get_sync_stream_volume(2) == -80.0,
				"%s retry restores the original mix" % location)
		else:
			_expect(is_equal_approx(music.volume_db, -18.0), "%s sets the rest score at its calibrated gain" % location)
	sound.queue_free()


func _test_street_mix(sound: Node, music: AudioStreamPlayer, score: AudioStreamSynchronized,
	wave_count: int, location: String, track: String) -> void:
	var transport := music.get_stream_playback()
	var position := music.get_playback_position()
	var master_trim_db := -6.0 if track == "battle_fun" else -11.0
	_expect(score.get_sync_stream_volume(0) == master_trim_db - 4.0
		and score.get_sync_stream_volume(1) == -80.0, "%s arrives quietly before any encounter" % location)
	sound.set_street_mix(true, 0, 1.0, 0.10, false, wave_count)
	_expect(score.get_sync_stream_volume(0) > master_trim_db - 4.0
		and score.get_sync_stream_volume(0) < master_trim_db, "%s ramps the score when a wave enters" % location)
	sound.set_street_mix(true, 0, 1.0, 0.5, false, wave_count)
	_expect(score.get_sync_stream_volume(0) == master_trim_db and score.get_sync_stream_volume(1) == (0.0 if wave_count == 1 else -14.0),
		"%s plays final-wave rhythm immediately only for a solo wave" % location)
	sound.set_street_mix(false, 1, 1.0, 0.5, false, wave_count)
	_expect(score.get_sync_stream_volume(0) == master_trim_db - 4.0 and score.get_sync_stream_volume(1) == -80.0,
		"%s returns to the walking mix between waves" % location)
	if wave_count > 1:
		sound.set_street_mix(true, wave_count - 2, 0.25, 0.5, false, wave_count)
		_expect(score.get_sync_stream_volume(1) == -8.0 and score.get_sync_stream_volume(2) == -80.0,
			"%s builds rhythm and keeps the pulse quiet at 25%% HP" % location)
		sound.set_street_mix(true, wave_count - 2, 0.24, 0.5, true, wave_count)
		_expect(score.get_sync_stream_volume(1) == 0.0 and score.get_sync_stream_volume(2) == 0.0,
			"%s builds to full rhythm for an elite and adds the low-health pulse" % location)
	else:
		sound.set_street_mix(true, 0, 0.24, 0.5, false, wave_count)
		_expect(score.get_sync_stream_volume(2) == 0.0, "the bridge duel adds the low-health pulse")
	sound.set_street_mix(true, wave_count - 1, 0.30, 0.5, false, wave_count)
	_expect(score.get_sync_stream_volume(1) == 0.0 and score.get_sync_stream_volume(2) == 0.0,
		"%s reaches full rhythm on wave %d and sustains the pulse at 30%% HP" % [location, wave_count])
	sound.set_street_mix(false, wave_count, 0.35, 0.5, false, wave_count)
	_expect(score.get_sync_stream_volume(2) == -80.0 and music.get_stream_playback() == transport
		and music.get_playback_position() >= position, "%s releases the pulse at 35%% and never seeks for wave or health changes" % location)


func _test_station_transport() -> void:
	var sound := Sound.new()
	root.add_child(sound)
	sound.set_scene(1, "station")
	var music := sound.get_node("Music") as AudioStreamPlayer
	var station := music.stream as AudioStreamSynchronized
	if station == null or station.stream_count != 3:
		_expect(false, "the station opens with Battle Fun")
		sound.queue_free()
		return
	await create_timer(0.25).timeout
	var wave_count := Station.new().waves.size()
	sound.set_street_mix(true, wave_count - 1, 0.24, 0.5, false, wave_count)
	var playback := music.get_stream_playback()
	var position := music.get_playback_position()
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
	sound.cue("station_won")
	var victory := sound.get_node("station_won") as AudioStreamPlayer
	_expect(victory.playing and is_equal_approx(full_volume - music.volume_db, 3.0)
		and music.get_stream_playback() == playback, "street victory ducks the continuing Battle Fun score")
	sound.set_scene(1, "lost")
	sound.cue("lost")
	var loss := sound.get_node("lost") as AudioStreamPlayer
	await create_timer(0.20).timeout
	_expect(not music.playing and loss.playing and absf(loss.stream.get_length() - 2.0) < 0.08,
		"defeat fades the score under a two-second stinger")
	var retry_ms := Time.get_ticks_msec()
	sound.set_scene(1, "station", true)
	await create_timer(0.12).timeout
	_expect(music.get_stream_playback() != playback and _at_bar(music, 4, "battle_fun", retry_ms)
		and station.get_sync_stream_volume(1) == -80.0 and station.get_sync_stream_volume(2) == -80.0
		and not loss.playing and not victory.playing, "retry resets the station transport, accent, pulse and cues")
	music.seek(station.get_length() - 0.05)
	await create_timer(0.25).timeout
	_expect(music.playing and music.get_playback_position() < 0.5, "Battle Fun wraps at the shared loop seam")
	sound.queue_free()


func _test_shop_mix() -> void:
	var sound := Sound.new()
	root.add_child(sound)
	var music := sound.get_node("Music") as AudioStreamPlayer
	var ambience := sound.get_node("Ambience") as AudioStreamPlayer
	for chapter in [1, 2]:
		var mode := "river" if chapter == 1 else "dinghe"
		sound.set_scene(chapter, mode)
		await create_timer(0.24).timeout
		var playback := music.get_stream_playback()
		var position := music.get_playback_position()
		var rest_score := music.stream
		var location_ambience := ambience.stream
		sound.set_shop_open(true)
		_expect(is_equal_approx(music.volume_db, -21.0) and music.get_stream_playback() == playback,
			"%s ducks Chinatown by 3 dB when shopping" % mode)
		await create_timer(0.20).timeout
		sound.set_shop_open(false)
		_expect(is_equal_approx(music.volume_db, -18.0) and music.get_playback_position() > position
			and music.get_stream_playback() == playback, "%s restores the continuing score" % mode)
		sound.set_shop_open(true)
		var return_stop := "park" if chapter == 1 else mode
		var retry_ms := Time.get_ticks_msec()
		sound.set_scene(chapter, return_stop, true)
		await create_timer(0.08).timeout
		_expect(music.stream == rest_score and (ambience.stream == location_ambience) == (chapter == 2)
			and ambience.playing and is_equal_approx(music.volume_db, -18.0)
			and _at_bar(music, 8 if chapter == 1 else 12, "chinatown", retry_ms),
			"returning to %s clears shop ducking and starts its retry phrase and ambience" % return_stop)
	sound.queue_free()


func _test_boss_cues() -> void:
	var sound := Sound.new()
	root.add_child(sound)
	var music := sound.get_node("Music") as AudioStreamPlayer
	for id: int in Route.ORDER:
		var stop: Dictionary = Route.STOPS[id]
		if stop.type != "boss":
			continue
		var location: String = ROUTE_MUSIC[id][0]
		var mode: String = stop.get("music", stop.type)
		var chapter: int = stop.chapter
		sound.set_scene(chapter, mode, true)
		var score := music.stream as AudioStreamSynchronized
		if score == null or score.stream_count != 3:
			_expect(false, "%s can immediately retry into the boss score" % location)
			continue
		await create_timer(0.10).timeout
		var playback := music.get_stream_playback()
		var position := music.get_playback_position()
		if id == 18:
			for move in ["jab", "counter", "horn_charge", "hundred_fists"]:
				var key := "chapter_boss_" + String(move)
				var bell := sound.get_node_or_null(key) as AudioStreamPlayer
				sound.cue(key)
				_expect(bell != null and bell.playing and bell.bus == &"Combat", move + " has an audible warning")
		if WARNINGS.has(location):
			var warning := sound.get_node(WARNINGS[location]) as AudioStreamPlayer
			sound.cue(String(warning.name))
			_expect(warning.playing and warning.bus == &"Combat", "%s plays its own warning on Combat" % location)
		sound.set_boss_mix(true, true, 0.24, 0.5)
		_expect(score.get_sync_stream_volume(1) == -3.0 and score.get_sync_stream_volume(2) == 0.0
			and music.get_stream_playback() == playback and music.get_playback_position() >= position,
			"%s adds rage and low health without restarting the score" % location)
		_expect(is_equal_approx(music.volume_db, -9.0), "%s ducks 5 dB during an ultimate warning" % location)
		sound.set_boss_mix(true, false, 0.30, 0.2)
		_expect(is_equal_approx(music.volume_db, -6.5) and score.get_sync_stream_volume(2) == 0.0,
			"%s restores warning volume gradually and sustains pulse at 30%% HP" % location)
		sound.set_boss_mix(true, false, 0.35, 0.2)
		_expect(is_equal_approx(music.volume_db, -4.0) and score.get_sync_stream_volume(2) < -20.0,
			"%s restores full volume in 0.4 seconds and starts fading pulse at 35%% HP" % location)
		sound.set_boss_mix(true, false, 0.35, 0.20)
		_expect(score.get_sync_stream_volume(2) == -80.0, "%s finishes fading the heartbeat" % location)
		sound.boss_victory()
		var victory := sound.get_node(location + "_victory") as AudioStreamPlayer
		var fanfare := victory.stream as AudioStreamOggVorbis
		_expect(victory.playing and fanfare != null and not fanfare.loop and victory.bus == &"Music"
			and fanfare.resource_path == "res://assets/audio/%s_victory.ogg" % location,
			"%s plays its own victory phrase on Music" % location)
		var next_chapter := 3 if location == "executive" else 1
		sound.set_scene(next_chapter, "fight" if next_chapter == 3 else "park")
		_expect(victory.playing and music.playing and music.volume_db <= -80.0,
			"%s's victory survives the exit while the next score starts inaudibly" % location)
		await create_timer(0.25).timeout
		_expect(victory.playing and music.playing and music.volume_db <= -80.0,
			"%s keeps the arriving score inaudible throughout the victory phrase" % location)
		if location == "executive":
			_expect(_has_matched_stems(music.stream as AudioStreamSynchronized, "cyberpunk_city"),
				"leaving the executive starts the Mitsukoshi score")
			await _end_clip(victory)
			await create_timer(0.42).timeout
			_expect(not victory.playing and music.playing and is_equal_approx(music.volume_db, -4.0),
				"the arriving score restores its full volume after the victory")
		sound.set_scene(chapter, mode, true)
		sound.set_boss_mix(true, true, 0.20, 0.5)
		sound.set_scene(chapter, "lost")
		sound.cue("lost")
		await create_timer(0.20).timeout
		var loss := sound.get_node("lost") as AudioStreamPlayer
		_expect(loss.playing and not music.playing, "%s fades into the loss stinger" % location)
		var retry_ms := Time.get_ticks_msec()
		sound.set_scene(chapter, mode, true)
		await create_timer(0.08).timeout
		_expect(music.stream == score and _at_bar(music, ROUTE_MUSIC[id][3], "rapid5", retry_ms)
			and score.get_sync_stream_volume(1) == -14.0 and score.get_sync_stream_volume(2) == -80.0
			and not loss.playing and not victory.playing and is_equal_approx(music.volume_db, -4.0),
			"%s retry clears rage, heartbeat, ducking and stingers" % location)
	sound.queue_free()


func _test_crane_reprise() -> void:
	var sound := Sound.new()
	root.add_child(sound)
	var music := sound.get_node("Music") as AudioStreamPlayer
	var reprise := sound.get_node_or_null("crane_reprise") as AudioStreamPlayer
	_expect(reprise != null and reprise.bus == &"Music"
		and reprise.stream.resource_path == PERITUNE + "crane_reprise.ogg",
		"the crane has a Battle Fun reprise on the Music bus")
	if reprise == null:
		sound.queue_free()
		return
	var clip := reprise.stream as AudioStreamOggVorbis
	_expect(clip != null and not clip.loop and absf(clip.get_length() - 960.0 / 148.0) <= 0.04,
		"the reprise plays for four bars of Battle Fun")
	sound.set_scene(8, "boss")
	var intro := music.stream
	sound.set_paused(true)
	sound.set_chapter_boss_mix(3, true, 0.24, 0.5)
	await create_timer(0.20).timeout
	_expect(music.stream == intro and music.stream_paused and not reprise.playing,
		"paused entrance holds the pending reprise")
	sound.set_paused(false)
	await _end_clip(music)
	await create_timer(0.20).timeout
	var score := music.stream as AudioStreamSynchronized
	var playback := music.get_stream_playback()
	if score == null or score.stream_count != 3:
		_expect(false, "crane intro continues to Rapid5")
		sound.queue_free()
		return
	_expect(reprise.playing and is_equal_approx(reprise.volume_db, -9.0) and is_equal_approx(music.volume_db, -9.0)
		and score.get_sync_stream_volume(0) < -40.0 and score.get_sync_stream_volume(1) < -35.0
		and score.get_sync_stream_volume(2) == 0.0,
		"tier three crossfades to the reprise and keeps the shared heartbeat and warning duck")
	sound.set_quiet(true)
	var position := music.get_playback_position()
	var reprise_playback := reprise.get_stream_playback()
	await create_timer(0.20).timeout
	_expect(music.get_stream_playback() == playback and music.get_playback_position() > position and reprise.playing,
		"Rapid5 continues underneath the muted reprise")
	sound.set_paused(true)
	await create_timer(0.08).timeout
	var reprise_position := reprise.get_playback_position()
	await create_timer(0.15).timeout
	var paused_position := reprise.get_playback_position()
	_expect(reprise.stream_paused and absf(reprise_position - paused_position) < 0.04,
		"pause holds the reprise at its current position (%.3f to %.3f)" % [reprise_position, paused_position])
	sound.set_quiet(false)
	sound.set_paused(false)
	sound.set_chapter_boss_mix(3, false, 0.30, 0.5)
	_expect(reprise.get_stream_playback() == reprise_playback, "remaining in tier three does not restart the reprise")
	await _end_clip(reprise)
	await create_timer(0.23).timeout
	sound.set_chapter_boss_mix(3, false, 0.35, 0.5)
	_expect(not reprise.playing and music.get_stream_playback() == playback
		and is_equal_approx(score.get_sync_stream_volume(0), -12.0) and is_equal_approx(score.get_sync_stream_volume(1), 0.0)
		and score.get_sync_stream_volume(2) == -80.0 and is_equal_approx(music.volume_db, -4.0),
		"Rapid5 restores tier three rhythm at the continuing position after the one-shot")
	var retry_ms := Time.get_ticks_msec()
	sound.set_scene(8, "boss", true)
	await create_timer(0.08).timeout
	_expect(music.stream == score and _at_bar(music, 76, "rapid5", retry_ms) and not reprise.playing
		and score.get_sync_stream_volume(1) == -14.0 and score.get_sync_stream_volume(2) == -80.0,
		"crane retry resets the reprise and begins at the tier one mix")
	sound.set_chapter_boss_mix(3, false, 1.0, 0.5)
	_expect(reprise.playing, "a new tier three can trigger the reprise after retry")
	sound.set_scene(1, "title")
	await create_timer(0.20).timeout
	_expect(not reprise.playing and not music.playing, "restarting clears both reprise and boss transport")
	sound.set_scene(8, "boss")
	sound.set_chapter_boss_mix(3, false, 1.0, 0.5)
	intro = music.stream
	await create_timer(0.08).timeout
	music.seek(intro.get_length() - 0.08)
	sound.set_scene(1, "station")
	await create_timer(0.30).timeout
	_expect(not reprise.playing and _has_matched_stems(music.stream as AudioStreamSynchronized, "battle_fun"),
		"leaving the crane entrance cancels the queued battle and reprise")
	sound.set_scene(8, "boss", true)
	sound.set_chapter_boss_mix(3, false, 1.0, 0.5)
	await create_timer(0.24).timeout
	_expect(reprise.playing and reprise.get_playback_position() > 0.0 and is_equal_approx(reprise.volume_db, -4.0),
		"the reprise is audible before the crane loss")
	var outgoing := reprise.get_stream_playback()
	var exit_db := reprise.volume_db
	sound.set_paused(true)
	sound.set_scene(8, "lost")
	sound.cue("lost")
	await _test_reprise_fade(sound, reprise, outgoing, exit_db, "crane loss", true)
	_expect((sound.get_node("lost") as AudioStreamPlayer).playing, "the loss stinger plays after resuming the exit fade")
	sound.set_scene(8, "boss", true)
	sound.set_chapter_boss_mix(3, false, 1.0, 0.5)
	await create_timer(0.08).timeout
	_expect(reprise.playing and reprise.volume_db > -25.0 and reprise.volume_db < -4.0,
		"the reprise is still blending in when the boss fanfare is requested")
	outgoing = reprise.get_stream_playback()
	exit_db = reprise.volume_db
	sound.boss_victory()
	_expect((sound.get_node("crane_victory") as AudioStreamPlayer).playing, "boss victory starts its fanfare while the reprise fades")
	await _test_reprise_fade(sound, reprise, outgoing, exit_db, "boss fanfare")
	sound.queue_free()


func _test_reprise_fade(sound: Node, reprise: AudioStreamPlayer, playback: AudioStreamPlayback,
	exit_db: float, transition: String, paused: bool = false) -> void:
	_expect((reprise.playing or reprise.stream_paused) and reprise.get_stream_playback() == playback
		and is_equal_approx(reprise.volume_db, exit_db), "%s preserves the audible reprise and its gain at transition" % transition)
	if paused:
		await create_timer(0.20).timeout
		_expect(reprise.stream_paused and reprise.get_stream_playback() == playback
			and is_equal_approx(reprise.volume_db, exit_db), "%s holds the fade while paused" % transition)
		sound.set_paused(false)
	await create_timer(0.07).timeout
	_expect(reprise.playing and reprise.volume_db < exit_db and reprise.get_stream_playback() == playback,
		"%s fades the same reprise playback" % transition)
	await create_timer(0.16).timeout
	_expect(not reprise.playing, "%s stops the reprise after fading" % transition)


func _at_bar(player: AudioStreamPlayer, bar: int, track: String, start_ms: int) -> bool:
	var elapsed_seconds := (Time.get_ticks_msec() - start_ms) / 1000.0
	var expected_seconds: float = bar * 240.0 / BPM[track] + elapsed_seconds
	return player.playing and absf(player.get_playback_position() - expected_seconds) < BAR_TOLERANCE_SECONDS


func _has_matched_stems(score: AudioStreamSynchronized, track: String) -> bool:
	if score == null or score.stream_count != 3:
		return false
	for i in score.stream_count:
		var stem := score.get_sync_stream(i) as AudioStreamOggVorbis
		var suffix: String = ["", "_accent", "_pulse"][i]
		if stem == null or not stem.loop or not is_equal_approx(stem.get_length(), score.get_length()) \
				or stem.resource_path != PERITUNE + track + suffix + ".ogg":
			return false
	return true


func _test_natural_boss_intro(player: AudioStreamPlayer, intro: AudioStreamOggVorbis, start_ms: int) -> void:
	# Keep the intro playback so its final decoded position can be checked after
	# the player has already switched to Rapid5.
	var playback := player.get_stream_playback()
	await create_timer(1.20).timeout
	_expect(player.stream == intro and player.playing and player.get_playback_position() > 0.95,
		"the market's entrance plays into its last quarter without an early handoff")
	while player.stream == intro and Time.get_ticks_msec() - start_ms < 2200:
		await process_frame
	_expect(playback != null and not playback.is_playing()
		and absf(playback.get_playback_position() - intro.get_length()) < 0.005
		and _has_matched_stems(player.stream as AudioStreamSynchronized, "rapid5"),
		"the market's intro plays through its final samples before Rapid5 starts")


func _end_clip(player: AudioStreamPlayer) -> void:
	var clip := player.stream
	await create_timer(0.05).timeout
	if player.stream != clip or not player.playing:
		return
	player.seek(clip.get_length() - 0.08)
	var deadline := Time.get_ticks_msec() + 1800
	while player.playing and player.stream == clip and Time.get_ticks_msec() < deadline:
		await process_frame


func _test_ending_music() -> void:
	var sound := Sound.new()
	root.add_child(sound)
	var music := sound.get_node("Music") as AudioStreamPlayer
	sound.set_scene(8, "boss", true)
	sound.set_chapter_boss_mix(3, true, 0.10, 0.5)
	var reprise := sound.get_node("crane_reprise") as AudioStreamPlayer
	await create_timer(0.24).timeout
	_expect(reprise.playing and reprise.get_playback_position() > 0.0 and is_equal_approx(reprise.volume_db, -9.0),
		"the reprise is audible under the warning before final victory")
	var outgoing := reprise.get_stream_playback()
	var exit_db := reprise.volume_db
	sound.set_scene(8, "won")
	var fanfare := music.stream as AudioStreamOggVorbis
	_expect(fanfare != null and not fanfare.loop and absf(fanfare.get_length() - 3.0) < 0.08,
		"final victory starts the crane's three-second fanfare")
	if fanfare == null:
		sound.queue_free()
		return
	await _test_reprise_fade(sound, reprise, outgoing, exit_db, "final victory")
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
	var playback := music.get_stream_playback()
	sound.set_paused(true)
	# A long transition frame can expire a SceneTree timer before the next audio mix.
	deadline = Time.get_ticks_msec() + 100
	while Time.get_ticks_msec() < deadline:
		await process_frame
	var position := music.get_playback_position()
	deadline = Time.get_ticks_msec() + 180
	while Time.get_ticks_msec() < deadline:
		await process_frame
	_expect(music.stream_paused and is_equal_approx(music.get_playback_position(), position),
		"pausing during the ending holds the original position")
	sound.set_paused(false)
	deadline = Time.get_ticks_msec() + 800
	while music.get_playback_position() <= position and Time.get_ticks_msec() < deadline:
		await process_frame
	_expect(not music.stream_paused and music.get_stream_playback() == playback
		and music.get_playback_position() > position, "the same ending playback resumes without restarting")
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
	_expect(station != null and station.stream_count == 3 and music.playing
		and station.get_sync_stream_volume(1) < -70.0 and station.get_sync_stream_volume(2) < -70.0,
		"restarting during the fanfare clears the ending queue and resets station layers")
	sound.queue_free()


func _test_volume_controls() -> void:
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	preload("res://tests/test_game.gd").mount(root, main)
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

	var team_sounds: Dictionary[int, bool] = {}
	for id: String in ["team_call", "team_pitch", "team_impact"]:
		var player := sound.get_node_or_null(id) as AudioStreamPlayer
		sound.cue(id)
		_expect(player != null and player.playing and player.bus == &"Combat",
			"%s plays through the combat volume control" % id)
		if player == null:
			continue
		var clip := player.stream as AudioStreamWAV
		_expect(clip.loop_mode == AudioStreamWAV.LOOP_DISABLED and clip.get_length() > 0.0,
			"%s ends on its own" % id)
		team_sounds[hash(clip.data)] = true
		sound.set_paused(true)
		_expect(player.stream_paused, "%s pauses with the action" % id)
		sound.set_paused(false)
		sound.set_quiet(true)
		sound.cue(id)
		_expect(not player.playing, "%s stops and stays silent while muted" % id)
		sound.set_quiet(false)
	_expect(team_sounds.size() == 3, "call, pitch and contact have distinct sounds")

	var hit := sound.get_node("punch") as AudioStreamPlayer
	var kick := sound.get_node("kick") as AudioStreamPlayer
	for impact: AudioStreamPlayer in [hit, kick, sound.get_node("ko_pop")]:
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
