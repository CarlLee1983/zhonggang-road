extends RefCounted

const FEEDBACK := 0.35
const WARNING_TIME := 0.8
const ROWS := [244, 350, 457]
const PITCH := 86.0
const WIDTH := 608.0
const PRIZE_SCORES := [50, 100, 180, 300]

var remaining: int
var time_left: float
var last_kind: int
var last_age: float
var done: bool
var score: int
var practice: bool
var aim: Vector2
var targets: Array[Dictionary] = []
var warning: int
var base_score: int
var combo_score: int
var streak: int
var last_bonus: int
var last_pos: Vector2
var speaker: int

var _stage: int
var _elapsed: float
var _held := 0.0
var _direction := Vector2.ZERO
var _special_row: int
var _specials: Array


func _init() -> void:
	reset()


func reset(is_practice := false) -> void:
	practice = is_practice
	remaining = 3 if practice else 10
	done = false
	score = 0
	base_score = 0
	combo_score = 0
	streak = 0
	last_bonus = 0
	last_age = 100.0
	speaker = 0
	last_kind = -1
	aim = Vector2(642, 350)
	last_pos = aim
	var middle := [1, 1, 2, 2]
	middle.shuffle()
	_specials = middle + [3, 3, 3]
	_begin_shot()


func _begin_shot() -> void:
	_stage = 0 if practice or remaining >= 8 else (1 if remaining >= 4 else 2)
	time_left = 0.0 if practice else [8.0, 6.0, 5.0][_stage]
	_elapsed = 0.0
	_held = 0.0
	_special_row = -1 if _stage == 0 else randi_range(0, 1)
	_place_targets()


func step(dt: float, direction: Vector2, fire: bool) -> void:
	var cooling := last_age < FEEDBACK
	last_age += dt
	if done:
		return
	if cooling:
		if last_age < FEEDBACK:
			return
		_begin_shot()
		dt = last_age - FEEDBACK
		fire = false
	_elapsed += dt
	_move_aim(dt, direction)
	_place_targets()
	if not practice:
		time_left = maxf(0.0, time_left - dt)
	var expired := not practice and time_left < 0.000001
	if fire or expired:
		_resolve(not expired)


func _resolve(fired: bool) -> void:
	last_kind = -1
	last_pos = aim
	last_bonus = 0
	last_age = 0.0
	speaker = randi_range(0, 1)
	warning = 0
	remaining -= 1
	done = remaining == 0
	if fired:
		for target in targets:
			if aim.distance_to(target.pos) <= 32.0:
				last_kind = target.kind
				last_pos = target.pos
				break
	if practice:
		return
	if last_kind == -1:
		streak = 0
		return
	streak += 1
	base_score += [10, 20, 30, 50][last_kind]
	if streak >= 8:
		last_bonus = 20
	elif streak >= 5:
		last_bonus = 10
	elif streak >= 3:
		last_bonus = 5
	combo_score += last_bonus
	score = base_score + combo_score + (100 if streak == 10 else 0)


func _aim_distance(seconds: float) -> float:
	# Preserve the first 100 ms for fine adjustments, then reach 680 px/s at 240 ms.
	var tap := minf(seconds, 0.1)
	var ramp := clampf(seconds - 0.1, 0.0, 0.14)
	return tap * (100.0 + 800.0 * tap) + ramp * (260.0 + 1500.0 * ramp) + 680.0 * maxf(seconds - 0.24, 0.0)


func _move_aim(dt: float, direction: Vector2) -> void:
	if direction != _direction or direction == Vector2.ZERO:
		_direction = direction
		_held = 0.0
	aim += direction.normalized() * (_aim_distance(_held + dt) - _aim_distance(_held))
	aim = aim.clamp(Vector2(298, 193), Vector2(986, 512))
	_held += dt


func _place_targets() -> void:
	targets.clear()
	warning = 0
	for row in 3:
		var sign_x := -1 if row == 1 else 1
		var edge := 338.0 if sign_x == 1 else 946.0
		var speed: float = [110, 135, 85][row] * [1.0, 1.4, 1.8][_stage]
		var offset := speed * _elapsed + remaining * 47 + row * 63
		# Slot zero replaces one regular target on the faster conveyor.
		if row == _special_row:
			offset = speed * 1.5 * (_elapsed - WARNING_TIME)
			if offset < 0:
				warning = -sign_x
		for slot in range(ceili(-offset / PITCH), floori((WIDTH - offset) / PITCH) + 1):
			var distance := offset + slot * PITCH
			var special := row == _special_row and slot == 0
			targets.append({
				"pos": Vector2(edge + sign_x * distance, ROWS[row]),
				"kind": _specials[7 - remaining] if special else 0,
				"color": posmod(slot + row * 2, 6),
			})


static func tier(points: int) -> int:
	return PRIZE_SCORES.bsearch(points, false)
