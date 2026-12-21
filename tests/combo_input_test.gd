extends SceneTree

const Combat = preload("res://combat.gd")
const StrikeInk = preload("res://strike_ink.gd")

const JAB_HIT_TICKS := 20
const CROSS_HIT_TICKS := 23

var failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main := preload("res://main.tscn").instantiate()
	preload("res://tests/test_game.gd").mount(root, main, true)
	main.begin_slot(1, false)
	await physics_frame
	await physics_frame
	var game: Combat = main.game
	var foe := await _ready_target(game)
	if foe == null:
		quit(1)
		return

	var hit_frames: Array[int] = []
	var hit_steps: Array[int] = []
	var spark_heights: Array[float] = []
	_key(KEY_J, true)
	for frame in 100:
		await physics_frame
		_key(KEY_J, false)
		if game.attack_count in [1, 2]:
			var tick: int = frame - hit_frames[game.attack_count - 1] if hit_frames.size() == game.attack_count else 0
			if tick <= 3:
				_expect(is_equal_approx(main.punch_lead, mini(tick, 2) / 60.0),
					"the straight punch animation counts only frozen ticks at tick %d" % tick)
			if tick < 3:
				_expect(foe.hp == 120 - 15 * game.attack_count and main.spark_progress < 0.0,
					"the straight punch damages immediately but has no spark before full reach on tick %d" % tick)
			elif tick == 3:
				_expect(is_equal_approx(main.spark.x, game.hero.pos.x + (42.0 if game.attack_count == 1 else 52.0)),
					"a close straight punch records the target before knockback")
				_expect(is_zero_approx(main.spark_progress), "the straight punch spark starts at full reach on tick three")
		elif game.attack_count == 3:
			var tick: int = frame - hit_frames[2] if hit_frames.size() == 3 else 0
			if tick == 28:
				_key(KEY_J, true) # A fresh tap near the end of recovery can start the next chain.
			_expect(main.boss_hit_flash == (tick >= 6 and tick <= 10),
				"boss flash starts with the hook spark and lasts 80 ms, tick %d" % tick)
			if tick < 6:
				_expect(foe.hp == 75 and main.spark_progress < 0.0,
					"hook damage precedes the rising spark at tick %d" % tick)
			elif tick == 6:
				_expect(is_zero_approx(main.spark_progress), "hook spark starts on the seventh drawing")
			if tick <= 6:
				_expect(is_equal_approx(main.punch_lead, mini(tick, 3) / 60.0),
					"hook animation advances through 50 ms of hit-stop at tick %d" % tick)
		if game.attack_count <= hit_frames.size():
			continue
		hit_frames.append(frame)
		hit_steps.append(game.hero.punch_step)
		spark_heights.append(main.spark.y - foe.pos.y)
		if hit_frames.size() == 4:
			break
		if game.attack_count < 3:
			_key(KEY_J, true)
	_key(KEY_J, false)
	_expect(hit_steps == [0, 1, 2, 0], "tapping J hits left, right, hook, left in the game scene")
	if hit_frames.size() == 4:
		var gaps := [hit_frames[1] - hit_frames[0], hit_frames[2] - hit_frames[1], hit_frames[3] - hit_frames[2]]
		_expect(gaps == [JAB_HIT_TICKS, CROSS_HIT_TICKS, 39], "ground punch gaps include hit-stop at 60 Hz, got %s" % [gaps])
		_expect(spark_heights[2] < spark_heights[0], "the hook places the hit spark higher")

	await _tap_key(KEY_P)
	var paused_lead: float = main.punch_lead
	var paused_spark: float = main.spark_progress
	for frame in 4:
		await physics_frame
	_expect(main.paused and main.punch_lead == paused_lead and main.spark_progress == paused_spark and paused_spark < 0.0,
		"pausing freezes both the straight punch animation and the pending spark")
	await _tap_key(KEY_P)

	# Tap during recovery so J is already released when the next hook lands.
	for attack in [5, 6]:
		for frame in 12:
			await physics_frame
		await _tap_key(KEY_J)
		for frame in 25:
			await physics_frame
			if game.attack_count >= attack:
				break
	if _expect(game.attack_count == 6 and game.hero.punch_step == 2, "the second hook sets up a buffered tap"):
		await _tap_key(KEY_J)
		for frame in 18:
			await physics_frame
		var footwork := game.hero.pos
		_key(KEY_A, true)
		for frame in 5:
			await physics_frame
		_key(KEY_A, false)
		_expect(game.hero.pos.x < footwork.x and not game.can_attack(), "step back during hook recovery")
		for frame in 18:
			await physics_frame
		_expect(game.can_attack() and game.attack_count == 6 and foe.hp == 30,
			"a tap during the hook freeze expires before the next chain")
		game.hero.facing = 1
	for latest: Key in [KEY_J, KEY_K]:
		for frame in 45:
			await physics_frame
		foe.pos = game.hero.pos + Vector2(42, 0)
		foe.hp = 120
		main.hit_stop = 0.05
		await _tap_key(KEY_K if latest == KEY_J else KEY_J)
		await _tap_key(latest)
		for frame in 5:
			await physics_frame
		var expected := "punch" if latest == KEY_J else "kick"
		_expect(game.hero.pose == expected, "the latest buffered tap wins during the freeze: %s" % expected)

	for latest: Key in [KEY_J, KEY_K]:
		for frame in 45:
			await physics_frame
		foe.pos = game.hero.pos + Vector2(42, 0)
		foe.hp = 120
		game.energy = 0  # With no bar, even overlapping taps keep their normal priority.
		var first := KEY_K if latest == KEY_J else KEY_J
		_key(first, true)
		_key(latest, true)
		await physics_frame
		_key(first, false)
		_key(latest, false)
		var expected := "punch" if latest == KEY_J else "kick"
		_expect(game.hero.pose == expected, "the latest tap wins within one physics tick: %s" % expected)

	await _kick_follow_up(game, foe, {1: KEY_J}, "punch", 81)
	await _kick_follow_up(game, foe, {2: KEY_J, 3: KEY_K}, "punch", 81)
	await _kick_follow_up(game, foe, {4: KEY_K, 5: KEY_J}, "kick", 72)
	await _kick_follow_up(game, foe, {10: KEY_K}, "kick", 72)
	await _kick_follow_up(game, foe, {11: KEY_J}, "punch", 81)
	await _kick_whiff(game, foe)
	await _kick_held(main, game, foe)
	await _kick_interrupted(game, foe)
	for chain in ["JKJ", "JKK", "KKK"]:
		await _knee_follow_up(main, game, foe, chain)
	await _spin_kick(main, game, foe)
	await _spin_kick(main, game, foe, 2)
	await _air_jab(main, game, foe)
	await _air_combo(main, game, foe)
	await _half_tick_hits(main, game, foe)
	await _charge_punch(main, game, foe)
	await _charge_after_missed_hook(game, foe)
	await _cancel_charge(game, foe)
	await _air_charge(main, game, foe)
	await _dash_punch(main, game, foe)
	game.energy = 24
	foe.pos = game.hero.pos + Vector2(42, 0)
	foe._recovery = 10.0
	foe.hp = 120
	await _tap_key(KEY_K)
	await _tap_key(KEY_J)
	for frame in 48:
		await physics_frame
	_expect(foe.hp == 81 and game.energy == 24, "non-overlapping K then J still combo with full bars")
	await _team_input(game, foe)
	await _team_key(game, foe)
	await _special_selection(main, game)
	for first: Key in [KEY_J, KEY_K]:
		await _overlapping_attacks(game, first, 0)
		await _overlapping_attacks(game, first, 3)
	for chain in ["JJJ", "JKJ", "JKK", "KKK"]:
		await _rapid_chain(game, chain)
	for interruption in ["miss", "block", "guard", "special", "reset"]:
		await _interrupt_rapid_chain(game, interruption)
	await _dodge_during_kick_stop(game, 4)
	await _dodge_during_kick_stop(game, 5)
	await _same_tick_dodge(game, true)
	await _same_tick_dodge(game, false)
	await _correct_finisher(game)
	await _dodge_queued_combo(game, JAB_HIT_TICKS)
	await _dodge_queued_combo(game, 8)
	await _shield_keys(main, game)
	await _defense_keys(main, game)
	await _hero_damage_feedback(main, game)
	await _dodge_keys(game)
	await _moving_charge(game)
	await _kick_during_full_charge(game)
	await _repeat_after_release(main, game)
	await _walk_hold_after_attack(game)
	await _air_hold_after_miss(game)
	await _jump_with_queued_punch(game)
	await _ultimate_direction(game)
	await _repeat_dodge(game)
	await _dash_jump(game)
	await _dash_strike_keys(game)
	await _early_dash_inputs(game)
	await _dodge_counter(game, KEY_K, 8)
	await _cancel_dodge_counter(main, game)
	await _dodge_window_end(game)
	await _early_kick_before_dodge(game)
	await _dodge_after_guard(game)
	await _frozen_keys(main, game)
	for follow_up: Key in [KEY_J, KEY_K, KEY_L]:
		await _grab_keys(game, follow_up)
		await _guard_counter(game, follow_up)
		await _dodge_counter(game, follow_up)
	await _grab_keys(game, KEY_L, true)
	await _grab_keys(game, KEY_L, true, true)
	await _kick_after_guard_cancel(game)
	await _parcel_keys(game)
	await _parcel_swing_keys(game)
	await _parcel_kick_keys(game)
	await _parcel_simultaneous_keys(game)
	await _charge_through_row(main, game)
	await _charge_last_pass(main, game, 60)
	await _charge_last_pass(main, game, 120)
	await _charge_last_pass(main, game, 60, true)

	# Let the audio mixer finish releasing the freed scene's voices.
	main.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("Punch combo input: %d failed" % failed)
	quit(1 if failed > 0 else 0)


func _restart() -> void:
	await _tap_key(KEY_R)
	await _tap_key(KEY_DOWN)
	await _tap_key(KEY_J)


func _fresh_encounter(game: Combat) -> Combat.Fighter:
	await _restart()
	# Let reset consume J and observe all keys released before walking.
	await physics_frame
	await physics_frame
	return await _ready_target(game)


func _rapid_chain(game: Combat, chain: String) -> void:
	var foe := await _fresh_encounter(game)
	if foe == null:
		return
	for button in chain:
		await _tap_key(KEY_J if button == "J" else KEY_K)
	# An extra early tap must not replace the finisher or start another attack.
	await _tap_key(KEY_K if chain.ends_with("J") else KEY_J)
	var middle := 45 if chain.begins_with("K") else JAB_HIT_TICKS
	var finish := middle + (CROSS_HIT_TICKS if chain == "JJJ" else 45)
	for tick in range(4, finish + 1):
		await physics_frame
		if tick == middle:
			_expect(game.attack_count == 2 and (game.hero.punch_step == 1 if chain == "JJJ" else game.hero.knee_kick),
				"rapid %s lands the second strike on tick %d" % [chain, middle])
		if tick == finish - 1:
			_expect(game.attack_count == 2, "rapid %s respects recovery" % chain)
	var expected_hp := {"JJJ": 75, "JKJ": 66, "JKK": 57, "KKK": 48}
	var hook := game.hero.pose == "punch" and game.hero.punch_step == 2
	_expect(foe.hp == expected_hp[chain] and (hook if chain.ends_with("J") else game.hero.spin_kick),
		"rapid %s lands the correct finisher on tick %d" % [chain, finish])
	for tick in 60:
		await physics_frame
	_expect(game.attack_count == 3, "rapid %s stops after three attacks" % chain)


