extends SceneTree

# Optional argument: split pack directory, with core.pck supplied as --main-pack.
var _packs := OS.get_cmdline_user_args()


func _initialize() -> void:
	await process_frame
	if not _mount("shared") or not _mount("chapter_01"):
		quit(1)
		return
	var sound = load("res://sound.gd").new()
	root.add_child(sound)
	var passed := await _test_audio(sound)
	sound.set_scene(1, "title", true)
	await create_timer(0.25).timeout
	sound.queue_free()
	await process_frame
	quit(0 if passed else 1)


func _mount(name: String) -> bool:
	if _packs.is_empty() or ProjectSettings.load_resource_pack(_packs[0].path_join(name + ".pck")):
		return true
	push_error("Cannot mount " + name)
	return false


func _test_audio(sound: Node) -> bool:
	sound.set_scene(1, "station")
	var ambience := sound.get_node("Ambience") as AudioStreamPlayer
	if ambience.stream == null or ambience.stream.resource_path != "res://assets/audio/station_ambience.ogg":
		push_error("Station ambience did not start")
		return false
	for file in ["sogo_ambience", "crane_intro", "ending_score", "ending_coda"]:
		if ResourceLoader.has_cached("res://assets/audio/%s.ogg" % file):
			push_error("Station loaded later audio: " + file)
			return false
	sound.set_street_mix(false, 0, 1.0, 1.0, false, 12)
	sound.cue("station_parcel")
	await create_timer(0.1).timeout
	if not _mount("city") or not _mount("deferred"):
		return false
	sound.set_scene(1, "museum")
	var music := sound.get_node("Music") as AudioStreamPlayer
	if music.stream == null or music.stream.resource_path != "res://assets/audio/museum_intro.ogg":
		push_error("Museum boss intro did not load")
		return false
	await create_timer(0.5).timeout
	for file in ["station_ambience", "peritune/battle_fun", "peritune/battle_fun_accent", "peritune/battle_fun_pulse"]:
		if ResourceLoader.has_cached("res://assets/audio/%s.ogg" % file):
			push_error("Museum retained station audio: " + file)
			return false
	if not _mount("late_shared") or not _mount("chapter_02"):
		return false
	sound.set_scene(2, "sogo")
	if ambience.stream == null or ambience.stream.resource_path != "res://assets/audio/sogo_ambience.ogg":
		push_error("SOGO ambience did not load on entry")
		return false
	await create_timer(0.5).timeout
	for file in ["station_ambience.ogg", "station_foley/pa.wav", "station_foley/parcel.wav",
			"museum_ambience.ogg", "museum_intro.ogg", "museum_victory.ogg"]:
		if ResourceLoader.has_cached("res://assets/audio/" + file):
			push_error("Chapter 2 retained chapter 1 audio: " + file)
			return false
	sound.set_scene(1, "museum")
	if not music.playing or music.stream.resource_path != "res://assets/audio/museum_intro.ogg" \
			or not ambience.playing or ambience.stream.resource_path != "res://assets/audio/museum_ambience.ogg":
		push_error("Revisiting museum did not restore its intro and ambience")
		return false
	if not _mount("chapter_08"):
		return false
	sound.set_scene(8, "boss")
	var reprise := sound.get_node("crane_reprise") as AudioStreamPlayer
	if reprise.stream == null or ResourceLoader.has_cached("res://assets/audio/ending_score.ogg"):
		push_error("Crane needs its reprise before the ending pack")
		return false
	await create_timer(0.1).timeout
	if not _mount("ending"):
		return false
	sound.set_scene(8, "won")
	for file in ["ending_score", "ending_coda"]:
		if not ResourceLoader.has_cached("res://assets/audio/%s.ogg" % file):
			push_error("Missing ending audio: " + file)
			return false
	sound.set_scene(1, "title", true)
	await create_timer(0.5).timeout
	for file in ["crane_ambience", "crane_intro", "crane_victory", "peritune/crane_reprise", "ending_score", "ending_coda"]:
		if ResourceLoader.has_cached("res://assets/audio/%s.ogg" % file):
			push_error("Title retained final chapter audio: " + file)
			return false
	print("Audio packs: station, SOGO, crane, ending and chapter release passed")
	return true
