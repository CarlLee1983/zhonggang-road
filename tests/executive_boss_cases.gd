extends RefCounted

const Combat = preload("res://combat.gd")
const Tactics = preload("res://tests/executive_tactics.gd")
const FRAME := 1.0 / 60.0

var _enter: Callable
var _expect: Callable


func run(enter_executive: Callable, check: Callable) -> void:
	_enter = enter_executive
	_expect = check
	_call_for_help()
	_specials()
	_lanes()
	_briefcase_recovery()
	_phase_change()
	_storm()
	_retry()
	_challenges()


func _call_for_help() -> void:
	var game := _start_move(70.0, false)
	var boss := game.enemies[0]
	var battle := game.executive
	var wallet := game.cash
	var health := game.hero.hp
	boss.hp = 445
	_tick(game, 1, true)
	_expect.call(boss.hp == 444 and not battle.father and battle.phase == "call" and boss.pose == "call"
		and battle.danger_zones().is_empty(), "crossing 180 damage stops the son's kick and starts the call")
	_tick(game, 94, true)
	_expect.call(game.state == "fight" and game.cash == wallet and boss.hp == 444
		and game.hero.hp == health and battle.phase == "call", "neither fighter takes damage or settles during the call")
	_tick(game)
	_expect.call(battle.father and battle.phase == "warn" and battle.move == "briefcase", "father takes over after 1.6 seconds")


func _specials() -> void:
	for kind in ["power", "team", "ultimate", "stunned"]:
		var game := _start_move(70.0, false)
		var boss := game.enemies[0]
		game.energy = Combat.MAX_ENERGY
		if kind != "ultimate":
			boss.hp = 445
		if kind == "stunned":
			game.boss_stun = 2.0
			_tick(game, 1, true)
		elif kind == "team":
			game.call_team()
			game.step(2.5, Vector2.ZERO, false, false, false)
		elif kind == "power":
			_expect.call(game.use_special(0.0, Vector2.ZERO, 1), "power starts during the son's tell")
			_tick(game)
			_expect.call(boss.hp == 445 and game.executive.phase == "warn" and game.boss_stun == 0.0,
				"power alone cannot interrupt the son or call the father")
			game.step(FRAME, Vector2.ZERO, true, false, false)
		else:
			game.use_special(Combat.ULTIMATE_HOLD, Vector2.ZERO, 1)
			game.step(game.super_duration(), Vector2.ZERO, false, false, false)
		_expect.call(boss.hp == 444 and game.executive.phase == "call" and game.boss_stun == 0.0,
			"%s stops at the son's HP limit without stunning the father" % kind)
		game.energy = Combat.MAX_ENERGY
		_expect.call(not game.can_special(), "the call cannot be interrupted by another special")
		var remaining := game.power_time
		# The melee hit already advanced the call by one frame.
		_tick(game, 95 if kind in ["power", "stunned"] else 96)
		_expect.call(game.executive.father and boss.hp == 444, "father joins on time after %s" % kind)
		if kind == "power":
			_expect.call(remaining > 0.0 and game.power_time == remaining, "the call preserves the power timer")
			_tick(game)
			_expect.call(game.power_time < remaining, "power counts down again against the father")


func _lanes() -> void:
	for sample: Array in [["shoe", 70, 28.75, 13], ["shoe", 70, 29.25, 0],
			["briefcase", 185, 48.75, 19], ["briefcase", 185, 49.25, 0],
			["cards", 325, 8.75, 15], ["cards", 325, 9.25, 0]]:
		var game := _start_move(sample[1], sample[0] != "shoe")
		var battle := game.executive
		var health := game.hero.hp
		_expect.call(battle.phase == "warn" and battle.move == sample[0], "position selects the %s tell" % sample[0])
		game.hero.pos.y += float(sample[2])
		if sample[0] == "briefcase":
			_until(game, "active")
			_tick(game, 47)
			_expect.call(game.hero.hp == health, "briefcase slam's wider footprint stays safe before its second beat")
		elif sample[0] == "cards":
			_until(game, "active")
			_tick(game, 20)
			_expect.call(game.hero.hp == health, "cards are harmless until the traveling front reaches the target")
		_until(game, "recover")
		_expect.call(health - game.hero.hp == sample[3] and battle.result == ("hit" if sample[3] else "dodge"),
			"%s damage and feedback agree with the announced edge" % sample[0])

	var mirrored := _start_move(325.0, true, 1)
	var hp := mirrored.hero.hp
	_until(mirrored, "recover")
	_expect.call(mirrored.executive.direction == 1 and mirrored.hero.hp == hp - 15, "cards travel through the mirrored tell")


