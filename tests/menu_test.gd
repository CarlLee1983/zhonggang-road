extends SceneTree

var failed := 0
var temp := DirAccess.create_temp("menu-test")
var directory := temp.get_current_dir()
var main
var opened := false


func _initialize() -> void:
	call_deferred("_run")


func _open() -> void:
	main = preload("res://main.tscn").instantiate()
	main.save_directory = directory
	root.add_child(main)
	await process_frame


func _run() -> void:
	await _open()
	await _keys([KEY_RIGHT, KEY_K])
	_expect(main.menu.page == "title" and not main.game.started and main.run_time == 0.0,
		"movement and combat keys cannot start a run")
	_expect(main.sound.get_node("Music").playing, "station music plays on title")
	await _keys([KEY_J, KEY_RIGHT, KEY_J])
	_expect(main.menu.page == "" and main.session.active == 2, "start FILE 02")
	var id: String = main.session.slots[1].run_id
	await _keys([KEY_R, KEY_J])
	_expect(main.menu.page == "" and main.session.slots[1].run_id == id, "R defaults to cancel")
	await _keys([KEY_R, KEY_DOWN, KEY_J])
	_expect(main.session.slots[1].run_id != id, "restart replaces the same slot")
	id = main.session.slots[1].run_id
	await _keys([KEY_P, KEY_B, KEY_J])
	_expect(main.paused and main.menu.page == "", "cancel keeps pause")
	await _keys([KEY_B, KEY_DOWN, KEY_J])
	_expect(main.menu.page == "title", "confirmed return")
	await _keys([KEY_J])
	_expect(main.session.active == 2 and main.session.slots[1].run_id == id, "resume latest")
	await _keys([KEY_P, KEY_B, KEY_DOWN, KEY_J, KEY_DOWN, KEY_J, KEY_RIGHT, KEY_J])
	await _keys([KEY_DOWN, KEY_DOWN, KEY_J, KEY_J])
	_expect(not main.session.slots[1].is_empty(), "delete defaults to cancel")
	await _keys([KEY_J, KEY_DOWN, KEY_J])
	_expect(main.session.slots[1].is_empty(), "confirmed deletion")
	await _keys([KEY_ESCAPE, KEY_UP, KEY_J, KEY_DOWN, KEY_LEFT, KEY_M])
	_expect(main.quiet and main.sound.get_volume(1) == 90, "mute and adjust music")
	main.queue_free()
	await process_frame
	await _open()
	_expect(main.quiet and main.sound.get_volume(1) == 90, "settings survive relaunch")
	await _keys([KEY_UP, KEY_J, KEY_UP, KEY_J])
	_expect(main.current_settings() == main.default_settings(), "restore defaults")
	await _keys([KEY_ESCAPE, KEY_DOWN, KEY_J, KEY_J])
	main.game.station = null
	main.game.stage = main.Route.FINAL_STAGE
	main.game.state = "won"
	await process_frame
	main.ending_time = main.EndingView.SCORE_REVEAL + 0.1
	await _keys([KEY_J])
	_expect(main.ending_time < main.EndingView.SCORE_REVEAL + 1.0, "first result plays in full")
	main.ending_time += 4.0
	await process_frame
	await _keys([KEY_R, KEY_J, KEY_J, KEY_J, KEY_J])
	_expect(main.session.slots[0].ending == "port" and main.menu.page == "file", "completed file restart defaults to cancel")
	await _keys([KEY_J, KEY_DOWN, KEY_J])
	_expect(main.session.slots[0].ending == "" and main.session.records.total == 1, "restart retains collection")
	main.game.station = null
	main.game.stage = main.Route.FINAL_STAGE
	main.game.state = "won"
	await process_frame
	main.ending_time = main.EndingView.SCORE_REVEAL + 0.1
	await _keys([KEY_J])
	_expect(main.ending_time > main.EndingView.SCORE_REVEAL + 3.0, "skip repeated result")
	await _keys([KEY_R, KEY_DOWN, KEY_J])
	_expect(main.menu.page == "records", "completed file no longer offered for quick resume")
	await _keys([KEY_ESCAPE])
	main.menu.released["台中彩蛋"] = func(): opened = true
	await _keys([KEY_DOWN, KEY_DOWN, KEY_J])
	_expect(opened, "a released reward appears for an existing qualification")
	main.queue_free()
	await process_frame
	OS.delay_msec(150)
	await process_frame
	print("Menu failures: ", failed)
	quit(int(failed > 0))


func _keys(codes: Array) -> void:
	for code in codes:
		for down in [true, false]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			event.pressed = down
			Input.parse_input_event(event)
			Input.flush_buffered_events()
			await process_frame


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)
