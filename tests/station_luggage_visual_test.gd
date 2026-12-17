extends SceneTree

const Combat = preload("res://combat.gd")
# Bounds relative to ground contact and opaque samples from the approved 1x renders.
const BOUNDS := [Rect2i(-25, -80, 49, 80), Rect2i(-29, -46, 57, 46), Rect2i(-33, -55, 65, 55)]
const SAMPLES := [
	[[23, 1, "b69382"], [1, 40, "1f756f"], [10, 40, "fae8c2"], [28, 53, "3db9ab"], [46, 53, "166a64"], [34, 78, "433d45"]],
	[[32, 1, "ca6f0f"], [1, 30, "d23834"], [12, 30, "fbe9c4"], [23, 23, "e8443b"], [53, 23, "6a121e"], [31, 44, "48152a"]],
	[[32, 1, "b67654"], [3, 27, "e7950a"], [15, 27, "fae8c0"], [39, 27, "eb9c14"], [63, 36, "160507"], [23, 53, "351618"]],
]
# Camera left 2000 puts the traveler at (768, 420).
const RETURNED := [
	[[848, 375, "9b6828"], [835, 388, "1e3d3d"], [862, 398, "186d67"], [848, 409, "fa6f51"]],
	[[806, 393, "953a0a"], [796, 402, "e5413b"], [828, 406, "5b4e5d"], [811, 415, "65253a"]],
	[[684, 389, "160809"], [661, 399, "ea9b14"], [698, 405, "aa4e0e"], [678, 414, "d47510"]],
]
const UPRIGHT := [[638, 368, "ef9a13"], [647, 368, "fdeac4"], [647, 376, "020100"], [665, 376, "391715"], [674, 368, "ec9a14"]]
const BOW := [[744, 333, "e05356"], [756, 333, "e45154"], [744, 349, "723430"], [756, 349, "5f292e"]]
const WAVE := [[783, 319, "df5055"], [771, 335, "ffc69d"], [747, 355, "fbc18f"], [759, 384, "397175"]]
const CARD := [[696, 259, "faecc9"], [674, 274, "d3e5df"], [716, 279, "fbecc7"], [695, 288, "fae9c7"]]
var scene := preload("res://main.tscn").instantiate()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Station luggage visuals need a renderer.")
		quit(1)
		return
	preload("res://tests/test_game.gd").mount(root, scene)
	scene.set_physics_process(false)
	scene.game.started = true
	var failures := 0
	for id in BOUNDS.size():
		var feet: Vector2 = Combat.LUGGAGE[id]
		scene.camera_x = feet.x - 510
		var image := await _image()
		var origin: Vector2i = Vector2i(510, int(feet.y)) + BOUNDS[id].position
		var matches := _sample_count(image, SAMPLES[id], origin)
		var mint := 0
		for y in range(origin.y - 26, origin.y - 7):
			for x in range(492, 528):
				if image.get_pixel(x, y).to_rgba32() == scene.MINT.to_rgba32():
					mint += 1
		print("Luggage %d: %d/6 pixels, %d label pixels" % [id, matches, mint])
		if matches < 5 or mint < 50:
			failures += 1
	# At 0.2 s the tilted suitcase has swung ahead, following 60 px of travel.
	scene.camera_x = 0
	scene.game.hero.pos = Combat.LUGGAGE[0]
	scene.paused = false
	scene._physics_process(1.0 / 60)
	for tick in 12:
		scene.game.hero.pos.x += 5
		scene._physics_process(1.0 / 60)
	scene.camera_x = 0
	scene.transform = Transform2D.IDENTITY
	var lifted := await _image()
	var turquoise := 0
	for y in range(420, 456):
		for x in range(638, 662):
			var color := lifted.get_pixel(x, y)
			if color.g8 > color.r8 + 60 and color.b8 > color.r8 + 50:
				turquoise += 1
	print("Suitcase in flight: %d turquoise pixels" % turquoise)
	if scene.game.luggage_count() != 1 or turquoise < 200:
		failures += 1
	scene.game.station.cleared = 2
	scene.elapsed = 9.0  # Keep the taxi clear of the shelter.
	scene.game.hero.pos = Combat.LUGGAGE[2]
	_advance(29, 2000)  # Pickup plus 28 ticks, when the case turns upright.
	if not _matches(await _image(), UPRIGHT):
		printerr("The case must turn upright at 80% of the flight")
		failures += 1
	_advance(6, 2000)
	var before := await _image()
	_advance(1, 2000)
	var landed := await _image()
	if not _matches(landed, RETURNED[0]) or not _matches(landed, RETURNED[2]) or _matches(before, RETURNED[2]):
		printerr("Returned luggage must settle at sidewalk scale exactly 35 ticks after pickup")
		failures += 1
	# Collect the last bag out of sight and stay away longer than the entire thanks.
	scene.game.hero.pos = Combat.LUGGAGE[1]
	_advance(210, 900)
	if scene.game.cash != 60:
		printerr("The reward must already be credited before returning")
		failures += 1
	scene.game.hero.pos = Combat.LUGGAGE[2]
	_advance(41, 2000)
	var bow := await _image()
	if not _matches(bow, BOW) or not _matches(bow, RETURNED[1]):
		printerr("The traveler must bow with the red bag beside her on return")
		failures += 1
	scene.paused = true
	_advance(60, 2000)
	scene.paused = false
	_advance(122, 2000)
	if not _matches(await _image(), CARD):
		printerr("Missing postcard in flight after the bow")
		failures += 1
	_advance(30, 2000)
	var wave := await _image()
	if not _matches(wave, WAVE) or _matches(wave, CARD):
		printerr("The traveler should keep waving after the postcard fades")
		failures += 1
	scene.game.hero.pos = Combat.LUGGAGE[1]
	_advance(1, 900)
	scene.game.hero.pos = Combat.LUGGAGE[2]
	_advance(41, 2000)
	if not _matches(await _image(), WAVE):
		printerr("Returning again must not replay the bow")
		failures += 1

	scene.game.station.resume_segment(3, 0)
	var checkpoint: Dictionary = scene.game.checkpoint_data()
	scene.reset_run()
	if not scene.game.resume_checkpoint(checkpoint):
		printerr("Could not restore the station checkpoint")
		quit(1)
		return
	_advance(1, 2000)
	var restored := await _image()
	if not _matches(restored, WAVE) or not _matches(restored, RETURNED[2]):
		printerr("Resume must show settled bags and a wave without replaying the last pickup")
		failures += 1
	print("Station luggage visual failures: ", failures)
	quit(int(failures > 0))


func _advance(ticks: int, left: float) -> void:
	for tick in ticks:
		scene.camera_x = left
		scene._physics_process(1.0 / 60)
	scene.camera_x = left
	scene.transform = Transform2D.IDENTITY


func _matches(image: Image, samples: Array) -> bool:
	return _sample_count(image, samples) >= samples.size() - 1


func _sample_count(image: Image, samples: Array, origin := Vector2i.ZERO) -> int:
	var matches := 0
	for sample in samples:
		var pixel := image.get_pixel(origin.x + sample[0], origin.y + sample[1])
		var expected := Color(sample[2])
		if abs(pixel.r8 - expected.r8) + abs(pixel.g8 - expected.g8) + abs(pixel.b8 - expected.b8) <= 12:
			matches += 1
	return matches


func _image() -> Image:
	for attempt in 2:
		scene.paused = false
		scene.scenery.queue_redraw()
		scene.queue_redraw()
		await RenderingServer.frame_post_draw
		if not scene.paused:
			break
	return root.get_texture().get_image()
