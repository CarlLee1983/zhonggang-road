extends RefCounted
## Original pixel artwork drawn in the space of the boss's grip or mechanical joint.

const INK := Color("211927")
const STEEL := Color("9caebc")
const SHADOW := Color("516376")
const EDGE := Color("ecf4df")
const BRASS := Color("e6af53")


static func wrench(canvas: CanvasItem, grip: Vector2, angle: float, facing: int, scale_factor: float) -> void:
	canvas.draw_set_transform(grip.round(), angle, Vector2(facing, 1) * scale_factor)
	canvas.draw_rect(Rect2(-22, -10, 93, 20), INK)
	canvas.draw_rect(Rect2(-18, -6, 87, 12), SHADOW)
	canvas.draw_rect(Rect2(-18, -6, 87, 4), STEEL)
	for rib in 4:
		canvas.draw_rect(Rect2(-17 + rib * 6, -8, 3, 16), Color("ce8244"))
	canvas.draw_rect(Rect2(58, -20, 28, 40), INK)
	canvas.draw_rect(Rect2(62, -17, 38, 12), INK)
	canvas.draw_rect(Rect2(62, 5, 38, 12), INK)
	canvas.draw_rect(Rect2(63, -15, 18, 30), SHADOW)
	canvas.draw_rect(Rect2(68, -15, 28, 7), STEEL)
	canvas.draw_rect(Rect2(68, 8, 28, 6), STEEL)
	canvas.draw_rect(Rect2(68, -15, 23, 3), EDGE)
	canvas.draw_rect(Rect2(77, 9, 10, 3), EDGE)
	canvas.draw_rect(Rect2(67, -5, 9, 10), INK)
	canvas.draw_rect(Rect2(69, -3, 5, 6), BRASS)
	canvas.draw_set_transform(Vector2.ZERO)


static func oar(canvas: CanvasItem, grip: Vector2, angle: float, facing: int, scale_factor: float) -> void:
	canvas.draw_set_transform(grip.round(), angle, Vector2(facing, 1) * scale_factor)
	canvas.draw_rect(Rect2(-48, -7, 121, 14), INK)
	canvas.draw_rect(Rect2(-44, -4, 113, 8), Color("924e33"))
	canvas.draw_rect(Rect2(-44, -4, 113, 3), Color("eac185"))
	for band in [-38, -31, 24, 31]:
		canvas.draw_rect(Rect2(band, -6, 3, 12), Color("eddbac"))
	canvas.draw_rect(Rect2(59, -12, 20, 24), INK)
	canvas.draw_rect(Rect2(73, -18, 47, 36), INK)
	canvas.draw_rect(Rect2(116, -14, 12, 28), INK)
	canvas.draw_rect(Rect2(62, -8, 17, 16), Color("c98b4e"))
	canvas.draw_rect(Rect2(76, -14, 42, 28), Color("b77742"))
	canvas.draw_rect(Rect2(116, -10, 8, 20), Color("b77742"))
	canvas.draw_rect(Rect2(78, -13, 40, 6), Color("edbe75"))
	canvas.draw_rect(Rect2(85, 7, 30, 4), Color("7b452e"))
	canvas.draw_rect(Rect2(91, -1, 23, 3), Color("83482d"))
	canvas.draw_rect(Rect2(116, -10, 5, 20), STEEL)
	canvas.draw_set_transform(Vector2.ZERO)


static func tire(canvas: CanvasItem, center: Vector2, angle: float, facing := 1) -> void:
	canvas.draw_set_transform(center.round(), angle, Vector2(facing, 1))
	var rim := PackedVector2Array([Vector2(-20, -12), Vector2(-12, -20), Vector2(12, -20), Vector2(20, -12),
		Vector2(20, 12), Vector2(12, 20), Vector2(-12, 20), Vector2(-20, 12), Vector2(-20, -12)])
	canvas.draw_polyline(rim, INK, 13)
	canvas.draw_polyline(rim, Color("575268"), 8)
	for stud in 8:
		var turn := (stud + 0.5) * TAU / 8.0
		var axis := Vector2(cos(turn), sin(turn))
		canvas.draw_line((axis * 18).round(), (axis * 25).round(), Color("a39a9f"), 3)
	canvas.draw_line(Vector2(-15, 0), Vector2(15, 0), SHADOW, 5)
	canvas.draw_line(Vector2(0, -15), Vector2(0, 15), STEEL, 4)
	canvas.draw_rect(Rect2(-5, -5, 10, 10), BRASS)
	canvas.draw_rect(Rect2(-3, -3, 4, 4), EDGE)
	canvas.draw_set_transform(Vector2.ZERO)


