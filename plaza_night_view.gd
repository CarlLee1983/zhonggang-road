extends RefCounted

const Textures = preload("res://district_textures.gd")
const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const HumanFx = preload("res://mob_human_fx.gd")
const BossVfx = preload("res://boss_vfx.gd")
const SHEETS := {
	10: "res://assets/characters/plaza_night_10.png",
	11: "res://assets/characters/plaza_night_11.png",
	12: "res://assets/characters/plaza_night_12.png",
	13: "res://assets/characters/plaza_night_13.png",
}
const CELL := Vector2(256, 192)
const DEFEAT_TIME := 0.82
const WALK := [2, 3, 4, 3]
# Right-facing contacts for windup (5–6) and release (7–8).
const SOCKETS := {
	10: [Vector2(52, -16), Vector2(55, -16), Vector2(90, -17), Vector2(93, -16)],
	11: [Vector2(-10, -46), Vector2(-27, -91), Vector2(74, -84), Vector2(94, -82)],
	12: [Vector2(45, -55), Vector2(35, -81), Vector2(65, -90), Vector2(94, -88)],
	13: [Vector2(46, -54), Vector2(19, -56), Vector2(53, -61), Vector2(65, -57)],
}
const FX_TINT := {
	10: Color("98ffbc"), 11: Color("ff8bec"), 12: Color("ffad69"), 13: Color("a8cdff"),
}


static func variant(stop: int, kind: int, style: String, roll: int) -> int:
	if stop != 1 or (roll & 16) == 0:
		return 0
	match [kind, style]:
		[1, "dash"]:
			return 10
		[1, "melee"]:
			return 11
		[2, "heavy"]:
			return 12
		[2, "dash"]:
			return 13
	return 0


static func _body(canvas: CanvasItem, feet: Vector2, facing: int, frame: int, tint: Color, id: int) -> void:
	var source := Rect2(Vector2(frame % 4, floori(frame / 4.0)) * CELL, CELL)
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(facing, 1))
	canvas.draw_texture_rect_region(Textures.art(SHEETS[id]), Rect2(CELL * Vector2(-0.5, -1), CELL), source, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float, id: int) -> void:
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 52.0, Color("15112699"))
	var frame := 0
	var tint := Color.WHITE
	var fx := -1
	var move := Combat.street_attack(foe._style)
	match foe.pose:
		"idle", "walk":
			# Punch recovery starts with the strike, dash recovery starts after the charge.
			var recovery := 0.34 if foe._style == "dash" else 0.22 + 0.24
			if foe.pose == "idle" and foe._recovery > float(move.get("rest", 0.95)) - recovery:
				frame = 9
			elif foe.pose == "walk":
				frame = WALK[posmod(floori(time * 12.0), 4)]
			else:
				frame = posmod(floori(time * 2.5), 2)
		"warn":
			var progress := 1.0 - foe._pose_time / float(move.get("warn", Station.MELEE_WARN))
			frame = 5 if progress < 0.55 else 6
			fx = 8 + clampi(floori(progress * 4.0), 0, 3)
		"charge", "punch":
			var duration := Combat.charge_time(foe) if foe.pose == "charge" else 0.22
			var progress := 1.0 - foe._pose_time / duration
			frame = 7 if progress < 0.50 else 8
			var row := 12 if foe.pose == "charge" else (4 if id == 12 else 0)
			fx = row + clampi(floori(progress * 4.0), 0, 3)
		"hurt":
			frame = 10
			tint = Color("ffb9a2")
	_body(canvas, feet, foe.facing, frame, tint, id)
	if fx >= 0:
		var socket: Vector2 = SOCKETS[id][frame - 5]
		if foe.pose == "warn":
			# Follow the glint as it moves within the source cells.
			socket.x += 29 - 6 * (fx - 8)
		BossVfx.draw(canvas, HumanFx.SHEET, feet.round() + socket * Vector2(foe.facing, 1),
			fx, foe.facing, 0.0, Vector2.ONE, FX_TINT[id])


static func knockdown(canvas: CanvasItem, feet: Vector2, away: int, flight: float, id: int) -> void:
	var anchor := feet - Vector2(0, 96 * sin(PI * flight))
	_body(canvas, anchor, -away, 10 if flight < 0.38 else 11, Color.WHITE, id)


static func defeat(canvas: CanvasItem, feet: Vector2, away: int, age: float, id: int) -> void:
	var flight := clampf((age - 0.08) / 0.37, 0.0, 1.0)
	var landing := feet + Vector2(away * 106 * flight, -272.0 * flight * (1.0 - flight))
	var tint := Color(Color.WHITE, 1.0 - smoothstep(0.64, DEFEAT_TIME, age))
	_body(canvas, landing, -away, 10 if flight < 0.38 else 11, tint, id)
