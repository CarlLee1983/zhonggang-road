extends RefCounted

const START_X := 300.0
const EXIT_X := START_X + 1920.0
const WORLD_RIGHT := 2500.0
const ENEMY_RIGHT := WORLD_RIGHT - 70.0
const VIEW_WIDTH := 1280.0
const ATTACK_LIMIT := 2
const ENTRY_PROTECTION := 0.5
const CART_KIND := 4
const CART_CHARGE_SPEED := 640.0
const CART_CHARGE_TIME := 0.38
const CART_HALF_WIDTH := 32.0
const CART_LANE := 25.0
const CART_WARN := 0.6
const MELEE_REACH := 108.0
const MELEE_LANE := 33.0
const MELEE_WARN := 0.4

# A wave owns one landmark, its forward boundary, and its front arrivals.
const WAVES := [
	{"at": 760.0, "gate": 850.0, "landmark": "舊站", "foes": [
		[Vector2(1080, 580), 58, 1], [Vector2(1170, 640), 68, 2],
	]},
	{"at": 1400.0, "gate": 1490.0, "landmark": "站前廣場", "foes": [
		[Vector2(1760, 600), 114, CART_KIND],
	]},
	{"at": 2040.0, "gate": 2130.0, "landmark": "候車亭", "foes": [
		[Vector2(2390, 570), 96, CART_KIND], [Vector2(2320, 650), 74, 1],
	]},
]

var cleared := 0
var active := false
var flash := 0.0
var attempt := 1
var assisted := false
var elapsed := 0.0
var effective := 0.0
var idle := 0.0
var backtrack := 0.0
var _frontier := START_X
var _opened := false


static func camera_target(hero_x: float) -> float:
	return clampf((hero_x - 490.0) * 0.70, 0.0, WORLD_RIGHT - VIEW_WIDTH)


static func charge_distance(x: float, facing: int) -> float:
	var available := ENEMY_RIGHT - x if facing == 1 else x - START_X
	return minf(available, CART_CHARGE_TIME * CART_CHARGE_SPEED)


func forward_limit() -> float:
	return WAVES[cleared].gate if cleared < WAVES.size() else EXIT_X


func tick(dt: float, before_x: float, after_x: float) -> void:
	if not _opened:
		_opened = true
		_record("open")
	flash = maxf(0, flash - dt)
	elapsed += dt
	# Combat time includes waiting for a tell. Between fights, only new progress
	# is counted in the route benchmark; returning to the frontier is exploration.
	if active:
		effective += dt
	elif is_equal_approx(before_x, after_x):
		idle += dt
	elif after_x <= _frontier:
		backtrack += dt
	else:
		var progress_fraction := clampf((after_x - _frontier) / (after_x - before_x), 0, 1)
		effective += dt * progress_fraction
		backtrack += dt * (1.0 - progress_fraction)
	_frontier = maxf(_frontier, after_x)


func arrive(hero_x: float) -> bool:
	if active or cleared == WAVES.size() or hero_x < float(WAVES[cleared].at):
		return false
	active = true
	_record("encounter")
	return true


func clear_wave() -> void:
	active = false
	cleared += 1
	flash = 0.42
	_record("clear")


func restart() -> void:
	_record("retry")
	cleared = 0
	active = false
	flash = 0.0
	attempt += 1
	elapsed = 0.0
	effective = 0.0
	idle = 0.0
	backtrack = 0.0
	_frontier = START_X
	_opened = false


func finish(event: String) -> void:
	_record(event)


func _record(event: String) -> void:
	if OS.is_debug_build():
		print("[station] %s attempt=%d wave=%d elapsed=%.3f effective=%.3f idle=%.3f backtrack=%.3f" % [
			event, attempt, cleared + (1 if active else 0), elapsed, effective, idle, backtrack,
		])
