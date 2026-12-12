extends RefCounted

const START_X := 300.0
const EXIT_X := START_X + 1920.0
const WORLD_RIGHT := 2500.0
const ENEMY_RIGHT := WORLD_RIGHT - 70.0
const VIEW_WIDTH := 1280.0
const ATTACK_LIMIT := 2
const ENTRY_PROTECTION := 0.5
const CART_KIND := 4
const SPEAKER_KIND := 5
const STALL_KIND := 6
const LOADER_KIND := 7
const ELITE_KIND := 8
const SOGO_STOP := 7
const BOX_SPEED := 455.0
const BOX_RANGE := 342.0
const BOX_LANE := 22.0
const BOX_HALF_WIDTH := 19.0
const BOX_WARN := 0.7
const BOX_OFFSET := 48.0
const BOX_INTERVAL := 0.23
const ELITE_ENTRY := 0.7
const ENEMY_LIMIT := 4
const REAR_NOTICE := 1.0
const PULSE_RADII := Vector2(188.0, 90.0)
const STALL_REACH := 120.0
const STALL_LANE := 45.0
const CART_CHARGE_SPEED := 640.0
const CART_CHARGE_TIME := 0.38
const DASH_SPEED := 585.0
const DASH_TIME := 0.27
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
	{"at": 1400.0, "gate": 1490.0, "landmark": "站前廣場", "intro": "暴走行李車", "foes": [
		[Vector2(1760, 600), 114, CART_KIND],
	]},
	{"at": 2040.0, "gate": 2130.0, "landmark": "候車亭", "foes": [
		[Vector2(2390, 570), 96, CART_KIND], [Vector2(2320, 650), 74, 1],
	]},
]

const PLAZA_WAVES := [
	{"at": 760.0, "gate": 860.0, "landmark": "商場騎樓", "intro": "霓虹音箱機", "foes": [
		[Vector2(1090, 602), 140, SPEAKER_KIND, "pulse"],
	]},
	{"at": 1410.0, "gate": 1510.0, "landmark": "電玩街", "foes": [
		[Vector2(1700, 567), 92, 1, "melee"],
		[Vector2(1820, 640), 85, 2, "dash"],
	], "alternates": [
		[Vector2(1880, 599), 86, 2, "heavy"], [Vector2(1880, 599), 76, 1, "dash"],
	]},
	{"at": 2070.0, "gate": 2160.0, "landmark": "行人天橋", "foes": [
		[Vector2(2340, 573), 112, SPEAKER_KIND, "pulse"],
		[Vector2(2340, 635), 85, 2, "heavy"],
	], "alternates": [
		[Vector2(2400, 603), 78, 1, "melee"], [Vector2(2400, 603), 73, 1, "dash"],
	]},
]
const NIGHT_WAVES := [
	{"at": 760.0, "gate": 860.0, "landmark": "夜市招牌", "intro": "暴走攤販車", "foes": [
		[Vector2(1110, 599), 140, STALL_KIND, "stall"],
	]},
	{"at": 1410.0, "gate": 1510.0, "landmark": "燈籠巷", "foes": [
		[Vector2(1740, 634), 99, 2, "heavy"], [Vector2(1810, 568), 82, 1, "melee"],
	], "rear": [
		[Vector2(0, 573), 81, 1, "dash"], [Vector2(0, 641), 87, 2, "melee"],
	]},
	{"at": 2070.0, "gate": 2160.0, "landmark": "市場尾", "foes": [
		[Vector2(2380, 595), 108, STALL_KIND, "stall"],
		[Vector2(2330, 641), 86, 1, "dash"],
	], "alternates": [
		[Vector2(2400, 660), 103, 2, "heavy"], [Vector2(2400, 549), 87, 1, "dash"],
	]},
]

const SOGO_WAVES := [
	{"at": 760.0, "gate": 860.0, "landmark": "入口廣場", "intro": "百貨搬運機", "foes": [
		[Vector2(1100, 600), 119, LOADER_KIND, "loader"],
	]},
	{"at": 1410.0, "gate": 1510.0, "landmark": "百貨騎樓", "foes": [
		[Vector2(1770, 605), 139, ELITE_KIND, "loader"],
	], "alternates": [
		[Vector2(1680, 560), 78, 1, "dash"], [Vector2(1680, 645), 81, 2, "heavy"],
	]},
	{"at": 2070.0, "gate": 2160.0, "landmark": "卸貨區", "foes": [
		[Vector2(2340, 600), 105, LOADER_KIND, "loader"], [Vector2(2410, 643), 76, 2, "melee"],
	], "rear": [
		[Vector2(0, 562), 74, 1, "dash"], [Vector2(0, 642), 77, 2, "melee"],
	]},
]

var projectiles: Array[Dictionary] = []
var waves: Array
var stage: int
var rear_notice := 0.0
var rear_pending := false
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


func _init(stop: int = 0, roll: int = 0) -> void:
	stage = stop
	var layout := WAVES
	match stop:
		1: layout = PLAZA_WAVES
		4: layout = NIGHT_WAVES
		SOGO_STOP: layout = SOGO_WAVES
	waves = layout.duplicate(true)
	for i in waves.size():
		var wave: Dictionary = waves[i]
		var pick := (roll >> i) & 1
		if wave.has("alternates"):
			wave.foes.append(wave.alternates[pick])
		if wave.has("rear"):
			wave.rear = wave.rear[pick]


static func is_street(stop: int) -> bool:
	return stop in [0, 1, 4, SOGO_STOP]


static func camera_target(hero_x: float) -> float:
	return clampf((hero_x - 490.0) * 0.70, 0.0, WORLD_RIGHT - VIEW_WIDTH)


static func charge_distance(x: float, facing: int, kind: int = CART_KIND) -> float:
	var available := ENEMY_RIGHT - x if facing == 1 else x - START_X
	var distance := CART_CHARGE_TIME * CART_CHARGE_SPEED if kind == CART_KIND else DASH_TIME * DASH_SPEED
	return minf(available, distance)


func forward_limit() -> float:
	return waves[cleared].gate if cleared < waves.size() else EXIT_X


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
	if active or cleared == waves.size() or hero_x < float(waves[cleared].at):
		return false
	active = true
	rear_pending = waves[cleared].has("rear")
	rear_notice = REAR_NOTICE if rear_pending else 0.0
	_record("encounter")
	return true


func clear_wave() -> void:
	projectiles.clear()
	active = false
	cleared += 1
	flash = 0.42
	_record("clear")


func restart() -> void:
	_record("retry")
	projectiles.clear()
	cleared = 0
	active = false
	rear_notice = 0.0
	rear_pending = false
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
		print("[station] %s stage=%d attempt=%d wave=%d elapsed=%.3f effective=%.3f idle=%.3f backtrack=%.3f" % [
			event, stage, attempt, cleared + (1 if active else 0), elapsed, effective, idle, backtrack,
		])
