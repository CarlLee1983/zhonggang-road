extends RefCounted
## An announced move owns its geometry and timing through the end of recovery.

const FLOOR := Rect2(70, 530, 1210.01, 140.01)
const EPSILON := 0.00001
# SeventhView's low rush contact frame (8), measured from the swan's feet.
const RUSH_BEAK := 236.0
const STAGES := {12: 3, 15: 4, 18: 5, 21: 6, 24: 7, 27: 8}
const HEALTH := {3: 746, 4: 776, 5: 1062, 6: 747, 7: 932}
const PORT_HEALTH := [540, 540, 432]
const SPEED := {3: 245.0, 4: 174.0, 5: 208.0, 6: 158.0, 7: 171.0, 8: 144.0}
# Near, signature, reach, ultimate. The port opponents unlock additional moves.
const MOVES := {
	3: ["peck", "wing_guard", "low_rush", "rampage"],
	4: ["heavy_slam", "double_slam", "traffic_charge", "gridlock"],
	5: ["jab", "counter", "horn_charge", "hundred_fists"],
	6: ["wind_blade", "tornado", "gust", "turbulence"],
	7: ["oar_sweep", "anchor", "geyser", "tidal_wave"],
	8: ["arm_sweep", "container_drop", "hook", "collapse", "twin_containers", "conveyor"],
}
# Windup, strike, recovery, pose. Longer recovery tells identify the best counters.
const ATTACKS := {
	"peck":            [0.50, 0.20, 0.72, "kick"],
	"wing_guard":      [0.92, 1.48, 1.48, "kick"],
	"low_rush":        [0.72, 0.58, 0.92, "kick"],
	"rampage":         [1.35, 1.24, 2.05, "kick"],
	"heavy_slam":      [0.74, 0.28, 1.32, "punch"],
	"double_slam":     [0.84, 1.08, 1.12, "punch"],
	"traffic_charge":  [0.78, 0.54, 1.18, "walk"],
	"gridlock":        [1.40, 1.38, 2.10, "punch"],
	"jab":             [0.47, 0.19, 0.68, "punch"],
	"counter":         [0.91, 0.42, 1.25, "punch"],
	"horn_charge":     [0.78, 0.48, 1.05, "walk"],
	"hundred_fists":   [1.27, 1.50, 2.35, "punch"],
	"wind_blade":      [0.63, 0.71, 0.74, "punch"],
	"tornado":         [1.00, 1.32, 1.42, "punch"],
	"gust":            [0.80, 0.85, 0.92, "kick"],
	"turbulence":      [1.48, 1.42, 2.20, "punch"],
	"oar_sweep":       [0.63, 0.32, 0.77, "punch"],
	"anchor":          [0.94, 1.32, 1.48, "punch"],
	"geyser":          [0.84, 0.83, 0.96, "kick"],
	"tidal_wave":      [1.55, 1.65, 2.20, "punch"],
	"arm_sweep":       [0.62, 0.30, 0.77, "punch"],
	"container_drop":  [1.08, 0.65, 1.50, "punch"],
	"hook":            [0.88, 0.95, 0.98, "punch"],
	"twin_containers": [1.12, 1.25, 1.50, "punch"],
	"conveyor":        [0.96, 1.45, 0.97, "walk"],
	"collapse":        [1.65, 1.55, 2.45, "punch"],
}

var chapter: int
var tier := 1
var move := ""
var phase := "approach"
var time := 0.0
var direction := -1
var origin := Vector2.ZERO
var safe_lane := Rect2()
var result := ""
var result_time := 0.0
var result_pos := Vector2.ZERO
var result_count := 0
var brood_pos := Vector2.ZERO
var guard_hits := 0

var _parts: Array[Dictionary] = []
var _marks: Array[Rect2] = []
var _spent := {}
var _recent: Array[String] = []
var _cooldown := 0.0
var _damage := 0
var _baited := false
var _target := Vector2.ZERO
var _motion: Array[Dictionary] = []


func _init(stage: int, port_tier := 1) -> void:
	chapter = STAGES[stage]
	if chapter == 8:
		tier = port_tier
		if tier > 1:
			phase = "enrage"


