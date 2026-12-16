extends SceneTree

const Main = preload("res://main.tscn")
const Race = preload("res://race.gd")

var failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main := Main.instantiate()
	preload("res://tests/test_game.gd").mount(root, main, true)
	main.begin_slot(1, false)
	await physics_frame
	await physics_frame
	main.game.stage = 2
	main.game._load_encounter()
	main.game.cash = 1000
	main.game.hero.hp = 70
	main.game.checkpoint_stage = 2
	main.game._checkpoint = main.game._progress_snapshot()
	await process_frame

	await _tap(KEY_E)
	_expect(main.race == null and not main.shopping, "E at the river spawn has no interaction")
	main.game.hero.pos.x = 930.0
	await _tap(KEY_E)
	_expect(main.race == null and main.shopping, "E at the bicycle opens the shop")
	await _tap(KEY_2)
	await _tap(KEY_4)
	await _tap(KEY_5)
	_expect(main.game.cash == 430 and main.game.supply_damage_scale == 0.8
		and main.game.supply_attack_scale == 1.2, "permanent and single-battle supplies can be bought")
	var bought: Dictionary = main.game._progress_snapshot()
	await _tap(KEY_ESCAPE)
	_expect(not main.shopping and not main.paused, "Esc closes only the shop")
	await _tap(KEY_E)
	await _frame()
	await _tap(KEY_E)
	_expect(not main.shopping and main.race == null, "E closes only the shop")

	main.game.hero.pos.x = 170.0
	main.game.hero.height = 20.0
	await _tap(KEY_E)
	_expect(main.race == null, "E while airborne beside the bench cannot enter")
	main.game.hero.height = 0.0
	main.game.hero.facing = -1
	var feet: Vector2 = main.game.hero.pos
	var time: float = main.run_time
	await _tap(KEY_E, 3)
	_expect(main.race != null, "E beside the stone bench enters the race")
	_expect(main.run_time == time, "the entry physics frame freezes the run timer")
	_expect(not main.scenery.visible and not main.chief.visible and main.sound._paused,
		"the race hides the main scene and pauses its soundtrack")
	_key(KEY_J, true)
	_key(KEY_D, true)
	await _frame()
	await _tap(KEY_B)
	_expect(main.race == null, "B returns to the river")
	_expect(main.run_time == time and main.game.hero.pos == feet and main.game.hero.facing == -1,
		"the return frame preserves time, position and facing")
	await _frame()
	_expect(main.game.hero.pos == feet and main.game.attack_count == 0 and main.run_time == time,
		"held steering and gas cannot move or attack in the main scene")
	_expect(main.scenery.visible and not main.sound._paused, "the river and its soundtrack return")
	_key(KEY_J, false)
	_key(KEY_D, false)
	await _frame()
	_expect(main.run_time > time, "main progress time resumes after releasing the race controls")
	_expect(main.game._progress_snapshot() == bought and main.failed_attempt_time == 0.0,
		"returning preserves purchased supplies, growth, health, cash and failed attempt time")

	if not await _check_pause_and_results(main):
		failed += 1
	main.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("Race entry: %d failed" % failed)
	quit(1 if failed > 0 else 0)


