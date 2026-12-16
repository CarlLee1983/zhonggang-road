extends SceneTree

const TrafficTactics = preload("res://tests/traffic_tactics.gd")
const Combat = preload("res://combat.gd")
const FRAME := 1.0 / 60.0

var failed := 0


func _initialize() -> void:
	for test in [_test_energy, _test_wave_clear, _test_volley, _test_timing, _test_street_retry, _test_boss, _test_stun, _test_relaunch]:
		if test.call() != true:
			_expect(false, "test aborted: " + str(test))
	print("Baseball: %d failed" % failed)
	quit(1 if failed > 0 else 0)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failed += 1
		printerr("FAIL: " + label)


func _street(energy := 0) -> Combat:
	var game := Combat.new()
	game.energy = energy
	for frame in 150:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		if not game.enemies.is_empty():
			break
	return game


func _test_energy() -> bool:
	var game := _street()
	var foe := game.enemies[0]
	foe.pos = game.hero.pos + Vector2(55, 0)
	game.enemies.append(Combat.Fighter.new(foe.pos, 100, 1, -1))
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(game.energy == 2, "one punch charges once per enemy damaged")
	game.energy = 23
	game.step(0.30, Vector2.ZERO, false, true, false)
	_expect(game.energy == 23 and game.attack_count == 1, "a kick cannot skip the jab recovery")
	game.step(0.05, Vector2.ZERO, false, true, false)
	_expect(game.energy == 24, "a kick hitting two foes stops at three bars")

	game = _street()
	game.enemies[0].pos = game.hero.pos + Vector2(300, 0)
	var guard := Combat.Fighter.new(game.hero.pos + Vector2(55, 0), 100, Combat.Station.PATROL_KIND, -1, "patrol")
	game.enemies.append(guard)
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(guard.block_time > 0.0 and game.energy == 0, "blocked and out-of-range targets give no energy")
	return true


func _test_wave_clear() -> bool:
	var game := _street(16)
	var foe := game.enemies[0]
	foe.hp = 300
	var origin := game.hero.pos
	var start := foe.pos
	game.station.projectiles.append({"pos": origin, "direction": 1, "remaining": 110.0})
	game.call_team()
	game.step(1.64, Vector2.RIGHT, true, true, true)
	_expect(game.hero.hp == 100 and game.hero.pos == origin and game.hero.height == 0.0 and game.attack_count == 0,
		"cinematic freezes input and incoming damage")
	_expect(foe.hp == 300 and foe.pos == start and game.enemies.size() == 1, "enemies wait until impact")
	game.step(0.01, Vector2.ZERO, false, false, false)
	_expect(foe.hp == 0 and game.station.projectiles.is_empty(), "impact defeats ordinary enemies and clears projectiles")
	_expect(game.station.cleared == 0 and game.team_targets == [foe], "finish drawing before wave clear")
	game.step(0.85, Vector2.ZERO, false, false, false)
	_expect(game.energy == 0 and game.station.cleared == 1 and game.team_time < 0.0 and game.cash == 60,
		"wave pays out at the end of the cinematic")
	return true


func _test_timing() -> bool:
	for fps in [60, 120]:
		var game := _street(16)
		var foe := game.enemies[0]
		foe.hp = 100
		foe._recovery = 5.0
		game.call_team()
		for frame in int(fps * 2.5):
			game.step(1.0 / fps, Vector2.ZERO, false, false, false)
			if frame + 1 == int(fps * 1.65):
				_expect(foe.hp == 0, "volley strikes on time at %d FPS" % fps)
		_expect(game.team_time < 0.0, "team leaves on time at %d FPS" % fps)
	return true


