extends SceneTree

const DistrictSteps = preload("res://tests/district_test_steps.gd")
const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const Route = preload("res://route.gd")
const FRAME := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	for test in [_test_ticket, _test_hospital, _test_attacks, _test_bridge, _test_ceasefire, _test_answers, _test_retry]:
		if test.call() != true:
			failures += 1
	print("Tunghai failures: ", failures)
	quit(1 if failures else 0)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _tick(game: Combat, frames: int, move := Vector2.ZERO) -> void:
	for frame in frames:
		game.step(FRAME, move, false, false, false)


func _wave(stage: int, number: int) -> Combat:
	var game := Combat.new()
	game.stage = stage
	game.station = Station.new(stage)
	game.station.cleared = number - 1
	game.hero.pos.x = game.station.waves[number - 1].at
	_tick(game, 1, Vector2.RIGHT)
	return game


func _team(game: Combat) -> void:
	game.energy = Combat.TEAM_COST
	_expect(game.call_team(), "team can attack this wave")
	game.step(Combat.TEAM_DURATION, Vector2.ZERO, false, false, false)


func _test_ticket() -> bool:
	var game := _wave(13, 10)
	_tick(game, 75)
	_team(game)
	_tick(game, 150)
	_team(game)
	_expect(not game.has_ticket and game.station.ticket_time == 0.0, "the surviving driver keeps the ticket")
	_team(game)
	_tick(game, 70)
	_expect(game.station.ticket_time > 0 and not game.has_ticket, "the handoff must finish first")
	_tick(game, 120)
	_expect(game.state == "fight" and game.station.cleared == 10 and game.has_ticket, "the ticket arrives before the conductor")
	game.reset()
	_expect(not game.has_ticket, "new run starts without the ticket")
	return true


func _test_hospital() -> bool:
	for roll in 8:
		var waves := Station.new(16, roll).waves
		var count := 0
		for wave in waves:
			count += wave.foes.size() + int(wave.has("rear"))
		_expect(waves.size() == 14 and count == 56, "the hospital has fourteen waves and fifty-six arrivals")
	var game := _wave(16, 10)
	_expect(game.enemies[0].elite and game.enemies[0].kind == Station.KIOSK_KIND, "the elite kiosk guards the clinic")
	return true


func _test_attacks() -> bool:
	for dodge in [false, true]:
		_check_moves(16, ["paper", "ram"], dodge)
		_check_moves(Route.BRIDGE_STAGE, ["float_dash", "sweep"], dodge)
	return true


func _check_moves(stage: int, moves: Array, dodge: bool) -> void:
	var game := _wave(stage, 1 if stage == Route.BRIDGE_STAGE else 10)
	var foe := game.enemies[0]
	for move in moves:
		for frame in 300:
			if foe.pose == "warn":
				break
			_tick(game, 1)
		_expect(foe.pose == "warn" and foe.street_move == move, "prepares " + move)
		var hp := game.hero.hp
		var sidestep := Vector2.UP if game.hero.pos.y >= 600 else Vector2.DOWN
		_tick(game, 35, sidestep if dodge else Vector2.ZERO)
		_expect(foe.pose == "warn" and game.hero.hp == hp, "safe warning for " + move)
		_tick(game, 42)
		_expect((game.hero.hp == hp) == dodge, "sidestepping avoids " + move)


func _test_bridge() -> bool:
	var game := _wave(Route.BRIDGE_STAGE, 1)
	_expect(Station.is_street(game.stage) and game.station.waves.size() == 1 and game.enemies.size() == 1,
		"bridge is a solo encounter")
	_expect(game.enemies[0].kind == Station.GHOST_KIND, "the student waits at the bridge")
	return true


