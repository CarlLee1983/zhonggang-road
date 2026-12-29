extends RefCounted

const Textures = preload("res://district_textures.gd")
const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const HumanFx = preload("res://mob_human_fx.gd")
const BossVfx = preload("res://boss_vfx.gd")
const StationCels = preload("res://station_cels.gd")
static var SHIELD: Texture2D:
	get: return Textures.art("res://assets/characters/station_shield.png")
# Full cels bounded at alpha 115. Use each stance's planted hips, not the panel's center.
const SHIELD_FRAMES := [
	Rect2i(94, 16, 196, 229), Rect2i(468, 17, 212, 228), Rect2i(858, 17, 201, 228), Rect2i(1233, 33, 200, 212),
	Rect2i(89, 271, 197, 229), Rect2i(499, 271, 158, 229), Rect2i(860, 272, 181, 228), Rect2i(1233, 272, 193, 228),
	Rect2i(74, 535, 236, 222), Rect2i(442, 522, 261, 235), Rect2i(790, 529, 299, 227), Rect2i(1209, 529, 238, 228),
	Rect2i(82, 780, 226, 232), Rect2i(456, 786, 250, 226), Rect2i(816, 801, 261, 182), Rect2i(1172, 838, 298, 168),
]
const SHIELD_HIPS := [85, 83, 83, 85, 81, 60, 76, 87, 117, 115, 128, 93, 86, 87, 125, 145]
const SHIELD_EDGE := [Vector2(28, -73), Vector2(-58, -105), Vector2(126, -93), Vector2(106, -76)]
static var _shield: Array[ImageTexture] = []
static var KID: Texture2D:
	get: return Textures.art("res://assets/characters/station_kid.png")
static var BIG: Texture2D:
	get: return Textures.art("res://assets/characters/station_big.png")
static var DRIVER: Texture2D:
	get: return Textures.art("res://assets/characters/station_driver.png")
static var BOARD: Texture2D:
	get: return Textures.art("res://assets/characters/driver_board.png")
static var CLOSED: Texture2D:
	get: return Textures.art("res://assets/characters/driver_closed.png")
# Right-facing grip centers measured from the soles, in atlas order through stagger.
const DRIVER_GRIPS := [
	Vector2(48, -65), Vector2(48, -65), Vector2(61, -62), Vector2(54, -66),
	Vector2(56, -74), Vector2(47, -76), Vector2(55, -72), Vector2(46, -77),
	Vector2(57, -54), Vector2(59, -52), Vector2(66, -58), Vector2(66, -70),
	Vector2(50, -61), Vector2(59, -112),
]
const BOARD_GRIP := Vector2(48, 90)
static var SANDAL: Texture2D:
	get: return Textures.art("res://assets/characters/kid_sandal.png")
const CONTACT := preload("res://assets/fx/mob_contact_vfx.png")
# Fist centers in the two wind-up and two strike frames (8–11), relative to the soles.
const KID_HANDS := [Vector2(-31, -75), Vector2(-27, -107), Vector2(76, -79), Vector2(28, -63)]
const BIG_HANDS := [Vector2(-54, -52), Vector2(-43, -139), Vector2(96, -104), Vector2(54, -71)]
const DEFEAT_TIME := 0.82


static func release_cutouts() -> void:
	_shield.clear()


static func prepare() -> void:
	if _shield.is_empty() and DisplayServer.get_name() != "headless":
		_shield = StationCels._cutout(SHIELD, SHIELD_FRAMES)


static func applies(stop: int, kind: int) -> bool:
	return stop == 0 and kind in [1, 2]


static func _sheet(kind: int, style: String) -> Texture2D:
	if style == "shield":
		return SHIELD
	if kind == 1 and style == "dash":
		return DRIVER
	return BIG if kind == 2 else KID


