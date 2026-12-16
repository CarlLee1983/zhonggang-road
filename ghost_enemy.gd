extends RefCounted

const NAMES := ["第 37 號乘客", "阿豪鏡像", "霓虹舞王", "第 37 號乘客", "幽靈船長", "台中城之怨"]
const HEALTH := [120, 150, 180, 210, 500, 620]
const SHEETS := ["port_passenger", "hero-actions", "plaza_dancer", "port_passenger", "captain", "wrath"]
const IDLE := [1, 8, 0, 1, 1, 2]
const FALL := [5, 13, 11, 5, 8, 8]
# Frames, seconds of warning / contact / recovery, reach, lane radius, advance, damage.
const MOVES := [
	[["俯衝", [2, 3, 4, 5], 0.84, 0.42, 1.15, 124, 33, 188, 10]],
	[["鏡像直拳", [8, 9, 10, 8], 0.56, 0.20, 0.80, 112, 30, 54, 11]],
	[["滑踢", [5, 6, 7, 9], 0.84, 0.56, 1.05, 135, 41, 236, 13]],
	[["俯衝", [2, 3, 4, 5], 0.68, 0.38, 0.80, 124, 36, 235, 13],
	 ["近身俯衝", [2, 3, 4, 5], 0.53, 0.26, 1.05, 124, 46, 60, 14]],
	[["潮汐拳", [2, 3, 4, 5], 1.16, 0.36, 0.96, 190, 34, 156, 15],
	 ["砸舵", [6, 6, 7, 5], 0.84, 0.42, 1.35, 174, 56, 54, 19]],
	[["鐵拳", [3, 3, 4, 5], 0.60, 0.40, 0.94, 222, 34, 154, 16],
	 ["重砸", [6, 6, 7, 5], 0.78, 0.46, 1.40, 190, 59, 58, 20]],
]

const ECHO_KEYS := ["museum_boss", "city_family", "black_swan", "traffic_beast",
		"tunghai_cow", "dadu_wind", "wuqi_aunt", "port_titan"]
const ECHOES := [
	["暴龍零號・突進", [2, 12, 13, 14], 0.80, 0.32, 0.32, 204, 34, 245, 9],
	["七期超跑少爺・飛踢", [1, 2, 4, 5], 0.80, 0.32, 0.32, 135, 32, 212, 8],
	["黑天鵝王・直啄", [0, 6, 7, 8], 0.80, 0.32, 0.32, 236, 28, 110, 9],
	["中港路大塞獸・重砸", [2, 4, 5, 3], 0.80, 0.32, 0.32, 186, 56, 74, 11],
	["乳牛學長・衝鋒", [1, 5, 6, 7], 0.80, 0.32, 0.32, 144, 38, 270, 9],
	["大肚山風神・芭蕉扇橫掃", [1, 2, 3, 4], 0.80, 0.32, 0.32, 230, 48, 108, 9],
	["海產阿姨・鮪魚橫掃", [1, 2, 3, 0], 0.80, 0.32, 0.32, 215, 50, 106, 10],
	["機械巨神・雙拳重砸", [2, 6, 7, 1], 0.80, 0.32, 0.32, 210, 59, 74, 12],
]
enum { NAME, FRAMES, WARN, CONTACT, REST, REACH, LANE, ADVANCE, DAMAGE }

var key: String
var frame: int
var hint := ""
var title: String
var direction := -1

var _room: int
var _move := 0
var _echo := -1
var _phase := "approach"
var _time := 0.0
var _spent := false
var _target := Vector2.ZERO
var _windup_x := 0.0


func _init(room: int) -> void:
	_room = room
	title = NAMES[room]
	key = SHEETS[room]
	if room >= 4:
		_phase = "intro"
	else:
		frame = IDLE[room]


func in_intro() -> bool:
	return _phase == "intro"


func skip_intro() -> void:
	if not in_intro():
		return
	_phase = "approach"
	_time = 0.0
	frame = IDLE[_room]


func health() -> int:
	return HEALTH[_room]


