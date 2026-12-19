extends SceneTree

const DistrictSteps = preload("res://tests/district_test_steps.gd")
const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	_test_pounce()
	_test_handbag()
	_test_guard()
	_test_phone()
	_test_retry()
	print("Seventh street failures: ", failures)
	quit(1 if failures else 0)


func _wave(number: int) -> Combat:
	var game := Combat.new()
	game.stage = 10
	game.station = Station.new(10, 0)
	_expect(DistrictSteps.advance(game, number - 1), "advance through wave %d" % (number - 1))
	_expect(game.cash == (145 if number == 5 else 245), "opening earnings before wave %d" % number)
	game.hero.pos.x = game.station.waves[number - 1].at
	_tick(game, 1, Vector2.RIGHT)
	return game


func _tick(game: Combat, frames: int, move := Vector2.ZERO) -> void:
	for frame in frames:
		game.step(FRAME, move, false, false, false)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _test_pounce() -> void:
	for dodge in [false, true]:
		var game := _wave(5)
		var dog := game.enemies[0]
		var health := game.hero.hp
		_tick(game, 40)
		_expect(dog.old_city == "pom" and dog.pose == "warn" and dog.height == 0,
			"the Pomeranian crouches before jumping")
		_tick(game, 45, Vector2.UP if dodge else Vector2.ZERO)
		_expect(dog.pose == "charge" and dog.height > 0.0, "the dog leaps down its announced lane")
		_tick(game, 30)
		_expect(dog.height == 0.0 and (game.hero.hp < health) != dodge, "the pounce lands and can be sidestepped")


func _test_handbag() -> void:
	for offset: Vector2 in [Vector2(120, 0), Vector2(121, 0), Vector2(108, 43)]:
		var game := _wave(9)
		var madam := game.enemies[0]
		for frame in 240:
			if madam.pose == "warn":
				break
			_tick(game, 1)
		_expect(madam.old_city == "madam" and madam.elite and madam.street_move == "handbag"
			and madam.pose == "warn" and absf(madam.pos.x - game.hero.pos.x) <= 108.0,
			"the elite madam closes to swinging distance before raising her handbag")
		var hp := game.hero.hp
		game.hero.pos = madam.pos + Vector2(madam.facing * offset.x, -offset.y)
		_tick(game, 62)
		_expect(game.hero.hp == hp and madam.pose == "warn", "the handbag warns for a full second")
		_tick(game, 2)
		var damage := 15 if offset == Vector2(120, 0) else 0
		_expect(madam.pose == "punch" and hp - game.hero.hp == damage,
			"the bag only hits when it reaches the hero's torso at %s" % offset)


func _test_guard() -> void:
	var game := _wave(9)
	_tick(game, 80)
	var guard := game.enemies[1]
	guard.pos = game.hero.pos + Vector2(80, 0)
	guard.facing = -1
	game.step(FRAME, Vector2.ZERO, false, true, false)
	_expect(guard.old_city == "guard" and guard.hp == guard.max_hp and guard.block_time > 0,
		"the guard blocks a frontal kick")
	for frame in 110:
		if guard.pose == "charge":
			break
		_tick(game, 1)
	_expect(guard.pose == "charge" and guard.street_move == "shoulder", "the guard follows with a shoulder rush")


func _test_phone() -> void:
	for ultimate in [false, true]:
		var game := _wave(9)
		_tick(game, 85)
		var madam := game.enemies[0]
		if ultimate:
			game.energy = Combat.MAX_ENERGY
			_expect(game.use_special(Combat.ULTIMATE_HOLD, Vector2.ZERO, 1), "ultimate starts")
			_tick(game, 45)
			_expect(game.station.phone_phase == "", "the phone waits for the ultimate")
			_tick(game, 30)
		else:
			madam.pos = game.hero.pos + Vector2(70, 0)
			madam.hp = 1
			game.step(FRAME, Vector2.ZERO, false, true, false)
		_expect(madam.hp == 0 and game.cash == 295, "either defeat pays the elite bounty once")
		_tick(game, 95)
		_expect(game.station.phone_phase == "" and game.state == "fight",
			"defeating the madam early preserves the next arrival")
		game.energy = Combat.TEAM_COST
		_expect(game.call_team(), "the team clears the remaining enemies")
		game.step(Combat.TEAM_DURATION, Vector2.ZERO, false, false, false)
		_expect(game.enemies.is_empty() and game.station.phone_phase == "look",
			"the defeated madam checks her phone once the street is empty")
		_tick(game, 50, Vector2.RIGHT)
		_expect(game.stage == 10 and game.station.phone_phase == "call", "she calls the port before departure")
		_tick(game, 120)
		_expect(game.state == "fight" and game.station.cleared == 9 and game.cash == 320
			and game.station.phone_phase == "" and game.station.phone_pos == Vector2.ZERO,
			"the scene ends and pays $25 without closing the street")
		_expect(DistrictSteps.advance(game, 12), "advance through wave 12")
		_expect(game.cash == 395, "no street bonus before the boutique boss")
		_expect(DistrictSteps.advance(game, 13), "advance through wave 13")
		_expect(game.state == "clear" and game.cash == 533, "the finale pays $18 plus $120 once")
		_tick(game, 160, Vector2.RIGHT)
		_expect(game.stage == 11 and game.state == "rest" and game.cash == 533, "the route opens to Top City")


func _test_retry() -> void:
	var game := _wave(9)
	_tick(game, 85)
	for hit in 2:
		game.energy = Combat.TEAM_COST
		_expect(game.call_team(), "team attacks the madam")
		game.step(Combat.TEAM_DURATION, Vector2.ZERO, false, false, false)
	_expect(game.cash == 295 and game.station.phone_pos != Vector2.ZERO, "the bounty precedes the call")
	game.hero.hp = 0
	_tick(game, 1)
	game.retry_checkpoint()
	_expect(game.station.cleared == 6 and game.cash == 195 and game.station.phone_pos == Vector2.ZERO,
		"a retry after the bounty clears the pending phone scene and rewinds the wallet")
