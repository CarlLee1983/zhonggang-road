extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0

var failed := 0


func _initialize() -> void:
	for test: Callable in [_test_special_meter, _test_power_activation, _test_power_time,
			_test_power_damage, _test_power_counters, _test_power_recovery, _test_special_wave]:
		_expect(test.call() == true, "%s completed" % test.get_method())
	_test_grab()
	_test_grab_exclusions()
	_test_grab_finishers()
	_test_grab_interruptions()
	_test_guard()
	_test_heavy_guard()
	_test_anchor_guard()
	_test_dodge()
	_test_dash_strikes()
	_expect(_test_perfect_dodge(), "perfect dodge cases completed")
	_test_repeated_punch_requests()
	_test_kick_intervals()
	_test_spin_launch()
	_test_spin_pursuit()
	_test_spin_conditions()
	_test_tap_chain()
	_test_charged_punch()
	_test_charging_movement()
	_test_charged_dash()
	_test_charged_dash_through_mobs()
	_test_charged_dash_stops_at_porter()
	_test_charged_dash_miss()
	_test_charged_dash_at_edges()
	_test_charged_dash_interruptions()
	_test_charged_punch_block()
	_test_charged_punch_boss_damage()
	_test_boss_breaks()
	_test_break_timing()
	_test_miss_and_block()
	_test_kick_opener()
	_test_jump_breaks_kick()
	_test_knee_hook()
	_test_knee_knockback()
	_test_knee_spin()
	_test_interruptions()
	_test_pose_progress()
	print("Punch combo: %d failed" % failed)
	quit(1 if failed > 0 else 0)


func _test_special_meter() -> bool:
	var game := Combat.new()
	_ready_target(game)
	game.energy = 7
	_expect(not game.can_special() and not game.use_special(1.0, Vector2.ZERO, 1) and game.energy == 7,
		"a long hold cannot spend a partial bar")
	for sample: Array in [[7, 0], [8, 1], [15, 1], [16, 2], [23, 2], [24, 3]]:
		game.energy = sample[0]
		_expect(game.special_tier(1.0) == sample[1], "long hold at %d points uses whole bars only" % game.energy)
	game.energy = 23
	_tap_punch(game)
	_expect(game.energy == 24, "a punch fills the third energy bar")
	_expect(game.special_tier(0.399) == 1 and game.special_tier(0.4) == 2
		and game.special_tier(0.899) == 2 and game.special_tier(0.9) == 3, "charge thresholds include their first instant")
	_expect(game.use_special(0.4, Vector2.LEFT, 1) and game.energy == 8 and game.team_time >= 0.0,
		"holding for two bars starts the team attack and leaves one bar")
	_expect(not game.use_special(0.0, Vector2.ZERO, 1) and game.energy == 8, "the team locks out personal attacks")
	return true


func _test_power_activation() -> bool:
	var moves := [Vector2.ZERO, Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN,
		Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1)]
	for airborne in [false, true]:
		for move: Vector2 in moves:
			var game := Combat.new()
			var foe := _ready_target(game)
			var origin := game.hero.pos
			if airborne:
				game.step(FRAME, Vector2.ZERO, false, false, true)
			game.energy = 24
			_expect(game.special_kind(1, move, -1) == "power", "one bar always selects power")
			_expect(game.use_special(0.0, move, -1) and game.energy == 16 and game.super_time < 0.0
				and game.team_time < 0.0 and game.super_kind == "", "power costs one bar without a cinematic")
			if airborne:
				var height := game.hero.height
				_wait_frames(game, 1)
				_expect(game.hero.height > height and height > 0, "power preserves upward jump velocity")
			_wait_frames(game, 48)
			_expect(foe.hp == 100 and game.hero.pos == origin and game.hero.height == 0.0
				and game.hero.facing == 1 and game.attack_count == 0 and game.energy == 16,
				"power never attacks, turns or moves the hero (air %s, direction %s)" % [airborne, move])
	return true


func _test_power_time() -> bool:
	var game := Combat.new()
	_ready_target(game)
	game.energy = 16
	_expect(game.use_special(0.0, Vector2.ZERO, 1) and game.power_time == 6.0, "power starts immediately")
	_wait_frames(game, 120)
	_expect(is_equal_approx(game.power_time, 4.0), "two seconds of combat count")
	_expect(game.use_special(0.0, Vector2.ZERO, 1) and game.power_time == 6.0 and game.energy == 0,
		"a second bar refreshes the six seconds")
	game.step(0.0, Vector2.ZERO, false, false, false)
	game.tick_ground_attack_interval(FRAME)
	_expect(game.power_time == 6.0, "pause and hit-stop consume no power")
	_wait_frames(game, 359)
	_expect(is_equal_approx(game.power_time, FRAME) and not game.use_special(0.0, Vector2.ZERO, 1),
		"one tick left and no energy to refresh it")
	_tap_punch(game)
	_expect(game.power_time == 0.0 and game.enemies[0].hp == 85, "the 360th tick deals ordinary damage")
	for hold: float in [0.4, 0.9]:
		game = Combat.new()
		game.stage = 3
		game.started = true
		game._load_encounter()
		game.energy = 24
		game.use_special(0.0, Vector2.ZERO, 1)
		game.energy = 24
		_expect(game.use_special(hold, Vector2.LEFT, -1), "start a cinematic during power")
		game.step(2.5 if hold == 0.4 else 1.12, Vector2.ZERO, false, false, false)
		_expect(game.enemies[0].hp == (360 if hold == 0.4 else 270) and game.power_time == 6.0
			and game.energy == (8 if hold == 0.4 else 0), "fixed cinematic damage and frozen power")
		game.step(0.25, Vector2.ZERO, false, false, false)
		_expect(game.power_time == 5.75, "a stunned boss is open for follow-up attacks")
	return true


