extends SceneTree

const Combat = preload("res://combat.gd")
const Route = preload("res://route.gd")
const EndingView = preload("res://ending_view.gd")

var failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main := preload("res://main.tscn").instantiate()
	preload("res://tests/test_game.gd").mount(root, main, true)
	main.begin_slot(1, false)
	await physics_frame
	await physics_frame
	await process_frame
	if not await _play(main):
		failed += 1
	main.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("Ghost ship input failures: ", failed)
	quit(1 if failed else 0)


func _play(main: Node) -> bool:
	var game: Combat = main.game
	for stage in [1, 4]:
		game.stage = stage
		game.station = preload("res://station.gd").new(stage)
		game.station.cleared = game.station.waves.size()
		game.state = "clear"
		await process_frame
		_expect(not (game.has_plaza_shadow if stage == 1 else game.has_movie), "review is optional")
		await _tap(KEY_E)
		_expect(game.has_plaza_shadow if stage == 1 else game.has_movie, "E reviews the clue at stop %d" % stage)
	game.stage = Route.FINAL_STAGE
	game.station = null
	game.state = "won"
	game.has_ticket = true
	game.has_photo = true
	game.has_manifest = true
	main.run_time = 45.0
	main.ending_time = EndingView.DAWN
	for frame in 355:
		await process_frame
	_expect(not game.has_fourth_flash, "the first three flashes do not count")
	for frame in 8:
		await process_frame
	_expect(game.has_fourth_flash and game.state == "won", "fourth flash recorded before boarding")
	for frame in 205:
		await process_frame
	if game.state != "fight":
		printerr("FAIL: all three items must lead from rescue to the deck")
		return false
	_expect(game.ghost_room == 0 and main.run_time < 45.1, "the rescue and introduction are untimed")
	game.enemies[0].hp = 1
	game.enemies[0].pos = game.hero.pos + Vector2(75, 0)
	await _tap(KEY_J)
	_expect(game.state == "clear" and main.finish == null, "deck victory does not replay the port finale")
	game.hero.pos.x = Combat.EXIT_X
	Input.action_press("east")
	for frame in 80:
		await process_frame
		if game.ghost_room == 1:
			break
	Input.action_release("east")
	_expect(game.ghost_room == 1 and main.intro == null, "right enters the mirror room directly")
	var entry_time: float = main.run_time
	for key in [KEY_C, KEY_B]:
		game.hero.hp = 1
		game.hero.facing = -1
		for frame in 480:
			await process_frame
			if game.state == "lost":
				break
		_expect(game.state == "lost", "the mirror can defeat the player")
		_expect(main.boss_hit_direction == -1 and main.spark.x > game.hero.pos.x,
			"a hit from behind follows the mirror's fist, not the hero's facing")
		await _tap(key)
		_expect(game.state == "fight" and game.ghost_room == (1 if key == KEY_C else 0), "retry destination")
		_expect(absf(main.run_time - (entry_time if key == KEY_C else 45.0)) < 0.1, "retry clock")
	await process_frame
	for room in [4, 5]:
		game.ghost_room = room - 1
		game.state = "clear"
		game.enemies.clear()
		game.hero.pos.x = Combat.EXIT_X
		await _tap(KEY_D)
		var clock: float = main.run_time
		for frame in 20:
			await process_frame
		_expect(game.ghost_room == room and game.ghost_enemy.in_intro() and main.run_time == clock,
			"room %d entrance freezes the clock" % room)
		await _tap(KEY_E)
		_expect(not game.ghost_enemy.in_intro() and main.run_time == clock, "E skips without spending time")
		await process_frame
		_expect(main.run_time > clock, "the first playable frame starts the clock")
	await _tap(KEY_R)
	await _tap(KEY_DOWN)
	await _tap(KEY_J)
	_expect(game.ghost_room == -1 and game.stage == 0 and not game.has_fourth_flash
		and not game.has_movie and not game.has_plaza_shadow and main.run_time < 0.1, "R restarts the run")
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
