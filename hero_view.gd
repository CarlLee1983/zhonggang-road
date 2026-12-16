extends RefCounted

const Combat = preload("res://combat.gd")
const StrikeInk = preload("res://strike_ink.gd")
const ACTIONS := preload("res://assets/hero-actions.png")
const RUN := preload("res://assets/hero-run.png")
const GROUND_JAB := preload("res://assets/hero-jab.png")
const AIR_JAB := preload("res://assets/hero-air-jab.png")
const GROUND_CROSS := preload("res://assets/hero-cross.png")
const AIR_CROSS := preload("res://assets/hero-air-cross.png")
const GROUND_HOOK := preload("res://assets/hero-hook.png")
const AIR_HOOK := preload("res://assets/hero-air-hook.png")
const GROUND_KICK := preload("res://assets/hero-kick.png")
const AIR_KICK := preload("res://assets/hero-air-kick.png")
const SPIN_KICK := preload("res://assets/hero-spin-kick.png")
const CHARGE := preload("res://assets/hero-charge.png")
const AIR_CHARGE := preload("res://assets/hero-air-charge.png")
const AIR_CHARGE_HANDS := [Vector2(-15, -75), Vector2(-37, -66), Vector2(-40, -74), Vector2(-35, -79)]
# The extended glove and trailing shoe cross the regular grid in rows two and three.
const AIR_CHARGE_LEFT := [0, 362, 724, 1086, 0, 362, 712, 1060, 0, 380, 724, 1086]
const AIR_CHARGE_RIGHT := [362, 724, 1086, 1448, 362, 712, 1060, 1448, 380, 724, 1086, 1448]
const AIR_CHARGE_PIVOTS := [
	Vector2(192, 354), Vector2(545, 354), Vector2(901, 354), Vector2(1250, 354),
	Vector2(179, 716), Vector2(511, 716), Vector2(876, 716), Vector2(1209, 716),
	Vector2(141, 1078), Vector2(531, 1078), Vector2(904, 1078), Vector2(1260, 1078),
]
const CHARGE_WALK := preload("res://assets/hero-charge-walk.png")
const CHARGE_WALK_PIVOTS := [
	Vector2(227, 407), Vector2(671, 408), Vector2(1117, 407), Vector2(1559, 404),
	Vector2(222, 851), Vector2(665, 850), Vector2(1114, 850), Vector2(1560, 848),
]
const CHARGE_WALK_HANDS := [
	Vector2(-26, -60), Vector2(-26, -61), Vector2(-27, -62), Vector2(-26, -59),
	Vector2(-25, -60), Vector2(-25, -61), Vector2(-27, -61), Vector2(-27, -60),
]
const CHARGE_HANDS := [Vector2(-26, -75), Vector2(-24, -63), Vector2(-44, -51), Vector2(-42, -45)]
const CHARGE_WALK_STEP := 20.7
const CHARGE_TRAIL := preload("res://assets/fx/hero-charge-trail.png")
const CHARGE_PIVOTS := [
	Vector2(184, 326), Vector2(546, 326), Vector2(905, 326), Vector2(1265, 326),
	Vector2(174, 684), Vector2(514, 684), Vector2(875, 684), Vector2(1231, 684),
	Vector2(165, 1052), Vector2(536, 1052), Vector2(900, 1052), Vector2(1269, 1052),
]
const CHARGE_HIT_CELS := [7, 7, 7, 7, 8, 8, 8, 9, 9, 9, 10, 10, 10, 11, 11, 11]
const CHARGE_MISS_CELS := [7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 11]
const AIR_KICK_PIVOTS := [
	Vector2(182, 335), Vector2(548, 338), Vector2(903, 341), Vector2(1261, 346),
	Vector2(183, 714), Vector2(531, 713), Vector2(876, 710), Vector2(1240, 710),
	Vector2(169, 1072), Vector2(524, 1072), Vector2(890, 1070), Vector2(1253, 1069),
]
const SPIN_KICK_PIVOTS := [
	Vector2(184, 331), Vector2(542, 331), Vector2(917, 331), Vector2(1250, 332),
	Vector2(177, 695), Vector2(515, 695), Vector2(870, 695), Vector2(1228, 695),
	Vector2(169, 1057), Vector2(522, 1056), Vector2(897, 1056), Vector2(1264, 1056),
]
const SPIN_CONTACT := Vector2(97, -91)
const SPIN_SWEEP := [
	Vector2(42, -49), Vector2(72, -69), SPIN_CONTACT, SPIN_CONTACT, SPIN_CONTACT, SPIN_CONTACT, Vector2(96, -72),
]
# 14 pose ticks plus four ground or two airborne hit-stop ticks.
const KICK_CELS := [0, 1, 2, 3, 4, 5, 6, 6, 6, 6, 7, 7, 8, 9, 9, 10, 11, 11]
# Follow the kick's hit-stop timing, driving the tucked knee forward without extending the boot.
const KNEE_BY_KICK_CEL := [0, 1, 1, 2, 2, 3, 4, 8, 9, 9, 10, 11]
const KNEE_CONTACT := Vector2(50, -74)
const AIR_KICK_CELS := [0, 1, 2, 3, 4, 5, 6, 6, 6, 7, 7, 8, 9, 9, 10, 11]
const KICK_NO_STOP_CELS := [0, 1, 2, 3, 4, 5, 6, 6, 7, 8, 9, 9, 10, 11]
const HOOK_PIVOTS := [
	Vector2(178, 328), Vector2(543, 328), Vector2(908, 328), Vector2(1270, 328),
	Vector2(184, 691), Vector2(544, 691), Vector2(908, 691), Vector2(1270, 691),
	Vector2(184, 1052), Vector2(544, 1052), Vector2(908, 1052), Vector2(1270, 1052),
]
const AIR_HOOK_PIVOTS := [
	Vector2(192, 354), Vector2(548, 354), Vector2(908, 354), Vector2(1268, 354),
	Vector2(186, 716), Vector2(545, 716), Vector2(892, 716), Vector2(1254, 716),
	Vector2(166, 1078), Vector2(539, 1078), Vector2(906, 1078), Vector2(1266, 1078),
]
# The target leaves the ground on tick six. Turn only once the arm is overhead.
const THROW_LIFT := [5, 5, 6, 6, 7, 7, 7, 7, 7, 7, 7, 8, 9, 10, 11, 11]
const HOOK_CELS := [0, 1, 2, 3, 4, 5, 6, 7, 7, 8, 8, 9, 10, 11]
# Without hit stop, shorten only the recovery to fit the same combat pose.
const HOOK_NO_STOP_CELS := [0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 11]
const CROSS_PIVOTS := [
	Vector2(226, 399), Vector2(665, 399), Vector2(1109, 399), Vector2(1552, 399),
	Vector2(222, 845), Vector2(665, 845), Vector2(1110, 845), Vector2(1552, 845),
]
const CROSS_CELS := [0, 1, 2, 3, 4, 4, 4, 5, 6, 7, 7]
const AIR_CROSS_PIVOTS := [
	Vector2(224, 432), Vector2(663, 432), Vector2(1093, 432), Vector2(1510, 432),
	Vector2(185, 876), Vector2(642, 876), Vector2(1102, 876), Vector2(1553, 876),
]
# Without hit stop the air cross uses the ground cross timing.
const AIR_CROSS_CELS := [0, 1, 2, 3, 4, 4, 4, 5, 5, 6, 6, 7, 7]
const JAB_PIVOTS := [
	Vector2(251, 446), Vector2(238, 446), Vector2(228, 446),
	Vector2(251, 452), Vector2(238, 452), Vector2(240, 452),
]
const PUNCH_FPS := 60.0
const STRAIGHT_CONTACT_TIME := 3.0 / PUNCH_FPS
const HOOK_CONTACT_TIME := 6.0 / PUNCH_FPS
const KICK_CONTACT_TIME := 6.0 / PUNCH_FPS
const JAB_CELS := [0, 1, 2, 3, 3, 3, 4, 4, 5, 5, 5]
const AIR_JAB_PIVOTS := [
	Vector2(222, 430), Vector2(657, 430), Vector2(1093, 430), Vector2(1521, 430),
	Vector2(187, 874), Vector2(644, 874), Vector2(1102, 874), Vector2(1553, 874),
]
const AIR_JAB_CELS := [0, 1, 2, 3, 3, 4, 4, 5, 5, 6, 7, 7]
const AIR_JAB_NO_STOP_CELS := [0, 1, 2, 3, 3, 4, 5, 5, 6, 7, 7]
const SCALE := 0.61
const GUARD := 0
const JAB := 1
const JUMP := 6
const HURT := 7

