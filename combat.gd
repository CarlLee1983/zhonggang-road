extends RefCounted

const Route = preload("res://route.gd")
const Station = preload("res://station.gd")
const MarketBoss = preload("res://market_boss.gd")
const MuseumBoss = preload("res://museum_boss.gd")
const ExecutiveBoss = preload("res://executive_boss.gd")
const ChapterBoss = preload("res://chapter_boss.gd")

const ENERGY_BAR := 8
const TEAM_IMPACT := 1.65
const TEAM_DURATION := 2.5
const TEAM_DAMAGE := 150
const BOSS_STUN_DURATION := 3.0
const HERO_SPEED: float = 345.0
const EXIT_X: float = 1260.0
const HERO_BASE_HP: int = 100
const PUNCH_CHAIN_TIME := 0.60
const PUNCH_POSE_TIME := 0.17
const KICK_POSE_TIME := 0.23
const PUNCH_CHARGE_SPEED_SCALE := 0.4
const PUNCH_DASH_DISTANCE := 210.0
const PUNCH_DASH_SPEED := 1400.0
const PUNCH_DASH_STOP := 85.0
const CHARGED_PUNCH_LANE := 51.0
const WALK_CYCLE_DISTANCE := 172.5
const WALK_BLEND_SPEED := 9.0
const ARRIVAL_SPACING := 1.2
const WAVE_CASH := 60
const ELITE_CASH := 50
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

const STATION_ROLES := {
	"kingpin": {"speed": 155.0, "trigger": 122.0, "lane": 45.0, "reach": 166.0, "warn": 0.95, "rest": 1.45, "damage": 18},
	"kingpin_jab": {"speed": 155.0, "trigger": 90.0, "lane": 29.0, "reach": 117.0, "warn": 0.45, "rest": 0.95, "damage": 10},
	"mummy": {"speed": 115.0, "trigger": 151.0, "lane": 23.0, "reach": 180.0, "warn": 0.85, "rest": 1.30, "damage": 8},
	"shopper": {"speed": 136.0, "trigger": 124.0, "lane": 54.0, "reach": 135.0, "warn": 0.8, "rest": 1.35, "damage": 13},
	"skater": {"speed": 236.0, "trigger": 145.0, "lane": Station.CART_LANE, "warn": 0.6, "rest": 1.25, "damage": 10, "rush": Station.DASH_SPEED, "duration": Station.DASH_TIME},
	"dash": {"speed": 236.0, "trigger": 145.0, "lane": 24.0, "reach": 203.0, "warn": 0.6, "rest": 1.25, "damage": 10},
	"heavy": {"speed": 112.0, "trigger": 89.0, "lane": 39.0, "reach": 129.0, "warn": 0.9, "rest": 1.45, "damage": 14},
	"pulse": {"speed": 160.0, "trigger": 156.0, "lane": 39.0, "reach": 0.0, "warn": 1.0, "rest": 1.45, "damage": 13},
	"stall": {"speed": 142.0, "trigger": 103.0, "lane": 28.0, "reach": Station.STALL_REACH, "warn": 0.9, "rest": 1.10, "damage": 15},
	"loader": {"speed": 155.0, "trigger": 280.0, "lane": Station.BOX_LANE, "reach": Station.BOX_RANGE + Station.BOX_OFFSET, "warn": Station.BOX_WARN},
	"forks": {"trigger": 112.0, "lane": 48.0, "reach": 147.0, "warn": 0.9, "rest": 1.15, "damage": 17},
}
const LOCAL_ROLES := {
	"patrol": {"speed": 148.0, "trigger": 115.0, "lane": 37.0, "reach": 137.0, "warn": 0.4, "rest": 1.75, "damage": 13},
	"riposte": {"reach": 165.0, "lane": 51.0, "warn": 0.4, "rest": 1.75, "damage": 13},
	"tow": {"speed": 174.0, "trigger": 166.0, "lane": 25.0, "warn": 0.6, "rest": 1.5, "damage": 14, "rush": 525.0, "duration": 0.47},
	"gurney": {"speed": 187.0, "trigger": 252.0, "lane": 25.0, "warn": 0.6, "rest": 1.6, "damage": 16, "rush": 810.0, "duration": 0.46},
	"pearl": {"trigger": 215.0, "reach": 252.0, "lane": 34.0, "min_reach": 76.0, "warn": 0.9, "rest": 1.45, "damage": 12},
	"courier": {"speed": 250.0, "trigger": 122.0, "lane": 25.0, "warn": 0.6, "rest": 1.35, "damage": 11, "rush": 595.0, "duration": 0.18},
	"broadcast": {"speed": 155.0, "trigger": 155.0, "lane": 65.0, "warn": 1.0, "rest": 1.25, "damage": 10},
	"container": {"speed": 138.0, "trigger": 168.0, "lane": 42.0, "reach": 258.0, "warn": 0.9, "rest": 1.9, "damage": 16},
}

