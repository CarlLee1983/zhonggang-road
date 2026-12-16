extends SceneTree

const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main := preload("res://main.tscn").instantiate()
	preload("res://tests/test_game.gd").mount(root, main)
	main.set_physics_process(false)
	var failures := 0
	for hz in [30, 60, 144]:
		failures += int(not _arena_camera(main, hz))
	for hz in [30, 60, 144]:
		main.game.reset()
		main.camera_x = 0
		var previous: float = main.game.hero.pos.x
		var min_speed := 345.0
		var final_travel := 0.0
		var final_steps := 0
		var max_camera: float = 0.0
		var camera_at_clear: float = 0.0
		var beyond_exit := false
		for tick in range(hz * 40):
			var already_clear: bool = main.game.state == "clear"
			_step_station(main, 1.0 / hz)
			if main.game.stage != 0 or main.game.state == "lost":
				break
			var screen: float = main.game.hero.pos.x - main.camera_x
			max_camera = maxf(max_camera, main.camera_x)
			if already_clear:
				min_speed = minf(min_speed, (screen - previous) * hz)
				final_travel = main.camera_x - camera_at_clear
				final_steps += 1
			elif main.game.state == "clear":
				camera_at_clear = main.camera_x
				beyond_exit = main.game.hero.pos.x >= main.game.station.exit_x
			previous = screen
		print(hz, "Hz min screen speed=", min_speed, " camera travel=", max_camera,
			" camera travel after final hit=", final_travel, " clear to exit=", float(final_steps + 1) / hz)
		# A player already past the exit can move on immediately after the last hit.
		var smooth_exit := final_steps == 0 if beyond_exit else min_speed >= 65 and final_travel >= minf(24.0, 30.0 * final_steps / hz)
		if main.game.stage != 1 or not smooth_exit or max_camera < 1130 or final_steps > 2 * hz:
			failures += 1

	# Walk to the second landmark, then cross the complete empty first segment in reverse.
	main.game.reset()
	main.camera_x = 0
	for tick in 1200:
		_step_station(main, FRAME)
		if main.game.station.cleared == 1 and main.game.hero.pos.x > 1310:
			break
	for settle_frame in 30:
		main._physics_process(FRAME)
	var forward_pan: float = main.camera_x
	Input.action_press("west")
	for tick in 240:
		main._physics_process(1.0 / 60.0)
	Input.action_release("west")
	print("60Hz backtrack camera=", forward_pan, " -> ", main.camera_x)
	if forward_pan < 500 or main.camera_x > 1 or main.game.stage != 0 or main.game.station.cleared != 1 or not main.game.enemies.is_empty():
		failures += 1

	failures += int(not _sogo_camera(main))
	failures += int(not _long_street_camera(main))

	main.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	quit(int(failures > 0))


func _sogo_camera(main: Node) -> bool:
	var game = main.game
	game.reset()
	# Isolate camera feedback at the entrance; combat tests cover the full route here.
	game.stage = Station.SOGO_STOP
	game.station = Station.new(game.stage, 0)
	main.camera_x = 0.0

	var ran_back := false
	var pan_before_backtrack := 0.0
	var min_speed := 345.0
	var camera_at_clear := 0.0
	var camera_after_clear := 0.0
	var beyond_exit := false
	var exit_frames := 0
	var last_screen := 0.0
	for tick in range(3600):
		if not ran_back and game.station.cleared == 1 and game.hero.pos.x > 1300:
			for settle_frame in 30:
				main._physics_process(FRAME)
			pan_before_backtrack = main.camera_x
			Input.action_press("west")
			for reverse_frame in 240:
				main._physics_process(FRAME)
			Input.action_release("west")
			ran_back = main.camera_x < 1.0 and game.station.cleared == 1 and game.enemies.is_empty()
			if not ran_back:
				break
		var move := Vector2.RIGHT
		for enemy in game.enemies:
			var offset: Vector2 = enemy.pos - game.hero.pos
			move.x = signf(offset.x) if offset.x > 110.0 or offset.x * game.hero.facing < -5.0 else 0.0
			move.y = signf(offset.y) if absf(offset.y) > 18.0 else 0.0
			break
		var already_clear: bool = game.state == "clear"
		_step_inputs(main, move, not already_clear)
		if game.stage != Station.SOGO_STOP or game.state == "lost":
			break
		var screen: float = game.hero.pos.x - main.camera_x
		if already_clear:
			min_speed = minf(min_speed, (screen - last_screen) / FRAME)
			camera_after_clear = main.camera_x
			exit_frames += 1
		elif game.state == "clear":
			beyond_exit = game.hero.pos.x >= game.station.exit_x
			camera_at_clear = main.camera_x
		last_screen = screen
	var camera_travel := camera_after_clear - camera_at_clear if exit_frames > 0 else 0.0
	print("SOGO 60Hz backtrack from ", pan_before_backtrack, " camera travel after final hit=", camera_travel,
		" min screen speed=", min_speed, " clear to exit=", (exit_frames + 1) * FRAME)
	return ran_back and pan_before_backtrack > 500.0 and game.stage == 8 and ((exit_frames > 0 and camera_travel >= minf(24.0, 30.0 * exit_frames * FRAME)) or (beyond_exit and exit_frames == 0)) \
		and min_speed >= 65.0 and (exit_frames + 1) * FRAME <= 2.0


