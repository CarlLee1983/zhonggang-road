extends RefCounted

const Station = preload("res://station.gd")
const ATLAS = preload("res://assets/street-machines.png")
# Normal and elite frames share a row, with only the loaders getting a second pose.
# The bounds trim the transparent gutter so each chassis can sit on its wheels.
const LOADER_FRAMES := [Rect2(37, 78, 241, 193), Rect2(340, 55, 266, 217)]
const RAISED_FRAMES := [Rect2(665, 78, 247, 194), Rect2(963, 50, 268, 222)]
const STREET_FRAMES := {
	Station.PATROL_KIND: [Rect2(51, 362, 209, 220), Rect2(352, 354, 238, 228)],
	Station.TOW_KIND: [Rect2(657, 382, 252, 200), Rect2(950, 368, 287, 214)],
	Station.GURNEY_KIND: [Rect2(36, 675, 233, 222), Rect2(344, 668, 253, 229)],
	Station.COURIER_KIND: [Rect2(666, 678, 237, 217), Rect2(964, 668, 257, 227)],
	Station.BROADCAST_KIND: [Rect2(40, 993, 219, 219), Rect2(342, 959, 231, 253)],
	Station.CONTAINER_KIND: [Rect2(647, 1013, 259, 199), Rect2(959, 993, 274, 219)],
}


static func texture(canvas: CanvasItem, kind: int, tint: Color, elite: bool, raised := false) -> void:
	var loader := kind < Station.PATROL_KIND
	var frames: Array = (RAISED_FRAMES if raised else LOADER_FRAMES) if loader else STREET_FRAMES[kind]
	var source: Rect2 = frames[int(elite)]
	var size := source.size * (0.64 if loader else minf(174.0 / source.size.x, 134.0 / source.size.y))
	var center := 0.46 if loader else 0.5
	var target := Rect2(Vector2(-size.x * center, -size.y), size)
	canvas.draw_texture_rect_region(ATLAS, target, source, tint)