# Each drawing has its own crop and registration point in sheet coordinates.
const REGIONS := [
	Rect2(64, 651, 192, 266), Rect2(364, 654, 227, 263),
	Rect2(677, 654, 235, 262), Rect2(1002, 648, 199, 269),
	Rect2(57, 966, 236, 266), Rect2(389, 958, 160, 274),
	Rect2(686, 947, 183, 232), Rect2(969, 973, 249, 259),
]
const PIVOTS := [
	Vector2(155, 914), Vector2(454, 913), Vector2(769, 913), Vector2(1094, 914),
	Vector2(170, 1229), Vector2(494, 1229), Vector2(780, 1211), Vector2(1078, 1229),
]
const RUN_FIRST := 8
# Each half starts at the forward shoe's landing and ends with toe-off and flight.
# Crop, pivot and vertical scale register the head and the supporting shoe together.
const RUN_POSES := [
	[Rect2(50, 24, 214, 276), Vector2(151, 296), 0.59],
	[Rect2(692, 651, 183, 268), Vector2(773, 915), 0.60],
	[Rect2(703, 24, 172, 271), Vector2(773, 291), 0.60],
	[Rect2(1015, 24, 177, 271), Vector2(1086, 291), 0.61],
	[Rect2(66, 337, 180, 272), Vector2(147, 605), 0.61],
	[Rect2(380, 336, 182, 275), Vector2(460, 607), 0.60],
	[Rect2(679, 336, 197, 246), Vector2(774, 589), 0.65],
	[Rect2(972, 964, 254, 251), Vector2(1087, 1223), 0.64],
	[Rect2(64, 651, 196, 272), Vector2(151, 919), 0.59],
	[Rect2(383, 24, 179, 271), Vector2(456, 291), 0.59],
	[Rect2(1025, 651, 165, 272), Vector2(1086, 919), 0.60],
	[Rect2(382, 651, 181, 268), Vector2(459, 915), 0.61],
	[Rect2(60, 964, 186, 273), Vector2(147, 1233), 0.61],
	[Rect2(384, 964, 179, 273), Vector2(460, 1233), 0.60],
	[Rect2(691, 963, 186, 237), Vector2(770, 1209), 0.65],
	[Rect2(982, 336, 227, 259), Vector2(1091, 602), 0.62],
]
const JAB_FIRST := RUN_FIRST + 16
const AIR_JAB_FIRST := JAB_FIRST + 6
const CROSS_FIRST := AIR_JAB_FIRST + 8
const AIR_CROSS_FIRST := CROSS_FIRST + 8
const HOOK_FIRST := AIR_CROSS_FIRST + 8
const AIR_HOOK_FIRST := HOOK_FIRST + 12
const KICK_FIRST := AIR_HOOK_FIRST + 12
const AIR_KICK_FIRST := KICK_FIRST + 12
const SPIN_KICK_FIRST := AIR_KICK_FIRST + 12
const DODGE_FIRST := SPIN_KICK_FIRST + 12
# Use the crouch, drive and recovery of the charged lunge, skipping its punch.
const DODGE_CELS := [1, 2, 3, 4, 5, 5, 6, 6, 9, 10, 11]
# Lower edge of the recoil drawing. These points become its contacts as it falls.
const FALL_CONTACTS := [
	Vector2(1085, 1228), Vector2(1045, 1228), Vector2(1042, 1227),
	Vector2(1038, 1223), Vector2(973, 1055),
]