func _interrupt_rapid_chain(game: Combat, interruption: String) -> void:
	var foe := await _fresh_encounter(game)
	if foe == null:
		return
	await _tap_key(KEY_J)
	await _tap_key(KEY_J)
	await _tap_key(KEY_K)
	var expected := 1
	match interruption:
		"miss", "block":
			expected = 2
			for tick in range(3, JAB_HIT_TICKS):
				await physics_frame
			if interruption == "miss":
				foe.pos.y += 100
			else:
				foe._style = "patrol"
				foe.pose = "idle"
				foe.facing = -1
				foe._recovery = 0.0
			await physics_frame
			_expect(foe.hp == 105 and (interruption == "miss" or foe.block_time > 0.0),
				"the cross does no damage on %s" % interruption)
		"guard":
			await _tap_key(KEY_SHIFT)
		"special":
			game.energy = 8
			await _hold_special(game, 1)
			_expect(game.power_time > 0.0 and game.hero.pose == "punch", "power clears queued hits but preserves the jab")
		"reset":
			await _restart()
			expected = 0
	for tick in 100:
		await physics_frame
	_expect(game.attack_count == expected, "%s cancels the rest of the rapid chain" % interruption)


func _same_tick_dodge(game: Combat, punch_first: bool) -> void:
	var foe := await _fresh_encounter(game)
	if foe == null:
		return
	await _tap_key(KEY_K)
	await _tap_key(KEY_A)
	_key(KEY_J if punch_first else KEY_A, true)
	_key(KEY_A if punch_first else KEY_J, true)
	await physics_frame
	_key(KEY_A, false)
	_key(KEY_J, false)
	await _tap_key(KEY_K)
	for tick in range(4, 46):
		await physics_frame
	if punch_first:
		_expect(game.hero.knee_kick and foe.hp == 72, "J before the second A in one tick is cancelled")
	else:
		_expect(game.hero.punch_step == 1 and foe.hp == 81, "J after the second A in one tick survives")
	for tick in 60:
		await physics_frame
	_expect(game.attack_count == 2, "same-tick dodge ordering leaves exactly one follow-up")


func _correct_finisher(game: Combat) -> void:
	var foe := await _fresh_encounter(game)
	if foe == null:
		return
	await _tap_key(KEY_J)
	await _tap_key(KEY_J)
	await _tap_key(KEY_K)
	for tick in range(3, 30):
		await physics_frame
	_expect(game.attack_count == 2 and foe.hp == 90, "the cross lands before the correction")
	await _tap_key(KEY_J)
	for tick in range(31, 46):
		await physics_frame
	_expect(game.attack_count == 3 and game.hero.punch_step == 2 and foe.hp == 75,
		"J after the cross replaces the queued spin with a hook")


func _dodge_during_kick_stop(game: Combat, kick_tick: int) -> void:
	var foe := await _fresh_encounter(game)
	if foe == null:
		return
	await _tap_key(KEY_K)
	await _tap_key(KEY_J)
	await _tap_key(KEY_A)
	await _tap_key(KEY_A)
	if kick_tick == 5:
		await physics_frame # Fourth and final frozen tick.
	await _tap_key(KEY_K)
	for tick in range(kick_tick + 1, 46):
		await physics_frame
	_expect(game.hero.knee_kick and game.attack_count == 2 and foe.hp == 72,
		"double tapping during kick hit-stop drops the old J and keeps the fresh K on tick %d" % kick_tick)
	for tick in 60:
		await physics_frame
	_expect(game.attack_count == 2, "the discarded J never fires after the knee")


func _dodge_queued_combo(game: Combat, dodge_tick: int) -> void:
	var foe := await _fresh_encounter(game)
	if foe == null:
		return
	await _tap_key(KEY_J)
	await _tap_key(KEY_J)
	await _tap_key(KEY_K)
	for tick in range(3, dodge_tick - 1):
		await physics_frame
	await _tap_key(KEY_A)
	await _tap_key(KEY_A)
	if dodge_tick == JAB_HIT_TICKS:
		_expect(game.hero.pose == "dodge" and game.attack_count == 1,
			"a double tap on the first legal tick dodges instead of executing the buffered cross")
	else:
		_expect(game.hero.pose != "dodge", "a double tap cannot shorten jab recovery")
	for tick in 55:
		await physics_frame
	_expect(game.attack_count == 1 and foe.hp == 105, "double tapping on tick %d discards both queued strikes" % dodge_tick)


func _shield_keys(main: Node, game: Combat) -> void:
	var foe := await _fresh_encounter(game)
	if foe == null:
		return
	await _tap_key(KEY_L)
	_key(KEY_SHIFT, true)
	await physics_frame
	_expect(game.grabbed == foe and game.grab_shield, "holding Shift after L braces the captive")
	var contact := foe.pos - Vector2(0, 90)
	game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": 100.0})
	await physics_frame
	_key(KEY_SHIFT, false)
	_expect(foe.hp == 110 and game.grabbed == null and game.hero.hp == 100, "the shield absorbs one box")
	_expect(main.impact == 0.0 and main.hit_stop == 0.0 and game.attack_count == 0,
		"an interception never triggers punch or kick feedback")
	_expect(game.throw_impacts.size() == 1 and game.throw_impacts[0].get("shield", false)
		and game.throw_impacts[0].pos == contact and game.throw_impacts[0].direction == -1,
		"the shield impact follows the incoming hit at the captive before knockback")


func _hero_damage_feedback(main: Node, game: Combat) -> void:
	var hurt := main.sound.get_node_or_null("hurt") as AudioStreamPlayer
	var chip := main.sound.get_node_or_null("guard_chip") as AudioStreamPlayer
	var lost := main.sound.get_node_or_null("lost") as AudioStreamPlayer
	var retry := main.sound.get_node_or_null("continue") as AudioStreamPlayer
	if not _expect(hurt != null and chip != null and lost != null and retry != null,
			"damage and continue cues exist"):
		return
	var ordinary_stop := 0.0
	for scenario in ["perfect", "direct", "noodles", "fatal", "fatal_guard"]:
		if await _fresh_encounter(game) == null:
			return
		# Fixed-rate simulation can outrun the audio mixer between encounters.
		hurt.stop()
		chip.stop()
		retry.stop()
		game.hero.hp = 3 if scenario in ["fatal", "fatal_guard"] else 50
		if scenario == "noodles":
			game.noodle_alley = game.hero.pos
		if scenario in ["perfect", "fatal_guard"]:
			_key(KEY_SHIFT, true)
		if scenario == "fatal_guard":
			for tick in 12:
				await physics_frame
		game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": 100.0})
		await physics_frame
		match scenario:
			"perfect":
				_key(KEY_SHIFT, false)
				_expect(game.perfect_guard and not hurt.playing and not chip.playing,
					"a perfect guard plays neither of the damage cues")
			"direct":
				ordinary_stop = main.hit_stop
				_expect(game.hero.hp == 40 and ordinary_stop > 0.0 and hurt.playing,
					"a direct hit freezes the fight and plays hurt")
			"noodles":
				_expect(game.hero.hp == 60 and main.hit_stop == ordinary_stop and hurt.playing,
					"same-step noodle healing preserves the direct hit sound and freeze")
				hurt.stop()
				await physics_frame
				_expect(main.hit_stop > 0.0 and not hurt.playing, "hit-stop does not replay hurt")
			"fatal", "fatal_guard":
				var guarded: bool = scenario == "fatal_guard"
				_key(KEY_SHIFT, false)
				_expect(game.state == "lost" and lost.playing and hurt.playing != guarded
					and chip.playing == guarded and not retry.playing,
					"the correct lethal cue stays audible when loss music starts: " + scenario)
				if guarded:
					_expect(main.hit_stop == 0.0 and main._shake() == 0.0 and main._damage != null
						and main._damage.blocked and main._damage.hp_before - main._damage.hp_after == 3,
						"fatal chip shows the last three HP without a hit-stop or shake")
					chip.stop()
					await physics_frame
					_expect(not chip.playing, "fatal chip does not repeat")
				await _tap_key(KEY_C)
				await physics_frame
				_expect(game.state == "fight" and not lost.playing and not hurt.playing and not chip.playing
					and main._damage == null
					and main.hit_stop == 0.0 and retry.playing and retry.bus == &"Combat",
					"C clears loss audio and hit-stop and plays the continue cue")


func _defense_keys(main: Node, game: Combat) -> void:
	if await _fresh_encounter(game) == null:
		return
	game.energy = 8
	await _tap_key(KEY_P)
	await physics_frame
	_expect(main.paused, "pause before testing I and L")
	await _tap_key(KEY_I)
	await _tap_key(KEY_L)
	await _tap_key(KEY_P)
	for frame in 6:
		await physics_frame
	_expect(not main.paused and game.grabbed == null and game.team_time < 0 and game.energy == 8,
		"tapping I and L while paused leaves no action on resume")
	main.sound.set_quiet(false)
	var chip := main.sound.get_node_or_null("guard_chip") as AudioStreamPlayer
	if chip != null:
		chip.stop()
	var origin := game.hero.pos
	_key(KEY_SHIFT, true)
	for frame in 15:
		await physics_frame
	_expect(game.hero.pose == "guard" and game.hero.pos == origin, "holding Shift alone guards in place")
	var hp := game.hero.hp
	game.station.projectiles.append({"pos": origin, "direction": -1, "remaining": 100.0})
	await physics_frame
	_expect(game.hero.hp == hp - 5 and game.guard_flash > 0 and not game.perfect_guard and main.impact == 0,
		"a late block halves box damage and shows guard feedback without a hurt flash")
	_expect(chip != null and chip.bus == &"Combat" and chip.playing and main.hit_stop == 0.0,
		"a late block plays guard_chip without freezing the fight")
	_key(KEY_SHIFT, false)
	await physics_frame
	_expect(game.hero.pose != "guard", "releasing Shift stops guarding")
	_key(KEY_A, true)
	_key(KEY_SHIFT, true)
	for frame in 5:
		await physics_frame
	_expect(game.hero.pose == "guard" and game.hero.pos == origin, "A plus Shift guards without dodging")
	_key(KEY_A, false)
	await _restart()
	for frame in 4:
		await physics_frame
	_key(KEY_SHIFT, false)
	await physics_frame
	_expect(game.started and game.hero.pose == "idle" and game.grabbed == null,
		"reset discards guard and ignores Shift held through restart")


