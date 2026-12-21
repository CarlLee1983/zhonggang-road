extends RefCounted

const BattleRating = preload("res://battle_rating.gd")
const Route = preload("res://route.gd")
const DistrictProp = preload("res://district_prop.gd")
const StreetEvents = preload("res://street_events.gd")
const Station = preload("res://station.gd")
const DistrictGuardians = preload("res://district_guardians.gd")
const MarketBoss = preload("res://market_boss.gd")
const MuseumBoss = preload("res://museum_boss.gd")
const ExecutiveBoss = preload("res://executive_boss.gd")
const Traffic = preload("res://chaoma_traffic.gd")
const GhostEnemy = preload("res://ghost_enemy.gd")
const ChapterBoss = preload("res://chapter_boss.gd")

enum GroundChain { NONE, JAB, CROSS, KICK, KNEE }

const ENERGY_BAR := 8
const MAX_ENERGY := 3 * ENERGY_BAR
const TEAM_COST := 2 * ENERGY_BAR
const TEAM_HOLD := 0.4
const ULTIMATE_HOLD := 0.9
const POWER_DURATION := 6.0
const POWER_SCALE := 1.5
const ULTIMATE_TRAVEL := 660.0
const ULTIMATE_DAMAGE := 240
const TEAM_IMPACT := 1.65
const TEAM_DURATION := 2.5
const TEAM_DAMAGE := 150
const BOSS_STUN_DURATION := 3.0
const BREAK_STUN := 1.35
const BOSS_BREAKS := {
	"roundhouse": "air_kick", "stomp": "charge", "briefcase": "spin_kick",
	"low_rush": "charge", "double_slam": "air_punch", "horn_charge": "charge",
	"gust": "air_kick", "anchor": "spin_kick", "container_drop": "charge",
}
const HERO_SPEED: float = 345.0
const EXIT_X: float = 1260.0
const HERO_BASE_HP: int = 100
const GROUND_PUNCH_INTERVALS := [0.35, 0.40, 0.65]
const STRAIGHT_HIT_RECOVERY_BONUS := 1.0 / 60.0
const GROUND_KICK_HIT_INTERVAL := 0.75
const GROUND_KICK_MISS_INTERVAL := 0.85
const KICK_CHAIN_TIME := GROUND_KICK_HIT_INTERVAL + 0.25
const PUNCH_CHAIN_TIME := 0.60
const PUNCH_POSE_TIME := 0.17
const KICK_POSE_TIME := 0.23
const GRAB_TIME := 1.6
const GUARD_FLASH_TIME := 0.15
const DODGE_TIME := 0.25
const DODGE_SPEED := 680.0
const DASH_JUMP_GRACE := 0.10
const PERFECT_DODGE_TIME := 0.12
const DODGE_COUNTER_TIME := 0.45
const THROW_TIME := 0.35
const THROW_LANDING := 1.0 - 1e-9
const NOODLE_BONUS := 5
const THROW_LANE := 40.0
const CARGO_REACH := 44.0
const CARGO_RANGE := 340.0
const CART_RANGE := 480.0
const CARGO_SPEED := CARGO_RANGE / 0.5
const PARCEL_RANGE := 440.0
const PARCEL_RELEASE := 31.0
const PARCEL_SPEED := (PARCEL_RANGE - PARCEL_RELEASE) / 0.55
const SPIN_LAUNCH_DISTANCE := 134.0
const SPIN_DOWN_TIME := 0.60
const SPIN_FLIGHT_TIME := 22.0 / 60.0
# The hit freezes four ticks. The remaining wind-up and recoil precede flight.
const SPIN_LAUNCH_DELAY := 6.0 / 60.0
const PUNCH_DASH_DISTANCE := 210.0
const PUNCH_DASH_SPEED := 1400.0
const PUNCH_DASH_STOP := 85.0
const CHARGED_PUNCH_DAMAGE := 45
const CHARGED_PUNCH_REACH := 125.0
const CHARGED_PUNCH_LANE := 51.0
const WALK_CYCLE_DISTANCE := 172.5
const WALK_BLEND_SPEED := 9.0
const ARRIVAL_SPACING := 1.2
const BOUNCER_ENTRY := 0.25
const FRONT_CLEARANCE := 350.0
const ELITE_CASH := 50
const WAVE_HEAL := 5
const BASKET_HP_PERCENT := 30
const BASKET_HEAL := 20
const BASKET_DROP_TIME := 0.32
const STREET_CLEAR_CASH := 120
const PILOT_LAYOUT := "taichung-12"
const STREET_LAYOUT := "old-city-12"
const STREET_CLEAR_HEAL := 10
const MENU := [
	{"name": "珍珠奶茶", "price": 90, "description": "最多回復 40 HP"},
	{"name": "雞排便當", "price": 240, "description": "上限 +15 並回滿・每章一次"},
	{"name": "辣味鹽酥雞", "price": 320, "description": "攻擊 +3・每章一次"},
	{"name": "大腸包小腸", "price": 150, "description": "下場減傷 20%・本站一次"},
	{"name": "台中太陽餅", "price": 180, "description": "下場攻擊 +20%・本站一次"},
]

# Forward extent from the foot anchor in each guardian's charging cel.
const DISTRICT_RUSH_REACH := {"coach_dash": 100.0, "jelly_slide": 120.0, "club_rush": 85.0, "shop_cart": 150.0}
const INFLATE_TIME := 0.65
const SPLIT_TIME := 0.52
const JELLY_SLAP := {"speed": 175.0, "trigger": 114.0, "lane": 39.0, "reach": 137.0, "warn": 0.72, "rest": 1.1, "damage": 12}
const STATION_ROLES := {
	"gears": {"speed": 180.0, "trigger": 125.0, "lane": 35.0, "reach": 150.0, "warn": 0.75, "rest": 0.0, "damage": 10},
	"gear_finish": {"lane": 35.0, "reach": 180.0, "warn": 0.3, "rest": 1.05, "damage": 15},
	"summon": {"speed": 160.0, "trigger": 355.0, "lane": 140.0, "warn": 0.85, "rest": 1.1},
	"flip": {"speed": 165.0, "trigger": 114.0, "lane": 54.0, "reach": 175.0, "warn": 0.95, "rest": 1.15, "damage": 17},
	"rhythm": {"speed": 190.0, "trigger": 125.0, "lane": 32.0, "reach": 150.0, "warn": 0.75, "rest": 0.0, "damage": 9},
	"finale": {"lane": 32.0, "reach": 180.0, "warn": 0.25, "rest": 1.05, "damage": 14},
	"sonic": {"speed": 165.0, "trigger": 156.0, "lane": 65.0, "warn": 0.95, "rest": 1.2, "damage": 15},
	"dive": {"speed": 170.0, "trigger": 246.0, "lane": Station.CART_LANE, "warn": 0.84, "rest": 1.4, "damage": 14, "rush": 650.0, "duration": 0.48},
	"flying_kick": {"speed": 260.0, "trigger": 140.0, "lane": Station.CART_LANE, "warn": 0.65, "rest": 1.3, "damage": 15, "rush": 620.0, "duration": 0.40},
	"hush": {"speed": 160.0, "trigger": 320.0, "lane": Station.BOX_LANE, "warn": 0.8},
	"jelly_jump": {"speed": 175.0, "trigger": 235.0, "lane": 36.0, "warn": 0.65, "rest": 1.0, "duration": 0.5},
	"slap_left": JELLY_SLAP, "slap_right": JELLY_SLAP,
	"float_dash": {"speed": 190.0, "trigger": 260.0, "lane": Station.CART_LANE, "warn": 0.75, "rest": 1.4, "damage": 13, "rush": 635.0, "duration": 0.46},
	"sweep": {"speed": 174.0, "trigger": 122.0, "lane": 45.0, "reach": 148.0, "warn": 0.9, "rest": 1.5, "damage": 16},
	"paper": {"speed": 158.0, "trigger": 138.0, "lane": 37.0, "reach": 165.0, "warn": 0.85, "rest": 1.45, "damage": 14},
	"ram": {"speed": 158.0, "trigger": 220.0, "lane": Station.CART_LANE, "warn": 0.7, "rest": 1.5, "damage": 16, "rush": 570.0, "duration": 0.42},
	"ticket": {"speed": 184.0, "trigger": 98.0, "lane": 33.0, "reach": 112.0, "warn": 0.8, "rest": 1.1, "damage": 12},
	# The swinging bag extends 94 px from her feet, plus 26 px to the edge of the hero's torso.
	"handbag": {"speed": 150.0, "trigger": 108.0, "lane": 42.0, "reach": 120.0, "warn": 1.05, "rest": 1.35, "damage": 15},
	"shoulder": {"speed": 158.0, "trigger": 190.0, "lane": Station.CART_LANE, "warn": 0.72, "rest": 1.2, "damage": 12, "rush": 540.0, "duration": 0.42},
	"jab": {"speed": 160.0, "trigger": 104.0, "lane": 33.0, "reach": 125.0, "warn": 0.5, "rest": 1.1, "damage": 9},
	"pounce": {"speed": 207.0, "trigger": 220.0, "lane": Station.CART_LANE, "warn": 0.65, "rest": 1.3, "damage": 9, "rush": 570.0, "duration": 0.48},
	"mirror": {"speed": 140.0, "trigger": 320.0, "lane": 30.0, "reach": 130.0, "warn": 0.88, "rest": 1.55, "damage": 13},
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

class Controls extends RefCounted:
	var dash_direction: int = 0
	var grab_pressed := false
	var grab_down := false
	var parcel_down := false
	var guard_held := false
	var guard_pressed := false
	var punch_pressed := false
	var kick_pressed := false


class HeroDamage extends RefCounted:
	var hp_before: int
	var hp_after: int
	var blocked: bool
	var direction: int
	var contact: Vector2


class Fighter extends RefCounted:
	signal contact_evaded

	var _can_evade := false
	var dodge_direction := Vector2.ZERO
	var dash_jump_direction := 0
	var grab_facing := 0
	var pos: Vector2
	var hp: int
	var max_hp: int
	var kind: int
	var facing: int
	var pose: String = "idle"
	var punch_step := 0
	var ground_punch_facing := 0
	var air_punch_facing := 0
	var kick_facing := 0
	var air_kick := false
	var spin_kick := false
	var knee_kick := false
	var launch_start := Vector2.ZERO
	var launch_distance := SPIN_LAUNCH_DISTANCE
	var thrown := false
	var throw_hits: Array[Fighter] = []
	var launch_progress: float:
		get:
			return clampf((SPIN_DOWN_TIME - _pose_time - SPIN_LAUNCH_DELAY) / SPIN_FLIGHT_TIME, 0.0, 1.0)
	var walk_phase := 0.0
	var walk_distance := 0.0
	var walk_weight := 0.0
	var pose_progress: float:
		get:
			if pose == "punch":
				return clampf(1.0 - _pose_time / PUNCH_POSE_TIME, 0.0, 1.0)
			if pose == "kick":
				return clampf(1.0 - _pose_time / KICK_POSE_TIME, 0.0, 1.0)
			if pose == "dodge":
				return clampf(1.0 - _pose_time / DODGE_TIME, 0.0, 1.0)
			if pose == "throw":
				return clampf(1.0 - _pose_time / THROW_TIME, 0.0, 1.0)
			return 0.0
	var height: float = 0.0:
		get:
			if street_move == "jelly_jump" and pose == "charge":
				var t: float = _pose_time / STATION_ROLES.jelly_jump.duration
				return 4.0 * (105.0 if elite else 64.0) * t * (1.0 - t)
			if street_move in ["dive", "flying_kick"] and pose == "charge":
				var t: float = _pose_time / STATION_ROLES[street_move].duration
				return (65.0 if street_move == "dive" else 54.0) * sin(PI * t)
			if street_move == "pounce" and pose == "charge":
				var t: float = _pose_time / STATION_ROLES.pounce.duration
				return 4.0 * 95.0 * t * (1.0 - t)
			return height
	var invuln: float = 0.0
	var _pose_time: float = 0.0
	var _recovery: float = 0.0
	var _style: String = ""
	var _visible_time := 0.0
	var _offscreen_time := 0.0
	var _charge_hit := false
	var _charge_dodged := false
	var old_city: String = ""
	var entry_offset := Vector2.ZERO
	var street_move := ""
	var porter := false
	var guardian := false
	var district := -1
	var chain := 0
	var _follow := ""
	var _follow_warn := 0.0
	var _healed := false
	var mirror_pos := Vector2.ZERO
	var mirror_facing := 1
	var mirror_active: bool:
		get:
			return street_move == "mirror" and pose == "warn" and hp > 0
	var mirror_visible: bool:
		get:
			return street_move == "mirror" and pose in ["warn", "punch"] and hp > 0
	var _last_street_move := ""
	var _boxes_left := 0
	var elite := false
	var boost_time := 0.0
	var frost_time := 0.0
	var block_time := 0.0
	var _riposte_pending := false
	var rush_return := false
	var _rush_lane := 0.0
	var _rush_origin := Vector2.ZERO
	var jump_target := Vector2.ZERO
	var split_age := -1.0

	func _init(feet: Vector2, health: int, fighter_kind: int, direction: int, style: String = "") -> void:
		pos = feet
		hp = health
		max_hp = health
		kind = fighter_kind
		facing = direction
		_style = style


	func try_evade_contact() -> bool:
		if not _can_evade or pose != "dodge" or _pose_time <= DODGE_TIME - PERFECT_DODGE_TIME + 1e-9:
			return false
		_can_evade = false
		contact_evaded.emit()
		return true


	func has_armor(charged := false) -> bool:
		if district >= 0 and pose == "warn" and street_move in ["captain_guard", "nurse_heal"]:
			return false
		if guardian:
			return pose in ["entry", "charge", "punch"] or (pose == "warn" and not charged)
		if porter:
			return pose in ["entry", "charge"] or (pose == "warn" and street_move == "cart" and not charged)
		return (pose == "punch" and (_style == "heavy" or street_move == "heavy")) or pose == "quake"


	func uses_cart() -> bool:
		return kind == Station.CART_KIND or (guardian and street_move == "cart")


	func is_light() -> bool:
		return kind == 1 and not guardian and not elite and _style not in ["heavy", "kingpin"]

var market: MarketBoss
var museum: MuseumBoss
var executive: ExecutiveBoss
var chapter_boss: ChapterBoss
var hero: Fighter
var power_time := 0.0
var noodle_time := 0.0
var noodle_alley := Vector2.ZERO
var healing_basket := Vector2.ZERO
var basket_age := 0.0
var basket_heal := 0
var basket_dropper: Fighter
var _basket_dropped := false
var hero_damage: HeroDamage
var _pile_origin_x := 0.0
var district_prop: DistrictProp
var prop_cues: Array[String] = []
var cargo_pos := Vector2.ZERO
var cargo_direction := 0
var cargo_pushed := false
var cargo_has_top := false
var cargo_is_cart := false
var carrying_parcel := false
var parcel_swing := false
var _parcel_kicked := false
var parcel_pos := Vector2.ZERO
var parcel_height := 0.0
var parcel_direction := 0
var _parcel_start_x := 0.0
var _cart_hits: Array[Fighter] = []
var _cargo_end_x := 0.0
var throw_impacts: Array[Dictionary] = []
var charge_finisher: Fighter
var grabbed: Fighter
var grab_shield := false
var grab_remaining := 0.0
var guard_flash := 0.0
var rating: BattleRating
var perfect_guard := false
var counter_time := 0.0
var dodge_counter_time := 0.0
var dodge_point := Vector2.ZERO
var dodge_facing := 0
var _perfect_time := 0.0
var _dodge_cooldown := 0.0
var _dash_jump_left := -1.0
var enemies: Array[Fighter] = []
var stage: int
var traffic: Traffic
var station: Station
var street_events: StreetEvents
var _station_entry: Dictionary = {}
const LUGGAGE := [Vector2(510, 540), Vector2(1390, 665), Vector2(2410, 540)]
const LUGGAGE_BONUS := 60
var _luggage := 0
var _street_roll: int
var _next_front_foe := 0
var _commanded_reserves := 0
var _wall_active := false
var _wall_lead := 0
var _arrival_delay := 0.0
var energy := 0
var boss_stun := 0.0
var _break_locked := false
var boss_broken: bool:
	get:
		return _break_locked and boss_stun > 0.0
var super_time := -1.0
var super_kind := ""
var super_origin := Vector2.ZERO
var super_hits: Array[Vector2] = []
var _super_height := 0.0
var team_time := -1.0
var team_origin := Vector2.ZERO
var team_targets: Array[Fighter] = []
var team_starts: Array[Vector2] = []
var ghost_room := -1
var ghost_enemy: GhostEnemy
var has_plaza_shadow := false
var has_movie := false
var has_fourth_flash := false
var has_ticket := false
var has_photo := false
var has_ship_shadow := false
var has_wuqi_warning := false
var has_manifest := false
var has_warehouse_badge := false
var cash: int
var state: String:
	set(value):
		state = value
		if state != "fight":
			power_time = 0.0
var started: bool
var attack_count := 0
var kick_connected := false
var enemies_defeated := 0
var deaths := 0
var used_assistance := false
var attack_bonus := 0
var supply_attack_scale := 1.0
var supply_damage_scale := 1.0
var checkpoint_stage := 0
var _checkpoint: Dictionary = {}
var _boss_entry: Dictionary = {}
var _traffic_failures := 0
var _traffic_assisted := false
var _boss_failures := 0
var boss_assisted := false
var _meal_chapter := 0
var _snack_chapter := 0
var _jump_velocity: float
# A damaging hit opens the window. Air punches can continue JJJ without enabling ground finishers.
var _chain_time := 0.0
var _ground_chain := GroundChain.NONE
var _punch_dash_end := INF
var _punch_contacts: Array[Fighter] = []
var dashing: bool:
	get:
		return _punch_dash_end != INF


func _init() -> void:
	reset()


func reset() -> void:
	rating = BattleRating.new()
	stage = 0
	energy = 0
	cash = 0
	ghost_room = -1
	ghost_enemy = null
	has_plaza_shadow = false
	has_movie = false
	has_fourth_flash = false
	has_ticket = false
	has_photo = false
	has_ship_shadow = false
	has_wuqi_warning = false
	has_manifest = false
	has_warehouse_badge = false
	started = false
	_cancel_punch_dash()
	attack_count = 0
	kick_connected = false
	enemies_defeated = 0
	deaths = 0
	used_assistance = false
	attack_bonus = 0
	supply_attack_scale = 1.0
	supply_damage_scale = 1.0
	checkpoint_stage = 0
	_checkpoint.clear()
	_boss_entry.clear()
	_traffic_failures = 0
	_traffic_assisted = false
	_boss_failures = 0
	boss_assisted = false
	_street_roll = (randi() << 32) | randi()
	_meal_chapter = 0
	_snack_chapter = 0
	hero = Fighter.new(Vector2(300.0, 600.0), HERO_BASE_HP, 0, 1)
	hero.contact_evaded.connect(_on_perfect_dodge)
	_load_encounter()


func _load_encounter(street_retry := false, enter_traffic := false) -> void:
	hero_damage = null
	_reset_basket()
	district_prop = null
	street_events = StreetEvents.new()
	_break_locked = false
	_reset_hero_action()
	var stop: Dictionary = Route.STOPS[stage]
	state = "rest" if stop.type == "rest" else "fight"
	enemies.clear()
	noodle_alley = Vector2.ZERO
	noodle_time = 0.0
	power_time = 0.0
	_clear_cargo()
	_clear_parcel()
	prop_cues.clear()
	cargo_pushed = false
	throw_impacts.clear()
	charge_finisher = null
	if street_events != null:
		street_events.begin_frame()
	_end_super()
	_end_team()
	_next_front_foe = 0
	_commanded_reserves = 0
	_wall_active = false
	_arrival_delay = 0.0
	market = null
	museum = null
	executive = null
	chapter_boss = null
	traffic = null
	hero.pos = Vector2(300.0, 600.0)
	hero.facing = 1
	hero.invuln = 0.0
	hero.frost_time = 0.0
	hero.punch_step = 0
	hero.walk_phase = 0.0
	hero.walk_distance = 0.0

	if not street_retry or station.segment_wave == 0:
		_luggage = 0
	if street_retry:
		station.restart()
		hero.pos.x = station.segment_left
		return
	station = null
	_station_entry.clear()
	if ghost_room >= 0:
		ghost_enemy = GhostEnemy.new(ghost_room)
		enemies.append(Fighter.new(Vector2(1035, 600), ghost_enemy.health(), 3, -1))
	elif Station.is_street(stage):
		station = Station.new(stage, _street_roll >> stage)
	elif enter_traffic:
		traffic = Traffic.new()
	elif stop.type == "boss" and stage == 3:
		market = MarketBoss.new()
		enemies.append(Fighter.new(Vector2(1035, 600), 510, 3, -1))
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
		visible_left: float = -1.0, charged: bool = false, charging: bool = false,
		repeat_kick: bool = false, controls: Controls = null) -> void:
	hero_damage = null
	basket_heal = 0
	basket_dropper = null
	prop_cues.clear()
	cargo_pushed = false
	throw_impacts.clear()
	charge_finisher = null
	if street_events != null:
		street_events.begin_frame()
	if dt <= 0.0 or state in ["lost", "won", "dialogue"]:
		return
	if not started:
		if move == Vector2.ZERO and not punch and not kick and not jump \
				and (controls == null or not (controls.grab_pressed or controls.guard_held or controls.dash_direction != 0)):
			return
		started = true

	if ghost_enemy != null and ghost_enemy.in_intro() and not enemies.is_empty():
		ghost_enemy.step(enemies[0], hero, dt)
		return
	if station != null and _station_entry.is_empty():
		_station_entry = _progress_snapshot()
	var basket_visible := healing_basket != Vector2.ZERO and not dashing and hero.pose != "dodge"
	if team_time >= 0.0 or super_time >= 0.0:
		dt = _step_team(dt) if team_time >= 0.0 else _step_super(dt)
		if state == "dialogue":
			_end_team()
			_end_super()
			return
		# With no survivors, settle rewards on the exact frame the cinematic ends.
		if team_time >= 0.0 or super_time >= 0.0 or (dt == 0.0 and not enemies.is_empty()):
			return
		move = Vector2.ZERO
		punch = false
		kick = false
		jump = false
		charged = false
		controls = null
	if state == "fight" and not enemies.is_empty() and not _boss_changing_phase():
		rating.tick(dt)
		noodle_time = maxf(0.0, noodle_time - dt)
		# A defeated jelly king remains in enemies until the minis spawn.
		if power_time > 0.0 and _has_living_enemy():
			power_time = power_time - dt if power_time > dt + 1e-9 else 0.0
	var before_x := hero.pos.x
	var movement := move.limit_length()
	if dt > 0.0:
		var previous_boss := chapter_boss
		_step_hero(dt, movement, punch, kick, jump, charged, repeat_kick, controls, charging)
		if chapter_boss != previous_boss:
			# A melee KO consumed this frame. Start the handoff timer next frame.
			return
	if state == "dialogue":
		return
	if traffic != null:
		var damage := traffic.tick(dt, hero.pos)
		if damage > 0:
			traffic.cars[traffic.passed].hit = _receive_hit(hero, damage, 60.0, -1, 0.75, true)
			if hero.hp == 0:
				state = "lost"
				_traffic_failures += 1
		if hero.pos.x >= EXIT_X and move.x > 0.0:
			_traffic_failures = 0
			_traffic_assisted = false
			_load_encounter()
			_boss_entry = _progress_snapshot()
		return
	if station != null:
		station.tick(dt, before_x, hero.pos.x)
		if station.taxi_x() != -INF:
			hero.pos.y = maxf(hero.pos.y, _lane_top(hero.pos.x))
			for enemy in enemies:
				enemy.pos.y = maxf(enemy.pos.y, _lane_top(enemy.pos.x))
		var fighting := station.active
		var hp_before := hero.hp
		_step_station(dt, visible_left)
		street_events.tick(dt, station, hero, enemies, cargo_pos, can_attack() and not carrying_parcel)
		if street_events.rewarded:
			cash += 30
		_collect_luggage()
		_collect_noodles()
		if hero.hp <= 0:
			_reset_basket()
		elif basket_visible and healing_basket != Vector2.ZERO and not dashing and hero.pose != "dodge":
			_step_basket(dt)
		if district_prop != null and district_prop.pickup != Vector2.ZERO and hero.hp > 0 and hero.hp >= hp_before \
				and hero.height == 0.0 and hero.pos.distance_to(district_prop.pickup) <= 45.0:
			_heal_from_pickup(10)
			district_prop.pickup = Vector2.ZERO
			prop_cues.append("station_dodge")
		if station.jelly_box != Vector2.ZERO and hero.hp > 0:
			station.jelly_age += dt
			# Keep the HP loss visible to hit-stop and charge cancellation for one frame.
			if hero.hp >= hp_before and station.jelly_age >= Station.JELLY_DROP_TIME \
					and hero.height < 28.0 and hero.pos.distance_to(station.jelly_box) <= 56.0:
				hero.hp = mini(hero.max_hp, hero.hp + 20)
				station.jelly_box = Vector2.ZERO
			elif station.jelly_age < 1.25:
				# Leave time to turn back if the final hit was beyond the exit.
				return
		# The final blow may land beyond the exit. Settle the wave before leaving.
		# Let the porter land before crossing the exit, even with right held.
		if fighting or station.porter_fall > 0.0:
			return
	if state == "clear" or state == "rest":
		var exit_x := station.exit_x if station != null else EXIT_X
		if hero.pos.x >= exit_x and move.x > 0.0:
			if ghost_room >= 0:
				_enter_ghost_room(ghost_room + 1)
				return
			if station != null:
				station.finish("exit")
			var leaving_boss: bool = Route.STOPS[stage].type == "boss"
			if is_chapter_end():
				rating = BattleRating.new()
			stage = Route.next_stage(stage)
			if leaving_boss:
				_boss_entry.clear()
				_boss_failures = 0
			_load_encounter(false, stage == Traffic.STAGE)
			if Route.STOPS[stage].type == "boss":
				_boss_entry = _progress_snapshot()
			if state == "rest":
				hero.hp = _recovery_hp(hero.hp, hero.max_hp)
				checkpoint_stage = stage
				_checkpoint = _progress_snapshot()
		return

	if station != null:
		return

	if enemies.is_empty():
		_end_team()
		_chain_time = 0.0
		if Route.STOPS[stage].type == "boss":
			if stage == Route.DADU_PEAK:
				has_ship_shadow = true
			elif stage == Route.WUQI:
				has_wuqi_warning = true
			if ghost_room < 0 or is_chapter_end():
				cash += 300
			if is_chapter_end():
				cash += rating.chapter_bonus()
			hero.hp = mini(hero.max_hp, hero.hp + 30)
			boss_assisted = false
		supply_attack_scale = 1.0
		supply_damage_scale = 1.0
		state = "won" if stage == Route.FINAL_STAGE and is_chapter_end() else "clear"
		return

	for enemy: Fighter in enemies:
		_step_enemy(enemy, dt)
		# A boss must get one attack out before another interruption is possible.
		if _break_locked and _boss_controller().phase == "active":
			_break_locked = false
		if hero.hp == 0:
			state = "lost"
			_end_team()
			if Route.STOPS[stage].type == "boss":
				_boss_failures += 1
			return