# A jump may become a kick or punch before the hero lands. Use the
# rendered action's pivot and orientation for anything passing underneath.
class Silhouette:
	static var _masks := {}
	var texture: Texture2D
	var bounds: Rect2
	var source: Rect2
	var to_atlas: Transform2D

	func covers(point: Vector2) -> bool:
		if not bounds.has_point(point):
			return false
		if not _masks.has(texture):
			var mask := BitMap.new()
			mask.create_from_image_alpha(texture.get_image(), 0.05)
			_masks[texture] = mask
		var pixel := to_atlas * point
		return source.has_point(pixel) and _masks[texture].get_bitv(Vector2i(pixel))


static func draw_hero(canvas: CanvasItem, feet: Vector2, fighter: Combat.Fighter, elapsed: float,
		silhouette: Silhouette = null, charge := 0.0, trail := Vector2.ZERO,
		punch_lead := 0.0, dash_facing := 0, dashing := false,
		dash_path: PackedVector2Array = PackedVector2Array(), jump_ticks: int = 7,
		special_light := Color.WHITE) -> void:
	var frame := GUARD
	var facing := fighter.facing
	var spin_tick := -1
	var lift := 0.0
	var plant := 0.0
	var fall := 0.0
	var progress := fighter.pose_progress
	var running := _run_frame(fighter.walk_phase)
	match fighter.pose:
		"grab":
			frame = JAB_FIRST + 4
		"throw":
			var tick := floori(progress * Combat.THROW_TIME * PUNCH_FPS + 0.0001)
			frame = JAB_FIRST + 4 if tick < 5 else HOOK_FIRST + THROW_LIFT[mini(tick - 5, THROW_LIFT.size() - 1)]
			if tick < 13 and fighter.grab_facing != 0:
				facing = fighter.grab_facing
		"guard":
			frame = CROSS_FIRST + 2
		"dodge":
			var index := mini(floori(progress * DODGE_CELS.size()), DODGE_CELS.size() - 1)
			frame = DODGE_FIRST + DODGE_CELS[index]
			if fighter.dodge_direction.x != 0.0:
				facing = int(signf(fighter.dodge_direction.x))
		"walk":
			if fighter.walk_weight > 0.24:
				frame = running
		"idle":
			if fighter.walk_weight > 0.70:
				frame = running
		"jump":
			frame = JUMP
		"punch":
			plant = _punch_plant(fighter)
			if fighter.ground_punch_facing != 0 or fighter.air_punch_facing != 0:
				var age := progress * Combat.PUNCH_POSE_TIME
				# Hit stop can advance the drawing while movement and recovery stay frozen.
				var tick := floori((age + punch_lead) * PUNCH_FPS + 0.0001)
				var airborne := fighter.air_punch_facing != 0 and fighter.height > 0.0
				if airborne:
					plant = 0.0
				if fighter.punch_step == 2:
					var cels := HOOK_CELS if punch_lead > 0.0 else HOOK_NO_STOP_CELS
					frame = (AIR_HOOK_FIRST if airborne else HOOK_FIRST) + cels[clampi(tick, 0, cels.size() - 1)]
				elif airborne:
					if fighter.punch_step == 1:
						var cels := AIR_CROSS_CELS if punch_lead > 0.0 else CROSS_CELS
						frame = AIR_CROSS_FIRST + cels[clampi(tick, 0, cels.size() - 1)]
					else:
						var cels := AIR_JAB_CELS if punch_lead > 0.0 else AIR_JAB_NO_STOP_CELS
						frame = AIR_JAB_FIRST + cels[clampi(tick, 0, cels.size() - 1)]
				elif fighter.punch_step == 0:
					# Touchdown keeps the elapsed punch tick and plants the support shoe.
					frame = JAB_FIRST + JAB_CELS[clampi(tick, 0, JAB_CELS.size() - 1)]
				else:
					frame = CROSS_FIRST + CROSS_CELS[clampi(tick, 0, CROSS_CELS.size() - 1)]
				if fighter.ground_punch_facing != 0 and fighter.punch_step != 2 and age >= 0.15 and fighter.walk_weight > 0.34:
					frame = running
			else:
				if progress < 0.46:
					frame = JAB + clampi(fighter.punch_step, 0, 2)
				else:
					frame = _recovery_frame(fighter, running)
				plant += 8.0 * (1.0 - smoothstep(0.19, 0.64, progress))
		"kick":
			var airborne := fighter.air_kick and fighter.height > 0.0
			var tick := floori((progress * Combat.KICK_POSE_TIME + punch_lead) * PUNCH_FPS + 0.0001)
			var cels := AIR_KICK_CELS if fighter.air_kick else KICK_CELS
			if punch_lead <= 0.0:
				cels = KICK_NO_STOP_CELS
			# On landing, continue the same phase with a planted support shoe.
			var first := AIR_KICK_FIRST if airborne else KICK_FIRST
			if fighter.spin_kick:
				first = SPIN_KICK_FIRST
				spin_tick = tick
			var cel: int = cels[clampi(tick, 0, cels.size() - 1)]
			frame = first + (KNEE_BY_KICK_CEL[cel] if fighter.knee_kick else cel)
			if not airborne:
				plant = _kick_plant(fighter)
		"hurt":
			if fighter._pose_time > 0.04:
				frame = HURT
		"knocked_down":
			frame = HURT
			var down_time := 0.48 - fighter._pose_time
			fall = smoothstep(0.0, 0.09, down_time) * smoothstep(0.0, 0.15, fighter._pose_time)

	if fighter.hp <= 0:
		frame = HURT
		fall = 1.0
	var tilt := -1.53 * fall
	if fall > 0.0:
		lift = _fall_floor(tilt)
	elif frame == GUARD:
		lift = roundf((1.0 - cos(elapsed * 4.0)) * 0.5)

	var ground_offset := Vector2(-39.0 * fall * fighter.facing, 0.0)
	canvas.draw_set_transform(feet + ground_offset, 0.0, Vector2(1.0, 0.17))
	var shadow_radius := 55.0 + 21.0 * fall - fighter.height * 0.23
	canvas.draw_circle(Vector2.ZERO, shadow_radius, Color("15112699"))

	var tint := special_light
	if (fighter.pose == "hurt" and fighter._pose_time > 0.13) or \
			(fighter.invuln > 0.0 and int(elapsed * 14.0) % 2 == 0 and fighter.hp > 0):
		tint = Color(1.0, 0.84, 0.81)
	var dash := dash_facing != 0 and fighter.pose == "punch" and fighter.hp > 0
	if dash or charging_pose(fighter, charge):
		var direction := dash_facing if dash else fighter.facing
		var airborne := fighter.height > 0.0
		var at := feet - Vector2(0, roundf(fighter.height))
		var transform := Transform2D(0.0, Vector2(direction, 1), 0.0, at)
		var cel := _charge_cel(fighter, charge, jump_ticks)
		if dash:
			var distance := clampf(-trail.x * direction, 0.0, Combat.PUNCH_DASH_DISTANCE)
			var travel := roundi(distance * PUNCH_FPS / Combat.PUNCH_DASH_SPEED)
			var tick := floori((progress * Combat.PUNCH_POSE_TIME + punch_lead) * PUNCH_FPS + 0.0001)
			if dashing:
				cel = _dash_cel(maxi(1, travel), airborne)
			else:
				var cels := CHARGE_HIT_CELS if punch_lead > 0.0 else CHARGE_MISS_CELS
				cel = cels[mini(tick, cels.size() - 1)]
			if distance > 0.0:
				_charge_trail(canvas, transform, distance, travel, travel - 1 if dashing else 8 + tick,
						airborne, trail.y, dash_path)
		canvas.draw_set_transform_matrix(transform)
		_draw_charge(canvas, cel, tint, silhouette, transform, airborne,
				elapsed if not dash and charge >= 1.0 else -1.0)
		canvas.draw_set_transform(Vector2.ZERO)
		return
	var origin := feet + Vector2(plant * fighter.facing, -fighter.height - lift).round()
	if frame >= KICK_FIRST and fighter.pose == "kick":
		facing = fighter.kick_facing
	elif frame >= JAB_FIRST and fighter.pose == "punch":
		facing = fighter.air_punch_facing if fighter.air_punch_facing != 0 else fighter.ground_punch_facing
	var placement := Transform2D(tilt * facing, Vector2(facing, 1.0), 0.0, origin)
	canvas.draw_set_transform(Vector2.ZERO)
	if frame >= DODGE_FIRST:
		var fade := smoothstep(0.0, 0.3, progress) * (1.0 - smoothstep(0.55, 0.95, progress))
		for i in range(3, 0, -1):
			var ghost := placement
			ghost.origin -= (fighter.dodge_direction * minf(20.0 * i, 170.0 * progress)).round()
			canvas.draw_set_transform_matrix(ghost)
			_draw_frame(canvas, frame, Color(Color("8cfff0"), fade * (0.44 - i * 0.10)))
		canvas.draw_set_transform(Vector2.ZERO)
	if charge >= 0.2:
		var energy := Color("ffce38") if charge >= 1.0 else Color("36edff")
		var pulse := (0.5 + 0.5 * sin(elapsed * 17.0)) * charge
		_gather(canvas, origin - Vector2(0, 83), elapsed, charge, energy)
		for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var rim := placement
			rim.origin += direction * (2.0 + roundf(3.0 * pulse))
			canvas.draw_set_transform_matrix(rim)
			_draw_frame(canvas, frame, Color(energy * 4.0, 0.45 * charge))
		tint = tint.lerp(Color(energy * 2.0, 1.0), 0.48 * pulse)
	canvas.draw_set_transform_matrix(placement)
	if frame >= SPIN_KICK_FIRST and spin_tick >= 4 and spin_tick < 11:
		var power := 1.0 - smoothstep(6.0, 11.0, spin_tick)
		StrikeInk.sweep(canvas, Vector2(-77, -70), Vector2(-11, -14), SPIN_SWEEP[spin_tick - 4],
				6.0, Color("ef5922"), Color("ffcd54"), power * 0.84)
	_draw_frame(canvas, frame, tint, silhouette, placement)
	canvas.draw_set_transform(Vector2.ZERO)