static func _body(canvas: CanvasItem, feet: Vector2, facing: int, sheet: Texture2D, frame: int, tint: Color) -> void:
	if sheet == SHIELD:
		if _shield.is_empty():
			prepare()
			if _shield.is_empty():
				return
		var ratio := 170.0 / 229.0
		var size := (_shield[frame].get_size() * ratio).round()
		var pivot := Vector2(roundf(SHIELD_HIPS[frame] * ratio), size.y)
		canvas.draw_set_transform(feet.round(), 0.0, Vector2(facing, 1))
		canvas.draw_texture_rect(_shield[frame], Rect2(-pivot, size), false, tint)
		canvas.draw_set_transform(Vector2.ZERO)
		return
	if sheet == DRIVER and frame < DRIVER_GRIPS.size():
		# Mirror only the grip position so the lettering always reads correctly.
		var grip: Vector2 = DRIVER_GRIPS[frame] * Vector2(facing, 1)
		canvas.draw_set_transform(feet.round() + grip, facing * 0.36)
		canvas.draw_texture(BOARD, -BOARD_GRIP, tint)
	var cell := sheet.get_size() / 4.0
	var source := Rect2(Vector2(frame % 4, floori(frame / 4.0)) * cell, cell)
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(facing, 1))
	canvas.draw_texture_rect_region(sheet, Rect2(cell * Vector2(-0.5, -1), cell), source, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	var sheet := _sheet(foe.kind, "shield" if foe.old_city == "shield" else foe._style)
	var driver := sheet == DRIVER
	var big := foe.kind == 2
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 62.0 if big else 49.0, Color("15112699"))
	var frame := 0
	var tint := Color.WHITE
	var fx := -1
	var socket := Vector2.ZERO
	match foe.pose:
		"brace":
			frame = 2 if foe.block_time > 0.0 else 1
		"walk":
			var fps := 12.0 if driver else 8.0
			frame = 4 + posmod(floori(time * fps), 4)
		"warn":
			var duration := float(Combat.street_attack(foe.street_move).get("warn", Station.MELEE_WARN))
			var progress := 1.0 - foe._pose_time / duration
			frame = 8 if progress < 0.55 else 9
			fx = 8 + clampi(floori(progress * 4.0), 0, 3)
		"punch":
			# Contact resolves on the first tick, before the arm retracts.
			frame = 10 if foe._pose_time > 0.11 else 11
			fx = (4 if big else 0) + clampi(floori((1.0 - foe._pose_time / 0.22) * 4.0), 0, 3)
		"charge":
			var progress := 1.0 - foe._pose_time / Combat.charge_time(foe)
			frame = 10 if progress < 0.80 else 11
			socket = Vector2(-51, -5)
			if driver:
				frame = 10 + posmod(floori(progress * 4.0), 2)
				socket = Vector2(-66, -23) if frame == 10 else Vector2(-67, -62)
			fx = 12 + clampi(floori(progress * 4.0), 0, 3)
		"hurt":
			frame = 12 if foe._pose_time > 0.12 else 13
			tint = Color("ffb9a2")
		"idle":
			if sheet == SHIELD:
				frame = 3 if foe._recovery > 0.15 else 0
			elif big and foe._recovery > 0.15:
				frame = 3 if foe._recovery > 0.45 else 2
			elif not driver and foe._recovery > 0.48:
				frame = 2 if foe._recovery > 0.72 else 3
			elif fposmod(time, 1.6) > 1.1:
				frame = 1
	# Combat can resume walking on the first tick after a dash.
	if driver and foe.pose == "idle" and foe.street_move == "dash" and foe._recovery > 0.0:
		var elapsed := float(Combat.street_attack("dash").rest) - foe._recovery
		if elapsed < 0.48:
			frame = 2 if elapsed < 0.22 else 3
	_body(canvas, feet, foe.facing, sheet, frame, tint)
	if fx >= 0:
		if sheet == SHIELD:
			socket = SHIELD_EDGE[frame - 8]
		elif driver and foe.pose == "warn":
			socket = DRIVER_GRIPS[frame]
			socket.x += 29 - 6 * (fx - 8)
		elif foe.pose != "charge":
			socket = BIG_HANDS[frame - 8] if big else KID_HANDS[frame - 8]
		BossVfx.draw(canvas, HumanFx.SHEET, feet + socket * Vector2(foe.facing, 1), fx, foe.facing)