func answer_ghost(ask: bool) -> void:
	if state != "dialogue":
		return
	has_photo = has_ticket and ask
	enemies.clear()
	station.clear_wave()
	station.assisted = false
	state = "clear"


func review_clue() -> bool:
	if state != "clear":
		return false
	match stage:
		1: has_plaza_shadow = true
		4: has_movie = true
		_: return false
	return true


func can_board() -> bool:
	return has_ticket and has_photo and has_manifest


func record_flash() -> bool:
	if ghost_room >= 0 or stage != Route.FINAL_STAGE or state != "won" or not can_board():
		return false
	has_fourth_flash = true
	return true


func all_clues() -> bool:
	return can_board() and has_ship_shadow and has_wuqi_warning and has_plaza_shadow and has_movie and has_fourth_flash


func board_ship() -> bool:
	if ghost_room >= 0 or stage != Route.FINAL_STAGE or state != "won" or not can_board() or not has_fourth_flash:
		return false
	hero.hp = hero.max_hp
	rating = BattleRating.new()
	_enter_ghost_room(0)
	_checkpoint = _progress_snapshot()
	checkpoint_stage = stage
	return true


func _enter_ghost_room(room: int) -> void:
	ghost_room = room
	_boss_failures = 0
	boss_assisted = false
	_load_encounter()
	_boss_entry = _progress_snapshot()


func is_chapter_end() -> bool:
	if ghost_room >= 0:
		return ghost_room == 5
	return stage == Route.FINAL_STAGE or Route.STOPS[Route.next_stage(stage)].chapter != Route.STOPS[stage].chapter


func _boss_changing_phase() -> bool:
	return (market != null and market.phase == "enrage") or (museum != null and museum.phase == "enrage") \
		or (executive != null and executive.phase in ["call", "enrage"]) or (chapter_boss != null and chapter_boss.phase == "enrage")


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
		"rating": rating.snapshot(),
		"has_plaza_shadow": has_plaza_shadow,
		"has_movie": has_movie,
		"has_fourth_flash": has_fourth_flash,
		"has_ticket": has_ticket, "has_photo": has_photo, "has_ship_shadow": has_ship_shadow,
		"has_wuqi_warning": has_wuqi_warning,
		"has_manifest": has_manifest, "has_warehouse_badge": has_warehouse_badge,
		"energy": energy, "cash": cash, "hp": hero.hp, "max_hp": hero.max_hp, "attack_bonus": attack_bonus,
		"meal_chapter": _meal_chapter, "snack_chapter": _snack_chapter,
		"supply_attack_scale": supply_attack_scale, "supply_damage_scale": supply_damage_scale,
	}


func _restore_progress(progress: Dictionary) -> void:
	rating.restore(progress.rating)
	has_plaza_shadow = progress.has_plaza_shadow
	has_movie = progress.has_movie
	has_fourth_flash = progress.has_fourth_flash
	has_ticket = progress.has_ticket
	has_photo = progress.has_photo
	has_ship_shadow = progress.has_ship_shadow
	has_wuqi_warning = progress.has_wuqi_warning
	has_manifest = progress.has_manifest
	has_warehouse_badge = progress.has_warehouse_badge
	energy = progress.energy
	cash = progress.cash
	hero.hp = progress.hp
	hero.max_hp = progress.max_hp
	attack_bonus = progress.attack_bonus
	_meal_chapter = progress.meal_chapter
	_snack_chapter = progress.snack_chapter
	supply_attack_scale = progress.supply_attack_scale
	supply_damage_scale = progress.supply_damage_scale


func luggage_count() -> int:
	var count := 0
	for i in LUGGAGE.size():
		if _luggage & (1 << i):
			count += 1
	return count


func _can_collect_luggage() -> bool:
	return stage == 0 and station != null and station.segment_left == Station.START_X and hero.hp > 0


func remaining_luggage() -> Array[Vector2]:
	var remaining: Array[Vector2] = []
	if _can_collect_luggage():
		for i in LUGGAGE.size():
			if not (_luggage & (1 << i)):
				remaining.append(LUGGAGE[i])
	return remaining


func _collect_luggage() -> void:
	if not _can_collect_luggage() or hero.height >= 28.0:
		return
	for i in LUGGAGE.size():
		if _luggage & (1 << i) or hero.pos.distance_to(LUGGAGE[i]) > 42.0:
			continue
		_luggage |= 1 << i
		if luggage_count() == LUGGAGE.size():
			cash += LUGGAGE_BONUS
			if station.segment_wave == 3:
				_station_entry.cash += LUGGAGE_BONUS


static func _recovery_hp(hp: int, max_hp: int) -> int:
	return maxi(hp, ceili(max_hp * 0.7))


func settled_street_hp() -> int:
	if station == null or not Station.has_segments(stage):
		return 0
	return hero.hp if state == "clear" else _station_entry.get("hp", hero.hp)


func checkpoint_data() -> Dictionary:
	var progress := _progress_snapshot()
	# The walk to the exit remains playable after the next stop is committed.
	var settled := state == "clear" and station != null and Station.is_street(stage) and station.cleared == station.waves.size()
	# Stay on streets with an optional clue until the player walks out.
	var passed := settled and stage not in [1, 4]
	var saved_stage := Route.next_stage(stage) if passed else stage
	var street := station if not passed else null
	var entry := _station_entry if station != null else _boss_entry
	if not settled and state not in ["rest", "won"] and not entry.is_empty():
		for key: String in entry:
			# District story items settle with the wave rewards at the next boundary.
			if Station.is_district(stage) or not key.begins_with("has_"):
				progress[key] = entry[key]
		progress.rating = entry.rating.duplicate()
		# A defeat resumes as a retry. Live bosses and traffic retain their actual entry HP.
		if is_assisted() and not Station.has_segments(stage) and (station != null or state == "lost"):
			progress.hp = progress.max_hp
	var fallback_stage := checkpoint_stage
	var fallback := _checkpoint.duplicate(true)
	if passed and Route.STOPS[saved_stage].type == "rest":
		progress.hp = _recovery_hp(progress.hp, progress.max_hp)
		fallback_stage = saved_stage
		fallback = progress.duplicate(true)
	if not fallback.is_empty():
		fallback.rating.hits = 0
		fallback.rating.remaining = 0.0
	progress.rating.hits = 0
	progress.rating.remaining = 0.0
	return {
		"deaths": deaths, "enemies_defeated": enemies_defeated, "used_assistance": used_assistance,
		"street_layout": Station.layout_id(saved_stage), "street_cleared": settled and not passed,
		"luggage": _luggage if street != null and street.segment_wave > 0 else 0,
		"segment_wave": street.segment_wave if street != null else 0,
		"segment_advance": street.segment_advance if street != null else 0,
		"street_attempt": street.attempt + int(state == "lost") if street != null else int(Station.is_street(saved_stage)),
		"ghost_room": ghost_room, "won": state == "won",
		"traffic": traffic != null, "traffic_failures": _traffic_failures, "traffic_assisted": _traffic_assisted,
		"boss_failures": _boss_failures, "boss_assisted": boss_assisted,
		"street_assisted": street != null and street.assisted,
		"checkpoint_stage": fallback_stage, "checkpoint": fallback,
		"stage": saved_stage, "street_roll": str(_street_roll), "progress": progress,
	}


