extends SceneTree

const Combat = preload("res://combat.gd")
const TrafficTactics = preload("res://tests/traffic_tactics.gd")
const DT := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	for test in [_test_crossing, _test_truck, _test_retries, _test_actions, _test_defense, _test_assistance]:
		if test.call() != true:
			failures += 1
	print("Chaoma traffic: %d failures" % failures)
	quit(int(failures > 0))


func _test_crossing() -> bool:
	var game := _enter()
	_expect(game.stage == 15 and game.state == "fight" and game.enemies.is_empty() and game.chapter_boss == null,
		"leaving the shop enters traffic before the boss")
	for frame in 40:
		game.step(DT, Vector2.RIGHT, false, false, false)
	_expect(game.hero.hp == 100 and game.state == "fight" and game.cash == 350,
		"the first warning allows time to change lanes and does not settle the boss reward")
	for frame in 50:
		game.step(DT, Vector2.RIGHT, false, false, false)
	_expect(game.hero.hp == 90 and game.traffic != null and game.traffic.cars[0].hit, "one taxi hit per pass, reduced by the snack")
	for frame in 2100:
		game.step(DT, Vector2.RIGHT, false, false, false)
		if game.state == "lost":
			break
	_expect(game.can_retry_boss() and game.deaths == 1, "holding right in danger cannot bypass the queue")
	game.retry_boss()
	_expect(game.hero.hp == 100 and game.traffic != null and game.supply_damage_scale < 1.0,
		"retry restores the start of the queue with supplies")
	TrafficTactics.cross(game)
	_expect(game.chapter_boss != null and game.hero.hp == 100 and game.enemies.size() == 1,
		"alternating lanes reaches the boss without damage")
	return true


func _test_truck() -> bool:
	var game := _enter()
	for frame in 210:
		game.step(DT, Vector2.DOWN, false, false, false)
	_expect(game.traffic != null and game.traffic.passed == 0 and game.hero.hp == 100,
		"waiting outside the taxi lane is safe but cannot advance the crossing")
	for frame in 420:
		game.step(DT, Vector2.RIGHT, false, false, false)
		if game.hero.hp < 100:
			break
	_expect(game.traffic != null and game.traffic.passed == 1 and game.hero.hp == 87,
		"the truck threatens the opposite lane and deals the reduced damage")
	return true


func _test_retries() -> bool:
	var game := _enter()
	for frame in 90:
		game.step(DT, Vector2.RIGHT, false, false, false)
	TrafficTactics.cross(game)
	_expect(game.hero.hp == 90 and game.chapter_boss != null, "the crossing injury carries into combat")
	_lose_boss(game)
	_expect(game.can_retry_boss(), "the boss can defeat the hero")
	game.retry_boss()
	_expect(game.traffic == null and game.hero.hp == 90 and game.supply_damage_scale < 1.0,
		"boss retry skips traffic and keeps supplies")
	_lose_boss(game)
	game.retry_checkpoint()
	_expect(game.stage == 14 and game.cash == 500 and game.supply_damage_scale == 1.0,
		"return to shop rolls back the snack")
	game.hero.pos.x = Combat.EXIT_X
	game.step(DT, Vector2.RIGHT, false, false, false)
	_expect(game.traffic != null, "leaving the shop requires crossing traffic again")
	return true


func _lose_boss(game: Combat) -> void:
	for frame in 3600:
		game.step(DT, Vector2.ZERO, false, false, false)
		if game.state == "lost":
			break


func _test_actions() -> bool:
	var game := _enter()
	game.energy = Combat.MAX_ENERGY
	_expect(not game.call_team() and not game.use_special(1.0, Vector2.RIGHT, 1)
		and game.energy == Combat.MAX_ENERGY, "no cinematic or energy loss while crossing")
	var controls := Combat.Controls.new()
	for frame in 420:
		controls.guard_held = frame % 80 >= 60
		controls.dash_direction = 1 if frame % 80 == 0 else 0
		var charge := frame % 80 == 24
		game.step(DT, Vector2.RIGHT, charge, false, false, -1, charge, false, false, controls)
	_expect(game.traffic != null and game.traffic.passed == 0 and game.enemies.is_empty(),
		"dash, charged punches and guard cannot bypass a blocked lane")
	return true


