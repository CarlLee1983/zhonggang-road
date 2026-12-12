extends RefCounted

const PIXEL := 3.0
const INK := Color("17172f")
const STEEL := Color("46566d")
const STEEL_LIGHT := Color("8898ae")
const IVORY := Color("fff2d2")
const AMBER := Color("ffce70")
const MINT := Color("8fffe3")


static func runner_scarf(canvas: CanvasItem, at: Vector2, flutter: int, tint: Color) -> void:
	var origin := (at / PIXEL).round()
	_poly(canvas, [Vector2(4, -2), Vector2(-4, -2), Vector2(-15, -5 + flutter),
		Vector2(-22, -8 + flutter), Vector2(-19, -3 + flutter), Vector2(-23, -1 + flutter),
		Vector2(-14, 2 + flutter), Vector2(-3, 3), Vector2(5, 2)], INK * tint, origin)
	_poly(canvas, [Vector2(4, -1), Vector2(-4, -1), Vector2(-17, -5 + flutter),
		Vector2(-19, -6 + flutter), Vector2(-15, -1 + flutter), Vector2(-20, -1 + flutter),
		Vector2(-13, 1 + flutter), Vector2(-3, 2), Vector2(4, 1)], Color("d45257") * tint, origin)
	_rect(canvas, Rect2(origin + Vector2(-12, -1 + flutter), Vector2(7, 1)), Color("ff9776") * tint)


static func runner_helmet(canvas: CanvasItem, at: Vector2, kind: int, tint: Color) -> void:
	var origin := (at / PIXEL).round()
	if kind == 1:
		_poly(canvas, [Vector2(-11, 3), Vector2(-11, -3), Vector2(-8, -7), Vector2(-4, -9),
			Vector2(6, -9), Vector2(10, -6), Vector2(12, -2), Vector2(14, 0), Vector2(13, 4),
			Vector2(1, 4), Vector2(-3, 2), Vector2(-6, 6), Vector2(-9, 6)], INK * tint, origin)
		_poly(canvas, [Vector2(-10, 2), Vector2(-10, -2), Vector2(-7, -6), Vector2(-3, -8),
			Vector2(5, -8), Vector2(9, -5), Vector2(10, -2), Vector2(0, -1), Vector2(-4, 1),
			Vector2(-6, 4), Vector2(-8, 4)], Color("287c79") * tint, origin)
		_rect(canvas, Rect2(origin + Vector2(-5, -6), Vector2(11, 2)), Color("8ed9bd") * tint)
		_rect(canvas, Rect2(origin + Vector2(0, 0), Vector2(12, 2)), MINT * tint)
		_rect(canvas, Rect2(origin + Vector2(8, 0), Vector2(3, 1)), IVORY * tint)
		_rect(canvas, Rect2(origin + Vector2(-8, 1), Vector2(3, 2)), Color("f48264") * tint)
	else:
		_poly(canvas, [Vector2(-12, -2), Vector2(-16, -5), Vector2(-9, -6), Vector2(-6, -9),
			Vector2(6, -9), Vector2(11, -6), Vector2(12, -3), Vector2(15, -1), Vector2(15, 1),
			Vector2(7, 1), Vector2(4, 2), Vector2(-1, 6), Vector2(-7, 6), Vector2(-11, 2)], INK * tint, origin)
		_poly(canvas, [Vector2(-10, -3), Vector2(-12, -4), Vector2(-8, -5), Vector2(-5, -8),
			Vector2(5, -8), Vector2(9, -6), Vector2(11, -2), Vector2(6, -1), Vector2(2, 1),
			Vector2(-2, 4), Vector2(-7, 4), Vector2(-9, 1)], Color("73519c") * tint, origin)
		_rect(canvas, Rect2(origin + Vector2(-7, -5), Vector2(14, 2)), Color("d2a0d4") * tint)
		_rect(canvas, Rect2(origin + Vector2(-6, 0), Vector2(4, 3)), AMBER * tint)
		_rect(canvas, Rect2(origin + Vector2(10, -1), Vector2(4, 1)), IVORY * tint)


static func bruiser_gear(canvas: CanvasItem, head: Vector2, hand: Vector2, tint: Color) -> void:
	var origin := (head / PIXEL).round()
	_poly(canvas, [Vector2(-12, 1), Vector2(-12, -3), Vector2(-9, -8), Vector2(-5, -10),
		Vector2(4, -10), Vector2(9, -8), Vector2(12, -4), Vector2(13, -1), Vector2(15, -1),
		Vector2(15, 2), Vector2(11, 4), Vector2(-10, 3)], INK * tint, origin)
	_poly(canvas, [Vector2(-10, 0), Vector2(-10, -3), Vector2(-8, -7), Vector2(-4, -9),
		Vector2(4, -9), Vector2(8, -7), Vector2(11, -3), Vector2(11, 0)], Color("e68b50") * tint, origin)
	_rect(canvas, Rect2(origin + Vector2(-4, -7), Vector2(10, 4)), AMBER * tint)
	_rect(canvas, Rect2(origin + Vector2(-3, -7), Vector2(7, 1)), IVORY * tint)
	_rect(canvas, Rect2(origin + Vector2(-10, 0), Vector2(24, 2)), AMBER * tint)
	_rect(canvas, Rect2(origin + Vector2(-8, 2), Vector2(18, 1)), Color("925645") * tint)

	origin = (hand / PIXEL).round()
	_poly(canvas, [Vector2(-8, -4), Vector2(-5, -7), Vector2(3, -7), Vector2(7, -4),
		Vector2(8, 1), Vector2(5, 5), Vector2(-6, 6), Vector2(-8, 3)], INK * tint, origin)
	_poly(canvas, [Vector2(-7, -3), Vector2(-4, -6), Vector2(3, -6), Vector2(6, -3),
		Vector2(7, 1), Vector2(4, 4), Vector2(-5, 5), Vector2(-7, 3)], STEEL * tint, origin)
	_rect(canvas, Rect2(origin + Vector2(-3, -5), Vector2(7, 2)), STEEL_LIGHT * tint)
	_rect(canvas, Rect2(origin + Vector2(4, -3), Vector2(2, 4)), IVORY * tint)
	for i in 3:
		_rect(canvas, Rect2(origin + Vector2(-5 + i * 3, 2), Vector2(2, 1)), AMBER * tint)


static func _rect(canvas: CanvasItem, box: Rect2, color: Color) -> void:
	canvas.draw_rect(Rect2(box.position * PIXEL, box.size * PIXEL), color)


static func _poly(canvas: CanvasItem, points: Array[Vector2], color: Color, origin := Vector2.ZERO) -> void:
	var pixels := PackedVector2Array()
	for p in points:
		pixels.append((p + origin) * PIXEL)
	canvas.draw_colored_polygon(pixels, color)
