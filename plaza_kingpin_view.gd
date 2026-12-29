extends RefCounted

const Textures = preload("res://district_textures.gd")
const Combat = preload("res://combat.gd")
const HumanFx = preload("res://mob_human_fx.gd")
const BossVfx = preload("res://boss_vfx.gd")
static var SHEET: Texture2D:
	get: return Textures.art("res://assets/characters/plaza_kingpin.png")
const CELL := Vector2(256, 192)
const WALK := [2, 3, 4, 1]
const DEFEAT_TIME := 1.1
const GOLD := Color("ffcf64")
const WINE := Color("bf2357")


static func applies(stop: int, kind: int, style: String) -> bool:
	return stop == 1 and kind == 2 and style == "kingpin"


static func _body(canvas: CanvasItem, feet: Vector2, facing: int, frame: int, tint: Color) -> void:
	var source := Rect2(Vector2(frame % 4, floori(frame / 4.0)) * CELL, CELL)
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(facing, 1))
	canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(-128, -192), CELL), source, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.16))
	canvas.draw_circle(Vector2.ZERO, 69, Color("151126aa"))
	var jab := foe.street_move == "kingpin_jab"
	var move := Combat.street_attack("kingpin_jab" if jab else "kingpin")
	var frame := 0
	var tint := Color.WHITE
	var fx := -1
	var socket := Vector2.ZERO
	match foe.pose:
		"idle", "walk":
			if foe.pose == "idle" and foe._recovery > float(move.rest) - (0.31 if jab else 0.55):
				frame = 9
			elif foe.pose == "walk":
				frame = WALK[posmod(floori(time * 8.0), 4)]
			else:
				frame = posmod(floori(time * 1.7), 2)
		"warn":
			var progress := 1.0 - foe._pose_time / float(move.warn)
			frame = 5 if jab or progress < 0.42 else 6
			socket = Vector2(-29, -66) if frame == 5 else Vector2(-17, -137)
			fx = 8 + clampi(floori(progress * 4), 0, 3)
			socket.x += 29 - 6 * (fx - 8)
		"punch":
			var progress := 1.0 - foe._pose_time / 0.22
			frame = 7 if jab else 8
			socket = Vector2(113, -91) if jab else Vector2(119, -102)
			fx = (0 if jab else 4) + clampi(floori(progress * 4), 0, 3)
		"hurt":
			frame = 10
			tint = Color("ffb9a2")
	_body(canvas, feet, foe.facing, frame, tint)
	if fx >= 0:
		var point := feet.round() + socket * Vector2(foe.facing, 1)
		BossVfx.draw(canvas, HumanFx.SHEET, point, fx, foe.facing, 0.0,
			Vector2.ONE if jab else Vector2(1.16, 1.16), Color("ff96b9") if jab else GOLD)


static func knockdown(canvas: CanvasItem, feet: Vector2, away: int, flight: float) -> void:
	_body(canvas, feet - Vector2(0, 76 * sin(PI * flight)), -away, 10 if flight < 0.45 else 11, Color.WHITE)


static func defeat(canvas: CanvasItem, feet: Vector2, away: int, age: float) -> void:
	var flight := clampf(age / 0.46, 0.0, 1.0)
	# Keep room for the full 224 px fallen pose when the last kick lands near a gate.
	var edge := canvas.get_viewport_rect().size.x - feet.x if away > 0 else feet.x
	var travel := clampf(edge - 116.0, 0.0, 82.0)
	var pos := feet + Vector2(away * travel * flight, -244 * flight * (1.0 - flight))
	var opacity := 1.0 - smoothstep(0.84, DEFEAT_TIME, age)
	_body(canvas, pos, -away, 10 if flight < 0.57 else 11, Color(Color.WHITE, opacity))
	if flight < 1.0:
		return
	# Pearls bounce out of the tipped cup only on landing.
	for i in 6:
		var t := clampf((age - 0.46) / (0.32 + i * 0.046), 0, 1)
		var hop := absf(sin(t * TAU)) * (1.0 - t) * (24 + 8 * i)
		var p := (pos + Vector2(-away * (75 + t * (28 + 12 * i)), -5 - hop + i % 3 * 4)).round()
		canvas.draw_circle(p, 4, Color(Color("2b1125"), opacity))
		canvas.draw_rect(Rect2(p - Vector2(2, 2), Vector2(2, 2)), Color(GOLD, opacity))
