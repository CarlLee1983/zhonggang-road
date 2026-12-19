extends SceneTree

const Combat = preload("res://combat.gd")
const FRAME := 1.0 / 60.0

var failed := 0


func _initialize() -> void:
	for test: Callable in [
		_test_shield, _test_shield_settlement, _test_escape, _test_heavy_stagger,
		_test_first_wave, _test_path, _test_settlement, _test_armor, _test_exclusions,
		_test_timers, _test_landing, _test_landing_order, _test_wall, _test_crossover,
		_test_throw_power, _test_waves, _test_retry, _test_push, _test_push_path,
		_test_push_input, _test_push_end, _test_cart_path, _test_cart_end, _test_pick, _test_toss, _test_miss,
		_test_drop, _test_pick_input, _test_pick_after_guard, _test_parcel_end, _test_base,
	]:
		_expect(test.call() == true, "%s completed" % test.get_method())
	print("Throw collisions: %d failed" % failed)
	quit(1 if failed > 0 else 0)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failed += 1
		push_error(label)


func _grab(game: Combat, move := Vector2.ZERO, down := false) -> void:
	var controls := Combat.Controls.new()
	controls.grab_pressed = true
	controls.grab_down = down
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


func _test_throw_power() -> bool:
	for before_release in [true, false]:
		var game := _street()
		var body := game.grabbed
		body.hp = 200
		game.energy = 8
		game.cargo_pos = game.hero.pos + Vector2(198, 0)
		var other := _foe(game, 165)
		if before_release:
			_expect(game.use_special(0.0, Vector2.ZERO, 1), "power during the grab")
		_grab(game)
		if not before_release:
			_expect(game.use_special(0.0, Vector2.ZERO, 1), "power during the throw")
		_expect(body.thrown and game.hero.pose == "throw", "power preserves the throw")
		game.step(0.8, Vector2.ZERO, false, false, false)
		_expect(not body.thrown and body.hp == (145 if before_release else 160) and game.cargo_pos == Vector2.ZERO,
			"power only boosts the initial throw, landing on cargo still costs ten HP")
		_expect(other.hp == 84 and game.energy == 1 and game.rating.hits == 3,
			"secondary collisions keep their damage and award no energy")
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
		_expect(game.cargo_is_cart == rear, "rear reinforcements count toward cart spawns")
	for index in [0, 2]:
		var game := Combat.new()
		game.station.cleared = index
		game.hero.pos.x = game.station.waves[index].at
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		_expect(game.cargo_has_top and game.cargo_is_cart == (index == 2),
			"opening station offers a pile in wave one and a cart in wave three")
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


func _pile() -> Combat:
	var game := Combat.new()
	for frame in 80:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	game.hero.pos = game.cargo_pos - Vector2(70, 0)
	game.enemies[0].pos = game.cargo_pos + Vector2(240, 65)
	game.enemies[0].pose = "hurt"
	game.enemies[0]._pose_time = 2.0
	return game


func _test_push() -> bool:
	var game := _pile()
	game.hero.pos.x -= 200
	game.cargo_pos.x -= 200
	var start := game.cargo_pos
	_grab(game)
	_expect(game.hero.pose == "kick" and game.hero.kick_facing == 1 and game.cargo_pos.x > start.x
		and game.attack_count == 0, "L pushes nearby cargo forward without a separate attack")
	for frame in 29:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.cargo_pos == Vector2.ZERO and game.throw_impacts.size() == 1
		and game.throw_impacts[0].pos == start + Vector2(340, -42), "cargo breaks at range")
	_expect(game.rating.hits == 0 and game.energy == 0, "a missed push earns no hits or energy")
	_expect(not game.can_attack(), "the shove keeps ground kick recovery")
	game.step(0.3, Vector2.ZERO, false, false, false)
	_expect(game.can_attack(), "the hero can attack again after recovery")
	return true


