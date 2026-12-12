extends RefCounted

const Combat = preload("res://combat.gd")
const PORTRAIT := preload("res://assets/fighters.png")
const INK := Color("171320")
const TEAL := Color("147a70")
const TEAL_DARK := Color("104b4b")
const TEAL_LIGHT := Color("48ac95")
const CREAM := Color("f5f1d6")
const SLEEVE_SHADE := Color("b3b8a0")
const SHIRT_SHADE := Color("bfb6ce")
const DENIM := Color("524768")
const DENIM_DARK := Color("332b48")
const DENIM_LIGHT := Color("6b5e82")
const RED := Color("d83a42")
const RED_DARK := Color("822a3d")
const SKIN := Color("ffc491")
const SKIN_SHADE := Color("d77b5b")
const GRID := 2.0

static var _head: ImageTexture


class Pose:
	var hip := Vector2(-2, -23)
	var neck := Vector2(1, -48)
	var head := Vector2(0, -1)
	var far_shoulder := Vector2(11, -44)
	var far_elbow := Vector2(17, -33)
	var far_fist := Vector2(23, -46)
	var near_shoulder := Vector2(-12, -43)
	var near_elbow := Vector2(-16, -34)
	var near_fist := Vector2(-4, -38)
	var far_knee := Vector2(17, -15)
	var far_ankle := Vector2(19, -5)
	var near_knee := Vector2(-15, -15)
	var near_ankle := Vector2(-18, -5)
	var far_shoe := 0.02
	var near_shoe := -0.06
	var tilt := 0.0
	var lift := 0.0