class Fighter extends RefCounted:
	var pos: Vector2
	var hp: int
	var max_hp: int
	var kind: int
	var facing: int
	var pose: String = "idle"
	var punch_step := 0
	var walk_phase := 0.0
	var walk_weight := 0.0
	var pose_progress: float:
		get:
			if pose == "punch":
				return clampf(1.0 - _pose_time / PUNCH_POSE_TIME, 0.0, 1.0)
			if pose == "kick":
				return clampf(1.0 - _pose_time / KICK_POSE_TIME, 0.0, 1.0)
			return 0.0
	var height: float = 0.0
	var invuln: float = 0.0
	var _pose_time: float = 0.0
	var _recovery: float = 0.0
	var _style: String = ""
	var _visible_time := 0.0
	var _offscreen_time := 0.0
	var _charge_hit := false
	var _charge_dodged := false
	var street_move := ""
	var _last_street_move := ""
	var _boxes_left := 0
	var elite := false
	var boost_time := 0.0
	var block_time := 0.0
	var _riposte_pending := false
	var rush_return := false
	var _rush_lane := 0.0
	var _rush_origin := Vector2.ZERO

	func _init(feet: Vector2, health: int, fighter_kind: int, direction: int, style: String = "") -> void:
		pos = feet
		hp = health
		max_hp = health
		kind = fighter_kind
		facing = direction
		_style = style


	func has_armor() -> bool:
		return (_style == "heavy" and pose == "punch") or pose == "quake"

var market: MarketBoss
var museum: MuseumBoss
var executive: ExecutiveBoss
var chapter_boss: ChapterBoss
var hero: Fighter
var enemies: Array[Fighter] = []
var stage: int
var station: Station
var _station_entry: Dictionary = {}
var _street_roll: int
var _next_front_foe := 0
var _arrival_delay := 0.0
var energy := 0
var boss_stun := 0.0
var team_time := -1.0
var team_origin := Vector2.ZERO
var team_targets: Array[Fighter] = []
var team_starts: Array[Vector2] = []
var cash: int
var state: String
var started: bool
var attack_count := 0
var kick_connected := false
var enemies_defeated := 0
var deaths := 0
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
var _punch_chain_time := 0.0
var _punch_dash_remaining := 0.0
var dashing: bool:
	get:
		return _punch_dash_remaining > 0.0


func _init() -> void:
	reset()


func reset() -> void:
	stage = 0
	energy = 0
	cash = 0
	started = false
	attack_count = 0
	kick_connected = false
	enemies_defeated = 0
	deaths = 0
	attack_bonus = 0
	supply_attack_scale = 1.0
	supply_damage_scale = 1.0
	checkpoint_stage = 0
	_checkpoint.clear()
	_boss_entry.clear()
	_boss_failures = 0
	boss_assisted = false
	_street_roll = (randi() << 32) | randi()
	_meal_chapter = 0
	_snack_chapter = 0
	hero = Fighter.new(Vector2(300.0, 600.0), HERO_BASE_HP, 0, 1)
	_load_encounter()


func _load_encounter(street_retry := false) -> void:
	var stop: Dictionary = Route.STOPS[stage]
	state = "rest" if stop.type == "rest" else "fight"
	enemies.clear()
	_end_team()
	_next_front_foe = 0
	_arrival_delay = 0.0
	market = null
	museum = null
	executive = null
	chapter_boss = null
	hero.pos = Vector2(300.0, 600.0)
	hero.facing = 1
	hero.pose = "idle"
	hero.height = 0.0
	hero.invuln = 0.0
	hero._pose_time = 0.0
	hero._recovery = 0.0
	hero.punch_step = 0
	hero.walk_phase = 0.0
	hero.walk_weight = 0.0
	_punch_chain_time = 0.0
	_punch_dash_remaining = 0.0
	_jump_velocity = 0.0

	if street_retry:
		station.restart()
		return
	station = null
	_station_entry.clear()
	if Station.is_street(stage):
		station = Station.new(stage, _street_roll >> stage)
	elif stop.type == "boss" and stage == 3:
		market = MarketBoss.new()
		enemies.append(Fighter.new(Vector2(1035, 600), 300, 3, -1))
	elif stop.type == "boss" and stage == 6:
		museum = MuseumBoss.new()
		enemies.append(Fighter.new(Vector2(1035, 600), 570, 3, -1))
	elif stop.type == "boss" and stage == 9:
		executive = ExecutiveBoss.new()
		enemies.append(Fighter.new(Vector2(1035, 600), 624, 3, -1))
	elif stop.type == "boss":
		chapter_boss = ChapterBoss.new(stage)
		enemies.append(Fighter.new(Vector2(1035, 600), chapter_boss.health(), 3, -1))