func _test_defense() -> bool:
	var game := _enter()
	for guard in [false, false, true]:
		_defend_pass(game, guard)
		_expect(game.hero.hp == 100 and not game.traffic.cars[0].hit,
			"a defended pass leaves the taxi intact")
		_expect(game.energy == 1 and game.rating.progress() == 0.25,
			"repeated dodges and guards share one first-lane reward")
	for frame in 120:
		game.step(DT, Vector2(1, 1), false, false, false)
		if game.traffic.passed == 1:
			break
	_defend_pass(game, false)
	_expect(game.energy == 2 and game.rating.progress() == 0.5, "the truck has its own defense reward")
	return true


func _defend_pass(game: Combat, guard: bool) -> void:
	for frame in 240:
		if game.traffic.warning > 0.0 and game.traffic.warning <= 0.05:
			break
		game.step(DT, Vector2.RIGHT, false, false, false)
	var controls := Combat.Controls.new()
	controls.guard_pressed = guard
	controls.dash_direction = 0 if guard else 1
	game.step(DT, Vector2.RIGHT, false, false, false, -1, false, false, false, controls)
	controls.guard_pressed = false
	controls.guard_held = guard
	controls.dash_direction = 0
	for frame in 15:
		game.step(DT, Vector2.RIGHT, false, false, false, -1, false, false, false, controls)


func _test_assistance() -> bool:
	var game := _enter()
	for loss in 2:
		_lose_boss(game)
		game.retry_boss()
	TrafficTactics.cross(game)
	for loss in 3:
		_lose_boss(game)
		_expect(game.can_accept_boss_assistance() == (loss == 2), "only boss losses unlock boss assistance")
		game.retry_boss(loss == 2)
	_expect(game.is_assisted(), "boss aid accepted")
	_lose_boss(game)
	_return_via_shop(game)
	_expect(not game.is_assisted(), "boss aid does not reduce traffic damage")
	_check_crossing_hp(game, true)
	game = _enter()
	for loss in 3:
		_lose_boss(game)
		_expect(game.can_accept_boss_assistance() == (loss == 2), "traffic has its own loss streak")
		game.retry_boss(loss == 2)
	_lose_boss(game)
	_return_via_shop(game)
	_expect(game.is_assisted(), "traffic aid survives a shop visit")
	_check_crossing_hp(game, false)
	return true


func _check_crossing_hp(game: Combat, boss_aid: bool) -> void:
	game.hero.hp = 27
	TrafficTactics.cross(game)
	_expect(game.chapter_boss != null and game.is_assisted() == boss_aid and game.hero.hp == 27,
		"only boss aid applies after the crossing and neither kind heals on arrival")
	var fresh := Combat.new()
	_expect(fresh.resume_checkpoint(game.checkpoint_data()) and fresh.chapter_boss != null
		and fresh.is_assisted() == boss_aid and fresh.hero.hp == 27,
		"resuming after traffic preserves the crossing injury and the correct aid")


func _return_via_shop(game: Combat) -> void:
	game.retry_checkpoint()
	game.hero.pos.x = Combat.EXIT_X
	game.step(DT, Vector2.RIGHT, false, false, false)


func _enter() -> Combat:
	var game := Combat.new()
	game.stage = 13
	game.station = null
	game.state = "clear"
	game.cash = 500
	game.hero.pos.x = Combat.EXIT_X
	game.step(DT, Vector2.RIGHT, false, false, false)
	game.buy(3)
	game.hero.pos.x = Combat.EXIT_X
	game.step(DT, Vector2.RIGHT, false, false, false)
	return game


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", label)
