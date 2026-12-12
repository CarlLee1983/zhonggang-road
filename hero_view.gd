extends RefCounted

const Combat = preload("res://combat.gd")
const ACTIONS := preload("res://assets/hero-actions.png")
const PASSING_STRIDES := preload("res://assets/hero-passing.png")
const SCALE := 0.61
const PASSING_SCALE := 0.26
const GUARD := 8
const JAB := 9
const KICK := 12
const CHAMBER := 13
const JUMP := 14
const HURT := 15
const PASSING := 16

# Each drawing has its own crop and registration point in sheet coordinates.
const REGIONS := [
	Rect2(60, 25, 204, 269), Rect2(396, 25, 163, 267),
	Rect2(687, 25, 199, 250), Rect2(1000, 25, 202, 269),
	Rect2(59, 337, 189, 271), Rect2(385, 339, 176, 265),
	Rect2(687, 337, 189, 252), Rect2(1004, 337, 199, 270),
	Rect2(64, 651, 192, 266), Rect2(364, 654, 227, 263),
	Rect2(677, 654, 235, 262), Rect2(1002, 648, 199, 269),
	Rect2(57, 966, 236, 266), Rect2(389, 958, 160, 274),
	Rect2(686, 947, 183, 232), Rect2(969, 973, 249, 259),
	Rect2(313, 137, 356, 625), Rect2(1070, 137, 378, 625),
]
const PIVOTS := [
	Vector2(161, 291), Vector2(474, 289), Vector2(793, 277), Vector2(1103, 302),
	Vector2(161, 605), Vector2(468, 601), Vector2(789, 591), Vector2(1105, 615),
	Vector2(155, 914), Vector2(454, 913), Vector2(769, 913), Vector2(1094, 914),
	Vector2(170, 1229), Vector2(494, 1229), Vector2(780, 1211), Vector2(1078, 1229),
	Vector2(472, 759), Vector2(1245, 759),
]
# Lower edge of the recoil drawing. These points become its contacts as it falls.
const FALL_CONTACTS := [
	Vector2(1085, 1228), Vector2(1045, 1228), Vector2(1042, 1227),
	Vector2(1038, 1223), Vector2(973, 1055),
]


static func draw_hero(canvas: CanvasItem, feet: Vector2, fighter: Combat.Fighter, elapsed: float) -> void:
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
	canvas.draw_set_transform(origin, tilt * fighter.facing, Vector2(fighter.facing, 1.0))
	_draw_frame(canvas, frame, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_afterimage(canvas: CanvasItem, tint: Color) -> void:
	_draw_frame(canvas, 2, tint)


static func _run_frame(phase: float) -> int:
	# Give the landing pose more time before the trailing push and brief flight.
	var stride := fposmod(phase / PI, 2.0)
	var leg := floori(stride)
	var first := leg * 4
	var step := fposmod(stride, 1.0)
	if step < 0.28:
		return first
	if step < 0.46:
		return PASSING + leg
	if step < 0.64:
		return first + 1
	if step < 0.80:
		return first + 2
	return first + 3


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
	var region: Rect2 = REGIONS[frame]
	var texture := PASSING_STRIDES if frame >= PASSING else ACTIONS
	var scale := PASSING_SCALE if frame >= PASSING else SCALE
	var origin: Vector2 = (region.position - PIVOTS[frame]) * scale
	canvas.draw_texture_rect_region(texture, Rect2(origin, region.size * scale), region, tint)
