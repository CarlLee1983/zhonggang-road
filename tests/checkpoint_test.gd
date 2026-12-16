extends SceneTree

const Combat = preload("res://combat.gd")
const TrafficTactics = preload("res://tests/traffic_tactics.gd")
const DT := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	for test in [_route, _invalid, _ship, _traffic, _assistance, _shop, _third_wave]:
		if test.call() != true:
			failures += 1
	print("Checkpoints: %d failures" % failures)
	quit(int(failures > 0))


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _advance(game: Combat) -> void:
	game.hero.pos.x = game.station.exit_x if game.station != null else Combat.EXIT_X
	game.step(DT, Vector2.RIGHT, false, false, false)


func _enter_after(stage: int) -> Combat:
	var game := Combat.new()
	game.station = null
	game.state = "clear"
	game.stage = stage
	game.cash = 500
	game.energy = 8
	game.hero.hp = 80
	game.rating.hit("jab")
	_advance(game)
	return game


func _resume(game: Combat) -> Combat:
	var fresh := Combat.new()
	var data: Dictionary = JSON.parse_string(JSON.stringify(game.checkpoint_data()))
	_expect(fresh.resume_checkpoint(data), "resume valid checkpoint")
	return fresh


func _third_wave() -> bool:
	var game := _enter_after(0)
	for frame in 1200:
		if game.station.cleared == 2 and game.station.active:
			break
		game.hero.pos.x = game.station.waves[game.station.cleared].at
		game.step(DT, Vector2.RIGHT, false, false, false)
		game.enemies.clear()
	_expect(game.station.cleared == 2 and game.station.active, "reached third wave")
	game.cash = 800
	game.energy = 0
	game.hero.hp = 1
	game.rating.hit("kick")
	game.hero.pose = "punch"
	var fresh := _resume(game)
	_expect(fresh.stage == 1 and fresh.station.waves == game.station.waves and fresh.station.cleared == 0,
		"first plaza wave with original lineup")
	_expect(fresh.cash == 500 and fresh.energy == 8 and fresh.hero.hp == 80 and fresh.hero.pose == "idle",
		"restore resources and clear actions")
	_expect(fresh.rating.best == 1 and fresh.rating.hits == 0 and fresh.rating.progress() == 0.25,
		"keep chapter high and entry rating without active combo")
	return true


func _shop() -> bool:
	var game := _enter_after(1)
	game.cash = 2000
	for item in [1, 2, 3, 4]:
		game.buy(item)
	var fresh := _resume(game)
	_expect(fresh.hero.max_hp == 115 and fresh.attack_bonus == 3 and fresh.cash == game.cash,
		"shopping survives")
	for item in [1, 2, 3, 4]:
		_expect(not fresh.purchase_blocker(item).is_empty(), "purchases retain their limits")
	_advance(fresh)
	fresh.hero.hp = 0
	fresh.state = "lost"
	fresh.cash += 100
	fresh = _resume(fresh)
	_expect(fresh.hero.hp == 115 and fresh.cash == game.cash, "loss restarts boss with purchases")
	fresh.state = "lost"
	fresh.retry_boss()
	_expect(fresh.supply_damage_scale == 0.8 and fresh.supply_attack_scale == 1.2, "C keeps supplies")
	fresh.state = "lost"
	fresh.retry_checkpoint()
	_expect(fresh.stage == 2 and fresh.cash == 500 and fresh.attack_bonus == 0, "B restores shop entry")
	return true


func _assistance() -> bool:
	var game := _enter_after(0)
	for loss in 3:
		game.hero.hp = 1
		for frame in 1200:
			game.step(DT, Vector2.RIGHT, false, false, false)
			if game.state == "lost":
				break
		_expect(game.state == "lost" and game.deaths == loss + 1, "street deaths accumulate")
		if loss < 2:
			game = _resume(game)
	_expect(game.can_accept_street_assistance(), "losses survive restarts")
	game.retry_checkpoint(true)
	game.enemies_defeated = 19
	var fresh := _resume(game)
	_expect(fresh.hero.hp == 100 and fresh.is_assisted() and fresh.used_assistance,
		"E assistance persists")
	_expect(fresh.enemies_defeated == 19 and fresh.deaths == 3, "preserve cumulative counters")
	fresh.state = "clear"
	fresh.review_clue()
	fresh = _resume(fresh)
	_expect(fresh.has_plaza_shadow, "reviewed clue persists with entry resources")
	fresh.reset()
	_expect(not fresh.used_assistance, "new run resets assistance history")
	return true


