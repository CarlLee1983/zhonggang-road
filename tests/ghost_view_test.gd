extends SceneTree

const Ending = preload("res://ghost_ending.gd")
const View = preload("res://ghost_view.gd")


class Frame:
	var sprites := []
	var labels := []

	func draw_string(_font, _position, text, _alignment, _width, _size, _color):
		labels.append(text)

	func draw_texture_rect(_texture, _dest, _tile, _tint = Color.WHITE):
		pass

	func draw_circle(_position, _radius, _color):
		pass

	var pos := Vector2.ZERO
	var scale := Vector2.ONE

	func draw_set_transform(at, _angle = 0, zoom = Vector2.ONE):
		pos = at
		scale = zoom

	func draw_texture_rect_region(texture, dest, src, tint = Color.WHITE):
		sprites.append([texture.resource_path.get_file(), dest, src, pos, scale, tint.a])

	func draw_rect(_rect, _color):
		pass


func _initialize() -> void:
	var frame := Frame.new()
	View.draw(frame, "captain", 4, Vector2(654, 595))
	if frame.sprites[0] != ["captain.png", Rect2(-171, -226, 294, 233),
			Rect2(388, 422, 475, 376), Vector2(654, 595), Vector2.ONE, 1.0]:
		push_error("Captain's tidal punch must include the full wave and retain its foot pivot")
		quit(1)
		return
	View.draw(frame, "plaza_dancer", 7, Vector2(700, 595), -1, 0.86)
	if frame.sprites[1][4] != Vector2(-1.17, 1.17) or not is_equal_approx(frame.sprites[1][5], 0.86):
		push_error("Ballroom dancer needs the mirrored translucent preview scale")
		quit(1)
		return
	View.draw(frame, "hero-run", 3, Vector2.ZERO, -1)
	if frame.sprites[2][2] != Rect2(940, 0, 313, 313) or frame.sprites[2][4] != Vector2(-1, 1):
		push_error("Mirror must keep the exact rightmost running crop")
		quit(1)
		return
	View.background(frame, 7)
	if frame.sprites[3].slice(0, 3) != ["end.png", Rect2(0, 0, 1280, 720), Rect2(839, 474, 830, 464)]:
		push_error("Route 300 needs the bottom-right scene without its gutters")
		quit(1)
		return
	var clues := Frame.new()
	Ending.draw_intro(clues, null, 5.99)
	if clues.sprites.size() != 4 or clues.labels.slice(0, 3) != ["單程車票", "泛黃照片", "乘客名冊"]:
		push_error("Show all three keepsakes before the fourth flash")
		quit(1)
		return
	var flash := Frame.new()
	Ending.draw_intro(flash, null, 6.0)
	if flash.sprites.size() != 3 or "燈塔第四閃……出貨的暗號！" not in flash.labels:
		push_error("The fourth flash explains the shipping signal without assuming eight clues")
		quit(1)
		return
	var early := _ending(1.0, false)
	var port := _ending(3.0, false)
	var goodbye := _ending(2.88, true)
	var station := _ending(5.0, true)
	var bus := _ending(7.2, true)
	if "阿凱：回到台中港了。還趕得上早餐吧？" not in early.labels \
			or "下一站，第二市場。　「我的菜頭粿要加蛋！」" not in bus.labels \
			or "阿凱，你還記得船上那些人嗎？" not in port.labels or port.sprites[0][0] != "sea.png" \
			or not is_equal_approx(goodbye.sprites[-1][5], 0.475) \
			or station.sprites[0][2] != Rect2(3, 474, 830, 464) \
			or bus.sprites[0][2] != Rect2(839, 474, 830, 464) or bus.sprites.size() != 1:
		push_error("Only the complete ending should fade the passenger and cut to the station and bus")
		quit(1)
		return
	for complete in [false, true]:
		var credits := _ending(11.0 if complete else 6.0, complete)
		if "感謝遊玩" not in credits.labels or "R" in credits.labels:
			push_error("Show credits before results")
			quit(1)
			return
		var results := _ending(30.0, complete)
		for label in ["01:02:03", "47", "2", "$605", "R", "本章最高連擊 9    最高評級 A 真功夫    加成 +$60"]:
			if label not in results.labels:
				push_error("Missing result " + label)
				quit(1)
				return
	print("Ghost ship artwork, lighthouse, both endings and results passed")
	quit()


func _ending(time: float, complete: bool) -> Frame:
	var shot := Frame.new()
	Ending.draw_ending(shot, null, time, complete, 3723.5, 47, 2, 605, "本章最高連擊 9    最高評級 A 真功夫    加成 +$60")
	return shot