static func draw_hero(canvas: CanvasItem, feet: Vector2, fighter: Combat.Fighter, elapsed: float) -> void:
	var pose := Pose.new()
	var flash := fighter.pose == "hurt" or (fighter.invuln > 0.0 and int(elapsed * 14) % 2 == 0)
	var tint := Color(1.5, 0.62, 0.62, 0.8) if flash else Color.WHITE
	var breath := sin(elapsed * 5.0) * 0.9
	pose.neck.y += breath
	pose.near_shoulder.y += breath
	pose.far_shoulder.y += breath
	pose.near_fist.y += breath
	pose.far_fist.y += breath
	match fighter.pose:
		"idle", "walk":
			if fighter.walk_weight > 0.0:
				_walk(pose, fighter.walk_phase, fighter.walk_weight)
		"jump":
			_jump(pose, fighter.height)
		"punch":
			_punch(pose, fighter.punch_step, fighter.pose_progress)
			if fighter.height == 0.0 and fighter.walk_weight > 0.0:
				# Keep the gait in the legs while the punching arm follows through and retracts.
				_walk(pose, fighter.walk_phase, fighter.walk_weight, smoothstep(0.30, 1.0, fighter.pose_progress))
		"kick":
			_kick(pose, fighter.pose_progress)
		"hurt":
			_hurt(pose, fighter._pose_time / 0.21)
		"knocked_down":
			_knocked_down(pose, fighter._pose_time / 0.48)

	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 57.0 - fighter.height * 0.23, Color("15112699"))
	canvas.draw_set_transform(feet + Vector2(0, -fighter.height + pose.lift).round(),
			pose.tilt * fighter.facing, Vector2(fighter.facing * GRID, GRID))
	_trail(canvas, pose, fighter.pose, fighter.punch_step, fighter.pose_progress)

	_leg(canvas, pose.hip + Vector2(6, 0), pose.far_knee, pose.far_ankle, pose.far_shoe, true, tint)
	_arm(canvas, pose.far_shoulder, pose.far_elbow, pose.far_fist, true, tint)
	_leg(canvas, pose.hip - Vector2(5, 0), pose.near_knee, pose.near_ankle, pose.near_shoe, false, tint)
	_jacket(canvas, pose, tint)
	_draw_head(canvas, (pose.neck + pose.head).round(), tint)
	_arm(canvas, pose.near_shoulder, pose.near_elbow, pose.near_fist, false, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func _walk(pose: Pose, phase: float, weight: float, arm_swing := 1.0) -> void:
	var near := fposmod(phase / TAU, 1.0)
	var far := fposmod(near + 0.5, 1.0)
	# 120 screen pixels per cycle, with one shoe traveling back in local space at any instant.
	var near_ankle := _stride(near, -2.0)
	var far_ankle := _stride(far, 2.0)
	pose.near_ankle = pose.near_ankle.lerp(near_ankle, weight)
	pose.far_ankle = pose.far_ankle.lerp(far_ankle, weight)
	pose.near_knee = pose.near_knee.lerp(Vector2(near_ankle.x * 0.54 + 4.0, -15.0 + near_ankle.y * 0.36), weight)
	pose.far_knee = pose.far_knee.lerp(Vector2(far_ankle.x * 0.55 + 5.0, -15.0 + far_ankle.y * 0.36), weight)
	var near_shoe := -sin(near * TAU) * 0.36 if near >= 0.5 else 0.0
	var far_shoe := -sin(far * TAU) * 0.36 if far >= 0.5 else 0.0
	pose.near_shoe = lerpf(pose.near_shoe, near_shoe, weight)
	pose.far_shoe = lerpf(pose.far_shoe, far_shoe, weight)
	var bob := cos(phase * 2.0) * 1.65
	pose.hip += Vector2(0, bob * weight)
	var upper_body := weight * arm_swing
	pose.neck += Vector2(6, bob) * upper_body
	pose.head += Vector2(1, -0.3 * bob) * upper_body
	pose.near_shoulder += Vector2(4, bob) * upper_body
	pose.far_shoulder += Vector2(4, bob) * upper_body
	var swing := cos(phase)
	pose.near_elbow += Vector2(-swing * 13.0, swing * 4.0 + bob) * upper_body
	pose.near_fist += Vector2(-swing * 19.0, swing * 7.0 + bob) * upper_body
	pose.far_elbow += Vector2(swing * 11.0 - 5.0, -swing * 2.0 + bob) * upper_body
	pose.far_fist += Vector2(swing * 16.0 - 6.0, -swing * 7.0 + bob) * upper_body


static func _stride(phase: float, offset: float) -> Vector2:
	if phase < 0.5:
		return Vector2(15.0 - phase * 60.0 + offset, -5)
	var swing := (phase - 0.5) * 2.0
	return Vector2(lerpf(-15.0, 15.0, smoothstep(0.0, 1.0, swing)) + offset, -5.0 - sin(swing * PI) * 13.0)


static func _jump(pose: Pose, height: float) -> void:
	var tuck := smoothstep(0.0, 65.0, height)
	pose.hip += Vector2(-2, 2) * tuck
	pose.neck += Vector2(3, 0) * tuck
	pose.head += Vector2(3, 1) * tuck
	pose.near_elbow += Vector2(-3, -1) * tuck
	pose.near_fist += Vector2(-4, -12) * tuck
	pose.far_elbow += Vector2(5, -4) * tuck
	pose.far_fist += Vector2(2, -8) * tuck
	pose.near_knee += Vector2(8, -6) * tuck
	pose.far_knee += Vector2(4, -10) * tuck
	pose.near_ankle += Vector2(11, -7) * tuck
	pose.far_ankle += Vector2(-9, -10) * tuck
	pose.near_shoe = 0.56 * tuck
	pose.far_shoe = 0.32 * tuck


static func _punch(pose: Pose, step: int, progress: float) -> void:
	# Damage resolves on input. The first pose establishes contact, then the shoulder follows through.
	var reach := lerpf(0.87, 1.0, smoothstep(0.0, 0.16, progress)) * (1.0 - smoothstep(0.20, 1.0, progress))
	var roll := sin(progress * PI) * reach
	match step:
		0:
			pose.hip += Vector2(4, 1) * reach
			pose.neck += Vector2(7, 1) * reach
			pose.far_shoulder += Vector2(9, -3) * reach
			pose.far_elbow += Vector2(20, -18) * reach
			pose.far_fist += Vector2(39, -6) * reach
			pose.near_fist += Vector2(5, -9) * reach
			pose.near_elbow += Vector2(3, 2) * reach
			pose.far_knee += Vector2(6, 0) * reach
		1:
			pose.hip += Vector2(6, 2) * reach
			pose.neck += Vector2(9, 3) * reach
			pose.near_shoulder += Vector2(23, 0) * reach
			pose.near_elbow += Vector2(48, -15) * reach
			pose.near_fist += Vector2(64, -11) * reach
			pose.far_fist += Vector2(-9, -5) * reach
			pose.far_elbow += Vector2(-4, 3) * reach
			pose.near_knee += Vector2(11, 1) * reach
			pose.near_shoe = -0.30 * reach
		2:
			pose.hip += Vector2(5, -3) * reach
			pose.neck += Vector2(5, -3) * reach
			pose.head += Vector2(-3, -1) * reach
			pose.far_shoulder += Vector2(11, -4) * reach
			pose.far_elbow += Vector2(19, -17) * reach + Vector2(-4, -4) * roll
			pose.far_fist += Vector2(28, -17) * reach + Vector2(-12, -23) * roll
			pose.near_shoulder += Vector2(1, 6) * reach
			pose.near_fist += Vector2(7, -3) * reach
			pose.near_elbow += Vector2(8, 5) * reach
			pose.far_knee += Vector2(10, -1) * reach
			pose.near_knee += Vector2(4, -3) * reach
			pose.near_shoe = -0.33 * reach


static func _kick(pose: Pose, progress: float) -> void:
	var reach := lerpf(0.9, 1.0, smoothstep(0.0, 0.16, progress)) * (1.0 - smoothstep(0.23, 0.81, progress))
	var chamber := smoothstep(0.26, 0.57, progress) * (1.0 - smoothstep(0.58, 1.0, progress))
	pose.hip += Vector2(-6, -2) * reach
	pose.neck += Vector2(-12, -1) * reach
	pose.head += Vector2(-2, 2) * reach
	pose.near_shoulder += Vector2(-9, -1) * reach
	pose.near_elbow += Vector2(-11, -3) * reach
	pose.near_fist += Vector2(-13, -10) * reach
	pose.far_shoulder += Vector2(-14, 1) * reach
	pose.far_elbow += Vector2(-16, 1) * reach
	pose.far_fist += Vector2(-14, -6) * reach
	pose.near_knee += Vector2(-7, -2) * reach
	pose.far_knee += Vector2(13, -20) * reach + Vector2(8, -13) * chamber
	pose.far_ankle += Vector2(40, -46) * reach + Vector2(-5, -19) * chamber
	pose.far_shoe = -1.31 * reach + 0.45 * chamber


static func _hurt(pose: Pose, remaining: float) -> void:
	var recoil := smoothstep(0.0, 0.90, remaining)
	pose.hip += Vector2(-3, 3) * recoil
	pose.neck += Vector2(-11, 1) * recoil
	pose.head += Vector2(-4, -3) * recoil
	pose.near_shoulder += Vector2(-8, 2) * recoil
	pose.near_elbow += Vector2(-11, -2) * recoil
	pose.near_fist += Vector2(-18, -3) * recoil
	pose.far_shoulder += Vector2(-9, 6) * recoil
	pose.far_elbow += Vector2(4, 5) * recoil
	pose.far_fist += Vector2(8, 10) * recoil
	pose.far_knee += Vector2(3, 1) * recoil


static func _knocked_down(pose: Pose, remaining: float) -> void:
	var fall := smoothstep(0.0, 0.30, remaining)
	_hurt(pose, 0.6 * fall)
	pose.tilt = -1.27 * fall
	pose.lift = -4.0 * fall
	pose.near_knee += Vector2(11, -6) * fall
	pose.far_knee += Vector2(8, 3) * fall
	pose.near_ankle += Vector2(19, -8) * fall
	pose.far_ankle += Vector2(9, 1) * fall


static func _draw_head(canvas: CanvasItem, neck: Vector2, tint: Color) -> void:
	if _head == null:
		# Keep the original hair and expression. Trim the old jacket and shoulder at the jaw.
		var image := PORTRAIT.get_image().get_region(Rect2i(83, 14, 173, 137))
		for y in range(116, image.get_height()):
			var start := clampi(57 + (y - 116) * 2, 0, 88)
			var end := 143 - (y - 116) * 2
			for x in image.get_width():
				if x < start or x > end:
					image.set_pixel(x, y, Color.TRANSPARENT)
		_head = ImageTexture.create_from_image(image)
	canvas.draw_texture_rect(_head, Rect2(neck + Vector2(-25, -33), Vector2(43, 34)), false, tint)


static func _jacket(canvas: CanvasItem, pose: Pose, tint: Color) -> void:
	var n := pose.neck
	var h := pose.hip
	var left := pose.near_shoulder + Vector2(-6, 3)
	var right := pose.far_shoulder + Vector2(6, 4)
	_poly(canvas, [left, n + Vector2(-9, -1), n + Vector2(9, -1), right,
			h + Vector2(18, -1), h + Vector2(10, 3), h + Vector2(-13, 4), h + Vector2(-18, 0)], INK, tint)
	_poly(canvas, [left + Vector2(2, 1), n + Vector2(-9, 1), n + Vector2(8, 1), right + Vector2(-2, 1),
			h + Vector2(16, -2), h + Vector2(8, 1), h + Vector2(-13, 2), h + Vector2(-16, -1)], TEAL, tint)
	_poly(canvas, [n + Vector2(-4, 0), n + Vector2(6, 0), h + Vector2(7, 0), h + Vector2(-5, 1),
			n + Vector2(-1, 10)], CREAM, tint)
	_poly(canvas, [n + Vector2(6, 4), h + Vector2(7, 0), h + Vector2(-5, 1), h + Vector2(-5, -2),
			h + Vector2(3, -4), n + Vector2(3, 9)], SHIRT_SHADE, tint)
	_poly(canvas, [n + Vector2(-10, 1), n + Vector2(-6, 1), n + Vector2(-1, 7),
			h + Vector2(-7, 2), h + Vector2(-14, 0), h + Vector2(-10, -3), n + Vector2(-6, 9)], TEAL_DARK, tint)
	_poly(canvas, [n + Vector2(6, 1), n + Vector2(11, 1), n + Vector2(8, 13), h + Vector2(16, -4),
			h + Vector2(15, -1), h + Vector2(8, 1), n + Vector2(6, 12)], TEAL_DARK, tint)
	_poly(canvas, [n + Vector2(-9, 3), n + Vector2(-7, 4), n + Vector2(-5, 7), n + Vector2(-7, 7)], CREAM, tint)
	_poly(canvas, [h + Vector2(-15, -2), h + Vector2(-7, 0), h + Vector2(-8, 2),
			h + Vector2(-14, 0)], CREAM, tint)
	_poly(canvas, [h + Vector2(8, -1), h + Vector2(15, -3), h + Vector2(15, 0),
			h + Vector2(9, 1)], CREAM, tint)
	var crest := (n.lerp(h, 0.39) + Vector2(10, -2)).round()
	_poly(canvas, [crest + Vector2(-3, 4), crest + Vector2(-1, -3), crest + Vector2(1, -3),
			crest + Vector2(4, 4), crest + Vector2(2, 4), crest + Vector2(1, 2),
			crest + Vector2(-1, 2), crest + Vector2(-2, 4)], CREAM, tint)
	canvas.draw_rect(Rect2(crest + Vector2(0, -1), Vector2(1, 2)), TEAL_LIGHT * tint)


static func _arm(canvas: CanvasItem, shoulder: Vector2, elbow: Vector2, fist: Vector2, far: bool, tint: Color) -> void:
	var sleeve := CREAM.darkened(0.20) if far else CREAM
	var shadow := SLEEVE_SHADE.darkened(0.18) if far else SLEEVE_SHADE
	var upper := elbow - shoulder
	var lower := fist - elbow
	var cuff := fist.lerp(elbow, 0.28)
	_segment(canvas, shoulder, elbow, 6.3, 5.8, sleeve, shadow, tint)
	_segment(canvas, elbow, cuff, 5.6, 4.8, sleeve, shadow, tint)
	_segment(canvas, cuff - lower.normalized(), fist, 4.9, 4.0, TEAL_DARK, TEAL, tint)
	_joint(canvas, elbow, upper.normalized(), 4.1, sleeve, tint)
	_piping(canvas, shoulder, elbow, 3.7, TEAL, tint)
	_piping(canvas, elbow, cuff, 3.1, TEAL, tint)
	var knuckle := fist.round()
	_poly(canvas, [knuckle + Vector2(-6, -4), knuckle + Vector2(-3, -7), knuckle + Vector2(3, -7),
			knuckle + Vector2(6, -4), knuckle + Vector2(7, 2), knuckle + Vector2(3, 6),
			knuckle + Vector2(-3, 6), knuckle + Vector2(-6, 3)], INK, tint)
	var skin := SKIN.darkened(0.13) if far else SKIN
	_poly(canvas, [knuckle + Vector2(-4, -3), knuckle + Vector2(-2, -5), knuckle + Vector2(3, -5),
			knuckle + Vector2(5, -3), knuckle + Vector2(5, 2), knuckle + Vector2(2, 4),
			knuckle + Vector2(-2, 4), knuckle + Vector2(-4, 2)], skin, tint)
	_poly(canvas, [knuckle + Vector2(-4, -1), knuckle + Vector2(-2, 0), knuckle + Vector2(0, 3),
			knuckle + Vector2(4, 2), knuckle + Vector2(2, 4), knuckle + Vector2(-2, 4),
			knuckle + Vector2(-4, 2)], SKIN_SHADE, tint)


static func _leg(canvas: CanvasItem, hip: Vector2, knee: Vector2, ankle: Vector2,
		angle: float, far: bool, tint: Color) -> void:
	var cloth := DENIM.darkened(0.15) if far else DENIM
	var highlight := DENIM if far else DENIM_LIGHT
	_shoe(canvas, ankle.round(), angle, far, tint)
	_segment(canvas, hip, knee, 8.1, 7.0, cloth, DENIM_DARK, tint)
	_segment(canvas, knee, ankle + Vector2(-1, -2).rotated(angle), 6.9, 5.5, cloth, DENIM_DARK, tint)
	_joint(canvas, knee, hip.direction_to(knee), 5.0, cloth, tint)
	var top_edge := (knee - hip).normalized().orthogonal() * 4.3
	if top_edge.y > 0.0:
		top_edge = -top_edge
	_poly(canvas, [hip.lerp(knee, 0.27) + top_edge, knee + top_edge, knee + top_edge * 0.46,
			knee.lerp(hip, 0.36)], highlight, tint)


static func _piping(canvas: CanvasItem, start: Vector2, finish: Vector2, offset: float, color: Color, tint: Color) -> void:
	var axis := start.direction_to(finish)
	var edge := axis.orthogonal() * offset
	if edge.y > 0.0:
		edge = -edge
	var a := (start + axis * 2.0 + edge).round()
	var b := (finish - axis + edge * 0.8).round()
	if a.distance_squared_to(b) > 4.0:
		canvas.draw_line(a, b, color * tint, 1.05)


static func _joint(canvas: CanvasItem, center: Vector2, axis: Vector2, width: float, color: Color, tint: Color) -> void:
	if axis == Vector2.ZERO:
		return
	var side := axis.orthogonal() * width
	var end := axis * width * 0.74
	_poly(canvas, [center - end - side * 0.64, center - end * 0.35 - side,
			center + end * 0.45 - side, center + end - side * 0.63,
			center + end + side * 0.63, center + end * 0.45 + side,
			center - end * 0.35 + side, center - end + side * 0.64], color, tint)


static func _shoe(canvas: CanvasItem, heel: Vector2, angle: float, far: bool, tint: Color) -> void:
	_shoe_poly(canvas, heel, angle, [Vector2(-5, -4), Vector2(3, -5), Vector2(6, -1), Vector2(10, 0),
			Vector2(13, 3), Vector2(13, 6), Vector2(-7, 6), Vector2(-7, 1)], INK, tint)
	_shoe_poly(canvas, heel, angle, [Vector2(-4, -3), Vector2(2, -3), Vector2(5, 1), Vector2(9, 1),
			Vector2(11, 3), Vector2(-5, 3), Vector2(-5, 1)], RED.darkened(0.17) if far else RED, tint)
	_shoe_poly(canvas, heel, angle, [Vector2(-4, -3), Vector2(-2, -3), Vector2(-1, 3), Vector2(-5, 3)], RED_DARK, tint)
	_shoe_poly(canvas, heel, angle, [Vector2(-5, 3), Vector2(11, 3), Vector2(11, 5), Vector2(-5, 5)], CREAM, tint)
	_shoe_poly(canvas, heel, angle, [Vector2(0, -2), Vector2(2, -2), Vector2(5, 1), Vector2(3, 1)], CREAM, tint)
	_shoe_poly(canvas, heel, angle, [Vector2(6, 1), Vector2(9, 1), Vector2(10, 2), Vector2(6, 2)], CREAM, tint)


static func _shoe_poly(canvas: CanvasItem, heel: Vector2, angle: float, design: Array[Vector2], color: Color, tint: Color) -> void:
	var points := PackedVector2Array()
	for point in design:
		points.append((heel + point.rotated(angle)).round())
	canvas.draw_colored_polygon(points, color * tint)


static func _segment(canvas: CanvasItem, start: Vector2, finish: Vector2, a_width: float,
		b_width: float, fill: Color, shade: Color, tint: Color) -> void:
	if start.distance_squared_to(finish) < 4.0:
		return
	var axis := start.direction_to(finish)
	var edge := axis.orthogonal()
	# Beveled seam allowances overlap the adjacent joint while keeping the outline crisp.
	var a := start - axis * 2.0
	var b := finish + axis * 2.0
	_poly(canvas, [a - edge * (a_width - 1.0), start - edge * a_width, finish - edge * b_width,
			b - edge * (b_width - 1.0), b + edge * (b_width - 1.0), finish + edge * b_width,
			start + edge * a_width, a + edge * (a_width - 1.0)], INK, tint)
	_poly(canvas, [a + axis - edge * (a_width - 2.0), b - axis - edge * (b_width - 1.5),
			b - axis + edge * (b_width - 1.5), a + axis + edge * (a_width - 2.0)], fill, tint)
	_poly(canvas, [a + axis + edge * (a_width - 2.0), b - axis + edge * (b_width - 1.5),
			b - axis + edge, start + edge * 1.6], shade, tint)


static func _trail(canvas: CanvasItem, pose: Pose, action: String, step: int, progress: float) -> void:
	if action not in ["punch", "kick"] or progress > 0.50:
		return
	var fade := 1.0 - smoothstep(0.12, 0.50, progress)
	var end := pose.near_fist if step == 1 else pose.far_fist
	if action == "kick":
		end = pose.far_ankle + Vector2(5, -8)
		_sweep(canvas, end + Vector2(-32, 33), end + Vector2(6, 29), end + Vector2(8, -3), fade, true)
	elif step == 2:
		_sweep(canvas, end + Vector2(-15, 33), end + Vector2(11, 24), end + Vector2(7, -5), fade, true)
	else:
		var bend := 12.0 if step == 1 else -8.0
		_sweep(canvas, end + Vector2(-38, bend), end + Vector2(-10, bend * 0.7),
				end + Vector2(7, 0), fade, false)


static func _sweep(canvas: CanvasItem, start: Vector2, bend: Vector2, finish: Vector2, fade: float, strong: bool) -> void:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 9:
		var u := i / 8.0
		var point := start.lerp(bend, u).lerp(bend.lerp(finish, u), u)
		var normal := start.lerp(bend, u).direction_to(bend.lerp(finish, u)).orthogonal()
		var width := sin(u * PI) * (4.3 if strong else 2.6)
		outer.append((point + normal * width).round())
		if i > 0 and i < 8:
			inner.append((point - normal * width).round())
	inner.reverse()
	outer.append_array(inner)
	canvas.draw_colored_polygon(outer, Color("#ffbd6c", fade * 0.49))


static func _poly(canvas: CanvasItem, points: Array[Vector2], color: Color, tint: Color) -> void:
	var pixels := PackedVector2Array()
	for point in points:
		pixels.append(point.round())
	canvas.draw_colored_polygon(pixels, color * tint)
