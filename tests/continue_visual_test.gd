extends SceneTree

const Combat = preload("res://combat.gd")
const ContinueView = preload("res://continue_view.gd")
const Route = preload("res://route.gd")
const MARQUEE := Rect2i(280, 70, 720, 130)
var scene := preload("res://main.tscn").instantiate()
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Continue visuals need a renderer. Run without --headless.")
		quit(1)
		return
	preload("res://tests/test_game.gd").mount(root, scene, true)
	scene.begin_slot(1, false)
	scene.set_physics_process(false)
	scene.sound.set_quiet(true)
	for frame in 90:
		await process_frame
		if root.has_focus():
			break
	var game: Combat = scene.game
	game.started = true
	game.step(1.0 / 60, Vector2.ZERO, false, false, false)
	game.state = "lost"
	game.hero.hp = 0
	_tap(KEY_C)
	_expect(game.state == "fight" and game.hero.hp > 0, "C responds before the reveal")
	await process_frame
	game.state = "lost"
	game.hero.hp = 0
	var hit := await _frame()
	await _lose_focus(false)
	for frame in 30:
		scene._physics_process(1.0 / 60)
	var ready := await _frame()
	_expect(ContinueView.destination(game, scene.SHIP_ROOMS).contains("第 1 波"),
		"The first street retry also shows its exact wave")
	_expect(_gold(ready, MARQUEE) > _gold(hit, MARQUEE) + 10000,
		"A large gold marquee appears after the final hit")
	var destination := Rect2i(380, 290, 520, 52)
	var options := Rect2i(240, 348, 800, 56)
	game.station.segment_wave = 3
	game.station.attempt = 3
	var offer := await _frame()
	_expect(ContinueView.destination(game, scene.SHIP_ROOMS).contains("第 4 波")
		and ContinueView.return_label(game).is_empty(), "Only the next street wave is offered")
	_expect(offer.get_region(destination).get_data() != ready.get_region(destination).get_data(),
		"Retry destination changes at the wave four checkpoint")
	_expect(_mint(offer, options) > _mint(ready, options) + 500,
		"The third defeat adds the E option")
	_tap(KEY_E)
	_expect(game.state == "fight" and game.is_assisted() and game.hero.hp == game.hero.max_hp,
		"E accepts assistance and restores health")
	game.state = "lost"
	game.hero.hp = 0
	for frame in 30:
		scene._physics_process(1.0 / 60)
	var assisted := await _frame()
	_expect(_mint(assisted, options) < 100,
		"An accepted offer is removed")
	game.station.segment_wave = 6
	var later := await _frame()
	_expect(later.get_region(destination).get_data() != assisted.get_region(destination).get_data(),
		"The checkpoint stays visible with assistance active")
	_tap(KEY_R)
	_expect(scene.menu.page == "confirm" and game.state == "lost", "R requires confirmation")
	var dialog := await _frame()
	_expect(_gold(dialog, Rect2i(280, 80, 720, 74)) < 1000, "The marquee yields to the confirmation dialog")
	_tap(KEY_ESCAPE)
	await process_frame
	await _check_routes(game)
	scene.queue_free()
	await process_frame
	print("Continue visual failures: ", failures)
	quit(1 if failures else 0)


