extends RefCounted

const Textures = preload("res://district_textures.gd")
const Combat = preload("res://combat.gd")
const HumanFx = preload("res://mob_human_fx.gd")
const BossVfx = preload("res://boss_vfx.gd")
static var SHEET: Texture2D:
	get: return Textures.art("res://assets/characters/plaza_heavy.png")
const CELL := Vector2(256, 192)
const DEFEAT_TIME := 0.82
const TIP := 0.38
const WALK := [2, 3, 4, 3]


static func applies(stop: int, kind: int, style: String) -> bool:
	return stop == 1 and kind == 2 and style == "heavy"


static func _body(canvas: CanvasItem, feet: Vector2, facing: int, frame: int, tint: Color) -> void:
	var source := Rect2(Vector2(frame % 4, floori(frame / 4.0)) * CELL, CELL)
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(facing, 1))
	canvas.draw_texture_rect_region(SHEET, Rect2(CELL * Vector2(-0.5, -1), CELL), source, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 62.0, Color("15112699"))
	var frame := 0
	var tint := Color.WHITE
	var fx := -1
	var socket := Vector2.ZERO
	match foe.pose:
		"idle", "walk":
			# Recovery already ticks during the 0.22 s punch.
			if foe.pose == "idle" and foe._recovery > float(Combat.street_attack("heavy").rest) - 0.46:
				frame = 9
			elif foe.pose == "walk":
				frame = WALK[posmod(floori(time * 7.5), 4)]
			else:
				frame = posmod(floori(time * 2.0), 2)
		"warn":
			var progress := 1.0 - foe._pose_time / float(Combat.street_attack("heavy").warn)
			frame = 5 if progress < 0.54 else 6
			fx = 8 + clampi(floori(progress * 4.0), 0, 3)
			socket = Vector2(-21, -51) if frame == 5 else Vector2(-52, -114)
			# Keep the glint on the hand as it travels inside the FX cell.
			socket.x += 29 - 6 * (fx - 8)
		"punch":
			var progress := 1.0 - foe._pose_time / 0.22
			frame = 7 if progress < 0.54 else 8
			fx = 4 + clampi(floori(progress * 4.0), 0, 3)
			socket = Vector2(107, -90) if frame == 7 else Vector2(118, -100)
		"hurt":
			frame = 10
			tint = Color("ffb9a2")
	_body(canvas, feet, foe.facing, frame, tint)
	if fx >= 0:
		BossVfx.draw(canvas, HumanFx.SHEET, feet + socket * Vector2(foe.facing, 1), fx, foe.facing)


static func knockdown(canvas: CanvasItem, feet: Vector2, away: int, flight: float) -> void:
	var anchor := feet - Vector2(0, 81 * sin(PI * flight))
	_body(canvas, anchor, -away, 10 if flight < TIP else 11, Color.WHITE)


static func _spill(canvas: CanvasItem, feet: Vector2, away: int, age: float, alpha: float) -> void:
	# Continue the two airborne tokens in frame 10 as the key ring lands in frame 11.
	var ink := Color(Color("251736"), alpha)
	var gold := Color(Color("ffb43e"), alpha)
	var shine := Color(Color("fff4bc"), alpha)
	for i in 2:
		var t := clampf(age / (0.40 + i * 0.07), 0.0, 1.0)
		var start := Vector2(22, -146) if i == 0 else Vector2(12, -127)
		var offset := start.lerp(Vector2(104 - i * 68, 160.0 * TIP * (1.0 - TIP) - 5.0), t)
		offset.y -= 158 * t * (1.0 - t)
		var width := 0.32 + 0.68 * absf(cos(t * PI * 4.0))
		canvas.draw_set_transform((feet + offset * Vector2(-away, 1)).round(), -away * t * 7.5, Vector2(width, 1))
		canvas.draw_circle(Vector2.ZERO, 6, ink)
		canvas.draw_circle(Vector2.ZERO, 5, gold)
		canvas.draw_rect(Rect2(-2, -3, 4, 2), shine)
		canvas.draw_rect(Rect2(-1, -1, 2, 3), ink)
	canvas.draw_set_transform(Vector2.ZERO)


static func defeat(canvas: CanvasItem, feet: Vector2, away: int, age: float) -> void:
	var flight := clampf((age - 0.08) / 0.34, 0.0, 1.0)
	var landing := feet + Vector2(away * 78 * flight, -160.0 * flight * (1.0 - flight))
	var tint := Color(Color.WHITE, 1.0 - smoothstep(0.64, DEFEAT_TIME, age))
	_body(canvas, landing, -away, 10 if flight < TIP else 11, tint)
	if flight >= TIP:
		var release := feet + Vector2(away * 78 * TIP, -160.0 * TIP * (1.0 - TIP))
		_spill(canvas, release, away, age - (0.08 + 0.34 * TIP), tint.a)
