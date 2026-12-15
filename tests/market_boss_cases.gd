extends RefCounted

const Combat = preload("res://combat.gd")
const FRAME := 1.0 / 60.0

var _market_game: Callable
var _expect: Callable


func run(enter_market: Callable, check: Callable) -> void:
	_market_game = enter_market
	_expect = check
	_roundhouse_edges()
	_perfect_dodge()
	_dodge_first_pulse()
	_formation_and_counter()
	_sidekick_sweep()
	_phase_change()
	_tornado()


func _tick(game: Combat, count := 1, move := Vector2.ZERO, kick := false) -> void:
	for frame in count:
		game.step(FRAME, move, false, kick, false)


func _until(game: Combat, phase: String, limit := 360) -> int:
	for frame in limit:
		if game.market.phase == phase:
			return frame
		_tick(game)
	return -1


func _roundhouse_edges() -> void:
	for direction: int in [-1, 1]:
		for sample: Array in [
			[Vector2(177.75, 41.75), true], [Vector2(130, 42.25), false],
			[Vector2(178.25, 0), false], [Vector2(-12.25, 0), false],
			[Vector2(130, -41.75), true], [Vector2(130, -42.25), false],
		]:
			var game: Combat = _market_game.call()
			var boss: Combat.Fighter = game.enemies[0]
			var start := Vector2(760, 600)
			boss.pos = start
			game.hero.pos = start + Vector2(direction * 130.0, 0)
			_tick(game)
			var market := game.market
			_expect.call(market.move == "roundhouse" and market.direction == direction,
				"the market announces the same signature corridor in either direction")
			var offset: Vector2 = sample[0]
			var feet := start + Vector2(direction * offset.x, offset.y)
			game.hero.pos = feet
			var initial: int = game.hero.hp
			var windup := _until(game, "active")
			var expected: bool = sample[1]
			_expect.call(windup == 45 and market.zone.has_point(feet) == expected
				and market.is_live() and game.hero.hp == initial - (18 if expected else 0),
				"frame 45 resolves the depicted corridor edge at %s, facing %d" % [offset, direction])
			if not expected:
				_tick(game, 5)
				_expect.call(market.result == "dodge", "the missed roundhouse gives dodge feedback")
			else:
				_expect.call(market.result == "hit", "the landed roundhouse gives hit feedback")
	for gap_frame: int in [5, 36]:
		var game: Combat = _market_game.call()
		var boss: Combat.Fighter = game.enemies[0]
		game.hero.pos = boss.pos - Vector2(130, 0)
		_tick(game)
		game.hero.pos.y = 660
		_until(game, "active")
		_tick(game, gap_frame - 1)
		game.hero.pos = boss.pos - Vector2(130, 0)
		var hp: int = game.hero.hp
		_tick(game)
		_expect.call(not game.market.is_live() and game.hero.hp == hp,
			"entering the corridor between pulses or after the last kick deals no damage")


func _perfect_dodge() -> void:
	var game: Combat = _market_game.call()
	var boss: Combat.Fighter = game.enemies[0]
	game.hero.pos = boss.pos - Vector2(130, 0)
	game.energy = 0
	var hp := game.hero.hp
	_tick(game, 44)
	var controls := Combat.Controls.new()
	controls.dash_direction = 1
	game.step(FRAME, Vector2.ZERO, false, false, false, -1.0, false, false, false, controls)
	_expect.call(game.market.phase == "warn" and game.market.zone.has_point(game.hero.pos)
		and game.energy == 0 and game.dodge_counter_time == 0.0, "dashing inside a warning earns nothing")
	_tick(game)
	_expect.call(game.market.is_live() and game.market.zone.has_point(game.hero.pos)
		and game.hero.hp == hp and game.market.result != "hit" and game.energy == 1
		and is_equal_approx(game.dodge_counter_time, 0.45), "DD through a live roundhouse earns a counter without hit feedback")


func _dodge_first_pulse() -> void:
	var game: Combat = _market_game.call()
	game.hero.max_hp = 100
	game.hero.hp = 100
	game.enemies[0].hp = 255
	game.hero.pos = game.enemies[0].pos - Vector2(130, 0)
	_tick(game)
	_until(game, "warn")
	_tick(game, 83)
	var controls := Combat.Controls.new()
	controls.dash_direction = -1
	game.step(FRAME, Vector2.ZERO, false, false, false, -1.0, false, false, false, controls)
	_expect.call(game.market.move == "tornado" and game.dodge_counter_time > 0.0 and game.hero.hp == 100,
		"the first tornado pulse is perfectly dodged")
	_until(game, "recover")
	_expect.call(game.hero.hp == 76, "an evaded pulse does not use up the tornado damage cap")


func _formation_and_counter() -> void:
	for setup: Array in [[90.0, "palms", 42], [130.0, "roundhouse", 86], [280.0, "sidekick", 56]]:
		var game: Combat = _market_game.call()
		var boss: Combat.Fighter = game.enemies[0]
		var distance: float = setup[0]
		var attack: String = setup[1]
		game.hero.pos = boss.pos - Vector2(distance, 0)
		_tick(game)
		_expect.call(game.market.move == attack, "standing at %d px selects %s" % [distance, attack])
		var initial: int = game.hero.hp
		var max_hp: int = boss.hp
		_tick(game, 14, Vector2.DOWN)
		_expect.call(game.hero.hp == initial and game.market.phase == "warn", "%s warning is harmless" % attack)
		_until(game, "recover")
		_expect.call(game.hero.hp == initial and game.market.result == "dodge", "%s can be sidestepped" % attack)
		game.hero.pos = boss.pos - Vector2(85, 0)
		_tick(game, 1, Vector2.ZERO, true)
		_expect.call(boss.hp == max_hp - 24 and game.market.phase == "recover", "%s allows a full-power counter" % attack)
		var recovery_frames: int = setup[2]
		var remaining := _until(game, "warn")
		_expect.call(remaining >= recovery_frames - 1 and remaining <= recovery_frames + 2,
			"%s keeps its specified counter window" % attack)
		_expect.call(game.market.move != attack, "%s never repeats immediately" % attack)