func _test_power_damage() -> bool:
	for attack: String in ["jab", "kick", "air_jab", "air_kick", "charge", "knee", "grab_kick", "throw"]:
		var game := Combat.new()
		var foe := _ready_target(game)
		game.attack_bonus = 3
		game.supply_attack_scale = 1.2
		game.noodle_time = 15.0
		game.energy = 16
		game.use_special(0.0, Vector2.ZERO, 1)
		var captive := attack in ["knee", "grab_kick", "throw"]
		if captive:
			_grab(game)
		elif attack.begins_with("air"):
			game.step(FRAME, Vector2.ZERO, false, false, true)
		game.use_special(0.0, Vector2.ZERO, 1)
		if captive:
			_expect(game.grabbed == foe, "refreshing power keeps hold of a captive")
			var controls := Combat.Controls.new()
			controls.grab_pressed = attack == "throw"
			controls.kick_pressed = attack == "grab_kick"
			controls.punch_pressed = attack == "knee"
			_control_step(game, controls)
		else:
			game.step(FRAME, Vector2.ZERO, not attack.ends_with("kick"), attack.ends_with("kick"),
				false, -1, attack == "charge")
		var expected := 41
		if attack.ends_with("kick"):
			expected = 58
		elif attack == "charge":
			expected = 95
		elif attack == "throw":
			expected = 68
		_expect(foe.hp == 100 - expected and game.energy == 1 and game.rating.hits == 1,
			"%s stacks upgrades, noodles, food and one power multiplier before rounding" % attack)
	var game := Combat.new()
	var foe := _ready_target(game)
	game.energy = 8
	game.street_events.summon(game.station, foe.pos - Vector2(220, 0))
	game.use_special(0.0, Vector2.ZERO, 1)
	_tap_punch(game)
	_expect(game.street_events.puppet_hp == 9 and foe.hp == 77 and game.energy == 1,
		"the same punch deals 15 to the puppet and 23 to the enemy")
	return true


func _test_power_counters() -> bool:
	for guard in [true, false]:
		for kick in [true, false]:
			var game := Combat.new()
			var foe := _ready_target(game)
			var controls := Combat.Controls.new()
			controls.guard_pressed = guard
			controls.guard_held = guard
			controls.dash_direction = 0 if guard else -1
			game.energy = 8
			game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": Station.BOX_RANGE})
			_control_step(game, controls)
			var immunity := game.hero.invuln
			_expect(game.use_special(0.0, Vector2.ZERO, 1) and game.hero.invuln == immunity
				and game.hero.pose == ("guard" if guard else "dodge"), "power leaves a perfect defense intact")
			controls.guard_pressed = false
			controls.dash_direction = 0
			controls.punch_pressed = not kick
			controls.kick_pressed = kick
			_control_step(game, controls)
			var damage := (36 if kick else 23) if guard else (54 if kick else 35)
			_expect(foe.hp == 100 - damage and game.energy == (1 if guard else 2),
				"counter keeps its base damage and energy rules (guard %s, kick %s)" % [guard, kick])
	return true


func _test_power_recovery() -> bool:
	var game := Combat.new()
	var foe := _ready_target(game)
	game.energy = 16
	_tap_punch(game)
	_expect(game.remaining_ground_hits() == 2 and game.use_special(0.0, Vector2.ZERO, 1)
		and game.remaining_ground_hits() == 0, "power ends a live chain")
	_tap_punch(game)
	_expect(foe.hp == 85 and game.hero.pose == "punch" and not game.can_attack(), "power preserves recovery")
	_wait_frames(game, 19)
	_tap_punch(game)
	_expect(foe.hp == 62 and game.hero.punch_step == 0, "power restarts the combo with a jab")
	game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": Station.BOX_RANGE})
	_wait_frames(game, 1)
	_expect(game.hero.hp == 90 and game.power_time > 0.0, "a normal hit damages the powered hero")
	game.use_special(0.0, Vector2.ZERO, 1)
	_tap_punch(game)
	_expect(game.hero.pose == "hurt" and game.attack_count == 2, "refreshing power cannot cancel hit stun")
	return true


func _test_special_wave() -> bool:
	var game := Combat.new()
	game.energy = 15
	var foe := _ready_target(game)
	foe.hp = 1
	_expect(game.use_special(1.0, Vector2.ZERO, 1) and game.energy == 7 and game.super_time < 0.0,
		"holding with a partial second bar falls back to power")
	game.step(1.0, Vector2.ZERO, false, false, false)
	_expect(foe.hp == 1 and game.energy == 7 and game.cash == 0, "power alone cannot end a wave")
	_tap_punch(game)
	_expect(game.enemies.is_empty() and game.station.cleared == 1 and game.enemies_defeated == 1
		and game.cash == 60 and game.energy == 8, "the next hit settles one street wave and earns one point")
	var remaining := game.power_time
	game.step(12.0, Vector2.ZERO, false, false, false)
	_expect(remaining > 0 and game.power_time == remaining, "walking between waves freezes power")
	var save := game.checkpoint_data()
	_expect(not save.has("power_time") and not save.progress.has("power_time"), "power is never saved")
	game.hero.pos.x = game.station.waves[1].at
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	_wait_frames(game, 1)
	_expect(not game.enemies.is_empty() and is_equal_approx(game.power_time, remaining - FRAME),
		"the next wave resumes the timer")
	game.hero.hp = 1
	game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": Station.BOX_RANGE})
	_wait_frames(game, 1)
	_expect(game.state == "lost" and game.power_time == 0.0, "death immediately ends power")
	game.retry_checkpoint()
	_expect(game.energy == 15 and game.cash == 0 and game.super_time < 0.0 and not game.can_special(),
		"retry restores street entry energy and waits for the next encounter")
	_ready_target(game)
	game.use_special(0.0, Vector2.ZERO, 1)
	_expect(game.power_time == 6.0 and game.resume_checkpoint(save) and game.power_time == 0.0
		and game.energy == 15, "loading over a live fight resets power and keeps entry energy")
	return true


func _control_step(game: Combat, controls: Combat.Controls, move := Vector2.ZERO) -> void:
	game.step(FRAME, move, false, false, false, -1.0, false, false, false, controls)


func _grab(game: Combat) -> void:
	var controls := Combat.Controls.new()
	controls.grab_pressed = true
	_control_step(game, controls)


func _test_grab() -> void:
	var game := Combat.new()
	var foe := _ready_target(game)
	foe.pos = game.hero.pos + Vector2(95, 42)
	foe._recovery = 0.0
	_grab(game)
	_expect(game.grabbed == foe and game.hero.pose == "grab", "L grabs at the inclusive reach and lane limits")
	_wait_frames(game, 90)
	_expect(game.grabbed == foe and game.hero.hp == 100, "the captive cannot attack while held hands-free")
	_wait_frames(game, 10)
	_expect(game.grabbed == null and game.hero.pose != "grab", "the captive escapes after about 1.6 seconds")


