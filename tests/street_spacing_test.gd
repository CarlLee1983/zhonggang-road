extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	var game := Combat.new()
	game.station.waves[0].foes = [[Vector2(1120, 600), 60, 1], [Vector2(1120, 600), 60, 1]]
	game.hero.pos.x = game.station.waves[0].at
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	var first := game.enemies[0]
	first.pose = "hurt"
	first._pose_time = 3.0
	for frame in 85:
		game.step(FRAME, Vector2.ZERO, false, false, false)
		if game.enemies.size() == 2:
			break
	_expect(game.enemies.size() == 2, "a free lane admits the second fighter")
	if game.enemies.size() == 2:
		var offset := (game.enemies[1].pos - first.pos).abs()
		_expect(offset.x >= 180 or offset.y >= 60, "arrivals do not stack on a stationary fighter")
	_test_openings()
	_test_cart_clearance()
	_test_rear_clear()
	_test_formation()
	_test_escort()
	_test_reserves()
	_test_old_city_arenas()
	_test_market_alley()
	print("Street spacing failures: ", failures)
	quit(int(failures > 0))


func _expect(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _test_formation() -> void:
	var game := Combat.new()
	game.hero.pos.x = 760
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	var guard := game.enemies[0]
	guard.pos = game.hero.pos + Vector2(75, 0)
	guard.pose = "warn"
	guard._pose_time = 1.0
	var reserve := Combat.Fighter.new(game.hero.pos + Vector2(210, 0), 60, 1, -1, "melee")
	game.enemies.append(reserve)
	for frame in 30:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(absf(reserve.pos.y - guard.pos.y) >= 45, "a waiting ally moves into an open lane")
	_expect(reserve.pos.x - guard.pos.x >= 90, "the reserve stays behind the attacker")


func _test_reserves() -> void:
	var game := Combat.new()
	game.station.enemy_limit = 9
	game.station.waves[0].foes.append([Vector2(1110, 600), 63, 1])
	game.hero.pos.x = 760
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	game.enemies.clear()
	for offset in [-460, 460, 680, 900]:
		for y in [550, 650]:
			var blocker := Combat.Fighter.new(Vector2(game.hero.pos.x + offset, y), 50, 1, -signi(offset))
			blocker.pose = "hurt"
			blocker._pose_time = 4
			game.enemies.append(blocker)
	for frame in 90:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.enemies.size() == 8, "no room keeps reinforcements queued")
	game.enemies.clear()
	game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.enemies.size() == 1 and game.enemies[0].hp == 63, "queued arrival survives the delay")


func _test_openings() -> void:
	var game := Combat.new()
	game.station.waves[0].foes = [[Vector2(995, 600), 80, Station.LOADER_KIND, "loader"]]
	game.hero.pos.x = 760
	game.step(FRAME, Vector2.RIGHT, false, false, false, 0)
	var distance := absf(game.enemies[0].pos.x - game.hero.pos.x)
	_expect(distance >= 600 and distance <= 900, "ranged fighter uses the side with space")
	game = Combat.new()
	game.stage = Station.Route.BRIDGE_STAGE
	game.station = Station.new(game.stage)
	game.hero.pos.x = 760
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.enemies[0].pos == Vector2(1060, 600), "the special bridge encounter keeps its authored opening")


func _test_escort() -> void:
	var game := Combat.new()
	game.hero.pos.x = 760
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	game.enemies.clear()
	var support := Combat.Fighter.new(game.hero.pos + Vector2(315, 0), 80, Station.BROADCAST_KIND, -1, "broadcast")
	support.pose = "warn"
	support._pose_time = 1.5
	var guard := Combat.Fighter.new(game.hero.pos + Vector2(215, 70), 80, Station.PATROL_KIND, -1, "patrol")
	game.enemies.append(support)
	game.enemies.append(guard)
	for frame in 40:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(guard.pos.x > game.hero.pos.x and guard.pos.x < support.pos.x and absf(guard.pos.y - support.pos.y) < 20,
		"guard covers the lane between a broadcasting ally and the hero")