func _early_dash_inputs(game: Combat) -> void:
	for key: Key in [KEY_J, KEY_K]:
		var foe := await _fresh_encounter(game)
		if foe == null:
			return
		await _tap_key(KEY_D)
		await _tap_key(KEY_D)
		for frame in 3:
			await physics_frame
		_key(key, true)
		await physics_frame
		if key == KEY_J:
			_key(key, false)
		for frame in 10:
			await physics_frame
		_expect(game.hero.pose == "dodge" and game.attack_count == 0, "early input cannot become a dash strike")
		foe.pos = game.hero.pos + Vector2(50, 0)
		await physics_frame
		await physics_frame
		_expect(game.attack_count == 1 and not game.hero.spin_kick and foe.hp == (105 if key == KEY_J else 96),
			"early input buffers a normal attack until the dash finishes")
		if key == KEY_K:
			for frame in 45:
				await physics_frame
			_key(key, false)
			_expect(game.attack_count == 2, "K held from early in the dash keeps repeating")


func _dash_strike_keys(game: Combat) -> void:
	for key: Key in [KEY_J, KEY_K]:
		var foe := await _fresh_encounter(game)
		if foe == null:
			return
		await _tap_key(KEY_D)
		await _tap_key(KEY_D)
		for frame in 8:
			await physics_frame
		foe.pos = game.hero.pos + Vector2(65, 0)
		_key(key, true)
		await physics_frame
		_expect(game.attack_count == 1 and foe.hp == (105 if key == KEY_J else 96),
			"a fresh attack during DD strikes immediately")
		for frame in 55:
			await physics_frame
		_key(key, false)
		for frame in 12:
			await physics_frame
		_expect(game.attack_count == (2 if key == KEY_J else 1), "dash J charges on hold while dash K stays single")

	var foe := await _fresh_encounter(game)
	if foe == null:
		return
	await _tap_key(KEY_D)
	await _tap_key(KEY_D)
	for frame in 8:
		await physics_frame
	foe.pos = game.hero.pos + Vector2(65, 0)
	await _tap_key(KEY_K)
	await _tap_key(KEY_SPACE)
	for frame in 24:
		if game.hero.height > 0.0:
			break
		await physics_frame
	_expect(foe.pose == "launched" and game.hero.height > 0, "jump follows dash kick through hit-stop")
	await _tap_key(KEY_J)
	_expect(foe.pose == "hurt" and foe.hp == 81, "the air jab catches the launched foe")


func _dodge_keys(game: Combat) -> void:
	for key: Key in [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT]:
		if await _fresh_encounter(game) == null:
			return
		var energy := game.energy
		await _tap_key(key)
		var origin := game.hero.pos
		for frame in 17:
			await physics_frame
		await _tap_key(key)
		for frame in 4:
			await physics_frame
		var sign_x := -1 if key in [KEY_A, KEY_LEFT] else 1
		_expect(game.hero.pose == "dodge" and (game.hero.pos.x - origin.x) * sign_x > 0,
			"two presses of %s 18 ticks apart dodge in that direction" % OS.get_keycode_string(key))
		_expect(game.energy == energy and game.dodge_counter_time == 0.0,
			"dodging without an incoming hit earns no energy or counter")
	if await _fresh_encounter(game) == null:
		return
	_key(KEY_A, true)
	for frame in 19:
		if frame == 4:
			_key(KEY_A, true, true)
		await physics_frame
		_expect(game.hero.pose != "dodge", "holding a direction with keyboard echo only walks")
	_key(KEY_A, false)
	await _tap_key(KEY_A)
	_expect(game.hero.pose != "dodge", "19 ticks between presses is too slow even with a short release")
	await _tap_key(KEY_D)
	await _tap_key(KEY_A)
	_expect(game.hero.pose != "dodge", "the opposite direction breaks a double tap")
	await _tap_key(KEY_LEFT)
	_expect(game.hero.pose != "dodge", "A and left arrow are different keys")
	await _tap_key(KEY_P)
	await physics_frame
	await _tap_key(KEY_P)
	await physics_frame
	await _tap_key(KEY_LEFT)
	_expect(game.hero.pose != "dodge", "pause clears the first tap")
	await _restart()
	await physics_frame
	await physics_frame
	await _tap_key(KEY_LEFT)
	_expect(game.hero.pose != "dodge", "restart clears the first tap")


func _moving_charge(game: Combat) -> void:
	var foe := await _fresh_encounter(game)
	if foe == null:
		return
	foe.pos = game.hero.pos + Vector2(350, 0)
	_key(KEY_D, true)
	await physics_frame
	var start := game.hero.pos.x
	_key(KEY_J, true)
	for frame in 12:
		await physics_frame
	_expect(absf(game.hero.pos.x - start - 69.0) < 0.1, "walking into held J keeps full speed from the jab")
	_key(KEY_D, false)
	for frame in 14:
		await physics_frame
	await _tap_key(KEY_A)
	await _tap_key(KEY_A)
	_expect(game.hero.pose == "dodge", "AA while charging dodges left")
	for frame in 16:
		await physics_frame
	_key(KEY_J, false)
	await physics_frame
	_expect(game.dashing and game.hero.facing == -1, "charge builds through AA and releases to the left")


func _hold_jab(game: Combat) -> Combat.Fighter:
	var first := await _fresh_encounter(game)
	if first == null:
		return null
	_key(KEY_J, true)
	for tick in 50:
		await physics_frame
	_expect(first.hp == 105 and game.attack_count == 1, "held J jabs once before the sweep")
	first._pose_time = 2.0
	first._recovery = 10.0
	return first


func _charge_through_row(main: Node, game: Combat) -> void:
	var first := await _hold_jab(game)
	if first == null:
		return
	var start := game.hero.pos
	first.pos = start + Vector2(55, 0)
	var middle := Combat.Fighter.new(start + Vector2(165, 0), 120, 1, -1)
	var last := Combat.Fighter.new(start + Vector2(310, 0), 120, 1, -1)
	game.enemies.append(middle)
	game.enemies.append(last)
	for foe: Combat.Fighter in [middle, last]:
		foe._pose_time = 2.0
		foe._recovery = 10.0
	var contacts := {1: 55, 4: 165, 9: 310}
	_key(KEY_J, false)
	for tick in range(1, 16):
		await physics_frame
		var label := "charged J release tick %d at 60 Hz" % tick
		_expect(first.hp == 60 and middle.hp == (120 if tick < 4 else 75) and last.hp == (120 if tick < 9 else 75),
			"%s hits each target once, got HP %d/%d/%d" % [label, first.hp, middle.hp, last.hp])
		if tick < 9:
			_expect(game.dashing and is_zero_approx(main.hit_stop) and is_zero_approx(main._shake()),
				"%s passes through without stopping or shaking" % label)
		if tick in contacts:
			_expect(main._hit_kind == StrikeInk.Hit.CHARGED and is_zero_approx(main.spark_progress)
					and absf(main._strike_spark.x - start.x - contacts[tick]) < 10.0,
				"%s starts charged fragments at the contact" % label)
		else:
			_expect(main.spark_progress > 0.0, "%s advances the previous fragments" % label)
		if tick == 9:
			_expect(not game.dashing and game.attack_count == 2 and is_equal_approx(game.hero.pos.x - start.x, 210.0)
					and main._shake() == 6.0, "release tick 9 finishes one 210 px punch with one heavy shake")
		if tick > 9:
			_expect((game.hero.pose_progress == 0.0) == (tick <= 14),
				"%s freezes only ticks 10–14 after the final hit" % label)


func _charge_last_pass(main: Node, game: Combat, rate: int, with_finisher := false) -> void:
	var first := await _hold_jab(game)
	if first == null:
		return
	var start := game.hero.pos
	first.pos = start + Vector2(280, 0)
	var last := Combat.Fighter.new(start + Vector2(310, 0), 120, 1, -1)
	if with_finisher:
		last._pose_time = 2.0
		game.enemies.append(last)
	var original_rate := Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = rate
	await physics_frame
	_key(KEY_J, false)
	# The same 280 px sweep contact falls on the last tick at 60 Hz and one tick earlier at 120 Hz.
	var contact := 9 if rate == 60 else 17
	var end := 9 if rate == 60 else 18
	var label := "280 px sweep at %d Hz%s" % [rate, " with 310 px finisher" if with_finisher else ""]
	for tick in range(1, end + ceili(0.2 * rate) + 2):
		await physics_frame
		_expect(first.hp == (105 if tick < contact else 60) and last.hp == (75 if with_finisher and tick >= end else 120),
			"%s tick %d hits each once, HP %d/%d" % [label, tick, first.hp, last.hp])
		if tick == contact:
			var target := 310 if with_finisher else 280
			_expect(main._hit_kind == StrikeInk.Hit.CHARGED and is_zero_approx(main.spark_progress)
					and absf(main.spark.x - start.x - target) < 1.0 and absf(main._strike_spark.x - start.x - target) < 10.0,
				"%s tick %d charged contact %.1f, fragments %.1f" % [label, tick, main.spark.x - start.x, main._strike_spark.x - start.x])
		if tick == end:
			_expect(not game.dashing and game.attack_count == 2 and is_equal_approx(game.hero.pos.x - start.x, 210.0),
				"%s finishes one 210 px dash on tick %d" % [label, tick])
		if not with_finisher or tick < end:
			_expect(is_zero_approx(main.hit_stop) and is_zero_approx(main._shake()),
				"%s tick %d should pass quietly, stop %.5f shake %.1f" % [label, tick, main.hit_stop, main._shake()])
		elif tick == end:
			_expect(is_equal_approx(main.hit_stop, 5.0 / 60.0) and main._shake() == 6.0,
				"%s starts one heavy impact on tick %d" % [label, tick])
		else:
			_expect((game.hero.pose_progress == 0.0) == (tick <= end + 5),
				"%s freezes only ticks 10–14, now tick %d" % [label, tick])
	Engine.physics_ticks_per_second = original_rate
	await physics_frame


func _kick_during_full_charge(game: Combat) -> void:
	for timing in ["held", "kick first", "release first", "jump", "dodge"]:
		var foe := await _fresh_encounter(game)
		if foe == null:
			return
		game.energy = 24
		_key(KEY_J, true)
		for frame in 50:
			await physics_frame
		if timing == "jump":
			await _tap_key(KEY_SPACE)
		elif timing == "dodge":
			await _tap_key(KEY_D)
			await _tap_key(KEY_D)
			for frame in 7:
				await physics_frame
		foe.pos = game.hero.pos + Vector2(200, 0)
		var launch := game.hero.pos.x
		if timing == "release first":
			_key(KEY_J, false)
		_key(KEY_K, true)
		if timing not in ["kick first", "release first"]:
			await physics_frame
		if timing != "release first":
			_key(KEY_J, false)
		for frame in 65:
			await physics_frame
		_expect(game.attack_count == 2 and foe.hp == 60 and game.hero.pos.x > launch,
			"%s: K cannot replace the full punch or repeat after release (attacks %d, HP %d, travel %.1f)" % [
				timing, game.attack_count, foe.hp, game.hero.pos.x - launch])
		_key(KEY_K, false)
		await _tap_key(KEY_K)
		_expect(game.attack_count == 3 and game.hero.pose == "kick",
			"%s: a fresh K kicks after discharge (attacks %d, pose %s)" % [timing, game.attack_count, game.hero.pose])