func _test_grab_exclusions() -> void:
	for scenario in ["behind", "far", "lane", "heavy", "kingpin", "elite", "launched", "jump"]:
		var game := Combat.new()
		var foe := _ready_target(game)
		match scenario:
			"behind": foe.pos.x = game.hero.pos.x - 1.0
			"far": foe.pos.x = game.hero.pos.x + 96.0
			"lane": foe.pos.y += 43.0
			"heavy", "kingpin": foe._style = scenario
			"elite": foe.elite = true
			"launched":
				foe.pose = "launched"
				foe.launch_start = foe.pos
				foe._pose_time = Combat.SPIN_DOWN_TIME
			"jump": game.step(FRAME, Vector2.ZERO, false, false, true)
		_grab(game)
		_expect(game.grabbed == null, "grab rejects %s" % scenario)


func _test_grab_finishers() -> void:
	for action in ["knee", "kick", "throw", "backthrow"]:
		var game := Combat.new()
		var foe := _ready_target(game)
		var other := Combat.Fighter.new(foe.pos + Vector2(15, 0), 100, 1, -1)
		game.enemies.append(other)
		_grab(game)
		var controls := Combat.Controls.new()
		controls.punch_pressed = action == "knee"
		controls.kick_pressed = action == "kick"
		controls.grab_pressed = action in ["throw", "backthrow"]
		_control_step(game, controls, Vector2.LEFT if action == "backthrow" else Vector2.ZERO)
		_expect(game.grabbed == null and other.hp == 100, "%s releases and only hits the captive" % action)
		if action == "knee":
			_expect(game.hero.knee_kick and foe.hp == 85 and foe.pose != "launched", "J knees for 15 without launching")
		else:
			_expect(foe.pose == "launched" and foe.hp == (76 if action == "kick" else 70),
				"%s launches for the correct damage" % action)
			_expect(foe.thrown == controls.grab_pressed and (game.hero.pose == "throw") == controls.grab_pressed,
				"only L uses the throw animation on both fighters")
			_wait_frames(game, 28)
			var direction := -1 if action == "backthrow" else 1
			_expect((foe.pos.x - game.hero.pos.x) * direction > 125.0,
				"%s lands clear of the hero on the intended side" % action)
			_wait_frames(game, 16)
			_expect(not foe.thrown and foe.pose != "launched", "%s ends after landing" % action)


func _test_grab_interruptions() -> void:
	for scenario in ["team", "hit", "lethal", "retry"]:
		var game := Combat.new()
		var foe := _ready_target(game)
		_grab(game)
		_expect(game.grabbed == foe, "hold begins before %s" % scenario)
		match scenario:
			"team":
				game.energy = 16
				_expect(game.call_team(), "the team can interrupt a grab")
			"lethal":
				foe.hp = 30
				_grab(game)
				_wait_frames(game, 2)
				_expect(game.enemies.is_empty() and game.enemies_defeated == 1
					and game.station.cleared == 1 and game.cash == 60, "a lethal throw settles the final enemy once")
			_:
				if scenario == "retry":
					game.hero.hp = 1
				game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": Station.BOX_RANGE})
				_wait_frames(game, 1)
				_expect(game.grabbed == null and game.hero.pose == "hurt", "damage immediately breaks a hold")
				if scenario == "retry":
					_expect(game.state == "lost", "a lethal interruption loses the fight")
					game.retry_checkpoint()
					_expect(game.hero.pose == "idle" and game.enemies.is_empty(), "street retry resets the encounter")
		_expect(game.grabbed == null and game.hero.pose != "grab", "%s ends the hold" % scenario)


func _test_guard() -> void:
	for scenario in ["perfect", "held", "rear", "heavy", "perfect heavy", "released"]:
		var game := Combat.new()
		var foe := _ready_target(game)
		var controls := Combat.Controls.new()
		controls.guard_held = true
		controls.guard_pressed = true
		var start := game.hero.pos
		if scenario in ["held", "heavy", "released"]:
			for frame in 12:
				_control_step(game, controls)
				controls.guard_pressed = false
			controls.guard_held = scenario != "released"
		game.station.projectiles.append({"pos": start, "direction": 1 if scenario == "rear" else -1,
			"remaining": Station.BOX_RANGE, "quake": scenario.ends_with("heavy")})
		_control_step(game, controls)
		match scenario:
			"perfect", "perfect heavy":
				_expect(game.hero.hp == 100 and game.hero.pos == start and game.hero.pose == "guard"
					and game.guard_flash > 0.0 and game.perfect_guard, "%s prevents damage, push and knockdown" % scenario)
				controls.guard_pressed = false
				controls.punch_pressed = true
				_control_step(game, controls)
				_expect(game.hero.pose == "punch" and foe.hp == 85, "a fresh J counters while Shift is held")
			"held":
				_expect(game.hero.hp == 95 and game.guard_flash > 0.0 and not game.perfect_guard,
					"continuing to guard halves damage after the perfect window")
				controls.punch_pressed = true
				_control_step(game, controls)
				_expect(game.hero.pose == "guard" and foe.hp == 100, "ordinary guard does not enable a counter")
			"heavy":
				_expect(game.hero.hp == 84 and game.hero.pose == "knocked_down", "heavy blows break a late guard")
			_:
				_expect(game.hero.hp == 90 and game.hero.pose == "hurt", "%s leaves the hero exposed" % scenario)


func _test_heavy_guard() -> void:
	for perfect in [true, false]:
		var game := Combat.new()
		var foe := _ready_target(game)
		foe._style = "heavy"
		foe._recovery = 0.0
		for frame in 120:
			if foe.pose == "warn":
				break
			_wait_frames(game, 1)
		_expect(foe.pose == "warn", "the heavy winds up a punch")
		if perfect:
			_wait_frames(game, 50)
		var controls := Combat.Controls.new()
		controls.guard_pressed = true
		controls.guard_held = true
		for frame in 60:
			_control_step(game, controls)
			controls.guard_pressed = false
			if foe.pose == "punch":
				break
		if perfect:
			_expect(game.perfect_guard and game.hero.hp == 100, "perfect timing stops the heavy punch")
		else:
			_expect(game.hero.hp == 86 and game.hero.pose == "hurt", "heavy punch breaks guard without knockdown")


