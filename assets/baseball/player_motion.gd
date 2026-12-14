extends RefCounted

const Model := preload("res://assets/baseball/player_model.gd")


# Local coordinates in the orthographic bake. +X is downfield, +Z toward camera.
static func pose(player: Node3D, role: int, t: float) -> void:
	var profile: Dictionary = Model.ROSTER[role]
	if profile.get("pitcher", false):
		if t >= 1.0:
			_run_pitcher(player, t)
		else:
			_pitch(player, t, profile.windup)
	else:
		_bat(player, t, profile.get("slant", false), profile.stance)


# In each eight-frame loop the planted foot travels back 16 px per frame.
const RUN_STEP := [
	Vector2(24, 9), Vector2(8, 9), Vector2(-8, 9), Vector2(-24, 9),
	Vector2(-38, 20), Vector2(-30, 38), Vector2(3, 34), Vector2(27, 19),
]


static func _run_foot(frame: int, side: int) -> Vector3:
	var foot: Vector2 = RUN_STEP[(frame + (4 if side < 0 else 0)) % 8]
	return Vector3(foot.x, foot.y, -side * 9)


static func _run_pitcher(p: Node3D, t: float) -> void:
	var frame := roundi(t * 32) % 8
	var pump := cos(TAU * frame / 8.0)
	var waist := Vector3(0, 59 + 5 * pump * pump, 0)
	_body(p, waist, 22, 30 - 13 * pump, _run_foot(frame, 1), _run_foot(frame, -1))
	var glove := Vector3(24 - 24 * pump, 88 - 15 * pump, -12)
	var hand := Vector3(17 + 26 * pump, 86 + 17 * pump, 23)
	_arms(p, glove, hand)
	p.get_node("HandL").basis = Basis(Vector3.UP, deg_to_rad(-65))
	p.get_node("HandR").basis = Basis(Vector3.UP, deg_to_rad(-40))
	# The ball stays inside the mitt on entry, so the same frames work after release.
	p.get_node("Ball").position = glove
	p.get_node("Ball").visible = false


static func _pitch(p: Node3D, t: float, windup: float) -> void:
	var lift := smoothstep(0.0, 0.15, t)
	var stride := smoothstep(0.15, 0.33, t)
	var throw_arm := smoothstep(0.25, 0.375, t)
	var follow := smoothstep(0.375, 0.56, t)
	var recover := smoothstep(0.62, 1.02, t)
	var waist := Vector3(-7, 65, 0).lerp(Vector3(-15, 71, 0), lift)
	waist = waist.lerp(Vector3(10, 59, 0), stride).lerp(Vector3(26, 60, 0), follow)
	waist = waist.lerp(Vector3(6, 66, 0), recover)
	var left := Vector3(17, 9, -9).lerp(Vector3(4 - windup, 51 + windup, -13), lift)
	left = left.lerp(Vector3(44, 9, -9), stride).lerp(Vector3(29, 9, -9), recover)
	var right := Vector3(-22, 9, 10).lerp(Vector3(-26, 42, 17), follow)
	right = right.lerp(Vector3(-18, 9, 10), recover)
	var lean := lerpf(-9 * lift + 40 * throw_arm + 24 * follow, 6, recover)
	var turn := lerpf(42 + 26 * lift - 61 * throw_arm - 19 * follow, 35, recover)
	_body(p, waist, lean, turn, left, right)
	var reach := smoothstep(0.11, 0.245, t)
	var glove := Vector3(14, 107, 18).lerp(Vector3(51, 103 - windup, 0), reach)
	glove = glove.lerp(Vector3(22, 71, -15), throw_arm).lerp(Vector3(33, 67, -12), recover)
	var hand := Vector3(10, 112, 29).lerp(Vector3(-50, 127 + 1.6 * windup, 19), reach)
	hand = hand.lerp(Vector3(58, 118, 20), throw_arm)
	hand.y += 25 * sin(PI * throw_arm)
	hand = hand.lerp(Vector3(40, 49, 22), follow).lerp(Vector3(1, 64, 27), recover)
	_arms(p, glove, hand)
	p.get_node("HandL").basis = Basis(Vector3.UP, deg_to_rad(-65))
	p.get_node("HandR").basis = Basis(Vector3.UP, deg_to_rad(-40))
	p.get_node("Ball").position = hand + Vector3(7 * throw_arm, 7 - 5 * throw_arm, 6)
	p.get_node("Ball").visible = t < 0.375