func _repeat_after_release(main: Node, game: Combat) -> void:
	for frozen in [false, true]:
		var foe := await _fresh_encounter(game)
		if foe == null:
			return
		_key(KEY_J, true)
		for frame in 50:
			await physics_frame
		if frozen:
			main.hit_stop = 0.05
		_key(KEY_J, false)
		_key(KEY_J, true)
		for frame in 55:
			await physics_frame
		_key(KEY_J, false)
		for frame in 20:
			await physics_frame
		_expect(game.attack_count == 2 and foe.hp == 60,
			"pressing J again in the release tick preserves one charged hit (frozen=%s)" % frozen)


func _jump_with_queued_punch(game: Combat) -> void:
	for timing in ["hit-stop", "takeoff", "released", "kick"]:
		var foe := await _fresh_encounter(game)
		if foe == null:
			return
		await _tap_key(KEY_K if timing == "hit-stop" else KEY_J)
		for tick in range(1, 18):
			if tick == 1 and timing != "takeoff":
				_key(KEY_J, true)
			if tick == 4 and timing == "released":
				_key(KEY_J, false)
			if timing == "kick" and tick in [5, 6]:
				_key(KEY_K, tick == 5)
			await physics_frame
		if timing == "takeoff":
			_key(KEY_J, true)
		await _tap_key(KEY_SPACE)
		_expect(game.hero.height > 0 and foe.hp < 120, "jump after a grounded hit during %s" % timing)
		for frame in 65:
			await physics_frame
		_expect(game.attack_count == 1, "jump drops the queued ground attack during %s" % timing)
		foe.pos = game.hero.pos + Vector2(72, 0)
		var hp := foe.hp
		_key(KEY_J, false)
		for frame in 25:
			await physics_frame
		if timing in ["released", "kick"]:
			_expect(game.attack_count == 1 and foe.hp == hp, "jump cannot restore J after %s" % timing)
		else:
			_expect(game.attack_count == 2 and foe.hp == hp - 45, "jump preserves J held since %s" % timing)


func _air_hold_after_miss(game: Combat) -> void:
	for miss in ["kick", "hook"]:
		var foe := await _fresh_encounter(game)
		if foe == null:
			return
		if miss == "hook":
			await _tap_key(KEY_J)
			await _tap_key(KEY_J)
			for frame in 24:
				await physics_frame
		foe.pos.y -= 120
		await _tap_key(KEY_K if miss == "kick" else KEY_J)
		for frame in 30:
			if game.attack_count == (1 if miss == "kick" else 3) and game.can_jump():
				break
			await physics_frame
		await _tap_key(KEY_SPACE)
		_expect(game.hero.height > 0 and not game.can_attack(), "jump during missed %s recovery" % miss)
		var attacks := game.attack_count
		_key(KEY_J, true)
		for frame in 42:
			await physics_frame
		foe.pos = game.hero.pos + Vector2(200, 0)
		var hp := foe.hp
		var launch := game.hero.pos.x
		_key(KEY_J, false)
		for frame in 15:
			await physics_frame
		_expect(game.attack_count == attacks + 1 and foe.hp == hp - 45 and game.hero.pos.x > launch,
			"held J starts charging in the air during missed %s recovery" % miss)


func _walk_hold_after_attack(game: Combat) -> void:
	for cleared in [false, true]:
		var foe := await _fresh_encounter(game)
		if foe == null:
			return
		foe.pos.y = game.hero.pos.y - 160
		if cleared:
			game.enemies.clear()
			game.station.active = false
			game.state = "clear"
		else:
			await _tap_key(KEY_K)
		_key(KEY_A, true)
		await physics_frame
		_key(KEY_J, true)
		for frame in 55:
			await physics_frame
		_key(KEY_J, false)
		await physics_frame
		_key(KEY_A, false)
		_expect(game.dashing and game.hero.facing == -1,
			"walking J charges after clearing the street" if cleared else "held J survives a missed kick recovery")


func _ultimate_direction(game: Combat) -> void:
	for direction in [-1, 1]:
		for neutral in [false, true]:
			if await _fresh_encounter(game) == null:
				return
			game.energy = 24
			game.hero.facing = -direction
			var key := KEY_A if direction < 0 else KEY_D
			_key(KEY_I, true)
			for frame in 55:
				await physics_frame
			_key(key, true)
			if neutral:
				await physics_frame
				_key(key, false)
			_key(KEY_I, false)
			if not neutral:
				_key(key, false)
			var origin := game.hero.pos.x
			for frame in 18:
				await physics_frame
			_expect(game.super_kind == "ultimate" and game.hero.facing == direction and (game.hero.pos.x - origin) * direction > 0,
				"ultimate follows release direction %d, neutral %s" % [direction, neutral])


func _dash_jump(game: Combat) -> void:
	for delay in [0, 5, 18, 24]:
		for key: Key in [KEY_A, KEY_D]:
			if await _fresh_encounter(game) == null:
				return
			var direction := -1 if key == KEY_A else 1
			# Keep the full dash jump away from either edge of the captured view.
			game.hero.pos.x = game.station.arena_left + game.station.VIEW_WIDTH * 0.5
			await _tap_key(key)
			_key(key, true)
			for frame in delay:
				await physics_frame
			_key(key, false)
			await _tap_key(KEY_SPACE)
			await physics_frame
			_expect(game.hero.height > 0.0, "jump takes off immediately after %d dash ticks" % delay)
			var start := game.hero.pos.x
			for frame in 10:
				await physics_frame
			var travel := (game.hero.pos.x - start) * direction
			if delay == 24:
				_expect(is_zero_approx(travel), "a late stationary jump has no dash momentum")
				continue
			_expect(travel > 105.0 and travel < 115.0, "dash jump carries speed after key release, got %f" % travel)
			_expect(game.hero.invuln <= 0.0, "airborne momentum does not grant dodge immunity")
			if delay == 5:
				var reverse := KEY_D if direction < 0 else KEY_A
				start = game.hero.pos.x
				await _tap_key(reverse)
				_expect((game.hero.pos.x - start) * direction < 0.0, "opposite input brakes and turns")
			else:
				start = game.hero.pos.x
				await _tap_key(KEY_J)
				_expect(game.hero.pose == "punch" and (game.hero.pos.x - start) * direction > 10.0,
					"an air jab keeps dash speed")
			for frame in 40:
				await physics_frame
			start = game.hero.pos.x
			await physics_frame
			_expect(game.hero.height == 0.0 and game.hero.pos.x == start, "landing stops dash momentum")


func _repeat_dodge(game: Combat) -> void:
	if await _fresh_encounter(game) == null:
		return
	await _tap_key(KEY_A)
	await _tap_key(KEY_A)
	for frame in 27:
		await physics_frame
	await _tap_key(KEY_D)
	await _tap_key(KEY_D)
	for frame in 3:
		_expect(game.hero.pose != "dodge", "early DD respects cooldown")
		await physics_frame
	await physics_frame
	_expect(game.hero.pose == "dodge" and game.hero.facing == 1, "DD shortly before cooldown ends is remembered")
	# A double tap too early in cooldown must not trigger a late dodge.
	for frame in 19:
		await physics_frame
	await _tap_key(KEY_A)
	await _tap_key(KEY_A)
	for frame in 15:
		await physics_frame
		_expect(game.hero.pose != "dodge", "expired AA does not fire after cooldown")


func _dodge_box(game: Combat) -> Combat.Fighter:
	var foe := await _fresh_encounter(game)
	if foe == null:
		return null
	var hp := game.hero.hp
	var energy := game.energy
	await _tap_key(KEY_A)
	game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": 100.0})
	await _tap_key(KEY_A)
	_expect(game.hero.pose == "dodge" and game.hero.facing == -1 and foe.pos.x > game.hero.pos.x and
		game.hero.hp == hp and game.station.projectiles.is_empty(), "double A dodges the box with a foe behind")
	_expect(game.energy == energy + 1 and is_equal_approx(game.dodge_counter_time, 0.45),
		"dodging the box on the first tick earns one energy and a 0.45 second counter")
	return foe


func _cancel_dodge_counter(main: Node, game: Combat) -> void:
	for cancel: Key in [KEY_P, KEY_R]:
		if await _dodge_box(game) == null:
			return
		main.hit_stop = 0.05
		await _tap_key(KEY_J)
		if cancel == KEY_R:
			await _restart()
		else:
			await _tap_key(cancel)
		await physics_frame
		if cancel == KEY_P:
			_expect(main.paused, "pause interrupts the buffered dodge counter")
			await _tap_key(KEY_P)
		else:
			_expect(game.started and game.dodge_counter_time == 0.0, "restart clears the dodge counter")
		for frame in 30:
			await physics_frame
		_expect(not main.paused and game.attack_count == 0, "no delayed counter after %s" % OS.get_keycode_string(cancel))


func _early_kick_before_dodge(game: Combat) -> void:
	var foe := await _fresh_encounter(game)
	if foe == null:
		return
	await _tap_key(KEY_D)
	await _tap_key(KEY_D)
	await _tap_key(KEY_K)
	game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": 100.0})
	for frame in 16:
		await physics_frame
	_expect(game.dodge_counter_time > 0.0 and game.attack_count == 0,
		"a kick tapped before the dodge succeeds cannot spend the counter or block the next input")
	await _tap_key(KEY_J)
	_expect(game.hero.pose == "punch" and foe.hp == 97, "the fresh J wins after a pre-contact K")


func _dodge_window_end(game: Combat) -> void:
	for jump in [false, true]:
		if await _dodge_box(game) == null:
			return
		for frame in (17 if jump else 26):
			await physics_frame
		if jump:
			await _tap_key(KEY_SPACE)
			await physics_frame
			_expect(game.hero.height > 0.0 and game.dodge_counter_time == 0.0, "jump closes the ground counter")
		else:
			_expect(game.dodge_counter_time > 0.0, "one tick remains on the visible prompt")
		await _tap_key(KEY_J)
		await physics_frame
		_expect(game.attack_count == 1 and game.hero.pose == "punch",
			"a fresh J still works in the air or on the last visible counter tick")


func _dodge_counter(game: Combat, key: Key, delay := 0) -> void:
	var foe := await _dodge_box(game)
	if foe == null:
		return
	# The counter takes priority even once the moving spin becomes available.
	for frame in delay:
		await physics_frame
	var origin := game.hero.pos
	await _tap_key(key)
	_expect(game.hero.pos == origin and game.hero.facing == 1 and game.hero.pose != "dodge",
		"%s immediately stops the dodge and turns toward the foe" % OS.get_keycode_string(key))
	match key:
		KEY_J:
			_expect(foe.hp == 97 and game.hero.pose == "punch", "dodge counter J hits for 23")
		KEY_K:
			_expect(foe.hp == 84 and game.hero.pose == "kick", "dodge counter K hits for 36")
		KEY_L:
			_expect(game.grabbed == foe and foe.hp == 120, "dodge counter L grabs the light foe")


