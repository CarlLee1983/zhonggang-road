extends RefCounted

const L := 2160.0
const V := 38.0
const TICK := 1.0 / 120.0
const FINISH := L * 2.0
const ZONES := ["雙十路", "中清路", "水湳機場", "中華路夜市"]
const ARCS := [
	[94.0, 224.0, 0.82], [283.0, 394.0, -0.88], [850.0, 1010.0, 1.04],
	[1150.0, 1282.0, -0.78], [1568.0, 1672.0, 0.77], [1740.0, 1868.0, -0.85],
	[1992.0, 2108.0, 1.12],
]
const PADS := [
	[248.0, -0.44], [431.0, 0.47], [1034.0, -0.36],
	[1326.0, 0.28], [1470.0, -0.35], [1921.0, 0.28],
]
const HAZARDS := [
	[558.0, -0.41, "cone", 0.18], [622.0, 0.45, "cone", 0.18],
	[686.0, -0.06, "cone", 0.19], [748.0, -0.48, "cone", 0.18],
	[810.0, 0.4, "cone", 0.18], [1096.0, 0.34, "cart", 0.25],
	[1386.0, -0.38, "cart", 0.25], [1528.0, 0.4, "stall", 0.27],
	[1702.0, 0.16, "stall", 0.29], [1974.0, -0.48, "stall", 0.27],
]

var mode := "ready"
var count := 2.5
var clock := 0.0
var lap := 1
var position := 4
var finish_gap := 0.0
var p: Dictionary
var bots: Array
var stats: Dictionary
var notice := ""
var notice_color := Color("#ffdd49")
var life := 0.0
var offset := 0.0
var events: Array[String] = []

var _elapsed := 0.0
var _tea_pending := false
var _count_ticks := 0


func _init() -> void:
	_reset()


static func curve(s: float) -> float:
	var distance := fposmod(s, L)
	for arc: Array in ARCS:
		if distance >= arc[0] and distance < arc[1]:
			return arc[2] * minf(1.0, minf((distance - arc[0]) / 22.0, (arc[1] - distance) / 22.0))
	return 0.0


static func next_arc(s: float) -> Array:
	var distance := fposmod(s, L)
	for arc: Array in ARCS:
		if distance < arc[1]:
			return [arc[0] - distance, arc[1] - distance, arc[2]]
	var first: Array = ARCS[0]
	return [L + first[0] - distance, L + first[1] - distance, first[2]]


static func zone(s: float) -> String:
	return ZONES[zone_index(s)]


static func zone_index(s: float) -> int:
	var distance := fposmod(s, L)
	if distance < 480.0 or distance >= 1950.0:
		return 0
	if distance < 1080.0:
		return 1
	if distance < 1520.0:
		return 2
	return 3


func start() -> void:
	_reset()
	mode = "count"
	events.append("tick")


func _reset() -> void:
	mode = "ready"
	count = 2.5
	clock = 0.0
	lap = 1
	position = 4
	finish_gap = 0.0
	notice = ""
	notice_color = Color("#ffdd49")
	life = 0.0
	offset = 0.0
	events.clear()
	_elapsed = 0.0
	_tea_pending = false
	_count_ticks = 300
	p = {
		"s": 0.0, "x": 0.0, "v": 0.0, "vx": 0.0, "lean": 0.0, "steer": 0.0,
		"drift": 0.0, "charge": 0.0, "hop": 0.0, "turbo": 0.0, "tea": 1,
		"hit": 0.0, "wall": 0.0, "cam": 0.0, "zoom": 0.0, "roll": 0.0, "clean": true,
		"shake": 0.0, "blink": 0.0, "skid": 0.0, "boostLock": 0.0, "passCD": 0.0,
	}
	bots = [
		_rider(1, 18.0, 0.02, 41.2, 0.06),
		_rider(2, 11.0, 0.53, 42.1, 0.2),
		_rider(3, 5.8, -0.44, 42.3, 0.38),
	]
	stats = {
		"turbo": 0, "tea": 0, "wall": 0, "hit": 0, "obstacles": 0, "passes": 0,
		"pads": 0, "top": 0.0, "drifts": 0, "laps": [],
	}


func _rider(id: int, s: float, x: float, top: float, delay: float) -> Dictionary:
	return {
		"id": id, "s": s, "x": x, "top": top, "delay": delay, "base": x,
		"v": 0.0, "lean": 0.0, "hit": 0.0, "brake": false, "time": null,
		"avoid_s": -1.0, "avoid_x": 0.0, "obstacles": 0,
	}


