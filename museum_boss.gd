extends RefCounted
## A move locks its origin, direction and danger marks for the entire tell and strike.

const FLOOR := Rect2(70, 530, 1210, 140)
const ATTACKS := {
	"tail": {"warn": 0.57, "active": 0.23, "recover": 0.75, "pose": "kick", "damage": 13},
	"stomp": {"warn": 1.00, "active": 0.90, "recover": 1.40, "pose": "punch", "damage": 20},
	"pounce": {"warn": 0.70, "active": 0.50, "recover": 0.95, "pose": "kick", "damage": 17},
	"meteors": {"warn": 1.45, "active": 1.34, "recover": 2.25, "pose": "punch", "damage": 24},
}
const ENRAGE_TIME := 1.05
const METEOR_COOLDOWN := 15.0
const IMPACTS := [0.0, 1.10]
const IMPACT_WINDOW := 0.15
const WAVE_SPEED := 580.0
const WAVE_DEPTH := 55.0
const WAVE_WIDTH := 24.0
const WAVE_REACH := 470.0
const JUMP_CLEARANCE := 27.0
const FEEDBACK_TIME := 0.23
const EPSILON := 0.00001

var move := ""
var phase := "approach"
var time := 0.0
var direction := -1
var origin := Vector2.ZERO
var zone := Rect2()
var enraged := false
var result := ""
var result_time := 0.0
var result_pos := Vector2.ZERO

var _cooldown := 0.0
var _damage_dealt := 0
var _hit := false
var _dodge_shown := false
var _volley := 0
var _meteor_marks: Array[Rect2] = []


func interrupt(boss) -> void:
	boss.pose = "idle"
	phase = "approach"
	move = ""
	time = 0.0
	result = ""
	result_time = 0.0
	zone = Rect2()
	_meteor_marks.clear()
	_volley = 0
	_hit = false
	_dodge_shown = false
	_damage_dealt = 0


func damage_taken(damage: int) -> int:
	return damage if phase == "recover" else maxi(1, roundi(damage * 0.25))


func duration() -> float:
	if phase == "enrage":
		return ENRAGE_TIME
	if phase in ["warn", "active", "recover"]:
		return ATTACKS[move][phase]
	return 0.0


func wave_front() -> Rect2:
	var leading_x := origin.x + direction * time * WAVE_SPEED
	var left := leading_x - WAVE_WIDTH if direction > 0 else leading_x
	return zone.intersection(Rect2(left, zone.position.y, WAVE_WIDTH, zone.size.y))


func pounce_position() -> Vector2:
	var travel := smoothstep(0.0, 0.42, time) * 290.0
	return (origin + Vector2(direction * travel, 0.0)).clamp(FLOOR.position, FLOOR.end)


func pounce_front() -> Rect2:
	var x := pounce_position().x
	var left := x - (99.0 if direction < 0 else 18.0)
	return zone.intersection(Rect2(left, zone.position.y, 117.0, zone.size.y))


func meteor_marks() -> Array[Rect2]:
	return _meteor_marks


func step(boss, hero, dt: float) -> int:
	_cooldown = maxf(0.0, _cooldown - dt)
	result_time = maxf(0.0, result_time - dt)
	time += dt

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
			if move != "meteors" and not _hit and not _dodge_shown:
				_feedback("dodge", hero.pos)
			phase = "recover"
			time = 0.0
			boss.pose = "recover"
			return 0
		"recover", "enrage":
			if time + EPSILON < duration():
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
	if not chosen.is_empty():
		_begin(chosen, boss, hero)
		return 0
	var target := Vector2(hero.pos.x - boss.facing * 90.0, hero.pos.y)
	boss.pos = boss.pos.move_toward(target, (205.0 if enraged else 170.0) * dt).clamp(FLOOR.position, FLOOR.end)
	boss.pose = "walk"
	return 0


func _choose(offset: Vector2) -> String:
	var distance := absf(offset.x)
	var lane := absf(offset.y)
	if enraged and _cooldown <= EPSILON and move != "meteors":
		return "meteors"
	if distance <= 118.0 and lane <= 40.0 and move != "tail":
		return "tail"
	if distance <= 280.0 and lane <= 49.0 and move != "stomp":
		return "stomp"
	if distance <= 375.0 and lane <= 27.0 and move != "pounce":
		return "pounce"
	return ""


func _begin(chosen: String, boss, hero) -> void:
	move = chosen
	phase = "warn"
	time = 0.0
	boss.pose = "warn"
	origin = boss.pos
	direction = boss.facing
	_hit = false
	_dodge_shown = false
	match move:
		"tail":
			zone = _forward_zone(165.0, 49.0, 18.0)
		"stomp":
			zone = _forward_zone(WAVE_REACH, WAVE_DEPTH, 0.0)
		"pounce":
			zone = _forward_zone(389.0, 31.0, 18.0)
		"meteors":
			zone = Rect2()
			_cooldown = METEOR_COOLDOWN
			_damage_dealt = 0
			_volley = 0
			_meteor_marks.clear()
			# Anchor a crater to the announced lane near the hero. The outer sidewalks
			# remain open regardless of the two fighters' starting positions.
			var offset := fposmod(hero.pos.x - FLOOR.position.x, 156.0)
			for index in range(-1, 9):
				var x := FLOOR.position.x + offset + index * 156.0
				_meteor_marks.append(Rect2(x - 70.0, 549.0, 140.0, 102.0))


func _forward_zone(reach: float, depth: float, behind: float) -> Rect2:
	var left := origin.x - (reach if direction < 0 else behind)
	return Rect2(left, origin.y - depth, reach + behind, depth * 2.0)


func _strike(boss, hero) -> int:
	var damage: int = ATTACKS[move].damage
	if move == "meteors":
		return _meteor_strike(hero, damage)

	var front := zone
	match move:
		"stomp":
			front = wave_front()
			if not _hit and not _dodge_shown and front.has_point(hero.pos) and hero.height >= JUMP_CLEARANCE:
				_dodge_shown = true
				_feedback("dodge", hero.pos)
		"pounce":
			boss.pos = pounce_position()
			front = pounce_front()
	if _hit or hero.height >= JUMP_CLEARANCE or not front.has_point(hero.pos):
		return 0
	return _contact(hero, damage + (3 if enraged else 0))


func _meteor_strike(hero, damage: int) -> int:
	if _volley >= IMPACTS.size():
		return 0
	var start: float = IMPACTS[_volley]
	if time + EPSILON < start:
		return 0
	var in_crater := false
	for mark: Rect2 in _meteor_marks:
		var relative: Vector2 = (hero.pos - mark.get_center()) / (mark.size * 0.5)
		if relative.length_squared() < 1.0:
			in_crater = true
			break
	if time + EPSILON >= start + IMPACT_WINDOW:
		if not _hit and not in_crater:
			_feedback("dodge", hero.pos)
		_volley += 1
		_hit = false
		return 0
	if _hit or not in_crater:
		return 0
	return _contact(hero, mini(damage, floori(hero.max_hp * 0.35) - _damage_dealt))


func _contact(hero, damage: int) -> int:
	if damage > 0 and hero.try_evade_contact():
		_hit = true
		return 0
	if hero.invuln > 0.0:
		return 0
	_hit = true
	if damage > 0:
		if move == "meteors":
			_damage_dealt += damage
		_feedback("hit", hero.pos)
	return damage


func _feedback(kind: String, feet: Vector2) -> void:
	result = kind
	result_pos = feet
	result_time = FEEDBACK_TIME
