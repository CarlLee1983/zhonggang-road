extends SceneTree

const Combat = preload("res://combat.gd")
const Route = preload("res://route.gd")
const Station = preload("res://station.gd")

var failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for ticket in [false, true]:
		var main := preload("res://main.tscn").instantiate()
		preload("res://tests/test_game.gd").mount(root, main)
		await process_frame
		if not await _play_bridge(main, ticket):
			failed += 1
		if ticket and not await _resume_exchange(main):
			failed += 1
		main.queue_free()
		await process_frame
	# Let the audio mixer release the voices from both scenes.
	OS.delay_msec(100)
	await process_frame
	print("Bridge input failures: ", failed)
	quit(1 if failed else 0)


func _play_bridge(main: Node, ticket: bool) -> bool:
	var game: Combat = main.game
	game.has_ticket = ticket
	game.stage = Route.BRIDGE_STAGE
	game.station = Station.new(game.stage)
	game.hero.pos.x = game.station.waves[0].at
	await _tap(KEY_D)
	if game.enemies.size() != 1:
		printerr("FAIL: walking onto the bridge should start a solo encounter")
		return false
	var ghost: Combat.Fighter = game.enemies[0]
	ghost.pos = game.hero.pos + Vector2(60, 0)
	ghost.hp = 45
	_key(KEY_1, true)
	await process_frame
	await _tap(KEY_J)
	_expect(game.attack_count == 1 and game.state == "dialogue",
		"a jab crossing 20% HP opens the bridge dialogue")
	var feet := game.hero.pos
	var prompt_start: float = main.run_time
	_key(KEY_1, true, true)
	_key(KEY_K, true)
	_key(KEY_D, true)
	# A stray choice would have completed the entire exchange by now.
	for frame in 185:
		await process_frame
	_expect(is_equal_approx(main.run_time - prompt_start, 185.0 / 60.0),
		"waiting for an answer counts toward run time")
	_expect(game.state == "dialogue" and not game.has_photo,
		"holding 1 before the prompt and keyboard repeat do not choose an answer")
	_expect(game.attack_count == 1 and game.hero.pos == feet, "the prompt freezes combat")
	_key(KEY_1, false)
	await process_frame
	await _tap(KEY_1)
	if ticket:
		await _tap(KEY_P)
		var paused_at: float = main.run_time
		for frame in 12:
			await process_frame
		_expect(main.paused and main.run_time == paused_at, "P pauses the exchange clock")
		await _tap(KEY_P)
		var resumed_at: float = main.run_time
		await _tap(KEY_J)
		await _tap(KEY_2)
		for frame in 175:
			await process_frame
		_expect(is_equal_approx(main.run_time - resumed_at, 177.0 / 60.0),
			"the photo exchange counts toward run time after resuming")
		_expect(game.state == "dialogue" and not game.has_photo,
			"2 cannot skip the three-second photo exchange")
		for frame in 6:
			await process_frame
	else:
		_expect(game.state == "dialogue" and not game.has_photo, "1 requires the ticket")
		await _tap(KEY_2)
	_expect(game.state == "clear" and game.has_photo == ticket,
		"the chosen answer clears the bridge with the correct photo status (ticket=%s)" % ticket)
	for frame in 5:
		await process_frame
	_expect(game.attack_count == 1 and game.hero.pos == feet,
		"held kick and movement cannot leak out of dialogue")
	_key(KEY_K, false)
	_key(KEY_D, false)
	await process_frame
	await _tap(KEY_D)
	_expect(game.hero.pos.x > feet.x, "fresh input moves toward the exit after answering")
	return true


func _resume_exchange(main: Node) -> bool:
	_expect(main.begin_slot(1, false), "open an isolated slot for bridge dialogue")
	await process_frame
	var game: Combat = main.game
	game.has_ticket = true
	game.station = null
	game.stage = 16
	game.state = "clear"
	for stop in 2:
		game.hero.pos.x = Combat.EXIT_X
		game.step(1.0 / 60.0, Vector2.RIGHT, false, false, false)
	for complete in [false, true]:
		game.hero.pos.x = game.station.waves[0].at
		await _tap(KEY_D)
		if game.enemies.size() != 1:
			return false
		game.enemies[0].pos = game.hero.pos + Vector2(60, 0)
		game.enemies[0].hp = 45
		await _tap(KEY_J)
		await _tap(KEY_1)
		for frame in 179:
			await process_frame
		_expect(game.state == "dialogue" and main.session.saved_location(1) == "女鬼橋",
			"before delivery the saved location is still the bridge")
		if complete:
			for frame in 3:
				await process_frame
				if game.state == "clear":
					break
		var at_pause: float = main.run_time
		for key in [KEY_P, KEY_B, KEY_DOWN, KEY_J]:
			await _tap(key)
		_expect(main.menu.page == "title", "confirm return to title from the exchange")
		await process_frame
		await _tap(KEY_J)
		_expect(main.menu.page == "" and game.has_ticket and game.has_photo == complete,
			"resume only receives the delivered photo")
		if complete:
			_expect(game.stage == 18 and is_equal_approx(main.run_time, at_pause),
				"delivery immediately saves Tunghai and time spent in dialogue")
		else:
			_expect(game.stage == Route.BRIDGE_STAGE and game.state == "fight" and main.run_time == 0.0,
				"interrupted delivery returns to the bridge entry, discarding the attempt time")
		await process_frame
	return true


func _tap(code: Key) -> void:
	_key(code, true)
	await process_frame
	_key(code, false)


func _key(code: Key, down: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	event.echo = echo
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failed += 1
		printerr("FAIL: " + label)
