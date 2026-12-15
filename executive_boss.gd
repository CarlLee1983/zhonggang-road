extends RefCounted
## The tell, moving hitboxes, and pixel effects share world-space geometry.

# Include walkable edge pixels in Rect2's exclusive maximum edges.
const FLOOR := Rect2(70, 530, 1210.01, 140.01)
const ATTACKS := {
	"shoe": {"warn": 0.45, "active": 0.20, "recover": 0.72, "pose": "kick"},
	"briefcase": {"warn": 0.90, "active": 1.00, "recover": 1.45, "pose": "punch"},
	"cards": {"warn": 0.70, "active": 0.96, "recover": 0.95, "pose": "punch"},
	"banknotes": {"warn": 1.40, "active": 1.42, "recover": 2.20, "pose": "punch"},
}
const BURSTS := [0.0, 1.08]
const CASE_SWING := 0.23
const CASE_SLAM := 0.80
const BURST_WINDOW := 0.18
const CARD_SPEED := 785.0
const CARD_SPACING := 0.16
const COOLDOWN := 15.0
const SON_HP := 180
const CALL_TIME := 1.6
const ENRAGE_TIME := 0.95
const FEEDBACK_TIME := 0.28
const DODGE_FEEDBACK_TIME := 0.38
const EPSILON := 0.00001

var move := ""
var phase := "approach"
var time := 0.0
var direction := -1
var origin := Vector2.ZERO
var zone := Rect2()
var safe_lane := Rect2()
var father := false
var enraged := false
var result := ""
var result_time := 0.0
var result_pos := Vector2.ZERO

var _zones: Array[Rect2] = []
var _spent: Array[bool] = [false, false]
var _cooldown := 0.0
var _damage_dealt := 0


func interrupt(boss) -> void:
	boss.pose = "idle"
	phase = "approach"
	move = ""
	time = 0.0
	result = ""
	result_time = 0.0
	zone = Rect2()
	safe_lane = Rect2()
	_zones.clear()
	_spent.fill(false)
	_damage_dealt = 0


func take_hit(boss, damage: int, full_damage: bool) -> void:
	if phase == "call":
		return
	if not full_damage and phase != "recover":
		damage = maxi(1, roundi(damage * 0.25))
	boss.hp = maxi(0, boss.hp - damage)
	if not father and boss.hp <= boss.max_hp - SON_HP:
		boss.hp = boss.max_hp - SON_HP
		interrupt(boss)
		phase = "call"
		boss.pose = "call"


func duration() -> float:
	if phase == "call":
		return CALL_TIME
	if phase == "enrage":
		return ENRAGE_TIME
	if phase in ["warn", "active", "recover"]:
		return ATTACKS[move][phase]
	return 0.0


func danger_zones() -> Array[Rect2]:
	return _zones


func card_front(index: int) -> Rect2:
	var age := time - CARD_SPACING * index
	if age < 0.0:
		return Rect2()
	var x := origin.x + direction * (22.0 + age * CARD_SPEED)
	var lane := _zones[index]
	return lane.intersection(Rect2(x - (42.0 if direction > 0 else 0.0), lane.position.y, 42.0, lane.size.y))


func step(boss, hero, dt: float) -> int:
	time += dt
	result_time = maxf(0.0, result_time - dt)
	_cooldown = maxf(0.0, _cooldown - dt)
	match phase:
		"warn":
			if time + EPSILON < duration():
				return 0
			time = maxf(0.0, time - duration())
			phase = "active"
			boss.pose = ATTACKS[move].pose
			return _strike(boss, hero)
		"active":
			if time + EPSILON < duration():
				return _strike(boss, hero)
			if not _spent.has(true):
				_feedback("dodge", hero.pos)
			boss.pose = "recover"
			phase = "recover"
			time = 0.0
			return 0
		"recover", "enrage", "call":
			if time + EPSILON < duration():
				return 0
			if phase == "call":
				father = true
			phase = "approach"
			time = 0.0

	if not enraged and boss.hp * 2 <= boss.max_hp:
		enraged = true
		phase = "enrage"
		time = 0.0
		boss.pose = "enrage"
		return 0

	var offset: Vector2 = hero.pos - boss.pos
	if absf(offset.x) > 4.0:
		boss.facing = 1 if offset.x > 0.0 else -1
	var chosen := _choose(offset)
	if not chosen.is_empty():
		_begin(chosen, boss, hero)
		return 0
	var target := Vector2(hero.pos.x - boss.facing * 72.0, hero.pos.y)
	boss.pos = boss.pos.move_toward(target, (215.0 if enraged else 174.0) * dt).clamp(FLOOR.position, Vector2(1280.0, 670.0))
	boss.pose = "walk"
	return 0