func _check_pause_and_results(main) -> bool:
	await _tap(KEY_E)
	if main.race == null:
		printerr("FAIL: the bench cannot be revisited after leaving")
		return false
	_expect(main.race.mode == "ready", "abandoning the race brings back the starting grid")
	await _tap(KEY_V)
	_expect(main.race_reduced, "V enables reduced motion")
	await _tap(KEY_M)
	_expect(main.quiet, "M mutes the race and main game")
	_key(KEY_J, true)
	await _frame()
	_expect(main.race.mode == "count", "J starts the countdown")
	await _frame(155)
	_expect(main.race.mode == "race" and main.race.p.v > 0.0, "holding J through the countdown accelerates at green")
	_key(KEY_J, false)

	main.race.p.v = 25.0
	_key(KEY_SHIFT, true, true)
	_key(KEY_RIGHT, true, true)
	await _frame()
	_expect(main.race.p.drift == 1.0, "physical Shift and Right initiate a drift together")
	main.race.p.charge = 0.6
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var clock: float = main.race.clock
	var speed: float = main.race.p.v
	await _tap(KEY_B)
	await _tap(KEY_C)
	await _tap(KEY_E)
	_key(KEY_J, true)
	await _frame()
	_expect(main.paused and main.race.clock == clock and main.race.p.v == speed and not main.race_album,
		"focus loss freezes the race and blocks leaving, restarting, opening the album and driving")
	_key(KEY_SHIFT, false)
	_key(KEY_RIGHT, false)
	await _tap(KEY_ESCAPE)
	await _frame(3)
	_expect(not main.paused and main.race.p.v < speed and main.race.p.turbo == 0.0,
		"resuming ignores held throttle and cannot boost from a Shift released during pause")
	_key(KEY_J, false)
	await _frame()

	_prepare_finish(main.race, false)
	await _frame()
	_expect(main.race.mode == "finish" and main.race.position > 1 and not main.race_won,
		"losing keeps the commemorative film locked")
	await _tap(KEY_E)
	_expect(not main.race_album, "E cannot open the film from a losing result")
	await _tap(KEY_C)
	_expect(main.race.mode == "count" and main.race.lap == 1 and main.race.position == 4,
		"C starts a fresh race after a loss")
	await _tap(KEY_P)
	var count: float = main.race.count
	await _frame(10)
	_expect(main.race.count == count, "pausing freezes the countdown")
	await _tap(KEY_P)
	await _frame(152)

	_prepare_finish(main.race, true)
	await _frame()
	_expect(main.race.mode == "finish" and main.race.position == 1 and main.race_won,
		"first place earns the commemorative film")
	await _tap(KEY_E, 3)
	_expect(main.race_album, "holding E at a winning result opens the film only once")
	await _frame()
	await _tap(KEY_E)
	_expect(main.race == null, "a fresh E closes the film and returns to the river")
	await _frame()
	await _tap(KEY_E)
	_expect(main.race_album, "E at the bench reopens the earned film")
	await _tap(KEY_C)
	_expect(not main.race_album and main.race.mode == "count" and main.race_won,
		"C from the film replays the race and keeps the earned film")
	await _tap(KEY_B)
	await _frame()

	main.game.hero.pos.x = 1259.0
	await _tap(KEY_D, 3)
	_expect(main.game.stage == 3 and main.game.supply_damage_scale == 0.8
		and main.game.supply_attack_scale == 1.2, "the normal exit carries the supplies to Second Market")
	main.game.state = "lost"
	await _tap(KEY_B)
	_expect(main.game.stage == 2 and main.race_won and main.game.cash == 1000
		and main.game.hero.hp == main.game.hero.max_hp and main.game.supply_damage_scale == 1.0,
		"boss loss returns to the river with the film and restores the pre-purchase checkpoint")
	main.game.hero.pos.x = 170.0
	await _frame()
	await _tap(KEY_E)
	_expect(main.race_album, "the film is still available after the boss checkpoint return")
	await _tap(KEY_P)
	await _tap(KEY_R)
	await _tap(KEY_DOWN)
	await _tap(KEY_J)
	_expect(main.game.stage == 0 and main.game.started and main.race == null
		and not main.race_won and not main.race_album and not main.paused
		and main.run_time < 0.1 and main.failed_attempt_time == 0.0,
		"R from the paused film starts a clean run at the station")
	return true


func _prepare_finish(race: Race, win: bool) -> void:
	race.p.s = Race.L * 2.0 - 0.05
	race.p.v = 32.0
	race.lap = 2
	race.clock = 110.0
	race.stats.laps.append(55.0)
	if not win:
		for rival: Dictionary in race.bots:
			rival.s = Race.L * 2.0
			rival.time = 100.0


func _frame(frames := 1) -> void:
	for frame in frames:
		await physics_frame
	await process_frame

func _tap(code: Key, frames := 1) -> void:
	_key(code, true)
	await _frame(frames)
	_key(code, false)


func _key(code: Key, pressed: bool, shifted := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	event.shift_pressed = shifted
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failed += 1
		printerr("FAIL: " + label)