func step(dt: float, move: Vector2, punch: bool, kick: bool, jump: bool,
		visible_left: float = -1.0, charged: bool = false, charging: bool = false) -> void:
	if dt <= 0.0 or state == "lost" or state == "won":
		return
	if not started:
		if move == Vector2.ZERO and not punch and not kick and not jump:
			return
		started = true

	if station != null and _station_entry.is_empty():
		_station_entry = _progress_snapshot()
	if team_time >= 0.0:
		dt = _step_team(dt)
		# With no survivors, settle rewards on the exact frame the cinematic ends.
		if team_time >= 0.0 or (dt == 0.0 and not enemies.is_empty()):
			return
		move = Vector2.ZERO
		punch = false
		kick = false
		jump = false
	var before_x := hero.pos.x
	var movement := move.limit_length()
	if charging:
		movement *= PUNCH_CHARGE_SPEED_SCALE
	if dt > 0.0:
		_step_hero(dt, movement, punch, kick, jump, charged)
	if station != null:
		station.tick(dt, before_x, hero.pos.x)
		var left := Station.camera_target(hero.pos.x, station.world_right) if visible_left < 0 else visible_left
		_step_station(dt, left)
	if state == "clear" or state == "rest":
		var exit_x := station.exit_x if station != null else EXIT_X
		if hero.pos.x >= exit_x and move.x > 0.0:
			if station != null:
				station.finish("exit")
			var leaving_boss: bool = Route.STOPS[stage].type == "boss"
			stage = Route.next_stage(stage)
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
		_end_team()
		_punch_chain_time = 0.0
		if Route.STOPS[stage].type == "boss":
			cash += 300
			hero.hp = mini(hero.max_hp, hero.hp + 30)
			boss_assisted = false
		supply_attack_scale = 1.0
		supply_damage_scale = 1.0
		state = "won" if stage == Route.FINAL_STAGE else "clear"
		return

	for enemy: Fighter in enemies:
		_step_enemy(enemy, dt)
		if hero.hp == 0:
			state = "lost"
			_end_team()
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
		"energy": energy, "cash": cash, "hp": hero.hp, "max_hp": hero.max_hp, "attack_bonus": attack_bonus,
		"meal_chapter": _meal_chapter, "snack_chapter": _snack_chapter,
		"supply_attack_scale": supply_attack_scale, "supply_damage_scale": supply_damage_scale,
	}


func _restore_progress(progress: Dictionary) -> void:
	energy = progress.energy
	cash = progress.cash
	hero.hp = progress.hp
	hero.max_hp = progress.max_hp
	attack_bonus = progress.attack_bonus
	_meal_chapter = progress.meal_chapter
	_snack_chapter = progress.snack_chapter
	supply_attack_scale = progress.supply_attack_scale
	supply_damage_scale = progress.supply_damage_scale


func is_assisted() -> bool:
	if station != null:
		return station.assisted
	return boss_assisted and Route.STOPS[stage].type == "boss"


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
		_restore_progress(_station_entry)
		hero.hp = hero.max_hp if station.assisted else maxi(hero.hp, ceili(hero.max_hp * 0.7))
		_load_encounter(true)
		return
	if checkpoint_stage == 0:
		reset()
		return
	stage = checkpoint_stage
	_restore_progress(_checkpoint)
	hero.hp = hero.max_hp
	_load_encounter()


func can_call_team() -> bool:
	return started and state == "fight" and not enemies.is_empty() and energy >= ENERGY_BAR and team_time < 0.0


func call_team() -> bool:
	if not can_call_team():
		return false
	energy -= ENERGY_BAR
	_punch_dash_remaining = 0.0
	boss_stun = 0.0
	team_time = 0.0
	team_origin = hero.pos
	# Retain defeated targets and pre-impact positions for the entire cinematic.
	team_targets.assign(enemies)
	team_targets.sort_custom(func(a: Fighter, b: Fighter) -> bool: return a.pos.x < b.pos.x)
	for target in team_targets:
		team_starts.append(target.pos)
	return true


func _end_team() -> void:
	boss_stun = 0.0
	team_time = -1.0
	team_targets.clear()
	team_starts.clear()


func _step_team(dt: float) -> float:
	var previous := team_time
	team_time += dt
	if previous < TEAM_IMPACT and team_time >= TEAM_IMPACT - 1e-9:
		team_time = maxf(team_time, TEAM_IMPACT)
		_team_impact()
	if team_time < TEAM_DURATION - 1e-9:
		return 0.0
	var remaining := team_time - TEAM_DURATION
	_end_team()
	if station == null:
		if enemies[0].hp == 0:
			_remove_defeated(0)
		else:
			boss_stun = BOSS_STUN_DURATION
	return remaining if remaining > 1e-9 else 0.0


func _team_impact() -> void:
	if station != null:
		station.projectiles.clear()
	for index in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[index]
		if enemy.kind == 3:
			enemy.hp = maxi(0, enemy.hp - TEAM_DAMAGE)
			for controller in [market, museum, executive, chapter_boss]:
				if controller != null:
					controller.interrupt(enemy)
			# Keep the boss visible until the cinematic finishes, even on a lethal hit.
			continue
		if enemy.elite or enemy._style == "kingpin":
			var direction := 1 if enemy.pos.x >= team_origin.x else -1
			_receive_hit(enemy, TEAM_DAMAGE, 120.0, direction, 0.0)
			enemy.pose = "knocked_down"
			enemy._pose_time = 0.75
			enemy.rush_return = false
			enemy._riposte_pending = false
			enemy.block_time = 0.0
		else:
			enemy.hp = 0
		_remove_defeated(index)


func can_attack() -> bool:
	return team_time < 0.0 and state != "rest" and hero._pose_time == 0 and hero._recovery == 0


func can_jump() -> bool:
	return team_time < 0.0 and hero.height == 0 and hero._pose_time == 0


