extends RefCounted

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const HumanFx = preload("res://mob_human_fx.gd")
const BossVfx = preload("res://boss_vfx.gd")
const NightView = preload("res://night_view.gd")
const ChaomaView = preload("res://chaoma_view.gd")
const SeventhView = preload("res://seventh_view.gd")
const MALL := {"madam": 0, "guard": 1, "pom": 2}
const SHEETS := {
	"ghost_driver": ChaomaView.SHEETS[0],
	"madam": SeventhView.SHEETS[0],
	"guard": SeventhView.SHEETS[0],
	"pom": SeventhView.SHEETS[1],
	"queen": NightView.SHEETS[0],
	"mannequin": NightView.SHEETS[0],
	"commuter": preload("res://assets/characters/commuter.png"),
	"tourist": preload("res://assets/characters/tourist.png"),
	"dancer": preload("res://assets/characters/dancer.png"),
	"chef": preload("res://assets/characters/chef.png"),
	"ghost": preload("res://assets/characters/ghost.png"),
	"midnight": preload("res://assets/characters/midnight.png"),
	"general": preload("res://assets/characters/general.png"),
}
# Right-facing highlights from frame zero through contact, relative to the soles.
const CONTACT := {
	"commuter": [Vector2(39, -47), Vector2(55, -61), Vector2(65, -72), Vector2(95, -76)],
	"tourist": [Vector2(38, -44), Vector2(38, -58), Vector2(47, -66), Vector2(78, -30)],
	"dancer": [Vector2(36, -59), Vector2(41, -60), Vector2(59, -71), Vector2(42, -115), Vector2(114, -98)],
	"chef": [Vector2(46, -65), Vector2(46, -75), Vector2(58, -90), Vector2(65, -115), Vector2(93, -116)],
	"ghost": [Vector2(28, -50), Vector2(46, -60), Vector2(78, -79), Vector2(156, -84)],
	"midnight": [Vector2(42, -118), Vector2(52, -95), Vector2(54, -81), Vector2(42, -75), Vector2(32, -122), Vector2(155, -128)],
	"general": [Vector2(56, -50), Vector2(55, -75), Vector2(53, -115), Vector2(57, -144), Vector2(61, -65), Vector2(75, -31)],
}
const DEFEAT_TIME := 0.82
const Cels = preload("res://station_cels.gd")
# The briefcase and backpack shift the silhouette. Anchor each cel at the belt line's x.
const FALLS := {
	"commuter": {
		"sheet": preload("res://assets/characters/commuter_fall.png"),
		"frames": [
			Rect2i(142, 74, 274, 372), Rect2i(602, 74, 324, 366), Rect2i(1097, 60, 355, 336),
			Rect2i(68, 596, 364, 315), Rect2i(536, 613, 418, 295), Rect2i(1070, 613, 375, 327),
			Rect2i(31, 1194, 412, 255), Rect2i(518, 1194, 443, 252), Rect2i(1036, 1232, 467, 214),
		],
		"hips": [148, 163, 185, 197, 220, 208, 220, 231, 242],
	},
	"tourist": {
		"sheet": preload("res://assets/characters/tourist_fall.png"),
		"frames": [
			Rect2i(126, 94, 251, 356), Rect2i(598, 85, 298, 365), Rect2i(1096, 85, 355, 324),
			Rect2i(80, 613, 333, 278), Rect2i(546, 641, 412, 266), Rect2i(1073, 663, 379, 265),
			Rect2i(56, 1230, 386, 231), Rect2i(546, 1242, 391, 223), Rect2i(1039, 1265, 450, 210),
		],
		"hips": [125, 155, 180, 184, 218, 205, 204, 209, 238],
	},
}
static var _falls := {}
const CELL := Vector2(256, 208)


static func prepare_falls() -> void:
	if not _falls.is_empty() or DisplayServer.get_name() == "headless":
		return
	for id in FALLS:
		_falls[id] = Cels._cutout(FALLS[id].sheet, FALLS[id].frames)


static func entry_feet(feet: Vector2, foe: Combat.Fighter) -> Vector2:
	if foe.old_city == "ghost_driver" and foe.pose == "entry":
		var step := smoothstep(0.0, Station.ELITE_ENTRY, foe._pose_time)
		return feet + foe.entry_offset * step
	return feet


