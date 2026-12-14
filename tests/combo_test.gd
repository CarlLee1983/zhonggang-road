extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0

var failed := 0


func _initialize() -> void:
	_test_repeated_punch_requests()
	_test_tap_chain()
	_test_charged_punch()
	_test_charging_movement()
	_test_charged_dash()
	_test_charged_dash_miss()
	_test_charged_dash_at_gate()
	_test_charged_dash_interruptions()
	_test_charged_punch_block()
	_test_charged_punch_boss_damage()
	_test_miss_and_block()
	_test_interruptions()
	_test_pose_progress()
	print("Punch combo: %d failed" % failed)
	quit(1 if failed > 0 else 0)


func _test_repeated_punch_requests() -> void:
	var game := Combat.new()
	var foe := _ready_target(game)
	var steps: Array[int] = []
	for expected_attack in range(1, 5):
		for frame in 30:
			var hp := foe.hp
			game.step(FRAME, Vector2.ZERO, true, false, false)
			if game.attack_count == expected_attack:
				steps.append(game.hero.punch_step)
				_expect(foe.hp == hp - 15, "each regular punch does the usual damage")
				break
	_expect(steps == [0, 1, 2, 0], "repeated punch requests cycle left, right, hook, left on confirmed hits")


func _test_tap_chain() -> void:
	var game := Combat.new()
	var foe := _ready_target(game)
	for step in range(3):
		var hp := foe.hp
		_tap_punch(game)
		_expect(game.hero.punch_step == step and foe.hp == hp - 15,
			"separate J taps connect as combo step %d" % (step + 1))
		_wait_frames(game, 18)


func _test_charged_punch() -> void:
	var game := Combat.new()
	var foe := _ready_target(game)
	_tap_punch(game)
	_wait_frames(game, 18)
	_tap_punch(game)
	_wait_frames(game, 18)

	foe.pos = game.hero.pos + Vector2(85, 51)
	var start_x := foe.pos.x
	game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
	_expect(foe.hp == 25 and is_equal_approx(foe.pos.x, start_x + 62.0),
		"the charged punch hits a nearby foe immediately for 45 damage with kick knockback")
	_expect(game.hero.pose == "punch" and game.hero.punch_step == 1,
		"the charged punch always uses the straight punch pose")

	_wait_frames(game, 18)
	_tap_punch(game)
	_expect(game.attack_count == 3, "the charged punch needs more recovery than a regular punch")
	_wait_frames(game, 6)
	foe.pos = game.hero.pos + Vector2(55, 0)
	_tap_punch(game)
	_expect(foe.hp == 10 and game.hero.punch_step == 0,
		"the next regular punch starts on the left after kick-length recovery")


func _test_charged_dash() -> void:
	for direction: int in [-1, 1]:
		var game := Combat.new()
		var foe := _ready_target(game)
		game.hero.pos.x = 625.0 if direction < 0 else 500.0
		game.hero.facing = direction
		var origin := game.hero.pos
		foe.pos = origin + Vector2(direction * 240.0, 51)
		foe._pose_time = 10.0
		var target_x := foe.pos.x
		game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
		var moved := (game.hero.pos.x - origin.x) * direction
		_expect(moved > 0.0 and moved < 155.0 and game.dashing and game.attack_count == 0 and foe.hp == 100,
			"the charged punch moves forward on release and holds its damage until contact")
		_expect(game.hero.pose == "punch" and game.hero.punch_step == 1 and game.hero.pose_progress < 0.1,
			"the dash holds the straight punch at the start of its pose")
		for frame in 9:
			game.step(FRAME, Vector2(-direction, 0), false, false, false)
			if game.attack_count > 0:
				break
		_expect(game.attack_count == 1 and foe.hp == 55 and game.hero.facing == direction and not game.dashing
				and is_equal_approx(game.hero.pos.x, target_x - direction * 85.0),
			"the dash holds its direction and stops before the foe to deliver one charged punch")


