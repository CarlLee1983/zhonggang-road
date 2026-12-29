extends RefCounted

const Textures = preload("res://district_textures.gd")
static var COUNTER: Texture2D:
	get: return Textures.art("res://assets/props/night_counter.png")
const COUNTER_CELL := Vector2(240, 192)
const Combat = preload("res://combat.gd")
static var SHEET: Texture2D:
	get: return Textures.art("res://assets/characters/night_boss.png")
static var FALL: Texture2D:
	get: return Textures.art("res://assets/characters/night_boss_fall.png")
const CELL := Vector2(352, 240)
const Station = preload("res://station.gd")
const FALL_TIME := Station.STALL_GUARDIAN_FALL_TIME


static func draw_counter(canvas: CanvasItem, feet: Vector2, time: float, calling: bool, served: bool) -> void:
	var frame := 0
	if served:
		frame = 2 + floori(time / 0.36) % 2
	elif calling:
		frame = floori(time / 0.32) % 2
	var source := Rect2(Vector2(frame % 2, frame >> 1) * COUNTER_CELL, COUNTER_CELL)
	# Leave the serving window visible beside the hero at the return point.
	var at := feet.round() - Vector2(72, 42)
	canvas.draw_texture_rect_region(COUNTER, Rect2(at - Vector2(120, 186), COUNTER_CELL), source)


static func draw(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	draw_frame(canvas, feet, foe.facing, body_frame(foe, time))


static func body_frame(foe: Combat.Fighter, time: float) -> int:
	var frame := 0
	match foe.pose:
		"walk":
			frame = 2 + floori(time * 10.0) % 2
		"warn":
			frame = 5 if foe.street_move == "flip" else 1
		"charge":
			frame = 2 + floori(time / 0.15) % 2
		"idle":
			if foe.street_move == "brake":
				frame = 4
		"canopy":
			frame = 6
		"hurt":
			frame = 7
	return frame


static func draw_frame(canvas: CanvasItem, feet: Vector2, facing: int, frame: int) -> void:
	_cel(canvas, feet, facing, SHEET, 4, frame)


static func knockdown(canvas: CanvasItem, feet: Vector2, facing: int, flight: float) -> void:
	_cel(canvas, feet, facing, FALL, 2, 1 if flight < 0.7 else 2, 96.0 * sin(PI * flight))


static func fall(canvas: CanvasItem, feet: Vector2, facing: int, away: int, age: float) -> void:
	var frame := 0 if age < 0.20 else (1 if age < 0.43 else (2 if age < 0.68 else 3))
	# Ease in from the contact point even when the stool would land offscreen.
	var margin := CELL.x * 0.5
	var target := clampf(feet.x + away * 40.0, margin, Station.VIEW_WIDTH - margin)
	feet.x = lerpf(feet.x, target, smoothstep(0.0, 0.44, age))
	_cel(canvas, feet, facing, FALL, 2, frame, 0.0, 1.0 - smoothstep(1.0, FALL_TIME, age))


static func _cel(canvas: CanvasItem, feet: Vector2, facing: int, sheet: Texture2D, cols: int,
		frame: int, lift := 0.0, alpha := 1.0) -> void:
	canvas.draw_set_transform(feet.round(), 0, Vector2(1, 0.09))
	canvas.draw_circle(Vector2.ZERO, 126, Color(Color("151126"), 0.55 * alpha))
	canvas.draw_set_transform((feet - Vector2(0, lift)).round(), 0, Vector2(facing, 1))
	var source := Rect2(Vector2(frame % cols, floori(frame / float(cols))) * CELL, CELL)
	canvas.draw_texture_rect_region(sheet, Rect2(Vector2(-176, -234), CELL), source, Color(Color.WHITE, alpha))
	canvas.draw_set_transform(Vector2.ZERO)