func step(enemy, hero, dt: float) -> int:
	if _room == 5 and _echo == -1 and enemy.hp * 2 <= health():
		interrupt(enemy)
		_echo = 0
	var replay := _echo >= 0 and _echo < ECHOES.size()
	var attack: Array = ECHOES[_echo] if replay else MOVES[_room][_move]
	var frames: Array = attack[FRAMES]
	_time += dt
	match _phase:
		"intro":
			if _room == 5 and _time >= 1.36:
				frame = 1
			if _time >= (2.20 if _room == 5 else 0.96):
				skip_intro()
		"approach":
			var delta: Vector2 = hero.pos - enemy.pos
			direction = -1 if delta.x < 0 else 1
			enemy.facing = direction
			enemy.pose = "walk"
			frame = IDLE[_room]
			if _room == 2:
				frame = 1 + floori(_time * 6) % 4
			var far: bool = absf(delta.x) > attack[REACH] + attack[ADVANCE] - 24 or absf(delta.y) > 10
			if not replay and far:
				if _room == 1:
					key = "hero-run"
					frame = floori(_time / 0.12) % 8
				enemy.pos = enemy.pos.move_toward(hero.pos, dt * 208)
				return 0
			_target = hero.pos
			_target.x = enemy.pos.x + direction * clampf(absf(delta.x) - 89, 0, attack[ADVANCE])
			if _room >= 4:
				var reach := clampf(attack[REACH] - 20.0, 115, 150) if replay else 112.0
				var gap := minf(245, reach + attack[ADVANCE]) if replay else 176.0
				# When pinned against the edge, step past the hero to the open side.
				if hero.pos.x - direction * gap < 70 or hero.pos.x - direction * gap > 1200:
					direction = -direction
					enemy.facing = direction
				_windup_x = hero.pos.x - direction * gap
				# Keep the fixed windup long enough for the remaining crossing.
				if absf(_windup_x - enemy.pos.x) > 320.0:
					enemy.pos.x = move_toward(enemy.pos.x, _windup_x, 960 * dt)
					return 0
				_target.x = hero.pos.x - direction * reach
			key = ECHO_KEYS[_echo] if replay else SHEETS[_room]
			_phase = "warn"
			_time = 0.0
			_spent = false
			hint = attack[NAME] + "　上下閃開"
			if replay:
				hint = "中港路走一遍　第%d章 " % (_echo + 1) + hint
			enemy.pose = "warn"
			frame = frames[0]
		"warn", "active":
			# Each echo steps into the hero's lane before planting its feet for the second pose.
			if _room >= 4 and _time < 0.36:
				enemy.pos.x = move_toward(enemy.pos.x, _windup_x, 960 * dt)
				if replay:
					enemy.pos.y = move_toward(enemy.pos.y, _target.y, 410 * dt)
			if _time < attack[WARN]:
				frame = frames[0] if _time < attack[WARN] * 0.45 else frames[1]
				return 0
			_phase = "active"
			frame = frames[2]
			enemy.pose = "punch"
			var elapsed: float = _time - attack[WARN]
			enemy.pos.x = move_toward(enemy.pos.x, _target.x, dt * attack[ADVANCE] / attack[CONTACT])
			if _room == 2 and elapsed >= 0.32:
				frame = 8
			if elapsed >= attack[CONTACT]:
				hint = ""
				frame = frames[3]
				_phase = "recover"
				_time = 0.0
				enemy.pose = "idle"
				return 0
			var offset: Vector2 = hero.pos - enemy.pos
			var forward := offset.x * direction
			if not _spent and hero.height < 54 and absf(offset.y) <= attack[LANE] and forward >= -20 and forward <= attack[REACH]:
				_spent = true
				return attack[DAMAGE]
		"recover":
			if _time >= attack[REST]:
				if replay:
					_echo += 1
					key = SHEETS[_room]
					frame = IDLE[_room]
				else:
					_move = (_move + 1) % MOVES[_room].size()
				_phase = "approach"
				_time = 0.0
	return 0


func damage_taken(damage: int, hp: int) -> int:
	if _room == 5 and _echo < ECHOES.size():
		return mini(damage, maxi(0, hp - 1))
	return damage


func interrupt(enemy) -> void:
	if _phase == "recover" and _echo >= 0 and _echo < ECHOES.size():
		_echo += 1
	key = SHEETS[_room]
	enemy.pose = "idle"
	hint = ""
	_phase = "approach"
	_time = 0.0
	frame = IDLE[_room]


func defeat() -> void:
	hint = ""
	key = SHEETS[_room]
	frame = FALL[_room]