func _test_ceasefire() -> bool:
	for attack in ["kick", "power", "team", "ultimate"]:
		var game := _wave(Route.BRIDGE_STAGE, 1)
		var ghost := game.enemies[0]
		ghost.pos = game.hero.pos + Vector2(65, 0)
		var controls := Combat.Controls.new()
		controls.grab_pressed = true
		game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
		_expect(game.grabbed == null, "the student cannot be thrown")
		game.energy = Combat.MAX_ENERGY
		if attack == "kick":
			ghost.hp = 59
			game.step(FRAME, Vector2.ZERO, false, true, false)
		elif attack == "team":
			_team(game)
		elif attack == "power":
			ghost.hp = 36
			_expect(game.use_special(0.0, Vector2.ZERO, 1), "power starts on the bridge")
			_tick(game, 1)
			_expect(game.power_time > 0.0 and game.state == "fight" and ghost.hp == 36,
				"power alone cannot trigger the ceasefire")
			game.step(FRAME, Vector2.ZERO, true, false, false)
		else:
			_expect(game.use_special(Combat.ULTIMATE_HOLD, Vector2.ZERO, 1), "ultimate starts")
			_tick(game, 90)
		_expect(game.state == "dialogue" and ghost.hp == 35 and game.enemies_defeated == 0,
			attack + " stops at 20% without a KO")
		var feet := game.hero.pos
		game.step(1.0, Vector2.RIGHT, true, true, true)
		_expect(game.hero.pos == feet and ghost.hp == 35 and not game.can_special(), "dialogue freezes the fight")
		if attack == "power":
			game.answer_ghost(false)
			_expect(game.state == "clear" and game.power_time == 0.0, "power ends on leaving the ceasefire")
	return true


func _test_answers() -> bool:
	for ticket in [true, false]:
		for ask in [true, false]:
			var game := _wave(Route.BRIDGE_STAGE, 1)
			game.has_ticket = ticket
			game.answer_ghost(true)
			_expect(game.state == "fight" and not game.has_photo, "cannot skip the fight")
			_team(game)
			game.answer_ghost(ask)
			game.answer_ghost(not ask)
			_expect(game.state == "clear" and game.enemies.is_empty() and game.cash == 0,
				"both choices resolve peacefully without a bounty")
			_expect(game.has_photo == (ticket and ask), "only asking with the ticket awards the photo")
			_tick(game, 200, Vector2.RIGHT)
			_expect(game.stage == 18, "walk off the bridge to reach Tunghai")
			game.reset()
			_expect(not game.has_photo and not game.has_ticket, "no clues persist across runs")
	return true


func _test_retry() -> bool:
	var game := Combat.new()
	game.stage = 16
	game.station = Station.new(16)
	game.has_ticket = true
	_expect(DistrictSteps.advance(game, 14), "advance through wave 14")
	_expect(game.state == "clear" and game.cash == 533 and game.has_ticket, "the nurse and support guard the hospital exit")
	game.hero.pos.x = game.station.exit_x
	_tick(game, 1, Vector2.RIGHT)
	_expect(game.stage == 17 and game.cash == 533 and game.buy(3).begins_with("已購買") and game.buy(4).begins_with("已購買"), "stock up at the hospital")
	game.hero.pos.x = Combat.EXIT_X
	_tick(game, 1, Vector2.RIGHT)
	game.hero.hp = 73
	for attempt in 3:
		game.hero.pos.x = 760
		_tick(game, 1, Vector2.RIGHT)
		game.hero.hp = 0
		_tick(game, 1)
		_expect(game.can_accept_street_assistance() == (attempt == 2), "third bridge loss offers assistance")
		game.retry_checkpoint(attempt == 2)
		_expect(game.stage == Route.BRIDGE_STAGE and game.has_ticket and not game.has_photo and game.cash == 203,
			"retry restores the bridge entrance")
	_expect(game.is_assisted() and game.hero.hp == game.hero.max_hp, "bridge assistance accepted")
	game.hero.hp = 23
	var bridge := Combat.new()
	_expect(bridge.resume_checkpoint(game.checkpoint_data()) and bridge.is_assisted()
		and bridge.hero.hp == bridge.hero.max_hp, "an assisted bridge restarts at full HP")
	game.hero.pos.x = 760
	_tick(game, 1, Vector2.RIGHT)
	_team(game)
	game.answer_ghost(true)
	var saved := game.checkpoint_data()
	_tick(game, 200, Vector2.RIGHT)
	_expect(game.stage == 18 and not game.is_assisted(), "bridge assistance does not apply to boss")
	var fresh := Combat.new()
	_expect(fresh.resume_checkpoint(saved) and fresh.stage == 18 and fresh.used_assistance
		and not fresh.is_assisted() and fresh.checkpoint_data() == game.checkpoint_data(),
		"resuming an assisted bridge answer matches walking into Tunghai")
	return _retry_after_answer(game) and _retry_after_answer(fresh) and _assisted_return(saved)