func has_successor() -> bool:
	return chapter == 8 and tier < PORT_HEALTH.size()


func in_handoff() -> bool:
	return chapter == 8 and phase == "enrage"


func health() -> int:
	return PORT_HEALTH[tier - 1] if chapter == 8 else HEALTH[chapter]


func is_ultimate() -> bool:
	return move == MOVES[chapter][3]


func coast_call() -> String:
	if chapter == 7 and phase in ["warn", "active"]:
		match move:
			"oar_sweep": return "鮪魚橫掃"
			"anchor": return "海鮮籃"
			"geyser": return "擴音器叫賣"
			"tidal_wave": return "全部一百！"
	return ""


func duration() -> float:
	match phase:
		"warn": return ATTACKS[move][0]
		"active": return ATTACKS[move][1]
		"recover": return ATTACKS[move][2]
		"enrage": return 0.90 if tier == 2 else 1.10
	return 0.0


func danger_zones() -> Array[Rect2]:
	return _marks


func active_zones() -> Array[Rect2]:
	var areas: Array[Rect2] = []
	if phase == "active":
		for part in _parts:
			var area := _live_area(part)
			if area.has_area():
				areas.append(area)
	return areas


# Drawing uses these same footprints plus the time and effect of each strike.
func strike_tells() -> Array[Dictionary]:
	return _parts


func strike_area(part: Dictionary) -> Rect2:
	return _live_area(part)


func interrupt(boss) -> void:
	boss.pose = "idle"
	phase = "approach"
	move = ""
	time = 0.0
	result = ""
	result_time = 0.0
	safe_lane = Rect2()
	_parts.clear()
	_marks.clear()
	_motion.clear()
	_spent.clear()
	_damage = 0
	_baited = false
	guard_hits = 0
	brood_pos = Vector2.ZERO


func damage_taken(damage: int) -> int:
	if move == "wing_guard" and phase == "warn":
		guard_hits += 1
	if move == "counter" and phase == "warn":
		_baited = true
		return 0
	if phase == "recover":
		return damage
	return maxi(1, roundi(damage * 0.24))


func step(boss, hero, dt: float) -> int:
	time += dt
	result_time = maxf(0.0, result_time - dt)
	_cooldown = maxf(0.0, _cooldown - dt)
	match phase:
		"warn":
			if move == "wing_guard" and guard_hits >= 2:
				_parts.clear()
				_marks.clear()
				_motion.clear()
				_recover(boss)
				return 0
			if time + EPSILON < duration():
				return 0
			time = maxf(0.0, time - duration())
			phase = "active"
			boss.pose = ATTACKS[move][3]
			return _strike(boss, hero, dt)
		"active":
			if time + EPSILON < duration():
				return _strike(boss, hero, dt)
			if _spent.is_empty():
				_feedback("dodge", hero.pos)
			_recover(boss)
			return 0
		"recover", "enrage":
			if time + EPSILON < duration():
				return 0
			phase = "approach"
			time = 0.0

	if chapter != 8 and tier == 1 and boss.hp * 2 <= boss.max_hp:
		tier += 1
		phase = "enrage"
		time = 0.0
		boss.pose = "enrage"
		return 0

	var offset: Vector2 = hero.pos - boss.pos
	if absf(offset.x) > 4.0:
		boss.facing = -1 if offset.x < 0.0 else 1
	var chosen := _choose(offset)
	if not chosen.is_empty():
		_begin(chosen, boss, hero)
		return 0
	var lead := 87.0 if chapter in [5, 8] else 105.0
	var target: Vector2 = _clamp(hero.pos - Vector2(boss.facing * lead, 0))
	boss.pos = boss.pos.move_toward(target, (SPEED[chapter] + (tier - 1) * 20.0) * dt)
	boss.pose = "walk"
	return 0


func _recover(boss) -> void:
	boss.pose = "recover"
	phase = "recover"
	time = 0.0


