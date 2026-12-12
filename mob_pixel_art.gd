extends RefCounted

const Station = preload("res://station.gd")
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


static func loader(canvas: CanvasItem, elite: bool, lift: float, piston: int, tread: int, lit: bool, tint: Color) -> void:
	var paint := Color("e69957") if elite else Color("c8964e")
	var shade := Color("824761") if elite else Color("805a36")
	var light := Color("ffb494") if elite else Color("ffe5a1")
	var joint_y := -16.0 - roundf(lift / PIXEL)
	_track(canvas, -25 if elite else -18, -12, 38 if elite else 29, tread, tint)
	if elite:
		_poly(canvas, [Vector2(-30, -14), Vector2(-28, -29), Vector2(-21, -35),
			Vector2(0, -35), Vector2(10, -29), Vector2(13, -14), Vector2(8, -8), Vector2(-25, -9)], INK * tint)
		_poly(canvas, [Vector2(-27, -16), Vector2(-25, -29), Vector2(-20, -32),
			Vector2(-1, -32), Vector2(8, -28), Vector2(10, -17), Vector2(6, -11), Vector2(-23, -12)], shade * tint)
		_plate(canvas, Rect2(-27, -24, 26, 10), paint, tint)
		_rect(canvas, Rect2(-24, -22, 17, 2), light * tint)
		_rect(canvas, Rect2(-25, -17, 20, 4), Color("5d4057") * tint)
		for i in 4:
			_rect(canvas, Rect2(-24 + i * 4, -16, 2, 2), AMBER * tint)
		_rect(canvas, Rect2(-4, -22, 2, 2), STEEL_LIGHT * tint)
		_poly(canvas, [Vector2(-27, -28), Vector2(-20, -32), Vector2(-8, -32),
			Vector2(-11, -29), Vector2(-20, -29), Vector2(-24, -27)], light * tint)
		_rect(canvas, Rect2(-24, -28, 6, 1), IVORY * tint)
		_plate(canvas, Rect2(-9, -46, 24, 19), STEEL, tint)
		_rect(canvas, Rect2(-6, -44, 17, 5), paint * tint)
		_rect(canvas, Rect2(-6, -44, 17, 2), light * tint)
		_rect(canvas, Rect2(-4, -43, 5, 1), IVORY * tint)
		_rect(canvas, Rect2(9, -43, 2, 2), shade * tint)
		_rect(canvas, Rect2(-6, -38, 17, 8), INK * tint)
		_rect(canvas, Rect2(-4, -36, 5, 3), light * tint)
		_rect(canvas, Rect2(5, -36, 4, 3), light * tint)
		_plate(canvas, Rect2(-17, -44, 5, 13), STEEL_LIGHT, tint)
		_rect(canvas, Rect2(-16, -45, 3, 4), MINT * tint)
	else:
		_poly(canvas, [Vector2(-21, -12), Vector2(-22, -22), Vector2(-17, -28),
			Vector2(3, -28), Vector2(12, -23), Vector2(14, -12), Vector2(7, -8), Vector2(-17, -8)], INK * tint)
		_poly(canvas, [Vector2(-19, -13), Vector2(-20, -22), Vector2(-16, -26), Vector2(3, -26),
			Vector2(10, -22), Vector2(12, -13), Vector2(4, -11), Vector2(-16, -11)], shade * tint)
		_rect(canvas, Rect2(-18, -24, 24, 8), paint * tint)
		_rect(canvas, Rect2(-17, -24, 17, 2), light * tint)
		_rect(canvas, Rect2(-16, -21, 10, 5), INK * tint)
		for i in 3:
			_rect(canvas, Rect2(-15 + i * 3, -20, 2, 3), STEEL_LIGHT * tint)
		_rect(canvas, Rect2(-4, -20, 2, 3), MINT * tint)
		_rect(canvas, Rect2(2, -21, 3, 3), shade * tint)
		_rect(canvas, Rect2(-18, -15, 14, 1), paint * tint)
		_rect(canvas, Rect2(-6, -15, 2, 2), shade * tint)
		_plate(canvas, Rect2(-7, -43, 20, 18), STEEL, tint)
		_rect(canvas, Rect2(-5, -41, 16, 3), paint * tint)
		_rect(canvas, Rect2(-4, -37, 15, 8), INK * tint)
		_rect(canvas, Rect2(-1, -35, 8, 3), MINT * tint)
		_rect(canvas, Rect2(1, -35, 4, 1), IVORY * tint)
		_rect(canvas, Rect2(-3, -36, 1, 5), STEEL * tint)
		_rect(canvas, Rect2(9, -37, 1, 6), STEEL_LIGHT * tint)
		_rect(canvas, Rect2(-2, -28, 9, 1), STEEL_LIGHT * tint)
		_plate(canvas, Rect2(-5, -47, 6, 5), paint, tint)
		_rect(canvas, Rect2(-4, -46, 4, 2), light * tint if lit else shade * tint)
	_track(canvas, -22 if elite else -15, -8, 41 if elite else 29, tread, tint)
	_plate(canvas, Rect2(10, -36, 10, 30), STEEL, tint)
	_rect(canvas, Rect2(12, -33, 3, 24), STEEL_LIGHT * tint)
	_rect(canvas, Rect2(17, -33, 2, 24), INK * tint)
	_rect(canvas, Rect2(13, -32, 1, 17), IVORY * tint)
	for y in [-33, -9]:
		_rect(canvas, Rect2(15, y, 2, 2), paint * tint)
	_plate(canvas, Rect2(14, joint_y, 10, 9), paint, tint)
	_rect(canvas, Rect2(15, joint_y + 2, 6, 2), light * tint)
	_rect(canvas, Rect2(16, joint_y + 4, 3, 3), shade * tint)
	_rect(canvas, Rect2(17, joint_y + 4, 1, 1), IVORY * tint)
	var end := 33 + piston if elite else 29 + piston
	for offset in [3, 8] if elite else [5]:
		_rect(canvas, Rect2(20, joint_y + offset, end - 19, 4), INK * tint)
		_rect(canvas, Rect2(20, joint_y + offset + 1, end - 21, 1), light * tint)
	if elite:
		_rect(canvas, Rect2(end - 5, joint_y + 4, 6, 7), INK * tint)
		_rect(canvas, Rect2(end - 3, joint_y + 2, 2, 6), paint * tint)


