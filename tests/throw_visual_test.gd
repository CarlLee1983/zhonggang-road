extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const CARGO = preload("res://assets/props/cargo.png")
const FIXTURES = preload("res://assets/props/fixtures.png")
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
	await _check("full", CARGO, Rect2i(57, 86, 330, 328), Rect2i(585, 506, 111, 94))
	game.cargo_has_top = false
	game.carrying_parcel = true
	await _check("taken", CARGO, Rect2i(57, 489, 330, 320), Rect2i(585, 516, 111, 84))
	await _check("held", CARGO, Rect2i(930, 991, 180, 144), Rect2i(447, 506, 38, 34))
	game.carrying_parcel = false
	game.parcel_pos = Vector2(850, 600)
	await _check("dropped", CARGO, Rect2i(930, 991, 180, 144), Rect2i(831, 566, 38, 34))
	game.parcel_pos = Vector2.ZERO
	for direction in [-1, 1]:
		var left: bool = direction < 0
		game.cargo_direction = direction
		game.cargo_has_top = left
		var area := Rect2i(584, 506, 111, 94) if left else Rect2i(585, 516, 111, 84)
		var rolling := Rect2i(455, 76, 326, 338) if left else Rect2i(455, 493, 329, 316)
		var bump := Rect2i(843, 77, 343, 340) if left else Rect2i(847, 493, 332, 316)
		await _check("rolling-%d" % direction, CARGO, rolling, area, left)
		scene._throw_fx.add({"pos": FEET + Vector2(direction * 60, -90), "direction": direction,
			"cargo": false, "cart_hit": 1})
		await _check("bump-%d" % direction, CARGO, bump, area, left)
		scene._throw_fx.tick(0.18)
		await _check("resume-%d" % direction, CARGO, rolling, area, left)
		scene._throw_fx.tick(0.4)
	game.cargo_is_cart = false
	game.cargo_direction = 0
	game.cargo_has_top = true
	await _check("stack", FIXTURES, Rect2i(36, 878, 346, 311), Rect2i(600, 529, 81, 71))
	game.cargo_has_top = false
	game.cargo_direction = 1
	await _check("slide", FIXTURES, Rect2i(447, 987, 348, 202), Rect2i(600, 558, 81, 42))
	game.cargo_pos = Vector2.ZERO
	scene._throw_fx.add({"pos": FEET - Vector2(0, 42), "direction": 1, "cargo": true})
	scene._throw_fx.tick(0.18)
	await _check("broken", FIXTURES, Rect2i(854, 966, 368, 250), Rect2i(591, 545, 98, 55))
	print("Throw visuals: %d failures" % failures)
	quit(int(failures > 0))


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
			if pixel.a < 0.98:
				continue
			samples += 1
			var actual := image.get_pixel(area.position.x + x, area.position.y + y)
			if abs(pixel.r8 - actual.r8) + abs(pixel.g8 - actual.g8) + abs(pixel.b8 - actual.b8) <= 12:
				matches += 1
	if samples < 300 or matches < samples * 0.75:
		failures += 1
		printerr("%s: %d/%d matching pixels" % [label, matches, samples])
