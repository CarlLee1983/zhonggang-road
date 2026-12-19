extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0

var failed := 0


func _initialize() -> void:
	for test: Callable in [_test_damage, _test_power, _test_variety, _test_finishers, _test_defense,
			_test_timer, _test_progress, _test_chapter_reward]:
		_expect(test.call() == true, "%s completed" % test.get_method())
	print("Battle rating: %d failed" % failed)
	quit(1 if failed > 0 else 0)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failed += 1
		push_error(label)


func _street() -> Combat:
	var game := Combat.new()
	for frame in 150:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		if not game.enemies.is_empty():
			break
	var foe := game.enemies[0]
	foe.pos = game.hero.pos + Vector2(55, 0)
	foe.hp = 1000
	foe._recovery = 60.0
	return game


func _test_damage() -> bool:
	var game := _street()
	var pos := game.enemies[0].pos
	var guard := Combat.Fighter.new(pos, 100, Station.PATROL_KIND, -1, "patrol")
	game.enemies.append(guard)
	game.enemies.append(Combat.Fighter.new(pos, 1, 1, -1))
	game.enemies.append(Combat.Fighter.new(pos + Vector2(250, 0), 100, 1, -1))
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(game.enemies_defeated == 1 and guard.hp == 100 and game.energy == 2, "two targets damaged")
	_expect(game.rating.hits == 2 and game.rating.best == 2,
		"count each damaged enemy, including a kill, excluding a block and a miss")
	return true


func _test_power() -> bool:
	var game := _street()
	game.energy = 24
	game.step(FRAME, Vector2.ZERO, true, false, false)
	var before := game.rating.snapshot()
	var pos := game.enemies[0].pos
	var guard := Combat.Fighter.new(pos, 100, Station.PATROL_KIND, -1, "patrol")
	game.enemies.append(guard)
	game.enemies.append(Combat.Fighter.new(pos, 100, Station.GUARDIAN_KIND, -1))
	_expect(game.use_special(0.0, Vector2.ZERO, 1) and game.energy == 16 and game.station.noise == 1
		and game.rating.snapshot() == before, "activation makes noise without earning points or filling energy")
	game.step(0.4, Vector2.ZERO, true, false, false)
	_expect(game.rating.hits == 3 and game.energy == 18 and guard.hp == 100 and game.station.noise == 2,
		"two damaged targets each score and recharge, the blocked hit does neither")
	_expect(is_equal_approx(game.rating.progress(), 0.425), "power does not reset the repeated jab penalty")
	return true


func _test_variety() -> bool:
	var combo := _street()
	combo.step(FRAME, Vector2.ZERO, true, false, false)
	combo.step(0.4, Vector2.ZERO, true, false, false)
	combo.step(0.45, Vector2.ZERO, false, true, false)
	_expect(combo.hero.spin_kick and combo.rating.rank == 1, "JJK reaches C")
	var varied := _street()
	var repeated := _street()
	for index in 30:
		for game: Combat in [varied, repeated]:
			game.enemies[0].pos = game.hero.pos + Vector2(55, 0)
			var kick := game == varied and index % 2 == 1
			game.step(0.8, Vector2.ZERO, not kick, kick, false)
		if index == 2:
			_expect(varied.rating.rank == 1 and repeated.rating.rank == 0,
				"three varied strikes reach C before repeated jabs")
	_expect(repeated.rating.rank == 1 and is_equal_approx(repeated.rating.progress(), 0.08),
		"thirty repeated jabs earn 44 points as the reward falls to one")
	_expect(varied.rating.rank == 5 and varied.rating.peak == 5, "thirty alternating attacks reach SS")
	for index in range(30, 42):
		varied.enemies[0].pos = varied.hero.pos + Vector2(55, 0)
		varied.step(0.8, Vector2.ZERO, index % 2 == 0, index % 2 == 1, false)
		if index == 40:
			_expect(varied.rating.rank == 6, "610 points still fall short of MAX")
	_expect(varied.rating.hits == 42 and varied.rating.rank == 7 and varied.rating.peak == 7
		and varied.rating.progress() == 1.0, "sustained variation caps at MAX")
	return true


func _test_finishers() -> bool:
	var game := _street()
	var controls := Combat.Controls.new()
	controls.grab_pressed = true
	game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
	_expect(game.grabbed != null and game.rating.hits == 0, "holding a captive does not score")
	game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
	_expect(game.rating.hits == 1, "a throw scores once")
	for hold: float in [0.4, 0.9]:
		game = _street()
		game.energy = 24
		game.enemies.append(Combat.Fighter.new(game.enemies[0].pos, 1, 1, -1))
		_expect(game.use_special(hold, Vector2.ZERO, 1), "start special")
		for frame in 210:
			game.step(FRAME, Vector2.ZERO, false, false, false)
			if game.super_time < 0 and game.team_time < 0:
				break
		_expect(game.rating.hits == 2 and game.rating.remaining > 1.98,
			"special at %.1fs scores per target and freezes time through recovery" % hold)
	return true


func _box(game: Combat) -> void:
	game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": Station.BOX_RANGE})


