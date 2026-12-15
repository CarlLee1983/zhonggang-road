extends SceneTree

const Combat = preload("res://combat.gd")
const FRAME := 1.0 / 60.0

var failed := 0


func _initialize() -> void:
	for test: Callable in [
		_test_first_wave, _test_path, _test_settlement, _test_armor, _test_exclusions,
		_test_timers, _test_landing, _test_landing_order, _test_wall, _test_crossover,
		_test_interruption, _test_waves, _test_retry,
	]:
		_expect(test.call() == true, "%s completed" % test.get_method())
	print("Throw collisions: %d failed" % failed)
	quit(1 if failed > 0 else 0)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failed += 1
		push_error(label)


func _grab(game: Combat, move := Vector2.ZERO) -> void:
	var controls := Combat.Controls.new()
	controls.grab_pressed = true
	game.step(FRAME, move, false, false, false, -1, false, false, false, controls)


func _test_first_wave() -> bool:
	var game := Combat.new()
	for frame in 190:
		if frame in [115, 153]:
			_grab(game)
		else:
			game.step(FRAME, Vector2.RIGHT if frame < 110 else Vector2.ZERO, false, false, false)
		if frame == 178:
			_expect(game.enemies[0].hp == 28, "no cargo damage before landing")
	_expect(game.enemies[0].hp == 18 and game.rating.hits == 2 and game.energy == 1,
		"the first throw breaks cargo for ten extra damage and a hit without extra energy")
	_expect(is_equal_approx(game.rating.progress(), 0.875), "throw, varied hit and chain bonus earn 35 points")
	return true


func _street() -> Combat:
	var game := Combat.new()
	for frame in 80:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	var body := game.enemies[0]
	body.pos = game.hero.pos + Vector2(55, 0)
	_grab(game)
	return game


func _foe(game: Combat, x: float, y := 0.0) -> Combat.Fighter:
	var foe := Combat.Fighter.new(game.hero.pos + Vector2(x, y), 100, 1, -1)
	foe._pose_time = 2.0
	foe.pose = "hurt"
	game.enemies.append(foe)
	return foe


func _test_path() -> bool:
	for direction in [1, -1]:
		var game := _street()
		var x := 165.0 if direction == 1 else -105.0
		var other := _foe(game, x)
		var behind := _foe(game, -x)
		var adjacent := _foe(game, x, 65)
		var distant := _foe(game, x + direction * 120)
		_grab(game, Vector2.RIGHT * direction)
		_expect(other.hp == 100, "no collision on release")
		var impacts := 0
		for frame in 50:
			game.step(FRAME, Vector2.ZERO, false, false, false)
			for impact in game.throw_impacts:
				impacts += 1
				_expect(impact.target == other and not impact.cargo and impact.direction == direction,
					"impact identifies the struck enemy and throw direction")
				_expect(other.pose == "launched" and not other.thrown, "secondary launch cannot chain")
		_expect(other.hp == 84 and impacts == 1 and game.rating.hits == 2 and game.energy == 1,
			"throw %d strikes once while crossing the lane" % direction)
		_expect(behind.hp == 100 and adjacent.hp == 100 and distant.hp == 100,
			"no hits behind, on another lane, or via the secondary launch")
	return true


func _test_settlement() -> bool:
	var game := _street()
	var body := game.grabbed
	body.hp = 40
	var other := _foe(game, 125)
	other.hp = 10
	other.elite = true
	game.cargo_pos = game.hero.pos + Vector2(198, 0)
	_grab(game)
	game.step(0.48, Vector2.ZERO, false, false, false)
	_expect(not body.thrown and game.enemies_defeated == 2 and game.enemies.is_empty() and game.station.cleared == 1,
		"one long step includes both the elite knockout and lethal cargo impact")
	_expect(game.rating.hits == 3 and game.rating.rank == 1 and is_equal_approx(game.rating.progress(), 0.2),
		"three hits and two collision bonuses earn 50 points")
	_expect(game.throw_impacts.size() == 2 and game.throw_impacts[1].cargo and game.throw_impacts[1].target == body,
		"both impacts survive wave settlement")
	game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.throw_impacts.is_empty() and game.cash == 110 and game.enemies_defeated == 2,
		"impacts last one step and elite and wave rewards settle once")
	return true


func _test_armor() -> bool:
	var game := _street()
	var heavy := _foe(game, 125)
	heavy._style = "heavy"
	heavy.pose = "punch"
	var elite := _foe(game, 150)
	elite.elite = true
	var light := _foe(game, 178)
	_grab(game)
	game.step(0.44, Vector2.ZERO, false, false, false)
	_expect(heavy.hp == 84 and heavy.pose == "punch" and elite.hp == 84 and elite.pose == "hurt",
		"armor keeps the punch active and an elite takes a normal hit")
	_expect(light.pose == "launched" and light.launch_progress == 0.0,
		"secondary launch starts on impact even if the time step spans most of the flight")
	return true