func _test_push_path() -> bool:
	for direction: int in [1, -1]:
		for dt in [FRAME, 0.6]:
			var game := _pile()
			var start := game.cargo_pos
			game.hero.facing = direction
			game.hero.pos.x = start.x - 70 * direction
			var closest := _foe(game, 210 * direction)
			var far := _foe(game, 315 * direction)
			var behind := _foe(game, -35 * direction)
			var adjacent := _foe(game, 145 * direction, 50)
			_expect(game.can_push_cargo(), "a reachable pile offers a push")
			_grab(game)
			_expect(not game.can_push_cargo() and game.cargo_direction == direction, "sliding cargo is unavailable")
			for frame in 30:
				game.step(dt, Vector2.ZERO, false, false, false)
				if not game.throw_impacts.is_empty():
					break
			_expect(closest.hp == 84 and closest.pose == "launched" and not closest.thrown
				and far.hp == 100 and behind.hp == 100 and adjacent.hp == 100,
				"cargo only launches the first foe in its lane, direction %d dt %.4f" % [direction, dt])
			_expect(game.throw_impacts.size() == 1 and game.throw_impacts[0].target == closest
				and game.throw_impacts[0].cargo and game.throw_impacts[0].direction == direction,
				"a hit breaks the pile at first contact")
			game.step(FRAME, Vector2.ZERO, false, false, false)
			_expect(game.throw_impacts.is_empty() and game.rating.hits == 1 and game.energy == 0
				and is_equal_approx(game.rating.progress(), 0.5), "one hit plus collision bonus without energy")
	return true


func _test_push_input() -> bool:
	var game := _pile()
	var close := _foe(game, 75)
	_expect(not game.can_push_cargo(), "a grab target takes priority over the push prompt")
	_grab(game)
	_expect(game.grabbed == close and game.cargo_direction == 0, "L still grabs in front of the pile")
	for reason in ["behind", "far", "lane", "air", "guard counter", "dodge counter"]:
		game = _pile()
		match reason:
			"behind": game.hero.facing = -1
			"far": game.hero.pos.x -= 20
			"lane": game.hero.pos.y += 50
			"air": game.hero.height = 25
			"guard counter": game.counter_time = FRAME
			"dodge counter": game.dodge_counter_time = FRAME
		_expect(not game.can_push_cargo(), "%s suppresses the prompt" % reason)
		_grab(game)
		_expect(game.cargo_direction == 0, "%s prevents pushing" % reason)
	return true


func _test_push_end() -> bool:
	var game := _pile()
	game.cargo_pos.x = game.station.enemy_right - 30
	game.hero.pos.x = game.cargo_pos.x - 60
	_grab(game)
	game.step(0.1, Vector2.ZERO, false, false, false)
	_expect(game.throw_impacts.size() == 1 and game.throw_impacts[0].target == null
		and game.throw_impacts[0].pos == Vector2(game.station.enemy_right, 558), "wall breaks cargo without a target")
	game = _pile()
	var foe := game.enemies[0]
	foe.pos.y = game.cargo_pos.y
	foe.hp = 16
	_grab(game)
	game.step(0.6, Vector2.ZERO, false, false, false)
	_expect(game.enemies_defeated == 1 and game.station.cleared == 1 and game.cargo_direction == 0
		and game.throw_impacts.size() == 1 and game.throw_impacts[0].target == foe, "lethal push settles the wave")
	game = _pile()
	_grab(game)
	game.state = "lost"
	game.retry_checkpoint()
	_expect(game.cargo_pos == Vector2.ZERO and game.cargo_direction == 0, "retry cancels an unfinished push")
	return true