func _test_anchor_guard() -> void:
	var game := Combat.new()
	game.stage = 23
	game.state = "rest"
	game.station = null
	game.hero.pos.x = Combat.EXIT_X
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	var boss := game.enemies[0]
	boss.pos = Vector2(780, 600)
	game.hero.pos = boss.pos - Vector2(195, 0)
	for frame in 240:
		if game.chapter_boss.phase == "active":
			break
		_wait_frames(game, 1)
	_expect(game.chapter_boss.move == "anchor" and game.chapter_boss.phase == "active", "the captain throws the anchor")
	game.hero.pos = boss.pos - Vector2(65, 0)
	_grab(game)
	_expect(game.grabbed == null, "a boss cannot be grabbed")
	game.hero.pos = boss.pos - Vector2(195, 0)
	_wait_frames(game, 10)
	var start := game.hero.pos
	var controls := Combat.Controls.new()
	controls.guard_pressed = true
	controls.guard_held = true
	for frame in 9:
		_control_step(game, controls)
		controls.guard_pressed = false
		if game.guard_flash > 0.0:
			break
	_expect(game.perfect_guard and game.hero.hp == 100 and game.hero.pos == start,
		"perfect guard stops both anchor damage and the pull")


func _test_dash_strikes() -> void:
	for direction: int in [-1, 1]:
		var game := Combat.new()
		var foe := _ready_target(game)
		var controls := Combat.Controls.new()
		controls.dash_direction = direction
		_control_step(game, controls)
		controls.dash_direction = 0
		_wait_frames(game, 6)
		controls.kick_pressed = true
		_control_step(game, controls)
		_expect(game.hero.pose == "dodge" and game.attack_count == 0, "the first 0.12s are reserved for evasion")
		var origin := game.hero.pos
		foe.pos = origin + Vector2(150 * direction, 0)
		controls.kick_pressed = direction == 1
		controls.punch_pressed = direction == -1
		_control_step(game, controls)
		_expect(game.attack_count == 1 and (game.hero.pos.x - origin.x) * direction > 0,
			"the dash carries the strike forward")
		if direction == 1:
			_expect(game.hero.spin_kick and foe.hp == 76 and foe.pose == "launched", "DD K spins and launches")
		else:
			_expect(game.hero.pose == "punch" and foe.hp == 85, "AA J jabs left after releasing A")


func _test_dodge() -> void:
	var game := Combat.new()
	_ready_target(game)
	var controls := Combat.Controls.new()
	var start := game.hero.pos
	controls.guard_held = true
	controls.guard_pressed = true
	_control_step(game, controls, Vector2.LEFT)
	_expect(game.hero.pose == "guard" and game.hero.pos == start, "Shift with movement guards in place")
	controls.guard_pressed = false
	controls.dash_direction = -1
	_control_step(game, controls, Vector2.LEFT)
	_expect(game.hero.pose == "guard" and game.hero.pos == start, "held guard takes priority over a dash")
	controls.guard_held = false
	_wait_frames(game, 36)
	game.hero.pos.x = game.station.hero_left() + 30.0
	game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": Station.BOX_RANGE})
	_control_step(game, controls, Vector2.UP)
	_expect(game.hero.pose == "dodge" and game.hero.dodge_direction == Vector2.LEFT
		and game.hero.hp == 100 and game.hero.invuln > 0.0, "AA dashes left through a projectile")
	_wait_frames(game, 18)
	_expect(game.hero.pos == Vector2(game.station.hero_left(), start.y)
		and game.hero.pose != "dodge" and game.hero.invuln == 0.0, "the dash stops at the left edge and immunity expires")
	controls.dash_direction = 1
	_control_step(game, controls)
	_expect(game.hero.pose != "dodge", "a fresh dash during cooldown is ignored")
	controls.dash_direction = 0
	for frame in 25:
		_control_step(game, controls, Vector2.RIGHT)
	_expect(game.hero.pose == "walk", "holding a direction does not repeat a dash after cooldown")
	game.step(FRAME, Vector2.RIGHT, true, false, false, -1.0, false, false, false, controls)
	_expect(game.hero.pose == "punch", "walking still allows an attack")
	_wait_frames(game, 25)
	game.hero.pos.x = game.station.enemy_right - 30.0
	controls.dash_direction = 1
	_control_step(game, controls)
	_expect(game.hero.pose == "dodge" and game.hero.dodge_direction == Vector2.RIGHT, "DD dashes right after cooldown")
	_wait_frames(game, 18)
	_expect(game.hero.pos == Vector2(game.station.enemy_right, start.y), "the dash stops at the right edge")


func _test_perfect_dodge() -> bool:
	var game := Combat.new()
	_ready_target(game)
	var controls := Combat.Controls.new()
	controls.dash_direction = -1
	for box in 2:
		game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": Station.BOX_RANGE})
	_control_step(game, controls)
	_expect(game.hero.hp == 100 and game.station.projectiles.is_empty() and game.energy == 1
		and is_equal_approx(game.dodge_counter_time, 0.45), "AA through two boxes earns one point and one counter")
	_wait_frames(game, 26)
	_expect(game.dodge_counter_time > 0.0, "the counter remains available through frame 26")
	_wait_frames(game, 1)
	_expect(is_zero_approx(game.dodge_counter_time), "the counter expires after 0.45 seconds")

	for scenario in ["last millisecond", "expired", "wrong lane", "already immune"]:
		game = Combat.new()
		_ready_target(game)
		# Keep the dash against the boundary so only timing and lane affect contact.
		game.hero.pos.x = game.station.hero_left()
		if scenario == "already immune":
			game.hero.invuln = 0.5
		var initial_energy := 24 if scenario == "last millisecond" else 0
		game.energy = initial_energy
		_control_step(game, controls)
		_expect(game.energy == initial_energy and game.dodge_counter_time == 0.0, "an empty dash earns nothing")
		var offset := Vector2(0, Station.BOX_LANE + 1) if scenario == "wrong lane" else Vector2.ZERO
		game.station.projectiles.append({"pos": game.hero.pos + offset, "direction": 1, "remaining": Station.BOX_RANGE})
		game.step(0.12 if scenario == "expired" else 0.119, Vector2.ZERO, false, false, false)
		_expect(game.hero.pose == "dodge" and game.hero.hp == 100
			and game.station.projectiles.is_empty() == (scenario != "wrong lane"), "%s checks projectile contact" % scenario)
		if scenario == "last millisecond":
			_expect(game.energy == 24 and game.dodge_counter_time > 0.0, "a full meter still allows a counter at 119 ms")
			game.reset()
			_expect(game.dodge_counter_time == 0.0, "reset clears an unused counter")
		else:
			_expect(game.energy == 0 and game.dodge_counter_time == 0.0, "%s grants no dodge reward" % scenario)

	game = Combat.new()
	var foe := _ready_target(game)
	foe._recovery = 0.0
	for frame in 120:
		if foe.pose == "warn" and foe._pose_time <= FRAME:
			break
		_wait_frames(game, 1)
	controls.dash_direction = 1
	_control_step(game, controls)
	_expect(foe.pose == "punch" and game.hero.hp == 100 and game.energy == 1
		and game.dodge_counter_time > 0.0, "DD through a street punch earns a counter")
	return true


