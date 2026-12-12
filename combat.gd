extends RefCounted

const Route = preload("res://route.gd")
const Station = preload("res://station.gd")
const MarketBoss = preload("res://market_boss.gd")

const HERO_SPEED: float = 345.0
const EXIT_X: float = 1260.0
const HERO_BASE_HP: int = 100
const WAVE_CASH := 60
const WAVE_HEAL := 5
const STREET_CLEAR_CASH := 120
const STREET_CLEAR_HEAL := 10
const MENU := [
	{"name": "珍珠奶茶", "price": 90, "description": "最多回復 40 HP"},
	{"name": "雞排便當", "price": 240, "description": "上限 +15 並回滿・每章一次"},
	{"name": "辣味鹽酥雞", "price": 320, "description": "攻擊 +3・每章一次"},
	{"name": "大腸包小腸", "price": 150, "description": "下場減傷 20%・本站一次"},
	{"name": "台中太陽餅", "price": 180, "description": "下場攻擊 +20%・本站一次"},
]

# Each wave lists starting feet, HP, sprite kind, and attack style.
const WAVES := {
	1: [
		[Vector2(675, 572), 48, 2, "classic"], [Vector2(875, 627), 58, 1, "classic"],
		[Vector2(1070, 593), 66, 2, "classic"],
	],
	4: [
		[Vector2(795, 575), 58, 1, "dart"], [Vector2(970, 635), 70, 2, "sweep"],
		[Vector2(1135, 612), 55, 1, "dart"],
	],
	7: [
		[Vector2(680, 660), 73, 2, "guard"], [Vector2(815, 550), 65, 1, "dart"],
		[Vector2(1080, 600), 80, 2, "sweep"],
	],
	10: [
		[Vector2(745, 600), 76, 1, "box"], [Vector2(856, 660), 82, 2, "guard"],
		[Vector2(1085, 546), 78, 2, "sweep"],
	],
	13: [
		[Vector2(155, 542), 66, 1, "dart"], [Vector2(670, 640), 86, 2, "guard"],
		[Vector2(1030, 584), 82, 1, "box"],
	],
	16: [
		[Vector2(720, 551), 86, 2, "sweep"], [Vector2(780, 657), 86, 2, "sweep"],
		[Vector2(1085, 608), 72, 1, "dart"],
	],
	19: [
		[Vector2(149, 660), 73, 1, "box"], [Vector2(810, 548), 97, 2, "guard"],
		[Vector2(1070, 646), 88, 2, "sweep"],
	],
	22: [
		[Vector2(770, 565), 82, 1, "dart"], [Vector2(942, 586), 85, 1, "box"],
		[Vector2(1142, 648), 101, 2, "guard"],
	],
	25: [
		[Vector2(114, 600), 82, 1, "box"], [Vector2(785, 660), 96, 2, "sweep"],
		[Vector2(920, 542), 104, 2, "guard"], [Vector2(1155, 607), 84, 1, "dart"],
	],
}
const STREET_ATTACKS := {
	"dart":  {"speed": 205.0, "trigger": 67.0, "lane": 26.0, "reach": 97.0,  "warn": 0.35, "rest": 0.80, "damage": 8},
	"box":   {"speed": 175.0, "trigger": 81.0, "lane": 31.0, "reach": 119.0, "warn": 0.40, "rest": 0.72, "damage": 9},
	"sweep": {"speed": 148.0, "trigger": 99.0, "lane": 47.0, "reach": 143.0, "warn": 0.49, "rest": 1.04, "damage": 10},
	"guard": {"speed": 119.0, "trigger": 72.0, "lane": 34.0, "reach": 111.0, "warn": 0.53, "rest": 0.95, "damage": 13},
}
const BOSSES := {
	6:  {"hp": 246, "opening": "slam", "enraged": "charge"},
	9:  {"hp": 256, "opening": "jab", "enraged": "sweep"},
	12: {"hp": 276, "opening": "charge", "enraged": "jab"},
	15: {"hp": 294, "opening": "sweep", "enraged": "slam"},
	18: {"hp": 312, "opening": "jab", "enraged": "charge"},
	21: {"hp": 332, "opening": "rush", "enraged": "sweep"},
	24: {"hp": 350, "opening": "sweep", "enraged": "rush"},
	27: {"hp": 384, "opening": "slam", "enraged": "rush"},
}
const BOSS_ATTACKS := {
	"slam":       {"pose": "punch", "speed": 142.0, "trigger": 128.0, "lane": 54.0, "reach": 164.0, "warn": 0.57, "rest": 1.66, "damage": 21, "dash": 0.0},
	"jab":        {"pose": "punch", "speed": 188.0, "trigger": 111.0, "lane": 25.0, "reach": 138.0, "warn": 0.38, "rest": 1.21, "damage": 15, "dash": 0.0},
	"sweep":      {"pose": "kick",  "speed": 158.0, "trigger": 144.0, "lane": 56.0, "reach": 190.0, "warn": 0.52, "rest": 1.55, "damage": 18, "dash": 0.0},
	"charge":     {"pose": "kick",  "speed": 205.0, "trigger": 170.0, "lane": 23.0, "reach": 128.0, "warn": 0.50, "rest": 1.66, "damage": 19, "dash": 74.0},
	"rush":       {"pose": "punch", "speed": 212.0, "trigger": 150.0, "lane": 38.0, "reach": 136.0, "warn": 0.44, "rest": 1.47, "damage": 17, "dash": 47.0},
}