func _test_pick() -> bool:
	var game := _pile()
	_expect(game.can_pick_parcel() and game.cargo_has_top, "the idle pile offers a top parcel")
	var base := game.cargo_pos
	_grab(game, Vector2.DOWN, true)
	_expect(game.carrying_parcel and not game.cargo_has_top and not game.can_push_cargo()
		and game.cargo_pos == base and game.cargo_direction == 0, "down L lifts only the top")
	game.step(0.25, Vector2.LEFT, false, false, false)
	_expect(game.carrying_parcel and game.hero.facing == -1 and game.hero.pos.x < base.x - 90,
		"the hero can walk and turn while carrying")
	_grab(game, Vector2.DOWN, true)
	_expect(not game.carrying_parcel and game.parcel_pos == game.hero.pos + Vector2.LEFT * 52 and game.can_pick_parcel(),
		"down L drops the parcel in front")
	_grab(game, Vector2.DOWN, true)
	_expect(game.carrying_parcel and game.parcel_pos == Vector2.ZERO, "the dropped parcel can be retrieved")
	return true


func _test_toss() -> bool:
	for direction: int in [1, -1]:
		for dt in [FRAME, 0.6]:
			var game := _pile()
			_grab(game, Vector2.DOWN, true)
			game.hero.facing = direction
			var far := _foe(game, 260 * direction)
			var near := _foe(game, 148 * direction)
			var adjacent := _foe(game, 80 * direction, 45)
			var behind := _foe(game, -29 * direction)
			_grab(game)
			if direction == -1:
				game.energy = 8
				_expect(game.use_special(0.0, Vector2.ZERO, 1), "activate power with a parcel in flight")
			_expect(game.hero.pose == "throw" and game.parcel_direction == direction
				and game.parcel_height > 0 and not game.can_pick_parcel(), "L throws the held parcel")
			for frame in 33:
				game.step(dt, Vector2.ZERO, false, false, false)
				if not game.throw_impacts.is_empty():
					break
			_expect(near.hp == 84 and far.hp == 100 and adjacent.hp == 100 and behind.hp == 100,
				"only the nearest foe ahead in the lane is hit, direction %d dt %.4f" % [direction, dt])
			_expect(game.throw_impacts.size() == 1 and game.throw_impacts[0].target == near
				and game.throw_impacts[0].cargo and game.throw_impacts[0].parcel
				and game.throw_impacts[0].height > 0, "one midair break on the struck foe")
			game.step(FRAME, Vector2.ZERO, false, false, false)
			_expect(game.parcel_pos == Vector2.ZERO and game.parcel_direction == 0 and game.parcel_height == 0
				and not game.carrying_parcel and game.throw_impacts.is_empty() and game.rating.hits == 1
				and is_equal_approx(game.rating.progress(), 0.5) and game.energy == 0, "one collision bonus and no energy")
	return true


func _test_miss() -> bool:
	var game := _pile()
	game.hero.pos.x = game.station.enemy_right - 500
	game.cargo_pos = game.hero.pos + Vector2(50, 0)
	_grab(game, Vector2.DOWN, true)
	var start := game.hero.pos
	_grab(game)
	var release := game.parcel_height
	game.step(0.20, Vector2.ZERO, false, false, false)
	_expect(game.parcel_height > release, "the parcel rises after release")
	game.step(0.32, Vector2.ZERO, false, false, false)
	_expect(game.parcel_height > 0 and game.parcel_height < release, "the parcel descends before landing")
	game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.throw_impacts.size() == 1 and game.throw_impacts[0].parcel
		and game.throw_impacts[0].target == null and is_equal_approx(game.throw_impacts[0].pos.x, start.x + 440)
		and game.rating.hits == 0 and not game.can_pick_parcel(), "a miss breaks at 440px without a bonus or refill")
	return true


