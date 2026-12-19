extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	_test_station_route()
	_test_station_bounds()
	_test_station_cargo()
	for wave in [5, 7]:
		var cars := _wave(0, wave)
		cars.hero.pos.y = 530
		cars.step(FRAME, Vector2.UP, false, false, false)
		_expect(cars.hero.pos.y >= 570.0, "taxi leaves the lower lanes open at wave %d" % wave)
	var game := _wave(0, 3)
	_tick(game, 75)
	_expect(game.enemies[1].old_city == "tourist", "the lost tourist arrives on the station walkway")
	game = _wave(0, 4)
	_expect(game.enemies[0].old_city == "commuter", "a commuter rushes the intersection")
	game = _wave(0, 9)
	var driver := game.enemies[0]
	_expect(driver.old_city == "driver" and driver.pose == "entry", "the driver calls for a cart on entry")
	_expect(driver.hp == 108 and driver.max_hp == 108, "the driver survives two 45 damage combos")
	game.hero.pos.y = 557
	_tick(game, 45)
	_expect(game.enemies.size() == 2 and game.enemies[1].kind == Station.CART_KIND
		and game.enemies[1].pos.y == 557, "the summoned cart targets the hero's lane")
	_tick(game, 45)
	_expect(game.enemies.size() >= 2 and game.enemies[1].pose == "warn", "the summoned cart warns before charging")
	game.hero.hp = 0
	_tick(game, 1)
	game.retry_checkpoint()
	_expect(game.enemies.is_empty() and game.station.cleared == 0, "retry clears driver and summoned cart")
	_test_dancer()
	for stage in [1, 4, 28]:
		_test_advance(stage)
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
				if dancer.pose == "charge" and game.enemies.size() == 3:
					break
				_tick(game, 1)
			_expect(dancer.pose == "charge" and game.enemies.size() == 3,
				"the dancer can rush with the speaker and guard still present")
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
	_expect(elite.old_city == identity and elite.elite, "%s joins the fifth wave" % identity)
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


func _clear_through(game: Combat, wave: int) -> void:
	for frame in 18000:
		if game.station.cleared >= wave or game.state != "fight":
			return
		game.hero.invuln = 1.0
		var move := Vector2.RIGHT
		if not game.enemies.is_empty():
			move = (game.enemies[0].pos - game.hero.pos).sign()
		game.step(FRAME, move, false, true, false)


func _enter_next(game: Combat, count: int) -> void:
	game.hero.pos.x = game.station.waves[game.station.cleared].at
	for frame in 180:
		if game.enemies.size() >= count:
			return
		_tick(game, 1)


func _test_advance(stage: int) -> void:
	var game := _wave(stage, 1)
	_clear_through(game, 4)
	_expect(game.cash == 120, "four waves pay $120 at stop %d" % stage)
	_enter_next(game, 2)
	if game.enemies.size() < 2 or not game.enemies[1].elite:
		_expect(false, "the fifth wave brings an elite at stop %d" % stage)
		return
	var elite := game.enemies[1]
	elite.hp = 1
	elite.pos = game.hero.pos + Vector2(60, 0)
	game.hero.facing = 1
	game.step(FRAME, Vector2.ZERO, false, true, false)
	_expect(game.cash == 170 and game.station.active, "an elite pays while its guard survives at stop %d" % stage)
	for checkpoint in [3, 6]:
		if checkpoint == 6:
			_enter_next(game, 1)
		game.hero.hp = 0
		_tick(game, 1)
		_expect(game.state == "lost", "the attempt ends before retrying at stop %d" % stage)
		game.retry_checkpoint()
		var expected := 100 if checkpoint == 3 else 210
		_expect(game.station.cleared == checkpoint and game.cash == expected,
			"retry after wave %d restores $%d at stop %d" % [checkpoint, expected, stage])
		_clear_through(game, checkpoint + 3)
	_expect(game.cash == 270, "nine waves include just one advance at stop %d" % stage)
	_clear_through(game, 12)
	_expect(game.state == "clear" and game.cash == 390, "the replay pays exactly $390 at stop %d" % stage)


