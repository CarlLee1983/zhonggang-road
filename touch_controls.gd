extends CanvasLayer

const Layout = preload("res://touch_layout.gd")
const FADE_SECONDS := 0.1

var canvas := Node2D.new()
var fingers := {}
var held := {}
var _afterglow := {}
var _web_cancel: JavaScriptObject


func _ready() -> void:
	add_child(canvas)
	canvas.draw.connect(_paint)
	visible = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	get_viewport().size_changed.connect(cancel_all)
	if OS.has_feature("web"):
		var window := JavaScriptBridge.get_interface("window")
		visible = visible or window.navigator.maxTouchPoints > 0
		# Godot Web delivers touchcancel as touchend. Cancel before the canvas listener.
		_web_cancel = JavaScriptBridge.create_callback(_on_web_cancel)
		for kind in ["touchcancel", "blur", "resize"]:
			window.addEventListener(kind, _web_cancel, kind != "blur")


func _exit_tree() -> void:
	if _web_cancel != null:
		var window := JavaScriptBridge.get_interface("window")
		for kind in ["touchcancel", "blur", "resize"]:
			window.removeEventListener(kind, _web_cancel, kind != "blur")
	cancel_all()


func _on_web_cancel(args: Array) -> void:
	var event: JavaScriptObject = args[0]
	if event.type == "blur" and visible:
		get_parent()._pause_on_focus_loss()
		return
	if event.type != "touchcancel":
		cancel_all()
		return
	# Godot Web uses each changed touch's identifier as the screen touch index.
	var touches: JavaScriptObject = event.changedTouches
	for i in int(touches.length):
		_cancel_finger(int(touches.item(i).identifier))


func _cancel_finger(index: int) -> void:
	if fingers.has(index):
		_release(index, true)


func cancel_all() -> void:
	_afterglow.clear()
	for index: int in fingers.keys():
		_release(index, true)


func _process(dt: float) -> void:
	for action: String in _afterglow.keys():
		_afterglow[action] -= dt / FADE_SECONDS
		if _afterglow[action] <= 0.0:
			_afterglow.erase(action)
	if visible:
		canvas.queue_redraw()


func _paint() -> void:
	Layout.paint(canvas, get_parent(), Layout.buttons(get_parent()), held.keys(), _afterglow)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.canceled:
			_cancel_finger(event.index)
		elif event.pressed:
			show()
			_press(event.index, event.position)
		elif fingers.has(event.index):
			var finger: Dictionary = fingers[event.index]
			_release(event.index, not finger.pad and event.position.distance_to(finger.center) > finger.radius)
	elif event is InputEventScreenDrag and fingers.has(event.index):
		var finger: Dictionary = fingers[event.index]
		if finger.pad:
			_steer(event.index, event.position, true)
		elif event.position.distance_to(finger.center) > finger.radius:
			_release(event.index, true)


func _press(index: int, pos: Vector2) -> void:
	var pad := Layout.pad_center(get_parent())
	var radius := Layout.pad_radius(get_parent())
	if Layout.has_pad(get_parent()) and pos.distance_to(pad) <= radius:
		fingers[index] = {"center": pad, "radius": radius, "pad": true, "actions": []}
		_steer(index, pos)
		return
	var buttons := Layout.buttons(get_parent())
	for action: String in buttons:
		var center: Vector2 = buttons[action][0]
		if pos.distance_to(center) <= Layout.RADIUS:
			fingers[index] = {"center": center, "radius": Layout.RADIUS, "pad": false, "actions": [action]}
			_set_key(action, true)
			return


func _steer(index: int, pos: Vector2, sliding := false) -> void:
	var offset: Vector2 = pos - fingers[index].center
	var next := []
	if offset.length() >= 30.0:
		var direction := offset.normalized()
		if absf(direction.x) >= 0.383:
			next.append("east" if direction.x > 0 else "west")
		if absf(direction.y) >= 0.383:
			next.append("south" if direction.y > 0 else "north")
	var previous: Array = fingers[index].actions
	for action: String in previous:
		if action not in next:
			_set_key(action, false, sliding)
	for action: String in next:
		if action not in previous:
			_set_key(action, true, sliding)
	fingers[index].actions = next


func _release(index: int, canceled := false) -> void:
	for action: String in fingers[index].actions:
		if held[action] == 1:
			if canceled:
				get_parent().cancel_touch(action)
			elif not fingers[index].pad:
				_afterglow[action] = 1.0
		_set_key(action, false)
	fingers.erase(index)


func _set_key(action: String, pressed: bool, sliding := false) -> void:
	var count: int = held.get(action, 0) + (1 if pressed else -1)
	if count > 0:
		_afterglow.erase(action)
		held[action] = count
	else:
		held.erase(action)
	if count != (1 if pressed else 0):
		return
	var key := InputEventKey.new()
	# Keep the InputMap device and distinguish gestures for double-tap detection.
	key.set_meta("touch", "slide" if sliding else "tap")
	key.physical_keycode = get_parent().KEYS[action][0]
	key.pressed = pressed
	Input.parse_input_event(key)