# Split the sequence at contact so the extended pose starts on the damage tick.
# Leave a full-body echo where the strike passed through, independent of the moving hero.
static func draw_jump_trail(canvas: CanvasItem, origin: Vector2, direction: int, path: PackedVector2Array) -> void:
	for age in [6, 4, 2]:
		if path.size() <= age:
			continue
		var offset: Vector2 = path[-1 - age] - path[-1]
		canvas.draw_set_transform(origin + offset.round(), 0.0, Vector2(direction, 1))
		_draw_frame(canvas, JUMP, Color(Color("8cfff0"), 0.36 - age * 0.045))
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_dodge_echo(canvas: CanvasItem, feet: Vector2, facing: int, age: float) -> void:
	if age < 0.0 or age >= 0.30:
		return
	var life := 1.0 - smoothstep(0.04, 0.30, age)
	var jade := Color("38ffdf")
	var pose := Transform2D(0.0, Vector2(facing, 1), 0.0, feet.round())
	canvas.draw_set_transform_matrix(pose)
	_draw_charge(canvas, 4, Color(0.28, 2.6, 2.4, 0.65 * life))
	for i in 10:
		var height := -112 + (i * 41) % 104
		var drift := age * (140 + i % 4 * 100)
		var point := Vector2(46 - (i * 29) % 88 - drift, height).round()
		var length := roundf((18 + (i * 23) % 41) * life)
		canvas.draw_rect(Rect2(point.x - length, point.y, length, 3), Color(jade, life * 0.68))
		canvas.draw_rect(Rect2(point.x, point.y, 5, 3), Color(Color.WHITE, life))
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_special(canvas: CanvasItem, feet: Vector2, game: Combat,
		silhouette: Silhouette = null) -> void:
	var fighter := game.hero
	var impact := game.super_impact_time()
	var windup := clampf(game.super_time / impact, 0.0, 1.0)
	var recovery := clampf((game.super_time - impact) / (game.super_duration() - impact), 0.0, 1.0)
	var before := game.super_time < impact
	var air := fighter.height > 0.0
	var origin := feet - Vector2(0, roundf(fighter.height))
	var placement := Transform2D(0.0, Vector2(fighter.facing, 1), 0.0, origin)
	canvas.draw_set_transform(feet, 0.0, Vector2(1.0, 0.17))
	canvas.draw_circle(Vector2.ZERO, 55.0 - fighter.height * 0.23, Color("15112699"))
	canvas.draw_set_transform(Vector2.ZERO)

	var first := DODGE_FIRST
	var cel: int
	var load := mini(5, floori(windup * 6.0))
	var release := mini(7, floori(recovery * 8.0))
	match game.super_kind:
		"burst":
			cel = [0, 1, 2, 3, 3, 2][load] if before else 0
			_gather(canvas, origin - Vector2(0, 80), game.super_time, windup * (1.0 - recovery), Color("ffce38"))
		"slam":
			if before:
				first = AIR_HOOK_FIRST
				cel = [0, 5, 7, 8, 6, 3][load]
			else:
				cel = [3, 3, 3, 2, 2, 1, 1, 0][release]
		"hook":
			first = AIR_HOOK_FIRST if air else HOOK_FIRST
			cel = load if before else [6, 7, 7, 8, 9, 10, 11, 11][release]
		"spin", "fly":
			first = SPIN_KICK_FIRST if game.super_kind == "spin" else (AIR_KICK_FIRST if air else KICK_FIRST)
			cel = load if before else [6, 6, 7, 7, 8, 9, 10, 11][release]
		"rush", "ultimate":
			var ultimate := game.super_kind == "ultimate"
			cel = [1, 2, 3, 4, 5, 6][load] if before else [7, 7, 8, 8, 9, 9, 10, 11][release]
			var path := game.super_origin - fighter.pos
			var fade := 1.0 - smoothstep(0.0, 0.35, recovery)
			if path.length() > 1.0 and fade > 0.0:
				var count := 5 if ultimate else 3
				var tint := Color("ffcd51") if ultimate else Color("87fff1")
				for i in range(count, 0, -1):
					var ghost := placement
					ghost.origin += (path.limit_length(48.0 * count) * i / count).round()
					canvas.draw_set_transform_matrix(ghost)
					_draw_charge(canvas, maxi(3, cel - i), Color(tint, fade * (0.48 - 0.38 * i / count)))

	canvas.draw_set_transform_matrix(placement)
	if game.super_kind in ["burst", "ultimate"] and recovery < 0.75:
		_draw_charge(canvas, cel, Color.WHITE, silhouette, placement, false, game.super_time)
	else:
		_draw_frame(canvas, first + cel, Color.WHITE, silhouette, placement)
	canvas.draw_set_transform(Vector2.ZERO)


