extends SceneTree

const BUTTON := Vector2(1175, 602)
const EAST := Vector2(232, 540)
var main := preload("res://main.tscn").instantiate()
var failures := 0


func _initialize() -> void:
	await process_frame
	if DisplayServer.get_name() == "headless":
		printerr("Touch feedback needs a renderer and --fixed-fps 60")
		quit(1)
		return
	preload("res://tests/test_game.gd").mount(root, main)
	main.set_physics_process(false)
	main.sound.set_quiet(true)
	for frame in 90:
		await process_frame
		if root.has_focus():
			break
	main.reset_run()
	main.game.started = true
	main.paused = false
	main._touch.show()
	# Isolate the touch layer from the moving street behind it.
	main.hide()
	var idle := await _rim()
	_press(true)
	var held := await _rim()
	_expect(held > idle + 0.1, "pressed rim extends beyond the hit target")
	for frame in 8:
		await process_frame
	_expect(await _rim() > idle + 0.1, "held rim stays bright")
	_press(false)
	_expect(not Input.is_action_pressed("punch"), "release is immediate")
	var fading := await _rim(3)
	_expect(fading > idle + 0.02 and fading < held, "rim fades after release")
	_expect(absf(await _rim(4) - idle) < 0.01, "rim clears in about 100 ms")
	_press(true)
	_press(false)
	_expect(await _rim() > idle + 0.02, "tap within one frame remains visible")
	_press(true)
	main._punch_hold = main.CHARGE_TIME
	_expect(await _rim() > held + 0.05, "charged rim brightens")
	_press(false, true)
	_expect(absf(await _rim() - idle) < 0.01, "cancel clears charge and glow")
	var arrow := await _red(EAST)
	_press(true, false, EAST)
	_expect(await _red(EAST) > arrow + 0.2, "east arrow lights while steering")
	_press(false, false, EAST)
	_expect(absf(await _red(EAST) - arrow) < 0.01, "arrow follows current direction only")
	main.queue_free()
	await process_frame
	print("touch feedback: %d failures" % failures)
	quit(1 if failures else 0)


func _press(down: bool, canceled := false, pos := BUTTON) -> void:
	var event := InputEventScreenTouch.new()
	event.position = root.get_screen_transform() * pos
	event.pressed = down
	event.canceled = canceled
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _rim(frames := 1) -> float:
	return await _red(BUTTON + Vector2(60, 0), frames)


func _red(pos: Vector2, frames := 1) -> float:
	for frame in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var point := Vector2i(pos * Vector2(image.get_size()) / Vector2(1280, 720))
	return image.get_pixelv(point).r


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