func _briefcase_recovery() -> void:
	var game := _start_move(185.0, true)
	var boss := game.enemies[0]
	var initial := game.hero.hp
	game.hero.pos.y += 55.0
	_until(game, "recover")
	_expect.call(game.hero.hp == initial and game.executive.result == "dodge", "leaving both briefcase paths makes both impacts miss")
	game.hero.pos = boss.pos - Vector2(124, 0)
	var hp := boss.hp
	_tick(game, 1, true)
	_expect.call(boss.hp == hp - 24, "a missed briefcase exposes the boss to full counter damage")
	_expect.call(_until(game, "warn") >= 86 and game.executive.move != "briefcase",
		"the briefcase leaves 1.45 seconds of recovery and cannot repeat immediately")


func _phase_change() -> void:
	var changed := _start_move(155.0, true)
	var comparison := _start_move(155.0, true)
	var boss := changed.enemies[0]
	boss.hp = floori(boss.max_hp * 0.5) + 6
	var battle := changed.executive
	var marks := battle.danger_zones().duplicate()
	var direction := battle.direction
	_tick(changed, 1, true)
	_tick(comparison)
	_expect.call(boss.hp * 2 == boss.max_hp and not battle.enraged and battle.move == "briefcase",
		"chipping the executive to half health leaves the committed briefcase underway")
	_expect.call(_until(changed, "active") == _until(comparison, "active") and battle.direction == direction
		and battle.danger_zones() == marks, "crossing half preserves the committed move's direction, area, and timing")
	_expect.call(_until(changed, "recover") == _until(comparison, "recover")
		and changed.hero.hp == comparison.hero.hp, "phase change preserves both original briefcase beats and damage")
	_expect.call(_until(changed, "enrage") == 87 and battle.enraged, "the executive enrages immediately after the full counter window")
	_expect.call(_until(changed, "warn") == 57 and battle.move == "banknotes", "enrage unlocks the bill storm after its own animation")
	var previous := battle.move
	for index in 8:
		_until(changed, "recover")
		changed.hero.hp = changed.hero.max_hp
		_until(changed, "warn")
		_expect.call(battle.move != previous, "the next executive tell differs from the previous move")
		previous = battle.move


func _storm() -> void:
	for sample: Array in [[100, false, 35], [125, false, 43], [100, true, 0]]:
		var game := _start_storm()
		var battle := game.executive
		game.hero.max_hp = sample[0]
		game.hero.hp = game.hero.max_hp
		if sample[1]:
			for frame in 24:
				game.step(FRAME, Vector2.UP, false, false, false)
			_expect.call(battle.safe_lane.has_point(game.hero.pos) and battle.phase == "warn", "walking reaches the sheltered edge during the storm tell")
			_tick(game, 59)
		else:
			_tick(game, 83)
		_expect.call(game.hero.hp == sample[0] and battle.phase == "warn", "the storm is safe for all frames of its 1.4-second warning")
		var hits := 0
		while battle.phase in ["warn", "active"]:
			var before := game.hero.hp
			_tick(game)
			hits += int(game.hero.hp < before)
		_expect.call(hits == (0 if sample[1] else 2) and game.hero.hp == sample[0] - sample[2],
			"bill storm has a safe lane, two impacts, and a cumulative 35-percent damage cap")
		if sample[0] == 100 and not sample[1]:
			var since_first_warning := 170
			var last_phase := battle.phase
			var next_storm := -1
			while since_first_warning < 1120 and next_storm < 0:
				game.hero.hp = game.hero.max_hp
				_tick(game)
				since_first_warning += 1
				if battle.phase == "warn" and last_phase != "warn" and battle.move == "banknotes":
					next_storm = since_first_warning
				last_phase = battle.phase
			_expect.call(next_storm >= 900 and next_storm <= 1120, "the bill storm's independent cooldown is at least 15 seconds")
	var tired := _start_storm()
	_until(tired, "recover")
	_expect.call(_until(tired, "warn") >= 132, "the bill storm gives 2.20 seconds to punish fatigue")


