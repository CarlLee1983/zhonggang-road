extends SceneTree

const Combat = preload("res://combat.gd")

var failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main := preload("res://main.tscn").instantiate()
	root.add_child(main)
	var game: Combat = main.game
	var foe := await _ready_target(game)
	if foe == null:
		quit(1)
		return

	var hit_frames: Array[int] = []
	var hit_steps: Array[int] = []
	var spark_heights: Array[float] = []
	_key(KEY_J, true)
	for frame in 75:
		await physics_frame
		_key(KEY_J, false)
		if game.attack_count <= hit_frames.size():
			continue
		hit_frames.append(frame)
		hit_steps.append(game.hero.punch_step)
		spark_heights.append(main.spark.y - foe.pos.y)
		if hit_frames.size() == 4:
			break
		_key(KEY_J, true)
	_key(KEY_J, false)
	_expect(hit_steps == [0, 1, 2, 0], "tapping J hits left, right, hook, left in the game scene")
	if hit_frames.size() == 4:
		var gaps := [hit_frames[1] - hit_frames[0], hit_frames[2] - hit_frames[1], hit_frames[3] - hit_frames[2]]
		_expect(gaps == [17, 18, 19], "tapping J has 17, 18, and 19-frame gaps at 60 Hz, got %s" % [gaps])
		_expect(spark_heights[2] < spark_heights[0], "the hook places the hit spark higher")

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
		for frame in 24:
			await physics_frame
		_expect(game.attack_count == 7 and game.hero.punch_step == 0 and foe.hp == 15,
			"a one-frame tap in the hook's first frozen frame lands the next left punch")
	for latest: Key in [KEY_J, KEY_K]:
		for frame in 28:
			await physics_frame
		foe.pos = game.hero.pos + Vector2(42, 0)
		foe.hp = 120
		main.impact = 0.18
		await _tap_key(KEY_K if latest == KEY_J else KEY_J)
		await _tap_key(latest)
		for frame in 5:
			await physics_frame
		var expected := "punch" if latest == KEY_J else "kick"
		_expect(game.hero.pose == expected, "the latest buffered tap wins during the freeze: %s" % expected)

	for latest: Key in [KEY_J, KEY_K]:
		for frame in 28:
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
	await _kick_follow_up(game, foe, {2: KEY_J, 3: KEY_K}, "kick", 72)
	await _kick_follow_up(game, foe, {4: KEY_K, 5: KEY_J}, "punch", 81)
	await _kick_follow_up(game, foe, {10: KEY_K}, "kick", 72)
	await _kick_follow_up(game, foe, {11: KEY_J}, "punch", 81)
	await _kick_whiff(game, foe)
	await _kick_held(game, foe)
	await _kick_interrupted(game, foe)
	await _charge_punch(game, foe)
	await _cancel_charge(game, foe)
	await _dash_punch(game, foe)
	game.energy = 16
	foe.pos = game.hero.pos + Vector2(42, 0)
	foe._recovery = 10.0
	foe.hp = 120
	await _tap_key(KEY_K)
	await _tap_key(KEY_J)
	for frame in 36:
		await physics_frame
	_expect(foe.hp == 81 and game.energy == 16, "non-overlapping K then J still combo with full bars")
	await _team_input(game, foe)

	# Let the audio mixer finish releasing the freed scene's voices.
	main.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("Punch combo input: %d failed" % failed)
	quit(1 if failed > 0 else 0)


func _team_input(game: Combat, foe: Combat.Fighter) -> void:
	foe.elite = true
	foe.hp = 500
	foe._recovery = 10.0
	game.energy = 16
	var before := game.attack_count
	_key(KEY_J, true)
	await physics_frame
	_key(KEY_P, true)
	await physics_frame
	_key(KEY_J, false)
	_key(KEY_P, false)
	await physics_frame
	await _tap_key(KEY_P)
	for frame in 8:
		await physics_frame
	_expect(game.attack_count == before, "pause discards a pending chord without firing on resume")
	_key(KEY_J, true)
	_key(KEY_K, true)
	await physics_frame
	_expect(game.energy == 8 and game.attack_count == before, "J+K spends one bar without attacking")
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
	for frame in 50:
		await physics_frame
	_expect(game.team_time < 0, "the first cinematic finishes while J+K remain held")
	_key(KEY_J, false)
	for frame in 8:
		await physics_frame
	_key(KEY_K, false)
	await physics_frame
	_expect(game.energy == 8 and game.attack_count == before, "holding the chord and releasing J cannot repeat or kick")
	_key(KEY_K, true)
	for frame in 3:
		await physics_frame
	_key(KEY_J, true)
	await physics_frame
	_key(KEY_K, false)
	_key(KEY_J, false)
	_expect(game.energy == 0 and game.attack_count == before, "fresh K then J three frames apart calls the team again")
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
	for frame in 30:
		await physics_frame
	foe.pos = game.hero.pos + Vector2(42, 0)
	foe.hp = 120
	foe._recovery = 10.0
	var before_kick := game.attack_count
	await _tap_key(KEY_K)
	if not _expect(game.attack_count == before_kick + 1 and foe.hp == 96,
			"K hits and starts its hit-stop"):
		return
	for frame in range(1, 28):
		if taps.has(frame):
			await _tap_key(taps[frame])
		else:
			await physics_frame
	_expect(game.attack_count == before_kick + 1, "the queued %s waits for K recovery" % pose)
	await physics_frame
	_expect(game.attack_count == before_kick + 2 and game.hero.pose == pose and foe.hp == hp,
			"the latest tap on frame %d lands a %s on the first legal frame" % [taps.keys().back(), pose])
	for frame in 30:
		await physics_frame
	_expect(game.attack_count == before_kick + 2, "the released %s fires exactly once" % pose)