func _retry_after_answer(game: Combat) -> bool:
	if game.stage != 18:
		return false
	game.state = "lost"
	game.retry_boss()
	_expect(game.stage == 18 and game.has_photo and game.has_ticket and game.supply_damage_scale == 0.8
		and game.supply_attack_scale == 1.2, "boss retry retains photo and purchases")
	game.state = "lost"
	game.retry_checkpoint()
	_expect(game.stage == 17 and game.has_ticket and not game.has_photo and game.cash == 533
		and game.supply_damage_scale == 1.0 and game.supply_attack_scale == 1.0, "B restores pre-shop progress")
	game.hero.pos.x = Combat.EXIT_X
	_tick(game, 1, Vector2.RIGHT)
	_expect(game.stage == Route.BRIDGE_STAGE and not game.is_assisted(), "leaving the shop replays the bridge")
	game.hero.pos.x = game.station.waves[0].at
	_tick(game, 1, Vector2.RIGHT)
	_team(game)
	game.answer_ghost(false)
	var fresh := Combat.new()
	_expect(fresh.resume_checkpoint(game.checkpoint_data()) and fresh.stage == 18
		and fresh.has_ticket and not fresh.has_photo and fresh.cash == 533,
		"returning to the shop lets the player choose to pass without a photo")
	return true


func _lose_boss(game: Combat) -> void:
	game.hero.hp = 1
	for frame in 1200:
		_tick(game, 1)
		if game.state == "lost":
			return
	_expect(false, "the Tunghai boss can defeat an idle hero")


func _assisted_return(saved: Dictionary) -> bool:
	var game := Combat.new()
	_expect(game.resume_checkpoint(saved), "enter Tunghai from the bridge save")
	for loss in 3:
		_lose_boss(game)
		game.retry_boss(loss == 2)
	_expect(game.is_assisted() and game.hero.hp == game.hero.max_hp, "E heals the assisted boss attempt")
	for ask in [true, false]:
		_lose_boss(game)
		game.retry_checkpoint()
		game.buy(3)
		game.buy(4)
		game.hero.pos.x = Combat.EXIT_X
		_tick(game, 1, Vector2.RIGHT)
		_expect(game.stage == Route.BRIDGE_STAGE and not game.is_assisted(), "boss aid skips the bridge")
		game.hero.pos.x = game.station.waves[0].at
		_tick(game, 1, Vector2.RIGHT)
		game.hero.hp = 23
		_team(game)
		game.answer_ghost(ask)
		var before := game.checkpoint_data()
		game.hero.pos.x = game.station.exit_x
		_tick(game, 1, Vector2.RIGHT)
		_expect(game.stage == 18 and game.is_assisted() and game.hero.hp == 23,
			"walking into the assisted boss keeps the bridge injury")
		var after := game.checkpoint_data()
		_expect(before == after, "the assisted boss checkpoint matches on both sides of the exit")
		for checkpoint: Dictionary in [before, after]:
			for read in 2:
				var fresh := Combat.new()
				_expect(fresh.resume_checkpoint(checkpoint) and fresh.stage == 18 and fresh.is_assisted()
					and fresh.hero.hp == 23 and fresh.has_ticket and fresh.has_photo == ask
					and fresh.supply_attack_scale == 1.2 and fresh.supply_damage_scale == 0.8,
					"reopening the assisted boss keeps HP, answer and supplies")
				checkpoint = fresh.checkpoint_data()
		_lose_boss(game)
		var retry := Combat.new()
		_expect(retry.resume_checkpoint(game.checkpoint_data()) and retry.hero.hp == retry.hero.max_hp,
			"resuming from a defeat still gives a full-health assisted retry")
		game.retry_boss()
		_expect(game.hero.hp == game.hero.max_hp and retry.resume_checkpoint(game.checkpoint_data())
			and retry.hero.hp == retry.hero.max_hp, "C saves full HP after a low-health assisted entrance")
	return true