func _test_station_route() -> void:
	var station := Station.new()
	var stops := ["舊站出口", "站前廣場", "站前步道", "站前路口", "接送區", "商店騎樓",
		"公車站", "地下道", "候車亭", "行李寄放區", "轉運廣場", "站前大廣場"]
	_expect(station.exit_x - Station.START_X >= 12800, "station spans ten screens")
	_expect(station.waves.size() == stops.size(), "four three-wave segments")
	if station.waves.size() != stops.size():
		return
	for i in stops.size():
		var wave: Dictionary = station.waves[i]
		_expect(wave.landmark == stops[i], "visit %s in order" % stops[i])
		_expect(Station.is_segment_start(0, i) == (i in [3, 6, 9]), "checkpoint at %s" % stops[i])
		var count: int = wave.foes.size() + int(wave.has("rear"))
		if i in [0, 11]:
			_expect(count == 1, "solo opening and finale")
		elif i == 10:
			_expect(count == 5, "five fighters in the transfer plaza")
		else:
			_expect(count in [3, 4], "mixed encounter at %s" % stops[i])
	var finale: Dictionary = station.waves.back()
	_expect(finale.get("porter", false) and finale.foes[0][1] == 300 and finale.foes[0][2] == Station.CART_KIND,
		"the station ends with the 300 HP porter")


func _test_station_bounds() -> void:
	var station := Station.new()
	for i in station.waves.size():
		var at: float = station.waves[i].at
		var camera := Station.camera_target(at, station.world_right)
		_expect(at - camera >= 450 and at - camera <= 750, "camera follows to %s" % station.waves[i].landmark)
		_expect(station.arrive(at, camera), "arrival at %s" % station.waves[i].landmark)
		if i < 10:
			_expect(station.hero_left() == station.segment_left and station.forward_limit() > at + 500,
				"ordinary fights allow backtracking and forward movement")
		elif i == 10:
			_expect(station.hero_left() == at - 450.0 and station.forward_limit() == at + 690.0,
				"the locked melee leaves room for the rear attacker and the ranged loader")
		else:
			_expect(station.hero_left() == camera + Station.EDGE_MARGIN and
				station.forward_limit() == camera + Station.VIEW_WIDTH - Station.EDGE_MARGIN,
				"the porter fight stays inside the view")
		var previous := station.segment_left
		station.clear_wave()
		station.tick(0.5, at, at)
		if station.cleared in [3, 6, 9]:
			station.segment_wave = station.cleared
			_expect(station.hero_left() == previous, "backtracking remains open before the next encounter")
		elif station.cleared in [4, 7, 10]:
			_expect(station.hero_left() == station.waves[i - 1].at, "entering a segment closes the return route")


func _test_station_cargo() -> void:
	for number in [3, 10]:
		var game := _wave(0, number)
		_expect(game.cargo_has_top and game.cargo_is_cart == (number == 3), "loaded cargo at wave %d" % number)
		_expect(game.enemies[0].pos.x - game.cargo_pos.x >= 110, "cargo leaves the first arrival room")
		_tick(game, 150)
		game.hero.pos = game.cargo_pos - Vector2(70, 0)
		game.hero.facing = 1
		for i in game.enemies.size():
			var foe := game.enemies[i]
			foe.pos = game.cargo_pos + Vector2(130 + i * 120, 0)
			foe.pose = "hurt"
			foe._pose_time = 2.0
		var controls := Combat.Controls.new()
		controls.grab_pressed = true
		game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
		_tick(game, 50)
		_expect(game.enemies[0].hp < game.enemies[0].max_hp, "pushing cargo hits the first target")
		_expect((game.enemies[1].hp < game.enemies[1].max_hp) == (number == 3),
			"only the walkway cart continues through the first target")
		_expect(game.cargo_pos == Vector2.ZERO and not game.cargo_has_top and game.noodle_alley == Vector2.ZERO,
			"spent cargo stays gone and cannot repeat the opening event")
		game.enemies.clear()
		_tick(game, 30)
		_expect(game.station.cleared == number and game.cargo_pos == Vector2.ZERO, "clear leaves no cargo behind")
