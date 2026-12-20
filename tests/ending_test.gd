extends SceneTree

const EndingView = preload("res://ending_view.gd")
const Combat = preload("res://combat.gd")

var failures := 0


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_expect(EndingView.SCORE_REVEAL > 4.88, "results wait for the rescue and the full escape before dawn")
	_expect(EndingView.SCORE_REVEAL - EndingView.DAWN - 0.65 >= 5.8,
		"keep both port captions fully visible before the results cover them")
	var main := preload("res://main.tscn").instantiate()
	preload("res://tests/test_game.gd").mount(root, main, true)
	var game: Combat = main.game
	await physics_frame
	await physics_frame
	_expect(main.run_time == 0.0, "the title does not count toward completion time")
	main.begin_slot(1, false)
	await physics_frame
	await physics_frame
	Input.action_press("east")
	for frame in 12:
		await physics_frame
	await _tap(KEY_P)
	var paused_time: float = main.run_time
	for frame in 20:
		await physics_frame
	_expect(main.paused and main.run_time == paused_time, "the pause menu freezes the run clock")
	await _tap(KEY_P)
	Input.action_press("kick")
	for frame in 1200:
		await physics_frame
		if not game.enemies.is_empty() and game.enemies[0].pos.x - game.hero.pos.x <= 110.0:
			Input.action_release("east")
		if game.station.cleared > 0 or game.state != "fight":
			break
	Input.action_release("east")
	Input.action_release("kick")
	_expect(game.station.cleared == 1 and game.cash == 60, "the first wave ends with its one $60 payout")
	_expect(game.enemies_defeated == 1, "the first defeated enemy counts toward the ending")
	_expect(main.run_time > 0.0, "playing advances the run clock")
	Input.action_press("east")
	for frame in 260:
		await physics_frame
		if not game.enemies.is_empty():
			break
	Input.action_release("east")
	for frame in 2400:
		await physics_frame
		if game.state == "lost":
			break
	_expect(game.state == "lost", "the hero loses the next wave by standing still")
	_expect(game.deaths == 1, "a loss records one death")
	var lost_time: float = main.run_time
	for frame in 20:
		await physics_frame
	_expect(main.run_time == lost_time and game.deaths == 1, "waiting on the loss screen freezes statistics")
	_expect(main.failed_attempt_time > 0.0 and main.run_time == 0.0,
		"the first failed attempt is timed separately from the clear clock")
	await _tap(KEY_C)
	_expect(game.cash == 0 and game.station.cleared == 0, "street retry rolls back the wave reward")
	_expect(game.enemies_defeated == 1 and game.deaths == 1, "retry keeps the actual play history")
	_expect(main.run_time < 0.1, "C restarts the clear clock at the street entrance")
	await _tap(KEY_R)
	await _tap(KEY_DOWN)
	await _tap(KEY_J)
	_expect(game.enemies_defeated == 0 and game.deaths == 0 and main.run_time < 0.1
		and main.failed_attempt_time == 0.0,
		"the replay key clears all completion statistics")
	_expect(game.stage == 0 and game.cash == 0 and game.hero.max_hp == 100 and game.started,
		"the replay key starts a fresh campaign")
	game = null
	main.queue_free()
	await process_frame
	# Fixed FPS advances the test faster than the realtime audio mixer.
	OS.delay_msec(100)
	await process_frame
	if failures == 0:
		print("Ending: run statistics, loss, retry and replay passed")
	quit(int(failures > 0))


func _tap(code: Key) -> void:
	Input.parse_input_event(_key(code, true))
	Input.flush_buffered_events()
	await physics_frame
	await physics_frame
	Input.parse_input_event(_key(code, false))
	Input.flush_buffered_events()
	await physics_frame


func _key(code: Key, pressed: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	return event
