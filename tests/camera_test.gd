extends SceneTree

const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main := preload("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	var failures := 0
	for hz in [30, 60, 144]:
		main.game.reset()
		main.camera_x = 0
		Input.action_press("east")
		Input.action_press("kick")
		var previous: float = main.game.hero.pos.x
		var min_speed := 345.0
		var final_travel := 0.0
		var final_steps := 0
		var max_camera: float = 0.0
		var camera_at_clear: float = 0.0
		for tick in range(hz * 40):
			var already_clear: bool = main.game.state == "clear"
			main._physics_process(1.0 / hz)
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
			previous = screen
		Input.action_release("kick")
		Input.action_release("east")
		print(hz, "Hz min screen speed=", min_speed, " camera travel=", max_camera,
			" camera travel after final hit=", final_travel, " clear to exit=", float(final_steps + 1) / hz)
		if main.game.stage != 1 or min_speed < 65 or max_camera < 1130 or final_travel < 24 or final_steps > 2 * hz:
			failures += 1

	# Walk to the second landmark, then cross the complete empty first segment in reverse.
	main.game.reset()
	main.camera_x = 0
	Input.action_press("east")
	Input.action_press("kick")
	for tick in 1200:
		main._physics_process(1.0 / 60.0)
		if main.game.station.cleared == 1 and main.game.hero.pos.x > 1310:
			break
	Input.action_release("kick")
	Input.action_release("east")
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
	var exit_frames := 0
	var last_screen := 0.0
	for tick in range(3600):
		if not ran_back and game.station.cleared == 1 and game.hero.pos.x > 1300:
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
			camera_at_clear = main.camera_x
		last_screen = screen
	var camera_travel := camera_after_clear - camera_at_clear
	print("SOGO 60Hz backtrack from ", pan_before_backtrack, " camera travel after final hit=", camera_travel,
		" min screen speed=", min_speed, " clear to exit=", (exit_frames + 1) * FRAME)
	return ran_back and pan_before_backtrack > 500.0 and game.stage == 8 and camera_travel >= 24.0 \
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


func _step_inputs(main: Node, move: Vector2, kick: bool) -> void:
	var actions: Array[StringName] = []
	if kick:
		actions.append(&"kick")
	if move.x != 0.0:
		actions.append(&"east" if move.x > 0.0 else &"west")
	if move.y != 0.0:
		actions.append(&"south" if move.y > 0.0 else &"north")
	for action: StringName in actions:
		Input.action_press(action)
	main._physics_process(FRAME)
	for action: StringName in actions:
		Input.action_release(action)