func _step_hero(dt: float, move: Vector2, punch: bool, kick: bool, jump: bool, charged: bool = false) -> void:
	_tick_fighter(hero, dt)
	_punch_chain_time = maxf(0.0, _punch_chain_time - dt)
	if hero.pose in ["hurt", "knocked_down"] and hero._pose_time > 0.0:
		move = Vector2.ZERO

	if jump and not dashing and can_jump():
		_jump_velocity = 475.0
	if hero.height > 0.0 or _jump_velocity > 0.0:
		hero.height = maxf(0.0, hero.height + _jump_velocity * dt)
		_jump_velocity -= 1460.0 * dt

	if not dashing and absf(move.x) > 0.01:
		hero.facing = 1 if move.x > 0.0 else -1
	if charged and punch and not kick and not dashing and can_attack():
		_punch_chain_time = 0.0
		_punch_dash_remaining = PUNCH_DASH_DISTANCE
	if dashing:
		_step_punch_dash(dt)
		return

	var speed: float = HERO_SPEED if hero._pose_time == 0.0 else HERO_SPEED * 0.55
	var travel := Vector2(move.x, move.y * 0.55) * speed * dt
	var next := _hero_destination(hero.pos + travel)
	var distance := hero.pos.distance_to(next)
	hero.pos = next
	var ground_moving := hero.height == 0.0 and distance > 0.0
	hero.walk_weight = move_toward(hero.walk_weight, 1.0 if ground_moving else 0.0, WALK_BLEND_SPEED * dt)
	if ground_moving:
		hero.walk_phase = fposmod(hero.walk_phase + distance * TAU / WALK_CYCLE_DISTANCE, TAU)

	if hero._pose_time == 0.0:
		hero.pose = "walk" if distance > 0.0 else "idle"
		if hero.height > 0.0:
			hero.pose = "jump"
		if can_attack() and (punch or kick):
			_hero_attack(kick, false)


func _hero_destination(feet: Vector2) -> Vector2:
	var next := _bounds(feet)
	if station != null:
		for enemy: Fighter in enemies:
			if enemy.pose != "canopy" or absf(next.y - enemy.pos.y) > Station.STALL_LANE:
				continue
			var barrier := enemy.pos.x + enemy.facing * 42.0
			if (hero.pos.x - barrier) * enemy.facing >= 0.0 and (next.x - barrier) * enemy.facing < 0.0:
				next.x = barrier
		next.x = minf(next.x, station.forward_limit())
	return next


func _step_punch_dash(dt: float) -> void:
	var stop_distance := INF
	for enemy: Fighter in enemies:
		if _in_reach(hero, enemy, INF, CHARGED_PUNCH_LANE):
			var gap := (enemy.pos.x - hero.pos.x) * hero.facing
			stop_distance = minf(stop_distance, maxf(0.0, gap - PUNCH_DASH_STOP))
	var travel := minf(stop_distance, minf(_punch_dash_remaining, PUNCH_DASH_SPEED * dt))
	var destination := hero.pos + Vector2(hero.facing * travel, 0.0)
	hero.pos = _hero_destination(destination)
	_punch_dash_remaining -= travel
	hero.walk_weight = move_toward(hero.walk_weight, 0.0, WALK_BLEND_SPEED * dt)
	if is_zero_approx(_punch_dash_remaining) or travel == stop_distance or hero.pos.x != destination.x:
		_punch_dash_remaining = 0.0
		_hero_attack(false, true)
		return
	hero.pose = "punch"
	hero.punch_step = 1
	hero._pose_time = PUNCH_POSE_TIME


func _hero_attack(kick: bool, charged: bool) -> void:
	attack_count += 1
	kick_connected = false
	hero.pose = "kick" if kick else "punch"
	hero._pose_time = KICK_POSE_TIME if kick else PUNCH_POSE_TIME
	var heavy_attack := kick or charged
	hero._recovery = 0.42 if heavy_attack else 0.26
	var attack_range := 125.0 if charged else (165.0 if kick else 145.0)
	var lane := CHARGED_PUNCH_LANE if heavy_attack else 42.0
	var base_damage := 45 if charged else (24 if kick else 15)
	var damage := roundi((base_damage + attack_bonus) * supply_attack_scale)
	if charged:
		hero.punch_step = 1
	elif not kick:
		hero.punch_step = (hero.punch_step + 1) % 3 if _punch_chain_time > 0.0 else 0
	_punch_chain_time = 0.0

	for index in range(enemies.size() - 1, -1, -1):
		var enemy: Fighter = enemies[index]
		if not _in_reach(hero, enemy, attack_range, lane):
			continue
		var hp_before := enemy.hp
		if enemy.kind == 3:
			_damage_boss(enemy, damage)
		else:
			if enemy.kind == Station.STALL_KIND and enemy.pose in ["warn", "canopy"] \
					and (hero.pos.x - enemy.pos.x) * enemy.facing > -18.0:
				continue
			var front := (hero.pos.x - enemy.pos.x) * enemy.facing > -18.0
			if enemy._style == "patrol" and front and enemy.pose in ["idle", "walk"] and enemy._recovery == 0.0:
				enemy.block_time = 0.25
				enemy._riposte_pending = true
				continue
			if enemy.has_armor():
				enemy.hp = maxi(0, enemy.hp - damage)
			else:
				_receive_hit(enemy, damage, 62.0 if heavy_attack else 10.0, hero.facing, 0.0)
				enemy.rush_return = false
				enemy._riposte_pending = false
		if enemy.hp < hp_before:
			kick_connected = kick
			energy = mini(2 * ENERGY_BAR, energy + 1)
			if not heavy_attack:
				_punch_chain_time = PUNCH_CHAIN_TIME
		_remove_defeated(index)


func _damage_boss(enemy: Fighter, damage: int) -> void:
	if boss_stun > 0.0:
		enemy.hp = maxi(0, enemy.hp - damage)
		return
	# Keep the announced strike active even when the boss takes damage.
	var dealt := market.damage_taken(damage) if market != null else damage
	if museum != null:
		dealt = museum.damage_taken(damage)
	if executive != null:
		dealt = executive.damage_taken(damage)
	if chapter_boss != null:
		dealt = chapter_boss.damage_taken(damage)
	enemy.hp = maxi(0, enemy.hp - dealt)