func _dodge_after_guard(game: Combat) -> void:
	for perfect in [false, true]:
		if await _fresh_encounter(game) == null:
			return
		if perfect:
			game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": 100.0})
		_key(KEY_SHIFT, true)
		await physics_frame
		_expect(game.hero.pose == "guard" and game.perfect_guard == perfect, "guard before double tapping")
		_key(KEY_SHIFT, false)
		if perfect:
			await physics_frame
			_expect(game.counter_time > 0, "release Shift inside the counter window")
		await _tap_key(KEY_A)
		await _tap_key(KEY_A)
		_expect(game.hero.pose == "dodge", "AA dodges inside the perfect guard counter window" if perfect
			else "the first A counts on the same tick as Shift release")


func _frozen_keys(main: Node, game: Combat) -> void:
	var foe := await _fresh_encounter(game)
	if foe == null:
		return
	main.hit_stop = 0.05
	await _tap_key(KEY_L)
	for frame in 4:
		await physics_frame
	_expect(game.grabbed == foe, "a short L tap during hit-stop grabs when play resumes")
	if await _fresh_encounter(game) == null:
		return
	var origin := game.hero.pos
	main.hit_stop = 0.05
	await _tap_key(KEY_A)
	await _tap_key(KEY_A)
	for frame in 6:
		await physics_frame
	_expect(game.hero.pose == "dodge" and game.hero.pos.x < origin.x,
		"a double tap during hit-stop keeps the dodge direction")


func _guard_counter(game: Combat, follow_up: Key) -> void:
	var foe := await _fresh_encounter(game)
	if foe == null:
		return
	var hp := game.hero.hp
	game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": 100.0})
	_key(KEY_SHIFT, true)
	await physics_frame
	_expect(game.perfect_guard and game.hero.hp == hp, "a fresh Shift blocks the incoming box perfectly")
	await _tap_key(follow_up)
	_key(KEY_SHIFT, false)
	match follow_up:
		KEY_J:
			_expect(foe.hp == 105, "J immediately counters while Shift remains held")
		KEY_K:
			_expect(foe.hp == 96, "K immediately counters while Shift remains held")
		KEY_L:
			_expect(game.grabbed == foe, "L immediately grabs while Shift remains held")


func _kick_after_guard_cancel(game: Combat) -> void:
	var foe := await _fresh_encounter(game)
	if foe == null:
		return
	game.energy = 24
	_key(KEY_J, true)
	for frame in 55:
		await physics_frame
	await _tap_key(KEY_SHIFT)
	await physics_frame
	await _tap_key(KEY_K)
	_expect(game.hero.pose == "kick" and not game.hero.knee_kick and not game.hero.spin_kick
			and foe.hp == 81 and game.energy == 24,
		"after Shift cancels charge, a fresh K kicks normally while J stays held")
	_key(KEY_J, false)


func _parcel_keys(game: Combat) -> void:
	var foe := await _fresh_encounter(game)
	if foe == null:
		return
	game.hero.pos = game.cargo_pos - Vector2(65, 0)
	foe.pos = game.cargo_pos + Vector2(215, 0)
	var start := game.cargo_pos
	# Releasing down before the next tick must not turn pickup into a push.
	_key(KEY_S, true)
	_key(KEY_L, true)
	_key(KEY_S, false)
	for frame in 6:
		await physics_frame
	_key(KEY_L, false)
	_expect(game.carrying_parcel and game.cargo_pos == start and not game.cargo_has_top, "down + L takes the top without kicking the pile")
	await _tap_key(KEY_L)
	for frame in 35:
		await physics_frame
	_expect(foe.hp == 104 and game.cargo_pos == start, "a fresh L throws only the loose parcel")

	for attack: Key in [KEY_J, KEY_K]:
		for grab_first in [false, true]:
			foe = await _fresh_encounter(game)
			if foe == null:
				return
			game.hero.pos = game.cargo_pos - Vector2(65, 0)
			foe.pos = game.cargo_pos + Vector2(215, 0)
			_key(KEY_S, true)
			await _tap_key(KEY_L)
			_key(KEY_S, false)
			await physics_frame
			_expect(game.carrying_parcel, "a parcel is ready before simultaneous input")
			_key(KEY_L if grab_first else attack, true)
			_key(attack if grab_first else KEY_L, true)
			await physics_frame
			_key(attack, false)
			_key(KEY_L, false)
			await physics_frame
			await physics_frame
			var pose := "kick" if attack == KEY_K else "punch"
			_expect(game.hero.pose == pose and game.parcel_direction == 0 and game.parcel_pos != Vector2.ZERO,
				"%s drops the parcel even with L, grab first %s" % [pose, grab_first])


func _grab_keys(game: Combat, follow_up: Key, reverse := false, release_early := false) -> void:
	var foe := await _fresh_encounter(game)
	if foe == null:
		return
	game.energy = 24
	_key(KEY_L, true)
	for frame in 6:
		await physics_frame
	_key(KEY_L, false)
	await physics_frame
	if not _expect(game.grabbed == foe and game.hero.pose == "grab" and foe.hp == 120, "one L press grabs without throwing"):
		return
	if reverse:
		_key(KEY_A, true)
	_key(follow_up, true)
	if release_early:
		_key(KEY_A, false)
	await physics_frame
	if reverse and not release_early:
		_key(KEY_A, false)
	_expect(game.grabbed == null and game.energy == 24, "a grab follow-up releases immediately even with full bars")
	match follow_up:
		KEY_J:
			_expect(foe.hp == 105 and game.hero.knee_kick, "L then J releases with a knee")
		KEY_K:
			_expect(foe.hp == 96 and game.hero.pose == "kick" and not game.hero.knee_kick,
				"L then K releases with a kick")
		KEY_L:
			_key(KEY_L, false)
			_expect(foe.hp == 90 and game.hero.pose == "throw", "a second L throws the grabbed enemy")
			for frame in 30:
				await physics_frame
			if release_early:
				_expect(foe.pos.x < game.hero.pos.x, "releasing back before the next physics tick keeps the reverse throw")
			else:
				_expect(foe.pos.x < game.hero.pos.x if reverse else foe.pos.x > game.hero.pos.x,
					"holding back reverses the throw" if reverse else "default throw goes forward")
			return
	var attacks := game.attack_count
	for frame in 70:
		await physics_frame
	_key(follow_up, false)
	for frame in 24:
		await physics_frame
	_expect(game.attack_count == attacks, "holding a grab follow-up cannot auto-kick or charge a punch")


func _hold_special(game: Combat, ticks: int) -> void:
	var energy := game.energy
	_key(KEY_I, true)
	for frame in ticks:
		await physics_frame
	_expect(game.energy == energy and game.team_time < 0 and game.super_time < 0,
		"holding I for %d ticks never fires before release" % ticks)
	_key(KEY_I, false)
	await physics_frame


func _power_during_hit_stop(main: Node, game: Combat) -> void:
	for guard_first in [true, false]:
		var foe := await _fresh_encounter(game)
		if foe == null:
			return
		game.energy = 16
		game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": 100.0})
		main.hit_stop = 3.0 / 60.0
		_key(KEY_I, true)
		if guard_first:
			_key(KEY_SHIFT, true)
		_key(KEY_I, false)
		if not guard_first:
			_key(KEY_SHIFT, true)
		_key(KEY_SHIFT, false)
		for frame in 3:
			await physics_frame
		_expect(game.energy == 8 and game.power_time == 6.0 and not game.perfect_guard,
			"power spends once during hit-stop without advancing combat")
		await physics_frame
		_expect(game.perfect_guard and game.hero.hp == game.hero.max_hp,
			"Shift tapped on either side of I release still parries on the first live tick")
		await _tap_key(KEY_J)
		_expect(foe.hp == 97, "the newly powered guard counter still connects")


func _power_held_keys(game: Combat) -> void:
	for key: Key in [KEY_J, KEY_K, KEY_SPACE]:
		if await _fresh_encounter(game) == null:
			return
		game.energy = 16
		_key(KEY_I, true)
		_key(key, true)
		_key(KEY_I, false)
		for frame in 50:
			await physics_frame
		_expect(game.energy == 8 and game.attack_count == 0 and game.hero.height == 0.0 and not game.dashing,
			"holding %s through power must not replay an action" % OS.get_keycode_string(key))
		# A release and the next press may arrive between physics ticks.
		_key(key, false)
		await _tap_key(key)
		_expect(game.hero.height > 0.0 if key == KEY_SPACE else game.attack_count == 1,
			"fresh %s immediately works after release" % OS.get_keycode_string(key))


func _power_in_motion(main: Node, game: Combat) -> void:
	if await _fresh_encounter(game) == null:
		return
	game.energy = 24
	_key(KEY_I, true)
	await physics_frame
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_key(KEY_I, false)
	await physics_frame
	_expect(main.paused and game.energy == 24 and game.power_time == 0.0, "focus loss cancels I")
	await _tap_key(KEY_P)
	await physics_frame
	await _tap_key(KEY_SPACE)
	var height := game.hero.height
	await _hold_special(game, 1)
	_expect(game.energy == 16 and game.power_time > 0.0 and game.hero.height > height and game.hero.pose == "jump",
		"an airborne tap boosts without replacing the rising jump")
	for frame in 45:
		await physics_frame
	_expect(game.hero.height == 0.0 and game.attack_count == 0, "a powered jump lands normally")
	game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": 100.0})
	await physics_frame
	var hp := game.hero.hp
	var progress := game.hero.pose_progress
	await _hold_special(game, 0)
	_expect(hp < game.hero.max_hp and game.energy == 8 and game.hero.pose == "hurt" and
		game.hero.pose_progress == progress and main.hit_stop > 0.0 and main.impact > 0.0,
		"refreshing during a real hit leaves hurt, freeze and impact intact")