# JSON decodes whole numbers as floats. Reject invalid values before touching the run.
static func _whole(value: Variant, minimum := 0, maximum := 2147483647) -> bool:
	return (value is int or value is float) and value >= minimum and value <= maximum and value == int(value)


static func _valid_progress(progress: Dictionary) -> bool:
	for key in ["has_plaza_shadow", "has_movie", "has_fourth_flash", "has_ticket", "has_photo",
			"has_ship_shadow", "has_wuqi_warning", "has_manifest", "has_warehouse_badge"]:
		if not progress.get(key) is bool:
			return false
	if not _whole(progress.get("max_hp"), 1) or not _whole(progress.get("hp"), 1, int(progress.max_hp)) \
			or not _whole(progress.get("energy"), 0, MAX_ENERGY) or not _whole(progress.get("cash")) \
			or not _whole(progress.get("attack_bonus")) or not _whole(progress.get("meal_chapter"), 0, 8) \
			or not _whole(progress.get("snack_chapter"), 0, 8) \
			or progress.get("supply_attack_scale") not in [1.0, 1.2] \
			or progress.get("supply_damage_scale") not in [1.0, 0.8] or not progress.get("rating") is Dictionary:
		return false
	var stats: Dictionary = progress.rating
	return _whole(stats.get("hits"), 0, 0) and _whole(stats.get("remaining"), 0, 0) \
		and _whole(stats.get("best")) and _whole(stats.get("points")) and stats.get("last_move") is String \
		and _whole(stats.get("repeats"), 0, BattleRating.REPEAT_POINTS.size() - 1) \
		and _whole(stats.get("rank"), 0, BattleRating.MAX_RANK) \
		and _whole(stats.get("peak"), int(stats.rank), BattleRating.MAX_RANK)


static func valid_checkpoint(data: Dictionary) -> bool:
	for key in ["used_assistance", "won", "traffic", "traffic_assisted", "boss_assisted", "street_assisted"]:
		if not data.get(key) is bool:
			return false
	for key in ["deaths", "enemies_defeated", "street_attempt", "traffic_failures", "boss_failures"]:
		if not _whole(data.get(key)):
			return false
	if not _whole(data.get("stage"), 0, Route.STOPS.size() - 1) \
			or not _whole(data.get("checkpoint_stage"), 0, Route.STOPS.size() - 1) \
			or not _whole(data.get("ghost_room"), -1, 5) or not data.get("street_roll") is String \
			or not data.street_roll.is_valid_int() or str(data.street_roll.to_int()) != data.street_roll \
			or not data.get("progress") is Dictionary or not _valid_progress(data.progress) \
			or not data.get("checkpoint") is Dictionary:
		return false
	var stop := int(data.stage)
	var wave = data.get("segment_wave", 0)
	var advance = data.get("segment_advance", 0)
	if not _whole(wave) or (wave != 0 and not Station.is_segment_start(stop, int(wave))) \
			or not _whole(advance, 0, STREET_CLEAR_CASH if wave > 0 else 0):
		return false
	if not data.has("street_layout"):
		# Only the original seven-wave station saved unversioned segments.
		if wave != 0 and (stop != 0 or wave not in [3, 6]):
			return false
	elif not data.street_layout is String:
		return false
	elif data.street_layout != Station.layout_id(stop):
		# Older layouts share street entrances and the station's twelve-wave route.
		if data.street_layout not in [PILOT_LAYOUT, STREET_LAYOUT] or (wave > 0 and stop != 0):
			return false
	if stop != 0 and advance != Station.segment_advance_at(stop, int(wave)):
		return false
	# These encounters cannot be replayed once their third segment is saved.
	if Station.is_district(stop) and Station.segment_index(stop, int(wave)) == 3:
		if (stop == Station.CHAOMA_STOP and not data.progress.has_ticket) \
				or (stop == Station.OUTLET_STOP and not data.progress.has_manifest) \
				or (stop == 25 and not data.progress.has_warehouse_badge):
			return false
	if not data.get("street_cleared", false) is bool:
		return false
	if data.get("street_cleared", false) and (stop not in [1, 4] or wave != 9 or data.street_assisted):
		return false
	if not _whole(data.get("luggage", 0), 0, 7 if stop == 0 and wave > 0 and data.has("street_layout") else 0):
		return false
	if (data.traffic and stop != Traffic.STAGE) or (data.ghost_room >= 0 and stop != Route.FINAL_STAGE) \
			or (data.won and (stop != Route.FINAL_STAGE or int(data.ghost_room) not in [-1, 5])) \
			or Station.is_street(stop) != (data.street_attempt > 0):
		return false
	if data.checkpoint_stage == 0:
		return data.checkpoint.is_empty() and (data.won or stop in [0, 1])
	if data.ghost_room >= 0:
		return data.checkpoint_stage == Route.FINAL_STAGE and _valid_progress(data.checkpoint)
	var shop := 0
	for index: int in Route.ORDER:
		if Route.STOPS[index].type == "rest":
			shop = index
		if index == stop:
			break
	return data.checkpoint_stage == shop and _valid_progress(data.checkpoint)


func resume_checkpoint(data: Dictionary) -> bool:
	if not valid_checkpoint(data):
		return false
	deaths = data.deaths
	enemies_defeated = data.enemies_defeated
	used_assistance = data.used_assistance
	checkpoint_stage = data.checkpoint_stage
	_checkpoint = data.checkpoint.duplicate(true)
	stage = data.stage
	ghost_room = data.ghost_room
	_street_roll = data.street_roll.to_int()
	started = true
	_traffic_failures = data.traffic_failures
	_traffic_assisted = data.traffic_assisted
	_boss_failures = data.boss_failures
	boss_assisted = data.boss_assisted
	_restore_progress(data.progress)
	_load_encounter(false, data.traffic)
	if data.won:
		enemies.clear()
		state = "won"
	if station != null:
		station.attempt = data.street_attempt
		station.assisted = data.street_assisted
		if data.has("street_layout"):
			_luggage = data.get("luggage", 0)
			station.resume_segment(data.get("segment_wave", 0), data.get("segment_advance", 0))
		hero.pos.x = station.segment_left
		# Older bridge saves recorded the photo before the player walked out.
		var answered := stage == Route.BRIDGE_STAGE and has_ticket and has_photo
		if answered or data.get("street_cleared", false):
			station.cleared = station.waves.size()
			station.assisted = false
			# The bridge starts with an unscrolled camera. Resume at the encounter.
			hero.pos.x = station.waves[0].at if answered else station.exit_x - 120.0
			state = "clear"
	if Route.STOPS[stage].type == "boss":
		_boss_entry = _progress_snapshot()
	return true


func is_assisted() -> bool:
	if traffic != null:
		return _traffic_assisted
	if station != null:
		return station.assisted
	return boss_assisted and Route.STOPS[stage].type == "boss"


func can_retry() -> bool:
	return state == "lost" and (station != null or checkpoint_stage > 0 or can_retry_boss())


func can_retry_boss() -> bool:
	return state == "lost" and Route.STOPS[stage].type == "boss"


func can_accept_boss_assistance() -> bool:
	var losses := _traffic_failures if traffic != null else _boss_failures
	return can_retry_boss() and losses >= 3 and not is_assisted()


func retry_boss(with_assistance := false) -> void:
	if not can_retry_boss() or (with_assistance and not can_accept_boss_assistance()):
		return
	if with_assistance:
		used_assistance = true
		if traffic != null:
			_traffic_assisted = true
		else:
			boss_assisted = true
	_restore_progress(_boss_entry)
	if is_assisted():
		hero.hp = hero.max_hp
		_boss_entry.hp = hero.hp
	_load_encounter(false, traffic != null)
	if ghost_enemy != null:
		ghost_enemy.skip_intro()


func can_accept_street_assistance() -> bool:
	return state == "lost" and station != null and station.attempt >= 3 and not station.assisted


func retry_checkpoint(with_assistance := false) -> void:
	if state != "lost" or (with_assistance and not can_accept_street_assistance()):
		return
	if station != null:
		used_assistance = used_assistance or with_assistance
		station.assisted = station.assisted or with_assistance
		_restore_progress(_station_entry)
		hero.hp = hero.max_hp if station.assisted else _recovery_hp(hero.hp, hero.max_hp)
		# A segment save retains settled HP even after an assisted retry.
		if not Station.has_segments(stage):
			_station_entry.hp = hero.hp
		_load_encounter(true)
		return
	if ghost_room >= 0:
		_restore_progress(_checkpoint)
		_enter_ghost_room(0)
		return
	if checkpoint_stage == 0:
		reset()
		return
	stage = checkpoint_stage
	_restore_progress(_checkpoint)
	hero.hp = hero.max_hp
	_load_encounter()


func _calling_father() -> bool:
	return executive != null and executive.phase == "call"


func _has_living_enemy() -> bool:
	for foe in enemies:
		if foe.hp > 0:
			return true
	return false


func can_special() -> bool:
	if ghost_enemy != null and ghost_enemy.in_intro():
		return false
	if chapter_boss != null and chapter_boss.in_handoff():
		return false
	return started and state == "fight" and not _calling_father() and hero.hp > 0 and energy >= ENERGY_BAR \
		and team_time < 0.0 and super_time < 0.0 and _has_living_enemy()


func special_tier(held: float) -> int:
	if energy >= MAX_ENERGY and held >= ULTIMATE_HOLD - 1e-9:
		return 3
	if energy >= TEAM_COST and held >= TEAM_HOLD - 1e-9:
		return 2
	return 1 if energy >= ENERGY_BAR else 0


func special_kind(tier: int, _move: Vector2, _facing: int) -> String:
	match tier:
		1: return "power"
		2: return "team"
		3: return "ultimate"
	return ""


func _reset_hero_action() -> void:
	_drop_parcel()
	_clear_specials()
	_chain_time = 0.0
	_ground_chain = GroundChain.NONE
	_cancel_punch_dash()
	_jump_velocity = 0.0
	hero.pose = "idle"
	hero._pose_time = 0.0
	hero._recovery = 0.0
	hero.walk_weight = 0.0
	hero.ground_punch_facing = 0
	hero.air_punch_facing = 0
	hero.kick_facing = 0
	hero.air_kick = false
	hero.spin_kick = false
	hero.knee_kick = false


func use_special(held: float, move: Vector2, facing: int) -> bool:
	if not can_special():
		return false
	var tier := special_tier(held)
	if tier == 2:
		return call_team()
	_add_noise()
	energy -= tier * ENERGY_BAR
	if tier == 1:
		_drop_parcel()
		_chain_time = 0.0
		_ground_chain = GroundChain.NONE
		power_time = POWER_DURATION
		return true
	super_kind = special_kind(tier, move, facing)
	_reset_hero_action()
	super_time = 0.0
	super_origin = hero.pos
	_super_height = hero.height
	hero.facing = facing
	return true


func super_impact_time() -> float:
	return 0.48


func super_duration() -> float:
	return 1.12


func _end_super() -> void:
	super_time = -1.0
	super_kind = ""
	super_hits.clear()
	hero.height = 0.0


func _step_super(dt: float) -> float:
	var impact := super_impact_time()
	var previous := super_time
	super_time += dt
	var windup := minf(1.0, super_time / impact)
	var travel := clampf((windup - 0.3) / 0.7, 0.0, 1.0)
	hero.pos = _bounds(super_origin + Vector2(hero.facing * ULTIMATE_TRAVEL * travel, 0))
	hero.height = _super_height * (1.0 - windup)
	if previous < impact and super_time >= impact - 1e-9:
		super_time = maxf(super_time, impact)
		_super_impact()
	var remaining := super_time - super_duration()
	if remaining < -1e-9:
		return 0.0
	if station == null and not enemies.is_empty():
		if enemies[0].hp > 0 and not _calling_father():
			boss_stun = BOSS_STUN_DURATION
		_remove_defeated(0)
	_end_super()
	return remaining if remaining > 1e-9 else 0.0


func _super_impact() -> void:
	for enemy in enemies:
		if enemy.hp > 0:
			super_hits.append(enemy.pos)
	_sweep_impact(super_origin, ULTIMATE_DAMAGE)


func can_call_team() -> bool:
	return energy >= TEAM_COST and can_special()


func call_team() -> bool:
	if not can_call_team():
		return false
	_add_noise()
	energy -= TEAM_COST
	_reset_hero_action()
	hero.height = 0.0
	boss_stun = 0.0
	team_time = 0.0
	team_origin = hero.pos
	# Retain defeated targets and pre-impact positions for the entire cinematic.
	for enemy in enemies:
		if enemy.hp > 0:
			team_targets.append(enemy)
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
		_sweep_impact(team_origin, TEAM_DAMAGE)
	if team_time < TEAM_DURATION - 1e-9:
		return 0.0
	var remaining := team_time - TEAM_DURATION
	_end_team()
	if station == null:
		if enemies[0].hp == 0:
			_remove_defeated(0)
		elif not _calling_father():
			boss_stun = BOSS_STUN_DURATION
	return remaining if remaining > 1e-9 else 0.0


func _sweep_impact(origin: Vector2, damage: int) -> void:
	if station != null:
		station.projectiles.clear()
		street_events.hit(damage)
	for index in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[index]
		var hp_before := enemy.hp
		if hp_before == 0:
			continue
		var move := "team" if team_time >= 0.0 else "ultimate"
		if enemy.kind == 3:
			_break_locked = false
			for controller in [market, museum, executive, chapter_boss, ghost_enemy]:
				if controller != null:
					controller.interrupt(enemy)
			_damage_boss(enemy, damage, true)
			if enemy.hp < hp_before:
				rating.hit(move)
			# Keep the boss visible until the cinematic finishes, even on a lethal hit.
			continue
		if enemy.elite or enemy.guardian or enemy.porter or enemy.kind == Station.GHOST_KIND or enemy._style == "kingpin":
			var direction := 1 if enemy.pos.x >= origin.x else -1
			_receive_hit(enemy, damage, 120.0, direction, 0.0)
			enemy.facing = -direction
			enemy.pose = "knocked_down"
			enemy._pose_time = 0.75
			enemy.rush_return = false
			enemy._riposte_pending = false
			enemy.block_time = 0.0
		else:
			enemy.hp = 0
		if enemy.hp < hp_before:
			rating.hit(move)
		_remove_defeated(index)


# Ground attack intervals include the ticks when hit-stop freezes the fighters.
func tick_ground_attack_interval(dt: float) -> void:
	hero._recovery = maxf(0.0, hero._recovery - dt)


func remaining_ground_hits() -> int:
	if hero.height > 0.0 or is_zero_approx(_chain_time):
		return 0
	match _ground_chain:
		GroundChain.JAB, GroundChain.KICK:
			return 2
		GroundChain.CROSS, GroundChain.KNEE:
			return 1
	return 0


func can_attack() -> bool:
	return grabbed == null and team_time < 0.0 and super_time < 0.0 and state != "rest" and hero._pose_time == 0 and is_zero_approx(hero._recovery)


func can_jump() -> bool:
	return grabbed == null and team_time < 0.0 and super_time < 0.0 and hero.height == 0 and hero._pose_time == 0