static func charging_pose(fighter: Combat.Fighter, charge: float) -> bool:
	if charge <= 0.0 or fighter.hp <= 0:
		return false
	return fighter.pose == "jump" if fighter.height > 0.0 else fighter.pose in ["idle", "walk"]


# The walk sheet follows the twelve dash drawings. Select the same pose for the fist glow.
static func charge_hand(fighter: Combat.Fighter, charge: float, jump_ticks: int = 7) -> Vector2:
	var cel := _charge_cel(fighter, charge, jump_ticks)
	if fighter.height > 0.0:
		return AIR_CHARGE_HANDS[cel] - Vector2(0, fighter.height)
	if cel >= CHARGE_PIVOTS.size():
		return CHARGE_WALK_HANDS[cel - CHARGE_PIVOTS.size()]
	return CHARGE_HANDS[cel]


static func _charge_cel(fighter: Combat.Fighter, charge: float, jump_ticks: int) -> int:
	if fighter.height > 0.0:
		# Even at full charge, tuck the knees before drawing the fist back.
		return clampi(floori((jump_ticks - 1) / 2.0), 0, _charge_stage(charge))
	if fighter.walk_weight >= 0.73:
		var step := floori(fighter.walk_distance / CHARGE_WALK_STEP) % CHARGE_WALK_PIVOTS.size()
		return CHARGE_PIVOTS.size() + step
	# Step through the existing shoulder and knee bends on the way up and down.
	if fighter.walk_weight >= 0.48:
		return 1
	return mini(_charge_stage(charge), 3 if fighter.walk_weight < 0.14 else 2)