static func anchor(canvas: CanvasItem, eye: Vector2, angle: float, facing: int, hook: bool) -> void:
	canvas.draw_set_transform(eye.round(), angle, Vector2(facing, 1))
	canvas.draw_rect(Rect2(-8, -7, 16, 16), INK)
	canvas.draw_rect(Rect2(-5, -4, 10, 10), STEEL)
	canvas.draw_rect(Rect2(-2, -2, 4, 4), INK)
	canvas.draw_rect(Rect2(-6, 4, 12, 33), INK)
	canvas.draw_rect(Rect2(-3, 6, 6, 29), STEEL)
	if not hook:
		canvas.draw_rect(Rect2(-16, 13, 32, 9), INK)
		canvas.draw_rect(Rect2(-13, 14, 26, 4), BRASS)
	var fluke := PackedVector2Array([Vector2(0, 31), Vector2(-9, 32), Vector2(-16, 27), Vector2(-18, 18)])
	canvas.draw_polyline(fluke, INK, 12)
	canvas.draw_polyline(fluke, SHADOW, 8)
	canvas.draw_polyline(fluke, STEEL, 4)
	canvas.draw_rect(Rect2(-25, 13, 12, 10), INK)
	canvas.draw_rect(Rect2(-23, 14, 7, 5), EDGE)
	if not hook:
		canvas.draw_polyline(PackedVector2Array([Vector2(0, 31), Vector2(9, 32), Vector2(16, 27), Vector2(18, 18)]), INK, 12)
		canvas.draw_polyline(PackedVector2Array([Vector2(0, 31), Vector2(9, 32), Vector2(16, 27), Vector2(18, 18)]), STEEL, 5)
		canvas.draw_rect(Rect2(13, 13, 12, 10), INK)
		canvas.draw_rect(Rect2(16, 14, 7, 5), EDGE)
	canvas.draw_set_transform(Vector2.ZERO)


static func boom(canvas: CanvasItem, joint: Vector2, angle: float, facing: int, extension: float, cord: float) -> Vector2:
	canvas.draw_set_transform(joint.round(), angle, Vector2(facing, 1))
	canvas.draw_rect(Rect2(-14, -13, 97, 26), INK)
	canvas.draw_rect(Rect2(-10, -10, 89, 20), Color("a34d33"))
	canvas.draw_rect(Rect2(-10, -10, 87, 7), Color("f7bd60"))
	canvas.draw_rect(Rect2(62, -7, extension - 62, 14), INK)
	canvas.draw_rect(Rect2(66, -4, extension - 68, 8), SHADOW)
	canvas.draw_rect(Rect2(68, -4, extension - 70, 3), STEEL)
	for x in [14, 34, 54]:
		canvas.draw_line(Vector2(x, 7), Vector2(x + 9, -7), INK, 6)
	for x in [0.0, 75.0, extension]:
		canvas.draw_rect(Rect2(x - 9, -9, 18, 18), INK)
		canvas.draw_rect(Rect2(x - 6, -6, 12, 12), SHADOW)
		canvas.draw_rect(Rect2(x - 4, -5, 7, 6), STEEL)
		canvas.draw_rect(Rect2(x - 2, -2, 4, 4), BRASS)
	canvas.draw_set_transform(Vector2.ZERO)
	var tip := joint + Vector2(extension * facing, 0).rotated(angle)
	var eye := tip + Vector2(0, cord)
	canvas.draw_line(tip.round(), eye.round(), INK, 7)
	canvas.draw_line(tip.round(), eye.round(), STEEL, 3)
	return eye


static func briefcase(canvas: CanvasItem, grip: Vector2, angle: float, facing: int, tint: Color) -> void:
	canvas.draw_set_transform(grip.round(), angle, Vector2(facing, 1))
	var leather := Color("804861") * tint
	var shine := Color("b97783") * tint
	canvas.draw_rect(Rect2(-13, -4, 26, 5), INK)
	for side in [-1, 1]:
		canvas.draw_rect(Rect2(side * 10 - 3, -1, 6, 14), INK)
		canvas.draw_rect(Rect2(side * 10 - 1, 2, 3, 9), BRASS)
	canvas.draw_rect(Rect2(-35, 10, 70, 41), INK)
	canvas.draw_rect(Rect2(-32, 7, 64, 47), INK)
	canvas.draw_rect(Rect2(-32, 11, 64, 38), leather)
	canvas.draw_rect(Rect2(-29, 10, 58, 6), shine)
	canvas.draw_rect(Rect2(-30, 25, 60, 3), INK)
	canvas.draw_rect(Rect2(-27, 46, 54, 2), shine)
	for latch in [-19, 16]:
		canvas.draw_rect(Rect2(latch - 2, 21, 10, 13), INK)
		canvas.draw_rect(Rect2(latch, 22, 6, 9), BRASS)
		canvas.draw_rect(Rect2(latch, 22, 4, 3), EDGE)
	for x in [-31, 26]:
		canvas.draw_rect(Rect2(x, 11, 5, 5), STEEL)
		canvas.draw_rect(Rect2(x, 44, 5, 5), SHADOW)
	canvas.draw_set_transform(Vector2.ZERO)