func _remove_defeated(index: int) -> void:
	var enemy := enemies[index]
	if enemy.hp == 0:
		enemies_defeated += 1
		if station != null:
			if enemy.elite:
				cash += ELITE_CASH
			enemy.pose = "defeated"
		enemies.remove_at(index)


func _step_station(dt: float, visible_left: float) -> void:
	if station.arrive(hero.pos.x):
		var first: Array = station.waves[station.cleared].foes[0]
		_spawn_station_enemy(first, first[0], -1)
		_next_front_foe = 1
		return
	if not station.active:
		return
	var wave: Dictionary = station.waves[station.cleared]
	if enemies.is_empty() and _next_front_foe == wave.foes.size() and not station.rear_pending:
		_punch_chain_time = 0.0
		station.clear_wave()
		var last_wave := station.cleared == station.waves.size()
		# Keep the opening streets at three full payouts across seven waves.
		var wave_cash := WAVE_CASH
		var wave_heal := WAVE_HEAL
		if station.cleared > 1 and station.waves.size() == 7:
			wave_cash = roundi(WAVE_CASH / 3.0)
			var share := roundi(WAVE_HEAL / 3.0)
			wave_heal = WAVE_HEAL - 2 * share if station.cleared % 3 == 0 else share
		elif station.cleared > 1 and (not last_wave or station.cleared % 2 == 1):
			wave_cash = roundi(WAVE_CASH * 0.5)
			var first_share := floori(WAVE_HEAL * 0.5)
			wave_heal = first_share if station.cleared % 2 == 0 else WAVE_HEAL - first_share
		cash += wave_cash
		hero.hp = mini(hero.max_hp, hero.hp + wave_heal)
		if last_wave:
			cash += STREET_CLEAR_CASH
			hero.hp = mini(hero.max_hp, hero.hp + STREET_CLEAR_HEAL)
			station.assisted = false
			supply_attack_scale = 1.0
			supply_damage_scale = 1.0
			state = "clear"
		return

	_step_station_projectiles(dt)
	if hero.hp == 0:
		state = "lost"
		station.finish("failed")
		return
	# A volley still occupies the street even if its attacker was interrupted or defeated.
	var attack_slots := station.attack_limit if station.projectiles.is_empty() else 0
	for enemy: Fighter in enemies:
		if enemy.pose in ["warn", "punch", "charge", "pulse", "canopy", "throw", "quake", "broadcast", "retreat"]:
			attack_slots -= 1
	for enemy: Fighter in enemies:
		if _step_station_enemy(enemy, dt, visible_left, attack_slots > 0):
			attack_slots -= 1
		if hero.hp == 0:
			state = "lost"
			station.finish("failed")
			return

	_arrival_delay = maxf(0.0, _arrival_delay - dt)
	station.rear_notice = maxf(0.0, station.rear_notice - dt)
	if _arrival_delay > 0.0 or enemies.size() >= station.enemy_limit:
		return
	# Use a distant world position when the camera has not scrolled far enough.
	var rear_x := maxf(station.enemy_left, visible_left - 60.0)
	if station.rear_pending and station.rear_notice == 0.0 and hero.pos.x - rear_x >= 215.0:
		var rear: Array = wave.rear
		_spawn_station_enemy(rear, Vector2(rear_x, rear[0].y), 1)
		station.rear_pending = false
	elif _next_front_foe < wave.foes.size():
		var front: Array = wave.foes[_next_front_foe]
		_spawn_station_enemy(front, front[0], -1)
		_next_front_foe += 1


func _spawn_station_enemy(spawn: Array, feet: Vector2, facing: int) -> void:
	var style: String = spawn[3] if spawn.size() > 3 else ""
	var enemy := Fighter.new(feet, spawn[1], spawn[2], facing, style)
	enemy.elite = enemy.kind == Station.ELITE_KIND or (spawn.size() > 4 and spawn[4])
	if enemy.elite:
		enemy.pose = "entry"
		enemy._pose_time = Station.ELITE_ENTRY
	enemies.append(enemy)
	_arrival_delay = ARRIVAL_SPACING


