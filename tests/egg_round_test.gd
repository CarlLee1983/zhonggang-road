extends SceneTree

const EggRound = preload("res://egg_round.gd")
const FRAME := 1.0 / 60.0

var failed := 0


func _initialize() -> void:
	for test in [_test_timeout, _test_motion, _test_rows, _test_pass, _test_perfect, _test_miss, _test_practice, _test_tiers]:
		if test.call() != true:
			_expect(false, "test aborted: " + str(test))
	print("Egg round: %d failed" % failed)
	quit(1 if failed > 0 else 0)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failed += 1
		printerr("FAIL: " + label)


func _test_timeout() -> bool:
	var game := EggRound.new()
	for shot in 10:
		var seconds: float = [8, 8, 8, 6, 6, 6, 6, 5, 5, 5][shot]
		_expect(is_equal_approx(game.time_left, seconds), "shot %d time limit" % (shot + 1))
		game.step(seconds, Vector2.ZERO, true)
		_expect(game.remaining == 9 - shot and game.last_kind == -1, "timeout consumes one shot")
		game.step(0.3, Vector2.ZERO, true)
		_expect(game.remaining == 9 - shot, "no firing during feedback")
		game.step(0.05, Vector2.ZERO, false)
	_expect(game.done and game.score == 0, "ten timeouts end the game")
	return true


func _test_motion() -> bool:
	var game := EggRound.new()
	var center := game.aim
	game.step(0.1, Vector2.RIGHT, false)
	var tap := game.aim.distance_to(center)
	game.step(0.3, Vector2.RIGHT, false)
	var stop := game.aim
	_expect(absf(tap - 18.0) < 0.01, "100 ms tap keeps fine aim at 18 px")
	_expect(absf(stop.x - center.x - 192.6) < 0.01, "400 ms hold travels 192.6 px")
	game.step(0.2, Vector2.ZERO, false)
	_expect(game.aim == stop, "no drift on release")
	game.reset(true)
	for frame in 24:
		game.step(FRAME, Vector2.ONE, false)
	_expect(absf(game.aim.distance_to(center) - stop.distance_to(center)) < 0.1,
		"diagonal hold travels the same distance at 60 Hz")
	game.step(30.0, Vector2.ONE, false)
	_expect(game.remaining == 3 and game.aim == Vector2(986, 512), "untimed practice clamps aim")
	return true


func _row_speeds(game: EggRound) -> Vector3:
	var before := game.targets.duplicate()
	game.step(0.1, Vector2.ZERO, false)
	var speed := Vector3.ZERO
	for target in before:
		if absf(target.pos.x - 642) > 50:
			continue
		var row := [244, 350, 457].find(int(target.pos.y))
		for after in game.targets:
			if after.pos.y == target.pos.y and absf(after.pos.x - target.pos.x) < 43:
				speed[row] = (after.pos.x - target.pos.x) / 0.1
	return speed


func _test_rows() -> bool:
	var game := EggRound.new()
	var first := _row_speeds(game)
	_expect(first.x > first.z and first.z > 0 and first.y < 0 and first.x != -first.y,
		"three rows have distinct speeds and alternate directions")
	for shot in 7:
		game.step(0, Vector2.ZERO, true)
		game.step(0.35, Vector2.ZERO, false)
		if shot == 2 or shot == 6:
			var speed := _row_speeds(game)
			_expect(speed.x > first.x and speed.y < first.y and speed.z > first.z,
				"all rows speed up in later stages")
	return true


func _test_pass() -> bool:
	var game := EggRound.new()
	for shot in 10:
		var side := game.warning
		_expect((side == 0) == (shot < 3), "warnings only on special shots")
		var passes := 0
		var previous := Vector2.ZERO
		for frame in 240:
			var regular := 0
			var special := Vector2.ZERO
			for target in game.targets:
				if target.kind == 0:
					regular += 1
				else:
					_expect(special == Vector2.ZERO, "one special at a time")
					special = target.pos
			if regular == 0:
				return false
			if special != Vector2.ZERO:
				if previous == Vector2.ZERO:
					passes += 1
					_expect(frame == 48 and game.warning == 0, "0.8 seconds before entry")
				else:
					_expect((special.x - previous.x) * side < 0, "continuous pass from indicated side")
				for target in game.targets:
					if target.kind == 0 and target.pos.distance_to(special) < 82:
						return false
			previous = special
			game.step(FRAME, Vector2.ZERO, false)
		_expect(passes == (0 if shot < 3 else 1) and previous == Vector2.ZERO, "one complete pass")
		game.step(0, Vector2.ZERO, true)
		game.step(0.35, Vector2.ZERO, false)
	return true


func _test_perfect() -> bool:
	var game := EggRound.new()
	var kinds := [0, 0, 0, 0]
	for shot in 10:
		var y := 244 if game.warning == -1 else 350
		var fired := false
		for frame in 300:
			var move := Vector2.ZERO
			if absf(game.aim.y - y) > 6:
				move.y = signf(y - game.aim.y)
			for target in game.targets:
				if target.pos.distance_to(game.aim) < 10 and (shot < 3 or target.kind != 0):
					fired = true
			game.step(FRAME, move, fired)
			if fired:
				break
		_expect(fired and game.last_kind >= 0, "reachable hit on shot %d" % (shot + 1))
		if game.last_kind < 0:
			return false
		kinds[game.last_kind] += 1
		_expect(game.last_bonus == [0, 0, 5, 5, 10, 10, 10, 20, 20, 20][shot], "highest bonus only")
		game.step(0.35, Vector2.ZERO, false)
	_expect(kinds == [3, 2, 2, 3], "two teas, two sausages and three chickens")
	_expect(game.done and game.base_score == 280 and game.combo_score == 100 and game.score == 480,
		"perfect score includes 100 extra points")
	return true


func _hit_regular(game: EggRound) -> void:
	for frame in 120:
		for target in game.targets:
			if target.kind == 0 and target.pos.distance_to(game.aim) < 10:
				game.step(FRAME, Vector2.ZERO, true)
				game.step(0.35, Vector2.ZERO, false)
				return
		game.step(FRAME, Vector2.ZERO, false)


func _test_miss() -> bool:
	var game := EggRound.new()
	for shot in 3:
		_hit_regular(game)
	_expect(game.streak == 3 and game.score == 35, "three reds and a bonus")
	game.step(0.5, Vector2.UP, true)
	_expect(game.streak == 0 and game.last_kind == -1 and game.score == 35, "empty shot breaks streak")
	game.reset()
	_hit_regular(game)
	game.step(8, Vector2.ZERO, false)
	_expect(game.streak == 0 and game.last_kind == -1 and game.last_bonus == 0, "timeout breaks streak")
	return true


func _test_practice() -> bool:
	var game := EggRound.new()
	game.reset(true)
	for shot in 3:
		_hit_regular(game)
	_expect(game.done and game.score == 0 and game.last_kind == 0, "practice ends without points")
	game.reset()
	_expect(game.remaining == 10 and not game.done and not game.practice, "start fresh after practice")
	return true


func _test_tiers() -> bool:
	for i in 4:
		var threshold: int = [50, 100, 180, 300][i]
		_expect(EggRound.tier(threshold - 1) == i and EggRound.tier(threshold) == i + 1, "tier threshold")
	return true