static func draw_knockdown(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, away: int, flight: float) -> void:
	var sheet := _sheet(foe.kind, "shield" if foe.old_city == "shield" else foe._style)
	var anchor := feet - Vector2(0, 96 * sin(PI * flight))
	var frame := 13 if flight < 0.15 else (14 if flight < 1.0 else 15)
	_body(canvas, anchor, -away, sheet, frame, Color.WHITE)


static func spin_launch(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter) -> void:
	var flight := foe.launch_progress
	var age := Combat.SPIN_DOWN_TIME - foe._pose_time
	var landed := age - Combat.SPIN_LAUNCH_DELAY - Combat.SPIN_FLIGHT_TIME
	var peak := 156.0 if foe.thrown else 65.0
	var lift := 4.0 * peak * flight * (1.0 - flight)
	# One step on the input frame, then four ticks of hit-stop before the boot extends.
	var contact := foe.thrown or age + 0.00001 >= 3.0 / 60.0
	var frame := 13 if flight < 2.0 / 22.0 else 14
	if not contact:
		frame = 0
	if landed >= -0.00001:
		frame = 15
		lift = 8.0 * sin(PI * clampf(landed * 60.0 / 7.0, 0.0, 1.0))
		BossVfx.draw(canvas, CONTACT, feet, 4 + clampi(floori(landed * 20.0), 0, 3), -foe.facing)
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 49.0 - lift * 0.22, Color("15112699"))
	var tint := Color("ffb9a2") if contact and age < Combat.SPIN_LAUNCH_DELAY else Color.WHITE
	_body(canvas, feet - Vector2(0, lift), foe.facing, _sheet(foe.kind, "shield" if foe.old_city == "shield" else foe._style), frame, tint)


static func defeat(canvas: CanvasItem, feet: Vector2, kind: int, style: String, away: int, age: float) -> void:
	var sheet := _sheet(kind, style)
	var big := kind == 2
	var tint := Color(Color.WHITE, 1.0 - smoothstep(0.64, DEFEAT_TIME, age))
	if age < 0.08:
		_body(canvas, feet, -away, sheet, 13, tint)
		return
	var flight_time := 0.28 if big else 0.37
	var flight := clampf((age - 0.08) / flight_time, 0.0, 1.0)
	var travel := 68.0 if big else 106.0
	var height := 34.0 if big else 68.0
	var landing := feet + Vector2(away * travel * flight, -4.0 * height * flight * (1.0 - flight))
	_body(canvas, landing, -away, sheet, 14 if flight < 1.0 else 15, tint)
	if big:
		var impact := age - 0.08 - flight_time
		if impact >= 0.0 and impact < 0.20:
			BossVfx.draw(canvas, CONTACT, landing, 4 + floori(impact * 20.0), away)
		return
	if sheet == DRIVER:
		# Turn edge-on at the apex, then plant the closed sign beside the driver.
		var flip := clampf((age - 0.08) / 0.47, 0.0, 1.0)
		var start: Vector2 = DRIVER_GRIPS[13] * Vector2(-away, 1)
		var grip := start.lerp(Vector2(-away * 76, -18), flip)
		grip.y -= 352.0 * flip * (1.0 - flip)
		var width := maxf(0.04, absf(cos(PI * flip)))
		canvas.draw_set_transform((feet + grip).round(), away * 0.38 * sin(TAU * flip), Vector2(width, 1))
		canvas.draw_texture(BOARD if flip < 0.5 else CLOSED, -BOARD_GRIP, tint)
		canvas.draw_set_transform(Vector2.ZERO)
		return
	# Release from the raised bare foot. The sandal lands after the body.
	var spin := clampf((age - 0.08) / 0.51, 0.0, 1.0)
	var shoe := feet + Vector2(-away * (58.0 - 36.0 * spin), lerpf(-54.0, 8.0, spin) - 492.0 * spin * (1.0 - spin))
	canvas.draw_set_transform(shoe.round(), away * TAU * 2.0 * spin, Vector2(-away, 1))
	canvas.draw_texture(SANDAL, Vector2(-20, -9), tint)
	canvas.draw_set_transform(Vector2.ZERO)