func _step_hero(dt: float, move: Vector2, punch: bool, kick: bool, jump: bool,
		charged := false, repeat_kick := false, controls: Controls = null, charging := false) -> void:
	_tick_fighter(hero, dt)
	hero.frost_time = maxf(0.0, hero.frost_time - dt)
	if hero.pose != "punch" or hero._pose_time == 0.0:
		parcel_swing = false
	_chain_time = maxf(0.0, _chain_time - dt)
	guard_flash = maxf(0.0, guard_flash - dt)
	if is_zero_approx(guard_flash):
		perfect_guard = false
	var guard_counter := counter_time > 0.0
	counter_time = maxf(0.0, counter_time - dt)
	_perfect_time = maxf(0.0, _perfect_time - dt)
	if _dash_jump_left >= 0.0:
		_dash_jump_left -= dt
		if hero.pose not in ["dodge", "idle", "walk"] or move.x * hero.dodge_direction.x < 0.0:
			_dash_jump_left = -1.0
	_dodge_cooldown = maxf(0.0, _dodge_cooldown - dt)
	if grabbed != null:
		grab_shield = controls != null and controls.guard_held
		grab_remaining -= dt
		if grabbed.hp <= 0 or not enemies.has(grabbed):
			_release_grab()
		elif grab_remaining <= 1e-9:
			hero.pos = _bounds(hero.pos - Vector2(hero.facing * 48.0, 0))
			hero._recovery = 0.25
			_release_grab()
		elif controls != null and (controls.grab_pressed or controls.punch_pressed or controls.kick_pressed):
			_finish_grab(move, controls)
		return
	if hero.pose == "throw" and hero._pose_time > 0.0:
		return
	hero.grab_facing = 0
	if dodge_counter_time > 0.0 and controls != null and hero.height == 0.0 and not dashing \
			and (hero.pose == "dodge" or can_attack()) \
			and (controls.punch_pressed or controls.kick_pressed or controls.grab_pressed):
		dodge_counter_time = 0.0
		hero.pose = "idle"
		hero._pose_time = 0.0
		if controls.grab_pressed:
			_try_grab(true)
		else:
			_hero_attack(controls.kick_pressed, false, false, true)
		return
	# Accept the input sampled on the final visible tick before closing the window.
	dodge_counter_time = maxf(0.0, dodge_counter_time - dt)
	if dodge_counter_time <= 1e-9:
		dodge_counter_time = 0.0
	# Jump cancels the dodge pose and its protection, but not its cooldown.
	if hero.pose == "dodge" and jump:
		if hero.invuln <= hero._pose_time + 1e-9:
			hero.invuln = 0.0
		hero._can_evade = false
		hero._pose_time = 0.0
		hero.pose = "idle"
	if hero.pose == "dodge" and hero._pose_time > 1e-9:
		_step_dodge(minf(dt, hero._pose_time))
		if hero._pose_time <= DODGE_TIME - PERFECT_DODGE_TIME + 1e-9 \
				and controls != null and (controls.punch_pressed or controls.kick_pressed):
			hero.facing = int(hero.dodge_direction.x)
			_hero_attack(controls.kick_pressed, false)
		return
	if carrying_parcel and controls != null and controls.parcel_down and (controls.punch_pressed or controls.kick_pressed) \
			and not controls.grab_pressed and not controls.guard_held and not controls.guard_pressed \
			and not jump and not charging and controls.dash_direction == 0 and can_attack():
		_attack_with_parcel(controls.kick_pressed)
		return
	var other_action := punch or kick or jump or charging
	if controls != null:
		other_action = other_action or controls.guard_held or controls.guard_pressed \
			or (controls.dash_direction != 0 and _dodge_cooldown <= 1e-9)
	var dropping := carrying_parcel and other_action
	if dropping:
		_drop_parcel()
	if controls != null and hero.height == 0.0 and can_attack() and not dashing:
		if counter_time > 0.0 and (controls.punch_pressed or controls.kick_pressed):
			counter_time = 0.0
			_hero_attack(controls.kick_pressed, false)
			return
		if controls.grab_pressed and not dropping and _grab_or_cargo(controls.grab_down, guard_counter, other_action):
			return
		if _defend(controls, dt):
			return
	if hero.pose in ["hurt", "knocked_down"] and hero._pose_time > 0.0:
		move = Vector2.ZERO

	if jump and not dashing and can_jump():
		dodge_counter_time = 0.0
		# Only a jump can cancel spin recovery, and only during a live launch.
		if hero.spin_kick and kick_connected and hero._recovery > 0.0:
			for enemy in enemies:
				if enemy.pose == "launched" and not enemy.thrown and enemy.is_light() \
						and enemy.launch_progress > 0.0 and enemy.launch_progress < 1.0:
					hero._recovery = 0.0
					break
		if _ground_chain in [GroundChain.KICK, GroundChain.KNEE]:
			_chain_time = 0.0
		if _dash_jump_left >= -1e-9:
			hero.dash_jump_direction = int(hero.dodge_direction.x)
			hero.facing = hero.dash_jump_direction
		_dash_jump_left = -1.0
		_jump_velocity = 475.0
	if hero.height > 0.0 or _jump_velocity > 0.0:
		hero.height = maxf(0.0, hero.height + _jump_velocity * dt)
		_jump_velocity -= 1460.0 * dt

	if hero.height == 0.0 or hero.pose in ["hurt", "knocked_down"] or move.x * hero.dash_jump_direction < 0.0:
		hero.dash_jump_direction = 0
	if not dashing and absf(move.x) > 0.01:
		hero.facing = 1 if move.x > 0.0 else -1
	if charged and punch and not kick and not dashing and can_attack():
		_chain_time = 0.0
		hero.ground_punch_facing = 0
		hero.air_punch_facing = 0
		hero.dash_jump_direction = 0
		_ground_chain = GroundChain.NONE
		kick_connected = false
		hero.spin_kick = false
		hero.knee_kick = false
		hero.air_kick = false
		hero.kick_facing = 0
		_punch_dash_end = (hero.pos + Vector2(hero.facing * PUNCH_DASH_DISTANCE, 0.0)).x
	if dashing:
		_step_punch_dash(dt)
		return

	var speed: float = HERO_SPEED if hero._pose_time == 0.0 or charging else HERO_SPEED * 0.55
	if hero.frost_time > 0.0:
		speed *= 0.65
	var travel := Vector2(move.x, move.y * 0.55) * speed * dt
	if hero.dash_jump_direction != 0:
		travel.x = hero.dash_jump_direction * DODGE_SPEED * dt
	var next := _hero_destination(hero.pos + travel)
	if hero.dash_jump_direction != 0 and not is_equal_approx(next.x, hero.pos.x + travel.x):
		hero.dash_jump_direction = 0
	var distance := hero.pos.distance_to(next)
	hero.pos = next
	var ground_moving := hero.height == 0.0 and distance > 0.0
	hero.walk_weight = move_toward(hero.walk_weight, 1.0 if ground_moving else 0.0, WALK_BLEND_SPEED * dt)
	if hero.walk_weight == 0.0:
		hero.walk_distance = 0.0
	if ground_moving:
		hero.walk_distance += distance
		hero.walk_phase = fposmod(hero.walk_phase + distance * TAU / WALK_CYCLE_DISTANCE, TAU)

	if hero._pose_time == 0.0:
		hero.pose = "walk" if distance > 0.0 else "idle"
		if hero.height > 0.0:
			hero.pose = "jump"
		if can_attack() and (punch or kick):
			_hero_attack(kick, false, repeat_kick)
			# Only a confirmed ground combo earns the shorter interval, once per swing.
			if _ground_chain in [GroundChain.JAB, GroundChain.CROSS] and _chain_time > 0.0:
				hero._recovery -= STRAIGHT_HIT_RECOVERY_BONUS


func _clear_specials() -> void:
	_release_grab()
	guard_flash = 0.0
	perfect_guard = false
	counter_time = 0.0
	dodge_counter_time = 0.0
	dodge_point = Vector2.ZERO
	dodge_facing = 0
	hero._can_evade = false
	_perfect_time = 0.0
	_dodge_cooldown = 0.0
	hero.dodge_direction = Vector2.ZERO
	hero.dash_jump_direction = 0
	_dash_jump_left = -1.0
	hero.grab_facing = 0
	if hero.pose == "dodge":
		hero.invuln = 0.0
	if hero.pose in ["guard", "dodge", "throw"]:
		hero.pose = "idle"
		hero._pose_time = 0.0


func _defend(controls: Controls, dt: float) -> bool:
	if controls.guard_held or controls.guard_pressed:
		if hero.pose != "guard":
			_perfect_time = 0.15 if controls.guard_pressed else 0.0
		hero.pose = "guard"
	elif controls.dash_direction != 0 and _dodge_cooldown <= 1e-9:
		hero._can_evade = hero.invuln <= 0.0
		hero.pose = "dodge"
		hero._pose_time = DODGE_TIME
		hero.invuln = maxf(hero.invuln, DODGE_TIME)
		hero.dodge_direction = Vector2(signi(controls.dash_direction), 0)
		_dodge_cooldown = 0.55
		_dash_jump_left = DODGE_TIME + DASH_JUMP_GRACE
		_step_dodge(minf(dt, DODGE_TIME))
	else:
		return false
	_chain_time = 0.0
	hero.walk_weight = 0.0
	return true


func _reward_perfect_defense(dodge: bool) -> void:
	if traffic != null:
		if traffic.defense_rewarded:
			return
		traffic.defense_rewarded = true
	rating.perfect_defense()
	if dodge:
		energy = mini(MAX_ENERGY, energy + 1)


func _on_perfect_dodge() -> void:
	_reward_perfect_defense(true)
	dodge_counter_time = DODGE_COUNTER_TIME
	dodge_point = hero.pos
	dodge_facing = int(hero.dodge_direction.x)


func _step_dodge(dt: float) -> void:
	hero.pos = _hero_destination(hero.pos + hero.dodge_direction * DODGE_SPEED * dt)


func _grab_or_cargo(down: bool, guard_counter: bool, other_action: bool) -> bool:
	if carrying_parcel:
		if down:
			_drop_parcel()
		else:
			hero.pose = "throw"
			hero._pose_time = THROW_TIME
			hero._recovery = THROW_TIME
			carrying_parcel = false
			parcel_pos = hero.pos
			parcel_direction = hero.facing
			_parcel_start_x = parcel_pos.x
		return true
	if _try_grab():
		counter_time = 0.0
		return true
	if guard_counter:
		return false
	if not other_action and can_use_fixture() and (not down or district_prop.kind == "bin"):
		district_prop.launch(hero.facing, down, station.enemy_left, station.enemy_right)
		_chain_time = 0.0
		hero.pose = "throw"
		hero._pose_time = THROW_TIME
		hero._recovery = THROW_TIME
		prop_cues.append("station_whoosh")
		return true
	if down:
		if other_action or not can_pick_parcel():
			return false
		hero.pose = "idle"
		_perfect_time = 0.0
		carrying_parcel = true
		cargo_has_top = false
		parcel_pos = Vector2.ZERO
		_chain_time = 0.0
		return true
	if not can_push_cargo():
		var heavy := _grab_target(false, true)
		if other_action or heavy == null:
			return false
		_chain_time = 0.0
		hero.pose = "grab"
		hero._pose_time = 0.18
		hero._recovery = 0.35
		_receive_hit(heavy, 0, 12.0, hero.facing, 0.0)
		return true
	_chain_time = 0.0
	hero.pose = "kick"
	hero.kick_facing = hero.facing
	hero.air_kick = false
	hero.spin_kick = false
	hero.knee_kick = false
	# The pile moves immediately, so start with the leg extending.
	hero._pose_time = KICK_POSE_TIME - 4.0 / 60.0
	hero._recovery = GROUND_KICK_HIT_INTERVAL
	kick_connected = false
	cargo_pushed = true
	cargo_direction = hero.facing
	var distance := CART_RANGE if cargo_is_cart else CARGO_RANGE
	_cargo_end_x = _enemy_bounds(cargo_pos + Vector2(distance * cargo_direction, 0)).x
	return true


func _attack_with_parcel(kick: bool) -> void:
	attack_count += 1
	_add_noise()
	kick_connected = false
	_chain_time = 0.0
	hero.pose = "kick" if kick else "punch"
	hero.punch_step = 0
	hero.ground_punch_facing = 0 if kick else hero.facing
	hero.air_punch_facing = 0
	hero.kick_facing = hero.facing if kick else 0
	hero.air_kick = false
	hero.spin_kick = false
	hero.knee_kick = false
	# Match the pile kick's extending leg as the carton starts moving.
	hero._pose_time = KICK_POSE_TIME - 4.0 / 60.0 if kick else PUNCH_POSE_TIME
	hero._recovery = GROUND_KICK_MISS_INTERVAL if kick else GROUND_PUNCH_INTERVALS[0]
	carrying_parcel = false
	parcel_swing = not kick
	_parcel_kicked = kick
	parcel_pos = hero.pos
	parcel_direction = hero.facing
	_parcel_start_x = parcel_pos.x


func _drop_parcel() -> void:
	if carrying_parcel:
		carrying_parcel = false
		parcel_pos = _bounds(hero.pos + Vector2(hero.facing * 52.0, 0))


func can_use_fixture() -> bool:
	return district_prop != null and not district_prop.used and district_prop.kind in ["cone", "bin"] \
		and _can_reach_cargo(district_prop.pos) and not can_pick_parcel() and not can_push_cargo()


func can_pick_parcel() -> bool:
	if cargo_has_top:
		return can_push_cargo()
	return parcel_direction == 0 and _can_reach_cargo(parcel_pos)


func can_push_cargo() -> bool:
	return cargo_direction == 0 and _can_reach_cargo(cargo_pos)


func _can_reach_cargo(pos: Vector2) -> bool:
	if carrying_parcel or pos == Vector2.ZERO or state != "fight" or not can_attack() \
			or hero.height > 0.0 or dashing or counter_time > 0.0 or dodge_counter_time > 0.0:
		return false
	var offset := pos - hero.pos
	var forward := offset.x * hero.facing
	return forward >= -20.0 and forward <= 80.0 and absf(offset.y) <= THROW_LANE and _grab_target() == null


func _grab_target(turn_around := false, stagger_heavy := false) -> Fighter:
	var target: Fighter
	var nearest := INF
	for enemy: Fighter in enemies:
		if stagger_heavy:
			if enemy.kind not in [1, 2] or enemy.elite or enemy._style != "heavy" or enemy.pose not in ["idle", "walk", "brace"]:
				continue
		elif not enemy.is_light():
			continue
		if enemy.hp <= 0 or enemy.pose in ["launched", "knocked_down"]:
			continue
		var offset := enemy.pos - hero.pos
		var forward := offset.x * hero.facing
		if (not turn_around and forward < 0.0) or absf(forward) > 95.0 or absf(offset.y) > 42.0:
			continue
		if offset.length_squared() < nearest:
			nearest = offset.length_squared()
			target = enemy
	return target


func _try_grab(turn_around := false) -> bool:
	grabbed = _grab_target(turn_around)
	if grabbed == null:
		return false
	if turn_around and grabbed.pos.x != hero.pos.x:
		hero.facing = 1 if grabbed.pos.x > hero.pos.x else -1
	_chain_time = 0.0
	grab_remaining = GRAB_TIME
	hero.pose = "grab"
	hero.grab_facing = hero.facing
	hero.walk_weight = 0.0
	grabbed.pose = "hurt"
	if grabbed.old_city == "queen":
		_command_mannequin(0.0)
	grabbed.facing = -hero.facing
	grabbed._pose_time = 0.0
	grabbed.rush_return = false
	grabbed._riposte_pending = false
	grabbed.block_time = 0.0
	var feet := hero.pos + Vector2(hero.facing * 65.0, 0)
	grabbed.pos = _enemy_bounds(feet) if station != null else _bounds(feet)
	return true


func _finish_grab(move: Vector2, controls: Controls) -> void:
	var target := grabbed
	var throwing := controls.grab_pressed
	_release_grab(throwing)
	var knee := not throwing and controls.punch_pressed
	if throwing and move.x * hero.grab_facing < 0.0:
		hero.facing = -hero.grab_facing
	attack_count += 1
	_add_noise()
	kick_connected = not throwing
	hero.kick_facing = hero.facing if not throwing else 0
	hero.spin_kick = false
	hero.air_kick = false
	hero.knee_kick = knee
	hero.pose = "throw" if throwing else "kick"
	hero._pose_time = THROW_TIME if throwing else KICK_POSE_TIME
	hero._recovery = THROW_TIME if throwing else GROUND_KICK_HIT_INTERVAL
	var base_damage := 30 if throwing else (15 if knee else 24)
	var damage := _strike_damage(base_damage)
	var hp_before := target.hp
	_receive_hit(target, damage, 10.0 if knee else 0.0, hero.facing, 0.0)
	if target.hp < hp_before:
		rating.hit("throw" if throwing else ("grab_knee" if knee else "grab_kick"))
	if not knee:
		_launch(target, throwing)
	energy = mini(MAX_ENERGY, energy + 1)
	_remove_defeated(enemies.find(target))


func _release_grab(throwing := false) -> void:
	if grabbed == null:
		return
	if not throwing:
		hero.grab_facing = 0
	if grabbed.hp > 0:
		grabbed.pose = "idle"
	grabbed = null
	grab_shield = false
	grab_remaining = 0.0
	if hero.pose == "grab":
		hero.pose = "idle"


func _hero_destination(feet: Vector2) -> Vector2:
	var next := _bounds(feet)
	if district_prop != null:
		next = district_prop.constrain(hero.pos, next)
	if station != null:
		for enemy: Fighter in enemies:
			if enemy.pose == "brace":
				# The outer lanes at the curb and road edge stay open.
				if absf(next.y - 600.0) > 50.0:
					continue
			elif enemy.pose != "canopy" or absf(next.y - enemy.pos.y) > Station.STALL_LANE:
				continue
			var barrier := enemy.pos.x + enemy.facing * 42.0
			if (hero.pos.x - barrier) * enemy.facing >= 0.0 and (next.x - barrier) * enemy.facing < 0.0:
				next.x = barrier
	return next


func _cancel_punch_dash() -> void:
	# A hit already landed even if a projectile or a special interrupts the follow-through.
	if dashing and not _punch_contacts.is_empty():
		attack_count += 1
		_add_noise()
	_punch_contacts.clear()
	_punch_dash_end = INF


func _stall_blocks(enemy: Fighter) -> bool:
	return enemy.kind == Station.STALL_KIND and not enemy.guardian and enemy.pose in ["warn", "canopy"] \
		and (hero.pos.x - enemy.pos.x) * enemy.facing > -18.0


func _patrol_blocks(enemy: Fighter) -> bool:
	return enemy._style in ["patrol", "shoulder"] and enemy.pose in ["idle", "walk"] \
		and enemy._recovery == 0.0 and (hero.pos.x - enemy.pos.x) * enemy.facing > -18.0