func _test_repeated_punch_requests() -> void:
	var game := Combat.new()
	var foe := _ready_target(game)
	var steps: Array[int] = []
	var intervals: Array[int] = []
	for expected_attack in range(1, 5):
		for frame in 45:
			var hp := foe.hp
			game.step(FRAME, Vector2.ZERO, true, false, false)
			if game.attack_count == expected_attack:
				steps.append(game.hero.punch_step)
				if expected_attack > 1:
					intervals.append(frame + 1)
				_expect(foe.hp == hp - 15, "each regular punch does the usual damage")
				break
	_expect(intervals == [20, 23, 39], "ground punch intervals in ticks at 60 Hz (got %s)" % [intervals])
	_expect(steps == [0, 1, 2, 0], "repeated punch requests cycle left, right, hook, left on confirmed hits")


func _test_spin_pursuit() -> void:
	for kick in [false, true]:
		var game := Combat.new()
		var foe := _ready_target(game)
		_tap_punch(game)
		_wait_frames(game, 20)
		_tap_punch(game)
		_wait_frames(game, 23)
		game.step(FRAME, Vector2.ZERO, false, true, false)
		_wait_frames(game, 14)
		_expect(foe.pose == "launched" and foe.launch_progress > 0 and not game.can_attack(),
			"the ground kick is still recovering during flight")
		game.step(FRAME, Vector2.RIGHT, false, false, true)
		game.step(FRAME, Vector2.RIGHT, not kick, kick, false)
		_expect(game.hero.height > 0 and foe.hp == (22 if kick else 31) and foe.pose == "hurt",
			"a jumping strike catches the flying foe once and ends the launch")


func _test_spin_launch() -> void:
	var game := Combat.new()
	var foe := _ready_target(game)
	_tap_punch(game)
	_wait_frames(game, 20)
	_tap_punch(game)
	_wait_frames(game, 23)
	var start := foe.pos
	game.step(FRAME, Vector2.ZERO, false, true, false)
	_expect(game.hero.spin_kick and foe.hp == 46, "two connected ground punches earn the 24 damage spin")
	_expect(foe.pose == "launched" and foe.pos == start, "the target stays in place through windup")
	_wait_frames(game, 28)
	_expect(foe.pose == "launched" and absf(foe.pos.x - start.x - 134.0) < 0.1, "spin launches the light foe to its landing spot")
	_wait_frames(game, 16)
	_expect(foe.pose != "launched", "the surviving foe gets up")
	game.step(FRAME, Vector2.ZERO, false, true, false)
	_expect(not game.hero.spin_kick, "held K does not repeat the spinning finisher")


func _test_spin_conditions() -> void:
	for scenario in ["miss", "blocked", "hurt", "timeout", "team", "jump", "air_opener", "heavy", "elite", "lethal", "edge"]:
		var game := Combat.new()
		var foe := _ready_target(game)
		if scenario == "air_opener":
			game.step(FRAME, Vector2.ZERO, true, false, true)
		else:
			_tap_punch(game)
		_wait_frames(game, 20)
		if scenario == "miss":
			foe.pos.y = 670
		elif scenario == "blocked":
			foe._style = "patrol"
			foe.pose = "idle"
			foe._recovery = 0.0
		_tap_punch(game)
		if scenario == "blocked":
			_expect(foe.block_time > 0.0, "the guard blocked the second punch")
			foe._riposte_pending = false
			foe._recovery = 10.0
		if scenario == "hurt":
			game.station.projectiles.append({"pos": game.hero.pos, "direction": 1, "remaining": Station.BOX_RANGE})
		_wait_frames(game, 40 if scenario == "timeout" else 23)
		if scenario == "team":
			foe.elite = true
			foe.hp = Combat.TEAM_DAMAGE + 100
			game.energy = 16
			_expect(game.call_team(), "team attack starts after JJ")
			_wait_frames(game, roundi(Combat.TEAM_DURATION / FRAME))
			_expect(game.team_time < 0.0 and foe in game.enemies, "target survives the cinematic")
		foe.pos = game.hero.pos + Vector2(70, 0)
		if scenario == "heavy":
			foe.kind = 2
			foe._style = "heavy"
		elif scenario == "elite":
			foe.elite = true
		elif scenario == "lethal":
			foe.hp = 24
		elif scenario == "edge":
			game.hero.pos.x = game.station.enemy_right - 90
			foe.pos.x = game.station.enemy_right - 20
		var before := foe.pos.x
		game.step(FRAME, Vector2.ZERO, false, true, scenario == "jump")
		var spin: bool = scenario in ["heavy", "elite", "lethal", "edge"]
		_expect(game.hero.pose == "kick" and game.hero.spin_kick == spin, "JJK branch after " + scenario)
		_expect(game.hero.air_kick == (scenario == "jump"), "air kick only on jump after " + scenario)
		if scenario == "lethal":
			_expect(foe.pose == "defeated" and foe not in game.enemies and foe.pos.x == before, "one defeat without a second launch")
		elif scenario == "edge":
			_wait_frames(game, 30)
			_expect(is_equal_approx(foe.pos.x, game.station.enemy_right), "flight stops at arena edge")
		else:
			_expect(foe.pose != "launched", "no launch after " + scenario)