func _retry() -> void:
	for via_shop in [false, true]:
		var game := _start_storm()
		var entry_hp := game.hero.hp
		var entry_wallet := game.cash
		_expect.call(_until_loss(game) and game.can_retry_boss(), "the executive can defeat an idle player")
		if via_shop:
			game.retry_checkpoint()
			_expect.call(game.stage == 8 and game.state == "rest" and game.executive == null, "returning to the stall clears executive hazards")
			for frame in 200:
				if game.stage == 9:
					break
				game.step(FRAME, Vector2.RIGHT, false, false, false)
		else:
			game.retry_boss()
		_expect.call(game.stage == 9 and game.hero.hp == (game.hero.max_hp if via_shop else entry_hp)
			and game.cash == entry_wallet and not game.executive.father and not game.executive.enraged
			and game.executive.danger_zones().is_empty() and not game.executive.safe_lane.has_area()
			and game.enemies[0].hp == game.enemies[0].max_hp,
			"executive retry restores entry progress, full boss health, and phase one without stale geometry")
		_until(game, "warn")
		_expect.call(game.executive.move == "shoe", "retry starts with the son")
		_until(game, "recover")
		game.enemies[0].hp = 445
		game.hero.pos = game.enemies[0].pos - Vector2(70, 0)
		_tick(game, 1, true)
		_expect.call(game.executive.phase == "call", "son calls the father again after retry")
		_until(game, "warn")
		game.enemies[0].hp = floori(game.enemies[0].max_hp * 0.5)
		_until(game, "enrage")
		_until(game, "warn")
		_expect.call(game.executive.move == "banknotes", "retry removes the last attempt's ultimate cooldown")


func _challenges() -> void:
	for loadout: Array in [[3, true, false], [0, false, false], [0, false, true], [6, false, false], [6, false, true]]:
		var game: Combat = _enter.call()
		game.attack_bonus = loadout[0]
		var elapsed := 0
		var one_counter: bool = loadout[1]
		var punch: bool = loadout[2]
		var committed := false
		var moves := {}
		while game.state == "fight" and not game.enemies.is_empty() and elapsed < 6600:
			var phase := game.executive.phase
			if phase == "warn":
				moves[game.executive.move] = true
			if phase != "recover":
				committed = false
			var inputs := Tactics.inputs(game)
			var attack: bool = inputs[1] and (not one_counter or not committed)
			var before := game.enemies[0].hp
			game.step(FRAME, inputs[0], attack and punch, attack and not punch, inputs[2])
			committed = committed or game.enemies.is_empty() or game.enemies[0].hp < before
			elapsed += 1
		_tick(game)
		_expect.call(game.state == "clear" and moves.has("banknotes"), "the executive can be defeated by %s at +%d attack after seeing the unlocked storm" %
			["punch" if punch else "kick", loadout[0]])
		if one_counter:
			_expect.call(elapsed * FRAME >= 60.0 and elapsed * FRAME <= 90.0, "a selective-upgrade player landing one counter per opening clears in 60–90 seconds")
		print("Executive: %s %+d, %.2f s, %d HP, %s (%s)" % [
			"punch" if punch else "kick", loadout[0], elapsed * FRAME, game.hero.hp, game.state, ", ".join(moves.keys())])


func _start_move(distance: float, father: bool, direction := -1) -> Combat:
	var game: Combat = _enter.call()
	var boss := game.enemies[0]
	if father:
		game.executive.father = true
		boss.hp = 444
	boss.pos = Vector2(650, 600)
	game.hero.facing = -direction
	game.hero.pos = boss.pos + Vector2(distance * direction, 0)
	_tick(game)
	return game


func _start_storm() -> Combat:
	var game: Combat = _enter.call()
	var boss := game.enemies[0]
	game.executive.father = true
	game.hero.pos = boss.pos - Vector2(89, 0)
	boss.hp = floori(boss.max_hp * 0.5)
	_until(game, "warn")
	return game


func _tick(game: Combat, frames := 1, kick := false) -> void:
	for frame in frames:
		game.step(FRAME, Vector2.ZERO, false, kick, false)


func _until(game: Combat, phase: String) -> int:
	for frame in 720:
		if game.executive.phase == phase:
			return frame
		_tick(game)
	return -1


func _until_loss(game: Combat) -> bool:
	for frame in 1800:
		if game.state == "lost":
			return true
		_tick(game)
	return false
