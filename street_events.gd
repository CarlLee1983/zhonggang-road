extends RefCounted

const Station = preload("res://station.gd")

const ERRANDS := {
	7: ["寄物牌", "寄物牌的主人"],
	10: ["精品提袋", "雨中的提袋"],
	13: ["乘客的車票", "回家的月台"],
	16: ["電話聽筒", "報平安"],
	19: ["點餐單", "加辣的那份"],
	22: ["廣播錄音帶", "海風裡的點歌"],
	29: ["旅客行李", "遠行的箱子"],
	25: ["工作證", "趕上交班"],
}

var rewarded := false
var recipient_frame := 1
var pickup := Vector2.ZERO
var destination := Vector2.ZERO
var discovery := ""
var hint := ""
var calling := false
var call_number := false
var puppet := Vector2.ZERO
var puppet_hp := 0
var puppet_age := INF
var puppet_hurt := 0.0
var puppet_hit := false
var puppet_broken := false
var puppet_stop_pos := Vector2.ZERO
var raising := false
var bell := false
var since_bell := -1.0
var performance := 0
var _carrying := false
var _call_delay := 0.0
var _notice_time := 0.0
var _notice := ""
var _windup := 0.0
var _show_time := 0.0
var _clock_wave := -1
var _clock_street: Station
var _bandages_out := false


func begin_frame() -> void:
	rewarded = false
	puppet_hit = false
	puppet_broken = false
	puppet_stop_pos = Vector2.ZERO


func tick(dt: float, street: Station, hero, enemies: Array, cargo: Vector2, available := true) -> void:
	rewarded = false
	puppet_hurt = maxf(0.0, puppet_hurt - dt)
	call_number = false
	calling = false
	bell = false
	hint = ""
	destination = Vector2.ZERO
	if Station.is_district(street.stage):
		_errand(dt, street, hero, available)
		return
	if street.stage == Station.MUSEUM_PLAZA_STOP:
		if street.active:
			performance = 0
			_show_time = 0.0
			_clock(dt, street, hero, enemies)
			return
		if street.cleared == 9 and street.segment_left <= street.waves[7].at:
			_show(dt, street, hero)
			return
		if street.cleared == 12 and _clock_wave != 12:
			bell = true
			_clock_wave = 12
			if puppet != Vector2.ZERO:
				puppet_stop_pos = puppet
		_stop_clock()
		return

	if street.stage == 4 and (street.cleared > 6 or (street.cleared == 6 and street.active)):
		hint = "按 L 推空攤車撞敵" if cargo != Vector2.ZERO else ""
		pickup = Vector2.ZERO
		return
	if discovery != "":
		_notice_time = maxf(0.0, _notice_time - dt)
		if _notice_time > 0.0:
			hint = _notice
			if street.stage == 4:
				destination = Vector2(street.waves[3].at, 540)
		return
	if street.stage == 1:
		if street.cleared > 3 or (street.cleared == 3 and street.active):
			pickup = Vector2.ZERO
			return
		if street.cleared == 1 and cargo != Vector2.ZERO:
			hint = "按 L 推箱撞敵，找出代幣"
		if pickup != Vector2.ZERO:
			hint = "撿起代幣"
			if _near(hero, pickup):
				_carrying = true
				pickup = Vector2.ZERO
		if _carrying and street.cleared == 3:
			destination = Vector2(street.waves[1].at, 540)
			hint = "回電玩入口，看看老機台"
			if _near(hero, destination):
				_finish("阿凱的最高分", "阿凱的最高分　99900")

	elif street.stage == 4:
		if street.cleared < 4 or street.segment_left > street.waves[3].at:
			return
		destination = Vector2(street.waves[3].at, 540)
		if not _carrying:
			pickup = Vector2(street.waves[3].at + 240, 660)
			if not street.active:
				hint = "側巷有一號號碼牌"
			if _near(hero, pickup):
				_carrying = true
				pickup = Vector2.ZERO
		if street.cleared == 6:
			if _carrying:
				hint = "回亮燈的櫃台歸還一號"
				if _near(hero, destination):
					_finish("最後一號", "最後一號　攤主端出最後一份蚵仔煎", true)
					return
			calling = true
			_call_delay -= dt
			if _call_delay <= 0.0:
				call_number = true
				_call_delay = 4.0


