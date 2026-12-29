extends RefCounted

const Textures = preload("res://district_textures.gd")
const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
static var MAKER: Texture2D:
	get: return Textures.art("res://assets/characters/clockmaker.png")
static var FALL: Texture2D:
	get: return Textures.art("res://assets/characters/clockmaker_fall.png")
const CELL := Vector2(352, 240)


static func draw(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	draw_frame(canvas, feet, foe.facing, body_frame(foe, time))


static func body_frame(foe: Combat.Fighter, time: float) -> int:
	var frame := 2 + floori(time * 3) % 2
	match foe.pose:
		"entry":
			frame = 0 if foe._pose_time > 0.35 else 1
		"walk":
			frame = 4 + floori(time * 9) % 4
		"warn":
			if foe.street_move == "summon":
				frame = 12 if foe._pose_time > 0.42 else 13
			else:
				frame = 8 if foe._pose_time > 0.38 else 9
		"punch":
			frame = 11 if foe.street_move == "gear_finish" else 10
		"broadcast":
			frame = 14
		"hurt":
			frame = 15
	return frame


static func draw_frame(canvas: CanvasItem, feet: Vector2, facing: int, frame: int) -> void:
	_maker(canvas, feet, facing, MAKER, frame)


static func knockdown(canvas: CanvasItem, feet: Vector2, facing: int, flight: float) -> void:
	_maker(canvas, feet, facing, FALL, 1 if flight < 0.7 else 2, 96.0 * sin(PI * flight))


static func fall(canvas: CanvasItem, feet: Vector2, facing: int, away: int, age: float) -> void:
	var frame := 0 if age < 0.14 else (1 if age < 0.34 else (2 if age < 0.52 else 3))
	var margin := CELL.x * 0.5
	var target := clampf(feet.x + away * 40.0, margin, Station.VIEW_WIDTH - margin)
	feet.x = lerpf(feet.x, target, smoothstep(0.0, 0.42, age))
	_maker(canvas, feet, facing, FALL, frame, 17.0 if frame == 1 else 0.0,
			1.0 - smoothstep(0.68, Station.GUARDIAN_FALL_TIME, age))


static func _maker(canvas: CanvasItem, feet: Vector2, facing: int, sheet: Texture2D,
		frame: int, lift := 0.0, alpha := 1.0) -> void:
	canvas.draw_set_transform(feet.round(), 0, Vector2(1, 0.15))
	canvas.draw_circle(Vector2.ZERO, 64, Color(Color("151126"), 0.55 * alpha))
	canvas.draw_set_transform((feet - Vector2(0, lift)).round(), 0, Vector2(facing, 1))
	var cols := 4 if sheet == MAKER else 2
	var source := Rect2(Vector2(frame % cols, floori(frame / float(cols))) * CELL, CELL)
	canvas.draw_texture_rect_region(sheet, Rect2(Vector2(-176, -232), CELL), source, Color(Color.WHITE, alpha))
	canvas.draw_set_transform(Vector2.ZERO)


static func clockwork(canvas: CanvasItem, feet: Vector2, frame: int, alpha := 1.0) -> void:
	var DOLL := Textures.art("res://assets/props/clockwork.png")
	const SIZE := Vector2(192, 152)
	canvas.draw_set_transform(feet.round(), 0, Vector2(-1, 1))
	var source := Rect2(Vector2(frame % 4, frame >> 2) * SIZE, SIZE)
	canvas.draw_texture_rect_region(DOLL, Rect2(Vector2(-96, -146), SIZE), source, Color(Color.WHITE, alpha))
	canvas.draw_set_transform(Vector2.ZERO)


static func exhibit(canvas: CanvasItem, feet: Vector2, frame: int) -> void:
	var DISPLAY := Textures.art("res://assets/props/exhibit.png")
	const SIZE := Vector2(232, 216)
	var source := Rect2(Vector2(frame % 2, frame >> 1) * SIZE, SIZE)
	canvas.draw_texture_rect_region(DISPLAY, Rect2(feet.round() - Vector2(116, 210), SIZE), source)