func _sidekick_sweep() -> void:
	var game: Combat = _market_game.call()
	var boss: Combat.Fighter = game.enemies[0]
	game.hero.pos = boss.pos - Vector2(308, 0)
	_tick(game)
	var announced := game.market.zone
	var hp: int = game.hero.hp
	_until(game, "active")
	_tick(game, 8)
	_expect.call(game.hero.hp == hp, "the distant end of the sidekick path stays safe until the kick arrives")
	_tick(game, 16)
	_expect.call(game.market.zone == announced and game.hero.hp == hp - 15,
		"the sidekick crosses the full marked path and hits its distant end")


func _phase_change() -> void:
	var reference: Combat = _market_game.call()
	var changed: Combat = _market_game.call()
	var reference_boss: Combat.Fighter = reference.enemies[0]
	var boss: Combat.Fighter = changed.enemies[0]
	var reference_hp := reference.hero.hp
	var changed_hp := changed.hero.hp
	for game in [reference, changed]:
		game.hero.pos = boss.pos - Vector2(130, 0)
		_tick(game)
	var saved_zone: Rect2 = changed.market.zone
	# A real kick received during the wind-up takes the boss to exactly 50%.
	boss.hp = 261
	_tick(reference, 16)
	_tick(changed, 15)
	_tick(changed, 1, Vector2.ZERO, true)
	_expect.call(boss.hp == 255 and reference_boss.hp == 510 and not changed.market.enraged,
		"crossing half during the tell defers rage until the announced move finishes")
	var windup := _until(reference, "active")
	_expect.call(_until(changed, "active") == windup and changed.market.zone == saved_zone
		and changed.market.direction == reference.market.direction and changed.market.move == "roundhouse"
		and changed_hp - changed.hero.hp == reference_hp - reference.hero.hp, "crossing half preserves the strike direction, timing and damage")
	_until(changed, "recover")
	_expect.call(_until(changed, "enrage") == 86, "phase change preserves the full signature counter window")
	_expect.call(changed.market.enraged and boss.pose == "enrage", "the rage animation announces the next phase")
	_expect.call(_until(changed, "warn") >= 49 and changed.market.move == "tornado",
		"the next announcement can unlock the tornado")


func _tornado() -> void:
	for case: Array in [[Vector2.UP, 100, 0], [Vector2.DOWN, 100, 0],
		[Vector2.ZERO, 100, 35], [Vector2.ZERO, 125, 43]]:
		var dodge: Vector2 = case[0]
		var game: Combat = _market_game.call()
		game.hero.max_hp = case[1]
		game.hero.hp = case[1]
		var boss: Combat.Fighter = game.enemies[0]
		boss.hp = 255
		game.hero.pos = boss.pos - Vector2(130, 0)
		var initial: int = game.hero.hp
		_tick(game)
		_until(game, "warn")
		var zone: Rect2 = game.market.zone
		_expect.call(game.market.move == "tornado" and zone.has_point(game.hero.pos), "rage marks the tornado's arena-wide lane")
		var steps := 26 if dodge != Vector2.ZERO else 0
		_tick(game, steps, dodge)
		_expect.call(game.hero.hp == initial and game.market.phase == "warn", "the tornado warning deals no damage")
		var windup := _until(game, "active")
		_expect.call(windup + steps == 84, "tornado warns for 1.4 seconds")
		_expect.call(zone.has_point(game.hero.pos) == (dodge == Vector2.ZERO), "both escapes are reachable during the tell")
		var hits := int(game.hero.hp < initial)
		while game.market.phase == "active":
			var last_hp: int = game.hero.hp
			_tick(game)
			hits += int(game.hero.hp < last_hp)
		_expect.call(hits == (2 if dodge == Vector2.ZERO else 0), "tornado damages at most twice and leaves both safe lanes unharmed")
		_expect.call(initial - game.hero.hp == case[2], "tornado caps its total at 35% of maximum HP")
		_expect.call(_until(game, "warn") >= 132, "tornado leaves a 2.2-second fatigue window")
		_expect.call(game.market.move != "tornado", "a normal attack follows the tornado")
		if dodge == Vector2.ZERO and game.hero.max_hp == 100:
			# Preserve an actual position and stay alive long enough to observe the cooldown.
			var elapsed := 1.40 + 1.16 + 2.20
			var seen := false
			for frame in 1200:
				game.hero.hp = game.hero.max_hp
				var was_warning := game.market.phase == "warn" and game.market.move == "tornado"
				_tick(game)
				elapsed += FRAME
				if not was_warning and game.market.phase == "warn" and game.market.move == "tornado":
					_expect.call(elapsed >= 15.0 and elapsed <= 18.0, "tornado waits for an independent 15-second cooldown and then becomes eligible")
					seen = true
					break
			_expect.call(seen, "tornado can return after its cooldown")