class Fighter extends RefCounted:
	var pos: Vector2
	var hp: int
	var max_hp: int
	var kind: int
	var facing: int
	var pose: String = "idle"
	var height: float = 0.0
	var invuln: float = 0.0
	var _pose_time: float = 0.0
	var _recovery: float = 0.0
	var _style: String = ""
	var _visible_time := 0.0
	var _offscreen_time := 0.0
	var _charge_hit := false
	var _charge_dodged := false

	func _init(feet: Vector2, health: int, fighter_kind: int, direction: int, style: String = "") -> void:
		pos = feet
		hp = health
		max_hp = health
		kind = fighter_kind
		facing = direction
		_style = style

var market: MarketBoss
var hero: Fighter
var enemies: Array[Fighter] = []
var stage: int
var station: Station
var _station_entry: Dictionary = {}
var cash: int
var state: String
var started: bool
var attack_count := 0
var attack_bonus := 0
var supply_attack_scale := 1.0
var supply_damage_scale := 1.0
var checkpoint_stage := 0
var _checkpoint: Dictionary = {}
var _boss_entry: Dictionary = {}
var _boss_failures := 0
var boss_assisted := false
var _meal_chapter := 0
var _snack_chapter := 0
var _jump_velocity: float


func _init() -> void:
	reset()


func reset() -> void:
	stage = 0
	cash = 0
	started = false
	attack_count = 0
	attack_bonus = 0
	supply_attack_scale = 1.0
	supply_damage_scale = 1.0
	checkpoint_stage = 0
	_checkpoint.clear()
	_boss_entry.clear()
	_boss_failures = 0
	boss_assisted = false
	_meal_chapter = 0
	_snack_chapter = 0
	hero = Fighter.new(Vector2(300.0, 600.0), HERO_BASE_HP, 0, 1)
	_load_encounter()


func _load_encounter(street_retry := false) -> void:
	var stop: Dictionary = Route.STOPS[stage]
	state = "rest" if stop.type == "rest" else "fight"
	enemies.clear()
	market = null
	hero.pos = Vector2(300.0, 600.0)
	hero.facing = 1
	hero.pose = "idle"
	hero.height = 0.0
	hero.invuln = 0.0
	hero._pose_time = 0.0
	hero._recovery = 0.0
	_jump_velocity = 0.0

	if street_retry:
		station.restart()
		return
	station = null
	_station_entry.clear()
	if stage == 0:
		station = Station.new()
	elif stop.type == "fight":
		for spawn: Array in WAVES[stage]:
			var direction := 1 if spawn[0].x < hero.pos.x else -1
			enemies.append(Fighter.new(spawn[0], spawn[1], spawn[2], direction, spawn[3]))
	elif stop.type == "boss" and stage == 3:
		market = MarketBoss.new()
		enemies.append(Fighter.new(Vector2(1035, 600), 300, 3, -1))
	elif stop.type == "boss":
		enemies.append(Fighter.new(Vector2(1035, 600), BOSSES[stage].hp, 3, -1))


