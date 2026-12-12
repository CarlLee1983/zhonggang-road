extends SceneTree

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

	main.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	quit(int(failures > 0))