func _special_selection(main: Node, game: Combat) -> void:
	await _power_in_motion(main, game)
	await _power_held_keys(game)
	await _power_during_hit_stop(main, game)
	var target := await _fresh_encounter(game)
	if target == null:
		return
	target.hp = 1
	game.energy = 8
	_key(KEY_D, true)
	_key(KEY_I, true)
	_key(KEY_I, false)
	await physics_frame
	_key(KEY_D, false)
	for frame in 16:
		await physics_frame
	_expect(game.energy == 0 and game.super_time < 0 and target.hp == 1 and main.station_view.bursts.is_empty(),
		"a same-tick I tap while moving spends one bar without hitting a one-HP target")

	for guarding in [true, false]:
		if await _fresh_encounter(game) == null:
			return
		game.energy = 16
		if guarding:
			_key(KEY_SHIFT, true)
		else:
			main.hit_stop = 0.09
		await physics_frame
		await _tap_key(KEY_I)
		await physics_frame
		_key(KEY_SHIFT, false)
		_expect(game.power_time > 0 and game.energy == 8 and (not guarding or game.hero.pose == "guard"),
			"release I once during guard or hit-stop")

	if await _fresh_encounter(game) == null:
		return
	game.energy = 24
	_key(KEY_I, true)
	for frame in 30:
		await physics_frame
	await _tap_key(KEY_P)
	await physics_frame
	_expect(main.paused, "pause during special selection")
	await _tap_key(KEY_P)
	await physics_frame
	_key(KEY_I, false)
	await physics_frame
	_expect(not main.paused and game.energy == 24 and game.team_time < 0 and game.super_time < 0 and game.power_time == 0,
		"pause cancels a held I even when released after resume")
	await _tap_key(KEY_I)
	await physics_frame
	_expect(game.energy == 16 and game.power_time > 0 and game.team_time < 0,
		"a fresh tap starts at one bar even with three available")

	# At 60 Hz the second and third tiers begin on ticks 24 and 54.
	await _special_release(game, 24, 23, 16, "power")
	await _special_release(game, 24, 53, 8, "team")
	await _special_release(game, 24, 54, 0, "ultimate")
	await _special_release(game, 23, 72, 7, "team")
	await _special_release(game, 15, 72, 7, "power")

	if await _fresh_encounter(game) == null:
		return
	game.energy = 24
	_key(KEY_I, true)
	await physics_frame
	_key(KEY_A, true)
	await physics_frame
	_key(KEY_I, false)
	_key(KEY_A, false)
	await physics_frame
	_expect(game.energy == 16 and game.power_time > 0 and game.super_time < 0,
		"turning around after pressing I still activates power")


func _special_release(game: Combat, energy: int, ticks: int, remaining: int, expected: String) -> void:
	if await _fresh_encounter(game) == null:
		return
	game.energy = energy
	await _hold_special(game, ticks)
	var fired := "none"
	if game.team_time >= 0:
		fired = "team"
	elif game.super_time >= 0:
		fired = game.super_kind
	elif game.power_time > 0:
		fired = "power"
	_expect(game.energy == remaining and fired == expected,
		"%d energy, %d ticks: expected %s with %d left, got %s with %d" % [
			energy, ticks, expected, remaining, fired, game.energy])


func _team_key(game: Combat, foe: Combat.Fighter) -> void:
	for frame in 45:
		await physics_frame
	foe._recovery = 10.0
	foe.hp = 500
	game.energy = 7
	var before := game.attack_count
	await _tap_key(KEY_I)
	await physics_frame
	_expect(game.team_time < 0 and game.super_time < 0 and game.energy == 7 and game.power_time == 0 and game.attack_count == before,
		"I with less than one bar does nothing")
	game.energy = 24
	await _hold_special(game, 24)
	_expect(game.team_time >= 0 and game.energy == 8, "releasing at 0.4 seconds spends two of three bars")
	_key(KEY_I, true)
	for frame in 140:
		await physics_frame
	_key(KEY_K, true)
	_key(KEY_SPACE, true)
	for frame in 30:
		await physics_frame
	_expect(game.attack_count == before, "holding K through the end of I does not kick")
	_expect(game.hero.height == 0, "holding Space through the end of I does not jump")
	_key(KEY_K, false)
	_key(KEY_SPACE, false)
	_key(KEY_I, true, true)
	await physics_frame
	_key(KEY_I, false)
	await physics_frame
	_expect(game.team_time < 0 and game.super_time < 0 and game.energy == 8 and foe.hp == 350,
		"holding I through the cinematic hits the elite once and keeps the remaining bar")


func _overlapping_attacks(game: Combat, first: Key, gap: int) -> void:
	var foe := await _fresh_encounter(game)
	if foe == null:
		return
	game.energy = 24
	var second := KEY_K if first == KEY_J else KEY_J
	_key(first, true)
	if gap > 0:
		await physics_frame
		_expect(foe.hp == (105 if first == KEY_J else 96), "full bars never delay the first strike")
		for frame in gap - 1:
			await physics_frame
	_key(second, true)
	await physics_frame
	_key(first, false)
	_key(second, false)
	_expect(game.energy == 24 and game.team_time < 0 and game.attack_count == 1,
		"overlapping J and K %d ticks apart attack without summoning" % gap)
	if gap == 0:
		_expect(foe.hp == (105 if second == KEY_J else 96), "the latest simultaneous key wins with full bars")


func _team_input(game: Combat, foe: Combat.Fighter) -> void:
	# Finish the preceding combo before the cinematic freezes recovery.
	for frame in 30:
		if game.can_attack():
			break
		await physics_frame
	foe.elite = true
	foe.hp = 500
	foe._recovery = 10.0
	game.energy = 24
	var before := game.attack_count
	await _hold_special(game, 30)
	_expect(game.energy == 8 and game.attack_count == before, "I spends two bars without a normal attack")
	var origin := game.hero.pos
	var target := foe.pos
	var hp := game.hero.hp
	game.station.projectiles.append({"pos": origin, "direction": -1, "remaining": 100.0})
	_key(KEY_A, true)
	for frame in 20:
		await physics_frame
	_key(KEY_A, false)
	_expect(game.hero.pos == origin and foe.pos == target and game.hero.hp == hp,
		"the cinematic freezes the fight and protects the hero from an incoming box")
	await _tap_key(KEY_P)
	await physics_frame
	var paused_at := game.team_time
	for frame in 24:
		await physics_frame
	_expect(paused_at > 0.0 and game.team_time == paused_at, "pause freezes an active summon")
	await _tap_key(KEY_P)
	for frame in 65:
		await physics_frame
	_expect(foe.hp == 500, "the team winds up before impact")
	for frame in 20:
		await physics_frame
	_expect(foe.hp < 500 and game.team_time >= 0, "the team hits before the cinematic ends")
	for frame in 40:
		await physics_frame
	await _tap_key(KEY_I)
	for frame in 9:
		await physics_frame
	_expect(game.team_time < 0, "I tapped during the cinematic cannot queue another summon")
	_expect(game.energy == 8 and game.attack_count == before, "the first cinematic consumes only two bars")
	game.energy = 16
	await _hold_special(game, 30)
	_expect(game.energy == 0 and game.attack_count == before, "a fresh I calls the team again")
	# Tap close enough to the end that an ordinary attack or jump buffer would survive.
	for frame in 140:
		await physics_frame
	_expect(game.team_time >= 0, "the second cinematic is still running near 2.5 seconds")
	await _tap_key(KEY_K)
	await _tap_key(KEY_J)
	await _tap_key(KEY_SPACE)
	for frame in 16:
		await physics_frame
	_expect(game.team_time < 0 and game.attack_count == before and game.hero.height == 0,
		"attacks and jumps during the cinematic do not queue for the first playable frame")
	await _tap_key(KEY_J)
	_expect(game.attack_count == before + 1, "a fresh punch works after the cinematic")


func _kick_follow_up(game: Combat, foe: Combat.Fighter, taps: Dictionary, pose: String, hp: int) -> void:
	game.energy = 0
	# The last priority check can leave a confirmed K chain open past recovery.
	for frame in 65:
		await physics_frame
	foe.pos = game.hero.pos + Vector2(42, 0)
	foe.hp = 120
	foe._recovery = 10.0
	var before_kick := game.attack_count
	await _tap_key(KEY_K)
	if not _expect(game.attack_count == before_kick + 1 and foe.hp == 96 and
			not game.hero.knee_kick and not game.hero.spin_kick,
			"K hits and starts its hit-stop"):
		return
	for frame in range(1, 45):
		if taps.has(frame):
			await _tap_key(taps[frame])
		else:
			await physics_frame
	_expect(game.attack_count == before_kick + 1, "the queued %s waits for K recovery" % pose)
	await physics_frame
	_expect(game.attack_count == before_kick + 2 and game.hero.pose == pose and foe.hp == hp,
			"the first tap on frame %d lands a %s on the first legal frame" % [taps.keys().front(), pose])
	if pose == "punch":
		_expect(game.hero.punch_step == 1, "buffered KJ lands a right cross")
	else:
		_expect(game.hero.knee_kick and not game.hero.spin_kick, "buffered KK lands a knee")
	for frame in 45:
		await physics_frame
	if pose == "kick" and taps.size() == 2:
		_expect(game.attack_count == before_kick + 3 and game.hero.punch_step == 2 and foe.hp == 57,
			"fast KKJ finishes with a hook")
		for frame in 45:
			await physics_frame
	else:
		_expect(game.attack_count == before_kick + 2, "the released %s fires exactly once" % pose)


func _kick_whiff(game: Combat, foe: Combat.Fighter) -> void:
	game.energy = 0
	for frame in 45:
		await physics_frame
	foe.pos = game.hero.pos + Vector2(42, 100)
	foe._recovery = 10.0
	var before_kick := game.attack_count
	var hp := foe.hp
	await _tap_key(KEY_K)
	await _tap_key(KEY_J)
	for frame in 49:
		await physics_frame
	_expect(game.attack_count == before_kick + 1 and foe.hp == hp,
			"an early tap after a whiff still expires during recovery")
	_expect(not game.can_attack(), "missed kick cannot recover before tick 51")
	await physics_frame
	_expect(game.can_attack() and game.attack_count == before_kick + 1, "whiff recovers at tick 51 without auto-attacking")


func _kick_held(main: Node, game: Combat, foe: Combat.Fighter) -> void:
	game.energy = 0
	for frame in 45:
		await physics_frame
	foe.pos = game.hero.pos + Vector2(42, 0)
	foe.hp = 120
	foe._recovery = 10.0
	var before_kick := game.attack_count
	_key(KEY_K, true)
	for frame in 45:
		await physics_frame
		if frame < 6:
			_expect(foe.hp == 96 and main.spark_progress < 0.0 and is_zero_approx(main._shake()),
				"K deals damage before the shoe reaches full extension")
		elif frame == 6:
			_expect(is_zero_approx(main.spark_progress) and main.boss_hit_flash and main._shake() == 5.0,
				"K shards, flash and shake start together at full extension")
		elif frame == 14:
			_expect(is_zero_approx(main.impact), "K fragments fade after eight frames")
	_expect(game.attack_count == before_kick + 1 and foe.hp == 96,
			"held K waits 45 ticks including hit-stop")
	for repeat in [2, 3]:
		await physics_frame
		_expect(game.attack_count == before_kick + repeat and foe.hp == 120 - 24 * repeat and
			game.hero.pose == "kick" and not game.hero.knee_kick and not game.hero.spin_kick,
			"held K lands ordinary kick %d on the first legal frame" % repeat)
		if repeat == 2:
			for frame in 44:
				await physics_frame
	_key(KEY_K, false)


func _kick_interrupted(game: Combat, foe: Combat.Fighter) -> void:
	game.energy = 0
	for frame in 45:
		await physics_frame
	foe.pos = game.hero.pos + Vector2(42, 0)
	foe.hp = 120
	foe._recovery = 10.0
	var before_kick := game.attack_count
	var hero_hp := game.hero.hp
	await _tap_key(KEY_K)
	await _tap_key(KEY_J)
	await _tap_key(KEY_K)
	game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": 100.0})
	for frame in 4:
		await physics_frame
	_expect(game.hero.hp == hero_hp - 10, "the incoming box hits during K recovery")
	for frame in 50:
		await physics_frame
	_expect(game.attack_count == before_kick + 1 and foe.hp == 96,
			"taking damage cancels the extended follow-up window")


