extends RefCounted

const Textures = preload("res://district_textures.gd")
const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const HumanFx = preload("res://mob_human_fx.gd")
const BossVfx = preload("res://boss_vfx.gd")
static var SHEET: Texture2D:
	get: return Textures.art("res://assets/characters/plaza_bouncer.png")
const CELL := Vector2(256, 192)
const DEFEAT_TIME := 0.82
const WALK := [4, 5, 6, 5]

const WALK_START := 0.25


static func applies(stop: int, kind: int, style: String) -> bool:
	return stop == 1 and kind == 1 and style == "melee"


static func _body(canvas: CanvasItem, feet: Vector2, facing: int, frame: int, tint: Color) -> void:
	var source := Rect2(Vector2(frame % 4, floori(frame / 4.0)) * CELL, CELL)
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(facing, 1))
	canvas.draw_texture_rect_region(SHEET, Rect2(CELL * Vector2(-0.5, -1), CELL), source, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 55.0, Color("15112699"))
	var frame := 2
	var tint := Color.WHITE
	var fx := -1
	var socket := Vector2.ZERO
	match foe.pose:
		"entry":
			var age := WALK_START - foe._pose_time
			frame = 0 if age < 0.10 else (1 if age < 0.18 else 2)
		"warn":
			frame = 7
			socket = Vector2(11, -148)
			fx = 8 + clampi(floori((1.0 - foe._pose_time / Station.MELEE_WARN) * 4.0), 0, 3)
			socket.x += 29 - 6 * (fx - 8)
		"punch":
			frame = 8 if foe._pose_time > 0.11 else 9
			socket = Vector2(122, -81) if frame == 8 else Vector2(53, -32)
			fx = clampi(floori((1.0 - foe._pose_time / 0.22) * 4.0), 0, 3)
		"hurt":
			frame = 10
			tint = Color("ffb9a2")
		"walk":
			frame = WALK[posmod(floori(time * 9.0), 4)]
		"idle":
			frame = 3 if (foe._recovery > 0.48 or fposmod(time, 1.6) > 1.1) else 2
	_body(canvas, feet, foe.facing, frame, tint)
	if fx >= 0:
		BossVfx.draw(canvas, HumanFx.SHEET, feet + socket * Vector2(foe.facing, 1), fx, foe.facing)


static func knockdown(canvas: CanvasItem, feet: Vector2, away: int, flight: float) -> void:
	var anchor := feet - Vector2(0, 96 * sin(PI * flight))
	_body(canvas, anchor, -away, 10 if flight < 0.38 else 11, Color.WHITE)


static func defeat(canvas: CanvasItem, feet: Vector2, away: int, age: float) -> void:
	var flight := clampf((age - 0.08) / 0.34, 0.0, 1.0)
	var landing := feet + Vector2(away * 88 * flight, -184.0 * flight * (1.0 - flight))
	var tint := Color(Color.WHITE, 1.0 - smoothstep(0.64, DEFEAT_TIME, age))
	_body(canvas, landing, -away, 10 if flight < 0.38 else 11, tint)