func _choose(offset: Vector2) -> String:
	var kit: Array = MOVES[chapter]
	var can_use_ultimate := tier >= (3 if chapter == 8 else 2)
	if can_use_ultimate and _cooldown <= EPSILON and move != kit[3]:
		return kit[3]
	var distance := absf(offset.x)
	var depth := absf(offset.y)
	if chapter == 8:
		var unlocked := "twin_containers" if tier == 2 else "conveyor"
		if tier > 1 and not _recent.has(unlocked) and move != unlocked and distance <= 490.0 and depth <= 66.0:
			return unlocked
	var best := ""
	var best_score := -INF
	var options := kit.slice(0, 3)
	if chapter == 8 and tier >= 2:
		options.append(kit[4])
	if chapter == 8 and tier == 3:
		options.append(kit[5])
	for index in options.size():
		var option: String = options[index]
		if option == move or (option == "low_rush" and distance < RUSH_BEAK):
			continue
		if option == "traffic_charge" and distance < 230.0:
			continue
		var limits: Vector2 = _reach_for(option)
		if distance > limits.x or depth > limits.y:
			continue
		var preferred: float = [78.0, 195.0, 340.0, 226.0, 325.0][index]
		if option in ["counter", "tornado"]:
			preferred = 124.0
		if option == "horn_charge" and distance < 160.0:
			continue
		var history := _recent.find(option)
		var novelty := 0.57 if history < 0 else history * 0.16
		var score := novelty - absf(distance - preferred) / 168.0
		if score > best_score:
			best_score = score
			best = option
	return best


func _reach_for(option: String) -> Vector2:
	match option:
		"peck", "jab", "oar_sweep", "arm_sweep":
			return Vector2(125, 30)
		"heavy_slam":
			return Vector2(165, 34)
		"double_slam":
			return Vector2(245, 40)
		"traffic_charge":
			return Vector2(510, 30)
		"counter", "tornado":
			return Vector2(185, 42)
		"horn_charge":
			return Vector2(420, 30)
		"wing_guard", "anchor":
			return Vector2(298, 46)
		"wind_blade":
			return Vector2(175, 30)
		_:
			return Vector2(490, 66)


func _begin(chosen: String, boss, hero) -> void:
	move = chosen
	phase = "warn"
	time = 0.0
	boss.pose = "warn"
	origin = boss.pos
	direction = boss.facing
	_target = hero.pos
	safe_lane = Rect2()
	_parts.clear()
	_marks.clear()
	_motion.clear()
	_spent.clear()
	_damage = 0
	_baited = false
	guard_hits = 0
	brood_pos = Vector2.ZERO
	if is_ultimate():
		_cooldown = 15.0
		_plan_ultimate()
	else:
		_recent.erase(move)
		_recent.push_front(move)
		_plan_strikes()