func _test_kick_intervals() -> void:
	for outcome in ["hit", "miss", "block", "air"]:
		var game := Combat.new()
		var foe := _ready_target(game)
		var ticks := 51
		match outcome:
			"hit":
				ticks = 45
			"miss":
				foe.pos.y = 670.0
			"block":
				foe = Combat.Fighter.new(foe.pos, 100, Station.PATROL_KIND, -1, "patrol")
				game.enemies[0] = foe
			"air":
				ticks = 26
		game.step(FRAME, Vector2.ZERO, false, true, outcome == "air")
		_expect(game.hero.pose == "kick" and game.kick_connected == (outcome in ["hit", "air"]),
			"kick contact matches %s" % outcome)
		if outcome == "block":
			_expect(foe.block_time > 0.0, "the patrol blocks the kick")
			# Isolate kick recovery from the patrol's counterattack.
			foe.pos.y = 670.0
		_wait_frames(game, ticks - 2)
		_tap_punch(game)
		_expect(game.attack_count == 1, "%s kick still recovering before tick %d" % [outcome, ticks])
		_tap_punch(game)
		_expect(game.attack_count == 2, "%s kick permits a punch at tick %d" % [outcome, ticks])
		_expect(game.hero.punch_step == (1 if outcome == "hit" else 0), "KJ requires a ground hit after " + outcome)


func _test_tap_chain() -> void:
	var game := Combat.new()
	var foe := _ready_target(game)
	for step in range(3):
		var hp := foe.hp
		_tap_punch(game)
		_expect(game.hero.punch_step == step and foe.hp == hp - 15,
			"separate J taps connect as combo step %d" % (step + 1))
		_wait_frames(game, 24)


func _test_charged_punch() -> void:
	var game := Combat.new()
	var foe := _ready_target(game)
	_tap_punch(game)
	_wait_frames(game, 20)
	_tap_punch(game)
	_wait_frames(game, 23)

	foe.pos = game.hero.pos + Vector2(85, 51)
	var start_x := foe.pos.x
	game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
	_expect(foe.hp == 25 and is_equal_approx(foe.pos.x, start_x + 62.0),
		"the charged punch hits a nearby foe immediately for 45 damage with kick knockback")
	_expect(game.hero.pose == "punch" and game.hero.punch_step == 1,
		"the charged punch always uses the straight punch pose")

	for frame in 9:
		if not game.dashing:
			break
		_wait_frames(game, 1)
	_expect(not game.dashing and foe.hp == 25 and is_equal_approx(game.hero.pos.x, start_x - 85.0 + 210.0),
		"the dash passes the nearby foe without hitting it again")
	_wait_frames(game, 24)
	_tap_punch(game)
	_expect(game.attack_count == 3, "the charged punch is still recovering after 25 ticks")
	foe.pos = game.hero.pos + Vector2(55, 0)
	_tap_punch(game)
	_expect(foe.hp == 10 and game.hero.punch_step == 0,
		"the next regular punch starts on the left after charged punch recovery")


func _test_charged_dash() -> void:
	for direction: int in [-1, 1]:
		var game := Combat.new()
		var foe := _ready_target(game)
		game.hero.pos.x = 625.0 if direction < 0 else 500.0
		game.hero.facing = direction
		var origin := game.hero.pos
		foe.pos = origin + Vector2(direction * 240.0, 51)
		foe._pose_time = 10.0
		game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
		var moved := (game.hero.pos.x - origin.x) * direction
		_expect(moved > 0.0 and moved < 155.0 and game.dashing and game.attack_count == 0 and foe.hp == 100,
			"the charged punch moves forward on release and holds its damage until contact")
		_expect(game.hero.pose == "punch" and game.hero.punch_step == 1 and game.hero.pose_progress < 0.1,
			"the dash holds the straight punch at the start of its pose")
		for frame in 9:
			game.step(FRAME, Vector2(-direction, 0), false, false, false)
			if not game.dashing:
				break
		_expect(game.attack_count == 1 and foe.hp == 55 and game.hero.facing == direction and not game.dashing
				and is_equal_approx(game.hero.pos.x, origin.x + direction * 210.0),
			"the dash holds its direction for 210 pixels and hits the foe exactly once")


func _test_charged_dash_through_mobs() -> void:
	var game := Combat.new()
	var first := _ready_target(game)
	var origin := game.hero.pos
	var middle := Combat.Fighter.new(origin + Vector2(165, 0), 100, 1, -1)
	var last := Combat.Fighter.new(origin + Vector2(310, 0), 100, 1, -1)
	for foe: Combat.Fighter in [middle, last]:
		foe._recovery = 10.0
		game.enemies.append(foe)

	game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
	_wait_frames(game, 20)
	_expect(not game.dashing and game.hero.pos.is_equal_approx(origin + Vector2(210, 0)),
		"the charged dash travels through both nearby mobs (moved %s)" % (game.hero.pos - origin))
	_expect(first.hp == 55 and middle.hp == 55 and last.hp == 55,
		"one charged punch hits each mob along the dash and at final reach once (HP %d, %d, %d)" % [first.hp, middle.hp, last.hp])
	_expect(game.energy == 3 and game.attack_count == 1,
		"three charged hits award three energy for one attack (energy %d, attacks %d)" % [game.energy, game.attack_count])


func _test_charged_dash_stops_at_porter() -> void:
	var game := Combat.new()
	var first := _ready_target(game)
	var contact := game.hero.pos + Vector2(240, 0)
	var porter := Combat.Fighter.new(contact, 300, Station.CART_KIND, -1)
	porter.porter = true
	var support := Combat.Fighter.new(contact + Vector2(20, 0), 100, 1, -1)
	game.enemies.append(support)
	game.enemies.append(porter)

	game.step(0.16, Vector2.ZERO, true, false, false, -1.0, true)
	_expect(not game.dashing and is_equal_approx(game.hero.pos.x, contact.x - 85.0),
		"even in one long frame the dash stops 85 pixels before the porter")
	_expect(first.hp == 55 and porter.hp == 255 and support.hp == 100,
		"the punch hits the front mob and porter but cannot reach through to the support")


func _test_charging_movement() -> void:
	for direction: Vector2 in [Vector2.RIGHT, Vector2.UP, Vector2(1, -1)]:
		var walking := Combat.new()
		var charging := Combat.new()
		walking.step(FRAME, direction, false, false, false)
		charging.step(FRAME, direction, false, false, false, -1.0, false, true)
		_expect(charging.hero.pos.is_equal_approx(walking.hero.pos) and charging.attack_count == 0,
			"charging keeps normal walking speed without attacking toward %s" % direction)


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