func _test_defense() -> bool:
	for guard: bool in [true, false]:
		var game := _street()
		var controls := Combat.Controls.new()
		controls.guard_pressed = guard
		controls.guard_held = guard
		controls.dash_direction = 0 if guard else -1
		_box(game)
		_box(game)
		game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
		_expect(game.hero.hp == 100 and game.rating.progress() > 0.0 and game.rating.hits == 0
			and game.rating.remaining == 0.0, "perfect defense scores without adding hits")
	var game := _street()
	for index in 3:
		game.step(0.45, Vector2.ZERO, true, false, false)
	_box(game)
	game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.hero.hp < 100 and game.rating.rank == 0 and game.rating.peak == 1
		and game.rating.hits == 0 and game.rating.best == 3, "damage removes one grade and breaks the streak")
	return true


func _test_timer() -> bool:
	var game := _street()
	game.step(FRAME, Vector2.ZERO, true, false, false)
	var progress := game.rating.progress()
	for frame in 119:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.rating.hits == 1, "active streak before two seconds")
	game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.rating.hits == 0 and game.rating.remaining == 0 and game.rating.best == 1
		and game.rating.progress() == progress, "two seconds break only the streak")
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(game.rating.hits == 1 and game.rating.progress() == 0.375,
		"a jab after timeout still earns only five points")
	for frame in 120:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	game.enemies[0].hp = 1
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(is_equal_approx(game.rating.progress(), 0.425), "a second timeout preserves the two-point repeat")
	for frame in 180:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.enemies.is_empty() and game.rating.remaining == 2.0, "walking between waves freezes time")
	return true


func _test_progress() -> bool:
	var game := _street()
	game.step(FRAME, Vector2.ZERO, true, false, false)
	game.hero.hp = 1
	_box(game)
	game.step(FRAME, Vector2.ZERO, false, false, false)
	game.retry_checkpoint()
	_expect(game.state == "fight" and game.rating.best == 0, "retry discards failed street hits")
	game = _street()
	game.step(FRAME, Vector2.ZERO, true, false, false)
	game.station = null
	game.enemies.clear()
	game.stage = 2
	game.state = "rest"
	game.hero.pos.x = Combat.EXIT_X
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.stage == 3 and game.rating.best == 1, "same chapter preserves the record")
	for attempt in 2:
		var boss := game.enemies[0]
		boss.pos = game.hero.pos + Vector2(55, 0)
		boss.hp = 250
		game.step(FRAME, Vector2.ZERO, true, false, false)
		game.step(0.1, Vector2.ZERO, false, false, false)
		_expect(game.rating.remaining == 2 and game.rating.hits == 2, "boss transformation freezes the clock")
		game.state = "lost"
		game.retry_boss()
		_expect(game.rating.best == 1 and game.rating.hits == 1 and game.rating.progress() == 0.25,
			"retries restore the unmodified boss entry rating")
	game.stage = 6
	game.state = "clear"
	game.enemies.clear()
	game.hero.pos.x = Combat.EXIT_X
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.stage == 7 and game.rating.best == 0 and game.rating.progress() == 0, "new chapter resets rating")
	game = _street()
	game.step(FRAME, Vector2.ZERO, true, false, false)
	game.reset()
	_expect(game.rating.best == 0 and game.rating.hits == 0, "new run resets rating")
	return true


func _test_chapter_reward() -> bool:
	for previous_stage: int in [2, 28, 26]:
		var game := Combat.new()
		game.stage = previous_stage
		game.state = "clear"
		game.station = null
		game.hero.pos.x = Combat.EXIT_X
		for move: String in ["jab", "kick", "jab"]:
			game.rating.hit(move)
		game.rating.damaged()
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		for index in 10:
			game.rating.perfect_defense()
		game.state = "lost"
		game.retry_boss()
		_expect(game.cash == 0 and game.rating.peak == 1, "failed attempts discard higher grades")
		if previous_stage == 26:
			for next_tier in [2, 3]:
				game.enemies[0].pos = game.hero.pos + Vector2(55, 0)
				game.enemies[0].hp = 1
				game.step(FRAME, Vector2.ZERO, true, false, false)
				_expect(game.state == "fight" and game.cash == 0 and game.chapter_boss.tier == next_tier,
					"the port handoff preserves the grade without paying the bonus")
				for frame in 90:
					if game.chapter_boss.phase != "enrage":
						break
					game.step(FRAME, Vector2.ZERO, false, false, false)
			game.rating.damaged()
			_expect(game.rating.rank == 0 and game.rating.peak == 1, "the last fight keeps peak C")
		var boss := game.enemies[0]
		boss.pos = game.hero.pos + Vector2(55, 0)
		boss.hp = 1
		game.step(FRAME, Vector2.ZERO, true, false, false)
		var payout := 300 if previous_stage == 2 else 320
		_expect(game.cash == payout and game.state == ("won" if previous_stage == 26 else "clear"),
			"only chapter bosses pay for peak C despite finishing at D, stage %d" % game.stage)
		game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(game.cash == payout, "waiting after victory pays nothing more")
	return true