func step(dt: float, move: Vector2, punch: bool, kick: bool, jump: bool, visible_left: float = -1.0) -> void:
	if dt <= 0.0 or state == "lost" or state == "won":
		return
	if not started:
		if move == Vector2.ZERO and not punch and not kick and not jump:
			return
		started = true

	if station != null and _station_entry.is_empty():
		_station_entry = {
			"cash": cash, "hp": hero.hp, "max_hp": hero.max_hp, "attack_bonus": attack_bonus,
			"supply_attack_scale": supply_attack_scale, "supply_damage_scale": supply_damage_scale,
		}
	var before_x := hero.pos.x
	_step_hero(dt, move.limit_length(), punch, kick, jump)
	if station != null:
		station.tick(dt, before_x, hero.pos.x)
		var left := Station.camera_target(hero.pos.x) if visible_left < 0 else visible_left
		_step_station(dt, left)
	if state == "clear" or state == "rest":
		var exit_x := Station.EXIT_X if station != null else EXIT_X
		if hero.pos.x >= exit_x and move.x > 0.0:
			if station != null:
				station.finish("exit")
			var leaving_boss: bool = Route.STOPS[stage].type == "boss"
			if state == "clear":
				supply_attack_scale = 1.0
				supply_damage_scale = 1.0
			stage += 1
			if leaving_boss:
				_boss_entry.clear()
				_boss_failures = 0
			_load_encounter()
			if Route.STOPS[stage].type == "boss":
				_boss_entry = _progress_snapshot()
			if state == "rest":
				hero.hp = maxi(hero.hp, ceili(hero.max_hp * 0.7))
				checkpoint_stage = stage
				_checkpoint = _progress_snapshot()
		return

	if station != null:
		return

	if enemies.is_empty():
		if Route.STOPS[stage].type == "boss":
			cash += 300
			hero.hp = mini(hero.max_hp, hero.hp + 30)
			boss_assisted = false
			supply_attack_scale = 1.0
			supply_damage_scale = 1.0
		state = "won" if stage == Route.STOPS.size() - 1 else "clear"
		return

	for enemy: Fighter in enemies:
		_step_enemy(enemy, dt)
		if hero.hp == 0:
			state = "lost"
			if Route.STOPS[stage].type == "boss":
				_boss_failures += 1
			return


func purchase_blocker(index: int) -> String:
	if state != "rest":
		return "補給站才有販售"
	if index < 0 or index >= MENU.size():
		return "沒有這項餐點"
	var chapter: int = Route.STOPS[stage].chapter
	match index:
		0:
			if hero.hp == hero.max_hp:
				return "生命值已滿"
		1:
			if _meal_chapter == chapter:
				return "本章已購買"
		2:
			if _snack_chapter == chapter:
				return "本章已購買"
		3:
			if supply_damage_scale < 1.0:
				return "本站已購買"
		4:
			if supply_attack_scale > 1.0:
				return "本站已購買"
	if cash < MENU[index].price:
		return "現金不足"
	return ""


func buy(index: int) -> String:
	var blocker := purchase_blocker(index)
	if not blocker.is_empty():
		return blocker
	var item: Dictionary = MENU[index]
	var chapter: int = Route.STOPS[stage].chapter
	match index:
		0:
			hero.hp = mini(hero.hp + 40, hero.max_hp)
		1:
			_meal_chapter = chapter
			hero.max_hp += 15
			hero.hp = hero.max_hp
		2:
			_snack_chapter = chapter
			attack_bonus += 3
		3:
			supply_damage_scale = 0.8
		4:
			supply_attack_scale = 1.2
	cash -= item.price
	return "已購買 %s" % item.name


