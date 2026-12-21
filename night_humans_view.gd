extends RefCounted

const Textures = preload("res://district_textures.gd")
const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const HumanFx = preload("res://mob_human_fx.gd")
const BossVfx = preload("res://boss_vfx.gd")
static var SANDAL: Texture2D:
	get: return Textures.art("res://assets/characters/kid_sandal.png")
const SHEETS := {
	15: "res://assets/characters/night_15.png",
	16: "res://assets/characters/night_16.png",
	17: "res://assets/characters/night_17.png",
	18: "res://assets/characters/night_18.png",
}
const CELL := Vector2(256, 192)
const DEFEAT_TIME := 0.86
const BRAKE_TIME := 0.38
const WALK := [2, 3, 4, 3]
# Right-facing contacts in frames 5–8. The dash trail starts at the trailing heel.
const SOCKETS := {
	15: [Vector2(44, -105), Vector2(57, -99), Vector2(-67, -11), Vector2(-62, -18)],
	16: [Vector2(68, -61), Vector2(65, -151), Vector2(122, -89), Vector2(110, -45)],
	17: [Vector2(47, -87), Vector2(-29, -111), Vector2(101, -87), Vector2(61, -77)],
	18: [Vector2(-40, -91), Vector2(-35, -130), Vector2(98, -73), Vector2(-5, -58)],
}


static func variant(stop: int, kind: int, style: String) -> int:
	if stop != 4:
		return 0
	match [kind, style]:
		[1, "dash"]: return 15
		[2, "heavy"]: return 16
		[1, "melee"]: return 17
		[2, "melee"]: return 18
	return 0


static func _body(canvas: CanvasItem, feet: Vector2, facing: int, frame: int, tint: Color, id: int) -> void:
	var source := Rect2(Vector2(frame % 4, floori(frame / 4.0)) * CELL, CELL)
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(facing, 1))
	canvas.draw_texture_rect_region(Textures.art(SHEETS[id]), Rect2(CELL * Vector2(-0.5, -1), CELL), source, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func _brake(canvas: CanvasItem, feet: Vector2, facing: int, progress: float) -> void:
	# Frame 9 has one bare foot. Let the sandal spin out and snap back before walking.
	var offset := Vector2(58 + 38 * sin(PI * progress), -13 - 54 * sin(PI * progress))
	canvas.draw_set_transform((feet + offset * Vector2(facing, 1)).round(),
		TAU * progress * facing, Vector2(facing * 0.76, 0.76))
	canvas.draw_texture(SANDAL, Vector2(-20, -9))
	canvas.draw_set_transform(Vector2.ZERO)


static func draw(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float, id: int) -> void:
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 55 if id == 16 else 45, Color("15112699"))
	var move := Combat.street_attack(foe._style)
	var frame := 0
	var tint := Color.WHITE
	var fx := -1
	match foe.pose:
		"idle", "walk":
			# The punch timer includes its 0.22 s contact pose. Dash cooldown begins at the stop.
			var elapsed := float(move.get("rest", 0.95)) - foe._recovery
			if foe.pose == "idle" and id == 15 and elapsed < BRAKE_TIME:
				frame = 9
				_brake(canvas, feet, foe.facing, elapsed / BRAKE_TIME)
			elif foe.pose == "idle" and id != 15 and elapsed < 0.52:
				frame = 9
			elif foe.pose == "walk":
				frame = WALK[posmod(floori(time * 12.0), 4)]
			else:
				frame = posmod(floori(time * 2.5), 2)
		"warn":
			var progress := 1.0 - foe._pose_time / float(move.get("warn", Station.MELEE_WARN))
			frame = 5 if progress < 0.48 else 6
			fx = 8 + clampi(floori(progress * 4.0), 0, 3)
		"charge", "punch":
			var rush := foe.pose == "charge"
			var duration := Combat.charge_time(foe) if rush else 0.22
			var progress := 1.0 - foe._pose_time / duration
			frame = 7 if progress < 0.56 else 8
			var row := 12 if rush else (4 if id == 16 else 0)
			fx = row + clampi(floori(progress * 4.0), 0, 3)
		"hurt":
			frame = 10
			tint = Color("ffb9a2")
	_body(canvas, feet, foe.facing, frame, tint, id)
	if fx >= 0:
		var socket: Vector2 = SOCKETS[id][frame - 5]
		if foe.pose == "warn":
			socket.x += 29 - 6 * (fx - 8)
		BossVfx.draw(canvas, HumanFx.SHEET, feet.round() + socket * Vector2(foe.facing, 1), fx, foe.facing)


static func knockdown(canvas: CanvasItem, feet: Vector2, away: int, flight: float, id: int) -> void:
	var anchor := feet - Vector2(0, 96 * sin(PI * flight))
	_body(canvas, anchor, -away, 10 if flight < 0.38 else 11, Color.WHITE, id)


static func defeat(canvas: CanvasItem, feet: Vector2, away: int, age: float, id: int) -> void:
	var flight := clampf((age - 0.06) / 0.38, 0.0, 1.0)
	var bounce := clampf((age - 0.44) / 0.16, 0.0, 1.0)
	var height := (43.0 if id == 16 else 66.0) * 4 * flight * (1.0 - flight)
	var landing := feet + Vector2(away * 102 * flight, -height - 8 * sin(PI * bounce))
	var tint := Color(Color.WHITE, 1.0 - smoothstep(0.65, DEFEAT_TIME, age))
	_body(canvas, landing, -away, 10 if flight < 0.38 else 11, tint, id)
