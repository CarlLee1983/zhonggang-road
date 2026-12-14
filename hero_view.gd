extends RefCounted

const Combat = preload("res://combat.gd")
const ACTIONS := preload("res://assets/hero-actions.png")
const RUN := preload("res://assets/hero-run.png")
const SCALE := 0.61
const GUARD := 0
const JAB := 1
const KICK := 4
const CHAMBER := 5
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
# Lower edge of the recoil drawing. These points become its contacts as it falls.
const FALL_CONTACTS := [
	Vector2(1085, 1228), Vector2(1045, 1228), Vector2(1042, 1227),
	Vector2(1038, 1223), Vector2(973, 1055),
]


# A jump may become a kick or punch before the hero lands. Use the
# rendered action's pivot and orientation for anything passing underneath.
class Silhouette:
	static var _mask: BitMap
	var bounds: Rect2
	var source: Rect2
	var to_atlas: Transform2D

	func covers(point: Vector2) -> bool:
		if not bounds.has_point(point):
			return false
		if _mask == null:
			_mask = BitMap.new()
			_mask.create_from_image_alpha(ACTIONS.get_image(), 0.05)
		var pixel := to_atlas * point
		return source.has_point(pixel) and _mask.get_bitv(Vector2i(pixel))


static func draw_hero(canvas: CanvasItem, feet: Vector2, fighter: Combat.Fighter, elapsed: float,
		silhouette: Silhouette = null, charge := 0.0, trail := Vector2.ZERO) -> void:
	var frame := GUARD
	var lift := 0.0
	var plant := 0.0
	var fall := 0.0
	var progress := fighter.pose_progress
	var running := _run_frame(fighter.walk_phase)
	match fighter.pose:
		"walk":
			if fighter.walk_weight > 0.24:
				frame = running
		"idle":
			if fighter.walk_weight > 0.70:
				frame = running
		"jump":
			frame = JUMP
		"punch":
			if progress < 0.46:
				frame = JAB + clampi(fighter.punch_step, 0, 2)
			else:
				frame = _recovery_frame(fighter, running)
			plant = _attack_plant(progress, fighter.walk_weight, 0.34, Combat.PUNCH_POSE_TIME)
			plant += 8.0 * (1.0 - smoothstep(0.19, 0.64, progress))
		"kick":
			if progress < 0.35:
				frame = KICK
			elif progress < 0.68:
				frame = CHAMBER
			else:
				frame = _recovery_frame(fighter, running)
			plant = _attack_plant(progress, fighter.walk_weight, 0.42, Combat.KICK_POSE_TIME)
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

	var tint := Color.WHITE
	if (fighter.pose == "hurt" and fighter._pose_time > 0.13) or \
			(fighter.invuln > 0.0 and int(elapsed * 14.0) % 2 == 0 and fighter.hp > 0):
		tint = Color(1.0, 0.84, 0.81)
	var origin := feet + Vector2(plant * fighter.facing, -fighter.height - lift).round()
	var placement := Transform2D(tilt * fighter.facing, Vector2(fighter.facing, 1.0), 0.0, origin)
	if silhouette != null and frame < RUN_FIRST:
		var to_screen := placement.scaled_local(Vector2.ONE * SCALE)
		to_screen.origin -= to_screen.basis_xform(PIVOTS[frame])
		silhouette.source = REGIONS[frame]
		silhouette.bounds = to_screen * silhouette.source
		silhouette.to_atlas = to_screen.affine_inverse()
	canvas.draw_set_transform(Vector2.ZERO)
	if trail.x * fighter.facing < -4.0:
		_dash_trail(canvas, feet - Vector2(0, fighter.height), trail, fighter.facing, progress)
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
	_draw_frame(canvas, frame, tint)
	canvas.draw_set_transform(Vector2.ZERO)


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


static func _dash_trail(canvas: CanvasItem, feet: Vector2, trail: Vector2, facing: int, progress: float) -> void:
	var fade := 1.0 - smoothstep(0.0, 0.62, progress)
	if fade <= 0.0:
		return
	for i in range(3, 0, -1):
		var ghost := feet + trail * (i * 0.30)
		canvas.draw_set_transform(ghost.round(), 0.0, Vector2(facing, 1))
		_draw_frame(canvas, JAB + 1, Color(0.55, 2.3, 3.0, fade * (0.65 - i * 0.15)))
	canvas.draw_set_transform(Vector2.ZERO)
	for i in 7:
		var end := feet + Vector2((i % 3 - 1) * 18 * facing, -22 - i * 18)
		var start := end + trail * (0.65 + float(i * 5 % 7) * 0.06)
		var edge := Vector2(0, 2 + i % 3)
		canvas.draw_polygon(PackedVector2Array([start, end - edge, end + edge]),
			PackedColorArray([Color("32dbff", 0.0), Color("fff8a6", fade), Color("50eaff", fade)]))


static func draw_afterimage(canvas: CanvasItem, tint: Color) -> void:
	_draw_frame(canvas, RUN_FIRST + 7, tint)


static func _run_frame(phase: float) -> int:
	return RUN_FIRST + floori(fposmod(phase, TAU) * RUN_POSES.size() / TAU)


static func _recovery_frame(fighter: Combat.Fighter, running: int) -> int:
	if fighter.height > 0.0:
		return JUMP
	return running if fighter.walk_weight > 0.34 else GUARD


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


static func _draw_frame(canvas: CanvasItem, frame: int, tint: Color) -> void:
	if frame >= RUN_FIRST:
		var pose: Array = RUN_POSES[frame - RUN_FIRST]
		var crop: Rect2 = pose[0]
		var pivot: Vector2 = pose[1]
		var scale := Vector2(SCALE, pose[2])
		canvas.draw_texture_rect_region(RUN, Rect2((crop.position - pivot) * scale, crop.size * scale), crop, tint)
		return
	var region: Rect2 = REGIONS[frame]
	var origin: Vector2 = (region.position - PIVOTS[frame]) * SCALE
	canvas.draw_texture_rect_region(ACTIONS, Rect2(origin, region.size * SCALE), region, tint)