func _test_charged_dash_at_edges() -> void:
	for direction: int in [-1, 1]:
		var game := Combat.new()
		var foe := _ready_target(game)
		var edge := game.station.hero_left() if direction < 0 else game.station.forward_limit()
		game.hero.pos.x = edge - direction * 50.0
		game.hero.facing = direction
		foe.pos = game.hero.pos - Vector2(direction * 170, 0)
		foe._pose_time = 10.0
		game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
		_wait_frames(game, 12)
		_expect(is_equal_approx(game.hero.pos.x, edge) and not game.dashing and game.attack_count == 1 and foe.hp == 100,
			"the dash stops at either arena edge and resolves a single punch")

	var game := Combat.new()
	var foe := _ready_target(game)
	game.hero.pos.x = 735.33
	foe.pos = game.hero.pos + Vector2(335, 0)
	foe._pose_time = 10.0
	var beyond := Combat.Fighter.new(game.hero.pos + Vector2(336, 0), 100, 1, -1)
	beyond._pose_time = 10.0
	game.enemies.append(beyond)
	game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
	_wait_frames(game, 12)
	_expect(not game.dashing and game.attack_count == 1 and foe.hp == 55,
		"the punch hits exactly 125 pixels after a full dash (HP %d)" % foe.hp)
	_expect(beyond.hp == 100, "the punch misses one pixel beyond its reach")


func _test_charged_dash_interruptions() -> void:
	for interruption: String in ["reset", "before_hit", "after_hit"]:
		var game := Combat.new()
		var foe := _ready_target(game)
		game.hero.pos.x = 500.0
		foe.pos = game.hero.pos + Vector2(240, 0)
		foe._pose_time = 10.0
		var first: Combat.Fighter
		if interruption == "after_hit":
			first = Combat.Fighter.new(game.hero.pos + Vector2(55, 0), 100, 1, -1)
			game.enemies.append(first)
		game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
		_expect(game.dashing, "there is a dash in progress before the interruption")
		if first != null:
			_expect(first.hp == 55, "the dash hits the first mob before the interruption")
		if interruption == "reset":
			game.reset()
		else:
			game.station.projectiles.append({
				"pos": game.hero.pos + Vector2(12, 0), "direction": 1, "remaining": Station.BOX_RANGE,
			})
			game.step(FRAME, Vector2.ZERO, false, false, false)
			_expect(game.hero.hp < game.hero.max_hp and game.hero.pose == "hurt",
				"a projectile can hurt the hero during the dash")
		_wait_frames(game, 40)
		_expect(not game.dashing and foe.hp == 100, "%s cancels the dash before the distant foe" % interruption)
		_expect(game.attack_count == (1 if first != null else 0),
			"only a dash that already landed a hit counts as an attack during %s" % interruption)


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
	for sample in [["warn", false, 15], ["recover", false, 58], ["warn", true, 22], ["recover", true, 86]]:
		var phase: String = sample[0]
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
		if sample[1]:
			game.energy = 8
			game.use_special(0.0, Vector2.ZERO, 1)
		game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
		var expected_damage: int = sample[2]
		_expect(boss.hp == starting_hp - expected_damage and boss.pos == starting_pos,
			"the charged punch applies upgrades and preserves boss damage rules during %s" % phase)


func _test_boss_breaks() -> void:
	for sample in [[3, "roundhouse", "air_kick"], [6, "stomp", "charge"],
			[9, "briefcase", "spin"], [12, "low_rush", "charge"],
			[15, "double_slam", "air_punch"], [18, "horn_charge", "charge"],
			[21, "gust", "air_kick"], [24, "anchor", "spin"], [27, "container_drop", "charge"]]:
		for attempt in ["wrong", "match"]:
			var game := Combat.new()
			game.stage = sample[0]
			game._load_encounter()
			var boss := game.enemies[0]
			var battle = game.market if game.market else (game.museum if game.museum else (
				game.executive if game.executive else game.chapter_boss))
			game.hero.pos = boss.pos - Vector2(85, 0)
			if game.executive:
				game.executive.father = true
			if game.market:
				battle._begin(sample[1], boss)
			else:
				battle._begin(sample[1], boss, game.hero)
			var attack: String = sample[2] if attempt == "match" else "jab"
			if attack == "spin":
				game.hero.pos.x -= 95.0
				var controls := Combat.Controls.new()
				controls.dash_direction = 1
				_control_step(game, controls)
				controls.dash_direction = 0
				_wait_frames(game, 7)
				controls.kick_pressed = true
				_control_step(game, controls)
			else:
				game.step(FRAME, Vector2.ZERO, attack != "air_kick", attack == "air_kick",
					attack.begins_with("air"), -1.0, attack == "charge")
			if attempt == "wrong":
				_expect(battle.phase == "warn" and game.boss_stun == 0.0 and boss.hp == boss.max_hp - 4,
					"a plain jab keeps %s armed and armored" % sample[1])
				continue
			var damage := 45 if attack == "charge" else (15 if attack == "air_punch" else 24)
			_expect(battle.phase == "approach" and game.boss_stun > 1.0 and boss.hp == boss.max_hp - damage,
				"%s interrupts %s for full damage" % [attack, sample[1]])
			_expect(game.boss_weakness().is_empty(), "break prompt clears on contact")
			_wait_frames(game, 60)
			_expect(game.hero.hp == game.hero.max_hp and game.boss_stun > 0.0, "no lingering hit after %s" % sample[1])
			_wait_frames(game, 30)
			_expect(game.boss_stun == 0.0, "a broken boss resumes combat")


func _test_break_timing() -> void:
	var game := Combat.new()
	game.stage = 3
	game._load_encounter()
	game.started = true
	var boss := game.enemies[0]
	game.hero.pos = boss.pos - Vector2(135, 0)
	_wait_frames(game, 1)
	_expect(game.boss_weakness() == "air_kick", "roundhouse advertises the jump kick")
	game.step(FRAME, Vector2.ZERO, false, true, true)
	_expect(game.boss_broken and boss.hp == 486, "first jump kick breaks the windup")
	_wait_frames(game, 90)
	_expect(game.market.phase == "warn" and game.boss_weakness().is_empty(),
		"boss gets a protected attempt after an interruption")
	game.step(FRAME, Vector2.ZERO, false, true, true)
	_expect(game.market.phase == "warn" and boss.hp == 480, "a second jump kick cannot lock the boss")
	_wait_frames(game, 38)
	_expect(game.market.phase == "active" and game.boss_weakness().is_empty(), "active strikes cannot be broken")
	game.market._begin("roundhouse", boss)
	_expect(game.boss_weakness() == "air_kick", "the next windup can be broken again")