func _step_punch_dash(dt: float) -> void:
	var barrier := INF
	var targets: Array[Fighter] = []
	for enemy in enemies:
		if enemy in _punch_contacts or not _in_reach(hero, enemy, INF, CHARGED_PUNCH_LANE):
			continue
		if enemy.kind in [3, Station.GHOST_KIND] or enemy.guardian or enemy.porter \
				or _stall_blocks(enemy) or _patrol_blocks(enemy):
			barrier = minf(barrier, (enemy.pos.x - hero.pos.x) * hero.facing)
		else:
			targets.append(enemy)
	if district_prop != null and district_prop.in_reach(hero.pos, hero.facing, INF, CHARGED_PUNCH_LANE):
		barrier = minf(barrier, (district_prop.pos.x - hero.pos.x) * hero.facing)
	var stop_distance := maxf(0.0, barrier - PUNCH_DASH_STOP)
	var remaining := (_punch_dash_end - hero.pos.x) * hero.facing
	var travel := minf(stop_distance, minf(remaining, PUNCH_DASH_SPEED * dt))
	var destination := hero.pos + Vector2(hero.facing * travel, 0.0)
	# Avoid accumulating Vector2 rounding error at the outer edge of the final punch.
	if stop_distance >= remaining and is_equal_approx(destination.x, _punch_dash_end):
		destination.x = _punch_dash_end
	var next := _hero_destination(destination)
	var moved := (next.x - hero.pos.x) * hero.facing
	hero.walk_weight = move_toward(hero.walk_weight, 0.0, WALK_BLEND_SPEED * dt)
	hero.pose = "punch"
	hero.punch_step = 1
	hero._pose_time = PUNCH_POSE_TIME

	# Sweep from the old position so a long frame cannot skip point-blank contacts.
	targets.sort_custom(func(a: Fighter, b: Fighter) -> bool: return a.pos.x * hero.facing < b.pos.x * hero.facing)
	for enemy in targets:
		var gap := (enemy.pos.x - hero.pos.x) * hero.facing
		if gap > moved + PUNCH_DASH_STOP or gap > barrier:
			break
		var braced := enemy.pose == "brace"
		_punch_contacts.append(enemy)
		_strike_enemy(enemies.find(enemy), _strike_damage(CHARGED_PUNCH_DAMAGE), false, true, GroundChain.NONE, false)
		# A shield broken on contact can open the rest of this frame's path.
		if braced and next.x != destination.x:
			next = _hero_destination(destination)
			moved = (next.x - hero.pos.x) * hero.facing

	hero.pos = next
	if next.x == _punch_dash_end or travel == stop_distance or next.x != destination.x:
		_punch_dash_end = INF
		# Round the tip in world space just like a target placed at maximum reach.
		var tip := hero.pos + Vector2(hero.facing * CHARGED_PUNCH_REACH, 0.0)
		var reach := minf(absf(tip.x - hero.pos.x), barrier - moved)
		_hero_attack(false, true, false, false, reach)
		_punch_contacts.clear()


func _face_counter_target(reach: float, lane: float) -> void:
	var nearest := INF
	for enemy: Fighter in enemies:
		var offset := enemy.pos - hero.pos
		if enemy.hp <= 0 or absf(offset.x) > reach or absf(offset.y) > lane:
			continue
		if offset.length_squared() < nearest:
			nearest = offset.length_squared()
			if offset.x != 0.0:
				hero.facing = int(signf(offset.x))


func _add_noise() -> void:
	if station == null or station.noise >= Station.NOISE_LIMIT:
		return
	for enemy in enemies:
		if enemy.kind == Station.GUARDIAN_KIND:
			station.noise += 1
			return


func _hero_attack(kick: bool, charged: bool, repeat_kick: bool = false, dodge_counter := false,
		charged_reach := CHARGED_PUNCH_REACH) -> void:
	attack_count += 1
	_add_noise()
	kick_connected = false
	var heavy_attack := kick or charged
	var attack_range := charged_reach if charged else (165.0 if kick else 145.0)
	var lane := CHARGED_PUNCH_LANE if heavy_attack else 42.0
	if dodge_counter:
		_face_counter_target(attack_range, lane)
	hero.kick_facing = hero.facing if kick else 0
	hero.air_kick = kick and hero.height > 0.0
	var chain := _ground_chain if hero.height == 0.0 and not is_zero_approx(_chain_time) else GroundChain.NONE
	hero.spin_kick = kick and not repeat_kick and (hero.pose == "dodge" or chain in [GroundChain.CROSS, GroundChain.KNEE])
	hero.knee_kick = kick and not repeat_kick and chain in [GroundChain.JAB, GroundChain.KICK]
	hero.pose = "kick" if kick else "punch"
	hero._pose_time = KICK_POSE_TIME if kick else PUNCH_POSE_TIME
	var base_damage := CHARGED_PUNCH_DAMAGE if charged else (24 if kick else 15)
	if dodge_counter:
		base_damage = roundi(base_damage * 1.5)
	var damage := _strike_damage(base_damage)
	var clock_offset := street_events.puppet - hero.pos
	var forward := clock_offset.x * hero.facing
	if forward >= -20.0 and forward <= attack_range and absf(clock_offset.y) <= lane:
		street_events.hit(_strike_damage(base_damage, false))
	if charged or (not kick and chain == GroundChain.KICK):
		hero.punch_step = 1
	elif chain == GroundChain.KNEE and not kick:
		hero.punch_step = 2
	elif not kick:
		hero.punch_step = (hero.punch_step + 1) % 3 if _chain_time > 0.0 else 0
	if district_prop != null and district_prop.in_reach(hero.pos, hero.facing, attack_range, lane):
		# Match HeroView's straight and kick/hook contact frames.
		district_prop.strike(hero.facing, 0.10 if kick or hero.punch_step == 2 else 0.05)
	# Keep the drawing aimed through hit-stop, even if movement reverses on contact.
	hero.ground_punch_facing = hero.facing if not heavy_attack and hero.height == 0.0 else 0
	hero.air_punch_facing = hero.facing if not heavy_attack and hero.height > 0.0 else 0
	_ground_chain = GroundChain.NONE
	if hero.knee_kick:
		_ground_chain = GroundChain.KNEE
	elif kick and not hero.air_kick and not repeat_kick and not hero.spin_kick:
		_ground_chain = GroundChain.KICK
	elif hero.ground_punch_facing != 0:
		if hero.punch_step == 0:
			_ground_chain = GroundChain.JAB
		elif chain == GroundChain.JAB:
			_ground_chain = GroundChain.CROSS
	_chain_time = 0.0

	for index in range(enemies.size() - 1, -1, -1):
		var enemy: Fighter = enemies[index]
		if not _in_reach(hero, enemy, attack_range, lane):
			continue
		if charged and enemy in _punch_contacts:
			continue
		_strike_enemy(index, damage, kick, charged, chain, dodge_counter)

	if kick and hero.height == 0.0:
		hero._recovery = GROUND_KICK_HIT_INTERVAL if kick_connected else GROUND_KICK_MISS_INTERVAL
	elif not heavy_attack and hero.height == 0.0:
		hero._recovery = GROUND_PUNCH_INTERVALS[hero.punch_step]
	else:
		hero._recovery = 0.42 if heavy_attack else 0.26


func _strike_enemy(index: int, damage: int, kick: bool, charged: bool, chain: GroundChain, dodge_counter: bool) -> void:
	var enemy := enemies[index]
	var heavy_attack := kick or charged
	var hp_before := enemy.hp
	if enemy.kind == 3:
		var weakness := boss_weakness()
		var breaks := (weakness == "charge" and charged) \
			or (weakness == "air_kick" and hero.air_kick) \
			or (weakness == "air_punch" and not heavy_attack and hero.height > 0.0) \
			or (weakness == "spin_kick" and hero.spin_kick)
		if breaks:
			_boss_controller().interrupt(enemy)
			boss_stun = BREAK_STUN
			_break_locked = true
		_damage_boss(enemy, damage)
	else:
		if _stall_blocks(enemy):
			return
		var front := (hero.pos.x - enemy.pos.x) * enemy.facing > -18.0
		if enemy.district >= 0 and enemy.pose == "warn" and enemy.street_move == "captain_guard" and not dodge_counter:
			var facing := (hero.pos.x - enemy.pos.x) * enemy.facing >= 0.0
			if DistrictGuardians.blocks(_district_snapshot(enemy), {"front": facing, "charged": charged}):
				enemy.block_time = 0.25
				return
		if enemy.pose == "brace" and front and not charged:
			enemy.block_time = 0.25
			return
		if _patrol_blocks(enemy):
			enemy.block_time = 0.25
			enemy._riposte_pending = enemy._style == "patrol"
			return
		if enemy.has_armor(charged):
			enemy.hp = maxi(0, enemy.hp - damage)
		else:
			var light := enemy.is_light()
			var launch := hero.spin_kick and light
			var push := 62.0 if heavy_attack and not (hero.knee_kick and light) else 10.0
			_receive_hit(enemy, damage, 0.0 if launch else push, hero.facing, 0.0)
			if launch:
				_launch(enemy)
			enemy.rush_return = false
			enemy._riposte_pending = false
	if enemy.hp < hp_before:
		if charged and not dashing:
			charge_finisher = enemy
		rating.hit(_attack_name(kick, charged))
		kick_connected = kick
		energy = mini(MAX_ENERGY, energy + 1)
		if _ground_chain in [GroundChain.KICK, GroundChain.KNEE]:
			_chain_time = KICK_CHAIN_TIME
		elif not heavy_attack and chain not in [GroundChain.KICK, GroundChain.KNEE]:
			_chain_time = PUNCH_CHAIN_TIME
	_remove_defeated(index)


func _attack_name(kick: bool, charged: bool) -> String:
	if hero.spin_kick:
		return "spin_kick"
	if hero.knee_kick:
		return "knee"
	var move := "charge" if charged else ("kick" if kick else "punch%d" % hero.punch_step)
	return "air_" + move if hero.height > 0.0 else move


func _launch(enemy: Fighter, throwing := false, direction := hero.facing) -> void:
	# Lethal hits already have a separate defeat flight.
	if enemy.hp > 0:
		enemy.pose = "launched"
		enemy.facing = -direction
		enemy.throw_hits.clear()
		enemy.launch_start = enemy.pos
		enemy.thrown = throwing
		# A back throw crosses the hero before covering the normal flight distance.
		var crossover := (hero.pos.x - enemy.pos.x) * direction
		enemy.launch_distance = SPIN_LAUNCH_DISTANCE + (maxf(0.0, crossover) if throwing else 0.0)
		enemy._pose_time = SPIN_DOWN_TIME


func _boss_controller() -> Variant:
	if market != null:
		return market
	if museum != null:
		return museum
	if executive != null:
		return executive
	return chapter_boss


func boss_weakness() -> String:
	if _break_locked or boss_stun > 0.0 or team_time >= 0.0 or super_time >= 0.0:
		return ""
	var battle = _boss_controller()
	if battle == null or battle.phase != "warn":
		return ""
	return BOSS_BREAKS.get(battle.move, "")


func break_window_left() -> float:
	var battle = _boss_controller()
	if battle == null or battle.phase != "warn":
		return 0.0
	return clampf(1.0 - battle.time / battle.duration(), 0.0, 1.0)


func _damage_boss(enemy: Fighter, damage: int, bypass_armor := false) -> void:
	if chapter_boss != null and chapter_boss.in_handoff():
		return
	if executive != null:
		executive.take_hit(enemy, damage, bypass_armor or boss_stun > 0.0)
		if executive.phase == "call":
			boss_stun = 0.0
		return
	if ghost_enemy != null:
		enemy.hp = maxi(0, enemy.hp - ghost_enemy.damage_taken(damage, enemy.hp))
		return
	if bypass_armor or boss_stun > 0.0:
		enemy.hp = maxi(0, enemy.hp - damage)
		return
	# Keep the announced strike active even when the boss takes damage.
	var dealt := market.damage_taken(damage) if market != null else damage
	if museum != null:
		dealt = museum.damage_taken(damage)
	if chapter_boss != null:
		dealt = chapter_boss.damage_taken(damage)
	enemy.hp = maxi(0, enemy.hp - dealt)


func _remove_defeated(index: int) -> void:
	var enemy := enemies[index]
	# Every attack, including cinematic finishers, settles here before awarding a KO.
	if enemy.kind == Station.JELLY_KIND and enemy.hp * 2 <= enemy.max_hp and enemy.split_age < INFLATE_TIME + SPLIT_TIME:
		# Finish the one-time split even if another blow lands during the animation.
		enemy._follow = ""
		enemy.split_age = maxf(0.0, enemy.split_age)
		enemy.pose = "inflate" if enemy.split_age < INFLATE_TIME else "split"
		return
	if enemy.kind == Station.GHOST_KIND and enemy.hp * 5 <= enemy.max_hp:
		enemy.hp = roundi(enemy.max_hp * 0.2)
		enemy.pose = "wait"
		enemy._pose_time = 0.0
		_reset_hero_action()
		hero.height = 0.0
		state = "dialogue"
		return
	if enemy.hp == 0:
		if ghost_enemy != null:
			ghost_enemy.defeat()
		if chapter_boss != null and chapter_boss.has_successor():
			_break_locked = false
			chapter_boss = ChapterBoss.new(stage, chapter_boss.tier + 1)
			enemies[index] = Fighter.new(enemy.pos, chapter_boss.health(), 3, enemy.facing)
			enemies[index].pose = "enrage"
			boss_stun = 0.0
			return
		enemy.thrown = false
		enemy.throw_hits.clear()
		enemies_defeated += 1
		if station != null:
			_drop_basket(enemy)
			if enemy.porter:
				station.porter_fall = Station.PORTER_FALL_TIME
			elif enemy.guardian:
				if enemy.district >= 0 and _next_front_foe == 1:
					# Hasten the first reserve only. Keep the gap between arrivals.
					_arrival_delay = minf(_arrival_delay, 0.3)
				match stage:
					1: station.porter_fall = Station.PLAZA_LEADER_FALL_TIME
					4: station.porter_fall = Station.STALL_GUARDIAN_FALL_TIME
					_: station.porter_fall = Station.GUARDIAN_FALL_TIME
			if enemy.kind == Station.GUARDIAN_KIND:
				station.noise = 0
			if enemy.kind == Station.JELLY_KIND:
				station.jelly_box = enemy.pos
				station.jelly_age = 0.0
			if enemy.kind in [Station.PASSENGER_KIND, Station.SON_KIND]:
				station.port_pos = enemy.pos
				station.port_facing = enemy.facing
			if enemy.old_city == "madam":
				station.phone_pos = enemy.pos
				station.phone_facing = enemy.facing
			if enemy.elite:
				cash += ELITE_CASH
				# The passenger and first chapter elites advance part of the street reward.
				if enemy.kind == Station.PASSENGER_KIND or enemy.old_city not in ["", "madam", "ghost_driver"]:
					station.clear_advance += ELITE_CASH
			if enemy.kind == Station.SPEAKER_KIND:
				for partner in enemies:
					if partner.old_city == "dancer" and not partner.guardian and partner.hp > 0:
						partner._style = "melee"
						partner.pose = "hurt"
						partner._pose_time = 0.8
			enemy.pose = "defeated"
		enemies.remove_at(index)


func _step_throw(body: Fighter, dt: float, stepped: Array[Fighter]) -> void:
	var direction := -body.facing
	var start := body.pos.x
	var was_airborne := body.launch_progress < THROW_LANDING
	_tick_fighter(body, dt)
	var travel := (body.pos.x - start) * direction
	# For a back throw the first part of the arc only crosses the hero.
	var crossover := body.launch_distance - SPIN_LAUNCH_DISTANCE
	var outward := (body.pos.x - body.launch_start.x) * direction - crossover
	if travel > 0.0 and outward >= 0.0:
		_throw_through_enemies(body, direction, minf(travel, outward), dt, stepped)

	# Sample the same clamped destination regardless of which tick crosses landing.
	var landing := _enemy_bounds(body.launch_start + Vector2(direction * body.launch_distance, 0))
	if was_airborne and body.launch_progress >= THROW_LANDING and cargo_pos != Vector2.ZERO \
			and absf(cargo_pos.x - landing.x) <= CARGO_REACH and absf(cargo_pos.y - landing.y) <= THROW_LANE:
		body.hp = maxi(0, body.hp - 10)
		rating.throw_collision()
		_break_cargo(direction, body)
		_remove_defeated(enemies.find(body))
	if body.launch_progress >= 1.0:
		body.throw_hits.clear()


func _throw_through_enemies(body: Fighter, direction: int, travel: float, dt: float, stepped: Array[Fighter]) -> void:
	for index in range(enemies.size() - 1, -1, -1):
		var other := enemies[index]
		if other.hp == 0 or other == body or other == grabbed or other.thrown or other in body.throw_hits:
			continue
		var gap := (other.pos.x - body.pos.x) * direction
		if gap < -travel or gap > 36.0 or absf(other.pos.y - body.pos.y) > THROW_LANE:
			continue
		body.throw_hits.append(other)
		_collision_hit(other, direction, dt, stepped)
		throw_impacts.append({"target": other, "pos": other.pos - Vector2(0, 90), "direction": direction, "cargo": false})
		_remove_defeated(index)