func step(dt: float, steer: float, gas: bool, brake: bool, drift: bool, tea_pressed: bool) -> void:
	events.clear()
	if mode != "count" and mode != "race":
		return
	_tea_pending = _tea_pending or (mode == "race" and tea_pressed)
	_elapsed += maxf(dt, 0.0)
	while _elapsed + 1e-9 >= TICK:
		_elapsed -= TICK
		if mode == "count":
			_countdown()
		else:
			_drive(clampf(steer, -1.0, 1.0), gas and not brake, brake, drift)
			_tea_pending = false
			if mode == "finish":
				break


func _countdown() -> void:
	var old := ceili(count / 0.84)
	_count_ticks -= 1
	count = _count_ticks * TICK
	if _count_ticks == 0:
		mode = "race"
		events.append("go")
		_message("衝！", 0.64, Color("#96ffdc"))
	elif ceili(count / 0.84) != old:
		events.append("tick")


func _message(message: String, duration: float, color: Color = Color("#ffdd49")) -> void:
	notice = message
	life = duration
	notice_color = color


func _drive(steer: float, gas: bool, brake: bool, drift: bool) -> void:
	clock += TICK
	life = maxf(0.0, life - TICK)
	for timer: String in ["turbo", "hit", "hop", "shake", "blink", "boostLock", "passCD"]:
		p[timer] = maxf(0.0, p[timer] - TICK)
	if _tea_pending and p.tea >= 2:
		p.tea = 0
		_boost(1.64)
		stats.tea += 1
		events.append("tea")
		_message("紅茶衝刺！", 0.86, Color("#ffd64b"))

	var previous: float = p.s
	var previous_x: float = p.x
	var bend := curve(p.s)
	var speed: float = p.v / V
	p.steer = _ease(p.steer, steer, 10.0 if steer != 0.0 else 13.0)
	_drift(steer, drift, brake, speed, bend)
	_move_player(gas, brake, speed, bend)
	_track_items(previous, previous_x)
	stats.top = maxf(stats.top, p.v)

	var active_time := TICK
	if p.s >= FINISH:
		active_time *= (FINISH - previous) / (p.s - previous)
		p.x = lerpf(previous_x, p.x, active_time / TICK)
		p.s = FINISH
		clock -= TICK - active_time
	_update_opponents(active_time)
	if lap == 1 and p.s >= L:
		lap = 2
		stats.laps.append(clock - TICK + TICK * (L - previous) / (p.s - previous))
		events.append("lap")
		_message("最後一圈！", 1.25)
	if p.s >= FINISH:
		_finish()


func _drift(steer: float, held: bool, brake: bool, speed: float, bend: float) -> void:
	if p.drift == 0.0 and held and not brake and steer != 0.0 and speed > 0.42 and p.hit <= 0.0:
		p.drift = signf(steer)
		p.hop = 0.22
		p.charge = 0.0
		stats.drifts += 1
	if p.drift != 0.0 and (not held or speed < 0.36 or brake):
		if p.charge >= 0.46 and not brake:
			var hot: bool = p.charge >= 1.06
			_boost(1.05 if hot else 0.64)
			stats.turbo += 1
			events.append("turbo")
			_message("強力甩尾！" if hot else "甩尾加速！", 0.51, Color("#ffc44d" if hot else "#78faff"))
		p.drift = 0.0
		p.charge = 0.0
	if p.drift != 0.0 and bend * p.drift > 0.18:
		var old: float = p.charge
		p.charge = minf(1.4, old + TICK * (0.7 + 0.36 * absf(bend)))
		if (old < 0.46 and p.charge >= 0.46) or (old < 1.06 and p.charge >= 1.06):
			events.append("charge")