static func _charge_stage(charge: float) -> int:
	if charge >= 1.0:
		return 3
	if charge >= 26.0 / 36.0:
		return 2
	return 1 if charge >= 17.0 / 36.0 else 0


static func _dash_cel(tick: int, airborne: bool) -> int:
	if tick <= 0:
		return 3
	if tick < 3:
		return 4
	return 5 if tick < (6 if airborne else 7) else 6


# The ultimate carries its rim through the dash and impact rows.
class ChargeAura:
	static var sheets := {}
	static var frames := {}
	var rim: ImageTexture
	var roots := PackedVector2Array()

	func _init(sheet: Texture2D, crop: Rect2, pivot: Vector2, scale: float) -> void:
		if not sheets.has(sheet):
			var rows := int(crop.size.y) if sheet == AIR_CHARGE else sheet.get_height()
			sheets[sheet] = sheet.get_image().get_region(Rect2i(0, 0, sheet.get_width(), rows))
		var body: Image = sheets[sheet].get_region(Rect2i(crop))
		var size := Vector2i((crop.size * scale).round())
		body.resize(size.x, size.y, Image.INTERPOLATE_NEAREST)
		# Ignore faint paint outside the figure before finding the flame anchors.
		body.convert(Image.FORMAT_RGBA8)
		var pixels := body.get_data()
		for i in range(3, pixels.size(), 4):
			if pixels[i] < 100:
				pixels[i] = 0
		body.set_data(size.x, size.y, false, Image.FORMAT_RGBA8, pixels)
		var origin := ((crop.position - pivot) * scale).round()
		for i in 5:
			var y := -15 - i * 21
			var strip := body.get_region(Rect2i(0, y - int(origin.y), size.x, 4)).get_used_rect()
			if strip.has_area():
				roots.append(Vector2(origin.x + strip.position.x, y))
				roots.append(Vector2(origin.x + strip.end.x, y))

		var ink := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		var glow := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		for radius in [7, 3]:
			ink.fill(Color("ff660e56") if radius == 7 else Color("fff17aac"))
			for i in 8:
				var offset := Vector2i((Vector2.RIGHT.rotated(i * TAU / 8.0) * radius).round())
				offset.y = mini(offset.y, 1)
				glow.blit_rect_mask(ink, body, Rect2i(Vector2i.ZERO, size), offset)
		rim = ImageTexture.create_from_image(glow)

	static func draw(canvas: CanvasItem, sheet: Texture2D, crop: Rect2, pivot: Vector2,
			scale: float, elapsed: float) -> void:
		var key := [sheet, crop]
		if not frames.has(key):
			frames[key] = ChargeAura.new(sheet, crop, pivot, scale)
		var aura: ChargeAura = frames[key]
		var pulse := 0.5 + 0.5 * sin(elapsed * 13.0)
		var origin := ((crop.position - pivot) * scale).round()
		canvas.draw_texture(aura.rim, origin, Color(1.0, 0.91 + pulse * 0.09, 1.0, 0.89 + pulse * 0.11))
		for i in aura.roots.size():
			var side := -1 if i % 2 == 0 else 1
			var root := aura.roots[i]
			var phase := elapsed * 12.0 + i * 2.4
			var height := 8 + roundi(3.0 * sin(phase)) + i % 4
			for j in height:
				var t := float(j) / height
				var x := roundf(4.0 + 8.0 * t + sin(phase - t * 5.0) * (2 + 3 * t))
				var width := 1 + floori((1.0 - t) * 7.0)
				var pos := root + Vector2(side * x - width, -j * 3)
				var color := Color("ffea5e").lerp(Color("ff7f13"), t)
				canvas.draw_rect(Rect2(pos, Vector2(width * 2, 3)), Color(color, 0.63 - t * 0.12))
			var age := fposmod(elapsed * 1.9 + i * 0.38197, 1.0)
			var ember := root + Vector2(side * (14 + 19 * age), -12 - 58 * age).round()
			canvas.draw_rect(Rect2(ember, Vector2(3, 6)), Color(Color("fff59c"), sin(age * PI) * 0.69))


