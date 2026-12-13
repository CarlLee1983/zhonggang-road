extends RefCounted

const START_X := 300.0
const EXIT_X := START_X + 1920.0
const LONG_EXIT_X := START_X + 2880.0
const LONG_WORLD_RIGHT := 3460.0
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
const PATROL_KIND := 9
const TOW_KIND := 10
const GURNEY_KIND := 11
const COURIER_KIND := 12
const BROADCAST_KIND := 13
const CONTAINER_KIND := 14
const PEARL_KIND := 15
const BOOST_RADIUS := 245.0
const BOOST_TIME := 3.4
const BROADCAST_RADII := Vector2(145.0, 68.0)
const QUAKE_REACH := 258.0
const QUAKE_LANE := 64.0
const QUAKE_HALF_WIDTH := 24.0
const TOW_TURN_SPEED := 144.0
const SOGO_STOP := 7
const MUSEUM_PLAZA_STOP := 28
const OUTLET_STOP := 29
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

const MUSEUM_PLAZA_WAVES := [
	{"at": 760.0, "gate": 860.0, "landmark": "博館廣場", "intro": "繃帶木乃伊", "foes": [
		[Vector2(1090, 600), 48, 1, "mummy"],
	]},
	{"at": 1410.0, "gate": 1510.0, "landmark": "廣場步道", "foes": [
		[Vector2(1740, 565), 49, 1, "mummy"],
	], "alternates": [
		[Vector2(1800, 638), 47, 1, "melee"], [Vector2(1800, 638), 42, 1, "dash"],
	]},
	{"at": 2070.0, "gate": 2160.0, "landmark": "科博館入口", "foes": [
		[Vector2(2340, 565), 51, 1, "mummy"], [Vector2(2330, 640), 49, 1, "mummy"],
	], "alternates": [
		[Vector2(2400, 597), 44, 1, "melee"], [Vector2(2400, 597), 46, 2, "melee"],
	]},
]

# Each later street opens with a solo introduction. Subsequent groups list
# fixed foes followed by two possible additions and, where flagged, a rear arrival.
const LOCAL_UNITS := {
	"patrol": [106, PATROL_KIND, "patrol"], "tow": [99, TOW_KIND, "tow"],
	"gurney": [94, GURNEY_KIND, "gurney"], "courier": [88, COURIER_KIND, "courier"],
	"broadcast": [96, BROADCAST_KIND, "broadcast"], "container": [136, CONTAINER_KIND, "container"],
	"pearl": [86, PEARL_KIND, "pearl"],
	"melee": [64, 1, "melee"], "dash": [68, 1, "dash"], "heavy": [86, 2, "heavy"],
	"shopper": [74, 2, "shopper"], "skater": [62, 1, "skater"],
	"loader": [85, LOADER_KIND, "loader"], "speaker": [104, SPEAKER_KIND, "pulse"],
	"stall": [101, STALL_KIND, "stall"], "cart": [100, CART_KIND, "melee"],
}
const LONG_LAYOUTS := {
	10: {"intro": "保全巡邏機", "local": "patrol", "landmarks": ["玻璃入口", "百貨廣場", "配送側門", "候車灣"],
		"groups": [
			[["heavy", "melee"], ["dash", "loader"]],
			[["patrol", "loader"], ["melee", "dash"], true],
			[["patrol", "skater", "melee"], ["heavy", "loader"]],
		]},
	13: {"intro": "客運拖車機", "local": "tow", "landmarks": ["客運大廳", "候車棚", "聯排月台", "調度區"],
		"groups": [
			[["dash", "patrol"], ["melee", "heavy"], true],
			[["tow", "melee"], ["dash", "loader"]],
			[["tow", "patrol", "heavy"], ["melee", "dash"]],
		]},
	16: {"intro": "失控運送床", "local": "gurney", "landmarks": ["急診入口", "掛號廳", "接駁廊道", "救護車灣"],
		"groups": [
			[["gurney", "melee"], ["dash", "heavy"]],
			[["heavy", "loader"], ["patrol", "dash"], true],
			[["gurney", "tow", "melee"], ["heavy", "loader"]],
		]},
	19: {"intro": "暴走外送機", "local": "courier", "landmarks": ["夜間食街", "餐館街", "窄巷", "取餐處", "商圈出口"],
		"groups": [
			[["courier", "pearl"], ["dash", "melee"], true],
			[["patrol", "gurney", "melee"], ["loader", "dash"]],
			[["courier", "loader", "heavy"], ["patrol", "dash"], true],
			[["courier", "tow", "melee"], ["stall", "heavy"]],
		]},
	22: {"intro": "校園廣播機", "local": "broadcast", "landmarks": ["校門", "校園步道", "紅磚教室", "廣播廣場", "山路口"],
		"groups": [
			[["broadcast", "dash"], ["heavy", "melee"]],
			[["courier", "patrol", "melee"], ["dash", "loader"], true],
			[["broadcast", "gurney", "heavy"], ["dash", "melee"]],
			[["broadcast", "speaker", "patrol"], ["tow", "courier"]],
		]},
	25: {"intro": "重型貨櫃機", "local": "container", "landmarks": ["通行閘", "等候道", "貨櫃區", "貨檢區", "港區出口"],
		"groups": [
			[["cart", "patrol"], ["stall", "speaker"], true],
			[["container", "loader", "gurney"], ["patrol", "courier"]],
			[["broadcast", "courier", "tow"], ["dash", "heavy"], true],
			[["container", "broadcast", "cart"], ["stall", "tow"]],
		]},
	OUTLET_STOP: {"intro": "提袋購物客", "local": "shopper", "landmarks": ["商場入口", "露天步道", "購物廣場", "港景迴廊", "臨港出口"],
		"groups": [
			[["skater", "shopper"], ["melee", "skater"]],
			[["shopper", "patrol", "skater"], ["melee", "loader"], true],
			[["skater", "skater", "shopper"], ["dash", "shopper"]],
			[["shopper", "skater", "loader"], ["skater", "patrol"]],
		]},
}