func _plan_strikes() -> void:
	match move:
		"peck":
			_forward(320, 48, 0, 0.20, 12, "beak", 31)
			_follow(0, 0.17, _aim(36))
		"wing_guard":
			brood_pos = _clamp(_aim(-80))
			var first := clampf(_target.y, 545.0, 654.0)
			var last := first + (63.0 if first <= 600.0 else -63.0)
			var far := _clamp(_aim(360)).x
			var near := _clamp(_aim(-12)).x
			var corners := [Vector2(near, first), Vector2(far, first), Vector2(near, last), Vector2(far, last)]
			_follow(0.0, 0.12, corners[0])
			for index in 3:
				var beat: float = [0.12, 0.57, 1.02][index]
				_travel(corners[index], corners[index + 1], Vector2(68, 30), beat, 0.32, 17, "feather", 30)
				_follow(beat, 0.32, corners[index + 1])
		"low_rush":
			var landing := _clamp(Vector2(_target.x, _target.y))
			_place(landing, Vector2(165, 64), 0.33, 0.25, 18, "beak", 53)
			_follow(0, 0.33, landing - Vector2(direction * RUSH_BEAK, 0))
		"heavy_slam":
			_forward(198, 76, 0.0, 0.24, 19, "slam", 35)
		"double_slam":
			for beat in 2:
				_place(_aim(120), Vector2(292, 86), beat * 0.84, 0.22, 12, "slam", 35, beat)
		"traffic_charge":
			# The leading edge of the shoulder is 204 pixels ahead of the feet.
			var shoulder := Vector2(direction * 140.0, 0)
			var stop := Vector2(_target.x, origin.y) - shoulder
			_travel(origin + shoulder, stop + shoulder, Vector2(128, 66), 0.0, 0.50, 18, "charge", 58)
			_follow(0.0, 0.50, stop)
		"jab":
			_forward(134, 44, 0, 0.18, 12, "fist", 35)
		"counter":
			# The tell is a guard. Without a player attack the counter whiffs.
			_forward(218, 57, 0.05, 0.28, 21, "counter", 59)
		"horn_charge":
			# Frame 6 puts the horns 125 px ahead of the feet. Commit to the starting lane.
			var shoulder := Vector2(direction * 75, 0)
			var stop := Vector2(_target.x, origin.y) - shoulder
			_travel(origin + shoulder, stop + shoulder, Vector2(100, 64), 0.0, 0.45, 16, "charge", 56)
			_follow(0.0, 0.45, stop)
		"wind_blade":
			_travel(_aim(36), _aim(230), Vector2(64, 50), 0.04, 0.62, 13, "wind", 47)
		"tornado":
			var eye := _clamp(_target)
			_place(eye, Vector2(212, 84), 0.10, 1.10, 0, "vortex", INF, 0, 122)
			_place(eye, Vector2(96, 44), 0.43, 0.72, 20, "vortex", 56, 1)
		"gust":
			_travel(_aim(68, _target.y), _aim(519, _target.y), Vector2(130, 59), 0.04, 0.77, 17, "wind", 45)
		"oar_sweep":
			_forward(171, 67, 0.04, 0.28, 14, "oar", 44)
		"anchor":
			var thrown := _clamp(_aim(291, _target.y))
			_travel(_aim(52, _target.y), thrown, Vector2(66, 33), 0.05, 0.43, 18, "anchor", 56)
			_travel(thrown, _aim(52, _target.y), Vector2(79, 40), 0.69, 0.49, 11, "anchor", 54, 1)
		"geyser":
			_place(_target, Vector2(102, 54), 0.05, 0.40, 17, "geyser", INF, 0)
			var flank := 33.0 if _target.y < 600.0 else -33.0
			_place(_target + Vector2(-direction * 132.0, flank), Vector2(105, 50), 0.44, 0.34, 17, "geyser", INF, 0)
		"arm_sweep":
			_forward(181, 75, 0.04, 0.25, 17, "steel", 42)
		"container_drop":
			_place(_target, Vector2(187, 70), 0.25, 0.30, 24, "box", INF)
		"hook":
			_travel(_aim(65, _target.y), _aim(527, _target.y), Vector2(75, 40), 0.07, 0.78, 20, "hook", 61)
		"twin_containers":
			var escort := 133.0 if _target.x < 675.0 else -133.0
			_place(_target, Vector2(165, 63), 0.20, 0.25, 22, "box", INF)
			_place(_target + Vector2(escort, 600.0 - _target.y), Vector2(153, 72), 0.98, 0.25, 22, "box", INF, 1)
		"conveyor":
			var lane := clampf(_target.y, 556.0, 645.0)
			var from := Vector2(FLOOR.position.x, lane)
			var to := Vector2(FLOOR.end.x, lane)
			if direction < 0:
				var swap := from
				from = to
				to = swap
			_travel(from, to, Vector2(97, 56), 0.04, 1.11, 19, "belt", 51, 0)
			_travel(from, to, Vector2(97, 56), 0.29, 1.11, 19, "belt", 51, 0)


func _plan_ultimate() -> void:
	var edge := 634.0 if _target.y < 600.0 else 566.0
	var bottom := edge > 600.0
	var top_y := FLOOR.position.y if bottom else edge
	var end_y := edge if bottom else FLOOR.end.y
	var center := Vector2(FLOOR.get_center().x, (top_y + end_y) * 0.5)
	var size := Vector2(FLOOR.size.x, end_y - top_y)
	safe_lane = Rect2(FLOOR.position.x, edge if bottom else FLOOR.position.y, FLOOR.size.x, 36.0)
	var effect: String = {
		"rampage": "feather", "gridlock": "slam", "hundred_fists": "fist",
		"turbulence": "vortex", "tidal_wave": "wave", "collapse": "collapse",
	}[move]
	if move == "tidal_wave":
		for beat: int in [0, 1]:
			var tide_from := Vector2(FLOOR.position.x if direction > 0 else FLOOR.end.x, center.y)
			var tide_to := Vector2(FLOOR.end.x if direction > 0 else FLOOR.position.x, center.y)
			_travel(tide_from, tide_to, Vector2(175, size.y), 0.08 + beat * 0.85, 0.70, 23, effect, INF, beat)
	else:
		_place(center, size, 0.12, 0.24, 23, effect, INF)
		_place(center, size, float(ATTACKS[move][1]) - 0.28, 0.24, 23, effect, INF, 1)
	if move == "rampage":
		_follow(0.0, 0.29, _aim(199))
		_follow(0.82, 0.27, origin)
	elif move == "hundred_fists":
		_follow(0.0, 0.26, _aim(97))
		_follow(0.73, 0.40, _aim(178))