func _test_exclusions() -> bool:
	for action in ["knee", "kick", "lethal", "late", "lane"]:
		var game := _street()
		var body := game.grabbed
		var other := _foe(game, 170, 65 if action in ["late", "lane"] else 0)
		game.cargo_pos = game.hero.pos + Vector2(198, 65 if action in ["late", "lane"] else 0)
		if action == "lethal":
			body.hp = 30
		var controls := Combat.Controls.new()
		controls.punch_pressed = action == "knee"
		controls.kick_pressed = action == "kick"
		controls.grab_pressed = action not in ["knee", "kick"]
		game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
		game.step(0.48, Vector2.ZERO, false, false, false)
		if action == "late":
			other.pos = body.pos
			game.cargo_pos = body.pos
		game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(other.hp == 100 and game.cargo_pos != Vector2.ZERO and game.rating.hits == 1,
			"%s has no follow-up damage" % action)
	return true


func _test_retry() -> bool:
	var game := _street()
	_grab(game)
	game.state = "lost"
	game.retry_checkpoint()
	_expect(game.enemies.is_empty() and game.throw_impacts.is_empty() and game.cargo_pos == Vector2.ZERO,
		"retry clears the flight and cargo")
	for frame in 80:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.cargo_pos == Vector2(1105, 600) and game.rating.hits == 0, "fresh cargo on retry")
	return true


func _test_wall() -> bool:
	var game := _street()
	game.hero.pos.x = game.station.enemy_right - 100.0
	game.grabbed.pos = game.hero.pos + Vector2(65, 0)
	game.cargo_pos = Vector2(game.station.enemy_right, 600)
	_grab(game)
	game.step(0.3, Vector2.ZERO, false, false, false)
	_expect(game.cargo_pos != Vector2.ZERO, "clamping at the wall cannot break the pile midair")
	game.step(0.15, Vector2.ZERO, false, false, false)
	_expect(game.cargo_pos == Vector2.ZERO and game.rating.hits == 2, "landing at the wall breaks the pile")
	return true


func _test_crossover() -> bool:
	var game := _street()
	var foe := _foe(game, -5)
	_grab(game, Vector2.LEFT)
	game.step(0.16, Vector2.ZERO, false, false, false)
	_expect(foe.hp == 100, "back throw must cross the hero before it can damage a foe")
	game.step(0.12, Vector2.ZERO, false, false, false)
	_expect(foe.hp == 84, "foe just behind the hero is hit after crossover")
	return true


func _test_interruption() -> bool:
	var game := _street()
	var body := game.grabbed
	body.hp = 200
	game.energy = 8
	game.cargo_pos = game.hero.pos + Vector2(198, 0)
	_grab(game)
	game.step(0.35, Vector2.ZERO, false, false, false)
	_expect(game.use_special(0.0, Vector2.ZERO, 1), "burst interrupts the throw before landing")
	game.step(0.8, Vector2.ZERO, false, false, false)
	_expect(not body.thrown and body.hp == 105 and game.cargo_pos != Vector2.ZERO,
		"an interrupted throw cannot break cargo")
	return true


func _test_waves() -> bool:
	for rear in [false, true]:
		var game := Combat.new()
		var wave: Dictionary = game.station.waves[0]
		wave.foes = [[Vector2(1080, 600), 100, 1, "heavy"]]
		if rear:
			wave.rear = [Vector2(0, 600), 100, 1]
		for frame in 80:
			game.step(FRAME, Vector2.RIGHT, false, false, false)
		_expect((game.cargo_pos != Vector2.ZERO) == rear, "cargo requires a throwable foe including reinforcements")
	return true


func _test_landing() -> bool:
	for dt in [FRAME, 0.48]:
		for x: int in [150, 240, 244]:
			var game := _street()
			game.grabbed.hp = 40
			game.cargo_pos = game.hero.pos + Vector2(x, 0)
			_grab(game)
			for frame in (29 if dt == FRAME else 1):
				game.step(dt, Vector2.ZERO, false, false, false)
			# The landing is at +199. Only the +240 pile is within 44 pixels.
			var hit := x == 240
			_expect((game.enemies_defeated == 1) == hit and (game.rating.hits == 2) == hit,
				"cargo at +%d resolves against the landing point at dt %.4f" % [x, dt])
	return true


func _test_timers() -> bool:
	var game := _street()
	var body := game.grabbed
	var other := _foe(game, 150)
	_grab(game)
	for foe: Combat.Fighter in [body, other]:
		foe.boost_time = 0.3
		foe.block_time = 0.5
		foe._recovery = 0.6
	game.step(0.31, Vector2.ZERO, false, false, false)
	_expect(other.hp == 84 and body.thrown, "the timer check spans a midflight collision")
	for foe: Combat.Fighter in [body, other]:
		_expect(foe.boost_time == 0.0 and is_equal_approx(foe.block_time, 0.19)
			and is_equal_approx(foe._recovery, 0.29), "status timers advance once during flight and on impact")
	return true


func _test_landing_order() -> bool:
	for dt in [FRAME, 0.48]:
		var game := _street()
		game.grabbed.hp = 40
		var other := _foe(game, 232)
		game.cargo_pos = game.hero.pos + Vector2(240, 0)
		_grab(game)
		# Release consumes the first of 28 ticks to touchdown.
		for frame in (27 if dt == FRAME else 1):
			game.step(dt, Vector2.ZERO, false, false, false)
		_expect(other.hp == 84 and game.enemies_defeated == 1 and game.rating.hits == 3,
			"last flight contact precedes the lethal cargo hit at dt %.4f" % dt)
	return true