func _progress_snapshot() -> Dictionary:
	return {
		"cash": cash, "hp": hero.hp, "max_hp": hero.max_hp, "attack_bonus": attack_bonus,
		"meal_chapter": _meal_chapter, "snack_chapter": _snack_chapter,
		"supply_attack_scale": supply_attack_scale, "supply_damage_scale": supply_damage_scale,
	}


func _restore_progress(progress: Dictionary) -> void:
	cash = progress.cash
	hero.hp = progress.hp
	hero.max_hp = progress.max_hp
	attack_bonus = progress.attack_bonus
	_meal_chapter = progress.meal_chapter
	_snack_chapter = progress.snack_chapter
	supply_attack_scale = progress.supply_attack_scale
	supply_damage_scale = progress.supply_damage_scale


func can_retry_boss() -> bool:
	return state == "lost" and Route.STOPS[stage].type == "boss"


func can_accept_boss_assistance() -> bool:
	return can_retry_boss() and _boss_failures >= 3 and not boss_assisted


func retry_boss(with_assistance := false) -> void:
	if not can_retry_boss() or (with_assistance and not can_accept_boss_assistance()):
		return
	boss_assisted = boss_assisted or with_assistance
	_restore_progress(_boss_entry)
	if boss_assisted:
		hero.hp = hero.max_hp
	_load_encounter()


func can_accept_street_assistance() -> bool:
	return state == "lost" and station != null and station.attempt >= 3 and not station.assisted


func retry_checkpoint(with_assistance := false) -> void:
	if state != "lost" or (with_assistance and not can_accept_street_assistance()):
		return
	if station != null:
		station.assisted = station.assisted or with_assistance
		cash = _station_entry.cash
		hero.max_hp = _station_entry.max_hp
		hero.hp = hero.max_hp if station.assisted else maxi(_station_entry.hp, ceili(hero.max_hp * 0.7))
		attack_bonus = _station_entry.attack_bonus
		supply_attack_scale = _station_entry.supply_attack_scale
		supply_damage_scale = _station_entry.supply_damage_scale
		_load_encounter(true)
		return
	if checkpoint_stage == 0:
		reset()
		return
	stage = checkpoint_stage
	_restore_progress(_checkpoint)
	hero.hp = hero.max_hp
	_load_encounter()


func can_attack() -> bool:
	return state != "rest" and hero._pose_time == 0 and hero._recovery == 0


func can_jump() -> bool:
	return hero.height == 0 and hero._pose_time == 0


func _step_hero(dt: float, move: Vector2, punch: bool, kick: bool, jump: bool) -> void:
	_tick_fighter(hero, dt)
	if hero.pose in ["hurt", "knocked_down"] and hero._pose_time > 0.0:
		move = Vector2.ZERO

	if jump and can_jump():
		_jump_velocity = 475.0
	if hero.height > 0.0 or _jump_velocity > 0.0:
		hero.height = maxf(0.0, hero.height + _jump_velocity * dt)
		_jump_velocity -= 1460.0 * dt

	if absf(move.x) > 0.01:
		hero.facing = 1 if move.x > 0.0 else -1
	var speed: float = HERO_SPEED if hero._pose_time == 0.0 else HERO_SPEED * 0.55
	var travel := Vector2(move.x, move.y * 0.55) * speed * dt
	hero.pos = _bounds(hero.pos + travel)
	if station != null:
		hero.pos.x = minf(hero.pos.x, station.forward_limit())

	if hero._pose_time == 0.0:
		hero.pose = "walk" if move != Vector2.ZERO else "idle"
		if hero.height > 0.0:
			hero.pose = "jump"
		if can_attack() and (punch or kick):
			_hero_attack(kick)


