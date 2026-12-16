extends SceneTree

const Sound = preload("res://sound.gd")
var failures := 0


func _initialize() -> void:
	await process_frame
	var sound := Sound.new()
	root.add_child(sound)
	if not await _test_booth(sound):
		failures += 1
	sound.set_scene(1, "title", true)
	await create_timer(0.15).timeout
	sound.queue_free()
	await process_frame
	print("Egg audio: %d failures" % failures)
	quit(int(failures > 0))


func _test_booth(sound: Sound) -> bool:
	sound.set_scene(1, "station")
	var music := sound.get_node("Music") as AudioStreamPlayer
	var ambience := sound.get_node("Ambience") as AudioStreamPlayer
	var station := music.stream
	var street := ambience.stream
	await create_timer(0.08).timeout
	sound.set_volume(3, 0)
	sound.egg_music(4)
	await create_timer(0.08).timeout
	var score := music.stream as AudioStreamSynchronized
	_expect(music.playing and score != null and score != station and music.bus == &"Music", "booth music")
	_expect(ambience.playing and ambience.stream != street and ambience.bus == &"Ambience", "market crowd")
	_expect(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Ambience")), "keep ambience setting")
	sound.set_volume(3, 100)
	if score == null:
		return false
	var playback := music.get_stream_playback()
	_expect(score.get_sync_stream(0).loop and score.get_sync_stream(1).loop and ambience.stream.loop, "loops")
	_expect(is_equal_approx(score.get_sync_stream(0).get_length(), score.get_sync_stream(1).get_length()), "matched loop length")
	_expect(score.get_sync_stream_volume(1) <= -70, "no extra drums before five")
	sound.egg_music(5)
	_expect(score.get_sync_stream_volume(1) > -10, "drums at five")
	sound.egg_music(7)
	_expect(music.pitch_scale == 1.0, "normal tempo at seven")
	sound.egg_music(8)
	_expect(music.pitch_scale > 1.0 and music.get_stream_playback() == playback, "faster without restarting at eight")
	sound.egg_music(8, true)
	_expect(music.stream_paused and ambience.stream_paused, "pause both loops")
	sound.egg_music(0)
	_expect(music.playing and music.pitch_scale == 1.0 and score.get_sync_stream_volume(1) <= -70, "combo reset")
	var bursts := []
	for id in ["egg_0", "egg_1", "egg_2", "egg_3", "egg_warn", "egg_tick", "egg_miss", "egg_bear", "egg_perfect"]:
		sound.cue(id)
		var effect := sound.get_node_or_null(id) as AudioStreamPlayer
		_expect(effect != null and effect.playing and effect.bus == &"Combat", id)
		if effect != null:
			_expect(effect.stream.data not in bursts, id + " is distinct")
			bursts.append(effect.stream.data)
	await create_timer(0.08).timeout
	sound.set_quiet(true)
	sound.cue("egg_tick")
	_expect(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Game")), "mute game mix")
	var tick := sound.get_node_or_null("egg_tick") as AudioStreamPlayer
	_expect(tick != null and not tick.playing, "suppress muted countdown")
	sound.set_quiet(false)
	sound.egg_music(9, true)
	sound.egg_stop()
	await create_timer(0.08).timeout
	_expect(music.playing and music.stream == station and music.pitch_scale == 1.0, "return to menu music")
	_expect(ambience.playing and ambience.stream == street, "restore station ambience")
	return true


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
