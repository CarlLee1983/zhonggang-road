extends SceneTree

const Combat = preload("res://combat.gd")
const DT := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	if not _exercise():
		failures += 1
	print("Station wall failures: ", failures)
	quit(int(failures > 0))


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _advance(game: Combat, frames: int, move := Vector2.ZERO) -> void:
	for frame in frames:
		game.step(DT, move, false, false, false)


func _opening() -> Combat:
	var game := Combat.new()
	game.station.cleared = 5
	game.hero.pos = Vector2(6050, 600)
	_advance(game, 1, Vector2.RIGHT)
	_advance(game, 225)
	return game


func _exercise() -> bool:
	var game := _opening()
	var upper := game.enemies[0]
	var lower := game.enemies[1]
	var loader := game.enemies[2]
	_expect(upper.old_city == "shield" and lower.old_city == "shield" and loader.old_city == "",
		"only the two front guards carry shields")
	_expect(lower.pos.y - upper.pos.y >= 60 and absf(lower.pos.x - upper.pos.x) < 16,
		"both heavies line up in separate lanes")
	_expect(loader.pos.x > lower.pos.x + 140 and upper.pos.x > game.hero.pos.x,
		"the front rank screens the box thrower")
	game.step(DT, Vector2.ZERO, true, false, false)
	_expect(upper.hp == 70 and lower.hp == 70 and upper.block_time > 0 and lower.block_time > 0,
		"the intact rank blocks a frontal jab")
	game = _opening()
	_advance(game, 23, Vector2.RIGHT)
	_expect(game.hero.pos.x <= game.enemies[0].pos.x - 40, "a frontal walk stops at the wall")
	var start_x := game.hero.pos.x
	var start_hp := game.hero.hp
	game.step(DT, Vector2.ZERO, true, false, false, -1, true)
	_advance(game, 12)
	_expect(game.enemies[0].hp == 25 and game.enemies[1].hp == 25 and game.hero.hp == start_hp,
		"a point-blank charged punch breaks both shields once without taking damage")
	_expect(not game.dashing and game.attack_count == 1 and is_equal_approx(game.hero.pos.x - start_x, 210.0),
		"after breaking the wall the dash travels 210 pixels (moved %s)" % (game.hero.pos.x - start_x))
	for side in [Vector2.UP, Vector2.DOWN]:
		game = _opening()
		_advance(game, 18, side)
		_advance(game, 32, Vector2.RIGHT)
		var guard := game.enemies[0 if side == Vector2.UP else 1]
		_expect(game.hero.pos.x > guard.pos.x + 35, "both edges leave room to flank")
		game.step(DT, Vector2.LEFT, true, false, false)
		_expect(guard.hp < 70, "a back attack bypasses the wall")
	game = _opening()
	game.step(DT, Vector2.ZERO, true, false, false, -1, true)
	_advance(game, 32)
	_expect(game.enemies[0].hp == 25 and game.enemies[1].hp == 25, "charged punch breaks both guards")
	_advance(game, 50)
	_expect(game.enemies[0].pos.distance_to(game.enemies[1].pos) >= 55,
		"the two recovering guards stay distinct during the volley")
	game.step(DT, Vector2.ZERO, false, true, false)
	_expect(game.enemies[0].hp < 25 and game.enemies[1].hp < 25,
		"an interrupted wall stays vulnerable to one kick hitting both guards")
	game = _opening()
	game.step(DT, Vector2.ZERO, true, false, false, -1, true)
	_advance(game, 32)
	_advance(game, 11, Vector2.RIGHT)
	_advance(game, 35)
	_expect(game.enemies[0].pos.distance_to(game.enemies[1].pos) < 55,
		"closing into the pair can still draw them together in melee")
	game = _opening()
	game.enemies.remove_at(0)
	_advance(game, 1)
	game.step(DT, Vector2.ZERO, false, true, false)
	_expect(game.enemies[0].hp < 70, "a lone guard cannot hold the wall")
	game = _opening()
	var turns := []
	var warnings := {}
	var boxes := false
	for frame in 690:
		_advance(game, 1)
		boxes = boxes or not game.station.projectiles.is_empty()
		for guard in [game.enemies[0], game.enemies[1]]:
			if guard.pose == "warn":
				if not warnings.has(guard):
					turns.append(guard)
					warnings[guard] = frame
			elif guard.pose == "punch" and warnings.has(guard):
				_expect(frame - warnings[guard] >= 52, "the heavy telegraphs before contact")
				warnings.erase(guard)
		if turns.size() >= 2 and warnings.is_empty():
			break
	_expect(boxes and turns.size() >= 2 and turns[0] != turns[1], "the pair alternate strikes with the thrower")
	game = Combat.new()
	game.station.cleared = 6
	game.hero.pos = Vector2(7150, 600)
	_advance(game, 1, Vector2.RIGHT)
	_advance(game, 230)
	for enemy in game.enemies:
		_expect(enemy.pose != "brace", "the bus stop has no shield wall")
	for wave in [7, 9, 10]:
		game = Combat.new()
		game.station.cleared = wave
		game.hero.pos = Vector2(game.station.waves[wave].at, 600)
		_advance(game, 1, Vector2.RIGHT)
		_expect(game.enemies[0].old_city != "shield", "other station heavies keep their original artwork")
	return true
