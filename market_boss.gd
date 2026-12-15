extends RefCounted
## The market's tell and strike share one world-space zone and locked direction.

const ATTACKS := {
	"palms": {
		"warn": 0.46, "active": 0.35, "rest": 0.70, "reach": 104.0, "lane": 34.0,
		"pulses": [0.0, 0.19], "window": 0.09, "damage": 10, "pose": "punch",
	},
	"roundhouse": {
		"warn": 0.74, "active": 0.66, "rest": 1.42, "reach": 178.0, "lane": 42.0,
		"pulses": [0.0, 0.10, 0.20, 0.30, 0.40, 0.50], "window": 0.075, "damage": 18, "pose": "kick",
	},
	"sidekick": {
		"warn": 0.65, "active": 0.42, "rest": 0.92, "reach": 328.0, "lane": 25.0,
		"pulses": [0.0], "window": 0.36, "damage": 15, "pose": "kick",
	},
	"tornado": {
		"warn": 1.40, "active": 1.16, "rest": 2.20, "reach": 0.0, "lane": 44.0,
		"pulses": [0.0, 0.89], "window": 0.11, "damage": 24, "pose": "kick",
	},
}
const TORNADO_COOLDOWN := 15.0
const ENRAGE_TIME := 0.82
const ACTIVE_EPSILON := 0.00001
const FLOOR := Rect2(70, 530, 1210, 140)

var move := ""
var phase := "approach"
var time := 0.0
var zone := Rect2()
var origin := Vector2.ZERO
var direction := -1
var enraged := false
var result := ""
var result_pos := Vector2.ZERO
var result_time := 0.0
var next_pulse := 0

var _tornado_cooldown := 0.0
var _pulse_done := false
var _damage_dealt := 0
var _strike_damage := 0


func interrupt(boss) -> void:
	boss.pose = "idle"
	phase = "approach"
	move = ""
	time = 0.0
	result = ""
	result_time = 0.0
	zone = Rect2()
	next_pulse = 0
	_pulse_done = false
	_damage_dealt = 0
	_strike_damage = 0


func damage_taken(damage: int) -> int:
	return damage if phase == "recover" else maxi(1, roundi(damage * 0.25))


func duration() -> float:
	if phase == "enrage":
		return ENRAGE_TIME
	if move.is_empty():
		return 0.0
	var strike: Dictionary = ATTACKS[move]
	match phase:
		"warn": return strike.warn
		"active": return strike.active
		"recover": return strike.rest
	return 0.0


func is_live() -> bool:
	if phase != "active":
		return false
	var attack: Dictionary = ATTACKS[move]
	if next_pulse >= attack.pulses.size():
		return false
	var start: float = attack.pulses[next_pulse]
	return time + ACTIVE_EPSILON >= start and time < start + float(attack.window)


func live_zone() -> Rect2:
	if move != "sidekick":
		return zone
	var front := _dash_position().x
	var left := front - (93.0 if direction < 0 else 12.0)
	return zone.intersection(Rect2(left, zone.position.y, 105.0, zone.size.y))


func _dash_position() -> Vector2:
	var travel := smoothstep(0.0, 0.35, time) * 235.0
	return (origin + Vector2(direction * travel, 0.0)).clamp(FLOOR.position, FLOOR.end)


func step(boss, hero, dt: float) -> int:
	_tornado_cooldown = maxf(0.0, _tornado_cooldown - dt)
	result_time = maxf(0.0, result_time - dt)
	time += dt

	match phase:
		"warn":
			if time + ACTIVE_EPSILON < duration():
				return 0
			phase = "active"
			time = maxf(0.0, time - float(ATTACKS[move].warn))
			boss.pose = ATTACKS[move].pose
			return _strike(boss, hero)
		"active":
			if time + ACTIVE_EPSILON < duration():
				return _strike(boss, hero)
			phase = "recover"
			time = 0.0
			boss.pose = "recover"
			return 0
		"recover", "enrage":
			if time + ACTIVE_EPSILON < duration():
				return 0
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
	if chosen.is_empty():
		var target := Vector2(hero.pos.x - boss.facing * 86.0, hero.pos.y)
		boss.pos = boss.pos.move_toward(target, (219.0 if enraged else 174.0) * dt).clamp(FLOOR.position, FLOOR.end)
		boss.pose = "walk"
		return 0

	_begin(chosen, boss)
	return 0


func _choose(offset: Vector2) -> String:
	if enraged and _tornado_cooldown <= 0.0 and move != "tornado" and absf(offset.x) <= 360.0:
		return "tornado"
	var distance := absf(offset.x)
	var lane := absf(offset.y)
	if distance <= 99.0 and lane <= 29.0 and move != "palms":
		return "palms"
	if distance <= 166.0 and lane <= 36.0 and move != "roundhouse":
		return "roundhouse"
	if distance <= 313.0 and lane <= 22.0 and move != "sidekick":
		return "sidekick"
	return ""


func _begin(chosen: String, boss) -> void:
	move = chosen
	phase = "warn"
	time = 0.0
	boss.pose = "warn"
	origin = boss.pos
	direction = boss.facing
	next_pulse = 0
	_pulse_done = false
	_damage_dealt = 0
	var strike: Dictionary = ATTACKS[move]
	_strike_damage = strike.damage + (3 if enraged and move != "tornado" else 0)
	var depth: float = strike.lane
	var reach: float = strike.reach
	var left := origin.x - reach if direction < 0 else origin.x - 12.0
	zone = Rect2(left, origin.y - depth, reach + 12.0, depth * 2.0)
	if move == "tornado":
		# The center is dangerous across the market. Both outer lanes stay open.
		zone = Rect2(FLOOR.position.x - 1.0, FLOOR.get_center().y - depth, FLOOR.size.x + 2.0, depth * 2.0)
		_tornado_cooldown = TORNADO_COOLDOWN


func _strike(boss, hero) -> int:
	var strike: Dictionary = ATTACKS[move]
	if move == "sidekick":
		boss.pos = _dash_position()
	var pulses: Array = strike.pulses
	while next_pulse < pulses.size():
		var start: float = pulses[next_pulse]
		var end: float = start + float(strike.window)
		if time + ACTIVE_EPSILON < start:
			break
		var in_danger: bool = live_zone().has_point(hero.pos) and (move == "tornado" or hero.height < 28.0)
		if not _pulse_done and in_danger and time < end:
			var damage := _strike_damage
			if move == "tornado":
				damage = mini(damage, floori(hero.max_hp * 0.35) - _damage_dealt)
			if damage > 0 and hero.try_evade_contact():
				_pulse_done = true
				return 0
			if hero.invuln > 0.0:
				return 0
			_damage_dealt += damage
			_pulse_done = true
			if damage > 0:
				_feedback("hit", hero.pos)
				return damage
		if time < end:
			break
		if not _pulse_done and not in_danger:
			_feedback("dodge", hero.pos)
		next_pulse += 1
		_pulse_done = false
	return 0


func _feedback(kind: String, feet: Vector2) -> void:
	result = kind
	result_pos = feet
	result_time = 0.23
