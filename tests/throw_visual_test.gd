extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const CARGO = preload("res://assets/props/cargo.png")
const SUPPLY = preload("res://assets/props/station_supply.png")
const CRATES = preload("res://assets/props/station_crates.png")
const FEET := Vector2(640, 600)

var scene := preload("res://main.tscn").instantiate()
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Throw visuals require a renderer. Run without --headless.")
		quit(1)
		return
	preload("res://tests/test_game.gd").mount(root, scene)
	scene.set_physics_process(false)
	var game := Combat.new()
	scene.game = game
	game.started = true
	game.station = Station.new(0)
	game.station.active = true
	game.hero.pos = FEET - Vector2(205, 0)
	game.cargo_pos = FEET
	game.cargo_is_cart = true
	game.cargo_has_top = true
	await _check("full", SUPPLY, Rect2i(66, 78, 419, 402), Rect2i(586, 495, 109, 105))
	game.cargo_has_top = false
	game.carrying_parcel = true
	await _check("taken", SUPPLY, Rect2i(65, 569, 420, 397), Rect2i(586, 497, 109, 103))
	await _check("held", SUPPLY, Rect2i(149, 1160, 257, 201), Rect2i(444, 506, 44, 34))
	game.carrying_parcel = false
	game.parcel_pos = Vector2(850, 600)
	await _check("dropped", SUPPLY, Rect2i(149, 1160, 257, 201), Rect2i(828, 566, 44, 34))
	game.parcel_pos = Vector2.ZERO
	for direction in [-1, 1]:
		var left: bool = direction < 0
		game.cargo_direction = direction
		game.cargo_has_top = left
		var area := Rect2i(585, 493, 109, 107) if left else Rect2i(585, 497, 110, 103)
		var rolling := Rect2i(553, 67, 420, 413) if left else Rect2i(554, 568, 422, 397)
		var bump := Rect2i(1052, 81, 418, 400) if left else Rect2i(1051, 570, 423, 395)
		await _check("rolling-%d" % direction, SUPPLY, rolling, area, left)
		scene._throw_fx.add({"pos": FEET + Vector2(direction * 60, -90), "direction": direction,
			"cargo": false, "cart_hit": 1})
		await _check("bump-%d" % direction, SUPPLY, bump, Rect2i(585, 496, 109, 104) if left else area, left)
		scene._throw_fx.tick(0.18)
		await _check("resume-%d" % direction, SUPPLY, rolling, area, left)
		scene._throw_fx.tick(0.4)
	game.cargo_pos = Vector2.ZERO
	for full in [true, false]:
		scene._throw_fx.add({"pos": FEET - Vector2(0, 42), "direction": 1, "cargo": true,
			"cart": true, "has_top": full})
		scene._throw_fx.tick(0.1)
		if full:
			await _check("tipped", SUPPLY, Rect2i(517, 1027, 440, 447), Rect2i(583, 484, 114, 116))
			scene._throw_fx.tick(0.09)
		if full:
			await _check("wreck-full", CRATES, Rect2i(1007, 626, 485, 324), Rect2i(577, 516, 126, 84))
		else:
			await _check("wreck-low", SUPPLY, Rect2i(1009, 1199, 497, 274), Rect2i(576, 529, 129, 71))
		scene._throw_fx.tick(0.6)
	game.cargo_pos = FEET
	game.cargo_is_cart = false
	game.cargo_direction = 0
	game.cargo_has_top = true
	await _check("stack", CRATES, Rect2i(71, 98, 391, 321), Rect2i(596, 528, 88, 72))
	game.cargo_has_top = false
	game.cargo_direction = 1
	await _check("slide", CRATES, Rect2i(570, 201, 393, 218), Rect2i(596, 551, 88, 49))
	game.cargo_pos = Vector2.ZERO
	scene._throw_fx.add({"pos": FEET - Vector2(0, 42), "direction": 1, "cargo": true})
	# At first contact the flash covers the top centre of the crate.
	await _check("dent", CRATES, Rect2i(72, 682, 388, 218), Rect2i(597, 551, 87, 49), false, Rect2i(30, 0, 28, 20))
	scene._throw_fx.tick(0.11)
	await _check("split", CRATES, Rect2i(557, 590, 395, 319), Rect2i(596, 528, 89, 72))
	scene._throw_fx.tick(0.08)
	await _check("broken", CRATES, Rect2i(1042, 194, 436, 239), Rect2i(591, 546, 98, 54))
	scene._throw_fx.tick(0.6)
	game.stage = 1
	game.station = Station.new(1)
	game.station.active = true
	game.cargo_pos = FEET
	game.cargo_is_cart = true
	game.cargo_has_top = true
	game.cargo_direction = 0
	await _check("plaza-full", CARGO, Rect2i(57, 86, 330, 328), Rect2i(585, 506, 111, 94))
	game.cargo_has_top = false
	await _check("plaza-low", CARGO, Rect2i(57, 489, 330, 320), Rect2i(585, 516, 111, 84))
	game.stage = 4
	game.station = Station.new(4)
	game.station.cleared = 6
	game.station.active = true
	var wagon := preload("res://assets/props/night_wagon.png")
	var wagon_area := Rect2i(576, 506, 128, 96)
	await _check("night-empty", wagon, Rect2i(0, 0, 128, 96), wagon_area)
	for direction in [-1, 1]:
		game.cargo_direction = direction
		await _check("night-roll-%d" % direction, wagon, Rect2i(128, 0, 128, 96), wagon_area, direction < 0)
		scene._throw_fx.add({"pos": FEET + Vector2(direction * 60, -90), "direction": direction,
			"cargo": false, "cart_hit": 1})
		await _check("night-bump-%d" % direction, wagon, Rect2i(256, 0, 128, 96), wagon_area, direction < 0)
		scene._throw_fx.tick(0.6)
	game.cargo_pos = Vector2.ZERO
	scene._throw_fx.add({"pos": FEET - Vector2(0, 42), "direction": 1, "cargo": true,
		"cart": true, "has_top": false}, true)
	scene._throw_fx.tick(0.18)
	await _check("night-stop", wagon, Rect2i(256, 0, 128, 96), wagon_area)
	print("Throw visuals: %d failures" % failures)
	quit(int(failures > 0))


func _check(label: String, texture: Texture2D, region: Rect2i, area: Rect2i, left := false,
		covered := Rect2i()) -> void:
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
	if not args.is_empty() and image.save_png(args[0].path_join("throw-" + label + ".png")) != OK:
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
			if pixel.a < 0.98 or covered.has_point(Vector2i(x, y)):
				continue
			samples += 1
			var actual := image.get_pixel(area.position.x + x, area.position.y + y)
			if abs(pixel.r8 - actual.r8) + abs(pixel.g8 - actual.g8) + abs(pixel.b8 - actual.b8) <= 12:
				matches += 1
	if samples < 300 or matches < samples * 0.75:
		failures += 1
		printerr("%s: %d/%d matching pixels" % [label, matches, samples])