static func _draw_charge(canvas: CanvasItem, cel: int, tint: Color,
		silhouette: Silhouette = null, placement := Transform2D.IDENTITY, airborne := false,
		aura_time := -1.0) -> void:
	var sheet: Texture2D
	var crop: Rect2
	var pivot: Vector2
	var scale: float
	if airborne:
		var left: int = AIR_CHARGE_LEFT[cel]
		sheet = AIR_CHARGE
		crop = Rect2(left, floori(cel / 4.0) * 362, AIR_CHARGE_RIGHT[cel] - left, 362)
		pivot = AIR_CHARGE_PIVOTS[cel]
		scale = 0.47
	elif cel >= CHARGE_PIVOTS.size():
		var step := cel - CHARGE_PIVOTS.size()
		sheet = CHARGE_WALK
		crop = Rect2((step % 4) * 444, floori(step / 4.0) * 444, 442, 438)
		pivot = CHARGE_WALK_PIVOTS[step]
		scale = 0.39
	else:
		sheet = CHARGE
		crop = Rect2((cel % 4) * 362, floori(cel / 4.0) * 362, 362, 350)
		pivot = CHARGE_PIVOTS[cel]
		scale = 0.50
	if aura_time >= 0.0:
		ChargeAura.draw(canvas, sheet, crop, pivot, scale, aura_time)
	_draw_action(canvas, sheet, crop, pivot, scale, tint, silhouette, placement)


static func _charge_trail(canvas: CanvasItem, placement: Transform2D, distance: float,
		travel: int, tick: int, airborne: bool, rise: float, dash_path: PackedVector2Array) -> void:
	# The first eight cells follow the dash. Contact starts at cell eight even on a short dash.
	if tick < 0 or tick >= 13:
		return
	var fade := minf(1.0, (13 - tick) / 5.0)
	for i in range(3, 0, -1):
		var old := maxi(0, travel - 2 * i)
		var fraction := float(old) / maxi(1, travel)
		var ghost := placement
		if airborne and dash_path.size() > 1:
			# Map the 60 Hz drawing to the nearest physics sample in world space.
			var sample := roundi(fraction * (dash_path.size() - 1))
			ghost.origin += (dash_path[sample] - dash_path[-1]).round()
		else:
			var offset := roundf(old * Combat.PUNCH_DASH_SPEED / PUNCH_FPS) - roundf(distance)
			ghost.origin += placement.x * offset
			if airborne:
				ghost.origin.y += roundf(rise * (1.0 - fraction))
		canvas.draw_set_transform_matrix(ghost)
		_draw_charge(canvas, _dash_cel(old, airborne), Color(Color.WHITE, fade * (0.40 - 0.096 * i)),
				null, ghost, airborne)
	canvas.draw_set_transform_matrix(placement)
	var size := Vector2(roundf(distance), 144)
	var crop := Rect2(Vector2((tick % 4 + 1) * 224, (floori(tick / 4.0) + 1) * 144) - size, size)
	canvas.draw_texture_rect_region(CHARGE_TRAIL, Rect2(-size, size), crop)


# Stagger the motes so energy keeps flowing in while a full charge is held.
static func _gather(canvas: CanvasItem, center: Vector2, elapsed: float, charge: float, color: Color) -> void:
	for i in 22:
		var age := fposmod(elapsed * 1.65 + i * 0.38197, 1.0)
		var ray := Vector2.RIGHT.rotated(i * 2.4 + elapsed * 1.4 + age * 0.45)
		var point := center + ray * lerpf(142.0, 26.0, age) * Vector2(1.0, 0.82)
		var alpha := sin(age * PI) * smoothstep(0.2, 0.8, charge)
		var radius := 2.0 + float(i % 3)
		canvas.draw_line(point, point + ray * (8.0 + age * 12.0), Color(color, alpha * 0.65), radius)
		canvas.draw_circle(point, radius + 2.0, Color(color, alpha * 0.45))
		canvas.draw_circle(point, radius, Color(color, alpha))
		canvas.draw_circle(point, radius * 0.55, Color(Color.WHITE, alpha))


static func draw_afterimage(canvas: CanvasItem, tint: Color) -> void:
	_draw_frame(canvas, RUN_FIRST + 7, tint)


static func _run_frame(phase: float) -> int:
	return RUN_FIRST + floori(fposmod(phase, TAU) * RUN_POSES.size() / TAU)


static func _recovery_frame(fighter: Combat.Fighter, running: int) -> int:
	if fighter.height > 0.0:
		return JUMP
	return running if fighter.walk_weight > 0.34 else GUARD


static func _kick_plant(fighter: Combat.Fighter) -> float:
	return _attack_plant(fighter.pose_progress, fighter.walk_weight, 0.42, Combat.KICK_POSE_TIME)


static func _punch_plant(fighter: Combat.Fighter) -> float:
	return _attack_plant(fighter.pose_progress, fighter.walk_weight, 0.34, Combat.PUNCH_POSE_TIME)


static func air_punch_contact(fighter: Combat.Fighter) -> Vector2:
	var facing := fighter.air_punch_facing
	if fighter.height > 0.0:
		if fighter.punch_step == 2:
			return fighter.pos + Vector2(48 * facing, -126 - fighter.height)
		if fighter.punch_step == 1:
			return fighter.pos + Vector2(81 * facing, -88 - fighter.height)
		return fighter.pos + Vector2(78 * facing, -52 - fighter.height)
	# The grounded drawing offsets its planted stance when the player keeps moving.
	var plant := _punch_plant(fighter) * fighter.facing
	if fighter.punch_step == 2:
		return fighter.pos + Vector2(48 * facing + plant, -126)
	if fighter.punch_step == 1:
		return fighter.pos + Vector2(74 * facing + plant, -85)
	return fighter.pos + Vector2(88 * facing + plant, -87)