func _traffic() -> bool:
	var game := _enter_after(13)
	_advance(game)
	for loss in 3:
		game.hero.hp = 1
		for frame in 200:
			game.step(DT, Vector2.RIGHT, false, false, false)
			if game.state == "lost":
				break
		if loss < 2:
			game = _resume(game)
			_expect(game.traffic != null and game.traffic.passed == 0, "restart at traffic")
	_expect(game.can_accept_boss_assistance(), "traffic losses persist")
	game.retry_boss(true)
	game = _resume(game)
	_expect(game.is_assisted() and game.used_assistance, "traffic assistance persists")
	TrafficTactics.cross(game)
	game = _resume(game)
	_expect(game.traffic == null and game.chapter_boss != null and not game.is_assisted()
		and game.used_assistance, "resume after traffic without transferring aid")
	for loss in 3:
		game.hero.hp = 1
		for frame in 1200:
			game.step(DT, Vector2.ZERO, false, false, false)
			if game.state == "lost":
				break
		if loss < 2:
			game = _resume(game)
	_expect(game.can_accept_boss_assistance(), "boss losses persist")
	game.retry_boss(true)
	game = _resume(game)
	_expect(game.is_assisted(), "boss assistance persists")
	return true


func _ship() -> bool:
	var game := _enter_after(25)
	game.has_ticket = true
	game.has_photo = true
	game.has_manifest = true
	_advance(game)
	game.enemies.clear()
	game.step(DT, Vector2.ZERO, false, false, false)
	_expect(game.state == "won", "port complete")
	game = _resume(game)
	_expect(game.state == "won" and game.enemies.is_empty() and game.cash == 800
		and game.record_flash(), "wait for boarding with rewards")
	_expect(game.board_ship(), "board from resumed port")
	for room in 6:
		var fresh := _resume(game)
		_expect(fresh.ghost_room == room and fresh.ghost_enemy != null and fresh.enemies.size() == 1,
			"resume ship fight %d" % room)
		fresh.state = "lost"
		fresh.retry_boss()
		_expect(fresh.ghost_room == room and fresh.hero.hp == 100, "C restores current ship fight")
		fresh.state = "lost"
		fresh.retry_checkpoint()
		_expect(fresh.ghost_room == 0 and fresh.cash == 800, "B returns to deck")
		if room < 5:
			game.state = "clear"
			game.ghost_enemy.skip_intro()
			game.enemies.clear()
			_advance(game)
	return true


func _invalid() -> bool:
	var game := _enter_after(1)
	_advance(game)
	for key in ["stage", "street_roll", "ghost_room", "traffic", "checkpoint", "deaths"]:
		var data := game.checkpoint_data()
		data[key] = {"stage": 200, "street_roll": "x", "ghost_room": 1, "traffic": true,
			"checkpoint": {}, "deaths": -1}[key]
		_expect(not Combat.new().resume_checkpoint(data), "reject invalid %s" % key)
	for key in ["progress", "checkpoint"]:
		var data := game.checkpoint_data()
		data[key].rating.rank = 8
		_expect(not Combat.new().resume_checkpoint(data), "reject invalid %s rating" % key)
	return true


func _route() -> bool:
	var game := Combat.new()
	for stop: int in Combat.Route.ORDER:
		_expect(game.stage == stop, "route reaches %d" % stop)
		var fresh := _resume(game)
		_expect(fresh.stage == stop and fresh.state == game.state and fresh.started, "resume stop %d" % stop)
		if game.station != null:
			_expect(fresh.station.waves == game.station.waves, "same foes at stop %d" % stop)
		if game.traffic != null:
			TrafficTactics.cross(game)
		if stop == Combat.Route.FINAL_STAGE:
			break
		game.enemies.clear()
		game.state = "clear"
		_advance(game)
	var wrong_shop := game.checkpoint_data()
	wrong_shop.checkpoint_stage = 2
	_expect(not Combat.valid_checkpoint(wrong_shop), "reject unrelated shop as B destination")
	return true