func _hero_attack(kick: bool) -> void:
	attack_count += 1
	hero.pose = "kick" if kick else "punch"
	hero._pose_time = 0.23 if kick else 0.17
	hero._recovery = 0.42 if kick else 0.26
	var attack_range: float = 165.0 if kick else 145.0
	var lane: float = 51.0 if kick else 42.0
	var damage := roundi(((24 if kick else 15) + attack_bonus) * supply_attack_scale)

	for index in range(enemies.size() - 1, -1, -1):
		var enemy: Fighter = enemies[index]
		if not _in_reach(hero, enemy, attack_range, lane):
			continue
		if enemy.kind == 3:
			# Keep the announced strike active even when the boss takes damage.
			var dealt := market.damage_taken(damage) if market != null else damage
			enemy.hp = maxi(0, enemy.hp - dealt)
		else:
			var knockback := (62.0 if kick else 10.0) if station != null else (29.0 if kick else 18.0)
			_receive_hit(enemy, damage, knockback, hero.facing, 0.0)
		if enemy.hp == 0:
			if station != null:
				enemy.pose = "defeated"
			elif enemy.kind != 3:
				cash += 100 if enemy.kind == 1 else 150
			enemies.remove_at(index)


func _step_station(dt: float, visible_left: float) -> void:
	if station.arrive(hero.pos.x):
		for spawn: Array in Station.WAVES[station.cleared].foes:
			enemies.append(Fighter.new(spawn[0], spawn[1], spawn[2], -1))
		return
	if not station.active:
		return
	if enemies.is_empty():
		station.clear_wave()
		cash += WAVE_CASH
		hero.hp = mini(hero.max_hp, hero.hp + WAVE_HEAL)
		if station.cleared == Station.WAVES.size():
			cash += STREET_CLEAR_CASH
			hero.hp = mini(hero.max_hp, hero.hp + STREET_CLEAR_HEAL)
			station.assisted = false
			state = "clear"
		return

	var attack_slots := Station.ATTACK_LIMIT
	for enemy: Fighter in enemies:
		if enemy.pose in ["warn", "punch", "charge"]:
			attack_slots -= 1
	for enemy: Fighter in enemies:
		if _step_station_enemy(enemy, dt, visible_left, attack_slots > 0):
			attack_slots -= 1
		if hero.hp == 0:
			state = "lost"
			station.finish("failed")
			return


func _step_station_enemy(enemy: Fighter, dt: float, left: float, may_attack: bool) -> bool:
	var pose_remaining := enemy._pose_time
	_tick_fighter(enemy, dt)
	var in_view := enemy.pos.x >= left + 54.0 and enemy.pos.x <= left + Station.VIEW_WIDTH - 54.0
	enemy._visible_time = enemy._visible_time + dt if in_view else 0.0
	enemy._offscreen_time = 0.0 if in_view else enemy._offscreen_time + dt
	var cart := enemy.kind == Station.CART_KIND
	if enemy.pose == "charge":
		_step_cart_charge(enemy, minf(dt, pose_remaining))
		return false
	if enemy._pose_time > 0.0:
		return false
	if enemy.pose == "warn":
		# Losing the screen during a tell cancels the strike and restarts entry protection.
		if not in_view:
			enemy.pose = "walk"
			return false
		if cart:
			enemy.pose = "charge"
			enemy._pose_time = Station.CART_CHARGE_TIME
			enemy._charge_hit = false
			enemy._charge_dodged = false
		else:
			enemy.pose = "punch"
			enemy._pose_time = 0.22
			enemy._recovery = 0.95
			if hero.invuln == 0.0 and hero.height < 28.0 and _in_reach(enemy, hero, Station.MELEE_REACH, Station.MELEE_LANE):
				_station_hit(8 if enemy.kind == 1 else 11, enemy.facing, false)
		return false

	if enemy._offscreen_time >= 5.0:
		var edge := minf(left + Station.VIEW_WIDTH - 80.0, Station.ENEMY_RIGHT)
		if edge - hero.pos.x >= 180.0:
			enemy.pos = Vector2(edge, enemy.pos.y)
			enemy._offscreen_time = 0.0
			enemy._visible_time = 0.0
			enemy.pose = "walk"
			return false

	var offset := hero.pos - enemy.pos
	if absf(offset.x) > 4.0:
		enemy.facing = 1 if offset.x > 0.0 else -1
	var trigger_x := 195.0 if cart else 80.0
	var trigger_y := Station.CART_LANE if cart else 29.0
	if absf(offset.x) <= trigger_x and absf(offset.y) <= trigger_y:
		enemy.pose = "idle"
		if may_attack and enemy._visible_time >= Station.ENTRY_PROTECTION and enemy._recovery == 0.0:
			enemy.pose = "warn"
			enemy._pose_time = Station.CART_WARN if cart else Station.MELEE_WARN
			return true
		return false

	var distance := 152.0 if cart else 61.0
	var target := Vector2(hero.pos.x - enemy.facing * distance, hero.pos.y)
	var speed := 206.0 if cart else (154.0 if enemy.kind == 1 else 169.0)
	if enemy._offscreen_time >= 3.0:
		# The street has no navigation obstacles. Drop lane positioning and take
		# the direct route back to the visible combat space.
		target = hero.pos
		speed = maxf(speed, 250.0)
	enemy.pos = _bounds(enemy.pos.move_toward(target, speed * dt))
	enemy.pose = "walk"
	return false