static func kick_contact(fighter: Combat.Fighter) -> Vector2:
	if fighter.air_kick and fighter.height > 0.0:
		return fighter.pos + Vector2(89 * fighter.kick_facing, -79 - fighter.height)
	if fighter.knee_kick:
		var plant := roundf(_kick_plant(fighter) * fighter.facing)
		return fighter.pos + Vector2(KNEE_CONTACT.x * fighter.kick_facing + plant, KNEE_CONTACT.y)
	var contact := SPIN_CONTACT if fighter.spin_kick else Vector2(61, -98)
	return fighter.pos + Vector2(contact.x * fighter.kick_facing + _kick_plant(fighter) * fighter.facing, contact.y)


static func _attack_plant(progress: float, weight: float, release: float, duration: float) -> float:
	# Movement slows during the active pose. Visually hold the support shoe for
	# the strike, then let the drawing catch up as the next step starts.
	var planted_distance := minf(progress, release) * duration * Combat.HERO_SPEED * 0.55
	return -planted_distance * weight * (1.0 - smoothstep(release, 1.0, progress))


static func _fall_floor(tilt: float) -> float:
	var floor_y := 0.0
	for contact: Vector2 in FALL_CONTACTS:
		floor_y = maxf(floor_y, (contact - PIVOTS[HURT]).rotated(tilt).y)
	return floor_y * SCALE


static func _draw_frame(canvas: CanvasItem, frame: int, tint: Color,
		silhouette: Silhouette = null, placement := Transform2D.IDENTITY) -> void:
	if frame >= DODGE_FIRST:
		_draw_charge(canvas, frame - DODGE_FIRST, tint, silhouette, placement)
		return
	if frame >= SPIN_KICK_FIRST:
		var cel := frame - SPIN_KICK_FIRST
		var crop := Rect2((cel % 4) * 362, floori(cel / 4.0) * 362, 362, 362)
		_draw_action(canvas, SPIN_KICK, crop, SPIN_KICK_PIVOTS[cel], 0.50, tint, silhouette, placement)
		return
	if frame >= KICK_FIRST:
		var air := frame >= AIR_KICK_FIRST
		var cel := frame - (AIR_KICK_FIRST if air else KICK_FIRST)
		var crop := Rect2((cel % 4) * 362, floori(cel / 4.0) * 362, 362, 362 if air else 342)
		var pivot: Vector2 = AIR_KICK_PIVOTS[cel] if air else crop.position + Vector2(184, 328)
		_draw_action(canvas, AIR_KICK if air else GROUND_KICK, crop, pivot, 0.51 if air else 0.50,
				tint, silhouette, placement)
		return
	if frame >= HOOK_FIRST:
		var air := frame >= AIR_HOOK_FIRST
		var cel := frame - (AIR_HOOK_FIRST if air else HOOK_FIRST)
		var crop := Rect2((cel % 4) * 362, floori(cel / 4.0) * 362, 362, 362)
		var pivot: Vector2 = AIR_HOOK_PIVOTS[cel] if air else HOOK_PIVOTS[cel]
		_draw_action(canvas, AIR_HOOK if air else GROUND_HOOK, crop, pivot, 0.49 if air else 0.505,
				tint, silhouette, placement)
		return
	if frame >= AIR_CROSS_FIRST:
		var cel := frame - AIR_CROSS_FIRST
		var crop := Rect2((cel % 4) * 444, floori(cel / 4.0) * 444, 442, 425)
		_draw_action(canvas, AIR_CROSS, crop, AIR_CROSS_PIVOTS[cel], 0.395, tint, silhouette, placement)
		return
	if frame >= CROSS_FIRST:
		var cel := frame - CROSS_FIRST
		var crop := Rect2((cel % 4) * 444, 0 if cel < 4 else 444, 442, 442)
		_draw_action(canvas, GROUND_CROSS, crop, CROSS_PIVOTS[cel], 0.412, tint, silhouette, placement)
		return
	if frame >= AIR_JAB_FIRST:
		var cel := frame - AIR_JAB_FIRST
		var crop := Rect2((cel % 4) * 444, floori(cel / 4.0) * 444, 442, 425)
		_draw_action(canvas, AIR_JAB, crop, AIR_JAB_PIVOTS[cel], 0.41, tint, silhouette, placement)
		return
	if frame >= JAB_FIRST:
		var cel := frame - JAB_FIRST
		var crop := Rect2((cel % 3) * 512, floori(cel / 3.0) * 512, 512, 512)
		_draw_action(canvas, GROUND_JAB, crop, crop.position + JAB_PIVOTS[cel], 0.375, tint, silhouette, placement)
		return
	if frame >= RUN_FIRST:
		var pose: Array = RUN_POSES[frame - RUN_FIRST]
		var crop: Rect2 = pose[0]
		var pivot: Vector2 = pose[1]
		var scale := Vector2(SCALE, pose[2])
		canvas.draw_texture_rect_region(RUN, Rect2((crop.position - pivot) * scale, crop.size * scale), crop, tint)
		return
	_draw_action(canvas, ACTIONS, REGIONS[frame], PIVOTS[frame], SCALE, tint, silhouette, placement)


static func _draw_action(canvas: CanvasItem, texture: Texture2D, crop: Rect2, pivot: Vector2,
		scale: float, tint: Color, silhouette: Silhouette, placement: Transform2D) -> void:
	canvas.draw_texture_rect_region(texture, Rect2((crop.position - pivot) * scale, crop.size * scale), crop, tint)
	if silhouette != null:
		var to_screen := placement.scaled_local(Vector2.ONE * scale)
		to_screen.origin -= to_screen.basis_xform(pivot)
		silhouette.texture = texture
		silhouette.source = crop
		silhouette.bounds = to_screen * crop
		silhouette.to_atlas = to_screen.affine_inverse()
