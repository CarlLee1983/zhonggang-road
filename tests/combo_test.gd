extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0

var failed := 0


func _initialize() -> void:
	_test_held_punches()
	_test_tap_chain()
	_test_miss_and_block()
	_test_interruptions()
	_test_pose_progress()
	print("Punch combo: %d failed" % failed)
	quit(1 if failed > 0 else 0)


func _test_held_punches() -> void:
	var game := Combat.new()
	var foe := _ready_target(game)
	var steps: Array[int] = []
	for expected_attack in range(1, 5):
		for frame in 30:
			var hp := foe.hp
			game.step(FRAME, Vector2.ZERO, true, false, false)
			if game.attack_count == expected_attack:
				steps.append(game.hero.punch_step)
				_expect(foe.hp == hp - 15, "each held punch does the usual damage")
				break
	_expect(steps == [0, 1, 2, 0], "holding J cycles left, right, hook, left on confirmed hits")


func _test_tap_chain() -> void:
	var game := Combat.new()
	var foe := _ready_target(game)
	for step in range(3):
		var hp := foe.hp
		_tap_punch(game)
		_expect(game.hero.punch_step == step and foe.hp == hp - 15,
			"separate J taps connect as combo step %d" % (step + 1))
		_wait_frames(game, 18)


func _test_miss_and_block() -> void:
	for block: bool in [false, true]:
		var game := Combat.new()
		var foe := _ready_target(game)
		_tap_punch(game)
		_wait_frames(game, 18)

		var original_pos := foe.pos
		if block:
			var guard := Combat.Fighter.new(original_pos, 100, Station.PATROL_KIND, -1, "patrol")
			game.enemies.erase(foe)
			game.enemies.append(guard)
			_tap_punch(game)
			_expect(guard.block_time > 0.0 and guard.hp == 100 and game.hero.punch_step == 1,
				"the right punch can be blocked without landing combo step two")
			game.enemies.erase(guard)
			game.enemies.append(foe)
		else:
			foe.pos.y = 670.0
			var hp := foe.hp
			_tap_punch(game)
			_expect(foe.hp == hp and game.hero.punch_step == 1, "the right punch can miss")
			foe.pos = original_pos

		_wait_frames(game, 18)
		_tap_punch(game)
		_expect(game.hero.punch_step == 0, "the next punch after a miss or a block starts on the left")


func _test_interruptions() -> void:
	for interruption in ["kick", "hurt", "timeout"]:
		var game := Combat.new()
		var foe := _ready_target(game)
		_tap_punch(game)
		match interruption:
			"kick":
				_wait_frames(game, 16)
				game.step(FRAME, Vector2.ZERO, false, true, false)
				_expect(game.hero.pose == "kick" and foe.hp == 61, "K still lands its usual damage")
				_wait_frames(game, 26)
				# Close the gap after the kick's knockback.
				foe.pos = game.hero.pos + Vector2(55, 0)
			"hurt":
				game.station.projectiles.append({
					"pos": game.hero.pos, "direction": 1, "remaining": Station.BOX_RANGE,
				})
				_wait_frames(game, 18)
				_expect(game.hero.hp < game.hero.max_hp, "a real hit interrupted the combo")
			"timeout":
				_wait_frames(game, 44)
		var hp := foe.hp
		_tap_punch(game)
		_expect(game.hero.pose == "punch" and game.hero.punch_step == 0 and foe.hp < hp,
			"the next landed punch restarts the chain after %s" % interruption)


func _tap_punch(game: Combat) -> void:
	game.step(FRAME, Vector2.ZERO, true, false, false)


func _wait_frames(game: Combat, frames: int) -> void:
	for frame in frames:
		game.step(FRAME, Vector2.ZERO, false, false, false)


func _test_pose_progress() -> void:
	var game := Combat.new()
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	var first_phase := game.hero.walk_phase
	game.step(FRAME, Vector2.ZERO, true, false, false)
	var contact := game.hero.pose_progress
	game.step(FRAME, Vector2.ZERO, false, false, false)
	var follow_through := game.hero.pose_progress
	_expect(first_phase > 0.0 and game.hero.walk_phase == first_phase,
		"gait phase advances with traveled distance and freezes while stationary")
	_expect(contact == 0.0 and follow_through > 0.0 and follow_through < 1.0,
		"the punch starts at contact and advances through its pose")


func _ready_target(game: Combat) -> Combat.Fighter:
	for frame in 150:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		if not game.enemies.is_empty():
			break
	var foe: Combat.Fighter = game.enemies[0]
	foe.pos = game.hero.pos + Vector2(55, 0)
	foe.hp = 100
	foe._recovery = 10.0
	for enemy: Combat.Fighter in game.enemies:
		if enemy != foe:
			enemy.pos.y = 670.0
			enemy._pose_time = 10.0
	return foe


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failed += 1
		printerr("FAIL: " + label)
