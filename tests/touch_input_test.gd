extends SceneTree

const PUNCH := Vector2(1175, 602)

var failed := 0


func _initialize() -> void:
	await process_frame
	var main := preload("res://main.tscn").instantiate()
	preload("res://tests/test_game.gd").mount(root, main, true)
	await process_frame
	await _tap(PUNCH)
	_expect(main.menu.page == "slots", "touch confirm opens slot selection")
	await _tap(Vector2(221, 620))
	await _tap(PUNCH)
	_expect(main.session.active == 2 and main.game.started, "confirm starts the selected slot")
	if main.game.started:
		await _combat(main)
	main.queue_free()
	await process_frame
	await _bridge()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("touch input: %d failures" % failed)
	quit(1 if failed else 0)


func _touch(index: int, pos: Vector2, pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = root.get_screen_transform() * pos
	event.pressed = pressed
	event.canceled = canceled
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(pos: Vector2) -> void:
	_touch(0, pos, true)
	await process_frame
	_touch(0, pos, false)
	await process_frame


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failed += 1
		push_error(message)


func _drag(index: int, pos: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = root.get_screen_transform() * pos
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _walk(main, direction: Vector2, label: String) -> void:
	for frame in 8:
		var x: float = main.game.hero.pos.x
		await process_frame
		if Input.get_vector("west", "east", "north", "south") != direction \
				or signf(main.game.hero.pos.x - x) != direction.x or main.game.hero.pose == "dodge":
			_expect(false, "%s frame %d: x %f -> %f, pose %s" % [label, frame, x, main.game.hero.pos.x, main.game.hero.pose])
			return


func _combat(main) -> void:
	var right := Vector2(232, 540)
	var guard := Vector2(935, 602)
	_touch(1, right, true)
	await _walk(main, Vector2.RIGHT, "stationary hold")
	_drag(1, Vector2(450, 540))
	await _walk(main, Vector2.RIGHT, "outside pad")
	_drag(1, Vector2(140, 540))
	await _walk(main, Vector2.ZERO, "return to center")
	_drag(1, Vector2(10, 540))
	await _walk(main, Vector2.LEFT, "reverse outside pad")
	_drag(1, Vector2(208, 472))
	await process_frame
	_expect(Input.is_action_pressed("east") and Input.is_action_pressed("north"), "slide diagonally")
	_drag(1, right)
	_touch(2, guard, true)
	_touch(3, guard, true)
	await process_frame
	_touch(2, guard, false)
	await process_frame
	_expect(main.game.hero.pose == "guard" and Input.is_action_pressed("east"), "second finger keeps guard while steering")
	_touch(3, guard, false)
	_drag(1, Vector2(450, 450))
	_touch(1, Vector2(450, 450), false)
	await _walk(main, Vector2.ZERO, "release outside pad")
	_expect(not Input.is_action_pressed("guard"), "last guard finger released")
	for down in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_D
		key.pressed = down
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await process_frame
	_touch(1, right, true)
	await process_frame
	_expect(main.game.hero.pose != "dodge", "keyboard and touch are separate tap sources")
	_touch(1, right, false, true)
	await process_frame
	_touch(1, Vector2(140, 540), true)
	_drag(1, right)
	_touch(1, right, false)
	await process_frame
	_touch(1, right, true)
	await process_frame
	_expect(main.game.hero.pose != "dodge", "sliding from neutral is not a tap")
	_touch(1, right, false, true)
	await process_frame
	_touch(1, right, true)
	await process_frame
	_expect(main.game.hero.pose != "dodge", "a canceled touch does not count toward double tap")
	_touch(1, right, false)
	await _tap(right)
	_expect(main.game.hero.pose == "dodge", "double tap dodges")
	for frame in 18:
		await process_frame
	_touch(1, right, true)
	await _tap(Vector2(1175, 480))
	_expect(main.game.hero.height > 0.0, "jump while moving")
	for frame in 150:
		await process_frame
		if not main.game.enemies.is_empty():
			break
	_touch(1, right, false)
	var special := Vector2(1055, 480)
	main.game.energy = main.game.ENERGY_BAR
	_touch(2, special, true)
	await process_frame
	_expect(main.game.can_special(), "walk to the first fight with a full bar")
	_drag(2, Vector2(610, 400))
	await process_frame
	_expect(not Input.is_action_pressed("special") and main.game.power_time == 0.0, "slide off special cancels it")
	_touch(2, special, false)
	await process_frame
	_expect(main.game.power_time == 0.0, "late release does not cast")

	_touch(12, right, true)
	_touch(29, special, true)
	for frame in 12:
		await process_frame
	_touch(29, special, false, true)
	await process_frame
	_expect(Input.is_action_pressed("east") and not Input.is_action_pressed("special")
		and main.game.power_time == 0.0, "cancel only the finger charging special")
	_drag(12, Vector2(140, 440))
	await process_frame
	_expect(Input.is_action_pressed("north") and not Input.is_action_pressed("east"),
		"the other finger can still steer")
	_touch(12, Vector2(140, 440), false)

	var pause := Vector2(1180, 238)
	_touch(2, special, true)
	await process_frame
	_touch(1, right, true)
	root.size_changed.emit()
	await process_frame
	_expect(not Input.is_action_pressed("east") and not Input.is_action_pressed("special")
		and main.game.power_time == 0.0, "resize cancels steering and special")
	await _tap(pause)
	_expect(main.paused, "pause")
	await _tap(pause)
	_expect(not main.paused, "resume")
	_touch(1, right, true)
	_drag(1, Vector2(450, 540))
	_touch(2, special, true)
	await process_frame
	_expect(Input.is_action_pressed("east") and Input.is_action_pressed("special"), "steer and charge before blur")
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await process_frame
	_expect(main.paused and not Input.is_action_pressed("east") and not Input.is_action_pressed("special"),
		"focus loss cancels both fingers")
	_touch(1, right, false)
	_touch(2, special, false)
	await _tap(pause)
	_expect(not main.paused and main.game.power_time == 0.0, "no cast on return from blur")
	await _tap(special)
	_expect(main.game.power_time > 0.0, "normal release activates special")
	for enemy in main.game.enemies:
		enemy._recovery = 10.0
	_touch(2, PUNCH, true)
	for frame in 48:
		await process_frame
	_expect(main.game.attack_count > 0, "touch punch attacks")
	_drag(2, Vector2(610, 400))
	for frame in 10:
		await process_frame
		_expect(not main.game.dashing, "drag off a charged punch cancels the strike")
	main._enter_race()
	_touch(2, special, true)
	await process_frame
	_expect(Input.is_action_pressed("race_drift"), "race controls replace combat buttons")
	main.race.p.drift = 1.0
	main.race.p.charge = 1.0
	_touch(2, special, false, true)
	await process_frame
	_expect(main.race.p.drift == 0.0 and main.race.p.charge == 0.0 and main.race.p.turbo == 0.0,
		"canceled drift clears charge without boosting")


func _bridge() -> void:
	var main := preload("res://main.tscn").instantiate()
	preload("res://tests/test_game.gd").mount(root, main)
	var game = main.game
	game.has_ticket = true
	game.stage = preload("res://route.gd").BRIDGE_STAGE
	game.station = preload("res://station.gd").new(game.stage)
	game.hero.pos.x = game.station.waves[0].at
	await _tap(Vector2(232, 540))
	_expect(game.enemies.size() == 1, "walk onto the bridge")
	if game.enemies.size() == 1:
		game.enemies[0].pos = game.hero.pos + Vector2(60, 0)
		game.enemies[0].hp = 45
		await _tap(PUNCH)
		_expect(game.state == "dialogue", "a punch opens bridge dialogue")
		await _tap(PUNCH)
		_expect(game.state == "dialogue", "repeated punches cannot choose a dialogue answer")
		await _tap(Vector2(790, 245))
		_expect(game.state == "clear" and not game.has_photo, "explicitly select the second answer")
	main.queue_free()