func _collision_hit(other: Fighter, direction: int, dt: float, stepped: Array[Fighter]) -> void:
	if other.has_armor():
		other.hp = maxi(0, other.hp - 16)
	else:
		_tick_cooldowns(other, dt)
		_receive_hit(other, 16, 0.0, direction, 0.0)
		other.rush_return = false
		other._riposte_pending = false
		if other.is_light():
			_launch(other, false, direction)
		# Keep the new hit pose at its first frame.
		stepped.append(other)
	rating.throw_collision()


func _strike_damage(base_damage: int, against_enemy := true) -> int:
	var damage := (base_damage + strike_bonus()) * supply_attack_scale
	if against_enemy and power_time > 0.0:
		damage *= POWER_SCALE
	return roundi(damage)


func strike_bonus() -> int:
	return attack_bonus + (NOODLE_BONUS if noodle_time > 0.0 else 0)


func _reset_basket() -> void:
	healing_basket = Vector2.ZERO
	basket_age = 0.0
	basket_heal = 0
	basket_dropper = null
	_basket_dropped = false


func _drop_basket(enemy: Fighter) -> void:
	if _basket_dropped or not station.active or not Station.has_segments(stage):
		return
	if hero.hp <= 0 or hero.hp * 100 > hero.max_hp * BASKET_HP_PERCENT:
		return
	var wave: Dictionary = station.waves[station.cleared]
	if wave.get("porter", false) or wave.get("guardian", false):
		return
	if enemy.porter or enemy.guardian or enemy._style == "kingpin" \
			or enemy.kind in [Station.GHOST_KIND, Station.JELLY_KIND, Station.MINI_KIND]:
		return
	_basket_dropped = true
	basket_dropper = enemy
	var feet := enemy.pos
	feet.x = clampf(feet.x, station.hero_left(), station.enemy_right)
	var prop := cargo_pos if cargo_direction == 0 else Vector2.ZERO
	if district_prop != null and not district_prop.moving:
		prop = district_prop.pos
	# Clear the foreground sprite and keep its own supply at y + 14 outside pickup range.
	if prop != Vector2.ZERO and absf(feet.x - prop.x) <= 86.0 and feet.y <= prop.y:
		feet.y = prop.y + 62.0
	healing_basket = _bounds(feet)
	if district_prop != null:
		healing_basket = district_prop.constrain(healing_basket, healing_basket)


func _step_basket(dt: float) -> void:
	basket_age += dt
	if basket_age < BASKET_DROP_TIME or hero_damage != null or hero.height > 0.0 or hero.hp >= hero.max_hp:
		return
	if hero.pos.distance_to(healing_basket) <= 45.0:
		basket_heal = _heal_from_pickup(BASKET_HEAL)
		healing_basket = Vector2.ZERO


func _heal_from_pickup(amount: int) -> int:
	var gained := mini(amount, hero.max_hp - hero.hp)
	hero.hp += gained
	# The boundary snapshot precedes pickups, even on the frame that clears the wave.
	if not station.active and station.segment_wave > 0 and station.cleared == station.segment_wave:
		_station_entry.hp = mini(hero.max_hp, _station_entry.hp + gained)
	return gained


func _collect_noodles() -> void:
	if noodle_alley == Vector2.ZERO or hero.height > 0.0 or hero.hp <= 0:
		return
	if absf(hero.pos.x - noodle_alley.x) <= 48.0 and hero.pos.y <= noodle_alley.y + 10.0:
		noodle_alley = Vector2.ZERO
		hero.hp = mini(hero.max_hp, hero.hp + 20)
		noodle_time = 15.0


func _clear_cargo() -> void:
	cargo_is_cart = false
	_cart_hits.clear()
	cargo_has_top = false
	cargo_pos = Vector2.ZERO
	cargo_direction = 0


func _break_cargo(direction: int, target: Fighter) -> void:
	if target != null and stage == 0 and station.cleared == 0:
		noodle_alley = Vector2(_pile_origin_x, 530.0)
	if target != null and not cargo_is_cart and stage == 1 and station.cleared == 1:
		street_events.pickup = cargo_pos
	throw_impacts.append({"target": target, "pos": cargo_pos - Vector2(0, 42), "direction": direction, "cargo": true,
		"cart": cargo_is_cart, "has_top": cargo_has_top})
	_clear_cargo()


func _cargo_target(pos: Vector2, end_x: float, direction: int, stepped: Array[Fighter],
		previous_hits: Array[Fighter] = []) -> Fighter:
	var reach := absf(end_x - pos.x) + CARGO_REACH
	var nearest := INF
	var target: Fighter
	for enemy in enemies:
		if enemy.hp == 0 or enemy == grabbed or enemy.thrown or enemy in stepped or enemy in previous_hits \
				or absf(enemy.pos.y - pos.y) > THROW_LANE:
			continue
		var gap := (enemy.pos.x - pos.x) * direction
		if gap >= 0.0 and gap <= reach and gap < nearest:
			nearest = gap
			target = enemy
	return target


func _cargo_contact(x: float, target: Fighter, direction: int, dt: float, stepped: Array[Fighter]) -> float:
	var travel := maxf(0.0, absf(target.pos.x - x) - CARGO_REACH)
	_collision_hit(target, direction, dt, stepped)
	_remove_defeated(enemies.find(target))
	return x + direction * travel


func _step_fixture(dt: float, stepped: Array[Fighter]) -> void:
	var prop := district_prop
	if prop.spraying:
		for enemy in enemies:
			if enemy.hp <= 0 or enemy == grabbed or enemy.thrown or enemy in stepped or enemy.elite \
					or enemy.guardian or enemy.has_armor() or enemy.pose in ["entry", "launched", "knocked_down"]:
				continue
			if prop.spray_hits(enemy, THROW_LANE):
				_tick_cooldowns(enemy, dt)
				_receive_hit(enemy, 0, 12.0, prop.direction, 0.0)
				enemy.rush_return = false
				enemy._riposte_pending = false
				stepped.append(enemy)
	if not prop.moving:
		return
	var end_x := prop.next_x(dt)
	var target := _cargo_target(prop.pos, end_x, prop.direction, stepped)
	if target != null:
		end_x = _cargo_contact(prop.pos.x, target, prop.direction, dt, stepped)
	prop.advance(end_x)
	if target != null:
		var center := 32.0 if prop.kind == "cone" else 50.0
		throw_impacts.append({"target": target, "fixture": prop.kind, "direction": prop.direction,
			"cargo": false, "pos": prop.pos + Vector2(prop.direction * 24, -prop.height - center)})
	if target != null or is_equal_approx(end_x, prop.end_x):
		prop.land(prop_cues)


func _step_cargo(dt: float, stepped: Array[Fighter]) -> void:
	var end_x := move_toward(cargo_pos.x, _cargo_end_x, CARGO_SPEED * dt)
	while true:
		var target := _cargo_target(cargo_pos, end_x, cargo_direction, stepped, _cart_hits)
		if target == null:
			break
		cargo_pos.x = _cargo_contact(cargo_pos.x, target, cargo_direction, dt, stepped)
		if not cargo_is_cart:
			_break_cargo(cargo_direction, target)
			return
		_cart_hits.append(target)
		throw_impacts.append({"target": target, "pos": target.pos - Vector2(0, 90),
			"direction": cargo_direction, "cargo": false, "cart_hit": _cart_hits.size()})
	cargo_pos.x = end_x
	if is_equal_approx(end_x, _cargo_end_x):
		_break_cargo(cargo_direction, null)


func _clear_parcel() -> void:
	carrying_parcel = false
	_parcel_kicked = false
	parcel_pos = Vector2.ZERO
	parcel_direction = 0
	parcel_height = 0.0


func _step_parcel(dt: float, stepped: Array[Fighter]) -> void:
	if parcel_swing:
		for index in range(enemies.size() - 1, -1, -1):
			var foe := enemies[index]
			if foe in stepped or foe.thrown or not _in_reach(hero, foe, 165.0, THROW_LANE):
				continue
			_collision_hit(foe, parcel_direction, dt, stepped)
			throw_impacts.append({"target": foe, "pos": foe.pos - Vector2(0, 82),
				"direction": parcel_direction, "cargo": true, "parcel": true, "height": 64.0})
			_remove_defeated(index)
		_clear_parcel()
		return
	var landing := _enemy_bounds(Vector2(_parcel_start_x + PARCEL_RANGE * parcel_direction, parcel_pos.y))
	# Sweep from the hero through the hand on release so close targets also count.
	var release := PARCEL_RELEASE if parcel_pos.x == _parcel_start_x else 0.0
	var end_x := move_toward(parcel_pos.x, landing.x, release + PARCEL_SPEED * dt)
	var target := _cargo_target(parcel_pos, end_x, parcel_direction, stepped)
	if target != null:
		end_x = _cargo_contact(parcel_pos.x, target, parcel_direction, dt, stepped)
	parcel_pos.x = end_x
	var progress := clampf(absf(end_x - _parcel_start_x) / PARCEL_RANGE, 0.0, 1.0)
	parcel_height = 0.0 if _parcel_kicked else (1.0 - progress) * (64.0 + 180.0 * progress)
	if target != null or is_equal_approx(end_x, landing.x):
		throw_impacts.append({"target": target, "pos": parcel_pos - Vector2(0, parcel_height + 18),
			"direction": parcel_direction, "cargo": true, "parcel": true, "height": parcel_height})
		_clear_parcel()


func _step_split(king: Fighter, dt: float) -> void:
	king.split_age += dt
	if king.split_age < INFLATE_TIME:
		return
	if king.split_age < INFLATE_TIME + SPLIT_TIME:
		king.pose = "split"
		return
	for side in [-1, 1]:
		var feet := _enemy_bounds(king.pos + Vector2(side * 83, side * 32))
		enemies.append(Fighter.new(feet, 32, Station.MINI_KIND, 1 if feet.x < hero.pos.x else -1, "jelly_jump"))
	king.pose = "idle"
	king._pose_time = 0.0
	king._recovery = 1.0
	_remove_defeated(enemies.find(king))


func _step_station(dt: float, visible_left: float) -> void:
	if station.arrive(hero.pos.x, visible_left):
		_reset_basket()
		hero.pos = _bounds(hero.pos)
		noodle_alley = Vector2.ZERO
		var arriving: Dictionary = station.waves[station.cleared]
		_wall_active = stage == 0 and station.cleared == 5
		_commanded_reserves = 0
		_wall_lead = 0
		district_prop = null
		if Station.is_district(stage) and arriving.has("fixture"):
			# A long update can carry the hero past the intended approach.
			var lead := 200.0 if hero.pos.x + 320.0 <= station.enemy_right else -200.0
			var feet := _enemy_bounds(Vector2(hero.pos.x + lead, 600.0))
			district_prop = DistrictProp.new(arriving.fixture, feet)
		var spawns: Array = arriving.foes.duplicate()
		if arriving.has("rear"):
			spawns.append(arriving.rear)
		for spawn: Array in spawns:
			if Station.has_segments(stage) and stage != 0 and not arriving.has("cargo"):
				break
			if arriving.has("cargo") or _station_fighter(spawn, spawn[0], -1).is_light():
				cargo_has_top = arriving.get("cargo", "") != "empty_cart"
				cargo_is_cart = spawns.size() >= 2 and arriving.get("cargo", "") != "box"
				# Keep the push handle between the hero and the first arrival.
				var cargo_x: float = arriving.at + (220.0 if spawns.size() >= 2 else 345.0)
				cargo_pos = _enemy_bounds(Vector2(cargo_x, 600.0))
				_pile_origin_x = cargo_pos.x
				break
		if arriving.foes[0][2] == Station.PASSENGER_KIND:
			station.carriage = Vector2(minf(arriving.foes[0][0].x, station.enemy_right - 74.0), 540)
			station.port_phase = "door"
			return
		_next_front_foe = 0
		_next_front_foe = int(_spawn_front(arriving.foes[0]))
		return
	if district_prop != null:
		district_prop.tick(dt, prop_cues)
	if not station.active:
		return
	if visible_left < 0.0:
		visible_left = station.arena_left if station.arena_locked else Station.camera_target(hero.pos.x, station.world_right)
	var wave: Dictionary = station.waves[station.cleared]
	# Resolve flight before settlement and enemy AI so a knockout cannot skip a turn.
	var stepped: Array[Fighter] = []
	for enemy in enemies:
		if enemy.thrown and enemy.pose == "launched":
			stepped.append(enemy)
	for index in stepped.size():
		_step_throw(stepped[index], dt, stepped)
	if cargo_direction != 0:
		_step_cargo(dt, stepped)
	if parcel_direction != 0:
		_step_parcel(dt, stepped)
	if district_prop != null:
		_step_fixture(dt, stepped)
	if station.port_phase == "door":
		station.port_time += dt
		if station.port_time >= Station.DOOR_TIME:
			station.port_phase = ""
			station.port_time = 0.0
			_next_front_foe = int(_spawn_front(wave.foes[0]))
		return
	if stage == Station.DADU_STOP:
		for enemy in enemies:
			if enemy.pose in ["inflate", "split"]:
				_step_split(enemy, dt)
				break
	var all_spawned: bool = _next_front_foe == wave.foes.size() and not station.rear_pending
	if not enemies.is_empty() or not all_spawned:
		_step_station_projectiles(dt)
	if hero.hp == 0:
		state = "lost"
		station.finish("failed")
		return
	if enemies.is_empty() and all_spawned:
		_chain_time = 0.0
		_clear_cargo()
		_clear_parcel()
		if district_prop != null and not district_prop.has_drop():
			district_prop = null
		if station.port_pos != Vector2.ZERO:
			if station.play_port_clue(dt):
				return
			if stage == Station.OUTLET_STOP:
				has_manifest = true
			else:
				has_warehouse_badge = true
		if station.phone_pos != Vector2.ZERO and station.play_phone_call(dt):
			return
		if station.coach_time >= 0.0:
			if station.play_ticket(dt):
				return
			has_ticket = true
		station.clear_wave()
		var last_wave := station.cleared == station.waves.size()
		var wave_heal := WAVE_HEAL
		if Station.has_segments(stage):
			wave_heal = WAVE_HEAL if Station.is_segment_start(stage, station.cleared) else 0
		elif station.cleared > 1 and (not last_wave or station.cleared % 2 == 1):
			var first_share := floori(WAVE_HEAL * 0.5)
			wave_heal = first_share if station.cleared % 2 == 0 else WAVE_HEAL - first_share
		cash += Station.wave_cash(stage, station.cleared)
		hero.hp = mini(hero.max_hp, hero.hp + wave_heal)
		if Station.is_segment_start(stage, station.cleared):
			station.segment_wave = station.cleared
			station.segment_advance = station.clear_advance
			_station_entry = _progress_snapshot()
		if last_wave:
			# A rear ambush can end far behind the exit. Reserve time for recovery
			# within the two-second walk-out without moving the hero or camera.
			if stage != Route.BRIDGE_STAGE:
				station.exit_x = minf(station.exit_x, hero.pos.x + Station.VIEW_WIDTH * 0.5)
			cash += STREET_CLEAR_CASH - station.clear_advance
			hero.hp = mini(hero.max_hp, hero.hp + STREET_CLEAR_HEAL)
			station.assisted = false
			supply_attack_scale = 1.0
			supply_damage_scale = 1.0
			state = "clear"
		return

	if _wall_active:
		# Once outflanked, hit or short a member, finish as ordinary fighters.
		_wall_active = enemies.size() == _next_front_foe
		for member in enemies:
			if member.pose in ["hurt", "launched"] or member.pos.x <= hero.pos.x:
				_wall_active = false
	# A volley still occupies the street even if its attacker was interrupted or defeated.
	var attack_slots := station.attack_limit if station.projectiles.is_empty() else 0
	for enemy: Fighter in enemies:
		if enemy.pose in ["warn", "punch", "charge", "pulse", "canopy", "throw", "quake", "broadcast", "retreat"]:
			attack_slots -= 1
	# A melee strike can remove its captive mid-turn.
	var acting_enemies := enemies.duplicate() if grab_shield else enemies
	for enemy: Fighter in acting_enemies:
		if enemy.hp == 0 or enemy == grabbed or enemy.pose in ["inflate", "split"]:
			continue
		if _step_station_enemy(enemy, dt, visible_left, attack_slots > 0, enemy in stepped):
			attack_slots -= 1
		if hero.hp == 0:
			state = "lost"
			station.finish("failed")
			return

	_arrival_delay = maxf(0.0, _arrival_delay - dt)
	station.rear_notice = maxf(0.0, station.rear_notice - dt)
	if _arrival_delay > 0.0 or enemies.size() >= station.enemy_limit:
		return
	if station.rear_pending and station.rear_notice == 0.0:
		var rear: Array = wave.rear
		if not _try_arrival(rear, rear[0], true):
			return
		station.rear_pending = false
	elif _next_front_foe < wave.foes.size():
		var front: Array = wave.foes[_next_front_foe]
		if wave.foes[0].size() > 5 and wave.foes[0][5] == "driver":
			front = front.duplicate()
			front[0].y = hero.pos.y
		if not _spawn_front(front):
			return
		_next_front_foe += 1
		if stage == Station.CHAOMA_STOP and _next_front_foe == 2 and station.coach_x > 0.0:
			station.coach_time = 0.0
			_arrival_delay = Station.COACH_ENTRY


