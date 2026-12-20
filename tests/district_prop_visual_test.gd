extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0
const BASKET_REGION := Rect2i(834, 452, 410, 351)
const ROAD = preload("res://assets/props/road.png")

const FIXTURES = preload("res://assets/props/district_fixtures.png")
const CARDBOARD = preload("res://assets/props/fixtures.png")
const CRATES = preload("res://assets/props/station_crates.png")
const BASKET = preload("res://assets/props/port_extras.png")

var scene := preload("res://main.tscn").instantiate()
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _wave(stage: int, cleared: int) -> Combat:
	var game := Combat.new()
	scene.game = game
	game.started = true
	game.stage = stage
	game.station = Station.new(stage)
	game.station.cleared = cleared
	game.hero.pos.x = game.station.waves[cleared].at
	game.step(FRAME, Vector2.ZERO, false, false, false)
	scene.camera_x = game.hero.pos.x - 440
	return game


func _setup(stage: int) -> Combat:
	var game := _wave(stage, 1)
	game.enemies.clear()
	return game


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("District prop visuals require a renderer. Run without --headless.")
		quit(1)
		return
	preload("res://tests/test_game.gd").mount(root, scene)
	scene.set_physics_process(false)
	await _test_healing_basket(0, 0)
	await _test_healing_basket(7, 1)
	for stage in [0, 7, 13, 25]:
		await _test_healing_basket(stage, 2 if stage == 0 else 1, true)
	for stage: int in Station.DISTRICT_STOPS:
		await _test_fixture(stage)
	var shake: bool = scene.shake_enabled
	scene.shake_enabled = false
	await _test_kick_contact()
	for parcel_lethal in [true, false]:
		scene.reset_run()
		await _test_simultaneous_hits(parcel_lethal)
	scene.shake_enabled = shake
	print("District prop visuals: %d stages, %d failures" % [Station.DISTRICT_STOPS.size(), failures])
	quit(int(failures > 0))


func _test_kick_contact() -> void:
	var game := _wave(0, 0)
	game.hero.hp = 10
	var foe := game.enemies[0]
	foe.hp = 1
	foe.pos = game.hero.pos + Vector2(80, 0)
	_kick()
	if foe.hp != 0 or game.healing_basket == Vector2.ZERO:
		failures += 1
		printerr("Expected a knockout on the first kick tick")
	else:
		await _check("before-kick-contact", BASKET, BASKET_REGION, _basket_area(game), false, true)
		for frame in 60:
			scene._physics_process(FRAME)
		scene.transform = Transform2D.IDENTITY
		await _check("after-kick-landing", BASKET, BASKET_REGION, _basket_area(game))


func _test_simultaneous_hits(parcel_lethal: bool) -> void:
	var game := _wave(0, 0)
	game.hero.hp = 10
	# Keep the parcel victim clear of the station's cargo pile.
	game.hero.pos.x += 150
	var near := game.enemies[0]
	near.pos = game.hero.pos + Vector2(650, 0)
	game.carrying_parcel = true
	var controls := Combat.Controls.new()
	controls.grab_pressed = true
	game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
	for frame in 60:
		if game.can_attack() or game.parcel_direction == 0:
			break
		game.step(FRAME, Vector2.ZERO, false, false, false)
	if not game.can_attack() or game.parcel_direction == 0:
		failures += 1
		printerr("Expected to recover while the parcel was in flight")
		return
	near.pos = game.hero.pos + Vector2(80, 0)
	near.hp = 100 if parcel_lethal else 1
	var far := Combat.Fighter.new(game.parcel_pos + Vector2(15, 0), 1 if parcel_lethal else 100, 1, -1, "melee")
	game.enemies.append(far)
	_kick()
	var victim := far if parcel_lethal else near
	var survivor := near if parcel_lethal else far
	if victim.hp != 0 or survivor.hp <= 0 or survivor.hp >= 100 or game.healing_basket == Vector2.ZERO:
		failures += 1
		printerr("Expected simultaneous parcel and kick hits, lethal parcel: ", parcel_lethal)
		return
	var label := "parcel-knockout" if parcel_lethal else "kick-knockout"
	await _check(label, BASKET, BASKET_REGION, _basket_area(game), false, not parcel_lethal)


func _kick() -> void:
	scene.wait_for_release = false
	scene.paused = false
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_K
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		if pressed:
			scene._physics_process(FRAME)
	scene.transform = Transform2D.IDENTITY


func _basket_area(game: Combat) -> Rect2i:
	var feet := Vector2i((game.healing_basket - Vector2(roundf(scene.camera_x), 0)).round())
	return Rect2i(feet.x - 25, feet.y - 43, 50, 43)


func _test_healing_basket(stage: int, cleared: int, behind_prop := false) -> void:
	var game := _wave(stage, cleared)
	game.hero.hp = 10
	var foe := game.enemies[0]
	if behind_prop:
		var prop := game.cargo_pos if stage == 0 else game.district_prop.pos
		game.hero.pos = prop - Vector2(94, 10)
		for other in game.enemies:
			if other != foe:
				other.pos = game.hero.pos + Vector2(450, 40)
	foe.hp = 1
	foe.pos = game.hero.pos + Vector2(84 if behind_prop else 80, 0)
	game.step(FRAME, Vector2.ZERO, true, false, false)
	for frame in 60:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	if foe.hp != 0 or game.healing_basket == Vector2.ZERO or game.basket_age < Combat.BASKET_DROP_TIME:
		failures += 1
		printerr("No landed enemy basket at stage %d" % stage)
		return
	var area := _basket_area(game)
	var label := str(stage) + ("-behind-prop" if behind_prop else "")
	await _check("enemy-basket-" + label, BASKET, BASKET_REGION, area)
	var start := game.hero.pos
	if stage == 0 and behind_prop:
		game.hero.pos = game.cargo_pos - Vector2(80, 10)
		game.hero.facing = 1
		if not (game.can_push_cargo() or game.can_pick_parcel()):
			failures += 1
			printerr("Expected a cargo prompt beside the basket")
		await _check("enemy-basket-cart-prompt", BASKET, BASKET_REGION, area)
	var hp := game.hero.hp
	game.hero.pos = game.healing_basket
	game.step(FRAME, Vector2.ZERO, false, false, false)
	if game.basket_heal != 20 or game.hero.hp != hp + 20:
		failures += 1
		printerr("Expected only the 20 HP basket at ", label)
	# Leave the pickup spot uncovered so the hero cannot hide a stale sprite.
	game.hero.pos = start
	await _check("collected-" + label, BASKET, BASKET_REGION, area, false, true)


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
			await _check("basket-%d" % stage, BASKET, BASKET_REGION, Rect2i(700, 571, 50, 43))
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


func _check(label: String, texture: Texture2D, region: Rect2i, area: Rect2i, left := false, absent := false) -> void:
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
	if samples < 300 or (matches > samples * 0.05 if absent else matches < samples * 0.75):
		failures += 1
		printerr("%s: %d/%d matching pixels" % [label, matches, samples])