func _knee_follow_up(main: Node, game: Combat, foe: Combat.Fighter, chain: String) -> void:
	game.energy = 0
	foe._recovery = 10.0
	foe.hp = 120
	foe.pos = game.hero.pos + Vector2(42, 0)
	var before := game.attack_count
	var knee_tick := JAB_HIT_TICKS if chain[0] == "J" else 45
	var opening_hp := 105 if chain[0] == "J" else 96
	await _tap_key(KEY_J if chain[0] == "J" else KEY_K)
	_expect(foe.hp == opening_hp and game.hero.height == 0, "%s opens with a grounded hit" % chain)
	await _tap_key(KEY_K)
	for tick in range(2, knee_tick + 1):
		await physics_frame
		if tick == knee_tick - 1:
			_expect(game.attack_count == before + 1, "%s waits through opening recovery" % chain)
	_expect(game.attack_count == before + 2 and foe.hp == opening_hp - 24 and
		game.hero.pose == "kick" and game.hero.knee_kick and not game.hero.spin_kick,
		"%s lands a buffered knee on tick %d" % [chain, knee_tick])
	await _tap_key(KEY_J if chain[2] == "J" else KEY_K)
	for tick in range(2, 45):
		await physics_frame
		if tick == 6:
			_expect(is_zero_approx(main.spark_progress) and
				main._strike_spark.distance_to(game.hero.pos + Vector2(50, -74)) < 1.0,
				"%s sparks at the knee on tick six" % chain)
	_expect(game.attack_count == before + 2, "%s waits through knee recovery" % chain)
	await physics_frame
	if chain[2] == "J":
		_expect(game.hero.pose == "punch" and game.hero.punch_step == 2 and foe.hp == opening_hp - 39,
			"JKJ finishes with a hook on tick 45")
	else:
		_expect(game.hero.pose == "kick" and game.hero.spin_kick and not game.hero.knee_kick and
			foe.hp == opening_hp - 48, "%s finishes with a spinning kick on tick 45" % chain)
		for tick in 6:
			await physics_frame
		_expect(is_zero_approx(main.spark_progress) and
			main._strike_spark.distance_to(game.hero.pos + Vector2(97, -91)) < 1.0,
			"%s sparks at the spinning boot on tick six" % chain)
	for frame in 45:
		await physics_frame
	_expect(game.attack_count == before + 3, "%s released taps produce only three attacks" % chain)


func _spin_kick(main: Node, game: Combat, foe: Combat.Fighter, kick_tick := JAB_HIT_TICKS + 1) -> void:
	game.energy = 0
	foe._recovery = 10.0
	foe.hp = 120
	foe.pos = game.hero.pos + Vector2(90, 0)
	var before := game.attack_count
	await _tap_key(KEY_J)
	_expect(game.hero.punch_step == 0 and foe.hp == 105, "JJK opens with a 15 damage jab")
	var spin_tick := JAB_HIT_TICKS + CROSS_HIT_TICKS
	for tick in range(1, spin_tick + 7):
		if tick == 1 or tick == kick_tick:
			await _tap_key(KEY_J if tick == 1 else KEY_K)
		else:
			await physics_frame
		if tick == JAB_HIT_TICKS - 1 or tick == spin_tick - 1:
			_expect(game.attack_count == before + (1 if tick == JAB_HIT_TICKS - 1 else 2), "JJK waits through recovery")
		elif tick == JAB_HIT_TICKS:
			_expect(game.hero.punch_step == 1 and foe.hp == 90, "JJK cross lands after 20 ticks for 15")
		elif tick == spin_tick:
			_expect(game.hero.pose == "kick" and foe.hp == 66 and game.attack_count == before + 3,
				"JJK kick lands 23 ticks after the cross for 24")
		if tick >= spin_tick and tick < spin_tick + 6:
			_expect(main.spark_progress < 0.0, "JJK waits for the boot to extend")
	_expect(is_zero_approx(main.spark_progress) and
		main._strike_spark.distance_to(game.hero.pos + Vector2(97, -91)) < 1.0,
		"JJK sparks at the spinning boot on kick tick six")
	for frame in 45:
		await physics_frame


func _air_jab(main: Node, game: Combat, foe: Combat.Fighter) -> void:
	for jump_tick in [6, 18, 29, 39]:
		game.energy = 0
		foe._recovery = 10.0
		foe.hp = 120
		foe.pos = game.hero.pos + Vector2(100, 0)
		await _tap_key(KEY_SPACE)
		for tick in jump_tick - 1:
			await physics_frame
		await _tap_key(KEY_J)
		_expect(game.hero.height > 0 and foe.hp == 105 and game.hero.punch_step == 0,
			"the jump jab damages immediately at jump tick %d" % jump_tick)
		for tick in 3:
			_expect(main.spark_progress < 0 and not main.boss_hit_flash, "air jab waits for extension")
			await physics_frame
		var offset := Vector2(78, -52 - game.hero.height) if game.hero.height > 0 else Vector2(88, -87)
		_expect(is_zero_approx(main.spark_progress) and main.boss_hit_flash and
			main._strike_spark.distance_to(game.hero.pos + offset) < 1.0,
			"air jab sparks at the fist on tick three, jump tick %d" % jump_tick)
		var anchor: Vector2 = main._strike_spark
		for tick in 8:
			await physics_frame
			_expect(main._strike_spark == anchor, "jump fragments stay at contact during recovery")
		for tick in 45:
			await physics_frame


func _air_combo(main: Node, game: Combat, foe: Combat.Fighter) -> void:
	game.energy = 0
	foe._recovery = 10.0
	foe.hp = 120
	foe.pos = game.hero.pos + Vector2(80, 0)
	await _tap_key(KEY_SPACE)
	await _tap_key(KEY_J)
	_expect(foe.hp == 105 and game.hero.punch_step == 0, "the air jab starts the combo")
	await _tap_key(KEY_J)
	for frame in 24:
		if game.hero.punch_step == 1:
			break
		await physics_frame
	_expect(game.hero.height > 0 and game.hero.punch_step == 1 and foe.hp == 90,
		"the buffered air cross deals another 15 damage immediately")
	for tick in 3:
		_expect(game.hero.pose_progress == 0.0, "air cross holds for two ticks")
		_expect(main.spark_progress < 0 and not main.boss_hit_flash, "air cross waits for extension")
		await physics_frame
	_expect(game.hero.pose_progress > 0 and is_zero_approx(main.spark_progress) and main.boss_hit_flash and
		main._strike_spark.distance_to(game.hero.pos + Vector2(81, -88 - game.hero.height)) < 1.0,
		"air cross resumes and sparks at the fist on tick three")

	await _tap_key(KEY_J)
	for frame in 24:
		if game.hero.punch_step == 2:
			break
		await physics_frame
	_expect(game.hero.height > 0 and game.hero.punch_step == 2 and foe.hp == 75,
		"the buffered air hook deals another 15 damage immediately")
	for tick in 6:
		_expect((game.hero.pose_progress == 0.0) == (tick <= 3), "air hook holds for three ticks")
		_expect(main.spark_progress < 0 and not main.boss_hit_flash and is_zero_approx(main._shake()),
			"air hook holds flash and shake until contact at tick %d" % tick)
		if tick == 5:
			_expect(main._strike_spark.distance_to(game.hero.pos + Vector2(48, -126 - game.hero.height)) < 1.0,
				"the rising arc follows the airborne hero into contact")
		await physics_frame
	var anchor: Vector2 = main._strike_spark
	_expect(game.hero.height > 0 and is_zero_approx(main.spark_progress) and main.boss_hit_flash and
		main._shake() == 4.0 and anchor.distance_to(game.hero.pos + Vector2(48, -126 - game.hero.height)) < 1.0,
		"the air hook flashes and shakes at the fist on tick six")
	for tick in 7:
		await physics_frame
		_expect(main._strike_spark == anchor, "air hook fragments stay at contact through landing")
	for frame in 45:
		await physics_frame


func _half_tick_hits(main: Node, game: Combat, foe: Combat.Fighter) -> void:
	var original_rate := Engine.physics_ticks_per_second
	game.energy = 0
	foe.pos = game.hero.pos + Vector2(42, 0)
	foe.hp = 120
	foe._recovery = 10.0
	Engine.physics_ticks_per_second = 50
	await physics_frame
	await _tap_key(KEY_J)
	_expect(foe.hp == 105 and game.hero.punch_step == 0, "the jab lands at 50 Hz")
	for frame in 2:
		await physics_frame
	_expect(game.hero.pose_progress == 0.0, "a 1.5-tick jab holds for two ticks at 50 Hz")
	await physics_frame
	_expect(game.hero.pose_progress > 0.0, "the jab resumes on tick three")
	Engine.physics_ticks_per_second = 90
	for step in [1, 2]:
		for frame in 36:
			await physics_frame
		foe.pos = game.hero.pos + Vector2(140 if step == 1 else 42, 0)
		await _tap_key(KEY_J)
		_expect(game.hero.punch_step == step, "the combo continues at 90 Hz")
		if step == 1:
			_expect(is_equal_approx(main.spark.x, game.hero.pos.x + 140.0),
				"the cross preserves the actual contact for boss tint near maximum reach")
	_expect(foe.hp == 75, "the hook lands at 90 Hz")
	for frame in 5:
		await physics_frame
	_expect(game.hero.pose_progress == 0.0, "a 4.5-tick hook holds for five ticks at 90 Hz")
	await physics_frame
	_expect(game.hero.pose_progress > 0.0, "the hook resumes on tick six")
	Engine.physics_ticks_per_second = original_rate
	for frame in 36:
		await physics_frame


func _charge_punch(main: Node, game: Combat, foe: Combat.Fighter) -> void:
	game.energy = 0
	# A guardian stops the dash on the release tick, even at point-blank range.
	var was_guardian := foe.guardian
	foe.guardian = true
	foe.pos = game.hero.pos + Vector2(42, 0)
	foe.hp = 120
	foe._recovery = 10.0
	var before := game.attack_count
	_key(KEY_J, true)
	await physics_frame
	_expect(foe.hp == 105, "J still jabs immediately")
	for phase in ["charging", "fully charged"]:
		for frame in 27:
			await physics_frame
		for keys in [[KEY_D], [KEY_W], [KEY_D, KEY_W]]:
			var start := game.hero.pos
			for code in keys:
				_key(code, true)
			await physics_frame
			for code in keys:
				_key(code, false)
			var direction := Vector2(1 if KEY_D in keys else 0, -1 if KEY_W in keys else 0)
			var walking := Combat.new()
			walking.hero.pos = start
			walking.step(1.0 / 60.0, direction, false, false, false)
			_expect(game.hero.pos.is_equal_approx(walking.hero.pos),
				"%s J walks toward %s at normal speed, got %s vs %s" % [
					phase, direction, game.hero.pos - start, walking.hero.pos - start])
	_expect(game.attack_count == before + 1, "holding J stores the punch without repeating")
	var contact := foe.pos
	var original_rate := Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = 120
	await physics_frame
	_key(KEY_J, false)
	await physics_frame
	_expect(foe.hp == 60 and game.hero.pose == "punch", "release lands a full power punch")
	_expect(absf(main.spark.x - contact.x) < 20.0, "charged spark marks contact before knockback")
	for frame in 11:
		await physics_frame
	_expect(is_equal_approx(main.punch_lead, 11.0 / 120.0), "point-blank charge draws through the hit stop")
	_expect(game.hero.pose_progress == 0.0, "a charged punch holds for eleven ticks at 120 Hz")
	await physics_frame
	_expect(game.hero.pose_progress > 0.0, "the charged punch resumes on tick twelve")
	Engine.physics_ticks_per_second = original_rate
	for frame in 32:
		await physics_frame
	_expect(game.attack_count == before + 2, "releasing fires exactly once")
	foe.guardian = was_guardian


