extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	var game := _wave(0, 3)
	_tick(game, 75)
	_expect(game.enemies[1].old_city == "tourist", "the lost tourist arrives on the station walkway")
	game = _wave(0, 4)
	_expect(game.enemies[0].old_city == "commuter", "a commuter rushes the intersection")
	game = _wave(0, 7)
	var driver := game.enemies[0]
	_expect(driver.old_city == "driver" and driver.pose == "entry", "the driver calls for a cart on entry")
	_expect(driver.hp == 108 and driver.max_hp == 108, "the driver survives two 45 damage combos")
	game.hero.pos.y = 557
	_tick(game, 45)
	_expect(game.enemies.size() == 2 and game.enemies[1].kind == Station.CART_KIND
		and game.enemies[1].pos.y == 557, "the summoned cart targets the hero's lane")
	_tick(game, 40)
	_expect(game.enemies.size() == 2 and game.enemies[1].pose == "warn", "the summoned cart warns before charging")
	game.hero.hp = 0
	_tick(game, 1)
	game.retry_checkpoint()
	_expect(game.enemies.is_empty() and game.station.cleared == 0, "retry clears driver and summoned cart")
	_test_dancer()
	_test_advance()
	game = _wave(4, 3)
	_tick(game, 75)
	_expect(game.enemies[0].old_city == "chef" and game.enemies[1].old_city == "ghost", "the chef and ghost join the night market")
	_test_change(4, "midnight", ["mummy", "dash", "mummy"])
	_test_change(28, "general", ["container", "heavy", "container"])
	print("Old city failures: ", failures)
	quit(1 if failures else 0)


func _wave(stage: int, number: int) -> Combat:
	var game := Combat.new()
	game.stage = stage
	game.station = Station.new(stage, 0)
	game.station.cleared = number - 1
	game.hero.pos.x = game.station.waves[number - 1].at
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	return game


func _tick(game: Combat, frames: int) -> void:
	for frame in frames:
		game.step(FRAME, Vector2.ZERO, false, false, false)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _test_dancer() -> void:
	for early in [false, true]:
		var game := _wave(1, 5)
		var speaker := game.enemies[0]
		var dancer: Combat.Fighter
		if not early:
			_tick(game, 75)
			dancer = game.enemies[1]
			_expect(dancer.old_city == "dancer" and dancer.elite, "the neon dancer joins the speaker")
			_expect(dancer.hp == 108 and dancer.max_hp == 108 and speaker.max_hp == 88,
				"the dancer gets elite health while the speaker keeps its normal health")
			for frame in 300:
				if dancer.pose == "charge":
					break
				_tick(game, 1)
			_expect(dancer.pose == "charge", "the dancer can rush while the speaker plays")
			dancer.pos.y = 665
		speaker.pos = game.hero.pos + Vector2(60, 0)
		speaker.hp = 1
		game.hero.facing = 1
		game.step(FRAME, Vector2.ZERO, false, true, false)
		_expect(speaker.hp == 0, "a kick breaks the speaker")
		if early:
			_tick(game, 75)
			dancer = game.enemies[0]
		else:
			_expect(dancer.pose == "hurt", "breaking the speaker interrupts a live rush")
		for frame in 300:
			if dancer.pose == "warn":
				break
			_tick(game, 1)
		_expect(dancer.pose == "warn" and dancer.street_move == "melee", "no rhythm means no more rushes")


func _test_change(stage: int, identity: String, sequence: Array) -> void:
	var game := _wave(stage, 5)
	game.enemies[0].hp = 1
	game.enemies[0].pos = game.hero.pos + Vector2(55, 0)
	game.step(FRAME, Vector2.ZERO, false, true, false)
	_tick(game, 75)
	var elite := game.enemies[0]
	_expect(elite.old_city == identity and elite.elite, "%s is the final reinforcement" % identity)
	_expect(elite.hp == 120 and elite.max_hp == 120, "%s enters at full elite health" % identity)
	for move in sequence:
		for frame in 360:
			if elite.pose == "warn":
				break
			_tick(game, 1)
		_expect(elite.pose == "warn" and elite.street_move == move, "%s announces %s" % [identity, move])
		for frame in 65:
			if elite.pose != "warn":
				break
			_tick(game, 1)
		if move == "heavy":
			_expect(elite.has_armor(), "the general's heavy strike gains armor only on release")
		if move == "dash":
			_expect(elite.pose == "charge", "fast-forward sends the projectionist charging")
		if move == "container":
			_expect(elite.pose == "quake" and not game.station.projectiles.is_empty(), "the chime sends a ground wave")


func _test_advance() -> void:
	var game := _wave(1, 5)
	_tick(game, 75)
	var dancer := game.enemies[1]
	dancer.hp = 1
	dancer.pos = game.hero.pos + Vector2(60, 0)
	game.step(FRAME, Vector2.ZERO, false, true, false)
	_expect(game.cash == 50 and game.station.active, "an elite pays immediately while the speaker survives")
	game.hero.hp = 0
	_tick(game, 1)
	game.retry_checkpoint()
	_expect(game.cash == 0, "retry rolls back the advance")
	for frame in 6000:
		if game.state == "clear":
			break
		game.hero.hp = game.hero.max_hp
		var move := Vector2.RIGHT
		if not game.enemies.is_empty():
			move = (game.enemies[0].pos - game.hero.pos).sign()
		game.step(FRAME, move, false, true, false)
	_expect(game.state == "clear" and game.cash == 300, "the replay pays the advance once within the street total")
