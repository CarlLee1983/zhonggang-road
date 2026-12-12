extends RefCounted
## Pixel art positioned relative to the boss's grip or mechanical joint.

enum Gear {
	BRIEFCASE, WRENCH, OAR, TIRE,
	ANCHOR, HOOK, BOOM, PISTON,
	CONTAINER, CRATE, GLOVE, SKATE,
	CARD, BANKNOTE, METEOR, FEATHER,
}

const ATLAS := preload("res://assets/boss-gear.png")
const FRAMES := [
	Rect2(29, 58, 258, 223), Rect2(326, 112, 286, 117),
	Rect2(634, 121, 298, 97), Rect2(958, 30, 273, 278),
	Rect2(29, 330, 257, 297), Rect2(393, 321, 128, 306),
	Rect2(619, 427, 313, 94), Rect2(945, 421, 309, 111),
	Rect2(6, 689, 303, 201), Rect2(347, 656, 247, 251),
	Rect2(634, 672, 294, 222), Rect2(965, 639, 276, 280),
	Rect2(14, 1007, 286, 174), Rect2(322, 1017, 296, 157),
	Rect2(649, 963, 269, 251), Rect2(937, 1031, 310, 121),
]
const INK := Color("211927")
const STEEL := Color("9caebc")


static func item(canvas: CanvasItem, index: int, center: Vector2, size: Vector2,
		angle := 0.0, facing := 1, tint := Color.WHITE) -> void:
	_draw(canvas, index, center, Rect2(-size * 0.5, size), angle, facing, 1.0, tint)


static func wrench(canvas: CanvasItem, grip: Vector2, angle: float, facing: int, scale_factor: float) -> void:
	_draw(canvas, Gear.WRENCH, grip, Rect2(-22, -25, 122, 50), angle, facing, scale_factor)


static func oar(canvas: CanvasItem, grip: Vector2, angle: float, facing: int, scale_factor: float) -> void:
	_draw(canvas, Gear.OAR, grip, Rect2(-48, -23, 176, 46), angle, facing, scale_factor)


static func tire(canvas: CanvasItem, center: Vector2, angle: float, facing := 1) -> void:
	item(canvas, Gear.TIRE, center, Vector2(55, 55), angle, facing)


static func anchor(canvas: CanvasItem, eye: Vector2, angle: float, facing: int, hook: bool) -> void:
	var index := Gear.HOOK if hook else Gear.ANCHOR
	# Put the center of the ring at the end of the cable.
	var bounds := Rect2(-11, -7, 22, 51) if hook else Rect2(-24, -8, 48, 53)
	_draw(canvas, index, eye, bounds, angle, facing)


static func boom(canvas: CanvasItem, joint: Vector2, angle: float, facing: int, extension: float, cord: float) -> Vector2:
	var root := joint.round()
	canvas.draw_set_transform(root, angle, Vector2(facing, 1))
	# Slide the fixed-length rod behind the housing. Its pulley follows the cable.
	canvas.draw_texture_rect_region(ATLAS, Rect2(extension - 82, -16, 100, 32), FRAMES[Gear.PISTON])
	canvas.draw_texture_rect_region(ATLAS, Rect2(-13, -14, 92, 28), FRAMES[Gear.BOOM])
	canvas.draw_set_transform(Vector2.ZERO)
	var tip := root + Vector2(extension * facing, 0).rotated(angle)
	var eye := tip + Vector2(0, cord)
	canvas.draw_line(tip.round(), eye.round(), INK, 7)
	canvas.draw_line(tip.round(), eye.round(), STEEL, 3)
	return eye


static func briefcase(canvas: CanvasItem, grip: Vector2, angle: float, facing: int, tint: Color) -> void:
	# The horizontal handle crosses the fist at local y = 0.
	_draw(canvas, Gear.BRIEFCASE, grip, Rect2(-35, -5, 70, 61), angle, facing, 1.0, tint)


static func _draw(canvas: CanvasItem, index: int, origin: Vector2, bounds: Rect2,
		angle: float, facing: int, scale_factor := 1.0, tint := Color.WHITE) -> void:
	canvas.draw_set_transform(origin.round(), angle, Vector2(facing, 1) * scale_factor)
	canvas.draw_texture_rect_region(ATLAS, bounds, FRAMES[index], tint)
	canvas.draw_set_transform(Vector2.ZERO)