func _coach_door() -> Vector2:
	return Vector2(station.coach_x + 105.0, Station.COACH_Y)


func _spawn_front(spawn: Array) -> bool:
	# The hero can pass a later spawn while the preceding wave is still active.
	var feet := _enemy_bounds(spawn[0])
	if stage == Route.BRIDGE_STAGE:
		# The bridge is a single scripted encounter outside the street layout.
		if absf(feet.x - hero.pos.x) < 120.0:
			feet.x = hero.pos.x + 120.0 if hero.pos.x + 120.0 <= station.enemy_right else hero.pos.x - 120.0
		_spawn_station_enemy(spawn, feet, -1 if feet.x > hero.pos.x else 1)
		return true
	if spawn.size() > 5 and spawn[5] == "ghost_driver":
		feet = _enemy_bounds(_coach_door() + Vector2(0, 35))
	if not _try_arrival(spawn, feet, false):
		return false
	var delays: Array = station.waves[station.cleared].get("delays", [])
	if _next_front_foe < delays.size():
		_arrival_delay = delays[_next_front_foe]
	return true


func _try_arrival(spawn: Array, anchor: Vector2, rear: bool) -> bool:
	# Prefer the authored side and lane. A crowded arena keeps the arrival queued.
	var side := -1 if anchor.x < hero.pos.x else 1
	if rear:
		side = -1 if station.rear_from_left(hero.pos.x) else 1
	var ranged: bool = spawn.size() > 3 and spawn[3] in ["loader", "pearl"]
	var minimum := Station.REAR_CLEARANCE if rear else (600.0 if ranged else FRONT_CLEARANCE)
	var preferred := 550.0 if rear else absf(anchor.x - hero.pos.x)
	# If only the other side supports a ranged opening, take it first.
	if ranged and not _wall_active and (station.enemy_right - hero.pos.x if side > 0 else hero.pos.x - station.enemy_left) < minimum:
		side = -side
	for direction: int in [side, -side]:
		var room := station.enemy_right - hero.pos.x if direction > 0 else hero.pos.x - station.enemy_left
		var clearance := Station.REAR_CLEARANCE if rear else FRONT_CLEARANCE
		if Station.is_district(stage) and (direction < 0 or direction != side):
			clearance = Station.REAR_CLEARANCE
		if room < clearance:
			continue
		var far := minf(room, 700.0 if rear else 900.0)
		# A centred hero can leave less than 600 px on both sides.
		var near := minf(maxf(minimum, clearance), far)
		for distance: float in [clampf(preferred, near, far), near, far]:
			var x := hero.pos.x + direction * distance
			for y: float in [anchor.y, anchor.y - 70.0, anchor.y + 70.0, 530.0, 670.0]:
				if y < _lane_top(x) or y > 600.0 + _lane_radius():
					continue
				var feet := Vector2(x, y)
				if _arrival_space_free(feet):
					_spawn_station_enemy(spawn, feet, -direction)
					return true
	return false


func _arrival_space_free(feet: Vector2) -> bool:
	if district_prop != null and absf(feet.x - district_prop.pos.x) < 120.0 and absf(feet.y - district_prop.pos.y) < 60.0:
		return false
	if cargo_is_cart and absf(feet.x - cargo_pos.x) < 110.0:
		return false
	for other in enemies:
		var gap := (feet - other.pos).abs()
		if gap.x < 180.0 and gap.y < 60.0:
			return false
	return true


func _station_fighter(spawn: Array, feet: Vector2, facing: int) -> Fighter:
	var style: String = spawn[3] if spawn.size() > 3 else ""
	var enemy := Fighter.new(feet, spawn[1], spawn[2], facing, style)
	if spawn.size() > 5:
		enemy.old_city = spawn[5]
	enemy.elite = enemy.kind == Station.ELITE_KIND or (spawn.size() > 4 and spawn[4])
	enemy.porter = station.waves[station.cleared].get("porter", false)
	if Station.is_district(stage):
		enemy.guardian = spawn.size() > 6 and spawn[6]
		if enemy.guardian:
			enemy.district = stage
	else:
		enemy.guardian = station.waves[station.cleared].get("guardian", false)
	if enemy.elite or enemy.porter or enemy.guardian:
		enemy.pose = "entry"
		enemy._pose_time = Station.ELITE_ENTRY
	elif stage == 1 and enemy.kind == 1 and enemy._style == "melee" and (_street_roll & 16) == 0 and enemy.old_city.is_empty():
		enemy.pose = "entry"
		enemy._pose_time = BOUNCER_ENTRY
	return enemy


func _spawn_station_enemy(spawn: Array, feet: Vector2, facing: int) -> void:
	var enemy := _station_fighter(spawn, feet, facing)
	if enemy.kind == Station.PASSENGER_KIND:
		enemy.entry_offset = station.carriage - feet
		enemy.pos = station.carriage
	elif enemy.old_city == "ghost_driver":
		enemy.entry_offset = _coach_door() - feet
	elif not enemy.guardian and enemy.old_city == "dancer" and enemies.is_empty():
		enemy._style = "melee"
	if _commanded_reserves > 0:
		enemy.boost_time = Station.BOOST_TIME
		_commanded_reserves -= 1
	enemies.append(enemy)
	_arrival_delay = ARRIVAL_SPACING
	if enemy.old_city == "queen":
		_arrival_delay = 0.4
	elif enemy.old_city == "driver":
		_arrival_delay = Station.ELITE_ENTRY
		enemy._recovery = Station.ELITE_ENTRY + Station.ENTRY_PROTECTION + Station.CART_WARN


func _step_station_enemy(enemy: Fighter, dt: float, left: float, may_attack: bool, stepped: bool) -> bool:
	enemy.boost_time = maxf(0.0, enemy.boost_time - dt)
	enemy.block_time = maxf(0.0, enemy.block_time - dt)
	var pose_remaining := enemy._pose_time
	if not stepped:
		_tick_fighter(enemy, dt)
	if enemy.kind == Station.PASSENGER_KIND and enemy.pose == "entry":
		var progress := 1.0 - smoothstep(0.0, Station.ELITE_ENTRY, enemy._pose_time)
		enemy.pos = station.carriage - enemy.entry_offset * progress
	var in_view := enemy.pos.x >= left + 54.0 and enemy.pos.x <= left + Station.VIEW_WIDTH - 54.0
	enemy._visible_time = enemy._visible_time + dt if in_view else 0.0
	enemy._offscreen_time = 0.0 if in_view else enemy._offscreen_time + dt
	if stepped or (enemy.kind == Station.PASSENGER_KIND and enemy.pose == "entry" and pose_remaining > 0.0):
		return false
	var cart := enemy.uses_cart()
	var loader := enemy._style == "loader"
	if enemy.pose == "charge":
		_step_station_charge(enemy, minf(dt, pose_remaining))
		return false
	if enemy.pose == "retreat":
		if enemy._pose_time > 0.0:
			enemy.pos = _enemy_bounds(enemy.pos - Vector2(enemy.facing * 385.0 * dt, 0))
			return false
		enemy.pose = "idle"
		enemy._recovery = LOCAL_ROLES.courier.rest
		return false
	if enemy._pose_time > 0.0:
		return false
	if enemy.street_move == "brake" and enemy.pose == "idle":
		enemy.facing = 1 if hero.pos.x >= enemy.pos.x else -1
		enemy.street_move = "flip"
		enemy._last_street_move = "flip"
		enemy.pose = "warn"
		enemy._pose_time = STATION_ROLES.flip.warn
		return true
	if enemy.district >= 0 and enemy.pose == "punch":
		_finish_district_move(enemy)
		return false
	if enemy.pose == "punch" and enemy.street_move in ["rhythm", "gears"]:
		enemy.street_move = "finale" if enemy.street_move == "rhythm" else "gear_finish"
		enemy.pose = "warn"
		enemy._pose_time = street_attack(enemy.street_move).warn
		if enemy.street_move == "finale" and enemy.hp * 2 < enemy.max_hp:
			enemy._pose_time += 0.25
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
			enemy.mirror_pos = Vector2.ZERO
			enemy.rush_return = false
			return false
		var announced := street_attack(enemy.street_move)
		if enemy.district >= 0 and not DistrictGuardians.attack(enemy.street_move).is_empty():
			_district_attack(enemy, announced)
		elif (cart and enemy.street_move != "loader") or enemy.street_move in ["dash", "jelly_jump"] or announced.has("rush"):
			enemy.pose = "charge"
			enemy._pose_time = charge_time(enemy)
			enemy._charge_hit = false
			enemy._charge_dodged = false
		elif enemy.street_move == "summon":
			enemy.pose = "broadcast"
			enemy._pose_time = 0.42
			enemy._recovery = announced.rest
			street_events.summon(station, hero.pos)
		elif enemy.street_move == "hush":
			enemy.pose = "throw"
			enemy._pose_time = Station.BOX_INTERVAL
			station.projectiles.append({"pos": enemy.pos, "direction": enemy.facing,
				"remaining": Station.BOX_RANGE, "book": true})
		elif enemy.street_move == "loader":
			enemy._boxes_left = 3
			_launch_station_box(enemy)
		elif enemy.street_move == "container":
			enemy.pose = "quake"
			enemy._pose_time = 0.45
			enemy._recovery = announced.rest
			station.projectiles.append({"pos": enemy.pos, "direction": enemy.facing, "remaining": Station.QUAKE_REACH, "quake": true})
		elif enemy.street_move == "mirror":
			enemy.pose = "punch"
			enemy._pose_time = 0.24
			enemy._recovery = announced.rest
			_mirror_strike(enemy, announced)
		elif enemy.street_move == "broadcast":
			_broadcast(enemy, announced)
		else:
			_station_strike(enemy, announced)
		return false
	if enemy.pose in ["pulse", "canopy"]:
		enemy.pose = "idle"
		enemy._recovery = street_attack(enemy.street_move).rest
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
	if _wall_active and enemy._style == "heavy":
		var formed := enemies.size() == 3
		var advance := formed and enemies[2].pos.x - hero.pos.x < 310.0
		var slot_x := minf(enemy.pos.x, hero.pos.x + (80.0 if advance else 119.0))
		var slot := Vector2(slot_x, 565 if enemy == enemies[0] else 635)
		var lead := _wall_lead
		if formed and absf(enemies[lead].pos.y - hero.pos.y) > STATION_ROLES.heavy.lane:
			lead = 1 - lead
		if not advance or enemy != enemies[lead] or not may_attack or enemy._recovery > 0.0 \
				or not _in_reach(enemy, hero, STATION_ROLES.heavy.trigger, STATION_ROLES.heavy.lane):
			enemy.pos = enemy.pos.move_toward(slot, 135.0 * dt)
			if enemy.pos != slot:
				enemy.pose = "walk"
			else:
				enemy.pose = "brace" if formed and enemy._recovery == 0.0 else "idle"
			return false
		# Use the regular heavy strike, including its visibility check and windup.
		if enemy._visible_time >= Station.ENTRY_PROTECTION:
			_wall_lead = 1 - lead
	# A waiting melee fighter covers a neighbouring lane while its ally attacks.
	if not may_attack and enemy._style in ["", "melee", "dash", "heavy", "shoulder", "patrol"] and absf(offset.x) > 110.0:
		for ally in enemies:
			if ally == enemy or ally.pose not in ["warn", "punch", "charge", "throw", "broadcast"]:
				continue
			if (hero.pos.x - ally.pos.x) * offset.x <= 0.0:
				continue
			var lane := ally.pos.y + (70.0 if ally.pos.y <= 600.0 else -70.0)
			var cover := Vector2(hero.pos.x - enemy.facing * 205.0, lane)
			if enemy._style in ["patrol", "heavy", "shoulder"] and ally._style in ["loader", "pearl", "broadcast"]:
				# Screen the thrower or support unit without crossing the hero.
				cover = hero.pos.lerp(ally.pos, 0.5)
				# Two guards walking to one midpoint would hide each other.
				# Keep the split only while covering the same thrower from the same side.
				if enemy.old_city == "shield" and enemies.size() == 3:
					var partner := enemies[1] if enemy == enemies[0] else enemies[0]
					if (hero.pos.x - partner.pos.x) * offset.x > 0.0:
						cover.y = clampf(cover.y, 562.0, 638.0) + (-32.0 if enemy == enemies[0] else 32.0)
			cover = _enemy_bounds(cover)
			if district_prop != null:
				cover = district_prop.detour(enemy.pos, cover, hero.pos)
			enemy.pos = enemy.pos.move_toward(cover, 154.0 * dt)
			enemy.pose = "walk" if enemy.pos.distance_to(cover) > 1.0 else "idle"
			return false
	var move := enemy._style
	if enemy.district >= 0:
		move = DistrictGuardians.choose_move(enemy.district, _district_snapshot(enemy))
	elif enemy.guardian:
		if enemy.kind == Station.STALL_KIND:
			move = "flip" if enemy._last_street_move == "cart" else "cart"
			cart = move == "cart"
		elif enemy.old_city == "general":
			move = "gears"
			var low := enemy.hp * 2 < enemy.max_hp
			if street_events.puppet == Vector2.ZERO:
				if enemy._last_street_move == "gears" or (low and enemy._last_street_move == ""):
					move = "summon"
			elif street_events.raising or street_events.since_bell < (1.0 if low else 1.5):
				# Let the player land after the quake before winding up the combo.
				may_attack = false
		else:
			move = "sonic" if enemy._last_street_move == "rhythm" else "rhythm"
	elif enemy.porter:
		move = "loader" if enemy._last_street_move == "cart" else "cart"
		cart = move == "cart"
	elif enemy.kind == Station.GUARDIAN_KIND and station.noise == Station.NOISE_LIMIT:
		move = "hush"
	elif enemy.kind == Station.JELLY_KIND:
		match enemy._last_street_move:
			"jelly_jump": move = "slap_left"
			"slap_left": move = "slap_right"
	elif enemy.old_city == "midnight" and enemy._last_street_move == "mummy":
		move = "dash"
	elif enemy.old_city == "ghost_driver" and enemy._last_street_move == "dash":
		move = "ticket"
	elif enemy.old_city == "general":
		move = "heavy" if enemy._last_street_move == "container" else "container"
	elif move == "float_dash" and enemy._last_street_move == "float_dash":
		move = "sweep"
	elif move == "paper" and enemy._last_street_move == "paper":
		move = "ram"
	elif move == "shoulder" and enemy._last_street_move == "shoulder":
		move = "jab"
	elif move == "kingpin" and enemy._last_street_move == "kingpin":
		move = "kingpin_jab"
	elif enemy.elite and (loader or LOCAL_ROLES.has(enemy._style)) and enemy._last_street_move != "forks" \
			and absf(offset.x) <= STATION_ROLES.forks.trigger and absf(offset.y) <= STATION_ROLES.forks.lane:
		move = "forks"
	if move == "mummy" and (street_events.raising or (street_events.since_bell >= 0.0 and street_events.since_bell < 1.0)):
		may_attack = false
	var strike := street_attack(move)
	var trigger_x := 195.0 if cart else float(strike.get("trigger", 80.0))
	var vendor := enemy.kind == Station.STALL_KIND and not enemy.guardian
	var trigger_y := Station.CART_LANE if cart else (28.0 if vendor else float(strike.get("lane", 29.0)))
	# Leave enough space to slip behind the stall at either edge.
	var canopy_left := ceilf(station.enemy_left + 62.0)
	var canopy_right := floorf(station.enemy_right - 62.0)
	var can_deploy := not vendor or (enemy.pos.x >= canopy_left and enemy.pos.x <= canopy_right)
	if district_prop != null and district_prop.constrain(enemy.pos, hero.pos) != hero.pos:
		can_deploy = false
	if can_deploy and absf(offset.x) <= trigger_x and absf(offset.y) <= trigger_y:
		enemy.pose = "idle"
		if may_attack and enemy._visible_time >= Station.ENTRY_PROTECTION and enemy._recovery == 0.0 \
				and absf(offset.x) >= float(strike.get("min_reach", 0.0)):
			enemy.street_move = move
			enemy.chain = 0
			enemy._last_street_move = move
			enemy.pose = "warn"
			enemy._pose_time = Station.CART_WARN if cart else float(strike.get("warn", Station.MELEE_WARN))
			enemy._rush_lane = enemy.pos.y
			if move == "hush":
				station.noise = 0
			if move == "jelly_jump":
				enemy._rush_origin = enemy.pos
				enemy.jump_target = _enemy_bounds(hero.pos)
			if move in ["mirror", "boutique_mirror"]:
				# Lock the reflection to the warned lane even if the hero moves.
				enemy.mirror_facing = -enemy.facing
				var x := hero.pos.x - enemy.mirror_facing * 85.0
				if x < left + 54.0 or x > left + Station.VIEW_WIDTH - 54.0:
					enemy.mirror_facing = enemy.facing
				enemy.mirror_pos = hero.pos - Vector2(enemy.mirror_facing * 85.0, 0)
				if move == "mirror":
					_command_mannequin(Station.BOOST_TIME)
			return true
		return false

	var distance := 152.0 if cart else (minf(trigger_x - 12.0, 108.0) if not strike.is_empty() else 61.0)
	# The pearl machine holds its ground at close range.
	if enemy._style == "pearl":
		distance = minf(distance, absf(offset.x))
	var target := Vector2(hero.pos.x - enemy.facing * distance, hero.pos.y)
	if vendor:
		target.x = clampf(target.x, canopy_left, canopy_right)
	elif enemy._style == "pearl":
		target.y += 22.0
	var speed := 206.0 if cart else float(strike.get("speed", 154.0 if enemy.kind == 1 else 169.0))
	if enemy._offscreen_time >= 3.0:
		# Drop lane positioning to return to the visible combat space.
		target = hero.pos
		speed = maxf(speed, 250.0)
	if enemy.boost_time > 0.0:
		speed *= 1.24
	if district_prop != null:
		target = district_prop.detour(enemy.pos, target, hero.pos)
	enemy.pos = _enemy_bounds(enemy.pos.move_toward(target, speed * dt))
	enemy.pose = "walk"
	return false