func _test_volley() -> bool:
	var game := _street()
	var origin := game.hero.pos
	var far := game.enemies[0]
	far.hp = 100
	far._recovery = 5.0
	var near := Combat.Fighter.new(origin - Vector2(65, 0), 350, 1, 1)
	near.elite = true
	near._recovery = 5.0
	game.enemies.append(near)
	game.energy = 15
	_expect(not game.can_call_team() and not game.call_team() and game.energy == 15, "one point short cannot call the team")
	game.energy = 24
	_expect(game.can_call_team() and game.call_team() and game.energy == 8, "three bars pay two for the team")
	game.energy = 16
	_expect(not game.call_team() and game.energy == 16, "an active team prevents another spend")
	_expect(game.team_time == 0.0 and game.team_origin == origin,
		"formation starts at the hero's feet")
	_expect(game.team_targets == [near, far] and game.enemies == [far, near],
		"batters approach from opposite sides without reordering combat")
	var start := near.pos

	game.step(1.64, Vector2.RIGHT, false, false, false)
	_expect(game.hero.pos == origin and game.team_origin == origin, "hero stays in place")
	_expect(near.hp == 350 and far.hp == 100, "no early contact")
	game.step(0.01, Vector2.ZERO, false, false, false)
	_expect(game.team_starts[0] == start and game.team_targets[0] == near,
		"the batter retains its approach and target through a defeat")
	_expect(near.hp == 200 and far.hp == 0, "elite takes 150 and ordinary enemy is defeated")
	_expect(near.pos.x < start.x and near.pose == "knocked_down", "surviving elite is pushed back and knocked down")
	_expect(game.enemies_defeated == 1 and game.cash == 0, "no premature elite reward")
	game.step(0.85, Vector2.ZERO, false, false, false)
	_expect(near.hp == 200 and game.energy == 16, "no repeat damage or energy from baseballs")
	_expect(game.team_time == -1.0 and game.call_team() and game.energy == 0, "exactly two bars can be spent at 2.5 seconds")
	_expect(game.team_targets == [near] and game.team_starts == [near.pos], "new call resets the lineup")
	near.hp = 150
	game.step(2.5, Vector2.ZERO, false, false, false)
	_expect(game.cash == 110 and game.enemies_defeated == 2, "elite and wave pay once even on a large step")
	return true


func _test_street_retry() -> bool:
	var game := _street(21)
	_expect(game.call_team(), "street team called")
	game.step(2.5, Vector2.ZERO, false, false, false)
	game.state = "lost"
	game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.state == "lost" and game.team_time < 0.0, "no lingering team after defeat")
	game.retry_checkpoint()
	_expect(game.energy == 21 and not game.call_team(), "restore street entry energy and wait for a foe")
	game.reset()
	_expect(game.energy == 0, "new run has no energy")
	return true


func _test_boss() -> bool:
	var game := Combat.new()
	game.stage = 1
	game.station = null
	game.state = "clear"
	game.energy = 20
	game.hero.pos.x = Combat.EXIT_X
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.state == "rest" and game.energy == 20 and not game.call_team(), "carry energy into rest")
	game.hero.pos.x = Combat.EXIT_X
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.stage == 3 and game.call_team(), "start market boss with saved energy")
	var boss := game.enemies[0]
	game.step(1.65, Vector2.ZERO, false, false, false)
	_expect(boss.hp == 360 and game.energy == 4, "guarded boss takes 150 damage without charging")
	game.state = "lost"
	game.retry_boss()
	_expect(game.energy == 20 and game.team_time < 0.0, "boss retry restores bar and cancels team")
	game.call_team()
	game.step(2.5, Vector2.ZERO, false, false, false)
	_expect(game.boss_stun == 3.0, "boss is stunned before checkpoint restore")
	game.state = "lost"
	game.retry_checkpoint()
	_expect(game.state == "rest" and game.energy == 20 and game.boss_stun == 0.0, "return to shop resets stun and restores energy")
	game.hero.pos.x = Combat.EXIT_X
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	game.enemies[0].hp = 9
	game.call_team()
	game.step(1.65, Vector2.ZERO, false, false, false)
	_expect(game.enemies[0].hp == 0 and game.state == "fight" and game.cash == 0, "keep lethal boss through impact")
	game.step(0.85, Vector2.ZERO, false, false, false)
	_expect(game.state == "clear" and game.team_time < 0.0 and game.cash == 300,
		"lethal team damage clears boss and pays reward")
	return true


func _enter_boss(stage: int) -> Combat:
	var game := Combat.new()
	game.stage = Combat.Route.ORDER[Combat.Route.ORDER.find(stage) - 1]
	game.station = null
	game.state = "clear"
	game.energy = 24
	game.hero.pos.x = Combat.EXIT_X
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	if game.traffic != null:
		TrafficTactics.cross(game)
	return game