func _step_station_enemy(enemy: Fighter, dt: float, left: float, may_attack: bool) -> bool:
	enemy.boost_time = maxf(0.0, enemy.boost_time - dt)
	enemy.block_time = maxf(0.0, enemy.block_time - dt)
	var pose_remaining := enemy._pose_time
	_tick_fighter(enemy, dt)
	var in_view := enemy.pos.x >= left + 54.0 and enemy.pos.x <= left + Station.VIEW_WIDTH - 54.0
	enemy._visible_time = enemy._visible_time + dt if in_view else 0.0
	enemy._offscreen_time = 0.0 if in_view else enemy._offscreen_time + dt
	var cart := enemy.kind == Station.CART_KIND
	var loader := enemy._style == "loader"
	var strike := street_attack(enemy._style)
	if enemy.pose == "charge":
		_step_station_charge(enemy, minf(dt, pose_remaining))
		return false
	if enemy.pose == "retreat":
		if enemy._pose_time > 0.0:
			var retreat := enemy.pos - Vector2(enemy.facing * 385.0 * dt, 0)
			retreat.x = minf(retreat.x, station.forward_limit() + 138.0)
			enemy.pos = _enemy_bounds(retreat)
			return false
		enemy.pose = "idle"
		enemy._recovery = LOCAL_ROLES.courier.rest
		return false
	if enemy._pose_time > 0.0:
		return false
	if enemy.pose == "throw":
		if enemy._boxes_left > 0 and in_view:
			_launch_station_box(enemy)
		else:
			enemy.pose = "idle"
			enemy._recovery = 0.85
		return false
	if enemy.pose == "warn":
		# Losing the screen during a tell cancels the strike and restarts entry protection.
		if enemy._visible_time < Station.ENTRY_PROTECTION:
			enemy.pose = "walk"
			enemy.rush_return = false
			return false
		var announced := street_attack(enemy.street_move)
		if cart or enemy.street_move == "dash" or announced.has("rush"):
			enemy.pose = "charge"
			enemy._pose_time = charge_time(enemy)
			enemy._charge_hit = false
			enemy._charge_dodged = false
		elif enemy.street_move == "loader":
			enemy._boxes_left = 3
			_launch_station_box(enemy)
		elif enemy.street_move == "container":
			enemy.pose = "quake"
			enemy._pose_time = 0.45
			enemy._recovery = strike.rest
			station.projectiles.append({"pos": enemy.pos, "direction": enemy.facing, "remaining": Station.QUAKE_REACH, "quake": true})
		elif enemy.street_move == "broadcast":
			_broadcast(enemy, strike)
		else:
			_station_strike(enemy, street_attack(enemy.street_move))
		return false
	if enemy.pose in ["pulse", "canopy"]:
		enemy.pose = "idle"
		enemy._recovery = strike.rest
		return false

	if enemy._offscreen_time >= 5.0:
		var left_edge := maxf(left + 96.0, station.enemy_left)
		var right_edge := minf(left + Station.VIEW_WIDTH - 96.0, station.enemy_right)
		var edge := left_edge if enemy.pos.x < left else right_edge
		if absf(edge - hero.pos.x) < 180.0:
			edge = right_edge if edge == left_edge else left_edge
		if edge >= left + 54.0 and edge <= left + Station.VIEW_WIDTH - 54.0 and absf(edge - hero.pos.x) >= 180.0:
			enemy.pos = Vector2(edge, enemy.pos.y)
			enemy._offscreen_time = 0.0
			enemy._visible_time = 0.0
			enemy.pose = "walk"
			return false

	if enemy._riposte_pending:
		var riposte: Dictionary = LOCAL_ROLES.riposte
		if in_view and _in_reach(enemy, hero, riposte.reach, riposte.lane):
			if may_attack and enemy._visible_time >= Station.ENTRY_PROTECTION:
				enemy._riposte_pending = false
				enemy.street_move = "riposte"
				enemy._last_street_move = "riposte"
				enemy.pose = "warn"
				enemy._pose_time = riposte.warn
				return true
			return false
		enemy._riposte_pending = false

	var offset := hero.pos - enemy.pos
	if absf(offset.x) > 4.0:
		enemy.facing = 1 if offset.x > 0.0 else -1
	var move := enemy._style
	if move == "kingpin" and enemy._last_street_move == "kingpin":
		move = "kingpin_jab"
		strike = STATION_ROLES.kingpin_jab
	elif enemy.elite and (loader or LOCAL_ROLES.has(enemy._style)) and enemy._last_street_move != "forks" \
			and absf(offset.x) <= STATION_ROLES.forks.trigger and absf(offset.y) <= STATION_ROLES.forks.lane:
		move = "forks"
		strike = STATION_ROLES.forks
	var trigger_x := 195.0 if cart else float(strike.get("trigger", 80.0))
	var vendor := enemy.kind == Station.STALL_KIND
	var trigger_y := Station.CART_LANE if cart else (28.0 if vendor else float(strike.get("lane", 29.0)))
	var canopy_margin := station.forward_limit() - 62.0
	var can_deploy := not vendor or enemy.pos.x <= canopy_margin
	var pearl_limit := station.forward_limit() + 72.0
	if enemy._style == "pearl":
		can_deploy = enemy.pos.x <= pearl_limit
	if enemy._style == "container":
		can_deploy = enemy.pos.x <= station.forward_limit() + 154.0
	if loader:
		# The gate must always leave room to close in and interrupt a throw.
		can_deploy = enemy.pos.x <= station.forward_limit() + (98.0 if enemy.kind == Station.ELITE_KIND else 135.0)
	if can_deploy and absf(offset.x) <= trigger_x and absf(offset.y) <= trigger_y:
		enemy.pose = "idle"
		if may_attack and enemy._visible_time >= Station.ENTRY_PROTECTION and enemy._recovery == 0.0 \
				and absf(offset.x) >= float(strike.get("min_reach", 0.0)):
			enemy.street_move = move
			enemy._last_street_move = move
			enemy.pose = "warn"
			enemy._pose_time = Station.CART_WARN if cart else float(strike.get("warn", Station.MELEE_WARN))
			enemy._rush_lane = enemy.pos.y
			return true
		return false

	var distance := 152.0 if cart else (minf(trigger_x - 12.0, 108.0) if not strike.is_empty() else 61.0)
	# The pearl machine approaches the gate and holds its ground at close range.
	if enemy._style == "pearl":
		distance = minf(distance, absf(offset.x))
	var target := Vector2(hero.pos.x - enemy.facing * distance, hero.pos.y)
	if vendor:
		target.x = minf(target.x, canopy_margin)
	if loader:
		target.x = minf(target.x, station.forward_limit() + (84.0 if enemy.kind == Station.ELITE_KIND else 126.0))
	elif enemy._style == "container":
		target.x = minf(target.x, station.forward_limit() + 153.0)
	elif enemy._style == "pearl":
		target.x = minf(target.x, pearl_limit)
		target.y += 22.0
	var speed := 206.0 if cart else float(strike.get("speed", 154.0 if enemy.kind == 1 else 169.0))
	if enemy._offscreen_time >= 3.0:
		# The street has no navigation obstacles. Drop lane positioning and take
		# the direct route back to the visible combat space.
		target = hero.pos
		speed = maxf(speed, 250.0)
	if enemy.boost_time > 0.0:
		speed *= 1.24
	enemy.pos = _enemy_bounds(enemy.pos.move_toward(target, speed * dt))
	enemy.pose = "walk"
	return false