static func machine_detail(canvas: CanvasItem, kind: int, tint: Color) -> void:
	# Position fittings on the atlas pixel grid so they follow the existing casing.
	var origin := Vector2(-27, -146.0 / PIXEL)
	match kind:
		Station.PATROL_KIND:
			_rect(canvas, Rect2(origin + Vector2(20, 5), Vector2(11, 1)), Color("45738c") * tint)
			_rect(canvas, Rect2(origin + Vector2(14, 35), Vector2(5, 1)), IVORY * tint)
			_poly(canvas, [Vector2(33, 31), Vector2(35, 26), Vector2(46, 23), Vector2(48, 24),
				Vector2(46, 24), Vector2(36, 27), Vector2(34, 31)], Color("a0c7d6") * tint, origin)
			_rect(canvas, Rect2(origin + Vector2(17, 44), Vector2(4, 2)), STEEL_LIGHT * tint)
		Station.TOW_KIND:
			_poly(canvas, [Vector2(12, 14), Vector2(13, 14), Vector2(10, 24), Vector2(8, 24)],
				AMBER * tint, origin)
			_rect(canvas, Rect2(origin + Vector2(8, 25), Vector2(4, 2)), STEEL_LIGHT * tint)
			for x in [18, 22, 26]:
				_rect(canvas, Rect2(origin + Vector2(x, 33), Vector2(2, 1)), AMBER * tint)
			_rect(canvas, Rect2(origin + Vector2(12, 44), Vector2(6, 1)), STEEL_LIGHT * tint)
		Station.GURNEY_KIND:
			_rect(canvas, Rect2(origin + Vector2(8, 11), Vector2(2, 3)), IVORY * tint)
			_rect(canvas, Rect2(origin + Vector2(24, 32), Vector2(17, 1)), MINT * tint)
			for point in [Vector2(16, 35), Vector2(30, 38), Vector2(42, 41)]:
				_rect(canvas, Rect2(origin + point, Vector2(2, 2)), STEEL * tint)
		Station.COURIER_KIND:
			_rect(canvas, Rect2(origin + Vector2(9, 18), Vector2(9, 1)), IVORY * tint)
			_rect(canvas, Rect2(origin + Vector2(28, 8), Vector2(10, 1)), MINT * tint)
			_rect(canvas, Rect2(origin + Vector2(43, 28), Vector2(4, 1)), IVORY * tint)
			_rect(canvas, Rect2(origin + Vector2(38, 44), Vector2(5, 1)), STEEL_LIGHT * tint)
		Station.BROADCAST_KIND:
			_rect(canvas, Rect2(origin + Vector2(8, 17), Vector2(2, 2)), Color("ffe0f0") * tint)
			_rect(canvas, Rect2(origin + Vector2(46, 13), Vector2(3, 1)), IVORY * tint)
			for x in [23, 25, 27]:
				_rect(canvas, Rect2(origin + Vector2(x, 35), Vector2(1, 1)), Color("ff98cb") * tint)
			_rect(canvas, Rect2(origin + Vector2(13, 41), Vector2(7, 1)), Color("9064a1") * tint)
		Station.CONTAINER_KIND:
			_poly(canvas, [Vector2(6, 13), Vector2(24, 11), Vector2(34, 10), Vector2(40, 13),
				Vector2(34, 11), Vector2(24, 12), Vector2(6, 14)], Color("e69a69") * tint, origin)
			_rect(canvas, Rect2(origin + Vector2(10, 21), Vector2(8, 4)), Color("c18259") * tint)
			_rect(canvas, Rect2(origin + Vector2(11, 22), Vector2(5, 1)), AMBER * tint)
			_rect(canvas, Rect2(origin + Vector2(36, 42), Vector2(9, 1)), Color("8f9c67") * tint)


