extends SceneTree

const Combat = preload("res://combat.gd")
const FRAME := 1.0 / 60.0

var failures := 0


func _initialize() -> void:
	for attack in ["punch", "power", "ultimate", "team"]:
		if not _fight(attack):
			failures += 1
	for tier in [2, 3]:
		for shop in [false, true]:
			if not _retry(tier, shop):
				failures += 1
	if not _assisted_run():
		failures += 1
	print("Port bosses: %d failed" % failures)
	quit(int(failures > 0))


func _enter(stock_up := false) -> Combat:
	var game := Combat.new()
	game.stage = 25
	game.station = null
	game.state = "clear"
	game.hero.hp = 70
	if stock_up:
		game.cash = 180
	for stop in 2:
		if stop == 1 and stock_up:
			game.buy(4)
		game.hero.pos.x = Combat.EXIT_X
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	return game


func _fight(attack: String) -> bool:
	var game := _enter()
	game.hero.hp = 50
	for tier in [1, 2, 3]:
		var boss := game.enemies[0]
		var battle := game.chapter_boss
		_expect(battle.tier == tier and boss.hp == [540, 540, 432][tier - 1] and boss.max_hp == boss.hp,
			"%s starts fight %d at full health" % [attack, tier])
		boss.hp = 1
		game.hero.pos = boss.pos - Vector2(75, 0)
		if attack in ["punch", "power"]:
			if attack == "power":
				game.energy = Combat.MAX_ENERGY
				_expect(game.use_special(0.0, Vector2.ZERO, 1), "power starts against opponent %d" % tier)
				game.step(FRAME, Vector2.ZERO, false, false, false)
				_expect(boss.hp == 1 and game.chapter_boss == battle and game.state == "fight",
					"power alone cannot defeat opponent %d" % tier)
			game.step(FRAME, Vector2.ZERO, true, false, false)
		else:
			game.energy = 24
			var held: float = Combat.TEAM_HOLD if attack == "team" else Combat.ULTIMATE_HOLD
			var duration: float = Combat.TEAM_DURATION if attack == "team" else 1.12
			_expect(game.use_special(held, Vector2.ZERO, 1), "start " + attack)
			game.step(duration - FRAME, Vector2.ZERO, false, false, false)
			_expect(game.state == "fight" and game.enemies[0] == boss and boss.hp == 0 and game.chapter_boss == battle,
				attack + " retains the defeated target through the cinematic")
			game.step(FRAME, Vector2.ZERO, false, false, false)
		if tier == 3:
			break
		if game.state != "fight" or game.enemies.is_empty():
			_expect(false, "the first two KOs must not end the chapter")
			return true
		_expect(game.enemies[0] != boss and game.chapter_boss != battle and game.boss_stun == 0.0,
			"replacement clears the old attack and stun")
		_expect(game.enemies_defeated == 0 and game.hero.hp == 50 and game.cash == 0,
			"no healing, cash or KO during handoff")
		var next := game.enemies[0]
		var remaining := game.power_time
		game.energy = 24
		_expect(not game.can_special() and not game.call_team(), "cinematics cannot interrupt the handoff")
		for frame in 53 if tier == 1 else 65:
			game.step(FRAME, Vector2.ZERO, frame == 30, false, false)
		_expect(next.hp == next.max_hp and game.chapter_boss.phase == "enrage", "handoff protects the successor")
		game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(game.chapter_boss.phase == "warn" and game.can_special(), "handoff ends on schedule")
		if attack == "power":
			_expect(remaining > 0.0 and game.power_time == remaining, "the handoff preserves the power timer")
	_expect(game.power_time == 0.0, "power ends with the final port KO")
	_expect(game.state == "won" and game.enemies_defeated == 1 and game.hero.hp == 80 and game.cash == 300,
		"%s settles one final KO, healing and reward" % attack)
	return true


func _lose(game: Combat, tier: int) -> void:
	for bout in range(1, tier):
		game.enemies[0].hp = 1
		game.hero.pos = game.enemies[0].pos - Vector2(75, 0)
		game.step(FRAME, Vector2.ZERO, true, false, false)
		game.step(1.1, Vector2.ZERO, false, false, false)
		_expect(game.supply_attack_scale == 1.2, "the warehouse buff survives each handoff")
	game.hero.hp = 1
	for frame in 600:
		if game.state == "lost":
			break
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.can_retry_boss() and game.chapter_boss.tier == tier, "lose against opponent %d" % tier)


func _assisted_run() -> bool:
	var game := _enter(true)
	for tier in [1, 2, 3]:
		_lose(game, tier)
		_expect(game.can_accept_boss_assistance() == (tier == 3), "count consecutive losses across opponents")
		game.retry_boss(tier == 3)
		_expect(game.state == "fight" and game.chapter_boss.tier == 1, "each retry starts at the crane")
	_expect(game.hero.hp == 100 and game.is_assisted(), "the third loss unlocks a full-health assisted retry")
	game.enemies[0].hp = 1
	game.hero.pos = game.enemies[0].pos - Vector2(75, 0)
	game.step(FRAME, Vector2.ZERO, true, false, false)
	for tier in [2, 3]:
		_expect(game.is_assisted() and game.chapter_boss.tier == tier and game.boss_stun == 0.0,
			"assistance carries over without stun into fight %d" % tier)
		game.step(0.9 if tier == 2 else 1.1, Vector2.ZERO, false, false, false)
		var boss := game.enemies[0]
		game.energy = 24
		boss.hp = 151 if tier == 2 else 241
		var held := Combat.TEAM_HOLD if tier == 2 else Combat.ULTIMATE_HOLD
		_expect(game.use_special(held, Vector2.ZERO, 1), "start a nonlethal cinematic")
		game.step(2.5 if tier == 2 else 1.12, Vector2.ZERO, false, false, false)
		_expect(game.boss_stun == 3.0 and boss.hp == 1 and game.enemies[0] == boss,
			"nonlethal cinematic stuns opponent %d" % tier)
		game.hero.pos = boss.pos - Vector2(75, 0)
		game.step(FRAME, Vector2.ZERO, true, false, false)
		_expect(boss.hp == 0 and game.boss_stun == 0.0, "finishing a stunned opponent clears stun")
	_expect(game.state == "won" and game.enemies_defeated == 1 and not game.is_assisted(),
		"the final KO ends assistance and settles once")
	return true


func _retry(tier: int, shop: bool) -> bool:
	var game := _enter(true)
	_lose(game, tier)
	if shop:
		game.retry_checkpoint()
		_expect(game.stage == 26 and game.state == "rest" and game.hero.hp == 100 and game.cash == 180
			and game.supply_attack_scale == 1.0, "B restores the warehouse before shopping")
	else:
		game.retry_boss()
		_expect(game.stage == 27 and game.state == "fight" and game.chapter_boss.tier == 1
			and game.enemies[0].hp == 540 and game.hero.hp == 70 and game.cash == 0
			and game.supply_attack_scale == 1.2 and game.energy == 0 and game.enemies_defeated == 0,
			"C restores the original crane fight after shopping")
	return true


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