func _test_drop() -> bool:
	for action in ["punch", "kick", "jump", "guard", "dodge", "hurt", "special", "charge"]:
		var game := _pile()
		_grab(game, Vector2.DOWN, true)
		var start := game.hero.pos
		if action == "special":
			game.energy = 8
			_expect(game.use_special(0.0, Vector2.ZERO, 1), "carrying allows specials")
		else:
			if action == "hurt":
				game.station.projectiles.append({"pos": start, "direction": -1, "remaining": 250.0})
			var controls := Combat.Controls.new()
			controls.guard_held = action == "guard"
			controls.dash_direction = -1 if action == "dodge" else 0
			controls.grab_pressed = action not in ["hurt", "charge"]
			game.step(FRAME, Vector2.ZERO, action == "punch", action == "kick", action == "jump",
				-1, false, action == "charge", false, controls)
			if action != "charge":
				_expect(game.hero.pose == action, "%s is not interrupted by carrying or simultaneous L" % action)
		_expect(not game.carrying_parcel and game.parcel_pos == start + Vector2(52, 0)
			and game.parcel_direction == 0, "%s leaves the parcel on the ground" % action)
	return true


func _test_pick_input() -> bool:
	var game := _pile()
	var foe := _foe(game, 70)
	_expect(not game.can_pick_parcel(), "a nearby enemy hides the pickup prompt")
	_grab(game, Vector2.DOWN, true)
	_expect(game.grabbed == foe and game.cargo_has_top, "down L still grabs first")
	for reason in ["air", "guard counter", "dodge counter", "jump", "guard"]:
		game = _pile()
		var controls := Combat.Controls.new()
		controls.grab_pressed = true
		controls.grab_down = true
		match reason:
			"air": game.hero.height = 25
			"guard counter": game.counter_time = FRAME
			"dodge counter": game.dodge_counter_time = FRAME
			"guard": controls.guard_held = true
		game.step(FRAME, Vector2.DOWN, false, false, reason == "jump", -1, false, false, false, controls)
		_expect(not game.carrying_parcel and game.cargo_has_top and game.cargo_direction == 0,
			"%s prevents picking up the top parcel" % reason)
	return true


func _test_parcel_end() -> bool:
	for mode in ["held", "loose", "airborne", "clear"]:
		var game := _pile()
		_grab(game, Vector2.DOWN, true)
		if mode == "clear":
			var foe := game.enemies[0]
			foe.pos = game.hero.pos + Vector2(30, 0)
			foe.hp = 16
			_grab(game)
			_expect(game.station.cleared == 1 and game.rating.hits == 1 and game.throw_impacts.size() == 1
				and game.throw_impacts[0].target == foe, "a point-blank throw can defeat the final foe")
		else:
			if mode != "held":
				_grab(game, Vector2.ZERO, mode == "loose")
			game.state = "lost"
			game.retry_checkpoint()
		_expect(not game.cargo_has_top and not game.carrying_parcel and game.parcel_pos == Vector2.ZERO
			and game.parcel_direction == 0 and game.parcel_height == 0, "%s clears parcel state" % mode)
	return true


func _test_base() -> bool:
	var game := _pile()
	_grab(game, Vector2.DOWN, true)
	_grab(game)
	game.step(0.6, Vector2.ZERO, false, false, false)
	_grab(game, Vector2.DOWN, true)
	_expect(game.can_push_cargo() and not game.can_pick_parcel() and not game.carrying_parcel,
		"down L cannot kick the base or take a second parcel")
	game = _pile()
	_grab(game, Vector2.DOWN, true)
	_grab(game, Vector2.DOWN, true)
	var loose := game.parcel_pos
	_grab(game)
	game.step(0.9, Vector2.ZERO, false, false, false)
	_expect(game.cargo_pos == Vector2.ZERO and game.parcel_pos == loose and game.can_pick_parcel(),
		"the loose parcel survives a push that breaks the base")
	return true


func _test_pick_after_guard() -> bool:
	for frames in [1, 12]:
		var game := _pile()
		var controls := Combat.Controls.new()
		controls.guard_held = true
		for frame in frames:
			controls.guard_pressed = frame == 0
			game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
		var start := game.hero.pos
		game.station.projectiles.append({"pos": start, "direction": -1, "remaining": 250.0})
		_grab(game, Vector2.DOWN, true)
		_expect(game.hero.hp == 90 and game.hero.pose == "hurt" and not game.perfect_guard
			and game.counter_time == 0 and not game.carrying_parcel and not game.cargo_has_top
			and game.parcel_pos == start + Vector2(52, 0),
			"releasing a %d-frame guard to pick up allows full damage and drops the parcel" % frames)
	return true