func _test_miss_and_block() -> void:
	for block: bool in [false, true]:
		var game := Combat.new()
		var foe := _ready_target(game)
		if block:
			foe._style = "patrol"
			foe.facing = -1
			foe._recovery = 0.0
		else:
			foe.pos.y = 670.0
		_tap_punch(game)
		_expect(foe.hp == 100 and (foe.block_time > 0.0) == block, "opening jab misses or is blocked")
		_wait_frames(game, 19)
		_tap_punch(game)
		_expect(game.attack_count == 1, "a missed or blocked jab still requires all 21 ticks")
		_tap_punch(game)
		_expect(game.attack_count == 2 and game.hero.punch_step == 0, "jab can restart on tick 21")

	for block: bool in [false, true]:
		var game := Combat.new()
		var foe := _ready_target(game)
		_tap_punch(game)
		_wait_frames(game, 20)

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

		_wait_frames(game, 22)
		_tap_punch(game)
		_expect(game.attack_count == 2, "a missed or blocked cross still requires all 24 ticks")
		_tap_punch(game)
		_expect(game.attack_count == 3 and game.hero.punch_step == 0, "the next punch after a miss or a block starts on the left")


func _test_kick_opener() -> void:
	for ticks in [45, 59, 60]:
		var game := Combat.new()
		var foe := _ready_target(game)
		var start := foe.pos.x
		game.step(FRAME, Vector2.ZERO, false, true, false)
		_expect(foe.hp == 76 and is_equal_approx(foe.pos.x - start, 62.0), "opening K keeps its knockback")
		_wait_frames(game, ticks - 1)
		_tap_punch(game)
		_expect(foe.hp == 61 and game.hero.punch_step == (1 if ticks < 60 else 0),
			"KJ cross window at tick %d" % ticks)
		_wait_frames(game, 23)
		_tap_punch(game)
		_expect(game.hero.punch_step == (0 if ticks < 60 else 1), "KJ ends its chain at tick %d" % ticks)


func _test_jump_breaks_kick() -> void:
	var game := Combat.new()
	_ready_target(game)
	game.step(FRAME, Vector2.ZERO, false, true, false)
	_wait_frames(game, 13)
	game.step(FRAME, Vector2.ZERO, false, false, true)
	_expect(game.hero.height > 0.0, "jump starts during kick recovery")
	_wait_frames(game, 43)
	_tap_punch(game)
	_expect(game.hero.ground_punch_facing != 0 and game.hero.punch_step == 0, "jump breaks KJ even after landing")


func _test_knee_hook() -> void:
	var game := Combat.new()
	var foe := _ready_target(game)
	_tap_punch(game)
	_wait_frames(game, 20)
	var start := foe.pos.x
	game.step(FRAME, Vector2.ZERO, false, true, false)
	_expect(foe.hp == 61 and is_equal_approx(foe.pos.x - start, 10.0), "JK deals 24 with short knockback")
	_wait_frames(game, 43)
	_tap_punch(game)
	_expect(game.attack_count == 2, "knee recovery lasts 45 ticks")
	_tap_punch(game)
	_expect(game.hero.punch_step == 2 and foe.hp == 46, "JKJ ends with a hook")


func _test_knee_knockback() -> void:
	for kind in [1, 2, Station.LOADER_KIND]:
		var game := Combat.new()
		var foe := _ready_target(game)
		_tap_punch(game)
		_wait_frames(game, 20)
		foe.kind = kind
		foe.elite = kind == 1
		var start := foe.pos.x
		game.step(FRAME, Vector2.ZERO, false, true, false)
		_expect(game.hero.knee_kick and is_equal_approx(foe.pos.x - start, 62.0),
			"knee keeps normal kick push against elites, heavy foes and machines (kind %d)" % kind)


func _test_knee_spin() -> void:
	for opener in ["J", "K"]:
		for outcome in ["hit", "miss", "block", "hurt", "timeout", "repeat", "air"]:
			var game := Combat.new()
			var foe := _ready_target(game)
			game.step(FRAME, Vector2.ZERO, opener == "J", opener == "K", false)
			_wait_frames(game, 20 if opener == "J" else 44)
			if outcome == "miss":
				foe.pos.y = 670.0
			elif outcome == "block":
				foe._style = "patrol"
				foe.pose = "idle"
				foe._recovery = 0.0
			var hp := foe.hp
			game.step(FRAME, Vector2.ZERO, false, true, false, -1.0, false, false, outcome == "repeat")
			_expect(game.hero.knee_kick == (outcome != "repeat"), opener + "K knee after " + outcome)
			var connected: bool = outcome not in ["miss", "block"]
			_expect(foe.hp == hp - (24 if connected else 0), opener + "K damage after " + outcome)
			if outcome == "block":
				_expect(foe.block_time > 0.0, "patrol blocks knee")
				foe._riposte_pending = false
				foe._recovery = 10.0
			elif outcome == "hurt":
				game.station.projectiles.append({"pos": game.hero.pos, "direction": 1, "remaining": Station.BOX_RANGE})
			_wait_frames(game, 59 if outcome == "timeout" else (44 if connected else 50))
			foe.pos = game.hero.pos + Vector2(70, 0)
			game.step(FRAME, Vector2.ZERO, false, true, outcome == "air")
			_expect(game.attack_count == 3 and not game.hero.knee_kick and game.hero.spin_kick == (outcome == "hit"),
				opener + "KK spin after " + outcome)
			_expect((foe.pose == "launched") == (outcome == "hit"), opener + "KK launch after " + outcome)


func _test_interruptions() -> void:
	for interruption in ["hurt", "timeout"]:
		var game := Combat.new()
		var foe := _ready_target(game)
		_tap_punch(game)
		match interruption:
			"hurt":
				game.station.projectiles.append({
					"pos": game.hero.pos, "direction": 1, "remaining": Station.BOX_RANGE,
				})
				_wait_frames(game, 20)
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