func _choose(offset: Vector2) -> String:
	var distance := absf(offset.x)
	var lane := absf(offset.y)
	if not father:
		return "shoe" if distance <= 108.0 and lane <= 28.0 else ""
	if enraged and _cooldown <= EPSILON and move != "banknotes":
		return "banknotes"
	if distance <= 206.0 and lane <= 42.0 and move != "briefcase":
		return "briefcase"
	if distance <= 455.0 and lane <= 30.0 and move != "cards":
		return "cards"
	return ""


func _begin(chosen: String, boss, hero) -> void:
	move = chosen
	phase = "warn"
	time = 0.0
	boss.pose = "warn"
	origin = boss.pos
	direction = boss.facing
	safe_lane = Rect2()
	_zones.clear()
	_spent.fill(false)
	_damage_dealt = 0
	match move:
		"shoe":
			_zones.append(_forward(128.0, 29.0, origin.y, 12.0))
		"briefcase":
			_zones.append(_forward(218.0, 34.0, origin.y, 10.0))
			_zones.append(_forward(244.0, 49.0, origin.y, 0.0))
		"cards":
			# The central card takes the aimed lane. The flanking throws share its
			# locked direction and leave visible gaps between the three routes.
			for y: float in [hero.pos.y, hero.pos.y - 39.0, hero.pos.y + 39.0]:
				_zones.append(_forward(478.0, 9.0, y, 0.0))
		"banknotes":
			_cooldown = COOLDOWN
			var edge := 637.0 if hero.pos.y < 600.0 else 563.0
			var safe_top := edge if edge > 600.0 else FLOOR.position.y
			var safe_bottom := FLOOR.end.y if edge > 600.0 else edge
			safe_lane = Rect2(FLOOR.position.x, safe_top, FLOOR.size.x, safe_bottom - safe_top)
			var danger_top := FLOOR.position.y if edge > 600.0 else edge
			var danger_bottom := edge if edge > 600.0 else FLOOR.end.y
			_zones.append(Rect2(FLOOR.position.x, danger_top, FLOOR.size.x, danger_bottom - danger_top))
	zone = _zones[0]
	for mark: Rect2 in _zones:
		if mark.has_area():
			zone = zone.merge(mark)


func _forward(reach: float, half_width: float, lane: float, behind: float) -> Rect2:
	var left := origin.x - (reach if direction < 0 else behind)
	return FLOOR.intersection(Rect2(left, lane - half_width, reach + behind, half_width * 2.0))


func _strike(boss, hero) -> int:
	match move:
		"shoe":
			return _hit(hero, _zones[0], 0, 13, 28.0)
		"briefcase":
			var travel := 80.0 * smoothstep(0.0, 0.21, time)
			boss.pos.x = clampf(origin.x + direction * travel, FLOOR.position.x, 1280.0)
			if time < CASE_SWING:
				return _hit(hero, _zones[0], 0, 12, 36.0)
			if time >= CASE_SLAM:
				return _hit(hero, _zones[1], 1, 19, 50.0)
		"cards":
			for index in _zones.size():
				var damage := _hit(hero, card_front(index), 0, 15, 30.0)
				if damage > 0:
					return damage
		"banknotes":
			for index in BURSTS.size():
				var age: float = time - BURSTS[index]
				if age + EPSILON >= 0.0 and age + EPSILON < BURST_WINDOW:
					return _hit(hero, _zones[0], index, 23, INF)
	return 0


func _hit(hero, area: Rect2, index: int, damage: int, clearance: float) -> int:
	if _spent[index] or hero.height >= clearance or not area.has_point(hero.pos):
		return 0
	if move == "banknotes":
		damage = mini(damage, floori(hero.max_hp * 0.35) - _damage_dealt)
	elif enraged:
		damage += 2
	if damage > 0 and hero.try_evade_contact():
		_spent[index] = true
		return 0
	if hero.invuln > 0.0:
		return 0
	_spent[index] = true
	if damage > 0:
		if move == "banknotes":
			_damage_dealt += damage
		_feedback("hit", hero.pos)
	return damage


func _feedback(kind: String, feet: Vector2) -> void:
	result = kind
	result_pos = feet
	result_time = FEEDBACK_TIME if kind == "hit" else DODGE_FEEDBACK_TIME
