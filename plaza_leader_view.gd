extends RefCounted

const Textures = preload("res://district_textures.gd")
const Combat = preload("res://combat.gd")
static var SHEET: Texture2D:
	get: return Textures.art("res://assets/characters/plaza_leader.png")
static var FALL_SHEET: Texture2D:
	get: return Textures.art("res://assets/characters/plaza_leader_fall.png")
static var ARCADE: Texture2D:
	get: return Textures.art("res://assets/props/plaza_arcade.png")
const CELL := Vector2(288, 224)
const ANCHOR := Vector2(144, 220)
const ARCADE_CELL := Vector2(160, 160)
const FALL_TIME := preload("res://station.gd").PLAZA_LEADER_FALL_TIME


static func draw(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	draw_frame(canvas, feet, foe.facing, body_frame(foe, time), foe._pose_time)


static func body_frame(foe: Combat.Fighter, time: float) -> int:
	var frame := 2 if floori(time * 4.5) % 2 == 0 else 3
	match foe.pose:
		"entry":
			frame = 0 if foe._pose_time > 0.45 else 1
		"walk":
			frame = [4, 5, 6, 7][floori(time * 9.0) % 4]
		"warn":
			match foe.street_move:
				"rhythm", "finale":
					frame = 8 if foe._pose_time > 0.58 else 9
				"sonic":
					frame = 12 if foe._pose_time > 0.65 else 13
				_:
					frame = 2
		"punch":
			frame = 10 if foe._pose_time > 0.08 else 11
		"pulse":
			frame = 14
		"hurt":
			frame = 15
	return frame


static func draw_frame(canvas: CanvasItem, feet: Vector2, facing: int, frame: int, pulse_time := -1.0) -> void:
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 55.0, Color("15112699"))
	if frame == 14 and pulse_time >= 0.0:
		preload("res://plaza_speaker_view.gd")._pulse(canvas, feet, clampf(1.0 - pulse_time / 0.38, 0.0, 1.0))
	var tint := Color("ffb9a2") if frame == 15 else Color.WHITE
	_draw_cel(canvas, SHEET, 4, feet, facing, frame, tint)


static func knockdown(canvas: CanvasItem, feet: Vector2, away: int, flight: float) -> void:
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 55.0, Color("15112699"))
	var frame := 1 if flight < 0.25 else (2 if flight < 0.78 else 3)
	var lifted := feet - Vector2(0, 96.0 * sin(PI * flight))
	_draw_cel(canvas, FALL_SHEET, 2, lifted, -away, frame, Color.WHITE)


static func fall(canvas: CanvasItem, feet: Vector2, away: int, age: float) -> void:
	var frame := 0 if age < 0.12 else (1 if age < 0.28 else (2 if age < 0.46 else 3))
	var slide := away * 105.0 * smoothstep(0.0, 0.48, age)
	var alpha := 1.0 - smoothstep(0.85, FALL_TIME, age)
	var pos := (feet + Vector2(slide, 0)).round()
	canvas.draw_set_transform(pos, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 55.0, Color(Color("151126"), 0.6 * alpha))
	_draw_cel(canvas, FALL_SHEET, 2, pos, -away, frame, Color(Color.WHITE, alpha))


static func draw_token(canvas: CanvasItem, feet: Vector2, time: float) -> void:
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.25))
	canvas.draw_circle(Vector2.ZERO, 16.0, Color("15112688"))
	canvas.draw_set_transform(Vector2.ZERO)
	var at := feet - Vector2(0, 20.0 + roundf(4.0 * sin(time * 5.0)))
	var frame := floori(time * 8.0) % 4
	var source := Rect2(Vector2(frame * 160, 0), ARCADE_CELL)
	canvas.draw_texture_rect_region(ARCADE, Rect2((at - Vector2(80, 80)).round(), ARCADE_CELL), source)


static func draw_cabinet(canvas: CanvasItem, feet: Vector2, time: float) -> void:
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.18))
	canvas.draw_circle(Vector2.ZERO, 46.0, Color("15112699"))
	canvas.draw_set_transform(Vector2.ZERO)
	var frame := floori(time * 4.5) % 4
	var source := Rect2(Vector2(frame * 160, 160), ARCADE_CELL)
	canvas.draw_texture_rect_region(ARCADE, Rect2(feet.round() - Vector2(80, 154), ARCADE_CELL), source)


static func _draw_cel(canvas: CanvasItem, sheet: Texture2D, cols: int, feet: Vector2, facing: int,
		frame: int, tint: Color) -> void:
	var source := Rect2(Vector2(frame % cols, floori(frame / float(cols))) * CELL, CELL)
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(facing, 1))
	canvas.draw_texture_rect_region(sheet, Rect2(-ANCHOR, CELL), source, tint)
	canvas.draw_set_transform(Vector2.ZERO)