static func _bat(p: Node3D, t: float, slant: bool, stance: float) -> void:
	var plant := smoothstep(7.0 / 32, 0.34, t)
	var exit_run := smoothstep(0.88, 1.0, t)
	var running := 1.0 - plant + exit_run
	var frame := (roundi(t * 32) + (4 if slant else 0)) % 8
	var step := cos(TAU * frame / 8.0)
	var load_up := smoothstep(0.29, 0.49, t)
	var drive := smoothstep(0.49, 0.65, t)
	var finish := smoothstep(0.65, 0.83, t)
	var waist := Vector3(-13 * load_up + 25 * drive - 6 * finish, 60 - 6 * load_up + 2 * drive - 2 * finish, 0)
	waist = waist.lerp(Vector3(0, 59 + 5 * step * step, 0), running)
	var feet: Array[Vector3] = []
	for side: int in [1, -1]:
		var ankle := Vector3(side * (33 if slant else 31), 9, -side * 11)
		if side == 1:
			ankle += Vector3(-11, 14 + stance * 0.35, 0) * (load_up - drive)
		feet.append(ankle.lerp(_run_foot(frame, side), running))
	var lean := lerpf(5 - 14 * load_up + 28 * drive + 7 * finish, 22, running)
	var turn := lerpf(45 + 35 * load_up - 65 * drive - 46 * finish, 29 + 12 * step, running)
	_body(p, waist, lean, turn, feet[0], feet[1])

	# The barrel trails the wrists, crosses the camera plane at contact, then wraps around.
	var sweep := smoothstep(0.51, 0.79, t)
	var angle := lerpf(PI * (1 - 2 * sweep), 2.95, 1 - plant)
	angle = lerpf(angle, -0.22, exit_run)
	var elevation := lerpf(50 + stance, 9, smoothstep(0.48, 0.61, t))
	elevation = lerpf(elevation, 15 if slant else 0, drive)
	elevation = lerpf(elevation, 25, finish)
	elevation = lerpf(elevation, 31 + step * 8, running)
	elevation = lerpf(elevation, -38 + 7 * step, exit_run)
	var axis := Basis(Vector3.UP, -angle) * Basis(Vector3.BACK, deg_to_rad(elevation)) * Vector3.RIGHT
	var grip := Vector3(9, 101, 31).lerp(Vector3(-23 - 0.4 * stance, 110 - 0.4 * stance, 32), load_up)
	var contact_axis := Vector3.RIGHT.rotated(Vector3.BACK, deg_to_rad(15 if slant else 0))
	grip = grip.lerp(Vector3(130, 90, 17) - contact_axis * 76, drive)
	grip = grip.lerp(Vector3(41, 96, -33), smoothstep(0.65, 0.78, t))
	grip = grip.lerp(Vector3(24, 85 + 7 * step, 27), running)
	grip += Vector3(11, -6, 0) * sin(PI * exit_run)
	p.get_node("Bat").transform = Transform3D(Basis(Quaternion(Vector3.UP, axis)), grip - axis * 12)
	_arms(p, grip - axis * 6, grip + axis * 6)


static func _body(p: Node3D, waist: Vector3, lean: float, turn: float, left: Vector3, right: Vector3) -> void:
	var chest := Basis(Vector3.FORWARD, deg_to_rad(lean)) * Basis(Vector3.UP, deg_to_rad(-turn))
	var hips := Basis(Vector3.UP, deg_to_rad(-turn * 0.7))
	p.get_node("Pelvis").transform = Transform3D(hips, waist)
	p.get_node("Torso").transform = Transform3D(chest, waist)
	var gaze := Basis(Vector3.FORWARD, deg_to_rad(lean * 0.33)) * Basis(Vector3.UP, deg_to_rad(-41))
	p.get_node("Head").transform = Transform3D(gaze, waist + chest.y * 44)
	for side: int in [-1, 1]:
		var suffix := "L" if side < 0 else "R"
		var ankle := left if side < 0 else right
		var foot := Basis(Vector3.FORWARD, deg_to_rad(minf(42, ankle.y - 9))) * hips
		p.get_node("Shoe" + suffix).transform = Transform3D(foot, ankle)
		_chain(p.get_node("Thigh" + suffix), p.get_node("Shin" + suffix),
			waist + hips.z * side * 10, ankle, Vector3(1, 0, side * 0.46), 32)


static func _arms(p: Node3D, left: Vector3, right: Vector3) -> void:
	var torso: Node3D = p.get_node("Torso")
	for side: int in [-1, 1]:
		var suffix := "L" if side < 0 else "R"
		var hand := left if side < 0 else right
		p.get_node("Hand" + suffix).position = hand
		_chain(p.get_node("Arm" + suffix), p.get_node("Forearm" + suffix),
			torso.transform * Vector3(0, 38, side * 16), hand, Vector3(-0.55, -1, side), 25)


# Solve two equal segments in the bend plane, keeping hands and shoes on their marks.
static func _chain(upper: Node3D, lower: Node3D, start: Vector3, end: Vector3, bend: Vector3, length: float) -> void:
	var delta := end - start
	var offset := sqrt(maxf(0, length * length - delta.length_squared() * 0.25))
	var joint := (start + end) * 0.5 + bend.slide(delta.normalized()).normalized() * offset
	_segment(upper, start, joint)
	_segment(lower, joint, end)


static func _segment(part: Node3D, start: Vector3, end: Vector3) -> void:
	var delta := end - start
	var axes := Basis(Quaternion(Vector3.DOWN, delta.normalized()))
	axes.y *= delta.length()
	part.transform = Transform3D(axes, start)