func _check_routes(game: Combat) -> void:
	scene.reset_run()
	game.station = null
	game.state = "lost"
	scene.defeat_time = 1.0
	_expect(_gold(await _frame(), Rect2i(548, 212, 62, 54)) < 300,
		"No checkpoint key is shown without an available retry")
	game.checkpoint_stage = 2
	_expect(ContinueView.destination(game, scene.SHIP_ROOMS).contains(Route.STOPS[2].name + "補給"),
		"A retry without a street or boss goes to the saved shop")
	game.stage = 13
	game.state = "clear"
	for stop in 2:
		game.hero.pos.x = Combat.EXIT_X
		game.step(1.0 / 60, Vector2.RIGHT, false, false, false)
	game.state = "lost"
	game.hero.hp = 0
	scene.defeat_time = 1.0
	var traffic := await _frame()
	_expect(ContinueView.destination(game, scene.SHIP_ROOMS).contains("第一道車陣")
		and ContinueView.return_label(game).contains("朝馬路口"), "Traffic restarts at the first gate")
	_tap(KEY_C)
	_expect(game.state == "fight" and game.traffic != null, "C retries traffic")
	preload("res://tests/traffic_tactics.gd").cross(game)
	for attempt in 3:
		if attempt > 0:
			game.retry_boss()
		game.hero.hp = 0
		game.step(1.0 / 60, Vector2.ZERO, false, false, false)
	scene.defeat_time = 1.0
	var boss := await _frame()
	_expect(_mint(boss, Rect2i(240, 348, 800, 56)) > _mint(traffic, Rect2i(240, 348, 800, 56)) + 500,
		"Boss assistance is offered alongside the return to shop")
	_expect(ContinueView.destination(game, scene.SHIP_ROOMS).contains("頭目戰")
		and _gold(boss, MARQUEE) > 10000 and _gold(traffic, MARQUEE) > 10000,
		"The boss retry is distinct from traffic")
	await _lose_focus(true)
	_tap(KEY_B)
	_expect(game.stage == 14 and game.state == "rest", "B returns to the indicated shop")
	game.stage = Route.FINAL_STAGE
	game.state = "won"
	game.has_manifest = true
	game.has_photo = true
	game.has_ticket = true
	game.has_fourth_flash = true
	game.board_ship()
	game._enter_ghost_room(4)
	game.state = "lost"
	game.hero.hp = 0
	scene.defeat_time = 1.0
	var ship := await _frame()
	_expect(ContinueView.destination(game, scene.SHIP_ROOMS).contains("船長室")
		and ContinueView.return_label(game).contains("甲板") and _gold(ship, MARQUEE) > 10000,
		"Ghost ship offers the current room and deck")
	_tap(KEY_B)
	_expect(game.ghost_room == 0 and game.state == "fight", "B returns to the deck")


func _lose_focus(after_reveal: bool) -> void:
	var before: float = scene.defeat_time
	scene._pause_on_focus_loss()
	scene._physics_process(1.0 / 60)
	var overlay := await _frame()
	_expect(scene.paused and scene.defeat_time == before and _gold(overlay, MARQUEE) < 10000
		and _mint(overlay, Rect2i(240, 606, 800, 39)) > 200,
		"Focus loss shows pause controls instead of continue (revealed=%s)" % after_reveal)
	if after_reveal:
		_tap(KEY_B)
		_expect(scene.menu.page == "confirm" and scene.menu.action == "返回開始選單",
			"B during pause offers the title screen")
		await process_frame
		_tap(KEY_ESCAPE)
		await process_frame
	_tap(KEY_P)
	await process_frame
	_expect(not scene.paused and scene.game.state == "lost", "P resumes the same defeat")
	if after_reveal:
		_expect(_gold(await _frame(), MARQUEE) > 10000, "The continue marquee returns after resuming")


func _frame() -> Image:
	scene.queue_redraw()
	scene.scenery.queue_redraw()
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _mint(frame: Image, area: Rect2i) -> int:
	var count := 0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var color := frame.get_pixel(x, y)
			if color.g8 > 220 and color.b8 > 185 and color.r8 < 155:
				count += 1
	return count


func _gold(frame: Image, area: Rect2i) -> int:
	var count := 0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var color := frame.get_pixel(x, y)
			if color.r8 > 225 and color.g8 > 150 and color.b8 < 145:
				count += 1
	return count


func _expect(condition: bool, label: String) -> void:
	if not condition:
		printerr("FAIL: ", label)
		failures += 1


func _tap(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		if pressed:
			scene._physics_process(1.0 / 60)
