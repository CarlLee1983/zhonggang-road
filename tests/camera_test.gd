extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main := preload("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	Input.action_press("east")
	var failures := 0
	for hz in [30, 60, 144]:
		main.game.reset()
		main.game.state = "clear"
		main.game.enemies.clear()
		main.camera_x = 0
		var start: float = main.game.hero.pos.x
		var previous := start
		var min_speed := 345.0
		var travel := 0.0
		for tick in range(hz * 4):
			main._physics_process(1.0 / hz)
			if main.game.stage != 0:
				break
			var screen: float = main.game.hero.pos.x - main.camera_x
			min_speed = minf(min_speed, (screen - previous) * hz)
			previous = screen
			travel = main.camera_x
		print(hz, "Hz min screen speed=", min_speed, " camera travel=", travel)
		if main.game.stage != 1 or min_speed < 180 or travel < 55 or travel > 84:
			failures += 1
	Input.action_release("east")
	main.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	quit(int(failures > 0))
