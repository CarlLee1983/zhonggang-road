extends SceneTree

const EndingView = preload("res://ending_view.gd")


class Frame:
	var backdrop := ""
	var labels: Array[String] = []
	var actors: Array[Rect2] = []
	var feet: Array[Vector2] = []
	var origin := Vector2.ZERO

	func draw_texture_rect(texture, _rect, _tile):
		backdrop = texture.resource_path.get_file()

	func draw_texture_rect_region(texture, _dest, src):
		if texture.resource_path.ends_with("harbor-street.png"):
			backdrop = texture.resource_path.get_file()
		else:
			actors.append(src)
			feet.append(origin)

	func draw_set_transform(position, _angle = 0, _scale = Vector2.ONE):
		origin = position

	func draw_circle(_pos, _radius, _color):
		pass

	func draw_rect(_rect, _color):
		pass

	func draw_string(_font, _pos, value, _align, _width, _size, _color):
		labels.append(value)


func _frame(time: float) -> Frame:
	var canvas := Frame.new()
	EndingView.draw_full(canvas, null, time, 3723.5, 47, 2, 605)
	return canvas


func _initialize() -> void:
	var found := _frame(1.5)
	var freed := _frame(2.6)
	if found.backdrop != "harbor-street.png" or found.actors.size() != 2 or freed.actors.size() != 2 \
			or found.actors[1] == freed.actors[1]:
		push_error("A-Hao must find A-Kai at the port and free him before the escape")
		quit(1)
		return
	var son := {}
	var father := {}
	var last := Vector2.ZERO
	for step in 5:
		var shot := _frame(3.26 + step * 0.12)
		if shot.actors.size() != 4 or shot.feet[2].x <= last.x or shot.feet[3].x <= last.y:
			push_error("Both father and son run to the right past the reunited friends")
			quit(1)
			return
		last = Vector2(shot.feet[2].x, shot.feet[3].x)
		son[shot.actors[2]] = true
		if step > 0:
			father[shot.actors[3]] = true
	if son.size() != 4 or father.size() != 4 or _frame(5.8).backdrop != "harbor-dawn.png":
		push_error("Each runner needs all four strides before the dawn ending")
		quit(1)
		return
	var dawn := _frame(7.6)
	if "「走啦，回第二市場！菜頭粿、米腸加蛋，我請！」" not in dawn.labels or "01:02:03" in dawn.labels:
		push_error("Leave the breakfast invitation on screen before showing statistics")
		quit(1)
		return
	var results := _frame(EndingView.SCORE_REVEAL + 0.5)
	for label in ["01:02:03", "47", "2", "$605", "R"]:
		if label not in results.labels:
			push_error("Missing result or replay prompt: " + label)
			quit(1)
			return
	print("Port ending: rescue, escape, dawn, statistics and replay prompt passed")
	quit()