func _test_stun() -> bool:
	for stage in [3, 6, 9, 12, 15, 18, 21, 24, 27]:
		var game := _enter_boss(stage)
		var boss := game.enemies[0]
		var ai
		for controller in [game.market, game.museum, game.executive, game.chapter_boss]:
			if controller != null:
				ai = controller
		var distance := 300 if stage == 9 else (124 if stage == 18 else 75)
		game.hero.pos = boss.pos - Vector2(distance, 0)
		if stage == 6:
			ai.enraged = true
		elif stage == 9:
			ai.father = true
		game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(ai.phase == "warn", "stage %d starts a real attack" % stage)
		if stage == 9:
			_expect(ai.move == "cards", "interrupt the executive's card volley")
			game.step(ai.duration(), Vector2.ZERO, false, false, false)
			_expect(ai.phase == "active", "cards are in flight")
		elif stage == 18:
			_expect(ai.move == "counter", "interrupt the cow's counter")
		var start := boss.pos
		var hp := boss.max_hp / 2 + 50
		boss.hp = hp
		game.call_team()
		game.step(1.65, Vector2.ZERO, false, false, false)
		_expect(boss.hp == hp - 150 and ai.move == "" and ai.phase == "approach" and boss.pose == "idle",
			"stage %d interrupt bypasses mitigation and cancels attack" % stage)
		if stage == 3:
			_expect(not ai.live_zone().has_area(), "market pulse cleared")
		elif stage == 6:
			_expect(ai.meteor_marks().is_empty() and ai.enraged, "meteors cleared without resetting rage")
		else:
			_expect(ai.danger_zones().is_empty(), "stage %d hazards cleared" % stage)
		_expect(game.boss_stun == 0.0, "stun waits for cinematic")
		game.step(1.10, Vector2.ZERO, false, false, false)
		_expect(is_equal_approx(game.boss_stun, 2.75), "only time after cinematic counts toward stun")
		game.hero.pos = boss.pos - Vector2(75, 0)
		game.step(0.25, Vector2.ZERO, true, false, false)
		_expect(boss.hp == hp - 165 and game.energy == 9, "stage %d takes full hero damage during stun" % stage)
		game.step(2.50, Vector2.ZERO, false, false, false)
		_expect(boss.pos == start and ai.phase == "approach" and game.boss_stun == 0.0 and game.hero.hp == 100,
			"stage %d frozen for exactly three seconds" % stage)
		game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(ai.phase == ("warn" if stage in [6, 27] else "enrage"), "stage %d resumes correct tier" % stage)
	return true


func _test_relaunch() -> bool:
	var game := _enter_boss(27)
	var boss := game.enemies[0]
	game.call_team()
	game.step(2.5, Vector2.ZERO, false, false, false)
	_expect(game.boss_stun == 3.0 and not game.call_team() and game.energy == 8, "one remaining bar cannot relaunch")
	game.energy = 15
	game.hero.pos = boss.pos - Vector2(75, 0)
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(game.energy == 16 and game.call_team() and game.energy == 0, "a punch completes the second bar during stun")
	game.step(2.5, Vector2.ZERO, false, false, false)
	_expect(game.boss_stun == 3.0 and boss.hp == 225, "new cinematic grants a fresh stun")
	game.step(3.1, Vector2.ZERO, false, false, false)
	_expect(game.chapter_boss.tier == 1, "crane remains until defeated after stun")
	for bout in 3:
		game.energy = 16
		game.enemies[0].hp = 150
		_expect(game.call_team(), "team can finish each port opponent")
		game.step(2.5, Vector2.ZERO, false, false, false)
		if bout < 2:
			game.step(1.1, Vector2.ZERO, false, false, false)
	game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.state == "won" and game.enemies_defeated == 1 and game.rating.peak == 1 and game.cash == 320,
		"final boss awards $300 and the C bonus exactly once")
	game = _enter_boss(27)
	game.call_team()
	game.step(1.7, Vector2.ZERO, false, false, false)
	game.reset()
	_expect(game.team_targets.is_empty() and game.team_time < 0.0 and game.boss_stun == 0.0 and game.energy == 0, "reset removes team effects")
	return true
