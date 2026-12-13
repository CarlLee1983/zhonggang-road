extends SceneTree

const Race = preload("res://race.gd")
const RaceAudio = preload("res://race_audio.gd")

var _failures := 0


func _initialize() -> void:
	await process_frame
	var audio := RaceAudio.new()
	root.add_child(audio)
	for scenario in [_test_engine, _test_drift, _test_cues, _test_pause]:
		if not await scenario.call(audio):
			_failures += 1
		audio.stop()
		await create_timer(0.15).timeout
	audio.queue_free()
	await process_frame
	print("Race audio: %d failures" % _failures)
	quit(int(_failures > 0))


func _test_engine(audio: RaceAudio) -> bool:
	var race := Race.new()
	race.mode = "race"
	race.p = {"v": Race.V * 0.16, "drift": 0.0, "turbo": 0.0}
	audio.update(race, false)
	var engine := audio.get_node_or_null("Engine") as AudioStreamPlayer
	if engine == null:
		return false
	_expect(engine.playing and engine.bus == &"Ambience", "engine plays through Ambience")
	await create_timer(0.06).timeout
	var low := engine.pitch_scale
	race.p.v = Race.V * 0.25
	audio.update(race, false)
	var high := engine.pitch_scale
	_expect(high > low, "engine revs rise through first gear")
	race.p.v = Race.V * 0.27
	audio.update(race, false)
	_expect(engine.pitch_scale < high, "engine revs drop after upshift")
	audio.stop()
	_expect(not engine.playing, "leaving stops the engine")
	return true


func _test_drift(audio: RaceAudio) -> bool:
	var race := Race.new()
	race.mode = "race"
	race.p = {"v": Race.V * 0.6, "drift": 0.0, "turbo": 0.0}
	audio.update(race, false)
	var tire := audio.get_node_or_null("Tire") as AudioStreamPlayer
	_expect(tire != null, "tire audio layer exists")
	if tire == null:
		return true
	await create_timer(0.06).timeout
	var coast := tire.volume_db
	race.p.drift = -1.0
	audio.update(race, false)
	_expect(tire.playing and tire.volume_db > coast, "sliding makes the tire layer audible")
	race.p.drift = 0.0
	audio.update(race, false)
	_expect(tire.volume_db <= coast, "straightening quiets the tire layer")
	audio.stop()
	_expect(not tire.playing, "leaving stops the tire loop")
	return true


func _test_cues(audio: RaceAudio) -> bool:
	var race := Race.new()
	race.mode = "count"
	race.events.assign(["tick"])
	audio.update(race, false)
	var tick := audio.get_node_or_null("tick") as AudioStreamPlayer
	_expect(tick != null and tick.playing and tick.bus == &"Combat", "countdown tick plays on Combat")
	await create_timer(0.06).timeout

	race.mode = "race"
	race.p = {"v": 15.0, "drift": 0.0, "turbo": 0.0}
	race.events.assign(["go", "charge", "turbo", "tea", "bump", "pass", "lap"])
	audio.update(race, false)
	for event in race.events:
		var cue := audio.get_node_or_null(event) as AudioStreamPlayer
		_expect(cue != null and cue.playing, "plays %s cue" % event)
	await create_timer(0.08).timeout

	race.mode = "finish"
	race.events.assign(["lap", "finish", "win"])
	audio.update(race, false)
	var engine := audio.get_node("Engine") as AudioStreamPlayer
	var lap := audio.get_node_or_null("lap") as AudioStreamPlayer
	var finish := audio.get_node_or_null("finish") as AudioStreamPlayer
	var win := audio.get_node_or_null("win") as AudioStreamPlayer
	_expect(not engine.playing, "finishing silences the road")
	_expect(win != null and win.playing and lap != null and not lap.playing
		and finish != null and not finish.playing, "win plays a single final fanfare")


	# Feed the same finish events again after the cue has completed.
	await create_timer(1.2).timeout
	_expect(win != null and not win.playing, "the result finishes naturally")
	audio.update(race, false)
	_expect(win != null and not win.playing, "the result plays only once")
	return true


func _test_pause(audio: RaceAudio) -> bool:
	var race := Race.new()
	race.mode = "race"
	race.p = {"v": 15.0, "drift": 0.0, "turbo": 0.0}
	race.events.assign(["tea"])
	audio.update(race, false)
	var engine := audio.get_node("Engine") as AudioStreamPlayer
	var tea := audio.get_node("tea") as AudioStreamPlayer
	var bump := audio.get_node("bump") as AudioStreamPlayer
	await create_timer(0.06).timeout

	var game_bus := AudioServer.get_bus_index(&"Game")
	var original_mute := AudioServer.is_bus_mute(game_bus)
	AudioServer.set_bus_mute(game_bus, true)
	race.events.assign(["bump"])
	audio.update(race, true)
	_expect(engine.stream_paused and tea.stream_paused, "pause suspends the engine and in-flight cue")
	_expect(not bump.playing, "pause suppresses new cues")
	race.events.clear()
	audio.update(race, false)
	_expect(engine.playing and not engine.stream_paused and tea.playing and not tea.stream_paused,
		"resume continues the engine and in-flight cue")
	await create_timer(0.06).timeout
	audio.stop()
	_expect(not engine.playing and not tea.playing, "leaving stops road audio and cues")
	_expect(AudioServer.is_bus_mute(game_bus), "race audio preserves game mute")
	AudioServer.set_bus_mute(game_bus, original_mute)
	return true


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		push_error(label)