func _test_charging_movement() -> void:
	var game := Combat.new()
	var direction := Vector2.RIGHT
	var start := game.hero.pos
	game.step(FRAME, direction, false, false, false)
	var normal_travel := game.hero.pos.x - start.x
	start = game.hero.pos
	game.step(FRAME, direction, false, false, false, -1.0, false, true)
	var charging_travel := game.hero.pos.x - start.x
	_expect(is_equal_approx(charging_travel, normal_travel * 0.4) and game.attack_count == 0,
		"charging cuts movement to 40 percent without delivering a punch")


func _test_charged_dash_miss() -> void:
	var game := Combat.new()
	var foe := _ready_target(game)
	game.hero.pos.x = 500.0
	foe.pos = game.hero.pos + Vector2(100.0, 52.0)
	foe._pose_time = 10.0
	game.step(0.000805, Vector2.ZERO, true, false, false, -1.0, true)
	_expect(game.dashing and game.attack_count == 0, "a short frame starts the dash without finishing it")
	_wait_frames(game, 20)
	_expect(is_equal_approx(game.hero.pos.x, 710.0) and not game.dashing
			and game.attack_count == 1 and foe.hp == 100,
		"the dash travels 210 pixels when the foe is outside its lane and finishes with one whiff")


func _test_charged_dash_at_gate() -> void:
	var game := Combat.new()
	var foe := _ready_target(game)
	var gate := game.station.forward_limit()
	game.hero.pos.x = gate - 50.0
	foe.pos = game.hero.pos + Vector2(170, 0)
	foe._pose_time = 10.0
	game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
	_wait_frames(game, 12)
	_expect(game.hero.pos.x == gate and not game.dashing and game.attack_count == 1 and foe.hp == 55,
		"the dash finishes at the closed gate and strikes a foe within 125 pixels")


func _test_charged_dash_interruptions() -> void:
	for reset: bool in [false, true]:
		var game := Combat.new()
		var foe := _ready_target(game)
		game.hero.pos.x = 500.0
		foe.pos = game.hero.pos + Vector2(240, 0)
		foe._pose_time = 10.0
		game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
		_expect(game.dashing, "there is a dash in progress before the interruption")
		if reset:
			game.reset()
		else:
			game.station.projectiles.append({
				"pos": game.hero.pos + Vector2(12, 0), "direction": 1, "remaining": Station.BOX_RANGE,
			})
			game.step(FRAME, Vector2.ZERO, false, false, false)
			_expect(game.hero.hp < game.hero.max_hp and game.hero.pose == "hurt",
				"a projectile can hurt the hero during the dash")
		_wait_frames(game, 40)
		_expect(not game.dashing and game.attack_count == 0 and foe.hp == 100,
			"the interrupted dash cancels its strike")


func _test_charged_punch_block() -> void:
	var game := Combat.new()
	var nearby_foe := _ready_target(game)
	var guard := Combat.Fighter.new(nearby_foe.pos, 100, Station.PATROL_KIND, -1, "patrol")
	game.enemies.erase(nearby_foe)
	game.enemies.append(guard)
	game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
	_expect(guard.hp == 100 and guard.block_time > 0.0,
		"a patrol can block the charged punch from the front")


func _test_charged_punch_boss_damage() -> void:
	for phase: String in ["warn", "recover"]:
		var game := Combat.new()
		game.stage = 2
		game.state = "rest"
		game.station = null
		game.hero.pos.x = Combat.EXIT_X
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		game.attack_bonus = 3
		game.supply_attack_scale = 1.2
		var boss := game.enemies[0]
		game.hero.pos = boss.pos - Vector2(85, 0)
		game.market.phase = phase
		game.market.move = "palms"
		var starting_hp := boss.hp
		var starting_pos := boss.pos

		game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
		var expected_damage := 58 if phase == "recover" else 15
		_expect(boss.hp == starting_hp - expected_damage and boss.pos == starting_pos,
			"the charged punch applies upgrades and preserves boss damage rules during %s" % phase)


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