func _test_cart_clearance() -> void:
	var game := Combat.new()
	game.station.cleared = 2
	game.hero.pos.x = game.station.waves[2].at
	for frame in 85:
		var count := game.enemies.size()
		game.step(FRAME, Vector2.RIGHT if frame < 4 else Vector2.ZERO, false, false, false, Station.camera_target(game.hero.pos.x, game.station.world_right))
		if game.enemies.size() > count:
			_expect(absf(game.enemies.back().pos.x - game.cargo_pos.x) >= 110.0, "new arrivals stay clear of the walkway cart")
	_expect(game.cargo_is_cart and game.enemies.size() == 2, "the walkway cart and both fighters are present")


func _test_rear_clear() -> void:
	var game := Combat.new()
	game.stage = Station.SOGO_STOP
	game.station = Station.new(game.stage)
	game.station.cleared = game.station.waves.size() - 1
	game.hero.pos.x = game.station.waves.back().at
	for frame in 120:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		game.hero.pos.x = 1460
		game.enemies.clear()
		if game.state == "clear":
			break
	_expect(game.state == "clear" and game.hero.pos.x == 1460, "rear clear does not teleport the hero")
	for frame in 120:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		if game.stage != Station.SOGO_STOP:
			break
	_expect(game.stage == 8, "walking forward after a rear clear reaches the next stop within two seconds")


func _test_old_city_arenas() -> void:
	for stop in [0, 1, 4, 28]:
		for roll in [0, 0xffff]:
			_check_locked_arrivals(stop, roll)


func _check_locked_arrivals(stop: int, roll: int) -> void:
	var game := Combat.new()
	game.stage = stop
	game.station = Station.new(stop, roll)
	game.station.resume_segment(9, 50)
	game.station.cleared = 10
	game.hero.invuln = 20.0
	game.hero.pos.x = game.station.waves[10].at
	var left := Station.camera_target(game.hero.pos.x, game.station.world_right) + 120.0
	var flanked := false
	for tick in 420:
		var pending := game.station.rear_pending
		game.step(FRAME, Vector2.RIGHT if tick == 0 else Vector2.ZERO, false, false, false, left)
		if pending and not game.station.rear_pending and not game.enemies.is_empty():
			var arrival: Combat.Fighter = game.enemies.back()
			var distance := game.hero.pos.x - arrival.pos.x
			flanked = arrival.facing == 1 and arrival.pos.x >= game.station.enemy_left
			_expect(distance >= 450.0 and distance <= 700.0,
				"rear arrival at %d roll %d leaves room to react (%.1f px)" % [stop, roll, distance])
		if game.enemies.size() == 5:
			break
	_expect(flanked, "the rear attacker enters behind the stationary hero at %d" % stop)
	_expect(game.enemies.size() == 5, "five enemies can join the last melee at %d" % stop)
	game.hero.pos.x = game.station.forward_limit()
	game.enemies.clear()
	for tick in 120:
		game.step(FRAME, Vector2.ZERO, false, false, false, left)
	_expect(game.station.cleared == 11 and not game.station.active and game.enemies.is_empty(),
		"even at the right wall the guardian waits for the player at %d" % stop)
	for tick in 120:
		game.step(FRAME, Vector2.RIGHT, false, false, false,
			Station.camera_target(game.hero.pos.x, game.station.world_right))
		if game.station.active:
			break
	_expect(game.station.arena_locked and game.enemies.size() == 1 and not game.enemies[0].elite,
		"a single guardian locks the final arena at %d" % stop)


func _test_market_alley() -> void:
	var game := Combat.new()
	game.stage = 4
	game.station = Station.new(4)
	game.station.cleared = 7
	game.hero.pos.x = game.station.waves[7].at
	game.hero.invuln = 10.0
	for tick in 300:
		game.step(FRAME, Vector2.UP if tick < 60 else Vector2.DOWN, false, false, false)
		if tick == 59:
			_expect(game.hero.pos.y == 565.0, "night market alley has a narrow upper lane")
	_expect(game.hero.pos.y == 635.0 and game.enemies.size() == 4, "four foes fit in the narrow market alley")
	for enemy in game.enemies:
		_expect(absf(enemy.pos.y - 600.0) <= 35.0, "market reinforcements stay in the alley")