func _step_cart_charge(enemy: Fighter, dt: float) -> void:
	var before_x := enemy.pos.x
	enemy.pos = _bounds(enemy.pos + Vector2(enemy.facing * Station.CART_CHARGE_SPEED * dt, 0))
	var min_x := minf(before_x, enemy.pos.x) - Station.CART_HALF_WIDTH
	var max_x := maxf(before_x, enemy.pos.x) + Station.CART_HALF_WIDTH
	if not enemy._charge_hit and hero.pos.x >= min_x and hero.pos.x <= max_x:
		if hero.height >= 28.0 or absf(hero.pos.y - enemy.pos.y) > Station.CART_LANE:
			enemy._charge_dodged = true
		elif hero.invuln == 0.0:
			enemy._charge_hit = true
			_station_hit(18, enemy.facing, true)
	if enemy._pose_time == 0.0:
		enemy.pose = "idle"
		enemy._recovery = 1.1


func _station_hit(damage: int, direction: int, heavy: bool) -> void:
	_receive_hit(hero, damage, 48.0 if heavy else 26.0, direction, 1.68 if heavy else 0.75)
	hero.pos.x = minf(hero.pos.x, station.forward_limit())
	if heavy:
		hero.pose = "knocked_down"
		hero._pose_time = 0.48


func _step_enemy(enemy: Fighter, dt: float) -> void:
	_tick_fighter(enemy, dt)
	if enemy._pose_time > 0.0:
		return
	if enemy.kind == 3:
		if market != null:
			var damage := market.step(enemy, hero, dt)
			if damage > 0:
				_receive_hit(hero, damage, 24.0, market.direction, 0.75)
			return
		_step_boss(enemy, dt)
		return

	var classic := enemy._style == "classic"
	var attack: Dictionary = STREET_ATTACKS.get(enemy._style, {})
	var lane: float = attack.get("lane", 29.0)
	if enemy.pose == "warn":
		enemy.pose = "punch" if enemy.kind == 1 else "kick"
		enemy._pose_time = 0.22
		enemy._recovery = attack.get("rest", 0.95 if stage == 0 else 0.75)
		if hero.invuln == 0.0 and hero.height < 28.0 and _in_reach(enemy, hero, attack.get("reach", 112.0), lane + 7.0):
			var damage: int = attack.get("damage", 8 if enemy.kind == 1 else 11)
			var bonus: int = 2 * stage if classic else floori(Route.STOPS[stage].chapter * 0.5)
			_receive_hit(hero, damage + bonus, 33.0, enemy.facing, 0.73)
		return

	var offset: Vector2 = hero.pos - enemy.pos
	if absf(offset.x) > 4.0:
		enemy.facing = 1 if offset.x > 0.0 else -1
	if absf(offset.x) <= attack.get("trigger", 77.0) and absf(offset.y) <= lane:
		enemy.pose = "idle"
		if enemy._recovery == 0.0:
			enemy.pose = "warn"
			enemy._pose_time = attack.get("warn", 0.47 if stage == 0 else 0.38)
		return

	var target := Vector2(hero.pos.x - enemy.facing * 58.0, hero.pos.y)
	var classic_speed: float = (133.0 if enemy.kind == 1 else 156.0) + 13.0 * stage
	var speed: float = attack.get("speed", classic_speed)
	enemy.pos = _bounds(enemy.pos.move_toward(target, speed * dt))
	enemy.pose = "walk"