func _station_strike(enemy: Fighter, strike: Dictionary) -> void:
	var pulse := enemy.kind == Station.SPEAKER_KIND
	var canopy := enemy.kind == Station.STALL_KIND
	enemy.pose = "pulse" if pulse else ("canopy" if canopy else "punch")
	enemy._pose_time = 0.38 if pulse else (0.84 if canopy else 0.22)
	enemy._recovery = float(strike.get("rest", 0.95))
	var offset := hero.pos - enemy.pos
	var within := (offset / Station.PULSE_RADII).length_squared() <= 1.0 if pulse else _in_reach(
		enemy, hero, float(strike.get("reach", Station.MELEE_REACH)), float(strike.get("lane", Station.MELEE_LANE)))
	if strike.has("min_reach"):
		within = within and offset.x * enemy.facing >= float(strike.min_reach)
	if within and hero.invuln == 0.0 and (pulse or hero.height < 28.0):
		var direction := (1 if offset.x >= 0 else -1) if pulse else enemy.facing
		var damage := int(strike.get("damage", 8 if enemy.kind == 1 else 11))
		_station_hit(damage + (3 if enemy.boost_time > 0.0 else 0), direction, false, 92.0 if pulse else 26.0)
		enemy._charge_dodged = false
	else:
		enemy._charge_dodged = not within


func _launch_station_box(enemy: Fighter) -> void:
	enemy.pose = "throw"
	enemy._boxes_left -= 1
	enemy._pose_time = Station.BOX_INTERVAL
	station.projectiles.append({
		"pos": enemy.pos + Vector2(enemy.facing * Station.BOX_OFFSET, 0.0),
		"direction": enemy.facing, "remaining": Station.BOX_RANGE,
	})


func _step_station_projectiles(dt: float) -> void:
	for i in range(station.projectiles.size() - 1, -1, -1):
		var projectile: Dictionary = station.projectiles[i]
		var quake: bool = projectile.get("quake", false)
		var before: Vector2 = projectile.pos
		var distance := minf(projectile.remaining, (630.0 if quake else Station.BOX_SPEED) * dt)
		projectile.pos.x += projectile.direction * distance
		projectile.remaining -= distance
		var width := Station.QUAKE_HALF_WIDTH if quake else Station.BOX_HALF_WIDTH
		var lane := Station.QUAKE_LANE if quake else Station.BOX_LANE
		var min_x := minf(before.x, projectile.pos.x) - width
		var max_x := maxf(before.x, projectile.pos.x) + width
		if hero.pos.x >= min_x and hero.pos.x <= max_x and absf(hero.pos.y - before.y) <= lane and hero.height < (26.0 if quake else 40.0):
			if hero.invuln == 0.0:
				_station_hit(16 if quake else 10, projectile.direction, quake)
			station.projectiles.remove_at(i)
		elif projectile.remaining <= 0.0 or projectile.pos.x < station.enemy_left - 25.0 or projectile.pos.x > station.enemy_right + 25.0:
			station.projectiles.remove_at(i)


static func street_attack(move: String) -> Dictionary:
	return LOCAL_ROLES.get(move, STATION_ROLES.get(move, {}))


static func charge_time(enemy: Fighter) -> float:
	if enemy.kind == Station.CART_KIND:
		return Station.CART_CHARGE_TIME
	return float(street_attack(enemy.street_move).get("duration", Station.DASH_TIME))


static func charge_speed(enemy: Fighter) -> float:
	if enemy.kind == Station.CART_KIND:
		return Station.CART_CHARGE_SPEED
	return float(street_attack(enemy.street_move).get("rush", Station.DASH_SPEED))


