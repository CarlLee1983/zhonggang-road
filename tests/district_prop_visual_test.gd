extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const ROAD = preload("res://assets/props/road.png")

const FIXTURES = preload("res://assets/props/district_fixtures.png")
const CARDBOARD = preload("res://assets/props/fixtures.png")
const CRATES = preload("res://assets/props/station_crates.png")
const BASKET = preload("res://assets/props/port_extras.png")

var scene := preload("res://main.tscn").instantiate()
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _setup(stage: int) -> Combat:
	var game := Combat.new()
	scene.game = game
	game.started = true
	game.stage = stage
	game.station = Station.new(stage)
	game.station.cleared = 1
	game.hero.pos.x = game.station.waves[1].at
	game.step(1.0 / 60.0, Vector2.ZERO, false, false, false)
	game.enemies.clear()
	scene.camera_x = game.hero.pos.x - 440
	return game


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("District prop visuals require a renderer. Run without --headless.")
		quit(1)
		return
	preload("res://tests/test_game.gd").mount(root, scene)
	scene.set_physics_process(false)
	for stage: int in Station.DISTRICT_STOPS:
		await _test_fixture(stage)
	print("District prop visuals: %d stages, %d failures" % [Station.DISTRICT_STOPS.size(), failures])
	quit(int(failures > 0))


func _test_fixture(stage: int) -> void:
	var game := _setup(stage)
	var prop := game.district_prop
	var sheet := Rect2i(528, 384, 224, 224)
	var row := [7, 13, 16, 19, 22].find(stage)
	if row >= 0:
		await _check("standing-%d" % stage, FIXTURES, Rect2i(0, row * 224, 224, 224), sheet)
	match stage:
		10:
			await _check("cone", ROAD, Rect2i(116, 97, 231, 274), Rect2i(613, 536, 54, 64))
			prop.launch(1, false, 0, 4000)
			prop.advance(prop.pos.x + 220)
			await _check("lifted", ROAD, Rect2i(116, 97, 231, 274), Rect2i(833, 472, 54, 64))
		22:
			prop.launch(-1, false, 0, 4000)
			prop.advance(prop.pos.x - 65)
			await _check("rolling", FIXTURES, Rect2i(224, 896, 224, 224), Rect2i(463, 384, 224, 224), true)
			prop.land(game.prop_cues)
			await _check("bin-fallen", FIXTURES, Rect2i(672, 896, 224, 224), Rect2i(463, 384, 224, 224), true)
			prop = _setup(22).district_prop
			prop.launch(1, true, 0, 4000)
			prop.advance(prop.pos.x + 220)
			await _check("tossed", FIXTURES, Rect2i(448, 896, 224, 224), Rect2i(748, 320, 224, 224))
		29, 25:
			if stage == 29:
				await _check("cardboard", CARDBOARD, Rect2i(36, 878, 346, 311), Rect2i(597, 522, 87, 78))
			else:
				await _check("crate", CRATES, Rect2i(570, 201, 393, 218), Rect2i(596, 551, 88, 49))
			prop.strike(1, 0.05)
			prop.tick(0.3, game.prop_cues)
			if stage == 29:
				await _check("torn", CARDBOARD, Rect2i(854, 966, 368, 250), Rect2i(594, 537, 92, 63))
			else:
				await _check("broken", CRATES, Rect2i(1042, 194, 436, 239), Rect2i(591, 546, 98, 54))
			prop.tick(0.2, game.prop_cues)
			await _check("basket-%d" % stage, BASKET, Rect2i(834, 452, 410, 351), Rect2i(700, 571, 50, 43))
		_:
			var left := stage == 16
			prop.strike(-1 if left else 1, 0.05)
			prop.tick(0.1, game.prop_cues)
			await _check("tilt-%d" % stage, FIXTURES, Rect2i(224, row * 224, 224, 224), sheet, left)
			if stage == 16:
				# The water must remain visible where the tow truck overlaps its lane.
				game.enemies.append(Combat.Fighter.new(prop.pos - Vector2(84, 0), 99, Station.TOW_KIND, 1, "tow"))
			prop.tick(0.16, game.prop_cues)
			await _check("effect-%d" % stage, FIXTURES, Rect2i(448, row * 224, 224, 224), sheet, left)
			prop.tick(0.25, game.prop_cues)
			if stage == 7:
				await _check("drink", FIXTURES, Rect2i(762, 174, 44, 42), Rect2i(703, 572, 44, 42))
			else:
				if stage == 19:
					sheet.position.x += 80
				await _check("end-%d" % stage, FIXTURES, Rect2i(672, row * 224, 224, 224), sheet, left)


func _check(label: String, texture: Texture2D, region: Rect2i, area: Rect2i, left := false) -> void:
	# Another game window gaining focus can pause the scene before it draws.
	for attempt in 2:
		scene.paused = false
		scene.scenery.queue_redraw()
		scene.queue_redraw()
		await RenderingServer.frame_post_draw
		if not scene.paused:
			break
	var image := root.get_texture().get_image()
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and image.save_png(args[0].path_join("fixture-" + label + ".png")) != OK:
		failures += 1
	var expected := texture.get_image().get_region(region)
	expected.resize(area.size.x, area.size.y, Image.INTERPOLATE_NEAREST)
	if left:
		expected.flip_x()
	var matches := 0
	var samples := 0
	for y in area.size.y:
		for x in area.size.x:
			var pixel := expected.get_pixel(x, y)
			if pixel.a < 0.98:
				continue
			samples += 1
			var actual := image.get_pixel(area.position.x + x, area.position.y + y)
			if abs(pixel.r8 - actual.r8) + abs(pixel.g8 - actual.g8) + abs(pixel.b8 - actual.b8) <= 12:
				matches += 1
	if samples < 300 or matches < samples * 0.75:
		failures += 1
		printerr("%s: %d/%d matching pixels" % [label, matches, samples])