func _step_boss(boss: Fighter, dt: float) -> void:
	var enraged: bool = boss.hp * 2 < boss.max_hp
	var encounter: Dictionary = BOSSES[stage]
	var pattern: String = encounter.enraged if enraged else encounter.opening
	if boss.pose == "warn":
		# Resolve the move that was announced even when a hit changes phase mid-windup.
		var strike: Dictionary = BOSS_ATTACKS[boss._style]
		boss.pose = strike.pose
		boss._pose_time = 0.33
		boss._recovery = strike.rest - (0.36 if enraged else 0.0)
		var forward := (hero.pos.x - boss.pos.x) * boss.facing
		if strike.dash > 0.0 and absf(hero.pos.y - boss.pos.y) <= strike.lane + 14.0:
			var dash := clampf(forward - 68.0, 0.0, strike.dash)
			boss.pos = _bounds(boss.pos + Vector2(boss.facing * dash, 0.0))
		if hero.invuln == 0.0 and hero.height < 28.0 and _in_reach(boss, hero, strike.reach, strike.lane + 14.0):
			var damage: int = strike.damage + (5 if enraged else 0)
			_receive_hit(hero, damage, 24.0, boss.facing, 0.83)
		return

	var attack: Dictionary = BOSS_ATTACKS[pattern]
	var offset: Vector2 = hero.pos - boss.pos
	if absf(offset.x) > 4.0:
		boss.facing = 1 if offset.x > 0.0 else -1
	if absf(offset.x) <= attack.trigger and absf(offset.y) <= attack.lane:
		boss.pose = "idle"
		if boss._recovery == 0.0:
			boss.pose = "warn"
			boss._style = pattern
			boss._pose_time = attack.warn - (0.09 if enraged else 0.0)
		return

	var gap := minf(112.0, attack.trigger - 18.0)
	var target := Vector2(hero.pos.x - boss.facing * gap, hero.pos.y)
	var speed: float = attack.speed + (45.0 if enraged else 0.0)
	boss.pos = _bounds(boss.pos.move_toward(target, speed * dt))
	boss.pose = "walk"


func _tick_fighter(fighter: Fighter, dt: float) -> void:
	fighter.invuln = maxf(0.0, fighter.invuln - dt)
	fighter._pose_time = maxf(0.0, fighter._pose_time - dt)
	fighter._recovery = maxf(0.0, fighter._recovery - dt)


func _in_reach(attacker: Fighter, target: Fighter, distance: float, lane: float) -> bool:
	var offset: Vector2 = target.pos - attacker.pos
	var forward: float = offset.x * attacker.facing
	return forward >= -20.0 and forward <= distance and absf(offset.y) <= lane


func _receive_hit(target: Fighter, damage: int, knockback: float, direction: int, immunity: float) -> void:
	if target == hero:
		var scale := supply_damage_scale
		if boss_assisted or (station != null and station.assisted):
			scale *= 0.85
		damage = roundi(damage * scale)
	target.hp = maxi(0, target.hp - damage)
	target.pos = _bounds(target.pos + Vector2(direction * knockback, 0.0))
	target.pose = "hurt"
	target._pose_time = 0.21
	target.invuln = immunity


func _bounds(feet: Vector2) -> Vector2:
	if station != null:
		return feet.clamp(Vector2(Station.START_X, 530.0), Vector2(Station.ENEMY_RIGHT, 670.0))
	return feet.clamp(Vector2(70.0, 530.0), Vector2(1280.0, 670.0))