static func draw(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	if FALLS.has(foe.old_city) and foe.pose == "hurt":
		var pose := fall_pose(foe.old_city, feet, -foe.facing, 0, foe)
		_draw_fall(canvas, foe.old_city, pose, Color("ffb9a2"))
		return
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	var radius := 32.0 if foe.old_city == "pom" else 55.0
	canvas.draw_circle(Vector2.ZERO, radius, Color("15112699"))
	if foe.old_city == "ghost_driver":
		ChaomaView.draw(canvas, feet, foe.facing, 0, _driver_frame(foe, time))
		return
	if MALL.has(foe.old_city):
		var tint := Color("ffb9a2") if foe.pose == "hurt" else Color.WHITE
		SeventhView.draw(canvas, feet - Vector2(0, foe.height), foe.facing, MALL[foe.old_city],
			_mall_frame(foe, time), tint)
		return
	if foe.old_city in ["queen", "mannequin"]:
		var actor := 0 if foe.old_city == "queen" else 1
		var tint := Color("ffb9a2") if foe.pose == "hurt" else Color.WHITE
		NightView.draw(canvas, feet, foe.facing, actor, _window_frame(foe, time), tint)
		return
	var contact: Array = CONTACT[foe.old_city]
	var hit := contact.size() - 1
	var frame := 0
	var fx := -1
	var socket := Vector2.ZERO
	match foe.pose:
		"walk":
			frame = [0, 1, 0, 7][floori(time * 12) % 4]
		"warn":
			var duration := float(Combat.street_attack(foe.street_move).get("warn", Station.MELEE_WARN))
			var progress := clampf(1.0 - foe._pose_time / duration, 0, 1)
			frame = clampi(hit - ceili(foe._pose_time * 12), 0, hit - 1)
			socket = contact[frame]
			fx = 8 + mini(3, floori(progress * 4))
			socket.x += 29 - 6 * (fx - 8)
		"charge", "punch", "quake":
			var duration := 0.22
			if foe.pose == "charge":
				duration = Combat.charge_time(foe)
			elif foe.pose == "quake":
				duration = 0.45
			var progress := clampf(1.0 - foe._pose_time / duration, 0, 1)
			frame = mini(7, hit + floori(progress * (8 - hit)))
			if foe.pose == "charge":
				socket = Vector2(-56, -12)
				fx = 12
			elif frame == hit:
				# The two film attacks reach beyond the cel. End the streak before recoil.
				socket = contact[hit]
				fx = 4 if foe.kind == 2 else 0
				progress *= 8 - hit
			if fx >= 0:
				fx += mini(3, floori(progress * 4))
		"hurt":
			_body(canvas, feet, foe.facing, foe.old_city, 7, -0.18 * foe.facing, Color("ffb9a2"))
			return
	_body(canvas, feet, foe.facing, foe.old_city, frame)
	if fx >= 0:
		BossVfx.draw(canvas, HumanFx.SHEET, feet + socket * Vector2(foe.facing, 1), fx, foe.facing)


static func _driver_frame(foe: Combat.Fighter, time: float) -> int:
	match foe.pose:
		"entry":
			return [0, 1, 0, 2, 0][floori((Station.ELITE_ENTRY - foe._pose_time) * 6)]
		"walk":
			return [1, 0, 2, 0][floori(time * 6) % 4]
		"warn":
			return 3 if foe._pose_time > 0.3 else 4
		"punch":
			return 5
		"charge":
			return 6
		"hurt":
			return 7
	return 0


static func _mall_frame(foe: Combat.Fighter, time: float) -> int:
	var pom := foe.old_city == "pom"
	if foe.old_city == "guard" and foe.block_time > 0.0:
		return 2
	match foe.pose:
		"warn":
			if foe.old_city == "madam" and foe._pose_time > Combat.street_attack(foe.street_move).warn * 0.57:
				return 2
			return 3
		"charge":
			return 4 if pom and foe._pose_time > Combat.charge_time(foe) * 0.5 else 5
		"punch":
			return 4
		"hurt":
			return 5 if foe.old_city == "madam" else 6
	if pom and foe.street_move == "pounce" and foe._recovery > Combat.street_attack("pounce").rest - 0.245:
		return 6
	if foe.pose == "walk":
		return floori(time * (7 if pom else 5)) % 2 + int(pom)
	return 0


static func _window_frame(foe: Combat.Fighter, time: float) -> int:
	match foe.pose:
		"walk", "retreat":
			return floori(time * 5) % 2
		"warn":
			var duration := float(Combat.street_attack(foe.street_move).get("warn", Station.MELEE_WARN))
			return 2 if foe._pose_time > duration * 0.56 else 3
		"punch", "charge":
			return 4 if foe._pose_time > 0.1 else 5
		"hurt":
			return 6
	return 0


static func mirror(canvas: CanvasItem, foe: Combat.Fighter, left: float, time: float) -> void:
	var feet := foe.mirror_pos - Vector2(left, 0)
	var direction := foe.mirror_facing
	var strike := Combat.street_attack("mirror")
	var phase := 1.0 - foe._pose_time / float(strike.warn) if foe.mirror_active else 1.0
	var tint := Color("58faff", 0.36 + phase * 0.4)
	NightView.draw(canvas, feet, direction, 0, _window_frame(foe, time), tint)


# Prototype using complete approved cels. The leader holds the raised knee
# until contact, including the longer final beat below half health.
static func guardian(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	if foe.kind == Station.STALL_KIND:
		var pushing := foe.street_move == "cart" and foe.pose in ["warn", "charge"]
		var brake := foe.street_move == "brake" and foe.pose == "idle"
		var driver := feet - Vector2(foe.facing * 85, 0)
		var cel := 5 if pushing else (3 if foe.pose in ["warn", "canopy"] else 0)
		var angle := -0.18 * foe.facing if brake else 0.0
		var tint := Color.WHITE
		if foe.pose == "charge":
			cel = 4
		elif foe.pose == "walk":
			cel = [0, 1, 0, 7][floori(time * 12) % 4]
		elif foe.pose == "hurt":
			cel = 7
			angle = -0.18 * foe.facing
			tint = Color("ffb9a2")
		_body(canvas, driver, foe.facing, "chef", cel, angle, tint)
		var cart_pose := "walk" if foe.pose == "charge" else ("idle" if pushing else foe.pose)
		preload("res://night_stall_view.gd").draw(canvas, feet, foe.facing, cart_pose,
				foe._pose_time, time, (0.12 if pushing else (-0.17 if brake else 0.0)) * foe.facing)
		return
	if foe.old_city == "dancer":
		preload("res://plaza_leader_view.gd").draw(canvas, feet, foe, time)
		return
	canvas.draw_set_transform(feet, 0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 55, Color("15112699"))
	var frame := 0
	match foe.pose:
		"entry":
			frame = 2 if foe._pose_time > 0.45 else 1
		"walk":
			frame = [1, 0, 7, 0][floori(time * 9) % 4]
		"warn":
			match foe.street_move:
				"rhythm", "finale": frame = 3
				"sonic": frame = 6
				"summon": frame = 3
				_: frame = 1 if foe._pose_time > 0.38 else 2
		"pulse":
			frame = 2
			preload("res://plaza_speaker_view.gd")._pulse(canvas, feet, clampf(1 - foe._pose_time / 0.38, 0, 1))
		"punch": frame = 4 if foe._pose_time > 0.07 else 5
		"broadcast": frame = 5
		"hurt": frame = 7
	_body(canvas, feet, foe.facing, foe.old_city, frame, 0, Color("ffb9a2") if foe.pose == "hurt" else Color.WHITE)


static func clockwork(canvas: CanvasItem, feet: Vector2, frame: int, bow: bool, tint := Color("b3e6ed")) -> void:
	var source := Rect2(Vector2(frame % 4, floori(frame / 4.0)) * CELL, CELL)
	canvas.draw_set_transform(feet.round(), -0.32 if bow else 0.0, Vector2(-0.7, 0.7))
	canvas.draw_texture_rect_region(SHEETS.general, Rect2(Vector2(-128, -208), CELL), source, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func _body(canvas: CanvasItem, feet: Vector2, facing: int, id: String, frame: int,
		angle := 0.0, tint := Color.WHITE) -> void:
	var source := Rect2(Vector2(frame % 4, floori(frame / 4.0)) * CELL, CELL)
	canvas.draw_set_transform(feet.round(), angle, Vector2(facing, 1))
	canvas.draw_texture_rect_region(SHEETS[id], Rect2(Vector2(-128, -208), CELL), source, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func knockdown(canvas: CanvasItem, feet: Vector2, away: int, flight: float, id: String,
		alpha := 1.0, foe: Combat.Fighter = null) -> void:
	if FALLS.has(id):
		var pose := fall_pose(id, feet, away, flight, foe)
		pose.alpha = alpha
		_draw_fall(canvas, id, pose)
		return
	if id == "ghost_driver":
		ChaomaView.draw(canvas, feet - Vector2(0, 96 * sin(PI * flight)), -away, 0,
			7 if flight < 0.62 else 8, Color(Color.WHITE, alpha))
		return
	if MALL.has(id):
		var frame := 5 if id == "madam" else (6 if flight < 0.62 else 7)
		SeventhView.draw(canvas, feet - Vector2(0, 96 * sin(PI * flight)), -away,
			MALL[id], frame, Color(Color.WHITE, alpha))
		return
	if id in ["queen", "mannequin"]:
		var landing := feet - Vector2(0, 96 * sin(PI * flight))
		NightView.draw(canvas, landing, -away, 0 if id == "queen" else 1,
			6 if flight < 0.62 else 7, Color(Color.WHITE, alpha))
		return
	# Rotate the whole recovery cel about the torso as the body falls.
	var tilt := smoothstep(0.0, 0.82, flight)
	var angle := away * tilt * PI * 0.5
	var center := feet - Vector2(0, lerpf(78, 48, tilt) + 96 * sin(PI * flight))
	var pivot := center + Vector2(0, 78).rotated(angle)
	_body(canvas, pivot, -away, id, 7, angle, Color(Color.WHITE, alpha))


static func defeat(canvas: CanvasItem, feet: Vector2, away: int, age: float, id: String) -> void:
	if FALLS.has(id):
		_draw_fall(canvas, id, defeat_pose(id, feet, away, age))
		return
	var flight := clampf(age / 0.46, 0.0, 1.0)
	var landing := feet + Vector2(away * 116 * flight, 0)
	knockdown(canvas, landing, away, flight, id, 1.0 - smoothstep(0.58, DEFEAT_TIME, age))


static func defeat_pose(id: String, feet: Vector2, away: int, age: float) -> Dictionary:
	var flight := clampf(age / 0.46, 0.0, 1.0)
	var ground := feet + Vector2(away * 116 * flight, 0)
	var pose := fall_pose(id, ground, away, age / 0.52)
	pose.alpha = 1.0 - smoothstep(0.58, DEFEAT_TIME, age)
	return pose


static func fall_pose(id: String, ground: Vector2, away: int, progress: float, foe: Combat.Fighter = null) -> Dictionary:
	var sheet: Dictionary = FALLS[id]
	var frame := 0
	for start in [0.10, 0.21, 0.36, 0.51, 0.70, 0.79, 0.91, 1.0]:
		if progress >= start:
			frame += 1
	var lift := 96.0 * sin(PI * clampf((progress - 0.10) / 0.60, 0, 1))
	if progress >= 0.70:
		lift = 10.0 * sin(PI * clampf((progress - 0.76) / 0.15, 0, 1))
	if foe != null:
		# Live launches must meet the lane exactly when combat registers the landing.
		var height := 156.0 if foe.thrown else 96.0
		lift = height * sin(PI * progress)
		frame = mini(frame, 4)
		if progress >= 1.0:
			lift = 0.0
			frame = 7
			if foe._pose_time <= 0.14:
				var step := clampi(floori((0.14 - foe._pose_time) * 36), 0, 4)
				frame = [5, 6, 3, 1, 0][step]
				lift = 6.0 if step == 1 else 0.0
	var scale: Vector2 = Vector2(-away, 1) * (145.0 / sheet.frames[0].size.y)
	var anchor := Vector2(sheet.hips[frame], sheet.frames[frame].size.y)
	return {"frame": frame, "ground": ground, "origin": ground - anchor * scale - Vector2(0, lift),
		"scale": scale, "alpha": 1.0}


static func _draw_fall(canvas: CanvasItem, id: String, pose: Dictionary, tint := Color.WHITE) -> void:
	if not _falls.has(id):
		return
	Cels.shadow(canvas, pose.ground, 55 if pose.frame < 5 else 75, 0.55 * pose.alpha)
	canvas.draw_set_transform(pose.origin.round(), 0, pose.scale)
	canvas.draw_texture(_falls[id][pose.frame], Vector2.ZERO, Color(tint, pose.alpha))
	canvas.draw_set_transform(Vector2.ZERO)