func _errand(dt: float, street: Station, hero, available: bool) -> void:
	pickup = Vector2.ZERO
	var starts := Station.segment_starts(street.stage)
	var first: int = starts[1]
	var last: int = starts[2] - 1
	if street.active or street.cleared <= first or street.cleared > last:
		return
	var landmark: float = street.waves[first].at
	if street.cleared == last:
		destination = Vector2(landmark, 540)
	if discovery != "":
		_notice_time = maxf(0.0, _notice_time - dt)
		if _notice_time <= 0.0:
			destination = Vector2.ZERO
		else:
			recipient_frame = 2 if _notice_time > 2.4 else 3
			hint = _notice
		return
	var errand: Array = ERRANDS[street.stage]
	var item: String = errand[0]
	var ready: bool = available and hero.pose in ["idle", "walk"]
	if not _carrying:
		pickup = Vector2(landmark + 300, 660)
		if not ready or not _near(hero, pickup):
			hint = "%s撿%s" % [_direction(hero.pos, pickup), item]
			if street.cleared == last:
				hint += "，開戰前歸還"
			return
		_carrying = true
		pickup = Vector2.ZERO
	if street.cleared < last:
		hint = "已撿%s，往右再戰%d波" % [item, last - street.cleared]
	elif ready and _near(hero, destination):
		_finish(errand[1], "已歸還%s　+$30" % item, true)
		rewarded = true
		recipient_frame = 2
	else:
		hint = "帶著%s，%s歸還" % [item, _direction(hero.pos, destination)]


func _direction(feet: Vector2, point: Vector2) -> String:
	var move := ""
	if absf(point.x - feet.x) > 32:
		move += "左" if point.x < feet.x else "右"
	if absf(point.y - feet.y) > 32:
		move += "上" if point.y < feet.y else "下"
	return "往" + move if move != "" else "站穩後"


func _show(dt: float, street: Station, hero) -> void:
	destination = Vector2(street.waves[7].at + 220, 540)
	if puppet != Vector2.ZERO:
		_stop_clock()
	if since_bell >= 0.0:
		since_bell += dt
	if performance == 3:
		_notice_time = maxf(0.0, _notice_time - dt)
		if _notice_time > 0.0:
			hint = _notice
		return
	hint = "回展示窗，站定聽三次鐘聲"
	if not _near(hero, destination) or hero.pose != "idle":
		_stop_clock()
		performance = 0
		_show_time = 0.0
		return
	_show_time += dt
	raising = _show_time >= 0.35
	if _show_time >= 1.1:
		bell = true
		raising = false
		since_bell = 0.0
		_show_time = 0.0
		performance += 1
		if performance == 3:
			_finish("整點報時", "整點報時　報時木人向阿豪行禮", true)


func _near(hero, point: Vector2) -> bool:
	return hero.hp > 0 and hero.height == 0.0 and hero.pos.distance_to(point) <= 48.0


func _finish(title: String, notice: String, keep_destination := false) -> void:
	_notice_time = 3.0
	discovery = title
	_notice = notice
	hint = notice
	if not keep_destination:
		destination = Vector2.ZERO
	_carrying = false


func summon(street: Station, feet: Vector2) -> void:
	if puppet != Vector2.ZERO:
		return
	var side := 1 if feet.x + 220 <= street.enemy_right else -1
	_clock_street = street
	puppet = Vector2(feet.x + 220 * side, 600)
	puppet_age = 0.0
	puppet_hurt = 0.0
	puppet_hp = 24
	raising = true
	_windup = 0.9
	since_bell = -1.0


func hit(damage: int) -> void:
	if puppet_hp <= 0:
		return
	puppet_hit = true
	puppet_hurt = 0.16
	puppet_hp -= damage
	if puppet_hp <= 0:
		puppet_broken = true
		puppet_stop_pos = puppet
		# Cancel only this puppet’s waves before combat resolves projectile damage.
		if _clock_street != null:
			var shots := _clock_street.projectiles
			for i in range(shots.size() - 1, -1, -1):
				if shots[i].get("clockwork", false):
					shots.remove_at(i)
		_stop_clock()


func _stop_clock() -> void:
	_clock_street = null
	puppet = Vector2.ZERO
	puppet_hp = 0
	raising = false
	since_bell = -1.0


func _clock(dt: float, street: Station, hero, enemies: Array) -> void:
	if street.cleared not in [6, 8, 9, 11]:
		_stop_clock()
		return
	if street.cleared != 11 and _clock_wave != street.cleared:
		# The harmless exhibit at the end of wave nine has its own position and timer.
		_stop_clock()
		_bandages_out = false
		_clock_wave = street.cleared
		summon(street, hero.pos)
		if street.cleared == 8:
			raising = false
	if puppet == Vector2.ZERO:
		return
	puppet_age += dt
	if since_bell >= 0:
		since_bell += dt
	if not raising:
		if since_bell >= 0 and since_bell < 3.0:
			return
		for enemy in enemies:
			if enemy.street_move in ["gears", "gear_finish"] and enemy.pose in ["warn", "punch"]:
				return
			if enemy._style == "mummy":
				if enemy.pose == "punch":
					_bandages_out = true
				if enemy.pose in ["warn", "punch"] or not _bandages_out:
					return
		raising = true
		_windup = 0.9
		_bandages_out = false
	hint = "木人抬槌，聽鐘聲起跳"
	_windup -= dt
	if _windup > 0.0:
		return
	hint = ""
	raising = false
	since_bell = 0.0
	bell = true
	for direction in [-1, 1]:
		street.projectiles.append({"pos": puppet, "direction": direction,
			"remaining": Station.QUAKE_REACH, "quake": true, "clockwork": true})