func _district_snapshot(enemy: Fighter) -> Dictionary:
	return {"hp": enemy.hp, "max_hp": enemy.max_hp, "last": enemy._last_street_move,
		"healed": enemy._healed, "chain": enemy.chain, "allies": enemies.size() - 1,
		"pending": station.waves[station.cleared].foes.size() - _next_front_foe}


func _command_reserves(leader: Fighter, count: int) -> void:
	for ally in enemies:
		if ally != leader and ally.hp > 0:
			ally.boost_time = Station.BOOST_TIME
			count -= 1
	# Keep the ordinary arrival queue, including spacing retries and attack slots.
	_commanded_reserves = mini(count, station.waves[station.cleared].foes.size() - _next_front_foe)
	if _commanded_reserves > 0 and _next_front_foe == 1:
		_arrival_delay = 0.0


func _district_attack(enemy: Fighter, strike: Dictionary) -> void:
	var action := DistrictGuardians.resolve(enemy.street_move, _district_snapshot(enemy))
	enemy._follow = action.get("follow", "")
	enemy._follow_warn = action.get("warn", 0.0)
	enemy.pose = "punch"
	enemy._pose_time = 0.22
	match action.action:
		"rush":
			enemy.pose = "charge"
			enemy._pose_time = strike.duration
			enemy._charge_hit = false
			enemy._charge_dodged = false
		"heal":
			enemy.hp += action.amount
			enemy._healed = true
		"call":
			_command_reserves(enemy, action.count)
			if strike.damage > 0:
				_station_strike(enemy, strike)
		"projectile":
			# Release at the hand. A point-blank target still overlaps the back of the shot.
			var origin := enemy.pos + Vector2(enemy.facing * 44.0, 0.0)
			station.projectiles.append({"pos": origin, "direction": enemy.facing,
				"remaining": Station.BOX_RANGE, "district": enemy.district, "height": 68.0,
				"damage": strike.damage})
		"mirror":
			_mirror_strike(enemy, strike)
		"strike":
			_station_strike(enemy, strike)


func _finish_district_move(enemy: Fighter) -> void:
	enemy.mirror_pos = Vector2.ZERO
	if enemy._follow.is_empty():
		enemy.pose = "idle"
		enemy._recovery = street_attack(enemy.street_move).rest
		return
	# Keep the same attack slot. Only a new rush may turn to face the hero.
	enemy.chain = 1
	enemy.street_move = enemy._follow
	enemy._follow = ""
	enemy.pose = "warn"
	enemy._pose_time = enemy._follow_warn
	if street_attack(enemy.street_move).has("rush"):
		enemy.facing = 1 if hero.pos.x >= enemy.pos.x else -1


func _mirror_strike(enemy: Fighter, strike: Dictionary) -> void:
	var offset := hero.pos - enemy.mirror_pos
	var forward := offset.x * enemy.mirror_facing
	if forward >= 0.0 and forward <= strike.reach and absf(offset.y) <= strike.lane and hero.height < 28.0:
		_station_hit(strike.damage, enemy.mirror_facing, false)


func _command_mannequin(duration: float) -> void:
	for ally in enemies:
		if ally.old_city == "mannequin":
			ally.boost_time = duration


func _station_strike(enemy: Fighter, strike: Dictionary) -> void:
	var pulse := enemy.kind == Station.SPEAKER_KIND or enemy.street_move == "sonic"
	var canopy := enemy.kind == Station.STALL_KIND
	enemy.pose = "pulse" if pulse else ("canopy" if canopy else "punch")
	enemy._pose_time = 0.38 if pulse else (0.84 if canopy else 0.22)
	enemy._recovery = float(strike.get("rest", 0.95))
	var offset := hero.pos - enemy.pos
	var within := (offset / Station.PULSE_RADII).length_squared() <= 1.0 if pulse else _in_reach(
		enemy, hero, float(strike.get("reach", Station.MELEE_REACH)), float(strike.get("lane", Station.MELEE_LANE)))
	if strike.has("min_reach"):
		within = within and offset.x * enemy.facing >= float(strike.min_reach)
	if within and (pulse or hero.height < 28.0):
		var direction := (1 if offset.x >= 0 else -1) if pulse else enemy.facing
		var damage := int(strike.get("damage", 8 if enemy.kind == 1 else 11))
		_station_hit(damage + (3 if enemy.boost_time > 0.0 else 0), direction, false,
			92.0 if pulse else 26.0, enemy.street_move == "heavy")
		enemy._charge_dodged = false
	else:
		enemy._charge_dodged = not within


func _launch_station_box(enemy: Fighter) -> void:
	enemy.pose = "throw"
	enemy._boxes_left -= 1
	enemy._pose_time = Station.BOX_INTERVAL
	station.projectiles.append({
		"pos": enemy.pos + Vector2(enemy.facing * Station.BOX_OFFSET, 0.0),
		"direction": enemy.facing, "remaining": Station.BOX_RANGE, "porter": enemy.porter,
	})


func _step_station_projectiles(dt: float) -> void:
	for i in range(station.projectiles.size() - 1, -1, -1):
		var projectile: Dictionary = station.projectiles[i]
		var quake: bool = projectile.get("quake", false)
		var before: Vector2 = projectile.pos
		var distance := minf(projectile.remaining, (630.0 if quake else Station.BOX_SPEED) * dt)
		projectile.pos.x += projectile.direction * distance
		projectile.remaining -= distance
		var district: int = projectile.get("district", -1)
		var width := Station.QUAKE_HALF_WIDTH if quake else Station.BOX_HALF_WIDTH
		if district >= 0:
			width = 46.0
		var lane := Station.QUAKE_LANE if quake else Station.BOX_LANE
		var min_x := minf(before.x, projectile.pos.x) - width
		var max_x := maxf(before.x, projectile.pos.x) + width
		if district == Station.OUTLET_STOP:
			projectile.height = 68.0 + 34.0 * sin(PI * projectile.remaining / Station.BOX_RANGE)
		var bottom: float = projectile.height - 40.0 if district >= 0 else (26.0 if quake else 40.0)
		if hero.pos.x >= min_x and hero.pos.x <= max_x and absf(hero.pos.y - before.y) <= lane and hero.height < bottom:
			var hit := _station_hit(projectile.get("damage", 16 if quake else 10), projectile.direction, quake)
			if hit and district == Station.DADU_STOP and hero.hp > 0:
				hero.frost_time = 1.8
			station.projectiles.remove_at(i)
			if hero.hp <= 0:
				return
		elif projectile.remaining <= 0.0 or projectile.pos.x < station.enemy_left - 25.0 or projectile.pos.x > station.enemy_right + 25.0:
			station.projectiles.remove_at(i)


static func street_attack(move: String) -> Dictionary:
	if LOCAL_ROLES.has(move):
		return LOCAL_ROLES[move]
	if STATION_ROLES.has(move):
		return STATION_ROLES[move]
	return DistrictGuardians.attack(move)


static func charge_time(enemy: Fighter) -> float:
	if enemy.uses_cart():
		return Station.CART_CHARGE_TIME
	return float(street_attack(enemy.street_move).get("duration", Station.DASH_TIME))


static func charge_speed(enemy: Fighter) -> float:
	if enemy.uses_cart():
		return Station.CART_CHARGE_SPEED
	return float(street_attack(enemy.street_move).get("rush", Station.DASH_SPEED))


func _step_station_charge(enemy: Fighter, dt: float) -> void:
	if enemy.street_move == "jelly_jump":
		enemy.pos = enemy._rush_origin.lerp(enemy.jump_target, 1.0 - enemy._pose_time / charge_time(enemy))
		if enemy._pose_time == 0.0:
			enemy.pose = "land"
			enemy._pose_time = 0.24
			enemy._recovery = STATION_ROLES.jelly_jump.rest
			var offset := hero.pos - enemy.pos
			if hero.height < 28.0 and absf(offset.x) <= (80.0 if enemy.elite else 48.0) and absf(offset.y) <= 38.0:
				_station_hit(14 if enemy.elite else 7, enemy.facing, false)
		return
	var before := enemy.pos
	var speed := charge_speed(enemy)
	enemy.pos = _enemy_bounds(enemy.pos + Vector2(enemy.facing * speed * dt, 0))
	if enemy.rush_return:
		var distance := absf(enemy.pos.x - enemy._rush_origin.x)
		enemy.pos.y = move_toward(enemy._rush_origin.y, enemy._rush_lane, distance * Station.TOW_TURN_SPEED / speed)
	var reach: float = DISTRICT_RUSH_REACH.get(enemy.street_move, Station.CART_HALF_WIDTH)
	if district_prop != null:
		enemy.pos = district_prop.constrain(before, enemy.pos)
	var min_x := minf(before.x, enemy.pos.x) - (reach if enemy.facing < 0 else Station.CART_HALF_WIDTH)
	var max_x := maxf(before.x, enemy.pos.x) + (reach if enemy.facing > 0 else Station.CART_HALF_WIDTH)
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
		elif hero.try_evade_contact():
			enemy._charge_hit = true
		elif hero.invuln == 0.0:
			enemy._charge_hit = true
			var cart := enemy.uses_cart()
			var damage := int(street_attack(enemy.street_move).get("damage", 18 if cart else 10))
			_station_hit(damage + (3 if enemy.boost_time > 0.0 else 0), enemy.facing, cart or enemy.street_move == "gurney")
	if enemy._pose_time > 0.0:
		return
	if enemy.district >= 0:
		_finish_district_move(enemy)
	elif enemy.guardian and enemy.street_move == "cart" and enemy.hp * 2 < enemy.max_hp:
		enemy.pose = "idle"
		enemy.street_move = "brake"
		enemy._pose_time = 0.35
	elif enemy.street_move in ["dive", "flying_kick"]:
		enemy.pose = "land"
		enemy._pose_time = 0.38
		enemy._recovery = street_attack(enemy.street_move).rest
	elif not enemy.rush_return and (enemy.street_move == "tow" or (enemy.porter and enemy.hp * 2 < enemy.max_hp)):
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
	if (offset / Station.BROADCAST_RADII).length_squared() <= 1.0:
		_station_hit(strike.damage, int(signf(offset.x)), false, 48.0)


func _station_hit(damage: int, direction: int, knockdown: bool, push: float = 26.0, breaks_guard := false) -> bool:
	if grab_shield and not knockdown and not breaks_guard and direction == -hero.facing and hero.invuln <= 0.0:
		var captive := grabbed
		throw_impacts.append({"target": captive, "pos": captive.pos - Vector2(0, 90),
			"direction": direction, "cargo": false, "shield": true})
		_release_grab()
		_receive_hit(captive, damage, push, direction, 0.0)
		_remove_defeated(enemies.find(captive))
		return false
	var hit := _receive_hit(hero, damage, 48.0 if knockdown else push, direction,
		1.68 if knockdown else 0.75, knockdown or breaks_guard)
	if knockdown and hit:
		hero.pose = "knocked_down"
		hero._pose_time = 0.48
	return hit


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
		if ghost_enemy != null:
			var damage := ghost_enemy.step(enemy, hero, dt)
			if damage > 0:
				_receive_hit(hero, damage, 24.0, ghost_enemy.direction, 0.75)
			return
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
				var anchor := chapter_boss.move == "anchor"
				# Each wing sweep turns the swan to face its current pass.
				var direction := enemy.facing if chapter_boss.move == "wing_guard" else chapter_boss.direction
				if _receive_hit(hero, damage, 0.0 if anchor else push, direction, 0.75) and anchor:
					hero.pos = hero.pos.move_toward(enemy.pos, 66.0)
		return


func _tick_cooldowns(fighter: Fighter, dt: float) -> void:
	fighter.invuln = maxf(0.0, fighter.invuln - dt)
	fighter._recovery = maxf(0.0, fighter._recovery - dt)


func _tick_fighter(fighter: Fighter, dt: float) -> void:
	_tick_cooldowns(fighter, dt)
	fighter._pose_time = maxf(0.0, fighter._pose_time - dt)
	if fighter.pose == "launched":
		var offset := Vector2(-fighter.facing * fighter.launch_distance * fighter.launch_progress, 0)
		var next := fighter.launch_start + offset
		fighter.pos = _enemy_bounds(next) if station != null else _bounds(next)
		if fighter._pose_time == 0.0:
			fighter.pose = "idle"
			fighter.thrown = false


func _in_reach(attacker: Fighter, target: Fighter, distance: float, lane: float) -> bool:
	var offset: Vector2 = target.pos - attacker.pos
	var forward: float = offset.x * attacker.facing
	return target.hp > 0 and forward >= -20.0 and forward <= distance and absf(offset.y) <= lane


# Only unblocked hits can apply follow-up effects like a knockdown or anchor pull.
func _receive_hit(target: Fighter, damage: int, knockback: float, direction: int, immunity: float,
		heavy := false) -> bool:
	var blocked := false
	if target == hero:
		if hero.try_evade_contact() or hero.invuln > 0.0:
			return false
		dodge_counter_time = 0.0
		if hero.pose == "guard" and direction == -hero.facing and (not heavy or _perfect_time > 1e-9):
			guard_flash = GUARD_FLASH_TIME
			perfect_guard = _perfect_time > 1e-9
			if perfect_guard:
				_reward_perfect_defense(false)
				counter_time = 0.30
				hero.invuln = counter_time
				return false
			blocked = true
			damage = ceili(damage * 0.5)
		else:
			guard_flash = 0.0
			perfect_guard = false
		counter_time = 0.0
		_drop_parcel()
		_release_grab()
		_chain_time = 0.0
		_cancel_punch_dash()
		var scale := supply_damage_scale
		if is_assisted():
			scale *= 0.85
		damage = roundi(damage * scale)
	elif target.district >= 0:
		target._follow = ""
		target.mirror_pos = Vector2.ZERO
	elif target.kind == Station.GUARDIAN_KIND:
		for i in range(station.projectiles.size() - 1, -1, -1):
			if station.projectiles[i].get("book", false):
				station.projectiles.remove_at(i)
	elif target.old_city == "queen":
		_command_mannequin(0.0)
	var hp_before := target.hp
	target.hp = maxi(0, hp_before - damage)
	if target == hero and hero.hp < hp_before:
		hero_damage = HeroDamage.new()
		hero_damage.hp_before = hp_before
		hero_damage.hp_after = hero.hp
		hero_damage.blocked = blocked
		hero_damage.direction = direction
		hero_damage.contact = hero.pos - Vector2(0, 88 + hero.height)
		rating.damaged()
		if hero.hp == 0:
			deaths += 1
	target.invuln = immunity
	if blocked and target.hp > 0:
		return false
	var next := target.pos + Vector2(direction * knockback, 0.0)
	if district_prop != null:
		next = district_prop.constrain(target.pos, next)
	target.pos = _enemy_bounds(next) if station != null and target != hero else _bounds(next)
	target.thrown = false
	target.throw_hits.clear()
	target.pose = "hurt"
	target._pose_time = 0.13 if target.elite else 0.21
	return true


func _lane_radius() -> float:
	return 35.0 if stage in [0, 4] and station.active and station.cleared == 7 else 70.0


func _lane_top(x: float) -> float:
	# A taxi occupies the curb lane only. Its nose nudges fighters into the road.
	var distance := absf(x - station.taxi_x())
	return maxf(600.0 - _lane_radius(), 530.0 + clampf(170.0 - distance, 0.0, 40.0))


func _bounds(feet: Vector2) -> Vector2:
	if station != null:
		var left := station.hero_left() if station.active else minf(hero.pos.x, Station.START_X)
		if station.segment_left > Station.START_X:
			left = maxf(left, station.segment_left)
		return feet.clamp(Vector2(left, _lane_top(feet.x)), Vector2(station.enemy_right, 600.0 + _lane_radius()))
	var right := traffic.limit_x() if traffic != null else 1280.0
	return feet.clamp(Vector2(70.0, 530.0), Vector2(right, 670.0))


func _enemy_bounds(feet: Vector2) -> Vector2:
	return feet.clamp(Vector2(station.enemy_left, _lane_top(feet.x)), Vector2(station.enemy_right, 600.0 + _lane_radius()))
