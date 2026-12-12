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
		if game.attack_count <= hit_frames.size():
			continue
		hit_frames.append(frame)
		hit_steps.append(game.hero.punch_step)
		spark_heights.append(main.spark.y - foe.pos.y)
		if hit_frames.size() == 4:
			break
	_key(KEY_J, false)
	_expect(hit_steps == [0, 1, 2, 0], "held J hits left, right, hook, left in the game scene")
	if hit_frames.size() == 4:
		var gaps := [hit_frames[1] - hit_frames[0], hit_frames[2] - hit_frames[1], hit_frames[3] - hit_frames[2]]
		_expect(gaps == [17, 18, 19], "held J has 17, 18, and 19-frame gaps at 60 Hz, got %s" % [gaps])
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
		var first := KEY_K if latest == KEY_J else KEY_J
		_key(first, true)
		_key(latest, true)
		await physics_frame
		_key(first, false)
		_key(latest, false)
		var expected := "punch" if latest == KEY_J else "kick"
		_expect(game.hero.pose == expected, "the latest tap wins within one physics tick: %s" % expected)

	# Let the audio mixer finish releasing the freed scene's voices.
	main.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("Punch combo input: %d failed" % failed)
	quit(1 if failed > 0 else 0)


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