func _test_cart_path() -> bool:
	for direction: int in [1, -1]:
		for dt in [FRAME, 0.8]:
			var game := _pile()
			game.cargo_is_cart = true
			var start := Vector2(game.station.arena_left + 640, 600)
			game.cargo_pos = start
			game.hero.pos = start - Vector2(70 * direction, 0)
			game.hero.facing = direction
			var far := _foe(game, 520 * direction)
			var near := _foe(game, 190 * direction)
			var behind := _foe(game, -40 * direction)
			var adjacent := _foe(game, 210 * direction, 41)
			var beyond := _foe(game, 595 * direction)
			var impacts: Array[Dictionary] = []
			_grab(game)
			if direction == -1:
				game.energy = 8
				_expect(game.use_special(0.0, Vector2.ZERO, 1), "activate power while the cart rolls")
			for frame in 42:
				game.step(dt, Vector2.ZERO, false, false, false)
				impacts.append_array(game.throw_impacts)
				if game.cargo_direction == 0:
					break
			_expect(near.hp == 84 and far.hp == 84 and behind.hp == 100 and adjacent.hp == 100 and beyond.hp == 100,
				"cart hits each aligned foe once, direction %d dt %.4f" % [direction, dt])
			_expect(game.rating.hits == 2 and is_equal_approx(game.rating.progress(), 0.875) and game.energy == 0,
				"two cart contacts award two collision bonuses without energy")
			_expect(impacts.size() == 3 and impacts[0].target == near and not impacts[0].cargo
				and impacts[0].cart_hit == 1 and impacts[0].pos == start + Vector2(120 * direction, -90)
				and impacts[1].target == far and impacts[1].cart_hit == 2 and impacts[1].direction == direction
				and impacts[2].cargo and impacts[2].target == null and impacts[2].pos == start + Vector2(480 * direction, -42),
				"cart reports contacts in travel order then breaks at range")
	return true


func _test_cart_end() -> bool:
	for mode in ["wall", "retry", "clear", "throw"]:
		var game := _pile()
		game.cargo_is_cart = true
		var foe := game.enemies[0]
		match mode:
			"wall":
				game.cargo_pos.x = game.station.enemy_right - 30
				game.hero.pos.x = game.cargo_pos.x - 60
				_grab(game, Vector2.DOWN, true)
				_expect(game.carrying_parcel and game.cargo_is_cart, "the cart has a removable parcel")
				_grab(game, Vector2.DOWN, true)
				_grab(game)
				game.step(0.1, Vector2.ZERO, false, false, false)
				_expect(game.throw_impacts.size() == 1 and game.throw_impacts[0].cargo
					and game.throw_impacts[0].pos == Vector2(game.station.enemy_right, 558)
					and game.rating.hits == 0, "the empty cart breaks at the wall without scoring")
			"retry":
				_grab(game)
				game.state = "lost"
				game.retry_checkpoint()
			"clear":
				foe.pos = game.cargo_pos + Vector2(60, 0)
				foe.hp = 16
				_grab(game)
				game.step(FRAME, Vector2.ZERO, false, false, false)
				_expect(game.station.cleared == 1 and game.throw_impacts.size() == 1
					and game.throw_impacts[0].cart_hit == 1, "lethal cart contact survives wave settlement")
			"throw":
				foe.pos = game.hero.pos + Vector2(55, 0)
				_grab(game)
				_expect(game.grabbed == foe, "grabbing has priority over a cart")
				game.cargo_pos = game.hero.pos + Vector2(198, 0)
				_grab(game)
				game.step(0.48, Vector2.ZERO, false, false, false)
				_expect(game.rating.hits == 2 and game.throw_impacts.size() == 1
					and game.throw_impacts[0].cargo, "a thrown enemy breaks the cart on landing")
		_expect(not game.cargo_is_cart and game.cargo_pos == Vector2.ZERO and game.cargo_direction == 0,
			"%s clears the cart" % mode)
	return true