func _kick_whiff(game: Combat, foe: Combat.Fighter) -> void:
	game.energy = 0
	for frame in 30:
		await physics_frame
	foe.pos = game.hero.pos + Vector2(42, 100)
	foe._recovery = 10.0
	var before_kick := game.attack_count
	var hp := foe.hp
	await _tap_key(KEY_K)
	await _tap_key(KEY_J)
	for frame in 30:
		await physics_frame
	_expect(game.attack_count == before_kick + 1 and foe.hp == hp,
			"an early tap after a whiff still expires during recovery")


func _kick_held(game: Combat, foe: Combat.Fighter) -> void:
	game.energy = 0
	for frame in 30:
		await physics_frame
	foe.pos = game.hero.pos + Vector2(42, 0)
	foe.hp = 120
	foe._recovery = 10.0
	var before_kick := game.attack_count
	_key(KEY_K, true)
	for frame in 28:
		await physics_frame
	_expect(game.attack_count == before_kick + 1 and foe.hp == 96,
			"held K waits through the original recovery")
	await physics_frame
	_key(KEY_K, false)
	_expect(game.attack_count == before_kick + 2 and foe.hp == 72,
			"held K still repeats on the first legal frame")


func _kick_interrupted(game: Combat, foe: Combat.Fighter) -> void:
	game.energy = 0
	for frame in 30:
		await physics_frame
	foe.pos = game.hero.pos + Vector2(42, 0)
	foe.hp = 120
	foe._recovery = 10.0
	var before_kick := game.attack_count
	var hero_hp := game.hero.hp
	await _tap_key(KEY_K)
	await _tap_key(KEY_J)
	game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": 100.0})
	for frame in 4:
		await physics_frame
	_expect(game.hero.hp == hero_hp - 10, "the incoming box hits during K recovery")
	for frame in 50:
		await physics_frame
	_expect(game.attack_count == before_kick + 1 and foe.hp == 96,
			"taking damage cancels the extended follow-up window")


func _charge_punch(game: Combat, foe: Combat.Fighter) -> void:
	game.energy = 0
	foe.pos = game.hero.pos + Vector2(42, 0)
	foe.hp = 120
	foe._recovery = 10.0
	var before := game.attack_count
	_key(KEY_J, true)
	await physics_frame
	_expect(foe.hp == 105, "J still jabs immediately")
	for frame in 60:
		await physics_frame
	_expect(game.attack_count == before + 1, "holding J stores the punch without repeating")
	_key(KEY_J, false)
	await physics_frame
	_expect(foe.hp == 60 and game.hero.pose == "punch", "release lands a full power punch")
	for frame in 32:
		await physics_frame
	_expect(game.attack_count == before + 2, "releasing fires exactly once")


func _cancel_charge(game: Combat, foe: Combat.Fighter) -> void:
	game.energy = 16  # A late K still cancels a long-held J with both bars full.
	for cancel in ["early", "pause", "kick", "hurt"]:
		foe.pos = game.hero.pos + Vector2(42, 0)
		foe.hp = 120
		foe._recovery = 10.0
		var before := game.attack_count
		_key(KEY_J, true)
		for frame in (24 if cancel == "early" else 46):
			await physics_frame
		if cancel == "pause":
			await _tap_key(KEY_P)
			await physics_frame
			await _tap_key(KEY_P)
		elif cancel == "kick":
			await _tap_key(KEY_K)
		elif cancel == "hurt":
			var hp := game.hero.hp
			game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": 100.0})
			for frame in 40:
				await physics_frame
			_expect(game.hero.hp < hp, "damage interrupts the held charge")
		_key(KEY_J, false)
		for frame in 36:
			await physics_frame
		var attacks := 2 if cancel == "kick" else 1
		_expect(game.attack_count == before + attacks, "%s cancels charge without a release punch" % cancel)


func _dash_punch(game: Combat, foe: Combat.Fighter) -> void:
	# Back away from the first street gate so the full dash fits.
	game.hero.pos.x = 450.0
	foe.pos = game.hero.pos + Vector2(315, 0)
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
	_expect(absf(launch - start - 27.6) < 0.1, "holding J slows walking to 40 percent")
	_key(KEY_J, false)
	await physics_frame
	_expect(game.hero.pos.x > launch and game.hero.pos.x < launch + 50 and foe.hp == 120,
		"releasing J begins a dash before the distant target takes damage")
	for frame in 12:
		await physics_frame
	_expect(game.hero.pos.x > launch + 180 and foe.hp == 75, "dash closes the gap and hits once")
	_key(KEY_D, true)
	for frame in 20:
		await physics_frame
	start = game.hero.pos.x
	for frame in 12:
		await physics_frame
	_key(KEY_D, false)
	_expect(absf(game.hero.pos.x - start - 69.0) < 0.1, "normal speed returns after the punch")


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


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _expect(condition: bool, label: String) -> bool:
	if not condition:
		failed += 1
		printerr("FAIL: " + label)
	return condition