static func _track(canvas: CanvasItem, x: int, y: int, width: int, tread: int, tint: Color) -> void:
	_poly(canvas, [Vector2(x, y + 2), Vector2(x + 3, y), Vector2(x + width - 3, y),
		Vector2(x + width, y + 2), Vector2(x + width, y + 6), Vector2(x + width - 3, y + 8),
		Vector2(x + 3, y + 8), Vector2(x, y + 6)], INK * tint)
	_rect(canvas, Rect2(x + 2, y + 2, width - 4, 4), STEEL * tint)
	_rect(canvas, Rect2(x + 4, y + 1, width - 8, 1), STEEL_LIGHT * tint)
	_rect(canvas, Rect2(x + 4, y + 6, width - 8, 1), Color("313649") * tint)
	for at in range(x + 3 + tread, x + width - 3, 5):
		_rect(canvas, Rect2(at, y + 3, 2, 2), STEEL_LIGHT * tint)


static func _plate(canvas: CanvasItem, box: Rect2, fill: Color, tint: Color) -> void:
	_rect(canvas, box, INK * tint)
	_rect(canvas, box.grow(-1), fill * tint)


static func _rect(canvas: CanvasItem, box: Rect2, color: Color) -> void:
	canvas.draw_rect(Rect2(box.position * PIXEL, box.size * PIXEL), color)


static func _poly(canvas: CanvasItem, points: Array[Vector2], color: Color, origin := Vector2.ZERO) -> void:
	var pixels := PackedVector2Array()
	for p in points:
		pixels.append((p + origin) * PIXEL)
	canvas.draw_colored_polygon(pixels, color)