func _test_shield() -> bool:
	var game := _street()
	var captive := game.grabbed
	var controls := Combat.Controls.new()
	controls.guard_held = true
	for shot in 2:
		game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": 250.0})
		game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
		_expect(captive.hp == captive.max_hp - 10 and game.grabbed == null and game.energy == 0
			and game.hero.hp == (100 if shot == 0 else 95), "guard redirects just the first hit to the captive")
	return true


func _test_shield_settlement() -> bool:
	for mode in ["projectile", "melee", "rear", "heavy", "released"]:
		var game := _street()
		var captive := game.grabbed
		captive.hp = 1
		var controls := Combat.Controls.new()
		controls.guard_held = true
		game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
		_expect(game.grab_shield, "holding guard braces the captive")
		var next: Combat.Fighter
		if mode in ["melee", "heavy"]:
			var attacker := _foe(game, 78)
			attacker.pose = "warn"
			attacker.street_move = "heavy" if mode == "heavy" else ""
			attacker._visible_time = 1.0
			attacker._pose_time = FRAME
			next = _foe(game, 190)
			next.boost_time = 0.5
		else:
			controls.guard_held = mode != "released"
			game.station.projectiles.append({"pos": game.hero.pos, "direction": 1 if mode == "rear" else -1,
				"remaining": 250.0})
		game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
		_expect(not game.grab_shield and game.grabbed == null, "%s ends the shield" % mode)
		if mode in ["projectile", "melee"]:
			_expect(game.hero.hp == 100 and game.enemies_defeated == 1 and not game.enemies.has(captive)
				and game.energy == 0, "%s defeats the shield once" % mode)
			if mode == "projectile":
				_expect(game.station.cleared == 1, "a lethal interception settles the wave immediately")
			else:
				_expect(is_equal_approx(next.boost_time, 0.5 - FRAME), "shield death cannot skip the next foe")
		else:
			_expect(game.hero.hp < 100 and captive.hp == 1, "%s bypasses the shield" % mode)
	return true


func _test_escape() -> bool:
	var game := _street()
	var start := game.hero.pos
	var controls := Combat.Controls.new()
	controls.guard_held = true
	for frame in 96:
		game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
	_expect(game.grabbed == null and not game.grab_shield and not game.can_attack()
		and game.hero.pos.x == start.x - 48 and game.hero.hp == 100, "escape shoves the hero without damage")
	game.step(0.26, Vector2.ZERO, false, false, false)
	_expect(game.can_attack(), "escape leaves only a short opening")
	return true


func _test_heavy_stagger() -> bool:
	for pose in ["idle", "walk", "warn", "punch"]:
		var game := _pile()
		game.cargo_pos = Vector2.ZERO
		var heavy := Combat.Fighter.new(game.hero.pos + Vector2(60, 0), 100, 2, -1, "heavy")
		game.enemies.append(heavy)
		heavy.pose = pose
		heavy._visible_time = 1.0
		heavy._pose_time = 0.0 if pose in ["idle", "walk"] else 0.5
		_grab(game)
		_expect(game.grabbed == null and heavy.hp == 100 and game.energy == 0 and game.rating.hits == 0,
			"L cannot lift or score on a heavy")
		if pose in ["idle", "walk"]:
			_expect(heavy.pose == "hurt" and not game.can_attack(), "an unprepared heavy loses balance")
			for frame in 30:
				_grab(game)
			_expect(heavy.pose == "warn", "repeated L cannot keep a heavy staggered")
		else:
			_expect(heavy.pose == pose, "L cannot interrupt a committed heavy attack")
	return true