func _move_player(gas: bool, brake: bool, speed: float, bend: float) -> void:
	var target: float = V * 1.38 if p.turbo > 0.0 else V * (1.0 - 0.073 * bend * bend - (0.028 if p.drift != 0.0 else 0.0))
	if brake:
		p.turbo = 0.0
		p.v = maxf(0.0, p.v - 25.0 * TICK)
	elif p.turbo > 0.0 or gas:
		p.v = _ease(p.v, target, 4.6 if p.turbo > 0.0 else (2.7 if p.v > target else 1.19))
	else:
		p.v = maxf(0.0, p.v - (5.7 + speed * 4.0) * TICK)
	var grip := clampf(speed * 2.35, 0.0, 1.0)
	var pull := bend * (0.65 * speed * speed + 0.12 * speed)
	var assist := clampf(bend * p.steer, 0.0, 1.0)
	var turn: float = p.drift * 0.63 + p.steer * (0.43 - 0.19 * assist) if p.drift != 0.0 else p.steer * (1.085 - 0.33 * assist)
	p.vx = _ease(p.vx, turn * grip - pull, 5.4 if p.drift != 0.0 else 8.5)
	p.x += p.vx * TICK
	p.s += p.v * TICK * (1.0 + bend * p.x * 0.038)
	var lean: float = p.drift * 0.68 + 0.28 * p.steer if p.drift != 0.0 else 0.79 * p.steer
	p.lean = _ease(p.lean, clampf(lean + bend * 0.15, -1.0, 1.0) * grip, 10.0)
	p.cam = _ease(p.cam, p.x, 7.75)
	p.zoom = _ease(p.zoom, 1.0 if p.turbo > 0.0 else 0.0, 9.0 if p.turbo > 0.0 else 4.0)
	p.roll = _ease(p.roll, p.lean * 0.024, 4.3)
	offset -= bend * p.v * TICK * 2.7
	if absf(p.x) > 0.947:
		var side := signf(p.x)
		p.x = side * 0.946
		p.clean = false
		if p.hit <= 0.0 and speed > 0.15:
			_contact(-side, "wall")
		else:
			p.vx = 0.0
			p.v = minf(p.v, V * 0.62)


func _track_items(previous: float, previous_x: float) -> void:
	var base := previous - fposmod(previous, L)
	for arc: Array in ARCS:
		if previous < base + arc[0] and p.s >= base + arc[0]:
			p.clean = true
		if previous < base + arc[1] and p.s >= base + arc[1] and p.clean and p.tea < 2:
			p.tea += 1
			if p.tea == 2:
				events.append("charge")
				if life <= 0.0:
					_message("滿杯！ 空白鍵", 0.82)
	if p.hit <= 0.0:
		var obstacle := _crossed_hazard(previous, p.s, previous_x, p.x)
		if not obstacle.is_empty():
			var direction := 1.0 if p.x >= obstacle[1] else -1.0
			_contact(direction, "obstacles")
			p.clean = false
			p.v *= 0.79
			_message("撞到施工錐！" if obstacle[2] == "cone" else ("撞到行李車！" if obstacle[2] == "cart" else "撞到攤車！"), 0.65, Color("#ffad87"))
	for pad: Array in PADS:
		if absf(p.s - base - pad[0]) < 3.4 and absf(p.x - pad[1]) < 0.235 and p.boostLock <= 0.0:
			p.boostLock = 0.65
			_boost(0.66)
			stats.pads += 1
			events.append("turbo")
			if life <= 0.0:
				_message("加速帶！", 0.44)


static func _crossed_hazard(previous: float, current: float, previous_x: float, current_x: float) -> Array:
	if current <= previous:
		return []
	var base := previous - fposmod(previous, L)
	for hazard: Array in HAZARDS:
		var spot: float = base + hazard[0]
		if previous < spot and current >= spot:
			var at_crossing := lerpf(previous_x, current_x, (spot - previous) / (current - previous))
			if absf(at_crossing - hazard[1]) < hazard[3]:
				return hazard
	return []


func _boost(duration: float) -> void:
	p.turbo = maxf(p.turbo, duration)
	p.v = maxf(p.v, minf(V * 1.19, p.v + 8.0))
	p.blink = 0.23


func _contact(direction: float, kind: String) -> void:
	var wall := kind == "wall"
	p.vx = direction * (0.94 if wall else 0.83)
	p.v *= 0.64 if wall else 0.82
	p.turbo = 0.0
	p.shake = 0.28 if wall else 0.17
	p.hit = 0.54
	p.drift = 0.0
	p.charge = 0.0
	stats[kind] += 1
	_message("擦到護欄" if wall else "擦車！", 0.55 if wall else 0.42, Color("#ffad87"))
	events.append("bump")