var exit_x := EXIT_X
var world_right := WORLD_RIGHT
var enemy_left := START_X
var enemy_right := ENEMY_RIGHT
var attack_limit := ATTACK_LIMIT
var enemy_limit := ENEMY_LIMIT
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
	if LONG_LAYOUTS.has(stop):
		exit_x = LONG_EXIT_X
		world_right = LONG_WORLD_RIGHT
		enemy_left = 70.0
		enemy_right = world_right - 70.0
		attack_limit = 3 if stop <= 16 else 4
		enemy_limit = attack_limit + 2
		waves = _long_waves(LONG_LAYOUTS[stop], roll)
		return
	var layout := WAVES
	match stop:
		1: layout = PLAZA_WAVES
		4: layout = NIGHT_WAVES
		SOGO_STOP: layout = SOGO_WAVES
		MUSEUM_PLAZA_STOP: layout = MUSEUM_PLAZA_WAVES
	waves = layout.duplicate(true)
	for i in waves.size():
		var wave: Dictionary = waves[i]
		var pick: int = (roll >> i) & 1
		if wave.has("alternates"):
			wave.foes.append(wave.alternates[pick])
		if wave.has("rear"):
			wave.rear = wave.rear[pick]


static func is_street(stop: int) -> bool:
	return stop in [0, 1, 4, SOGO_STOP, MUSEUM_PLAZA_STOP] or LONG_LAYOUTS.has(stop)


func _long_waves(layout: Dictionary, roll: int) -> Array:
	var anchors := [760.0, 1460.0, 2120.0, 2800.0] if attack_limit == 3 else [760.0, 1340.0, 1920.0, 2500.0, 3070.0]
	var result := [{"at": anchors[0], "gate": anchors[0] + 32.0, "landmark": layout.landmarks[0],
		"intro": layout.intro, "foes": [_spawn(layout.local, anchors[0] + 290.0, 600.0)]}]
	var lanes := [598.0, 552.0, 648.0, 620.0]
	for i in layout.groups.size():
		var group: Array = layout.groups[i]
		var at: float = anchors[i + 1]
		var codes: Array = group[0].duplicate()
		var pick: int = (roll >> i) & 1
		codes.append(group[1][pick])
		var wave := {"at": at, "gate": at + 32.0, "landmark": layout.landmarks[i + 1], "foes": []}
		for j in codes.size():
			var x := at + 192.0 + j * 44.0
			var elite: bool = i == layout.groups.size() - 1 and j == 0 and LOCAL_UNITS[codes[j]][1] >= CART_KIND
			wave.foes.append(_spawn(codes[j], x, lanes[j], elite))
		if group.size() == 3:
			wave.rear = _spawn("melee" if pick == 0 else "dash", 0.0, 568.0 if pick == 0 else 638.0)
		result.append(wave)
	return result


func _spawn(code: String, x: float, y: float, elite := false) -> Array:
	var unit: Array = LOCAL_UNITS[code]
	return [Vector2(x, y), unit[0] + (25 if elite else 0) + (12 if stage >= 19 else 5), unit[1], unit[2], elite]


static func camera_target(hero_x: float, right: float = WORLD_RIGHT) -> float:
	var follow := 0.807 if right == LONG_WORLD_RIGHT else 0.70
	return clampf((hero_x - 490.0) * follow, 0.0, right - VIEW_WIDTH)


static func charge_distance(x: float, facing: int, kind: int = CART_KIND, right: float = ENEMY_RIGHT, left: float = START_X, travel: float = -1.0) -> float:
	var available := right - x if facing == 1 else x - left
	var distance := CART_CHARGE_TIME * CART_CHARGE_SPEED if kind == CART_KIND else DASH_TIME * DASH_SPEED
	return minf(available, distance if travel < 0.0 else travel)

func forward_limit() -> float:
	return waves[cleared].gate if cleared < waves.size() else exit_x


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