func _charge_after_missed_hook(game: Combat, foe: Combat.Fighter) -> void:
	game.energy = 0
	foe.hp = 120
	foe._recovery = 10.0
	foe.pos = game.hero.pos + Vector2(42, 0)
	await _tap_key(KEY_J)
	await _tap_key(KEY_J)
	for frame in 24:
		await physics_frame
	foe.pos.y += 80
	_key(KEY_J, true)
	for frame in 30:
		await physics_frame
		if game.hero.punch_step == 2:
			break
	_expect(game.hero.punch_step == 2 and foe.hp == 90, "held third punch misses outside the lane")
	for frame in 36:
		await physics_frame
	foe.pos = game.hero.pos + Vector2(42, 0)
	_key(KEY_J, false)
	await physics_frame
	_key(KEY_K, true)
	_key(KEY_J, true)
	await physics_frame
	_expect(foe.hp == 90, "a full charge cannot bypass hook recovery")
	await physics_frame
	_expect(foe.hp == 45, "release at full charge survives J and K during hook recovery")
	_key(KEY_J, false)
	_key(KEY_K, false)
	for frame in 36:
		await physics_frame


func _cancel_charge(game: Combat, foe: Combat.Fighter) -> void:
	game.energy = 24
	for cancel in ["early", "pause", "kick", "hurt", "guard"]:
		foe.pos = game.hero.pos + Vector2(42, 0)
		foe.hp = 120
		foe._recovery = 10.0
		var before := game.attack_count
		_key(KEY_J, true)
		for frame in (24 if cancel in ["early", "kick"] else 46):
			await physics_frame
		if cancel == "pause":
			await _tap_key(KEY_P)
			await physics_frame
			await _tap_key(KEY_P)
		elif cancel == "kick":
			await _tap_key(KEY_K)
		elif cancel == "guard":
			await _tap_key(KEY_SHIFT)
		elif cancel == "hurt":
			var hp := game.hero.hp
			game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": 100.0})
			for frame in 40:
				await physics_frame
			_expect(game.hero.hp < hp, "damage interrupts the held charge")
		_key(KEY_J, false)
		for frame in 36:
			await physics_frame
		if cancel == "kick":
			_expect(foe.hp == 81, "before gold, K replaces the charge with a kick")
		var attacks := 2 if cancel == "kick" else 1
		_expect(game.attack_count == before + attacks, "%s cancels charge without a release punch" % cancel)


func _air_charge(main: Node, game: Combat, foe: Combat.Fighter) -> void:
	game.hero.pos.x = 450.0
	foe.pos = game.hero.pos + Vector2(315, 0)
	foe._pose_time = 2.0
	foe._recovery = 10.0
	foe.hp = 120
	game.energy = 0
	_key(KEY_J, true)
	for frame in 42:
		await physics_frame
	await _tap_key(KEY_SPACE)
	for frame in 13:
		await physics_frame
	var launch := game.hero.pos
	_key(KEY_J, false)
	for frame in 12:
		await physics_frame
		if foe.hp < 120:
			break
	_expect(game.hero.height > 0 and foe.hp == 75 and
		is_equal_approx(game.hero.pos.x - launch.x, Combat.PUNCH_DASH_DISTANCE),
		"releasing a ground charge in the air dashes the full distance and hits for 45")
	var contact := game.hero.pos + Vector2(94, -59 - game.hero.height)
	_expect(main._strike_spark.distance_to(contact) < 1.0, "the charged fragments start at the airborne fist")
	_key(KEY_A, true)
	for tick in 5:
		await physics_frame
		_expect(game.hero.pose_progress == 0.0, "air charge freezes for five ticks")
	await physics_frame
	_key(KEY_A, false)
	_expect(game.hero.pose_progress > 0.0 and game.hero.facing == -1 and
		main._strike_spark.distance_to(contact) < 1.0,
		"air charge resumes on tick six without dragging fragments when reversing")
	game.hero.facing = 1
	for frame in 45:
		await physics_frame


func _dash_punch(main: Node, game: Combat, foe: Combat.Fighter) -> void:
	# Back away from the first street gate so the full dash fits.
	game.hero.pos.x = 410.0
	foe.pos = game.hero.pos + Vector2(375, 0)
	foe._pose_time = 2.0
	foe.hp = 120
	foe._recovery = 10.0
	_key(KEY_J, true)
	for frame in 42:
		await physics_frame
	var start := game.hero.pos.x
	_key(KEY_D, true)
	for frame in 12:
		await physics_frame
	_key(KEY_D, false)
	var launch := game.hero.pos.x
	_expect(absf(launch - start - 69.0) < 0.1, "holding J keeps normal walking speed over twelve ticks")
	_key(KEY_J, false)
	await physics_frame
	_expect(game.hero.pos.x > launch and game.hero.pos.x < launch + 50 and foe.hp == 120,
		"releasing J begins a dash before the distant target takes damage")
	for frame in 12:
		await physics_frame
	_expect(is_equal_approx(main.punch_lead, 4.0 / 60.0), "dash follow-through advances while combat is frozen")
	_expect(main._strike_spark.distance_to(game.hero.pos + Vector2(94, -70)) < 1.0,
		"the charged shards originate at the extended fist")
	_expect(absf(game.hero.pos.x - launch - Combat.PUNCH_DASH_DISTANCE) < 0.01 and foe.hp == 75, "dash closes the gap and hits once")
	_key(KEY_D, true)
	for frame in 20:
		await physics_frame
	start = game.hero.pos.x
	for frame in 12:
		await physics_frame
	_key(KEY_D, false)
	_expect(absf(game.hero.pos.x - start - 69.0) < 0.1, "normal walking speed continues after the punch")


func _ready_target(game: Combat) -> Combat.Fighter:
	_key(KEY_D, true)
	for frame in 150:
		await physics_frame
		if not game.enemies.is_empty():
			break
	_key(KEY_D, false)
	if not _expect(not game.enemies.is_empty(), "walking reaches the first street encounter"):
		return null
	var foe: Combat.Fighter = game.enemies[0]
	foe.pos = game.hero.pos + Vector2(42, 0)
	foe.hp = 120
	foe._recovery = 10.0
	for enemy: Combat.Fighter in game.enemies:
		if enemy != foe:
			enemy.pos.y = 670.0
			enemy._pose_time = 10.0
	return foe


func _tap_key(code: Key) -> void:
	_key(code, true)
	await physics_frame
	_key(code, false)


func _key(code: Key, down: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	event.echo = echo
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _expect(condition: bool, label: String) -> bool:
	if not condition:
		failed += 1
		printerr("FAIL: " + label)
	return condition


func _parcel_swing_keys(game: Combat) -> void:
	var foe := await _fresh_encounter(game)
	if foe == null:
		return
	game.hero.pos = game.cargo_pos - Vector2(65, 0)
	foe.pos = game.hero.pos + Vector2(240, 0)
	_key(KEY_S, true)
	await _tap_key(KEY_L)
	await physics_frame
	foe.pos = game.hero.pos + Vector2(100, 0)
	var second := Combat.Fighter.new(game.hero.pos + Vector2(155, 20), 120, 1, -1)
	game.enemies.append(second)
	_key(KEY_J, true)
	_key(KEY_S, false)
	await physics_frame
	_expect(game.hero.pose == "punch" and foe.hp == 104 and second.hp == 104,
		"down + J swings through two targets even when down is released before physics")
	_expect(not game.carrying_parcel and game.parcel_pos == Vector2.ZERO, "a swing consumes the carton")
	for frame in 60:
		await physics_frame
	_key(KEY_J, false)
	await physics_frame
	_expect(not game.dashing and game.attack_count == 1, "holding a swing does not charge a second attack")


func _parcel_kick_keys(game: Combat) -> void:
	var foe := await _fresh_encounter(game)
	if foe == null:
		return
	game.hero.pos = game.cargo_pos - Vector2(65, 0)
	foe.pos = game.hero.pos + Vector2(330, 0)
	_key(KEY_S, true)
	await _tap_key(KEY_L)
	await physics_frame
	var nearer := Combat.Fighter.new(game.hero.pos + Vector2(235, 0), 120, 1, -1)
	nearer._recovery = 10.0
	game.enemies.append(nearer)
	_key(KEY_K, true)
	_key(KEY_S, false)
	await physics_frame
	_key(KEY_K, false)
	_expect(game.hero.pose == "kick" and game.parcel_direction == 1 and not game.carrying_parcel,
		"down + K kicks the carton forward")
	var start := game.parcel_pos.x
	game.step(0.1, Vector2.ZERO, false, false, false)
	_expect(game.parcel_height == 0.0 and game.parcel_pos.x > start and nearer.hp == 120,
		"a kicked carton travels along the ground before contact")
	game.step(0.35, Vector2.ZERO, false, false, false)
	_expect(nearer.hp == 104 and foe.hp == 120 and game.parcel_pos == Vector2.ZERO,
		"the kicked carton breaks on the nearest enemy even across a long frame")


func _parcel_simultaneous_keys(game: Combat) -> void:
	for order: Array in [
		[KEY_L, KEY_J], [KEY_J, KEY_L], [KEY_L, KEY_K], [KEY_K, KEY_L],
		[KEY_L, KEY_J, KEY_K], [KEY_J, KEY_L, KEY_K], [KEY_J, KEY_K, KEY_L],
		[KEY_L, KEY_K, KEY_J], [KEY_K, KEY_L, KEY_J], [KEY_K, KEY_J, KEY_L],
	]:
		var foe := await _fresh_encounter(game)
		if foe == null:
			return
		game.hero.pos = game.cargo_pos - Vector2(65, 0)
		foe.pos = game.hero.pos + Vector2(240, 0)
		_key(KEY_S, true)
		await _tap_key(KEY_L)
		await physics_frame
		var pose := ""
		for code: Key in order:
			_key(code, true)
			if code != KEY_L:
				pose = "kick" if code == KEY_K else "punch"
		await physics_frame
		for code: Key in order:
			_key(code, false)
		_key(KEY_S, false)
		_expect(game.hero.pose == pose and game.parcel_direction == 0 and game.parcel_pos != Vector2.ZERO,
			"simultaneous L and attacks drop the carton and use the latest attack while holding down: %s" % [order])