func _update_opponents(active_time: float) -> void:
	var prior_rank := position
	position = 1
	var near := 0.0
	for bot: Dictionary in bots:
		_drive_bot(bot, active_time)
		var gap: float = bot.s - p.s
		var dx: float = p.x - bot.x
		near = maxf(near, clampf(1.0 - absf(gap) / 12.0, 0.0, 1.0))
		if gap > 0.0:
			position += 1
		if bot.time == null and absf(gap) < 1.75 and absf(dx) < 0.181 and p.hit <= 0.0 and bot.hit <= 0.0:
			var direction := 1.0 if dx > 0.0 else -1.0
			if absf(p.x) > 0.78:
				direction = -signf(p.x)
			p.x = clampf(bot.x + direction * 0.19, -0.944, 0.944)
			bot.hit = 0.83
			bot.v *= 0.87
			_contact(direction, "hit")
	p.skid = near
	if position < prior_rank and p.passCD <= 0.0:
		stats.passes += prior_rank - position
		p.passCD = 0.54
		events.append("pass")


func _drive_bot(bot: Dictionary, dt: float) -> void:
	if bot.time != null:
		bot.s += bot.v * dt
		bot.lean = _ease(bot.lean, 0.0, 7.0, dt)
		return
	if clock < bot.delay:
		return
	var previous: float = bot.s
	var previous_x: float = bot.x
	var bend := curve(previous)
	var arc := next_arc(previous)
	var turn: float = clampf((36.0 - arc[0]) / 40.0, 0.0, 1.0) * clampf(arc[1] / 18.0, 0.0, 1.0)
	var target: float = bot.base * 0.88 + bend * 0.16
	if bot.id == 1:
		target = signf(arc[2]) * (0.59 - 1.03 * clampf((38.0 - arc[1]) / 26.0, 0.0, 1.0)) * turn
	target += 0.065 * sin(previous * 0.033 + bot.id)
	for other: Dictionary in bots:
		var gap: float = other.s - previous
		if gap > 0.0 and gap < 7.0 and absf(other.x - target) < 0.23:
			target += 0.29 if previous_x > other.x else -0.29
	target = _avoid_hazard(bot, target)

	var slowdown: float = (7.6 if arc[1] < 54.0 and arc[0] < 0.0 else 3.1) if bot.id == 1 else 6.5
	var pace: float = bot.top - slowdown * turn
	bot.brake = pace < bot.v + 0.2 and turn > 0.68
	bot.v = _ease(bot.v, pace, 1.04 if bot.v < 25.0 else 1.65, dt)
	bot.x = _ease(previous_x, clampf(target, -0.78, 0.78), 2.65, dt)
	bot.lean = _ease(bot.lean, clampf(bend * 0.73 + (target - previous_x) * 0.64, -1.0, 1.0), 7.0, dt)
	bot.s += bot.v * dt
	bot.hit = maxf(0.0, bot.hit - dt)
	var obstacle := _crossed_hazard(previous, bot.s, previous_x, bot.x)
	if not obstacle.is_empty():
		bot.hit = 0.83
		bot.brake = true
		bot.v *= 0.67
		bot.obstacles += 1
	if bot.s >= FINISH:
		var fraction: float = (FINISH - previous) / (bot.s - previous)
		bot.time = clock - dt + dt * fraction


func _avoid_hazard(bot: Dictionary, target: float) -> float:
	if bot.avoid_s >= bot.s:
		return bot.avoid_x
	var distance := fposmod(bot.s, L)
	for hazard: Array in HAZARDS:
		var gap: float = hazard[0] - distance
		if gap <= 0.0:
			continue
		var look_ahead: float = 30.0 + bot.v * 0.44 - bot.id * 2.5
		if gap > look_ahead:
			break
		var center: float = hazard[1]
		var room: float = hazard[3] + 0.19
		if absf(target - center) < room or absf(bot.x - center) < room:
			var left := center - room
			var right := center + room
			if right > 0.78 or (left >= -0.78 and bot.x <= center):
				bot.avoid_x = left
			else:
				bot.avoid_x = right
			bot.avoid_s = bot.s + gap
			return bot.avoid_x
		break
	return target


func _finish() -> void:
	position = 1
	var winner := clock
	for bot: Dictionary in bots:
		if bot.time != null and bot.time < clock - 1e-7:
			position += 1
			winner = minf(winner, bot.time)
	finish_gap = clock - winner
	mode = "finish"
	stats.laps.append(clock - stats.laps[0])
	events.append("win" if position == 1 else "finish")


static func _ease(from: float, to: float, rate: float, dt: float = TICK) -> float:
	return lerpf(from, to, 1.0 - exp(-rate * dt))
