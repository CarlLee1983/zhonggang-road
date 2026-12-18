extends RefCounted

const Combat = preload("res://combat.gd")
const HumanFx = preload("res://mob_human_fx.gd")
const BossVfx = preload("res://boss_vfx.gd")
const SHEET := preload("res://assets/characters/plaza_dancer.png")
const CELL := Vector2(256, 192)
const DEFEAT_TIME := 0.82
const WALK := [2, 3, 4, 3]


static func applies(stop: int, kind: int, style: String) -> bool:
	return stop == 1 and kind in [1, 2] and style == "dash"


static func _body(canvas: CanvasItem, feet: Vector2, facing: int, frame: int, tint: Color) -> void:
	var source := Rect2(Vector2(frame % 4, floori(frame / 4.0)) * CELL, CELL)
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(facing, 1))
	canvas.draw_texture_rect_region(SHEET, Rect2(CELL * Vector2(-0.5, -1), CELL), source, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 52.0, Color("15112699"))
	var frame := 0
	var tint := Color.WHITE
	var fx := -1
	var socket := Vector2.ZERO
	match foe.pose:
		"idle", "walk":
			# Walking can resume on the first tick after the slide.
			if foe.pose == "idle" and foe._recovery > float(Combat.street_attack("dash").rest) - 0.36:
				frame = 9
			elif foe.pose == "walk":
				frame = WALK[posmod(floori(time * 12.0), 4)]
			else:
				frame = posmod(floori(time * 2.5), 2)
		"warn":
			var progress := 1.0 - foe._pose_time / float(Combat.street_attack("dash").warn)
			frame = 6 if progress < 0.60 else 5
			fx = 8 + clampi(floori(progress * 4.0), 0, 3)
			socket = Vector2(49, -101) if frame == 6 else Vector2(-61, -58)
			# The glint moves toward the right edge of each successive FX cell.
			socket.x += 29 - 6 * (fx - 8)
		"charge":
			var progress := 1.0 - foe._pose_time / Combat.charge_time(foe)
			frame = 7 if progress < 0.55 else 8
			socket = Vector2(86, -31) if frame == 7 else Vector2(84, -20)
			fx = 12 + clampi(floori(progress * 4.0), 0, 3)
		"hurt":
			frame = 10
			tint = Color("ffb9a2")
	_body(canvas, feet, foe.facing, frame, tint)
	if fx >= 0:
		BossVfx.draw(canvas, HumanFx.SHEET, feet + socket * Vector2(foe.facing, 1), fx, foe.facing)


static func knockdown(canvas: CanvasItem, feet: Vector2, away: int, flight: float) -> void:
	var anchor := feet - Vector2(0, 96 * sin(PI * flight))
	_body(canvas, anchor, -away, 10 if flight < 0.38 else 11, Color.WHITE)


static func defeat(canvas: CanvasItem, feet: Vector2, away: int, age: float) -> void:
	var flight := clampf((age - 0.08) / 0.37, 0.0, 1.0)
	var landing := feet + Vector2(away * 106 * flight, -272.0 * flight * (1.0 - flight))
	var tint := Color(Color.WHITE, 1.0 - smoothstep(0.64, DEFEAT_TIME, age))
	_body(canvas, landing, -away, 10 if flight < 0.38 else 11, tint)
