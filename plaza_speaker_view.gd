extends RefCounted

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const GroundFx = preload("res://ground_fx.gd")
const MachineFx = preload("res://mob_machine_fx.gd")
const BossVfx = preload("res://boss_vfx.gd")
const SHEET := preload("res://assets/characters/plaza_speaker.png")
const CELL := Vector2(256, 192)
const DEFEAT_TIME := 0.82
const MINT := Color("79ffee")
const PINK := Color("ff80d5")
# Midpoint of the two cones in frames 4–6.
const CONES := [Vector2(5, -57), Vector2(4, -68), Vector2(4, -79)]


static func applies(stop: int, kind: int, style: String) -> bool:
	return stop == 1 and kind == Station.SPEAKER_KIND and style == "pulse"


static func _body(canvas: CanvasItem, feet: Vector2, facing: int, frame: int, tint: Color) -> void:
	var source := Rect2(Vector2(frame % 4, floori(frame / 4.0)) * CELL, CELL)
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(facing, 1))
	canvas.draw_texture_rect_region(SHEET, Rect2(CELL * Vector2(-0.5, -1), CELL), source, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func _pulse(canvas: CanvasItem, feet: Vector2, progress: float) -> void:
	# The whole ellipse hits on release. The following echoes only trail the beat.
	if progress < 0.22:
		GroundFx.disc(canvas, feet, Station.PULSE_RADII, Color(MINT, 0.52 * (1.0 - progress / 0.22)), progress)
	for ring in 3:
		var radius := clampf(progress * 1.36 - ring * 0.18, 0.09, 1.0)
		var tint := Color(PINK if ring == 1 else MINT, (1.0 - progress) * (1.0 - ring * 0.18))
		GroundFx.ripple(canvas, feet, Station.PULSE_RADII * radius, tint, progress)
	var fx := 4 + clampi(floori(progress * 4.0), 0, 3)
	for side in [-1, 1]:
		var edge := feet + Vector2(side * (84.0 + progress * 52.0), -70)
		BossVfx.draw(canvas, MachineFx.SHEET, edge, fx, side, 0.0, Vector2.ONE, Color(Color.WHITE, 1.0 - progress * progress))


static func draw(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.16))
	canvas.draw_circle(Vector2.ZERO, 67, Color("151126aa"))
	canvas.draw_set_transform(Vector2.ZERO)
	var frame := 0
	var tint := Color.WHITE
	match foe.pose:
		"idle", "walk":
			if foe._recovery > float(Combat.street_attack("pulse").rest) - 0.24:
				frame = 9
			elif foe.pose == "walk":
				frame = 2 + posmod(floori(time * 10.0), 2)
			else:
				frame = posmod(floori(time * 3.0), 2)
		"warn":
			var progress := 1.0 - foe._pose_time / float(Combat.street_attack("pulse").warn)
			frame = 4 + clampi(floori(progress * 3.0), 0, 2)
		"pulse":
			var progress := clampf(1.0 - foe._pose_time / 0.38, 0.0, 1.0)
			frame = 7 if progress < 0.42 else 8
			_pulse(canvas, feet, progress)
		"hurt":
			frame = 10
			tint = Color("ffb9a2")
	_body(canvas, feet, foe.facing, frame, tint)
	if foe.pose == "warn":
		var center: Vector2 = feet + Vector2(foe.facing, 1) * CONES[frame - 4]
		for side in [-1, 1]:
			var glint := center + Vector2(side * 49, 0)
			BossVfx.draw(canvas, MachineFx.SHEET, glint, 9 if foe._pose_time <= 0.16 else 8, side, 0.0, Vector2(0.65, 0.65))


static func knockdown(canvas: CanvasItem, feet: Vector2, away: int, flight: float) -> void:
	var anchor := feet - Vector2(0, 76 * sin(PI * flight))
	_body(canvas, anchor, -away, 10 if flight < 0.45 else 11, Color.WHITE)


static func defeat(canvas: CanvasItem, feet: Vector2, away: int, age: float) -> void:
	var flight := clampf((age - 0.08) / 0.36, 0.0, 1.0)
	var landing := feet + Vector2(away * 76 * flight, -144.0 * flight * (1.0 - flight))
	var tint := Color(Color.WHITE, 1.0 - smoothstep(0.64, DEFEAT_TIME, age))
	_body(canvas, landing, -away, 10 if flight < 0.45 else 11, tint)