func _long_street_camera(main: Node) -> bool:
	var game = main.game
	var advanced := 0
	for hz in [30, 60, 144]:
		game.reset()
		game.stage = 25
		game.station = Station.new(game.stage, 0)
		for wave in game.station.waves.size():
			game.station.clear_wave()
		game.state = "clear"
		game.hero.pos.x = 2630.0
		main.camera_x = Station.camera_target(game.hero.pos.x, game.station.world_right)
		var start_pan: float = main.camera_x
		var previous: float = game.hero.pos.x - main.camera_x
		var min_speed := 345.0
		var furthest := 0.0
		var frames := 0
		Input.action_press("east")
		for tick in range(2 * hz):
			main._physics_process(1.0 / hz)
			frames += 1
			if game.stage == 26:
				break
			var screen: float = game.hero.pos.x - main.camera_x
			min_speed = minf(min_speed, (screen - previous) * hz)
			previous = screen
			furthest = maxf(furthest, main.camera_x)
		Input.action_release("east")
		print("Port %d Hz: camera %0.0f -> %0.0f, min speed %0.2f px/s, exit %.3fs" % [
			hz, start_pan, furthest, min_speed, float(frames) / hz,
		])
		if game.stage == 26 and furthest >= 2100.0 and min_speed >= 65.0:
			advanced += 1

	game.reset()
	game.stage = 25
	game.station = Station.new(game.stage, 0)
	game.station.clear_wave()
	game.hero.pos.x = 1280.0
	main.camera_x = Station.camera_target(game.hero.pos.x, game.station.world_right)
	Input.action_press("west")
	for tick in 240:
		main._physics_process(FRAME)
	Input.action_release("west")
	print("Port backtrack: camera %.2f, x %.0f, cleared %d" % [main.camera_x, game.hero.pos.x, game.station.cleared])
	return advanced == 3 and main.camera_x < 1.0 and game.hero.pos.x == 300.0 \
		and game.station.cleared == 1 and game.enemies.is_empty()


# Get into range before kicking so a whiff cannot carry the player past the target.
func _step_station(main: Node, dt: float) -> void:
	var move := Vector2.RIGHT
	var kick := false
	if not main.game.enemies.is_empty():
		var offset: Vector2 = main.game.enemies[0].pos - main.game.hero.pos
		var turn: bool = offset.x * main.game.hero.facing < -5
		move.x = signf(offset.x) if absf(offset.x) > 110 or turn else 0.0
		move.y = signf(offset.y) if absf(offset.y) > 18 else 0.0
		# Back off during recovery to leave room for the camera to follow after the last hit.
		if offset.x > 0 and offset.x < 220 and main.game.hero._recovery > 0.25:
			move.x = -1.0
		kick = not turn and absf(offset.x) <= 155 and absf(offset.y) <= 45
	_step_inputs(main, move, kick, dt)


func _step_inputs(main: Node, move: Vector2, kick: bool, dt := FRAME) -> void:
	var actions: Array[StringName] = []
	if kick:
		actions.append(&"kick")
	if move.x != 0.0:
		actions.append(&"east" if move.x > 0.0 else &"west")
	if move.y != 0.0:
		actions.append(&"south" if move.y > 0.0 else &"north")
	for action: StringName in actions:
		Input.action_press(action)
	main._physics_process(dt)
	for action: StringName in actions:
		Input.action_release(action)


func _arena_camera(main: Node, hz: int) -> bool:
	main.game.reset()
	main.camera_x = 0.0
	var game = main.game
	var dt := 1.0 / hz
	Input.action_press("east")
	for tick in 3 * hz:
		main._physics_process(dt)
		if game.station.active:
			break
	var locked: float = main.camera_x
	var held: bool = locked > 0 and game.station.active
	game.hero.invuln = 20.0
	for direction in ["east", "west"]:
		Input.action_press(direction)
		for tick in 4 * hz:
			main._physics_process(dt)
			held = held and is_equal_approx(main.camera_x, locked) and game.station.active
		Input.action_release(direction)
		var screen: float = game.hero.pos.x - main.camera_x
		print(hz, "Hz arena ", direction, ": screen=", screen, " camera=", locked, " -> ", main.camera_x)
		if direction == "east":
			held = held and screen >= 1180.0 and screen <= 1230.0
		else:
			held = held and screen >= 50.0 and screen <= 100.0
	var before_clear: float = game.hero.pos.x
	game.enemies.clear()
	main._physics_process(dt)
	return held and not game.station.active and is_equal_approx(before_clear, game.hero.pos.x) \
		and main.camera_x < locked and locked - main.camera_x <= 620.0 * dt + 0.001