func _forward(reach: float, width: float, at: float, length: float, damage: int, effect: String, jump: float) -> void:
	var behind := 19.0
	_place(_aim((reach - behind) * 0.5), Vector2(reach + behind, width), at, length, damage, effect, jump)


func _place(center: Vector2, size: Vector2, at: float, length: float, damage: int, effect: String, jump: float,
		group := 0, force := 0.0) -> void:
	_travel(center, center, size, at, length, damage, effect, jump, group, force)


func _travel(from: Vector2, to: Vector2, size: Vector2, at: float, length: float, damage: int, effect: String,
		jump: float, group := 0, force := 0.0) -> void:
	var start_box := Rect2(from - size * 0.5, size)
	var bounds := start_box.merge(Rect2(to - size * 0.5, size)).intersection(FLOOR)
	if not bounds.has_area():
		return
	_parts.append({"from": from, "to": to, "size": size, "at": at, "length": length, "damage": damage,
		"effect": effect, "jump": jump, "group": group, "force": force, "mark": bounds})
	_marks.append(bounds)


func _follow(at: float, length: float, to: Vector2) -> void:
	var from: Vector2 = origin if _motion.is_empty() else _motion.back().to
	_motion.append({"at": at, "length": length, "from": from, "to": _clamp(to)})


func _strike(boss, hero, dt: float) -> int:
	for leg in _motion:
		if time + EPSILON >= leg.at:
			boss.pos = leg.from.lerp(leg.to, clampf((time - leg.at) / leg.length, 0.0, 1.0))
			if absf(leg.to.x - leg.from.x) >= 1.0:
				boss.facing = 1 if leg.to.x > leg.from.x else -1
	for part in _parts:
		var area := _live_area(part)
		if not area.has_point(hero.pos):
			continue
		if part.force > 0 and hero.height < 26.0:
			hero.pos = _clamp(hero.pos.move_toward(area.get_center(), part.force * dt))
		if part.damage == 0 or _spent.has(part.group) or hero.height >= part.jump:
			continue
		var damage: int = part.damage
		if is_ultimate():
			damage = mini(damage, floori(hero.max_hp * 0.35) - _damage)
		elif tier > 1:
			damage += 2
		if damage > 0 and hero.try_evade_contact():
			_spent[part.group] = true
			continue
		if hero.invuln > 0.0:
			continue
		_spent[part.group] = true
		if damage > 0:
			_damage += damage
			_feedback("hit", hero.pos)
			return damage
	return 0


func _live_area(part: Dictionary) -> Rect2:
	if phase != "active" or (move == "counter" and not _baited):
		return Rect2()
	var age: float = time - part.at
	if age + EPSILON < 0.0 or age + EPSILON >= part.length:
		return Rect2()
	var center: Vector2 = part.from.lerp(part.to, maxf(age / part.length, 0.0))
	return Rect2(center - part.size * 0.5, part.size).intersection(FLOOR)


func _aim(distance: float, lane := -1.0) -> Vector2:
	return Vector2(origin.x + direction * distance, origin.y if lane < 0.0 else lane)


func _clamp(feet: Vector2) -> Vector2:
	return feet.clamp(FLOOR.position, Vector2(1280.0, 670.0))


func _feedback(kind: String, feet: Vector2) -> void:
	result = kind
	result_count += 1
	result_pos = feet
	result_time = 0.27 if kind == "hit" else 0.39