func _step_station_charge(enemy: Fighter, dt: float) -> void:
	var before := enemy.pos
	var speed := charge_speed(enemy)
	enemy.pos = _enemy_bounds(enemy.pos + Vector2(enemy.facing * speed * dt, 0))
	if enemy.rush_return:
		var distance := absf(enemy.pos.x - enemy._rush_origin.x)
		enemy.pos.y = move_toward(enemy._rush_origin.y, enemy._rush_lane, distance * Station.TOW_TURN_SPEED / speed)
	var min_x := minf(before.x, enemy.pos.x) - Station.CART_HALF_WIDTH
	var max_x := maxf(before.x, enemy.pos.x) + Station.CART_HALF_WIDTH
	if not enemy._charge_hit and hero.pos.x >= min_x and hero.pos.x <= max_x:
		var center_y := (before.y + enemy.pos.y) * 0.5
		if enemy.rush_return:
			# The angled warning defines the lane at the hero's x, even at the truck's nose or tail.
			var origin := enemy._rush_origin
			var travel := Station.charge_distance(origin.x, enemy.facing, enemy.kind,
				station.enemy_right, station.enemy_left, speed * charge_time(enemy))
			var distance := clampf((hero.pos.x - origin.x) * enemy.facing, 0.0, travel)
			center_y = move_toward(origin.y, enemy._rush_lane, distance * Station.TOW_TURN_SPEED / speed)
		if hero.height >= 28.0 or absf(hero.pos.y - center_y) > Station.CART_LANE:
			enemy._charge_dodged = true
		elif hero.invuln == 0.0:
			enemy._charge_hit = true
			var cart := enemy.kind == Station.CART_KIND
			var damage := int(street_attack(enemy.street_move).get("damage", 18 if cart else 10))
			_station_hit(damage + (3 if enemy.boost_time > 0.0 else 0), enemy.facing, cart or enemy.street_move == "gurney")
	if enemy._pose_time > 0.0:
		return
	if enemy.street_move == "tow" and not enemy.rush_return:
		enemy.rush_return = true
		enemy.facing *= -1
		enemy._rush_origin = enemy.pos
		enemy._rush_lane = move_toward(enemy.pos.y, hero.pos.y, 66.0)
		enemy.pose = "warn"
		enemy._pose_time = LOCAL_ROLES.tow.warn
	elif enemy.street_move == "courier":
		enemy.facing = 1 if hero.pos.x >= enemy.pos.x else -1
		enemy.pose = "retreat"
		enemy._pose_time = 0.32
	else:
		enemy.pose = "idle"
		enemy.rush_return = false
		enemy._recovery = float(street_attack(enemy.street_move).get("rest", 1.1))


func _broadcast(enemy: Fighter, strike: Dictionary) -> void:
	enemy.pose = "broadcast"
	enemy._pose_time = 0.42
	enemy._recovery = strike.rest
	for ally: Fighter in enemies:
		if ally != enemy and ally.pos.distance_to(enemy.pos) <= Station.BOOST_RADIUS:
			ally.boost_time = Station.BOOST_TIME
	var offset := hero.pos - enemy.pos
	if (offset / Station.BROADCAST_RADII).length_squared() <= 1.0 and hero.invuln == 0.0:
		_station_hit(strike.damage, int(signf(offset.x)), false, 48.0)

func _station_hit(damage: int, direction: int, heavy: bool, push: float = 26.0) -> void:
	_receive_hit(hero, damage, 48.0 if heavy else push, direction, 1.68 if heavy else 0.75)
	hero.pos.x = minf(hero.pos.x, station.forward_limit())
	if heavy:
		hero.pose = "knocked_down"
		hero._pose_time = 0.48


func _step_enemy(enemy: Fighter, dt: float) -> void:
	if boss_stun > 0.0:
		var remaining := dt - boss_stun
		boss_stun = -remaining if remaining < -1e-9 else 0.0
		if remaining <= 1e-9:
			return
		dt = remaining
	_tick_fighter(enemy, dt)
	if enemy._pose_time > 0.0:
		return
	if enemy.kind == 3:
		if market != null:
			var damage := market.step(enemy, hero, dt)
			if damage > 0:
				_receive_hit(hero, damage, 24.0, market.direction, 0.75)
			return
		if museum != null:
			var damage := museum.step(enemy, hero, dt)
			if damage > 0:
				_receive_hit(hero, damage, 24.0, museum.direction, 0.75)
			return
		if executive != null:
			var damage := executive.step(enemy, hero, dt)
			if damage > 0:
				_receive_hit(hero, damage, 24.0, executive.direction, 0.75)
			return
		if chapter_boss != null:
			var damage := chapter_boss.step(enemy, hero, dt)
			if damage > 0:
				var push := 66.0 if chapter_boss.move in ["gust", "hook"] else 24.0
				if chapter_boss.move == "anchor":
					hero.pos = hero.pos.move_toward(enemy.pos, 66.0)
					push = 0.0
				_receive_hit(hero, damage, push, chapter_boss.direction, 0.75)
		return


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
		_punch_chain_time = 0.0
		_punch_dash_remaining = 0.0
		var scale := supply_damage_scale
		if is_assisted():
			scale *= 0.85
		damage = roundi(damage * scale)
		if hero.hp > 0 and damage >= hero.hp:
			deaths += 1
	target.hp = maxi(0, target.hp - damage)
	var next := target.pos + Vector2(direction * knockback, 0.0)
	target.pos = _enemy_bounds(next) if station != null and target != hero else _bounds(next)
	target.pose = "hurt"
	target._pose_time = 0.13 if target.elite else 0.21
	target.invuln = immunity


func _bounds(feet: Vector2) -> Vector2:
	if station != null:
		return feet.clamp(Vector2(Station.START_X, 530.0), Vector2(station.enemy_right, 670.0))
	return feet.clamp(Vector2(70.0, 530.0), Vector2(1280.0, 670.0))


func _enemy_bounds(feet: Vector2) -> Vector2:
	return feet.clamp(Vector2(station.enemy_left, 530.0), Vector2(station.enemy_right, 670.0))
