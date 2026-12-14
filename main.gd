extends Node2D

const Combat = preload("res://combat.gd")
const Sound = preload("res://sound.gd")
const Station = preload("res://station.gd")
const DistrictView = preload("res://district_view.gd")
const BossIntro = preload("res://boss_intro.gd")
const BossFinish = preload("res://boss_finish.gd")
const EndingView = preload("res://ending_view.gd")
const StreetEnemiesView = preload("res://street_enemies_view.gd")
const StationView = preload("res://station_view.gd")
const RIVER = preload("res://assets/river.png")
const MARKET = preload("res://assets/market.png")
const OLD_CITY_DISTRICTS := preload("res://assets/district0.png")
const Route = preload("res://route.gd")
const VENDOR = preload("res://assets/vendor.png")
const StrikeInk = preload("res://strike_ink.gd")
const MarketFx = preload("res://market_boss_fx.gd")
const MuseumFx = preload("res://museum_boss_fx.gd")
const ExecutiveFx = preload("res://executive_boss_fx.gd")
const ChapterBossFx = preload("res://chapter_boss_fx.gd")
const Race = preload("res://race.gd")
const RaceView = preload("res://race_view.gd")
const RaceAudio = preload("res://race_audio.gd")
const RIVER_STOP := 2
const STALL_X := 930.0
const CHARGE_TIME := 0.6
const ATTACK_BUFFER_TIME := 0.28
const TEAM_INPUT_WINDOW := 0.08
const RACE_KEYS := ["west", "east", "north", "south", "punch", "kick", "hop",
	"interact", "checkpoint", "return_to_shop", "race_drift", "race_reduced",
	"item1", "item2", "item3", "item4", "item5"]
const HeroView = preload("res://hero_view.gd")
const TeamFx = preload("res://team_fx.gd")
const BaseballView = preload("res://baseball_view.gd")
const SHEET = preload("res://assets/fighters.png")
const VOLUME_LABELS := ["主音量", "背景音樂", "戰鬥音效", "環境音效"]
const INK = Color("151831")
const GOLD = Color("ffda52")
const MINT = Color("68ffe0")
const KEYS = {
	"west": [KEY_A, KEY_LEFT], "east": [KEY_D, KEY_RIGHT],
	"north": [KEY_W, KEY_UP], "south": [KEY_S, KEY_DOWN],
	"punch": [KEY_J], "kick": [KEY_K], "hop": [KEY_SPACE],
	"interact": [KEY_E], "checkpoint": [KEY_C], "return_to_shop": [KEY_B],
	"item1": [KEY_1], "item2": [KEY_2], "item3": [KEY_3],
	"item4": [KEY_4], "item5": [KEY_5],
	"mute": [KEY_M],
	"retry": [KEY_R], "pause_game": [KEY_P], "back": [KEY_ESCAPE],
	"race_drift": [KEY_SHIFT], "race_reduced": [KEY_V],
}

var scenery := Node2D.new()
var chief := Node2D.new()
var game := Combat.new()
var sound := Sound.new()
var station_view := StationView.new()
var _teammates: Array = []
var street_reward := ""
var street_reward_time := 0.0
var font := preload("res://assets/fonts/noto-sans-tc-800-subset.ttf")
var paused := false
var quiet := false
var volume_channel := 0
var _visibility_callback: JavaScriptObject
var visit_time := 0.0
var run_time := 0.0
var failed_attempt_time := 0.0
var _attempt_started_at := 0.0
var ending_time := 0.0
var intro: BossIntro
var finish: BossFinish
var shopping := false
var receipt := ""
var elapsed := 0.0
var camera_x := 0.0
var impact := 0.0
var spark := Vector2.ZERO
var boss_hit_direction := 0
var transition := 0.0
var wait_for_release := false
var buffered := {"punch": 0.0, "kick": 0.0, "hop": 0.0}
var _punch_hold := 0.0
var _charged_strike := false
var _dash_origin := Vector2.ZERO
var _attack_tap := ""
var _team_window := 0.0
var _team_held := false
var _kick_landed := false
var _kick_buffer_extension := 0.0
var race: Race
var race_album := false
var race_won := false
var race_reduced := false
var _race_view := RaceView.new()
var _race_audio := RaceAudio.new()
var _race_held: Array[String] = []

func _ready() -> void:
	add_child(sound)
	add_child(_race_audio)
	add_child(scenery)
	scenery.z_index = -2
	scenery.draw.connect(_draw_scenery)
	add_child(chief)
	chief.z_index = -1
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://assets/ink.gdshader")
	chief.material = ink
	chief.draw.connect(_draw_chief)
	for action: String in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for code: int in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			InputMap.action_add_event(action, event)
	if OS.has_feature("web"):
		_visibility_callback = JavaScriptBridge.create_callback(_on_visibility_changed)
		JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _visibility_callback)


func _exit_tree() -> void:
	if _visibility_callback != null:
		JavaScriptBridge.get_interface("document").removeEventListener("visibilitychange", _visibility_callback)


func _on_visibility_changed(_args: Array) -> void:
	if JavaScriptBridge.get_interface("document").hidden:
		_pause_on_focus_loss()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_pause_on_focus_loss()


func _pause_on_focus_loss() -> void:
	if game.started and is_instance_valid(sound) and sound.is_node_ready():
		paused = true
		_cancel_pending_attack()
		sound.set_paused(true)
		if race != null:
			_clear_race_input()
			_race_audio.update(race, true)


func _cancel_pending_attack() -> void:
	_punch_hold = 0.0
	if _team_window > 0.0:
		buffered.punch = 0.0
		buffered.kick = 0.0
		_team_window = 0.0


func _set_scene_music(retry: bool = false) -> void:
	var stop: Dictionary = Route.STOPS[game.stage]
	var mode: String = stop.get("music", stop.type)
	sound.set_scene(stop.chapter, mode, retry)


func _input(event: InputEvent) -> void:
	for action: String in _race_held.duplicate():
		if event.is_action_released(action) and not Input.is_action_pressed(action):
			_race_held.erase(action)
	if race != null or not _race_held.is_empty():
		return
	if event.is_action_released("punch") or event.is_action_released("kick"):
		if not Input.is_action_pressed("punch") and not Input.is_action_pressed("kick"):
			_team_held = false
		return
	if game.team_time >= 0.0 or _team_held or _attack_tap == "team":
		return
	if not event.is_action_pressed("punch") and not event.is_action_pressed("kick"):
		return
	_attack_tap = "punch" if event.is_action_pressed("punch") else "kick"
	if paused or wait_for_release or (intro != null and intro.time < BossIntro.FIGHT) or not game.can_call_team():
		return
	# Delay only a summon-ready single key. A release ends the overlap window immediately.
	if Input.is_action_pressed("punch") and Input.is_action_pressed("kick"):
		if _team_window > 0.0:
			_attack_tap = "team"
	else:
		_team_window = TEAM_INPUT_WINDOW


func _physics_process(dt: float) -> void:
	# Focus changes can clear the key state without sending a release event.
	if _team_held and not Input.is_action_pressed("punch") and not Input.is_action_pressed("kick"):
		_team_held = false
	var attack_tap := _attack_tap
	_attack_tap = ""
	queue_redraw()
	if Input.is_action_just_pressed("mute"):
		quiet = not quiet
		sound.set_quiet(quiet)
	for action: String in _race_held.duplicate():
		if not Input.is_action_pressed(action):
			_race_held.erase(action)
	if race != null and not Input.is_action_just_pressed("retry"):
		_step_race(dt)
		return
	scenery.queue_redraw()
	chief.queue_redraw()
	var boss_retry := game.can_retry_boss()
	var assisted_retry := (game.can_accept_street_assistance() or game.can_accept_boss_assistance()) \
		and Input.is_action_just_pressed("interact")
	var retry := assisted_retry or (Input.is_action_just_pressed("checkpoint") and game.state == "lost"
		and (game.checkpoint_stage > 0 or game.station != null))
	var return_to_shop := boss_retry and Input.is_action_just_pressed("return_to_shop")
	if Input.is_action_just_pressed("retry") or retry or return_to_shop:
		if return_to_shop:
			game.retry_checkpoint()
		elif retry and boss_retry:
			game.retry_boss(assisted_retry)
		elif retry:
			game.retry_checkpoint(assisted_retry)
		else:
			if race != null:
				_leave_race()
			race_won = false
			game.reset()
			run_time = 0.0
			failed_attempt_time = 0.0
			_attempt_started_at = 0.0
			ending_time = 0.0
		_clear_intro()
		finish = null
		_teammates.clear()
		station_view.reset()
		street_reward_time = 0.0
		shopping = false
		wait_for_release = true
		_team_window = 0.0
		_team_held = false
		_punch_hold = 0.0
		_charged_strike = false
		_kick_landed = false
		for key: String in buffered:
			buffered[key] = 0.0
		paused = false
		sound.set_paused(false)
		if retry or return_to_shop:
			_set_scene_music(true)
		else:
			sound.set_scene(1, "title")
		camera_x = 0
		impact = 0
		transition = 0
		visit_time = 0
		return
	var pause_requested := Input.is_action_just_pressed("pause_game")
	if not shopping or paused:
		pause_requested = pause_requested or Input.is_action_just_pressed("back")
	if pause_requested and (paused or finish != null or game.state in ["fight", "clear", "rest"]):
		paused = not paused
		_cancel_pending_attack()
		sound.set_paused(paused)
		return
	if paused:
		_adjust_volume()
		return
	if intro != null:
		if intro.time < BossIntro.FIGHT and Input.is_action_just_pressed("interact"):
			_clear_intro()
			return
		var before := intro.time
		intro.time += dt
		if before < BossIntro.REVEAL and intro.time >= BossIntro.REVEAL:
			sound.cue("boss")
		if before < BossIntro.FIGHT and intro.time >= BossIntro.FIGHT:
			sound.cue("boss_land")
			if attack_tap == "" and Input.is_action_pressed("punch"):
				attack_tap = "punch"
			chief.transform = Transform2D.IDENTITY
			chief.modulate = Color.WHITE
		if intro.time < BossIntro.FIGHT:
			intro.frame_portrait(chief, game.enemies[0].pos)
			return
		# The stamp fades over live play. Accept the very first punch on the cue.
		if intro.time >= BossIntro.DURATION:
			_clear_intro()
	if finish != null:
		# Let the last strike recover, without spending run time or crossing the exit.
		var before := finish.time
		finish.time += dt
		impact = maxf(0, impact - dt)
		if finish.time > BossFinish.HOLD:
			game._step_hero(dt, Vector2.ZERO, false, false, false)
		if before < BossFinish.LAND and finish.time >= BossFinish.LAND:
			sound.cue("boss_land")
		if finish.time >= BossFinish.DURATION:
			finish = null
		return
	if wait_for_release:
		for action in ["west", "east", "north", "south", "punch", "kick", "hop"]:
			if Input.is_action_pressed(action):
				return
		wait_for_release = false
	if not _race_held.is_empty():
		return
	if not shopping and _near_river_bench() and Input.is_action_just_pressed("interact"):
		_enter_race()
		return
	if game.state == "won":
		ending_time += dt
	elif game.started and game.state != "lost":
		run_time += dt
	if shopping:
		_shop_input()
		return
	elapsed += dt
	station_view.tick(dt)
	street_reward_time = maxf(0.0, street_reward_time - dt)
	if game.started:
		visit_time += dt
	transition = maxf(0, transition - dt)
	impact = maxf(0, impact - dt)
	var move := Input.get_vector("west", "east", "north", "south")
	if _near_stall() and Input.is_action_just_pressed("interact"):
		shopping = true
		receipt = Route.STOPS[game.stage].line
		sound.set_shop_open(true)
		sound.cue("rest")
		return
	# Cleared street space remains traversable during the final hit effect.
	var frozen := impact > 0.115 and (game.station == null or game.station.active)
	# Attack recovery and queued attacks pause together during hit-stop.
	for key: String in buffered:
		if not frozen or key == "hop":
			buffered[key] = maxf(0, buffered[key] - dt)
	# Two separate taps can fit inside the chord window. Let the first strike
	# resolve before buffering the next one against its actual recovery.
	if attack_tap in ["punch", "kick"] and _team_window > 0.0 and not frozen and game.can_attack() \
			and (buffered.punch > 0.0 or buffered.kick > 0.0):
		_attack_tap = attack_tap
		attack_tap = ""
		_team_window = 0.0
	if attack_tap == "team" and game.call_team():
		_team_window = 0.0
		_team_held = Input.is_action_pressed("punch") or Input.is_action_pressed("kick")
		_punch_hold = 0.0
		_kick_landed = false
		_charged_strike = false
		for action: String in buffered:
			buffered[action] = 0.0
		impact = 0.0
		if intro != null:
			_clear_intro()
		frozen = false
		attack_tap = ""
		sound.cue("team_call")
	if attack_tap != "":
		_punch_hold = 0.0
		var window := ATTACK_BUFFER_TIME
		if _kick_landed:
			# Keep the tap alive through the tick that finishes the kick's recovery.
			window = maxf(window, game.hero._recovery + dt)
		_kick_buffer_extension = window - ATTACK_BUFFER_TIME
		buffered.punch = window if attack_tap == "punch" else 0.0
		buffered.kick = window if attack_tap == "kick" else 0.0
	if not Input.is_action_pressed("punch") and not Input.is_action_pressed("kick"):
		_team_window = 0.0
	else:
		_team_window = maxf(0.0, _team_window - dt)
	if game.team_time < 0.0 and Input.is_action_just_pressed("hop"):
		buffered.hop = 0.28
	if frozen:
		if game.station != null:
			game.station.tick(dt, game.hero.pos.x, game.hero.pos.x)
		return
	var first_step := not game.started
	var previous := game.state
	var stage := game.stage
	var hp := game.hero.hp
	var cash := game.cash
	var height := game.hero.height
	var targets := game.enemies.duplicate()
	var health: Array[int] = []
	for enemy: Combat.Fighter in targets:
		health.append(enemy.hp)
	var holding := Input.is_action_pressed("punch")
	var charged := not holding and _punch_hold >= CHARGE_TIME
	if not holding:
		_punch_hold = 0.0
	elif _punch_hold > 0.0 and _punch_hold < CHARGE_TIME:
		_punch_hold = minf(CHARGE_TIME, _punch_hold + dt)
		if _punch_hold >= CHARGE_TIME:
			sound.cue("punch_ready")
	var punch := _team_window == 0.0 and (charged or float(buffered.punch) > 0)
	var kick := _team_window == 0.0 and not _team_held and (Input.is_action_pressed("kick") or float(buffered.kick) > 0)
	# The newest tap takes priority over automatic repeat.
	if charged or float(buffered.punch) > float(buffered.kick):
		kick = false
	var jump := Input.is_action_pressed("hop") or float(buffered.hop) > 0
	var attack_count := game.attack_count
	var market_phase := game.market.phase if game.market != null else ""
	var market_dodge := game.market.result_time if game.market != null else 0.0
	var museum_phase := game.museum.phase if game.museum != null else ""
	var museum_time := game.museum.time if game.museum != null else 0.0
	var museum_dodge := game.museum.result_time if game.museum != null else 0.0
	var executive_phase := game.executive.phase if game.executive != null else ""
	var executive_dodge := game.executive.result_time if game.executive != null else 0.0
	var chapter_boss_phase := game.chapter_boss.phase if game.chapter_boss != null else ""
	var chapter_boss_feedback := game.chapter_boss.result_count if game.chapter_boss != null else 0
	var station_clears := game.station.cleared if game.station != null else 0
	var rear_notice := game.station.rear_notice if game.station != null else 0.0
	var station_poses: Array[String] = []
	if game.station != null:
		for enemy: Combat.Fighter in targets:
			station_poses.append(enemy.pose)
	if charged:
		_dash_origin = game.hero.pos - Vector2(0, height)
		sound.cue("station_whoosh")
	var team_before := game.team_time
	var was_dashing := game.dashing
	game.step(dt, move, punch, kick, jump, camera_x, charged, _punch_hold > 0.0)
	if team_before >= 0.0:
		if team_before < BaseballView.PITCH_TIME and game.team_time >= BaseballView.PITCH_TIME:
			sound.cue("team_pitch")
		if team_before < Combat.TEAM_IMPACT and game.team_time >= Combat.TEAM_IMPACT:
			sound.cue("team_impact")
			spark = targets[0].pos - Vector2(0, 92)
	if stage != game.stage and game.state == "fight":
		_attempt_started_at = run_time
	if previous == "fight" and game.state == "lost":
		failed_attempt_time += run_time - _attempt_started_at
		run_time = _attempt_started_at
	if game.station != null:
		if rear_notice == 0.0 and game.station.rear_notice > 0.0:
			sound.cue("street_rear")
		var elite_defeated := false
		for i in station_poses.size():
			var enemy: Combat.Fighter = targets[i]
			if enemy.elite and enemy.pose == "defeated":
				elite_defeated = true
			if station_poses[i] != "warn" and enemy.pose == "warn" and (
					(stage == 0 and enemy.kind == Station.CART_KIND) or enemy.kind >= Station.LOADER_KIND):
				sound.cue("station_warn")
			if station_poses[i] == "warn" and enemy.pose in ["punch", "charge", "pulse", "canopy", "throw", "quake", "broadcast"]:
				sound.cue("street_pulse" if enemy.pose in ["pulse", "broadcast"] else "station_whoosh")
				if enemy.pose in ["pulse", "canopy"] and enemy._charge_dodged:
					station_view.evade(game.hero.pos - Vector2(0, game.hero.height), game.hero.facing)
					sound.cue("station_dodge")
			if station_poses[i] == "charge" and enemy.pose in ["idle", "retreat"] and enemy._charge_dodged and not enemy._charge_hit:
				station_view.evade(game.hero.pos - Vector2(0, game.hero.height), game.hero.facing)
				sound.cue("station_dodge")
		if game.station.cleared > station_clears:
			var milestone := "本站通關" if game.state == "clear" else "波次清場"
			street_reward = "%s  +$%d" % [milestone, game.cash - cash]
			if game.hero.hp > hp:
				street_reward += "  +%d HP" % (game.hero.hp - hp)
			street_reward_time = 2.0
			if game.state != "clear":
				sound.cue("clear")
		elif elite_defeated:
			street_reward = "ELITE  +$%d" % Combat.ELITE_CASH
			street_reward_time = 2.0
	if previous == "fight" and game.state in ["clear", "won"] and Route.STOPS[stage].type == "boss":
		finish = BossFinish.new(stage, targets[0], game.hero.facing, game.cash - cash, game.hero.hp - hp)
		for key: String in buffered:
			buffered[key] = 0.0
		if game.state == "clear":
			sound.boss_victory()
	if game.attack_count != attack_count:
		_charged_strike = charged or was_dashing
		_punch_hold = dt if holding and not kick and not _charged_strike else 0.0
		_kick_landed = game.kick_connected
		buffered.punch = 0.0
		buffered.kick = 0.0
	if game.hero.hp < hp or stage != game.stage or game.state != "fight":
		_punch_hold = 0.0
	if game.hero.pose != "punch":
		_charged_strike = false
	if height == 0 and game.hero.height > 0:
		buffered.hop = 0.0
		sound.cue("jump")
	# Changing to the ending score stops existing cues. Start the final hit afterwards.
	if previous != game.state and game.state == "won":
		sound.set_scene(Route.STOPS[game.stage].chapter, game.state)
	var hit_shown := false
	for i in targets.size():
		if targets[i].hp < health[i]:
			if not hit_shown and team_before < 0.0:
				_hit(targets[i], "kick" if _kick_landed else "punch")
				hit_shown = true
			if targets[i].pose == "defeated":
				var away := game.hero.facing
				if team_before >= 0.0:
					away = 1 if targets[i].pos.x >= game.hero.pos.x else -1
				else:
					sound.cue("station_defeat")
				station_view.defeat(targets[i].pos, targets[i].kind, away, targets[i]._style, targets[i].elite, stage, game._street_roll)
	if game.hero.hp < hp:
		_kick_landed = false
		buffered.punch = maxf(0.0, buffered.punch - _kick_buffer_extension)
		buffered.kick = maxf(0.0, buffered.kick - _kick_buffer_extension)
		_kick_buffer_extension = 0.0
		_hit(game.hero, "hurt")
	if first_step and game.started or stage != game.stage:
		_set_scene_music()
	if previous != game.state and game.state == "lost":
		sound.set_scene(Route.STOPS[game.stage].chapter, game.state)
	if previous != game.state and game.state != "fight":
		if game.station != null and game.state == "clear":
			sound.cue("station_won")
		elif game.state != "clear" or Route.STOPS[stage].type != "boss":
			sound.cue(game.state)
	if game.station != null and game.started and game.state in ["fight", "clear"]:
		var elite_active := false
		for foe: Combat.Fighter in game.enemies:
			if foe.elite and foe.hp > 0:
				elite_active = true
				break
		sound.set_street_mix(game.station.active, game.station.cleared,
			float(game.hero.hp) / game.hero.max_hp, dt, elite_active, game.station.waves.size())
	if game.market != null and game.state == "fight":
		_update_market_sound(market_phase, market_dodge, dt)
	if game.museum != null and game.state == "fight":
		_update_museum_sound(museum_phase, museum_time, museum_dodge, dt)
	if game.executive != null and game.state == "fight":
		_update_executive_sound(executive_phase, executive_dodge, dt)
	if game.chapter_boss != null and game.state == "fight":
		_update_chapter_boss_sound(chapter_boss_phase, chapter_boss_feedback, dt)
	if stage != game.stage:
		_kick_landed = false
		station_view.reset()
		for key: String in buffered:
			buffered[key] = 0.0
		visit_time = 0
		transition = 0.34
		camera_x = 0
		if Route.STOPS[game.stage].type == "boss":
			transition = 0.0
			intro = BossIntro.new(game.stage)
			intro.frame_portrait(chief, game.enemies[0].pos)
			sound.cue("station_whoosh")
	if game.team_time >= 0.0:
		BaseballView.update_actors(_teammates, game, camera_x)
		return
	_teammates.clear()
	var target_x := Station.camera_target(game.hero.pos.x, game.station.world_right) if game.station != null else clampf((game.hero.pos.x - 490) * 0.1, 0, 72)
	camera_x = lerpf(camera_x, target_x, 1.0 - exp(-10.0 * dt))

func _clear_intro() -> void:
	intro = null
	chief.transform = Transform2D.IDENTITY
	chief.modulate = Color.WHITE


func _update_market_sound(previous_phase: String, previous_feedback: float, dt: float) -> void:
	var battle := game.market
	var warning := game.state == "fight" and battle.phase == "warn"
	if previous_phase != battle.phase:
		if battle.phase == "enrage":
			sound.cue("market_enrage")
		elif warning and battle.move in ["roundhouse", "tornado"]:
			sound.cue("market_" + battle.move)
	if game.state == "fight" and battle.result == "dodge" and battle.result_time > previous_feedback:
		sound.cue("market_dodge")
	sound.set_boss_mix(battle.enraged, warning and battle.move == "tornado", float(game.hero.hp) / game.hero.max_hp, dt)


func _update_museum_sound(previous_phase: String, previous_time: float, previous_feedback: float, dt: float) -> void:
	var battle := game.museum
	var warning := game.state == "fight" and battle.phase == "warn" and battle.move == "meteors"
	if previous_phase != battle.phase:
		if battle.phase == "enrage":
			sound.cue("museum_enrage")
		elif warning:
			sound.cue("museum_meteors")
		elif battle.phase == "warn" and battle.move == "stomp":
			sound.cue("museum_stomp_warn")
		elif battle.phase == "active":
			if battle.move == "stomp":
				sound.cue("museum_stomp")
			elif battle.move == "meteors":
				sound.cue("museum_impact")
	elif battle.phase == "active" and battle.move == "meteors" and previous_time + battle.EPSILON < battle.IMPACTS[1] \
			and battle.time + battle.EPSILON >= battle.IMPACTS[1]:
		sound.cue("museum_impact")
	if game.state == "fight" and battle.result == "dodge" and battle.result_time > previous_feedback:
		sound.cue("market_dodge")
	sound.set_boss_mix(battle.enraged, warning, float(game.hero.hp) / game.hero.max_hp, dt)


func _update_executive_sound(previous_phase: String, previous_feedback: float, dt: float) -> void:
	var battle := game.executive
	var warning := battle.phase == "warn"
	if previous_phase != battle.phase:
		if battle.phase == "enrage":
			sound.cue("executive_enrage")
		elif warning:
			match battle.move:
				"shoe": sound.cue("executive_kick")
				"briefcase": sound.cue("executive_briefcase")
				"cards": sound.cue("executive_cards")
				"banknotes": sound.cue("executive_ultimate")
	if battle.result == "dodge" and battle.result_time > previous_feedback:
		sound.cue("market_dodge")
	sound.set_boss_mix(battle.enraged, warning and battle.move == "banknotes", float(game.hero.hp) / game.hero.max_hp, dt)


func _update_chapter_boss_sound(previous_phase: String, previous_feedback: int, dt: float) -> void:
	var battle := game.chapter_boss
	var warning := battle.phase == "warn"
	if previous_phase != battle.phase:
		if battle.phase == "enrage":
			sound.cue("chapter_boss_phase_%d_%d" % [battle.chapter, battle.tier])
		elif warning:
			sound.cue("chapter_boss_" + battle.move)
	if battle.result == "dodge" and battle.result_count != previous_feedback:
		sound.cue("market_dodge")
	var health := float(game.hero.hp) / game.hero.max_hp
	var ultimate_warning := warning and battle.is_ultimate()
	sound.set_chapter_boss_mix(battle.tier, ultimate_warning, health, dt)


func _near_river_bench() -> bool:
	return game.stage == RIVER_STOP and game.state == "rest" and game.hero.height == 0.0 \
		and game.hero.pos.x >= 110.0 and game.hero.pos.x <= 230.0


func _clear_race_input() -> void:
	_attack_tap = ""
	_kick_landed = false
	for action: String in buffered:
		buffered[action] = 0.0
	_race_held.clear()
	for action: String in RACE_KEYS:
		if Input.is_action_pressed(action):
			_race_held.append(action)


func _race_pressed(action: String) -> bool:
	return action not in _race_held and Input.is_action_pressed(action)


func _race_tapped(action: String) -> bool:
	return action not in _race_held and Input.is_action_just_pressed(action)


func _enter_race() -> void:
	_race_view.attach(self)
	race = Race.new()
	race_album = race_won
	_clear_race_input()
	sound.set_paused(true)
	scenery.visible = false
	chief.visible = false


func _leave_race() -> void:
	_race_audio.stop()
	race = null
	race_album = false
	_clear_race_input()
	sound.set_paused(false)
	scenery.visible = true
	chief.visible = true
	scenery.queue_redraw()
	chief.queue_redraw()


func _step_race(dt: float) -> void:
	if Input.is_action_just_pressed("pause_game") or Input.is_action_just_pressed("back"):
		paused = not paused
		_clear_race_input()
		if not paused:
			# A release while the race was paused cannot award a drift boost.
			race.p.drift = 0.0
			race.p.charge = 0.0
		_race_audio.update(race, true)
		return
	if paused:
		return
	if _race_tapped("return_to_shop") or (race_album and _race_tapped("interact")):
		_leave_race()
		return
	if _race_tapped("race_reduced"):
		race_reduced = not race_reduced
	if (race_album or race.mode == "finish") and _race_tapped("checkpoint"):
		race_album = false
		_race_audio.stop()
		race.start()
		_clear_race_input()
	elif race_album:
		return
	elif race.mode == "finish" and race.position == 1 and _race_tapped("interact"):
		race_album = true
		_clear_race_input()
		_race_audio.stop()
		return
	elif race.mode == "ready" and _race_tapped("punch"):
		race.start()
	else:
		var was_finished := race.mode == "finish"
		var steer := float(_race_pressed("east")) - float(_race_pressed("west"))
		race.step(dt, steer, _race_pressed("punch"), _race_pressed("kick"),
			_race_pressed("race_drift"), _race_tapped("hop"))
		if not was_finished and race.mode == "finish":
			race_won = race_won or race.position == 1
			_clear_race_input()
	_race_audio.update(race, false)


func _near_stall() -> bool:
	return game.state == "rest" and absf(game.hero.pos.x - STALL_X) <= 180

func _shop_input() -> void:
	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("back"):
		shopping = false
		sound.set_shop_open(false)
		return
	for i in Combat.MENU.size():
		if Input.is_action_just_pressed("item%d" % (i + 1)):
			var old_cash := game.cash
			receipt = game.buy(i)
			sound.cue("paid" if game.cash < old_cash else "declined")
			return

func _adjust_volume() -> void:
	var channel_change := int(Input.is_action_just_pressed("south")) - int(Input.is_action_just_pressed("north"))
	volume_channel = posmod(volume_channel + channel_change, VOLUME_LABELS.size())
	var volume_change := int(Input.is_action_just_pressed("east")) - int(Input.is_action_just_pressed("west"))
	if volume_change != 0:
		sound.set_volume(volume_channel, sound.get_volume(volume_channel) + volume_change * 10)


func _hit(target: Combat.Fighter, cue: String) -> void:
	spark = target.pos + Vector2(target.facing * 38, -92)
	impact = 0.16
	boss_hit_direction = 0
	if target == game.hero and Route.STOPS[game.stage].type == "boss":
		# Record the contact before knockback. The hero can be facing away.
		for battle in [game.market, game.museum, game.executive, game.chapter_boss]:
			if battle != null:
				boss_hit_direction = battle.direction
				if game.chapter_boss != null:
					boss_hit_direction = ChapterBossFx.contact_direction(game.chapter_boss, game.enemies[0].facing)
				spark = battle.result_pos - Vector2(0, 88 + target.height)
				break
	if cue == "punch" and _charged_strike:
		impact = 0.20
		cue = "kick"
	elif cue == "punch":
		var step := game.hero.punch_step
		# Give the three contacts one, two, and three frozen frames at 60 Hz.
		impact += (step - 1) / 60.0
		if step == 2:
			spark.y -= 16.0
	sound.cue(cue)

func _draw_punch_power(feet: Vector2) -> void:
	var facing := game.hero.facing
	var chest := feet - Vector2(0, 81 + game.hero.height)
	if game.dashing or _charged_strike:
		var power := 1.0 - smoothstep(0.12, 0.55, game.hero.pose_progress)
		StrikeInk.sweep(self, chest + Vector2(4 * facing, 9), chest + Vector2(76 * facing, -7),
			chest + Vector2(139 * facing, 0), 19.0, Color("ff762c"), GOLD, power)
	elif _punch_hold >= 0.12:
		var ratio := _punch_hold / CHARGE_TIME
		var color := GOLD if ratio >= 1.0 else MINT
		var bar := chest - Vector2(37, 107)
		draw_rect(Rect2(bar, Vector2(74, 11)), INK)
		draw_rect(Rect2(bar + Vector2(2, 2), Vector2(70 * ratio, 7)), color)
		StrikeInk.charge(self, chest + Vector2(44 * facing, 0), ratio, color, Color.WHITE)


func _shake() -> float:
	if finish != null:
		return finish.shake()
	var age := game.team_time - Combat.TEAM_IMPACT
	if age >= 0 and age < 0.18:
		return roundf(5.0 * cos(age * 117) * (1.0 - age / 0.18))
	return roundf(sin(impact * 160) * impact * 25)

func _draw_scenery() -> void:
	if game.state == "won" and ending_time >= EndingView.CUT:
		return
	if game.station != null:
		var left := roundf(camera_x) - _shake()
		if game.stage == Station.SOGO_STOP:
			DistrictView.draw(scenery, game.stage, left, elapsed)
		else:
			station_view.street(scenery, left, elapsed, game.stage)
		if game.station.active:
			station_view.gate(scenery, game.station.forward_limit() - left, elapsed)
		for enemy: Combat.Fighter in game.enemies:
			StreetEnemiesView.draw_floor(scenery, enemy, left)
			StreetEnemiesView.draw_contact(scenery, enemy, left)
		return
	if game.stage >= 8:
		DistrictView.draw(scenery, game.stage, roundf(camera_x) - _shake(), elapsed)
	elif game.stage < 4:
		var rect := Rect2(-6 - camera_x * 0.35 + _shake(), -12, 1318, 742)
		scenery.draw_texture_rect(RIVER if game.stage == RIVER_STOP else MARKET, rect, false)
		if game.stage == RIVER_STOP:
			_draw_river_bench(rect.position.x)
	else:
		var index := game.stage - 4
		var quadrant := OLD_CITY_DISTRICTS.get_size() / 2
		var source := Rect2(Vector2(index % 2, (index % 4) / 2) * quadrant, quadrant).grow(-3)
		scenery.draw_texture_rect_region(OLD_CITY_DISTRICTS, Rect2(-6 - camera_x + _shake(), -32, 1364, 768), source)
	if intro != null:
		intro.draw_backdrop(scenery)
		if intro.time < BossIntro.FIGHT:
			var feet: Vector2 = chief.position + game.enemies[0].pos * chief.scale
			scenery.draw_set_transform(feet, 0, chief.scale * Vector2(1, 0.17))
			scenery.draw_circle(Vector2.ZERO, 77, Color("15112699"))
			scenery.draw_set_transform(Vector2.ZERO)
			return
	if finish != null:
		finish.draw_backdrop(scenery)
		return
	for foe: Combat.Fighter in game.enemies:
		if foe.kind != 3:
			continue
		if game.market != null:
			MarketFx.draw_floor(scenery, game.market, Vector2(roundf(camera_x) - _shake(), 0))
		elif game.museum != null:
			MuseumFx.draw_floor(scenery, game.museum, Vector2(roundf(camera_x) - _shake(), 0))
		elif game.executive != null:
			ExecutiveFx.draw_floor(scenery, game.executive, Vector2(roundf(camera_x) - _shake(), 0))
		elif game.chapter_boss != null:
			ChapterBossFx.draw_floor(scenery, game.chapter_boss, Vector2(roundf(camera_x) - _shake(), 0))
		scenery.draw_set_transform(foe.pos - Vector2(camera_x - _shake(), 0), 0, Vector2(1, 0.17))
		scenery.draw_circle(Vector2.ZERO, 77, Color("15112699"))
		scenery.draw_set_transform(Vector2.ZERO)
		# The boss ink canvas sits between the two rows of street actors.
		var back_row: Array = []
		_add_allies(back_row, true)
		back_row.sort_custom(_actor_before)
		var offset := Vector2(roundf(camera_x) - _shake(), 0)
		for actor in back_row:
			if actor is BaseballView.Player:
				BaseballView.draw_player(scenery, actor, offset)
			else:
				HeroView.draw_hero(scenery, actor.pos.round() - offset, actor, elapsed)


func _add_allies(actors: Array, behind_boss: bool) -> void:
	var boss_y := -INF
	if not _teammates.is_empty() and not game.enemies.is_empty() and game.enemies[0].kind == 3:
		boss_y = game.enemies[0].pos.y
	if (game.hero.pos.y < boss_y) == behind_boss:
		actors.append(game.hero)
	for player in _teammates:
		if (player.pos.y < boss_y) == behind_boss:
			actors.append(player)


func _actor_before(a, b) -> bool:
	if a.pos.y != b.pos.y:
		return a.pos.y < b.pos.y
	if a is BaseballView.Player or b is BaseballView.Player:
		return a is BaseballView.Player and not b is BaseballView.Player
	if a is Combat.Fighter and a == game.hero:
		return false
	if b is Combat.Fighter and b == game.hero:
		return true
	return a is Combat.Fighter and b is Dictionary


func _draw_river_bench(left: float) -> void:
	var bench := Vector2(roundf(left + 147.0), 442.0)
	var shimmer := 0.65 + 0.25 * sin(elapsed * 3.0)
	var tint := MINT if race_won else GOLD
	scenery.draw_rect(Rect2(bench - Vector2(98, 9), Vector2(196, 27)), Color(tint, shimmer * 0.15))
	scenery.draw_line(bench - Vector2(89, 4), bench + Vector2(94, -4), Color(tint, shimmer), 3)
	var film := Rect2(bench + Vector2(-19, -57), Vector2(38, 27))
	scenery.draw_rect(film.grow(3), INK)
	scenery.draw_rect(film, tint)
	scenery.draw_rect(film.grow(-5), INK)
	for i in 4:
		var x := film.position.x + 4 + i * 9
		scenery.draw_rect(Rect2(x, film.position.y + 1, 3, 2), INK)
		scenery.draw_rect(Rect2(x, film.end.y - 3, 3, 2), INK)


func _draw() -> void:
	if race != null:
		_race_view.draw(self, font, race, paused, race_album, race_reduced)
		return
	if game.state == "won" and ending_time >= EndingView.CUT:
		EndingView.draw_full(self, font, ending_time, run_time, game.enemies_defeated, game.deaths, game.cash)
		if paused:
			_center("P  繼續", 688, 22, MINT)
		return
	if intro != null and intro.time < BossIntro.FIGHT:
		_draw_intro()
		return
	var shake := _shake()
	if game.state == "rest":
		var x := roundf(STALL_X - camera_x)
		draw_texture_rect(VENDOR, Rect2(x - 116, 327, 232, 232), false)
		_label("E  買小吃" if _near_stall() else "小吃補給", Vector2(x - 51, 324 + sin(elapsed * 4) * 4), 24, GOLD)
	var actors: Array = []
	actors.append_array(game.enemies)
	_add_allies(actors, false)
	var offset := Vector2(roundf(camera_x) - shake, 0)
	if game.station != null:
		station_view.draw_effects(self, offset.x)
		for projectile: Dictionary in game.station.projectiles:
			if projectile.get("quake", false):
				StreetEnemiesView.quake(self, projectile.pos - offset, projectile.direction, elapsed)
			else:
				actors.append(projectile)
	# At one depth, draw the mast, then its box, then the hero.
	actors.sort_custom(_actor_before)
	var airborne: HeroView.Silhouette
	for actor in actors:
		if actor is BaseballView.Player:
			BaseballView.draw_player(self, actor, offset)
			continue
		if actor is Dictionary:
			var travel := Station.BOX_RANGE - float(actor.remaining)
			var jump := airborne if actor.pos.y - game.hero.pos.y <= Station.BOX_LANE else null
			station_view.cargo(self, actor.pos - offset, actor.direction, elapsed, travel, jump)
			continue
		var fighter: Combat.Fighter = actor
		if fighter.boost_time > 0.0:
			StreetEnemiesView.boost(self, fighter.pos - offset, elapsed)
		if fighter != game.hero and fighter.pose == "knocked_down":
			var flight := 1.0
			var feet := fighter.pos - offset
			if game.team_time >= Combat.TEAM_IMPACT:
				flight = clampf((game.team_time - Combat.TEAM_IMPACT) / 0.46, 0, 1)
				var start := game.team_starts[game.team_targets.find(fighter)]
				feet = start.lerp(fighter.pos, flight) - offset
			var away := 1 if fighter.pos.x >= game.team_origin.x else -1
			station_view.knockdown(self, fighter, feet, flight, away, game.stage, game._street_roll)
			continue
		if fighter.kind >= Station.CART_KIND:
			var feet := fighter.pos - offset
			var speaker := StationView.PlazaSpeakerView.applies(game.stage, fighter.kind, fighter._style)
			if speaker:
				StationView.PlazaSpeakerView.draw(self, feet, fighter, elapsed)
			elif fighter.kind >= Station.PATROL_KIND:
				StreetEnemiesView.draw_enemy(self, feet, fighter, elapsed)
				if fighter.has_armor():
					StreetEnemiesView.armor_sparks(self, feet, fighter.facing, elapsed)
			else:
				station_view.local_enemy(self, feet, fighter.kind, fighter.facing, fighter.pose, fighter._pose_time, elapsed, fighter.street_move, fighter._boxes_left, game.stage)
			var night_stall := StationView.NightStallView.applies(game.stage, fighter.kind)
			var tall := speaker or night_stall or StationView.StationCartView.applies(game.stage, fighter.kind)
			var bar := feet + Vector2(-39, -192 if tall else -159)
			draw_rect(Rect2(bar, Vector2(78, 11)), INK)
			draw_rect(Rect2(bar + Vector2(2, 2), Vector2(74.0 * fighter.hp / fighter.max_hp, 7)), GOLD)
			if (speaker or night_stall) and fighter.pose == "warn":
				_label("!", bar + Vector2(31, -5), 36, GOLD)
			elif fighter.pose == "entry":
				_label("ELITE", bar + Vector2(7, -9), 22, GOLD)
		elif fighter == game.hero:
			if fighter.height >= 40.0 and game.station != null and not game.station.projectiles.is_empty():
				airborne = HeroView.Silhouette.new()
			var trail := Vector2.ZERO
			if game.dashing or _charged_strike:
				trail = _dash_origin - (fighter.pos - Vector2(0, fighter.height))
			HeroView.draw_hero(self, fighter.pos.round() - offset, fighter, elapsed, airborne,
				_punch_hold / CHARGE_TIME, trail)
			_draw_punch_power(fighter.pos.round() - offset)
		elif fighter.kind in [1, 2]:
			var feet := fighter.pos - offset
			var night := StationView.PlazaNightView.variant(game.stage, fighter.kind, fighter._style, game._street_roll)
			if night:
				StationView.PlazaNightView.draw(self, feet, fighter, elapsed, night)
			elif StationView.PlazaHeavyView.applies(game.stage, fighter.kind, fighter._style):
				StationView.PlazaHeavyView.draw(self, feet, fighter, elapsed)
			else:
				var entry_age := 1.0
				if StationView.PlazaBouncerView.applies(game.stage, fighter.kind, fighter._style):
					entry_age = station_view.plaza_bouncer.entry_age(fighter, elapsed)
					feet += station_view.plaza_bouncer.entry_offset(fighter, entry_age)
				StreetEnemiesView.draw_enemy(self, feet, fighter, elapsed, game.stage, entry_age)
			if fighter.has_armor():
				StreetEnemiesView.armor_sparks(self, feet, fighter.facing, elapsed)
			if StationView.PlazaKingpinView.applies(game.stage, fighter.kind, fighter._style):
				_draw_kingpin_bar(feet, fighter)
				continue
			var bar := feet + Vector2(-38, -187)
			draw_rect(Rect2(bar, Vector2(76, 11)), INK)
			draw_rect(Rect2(bar + Vector2(2, 2), Vector2(72.0 * fighter.hp / fighter.max_hp, 7)), Color("ff644b"))
			if fighter.pose == "warn":
				_label("!", bar + Vector2(31, -5), 36, GOLD)
		elif game.market != null:
			MarketFx.draw_effects(self, game.market, fighter, game.hero, offset, elapsed)
		elif game.museum != null:
			MuseumFx.draw_effects(self, game.museum, fighter, game.hero, offset)
		elif game.executive != null:
			ExecutiveFx.draw_effects(self, game.executive, fighter, game.hero, offset)
		elif game.chapter_boss != null:
			ChapterBossFx.draw_effects(self, game.chapter_boss, fighter, game.hero, offset)
	if game.team_time >= 0.0:
		var age := game.team_time - Combat.TEAM_IMPACT
		if age >= 0.0 and age < 0.18:
			for target in game.team_starts:
				StrikeInk.burst(self, target - offset - Vector2(0, 90), 1, 55, GOLD, Color.WHITE, 1.0 - age / 0.18)
	elif game.boss_stun > 0.0 and not game.enemies.is_empty():
		var boss_feet := game.enemies[0].pos - offset
		var rise := 205.0 if game.market != null else 255.0
		TeamFx.stars(self, Vector2(boss_feet.x, maxf(125, boss_feet.y - rise)), game.boss_stun)
	if impact > 0 and boss_hit_direction != 0:
		# Draw over both fighters, even when the hero is nearer the camera.
		var age := 1.0 - impact / 0.16
		var color := MarketFx.CRIMSON
		if game.chapter_boss != null:
			color = ChapterBossFx.PALETTES[game.chapter_boss.chapter][0]
		elif game.museum != null:
			color = MuseumFx.EARTH
		elif game.executive != null:
			color = ExecutiveFx.VIOLET
		StrikeInk.contact(self, spark - offset, boss_hit_direction, age, color)
	elif impact > 0:
		var center := spark - offset
		var strength := clampf(impact / 0.18, 0.0, 1.0)
		var inner_radius := lerpf(49.0, 20.0, strength)
		var outer_radius := lerpf(56.0, 53.0, strength)
		var width := lerpf(1.0, 3.0, strength)
		for i in 9:
			var ray := Vector2.RIGHT.rotated(i * TAU / 9.0)
			var color := Color(GOLD if i % 2 else Color.WHITE, sqrt(strength))
			draw_line(center + ray * inner_radius, center + ray * outer_radius, color, width, true)
	if finish != null:
		finish.draw(self, font, spark - Vector2(roundf(camera_x) - shake, 0))
		if paused:
			_overlay(Route.STOPS[game.stage])
		return
	if intro != null:
		_draw_intro()
		return
	_hud()
	if transition > 0:
		draw_rect(Rect2(0, 0, 1280, 720), Color(INK, transition / 0.34))


func _draw_intro() -> void:
	intro.draw(self, font)
	if paused:
		_overlay(Route.STOPS[game.stage])


func _draw_chief() -> void:
	if intro == null or intro.time >= BossIntro.FIGHT:
		chief.transform = Transform2D.IDENTITY
	if game.boss_stun > 0.0 and not game.enemies.is_empty():
		var feet := game.enemies[0].pos - Vector2(roundf(camera_x) - _shake(), 0)
		var sway := Transform2D(0.085 * sin(game.boss_stun * 9), Vector2.ZERO)
		sway.y *= 0.86 + 0.025 * cos(game.boss_stun * 12)
		sway.origin = feet - sway.basis_xform(feet)
		chief.transform = sway
	chief.material.set_shader_parameter("dissolve", BossFinish.Fall.fade(finish.time) if finish != null else 0.0)
	if finish != null:
		finish.draw_body(chief, roundf(camera_x) - _shake())
		return
	if game.enemies.is_empty() or game.enemies[0].kind != 3:
		return
	# Hold the guard pose during the close-up, with a small shift of weight.
	var pose_time := elapsed
	if intro != null and intro.time < BossIntro.FIGHT:
		pose_time = -0.05 * sin(PI * intro.time / BossIntro.FIGHT)
	var f: Combat.Fighter = game.enemies[0]
	var tint := boss_hit_direction == 0 and impact > 0.08 and f.pos.distance_to(spark + Vector2(0, 92)) < 65
	if game.market != null:
		MarketFx.draw_chief(chief, game.market, f, Vector2(roundf(camera_x) - _shake(), 0), pose_time, tint)
		return
	if game.museum != null:
		MuseumFx.draw_chief(chief, game.museum, f, Vector2(roundf(camera_x) - _shake(), 0), pose_time, tint)
		return
	if game.executive != null:
		ExecutiveFx.draw_chief(chief, game.executive, f, Vector2(roundf(camera_x) - _shake(), 0), pose_time, tint)
		return
	if game.chapter_boss != null:
		ChapterBossFx.draw_chief(chief, game.chapter_boss, f, Vector2(roundf(camera_x) - _shake(), 0), pose_time, tint)


func _draw_shop() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("0c1237a8"))
	draw_rect(Rect2(259, 91, 776, 550), Color("090c23"))
	draw_rect(Rect2(252, 84, 776, 550), MINT)
	draw_rect(Rect2(256, 88, 768, 542), INK)
	draw_rect(Rect2(256, 88, 768, 5), GOLD)
	_label(Route.STOPS[game.stage].name + "小吃", Vector2(282, 140), 36, GOLD)
	_right("$ %d" % game.cash, 997, 140, 32, GOLD)
	_label("體力  %d / %d     攻擊  +%d" % [game.hero.hp, game.hero.max_hp, game.attack_bonus], Vector2(284, 181), 22, MINT)
	var next_stop: String = Route.STOPS[Route.next_stage(game.stage)].name
	_right("下一站  " + next_stop, 994, 181, 20, MINT)
	for i in Combat.MENU.size():
		var food: Dictionary = Combat.MENU[i]
		var blocker := game.purchase_blocker(i)
		var available := blocker.is_empty()
		var accent := MINT if available else Color("a7afc3")
		var y := 201 + i * 62
		draw_rect(Rect2(280, y, 720, 54), Color("272d4a") if available else Color("22263e"))
		draw_rect(Rect2(280, y, 4, 54), accent)
		draw_rect(Rect2(294, y + 10, 34, 34), accent)
		draw_string(font, Vector2(304, y + 35), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
		_label(food.name, Vector2(344, y + 35), 24, Color.WHITE if available else accent)
		_label(food.description, Vector2(513, y + 34), 20, accent)
		if not available:
			_right(blocker, 899, y + 34, 17, accent)
		_right("$%d" % food.price, 981, y + 35, 23, GOLD if available else accent)
	_label(receipt, Vector2(284, 549), 22, GOLD)
	_label("1–5  購買", Vector2(284, 597), 20)
	_right("E / Esc  離開", 994, 597, 20)


func _label(value: String, pos: Vector2, size: int, color := Color.WHITE) -> void:
	draw_string_outline(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, INK)
	draw_string(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _center(value: String, baseline: int, size: int, color := Color.WHITE) -> void:
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_label(value, Vector2(roundf(640 - width / 2), baseline), size, color)

func _draw_kingpin_bar(feet: Vector2, foe: Combat.Fighter) -> void:
	var origin := feet.round() - Vector2(80, 198)
	origin.x = clampf(origin.x, 8, 1112)
	draw_rect(Rect2(origin, Vector2(160, 13)), INK)
	draw_rect(Rect2(origin + Vector2(2, 2), Vector2(156, 9)), StationView.PlazaKingpinView.WINE)
	draw_rect(Rect2(origin + Vector2(2, 2), Vector2(156.0 * foe.hp / foe.max_hp, 9)), GOLD)
	_label("第一廣場扛霸子", origin + Vector2(3, -6), 22, GOLD)
	if foe.pose == "warn":
		_label("!", origin + Vector2(73, -34), 36, GOLD)


func _draw_team_energy() -> void:
	var ready := game.can_call_team()
	draw_rect(Rect2(21, 95, 74, 24), INK)
	draw_circle(Vector2(35, 107), 9, Color.WHITE)
	for side in [-1, 1]:
		var seam := Vector2(35 + side * 10, 107)
		var angle := PI if side > 0 else 0.0
		draw_arc(seam, 7, angle - 1.1, angle + 1.1, 10, Color("dc3546"), 2, true)
	_label("J+K", Vector2(48, 114), 18, GOLD if ready else Color("b3bfca"))
	for bar in 2:
		var x := 106 + bar * 123
		var hits := clampi(game.energy - bar * Combat.ENERGY_BAR, 0, Combat.ENERGY_BAR)
		draw_rect(Rect2(x, 94, 119, 21), INK)
		var tint := GOLD if hits == Combat.ENERGY_BAR else MINT
		for i in Combat.ENERGY_BAR:
			draw_rect(Rect2(x + 4 + i * 14, 98, 13, 13), tint if i < hits else Color("354563"))
			if i < hits:
				draw_rect(Rect2(x + 4 + i * 14, 98, 13, 3), tint.lightened(0.5))


func _hud() -> void:
	draw_rect(Rect2(21, 20, 74, 74), INK)
	draw_rect(Rect2(25, 24, 66, 66), MINT)
	draw_texture_rect_region(SHEET, Rect2(25, 24, 66, 66), Rect2(87, 7, 181, 181))
	_label("阿豪", Vector2(108, 49), 26)
	_label("$ %d" % game.cash, Vector2(261, 49), 24, GOLD)
	draw_rect(Rect2(106, 60, 242, 26), INK)
	for i in 10:
		var x := 111 + 23 * i
		draw_rect(Rect2(x, 65, 21, 16), Color("53364c"))
		var fill := clampf(game.hero.hp * 10.0 / game.hero.max_hp - i, 0, 1)
		draw_rect(Rect2(x, 65, fill * 21, 16), Color("ff473b"))
		draw_rect(Rect2(x, 65, fill * 21, 4), Color("ffa376"))
	var stop: Dictionary = Route.STOPS[game.stage]
	_right("%d-%d  %s" % [stop.chapter, stop.number, stop.name], 1251, 50, 30)
	_right(Route.TITLES[stop.chapter - 1], 1251, 81, 20, GOLD)
	if quiet:
		_right("M  靜音中", 1251, 109, 17, MINT)
	_draw_team_energy()
	if game.attack_bonus > 0:
		_label("攻擊 +%d" % game.attack_bonus, Vector2(24, 139), 18, MINT)
	if stop.type == "boss" and not game.enemies.is_empty():
		var boss: Combat.Fighter = game.enemies[0]
		var angry := game.market.enraged if game.market != null else boss.hp * 2 < boss.max_hp
		if game.museum != null:
			angry = game.museum.enraged
		if game.executive != null:
			angry = game.executive.enraged
		if game.chapter_boss != null:
			angry = game.chapter_boss.tier > 1
		var phase_label := "  •  暴怒" if angry else ""
		if game.chapter_boss != null and game.chapter_boss.chapter == 8:
			phase_label = ["", "  •  強化", "  •  暴走"][game.chapter_boss.tier - 1]
		_center(stop.boss + phase_label, 46, 26, GOLD if angry else Color.WHITE)
		draw_rect(Rect2(420, 60, 440, 22), INK)
		draw_rect(Rect2(425, 65, 430.0 * boss.hp / boss.max_hp, 12), Color("ff5531") if angry else GOLD)
	if game.station != null:
		_draw_station_progress()
	if game.is_assisted():
		_label("援助中  減傷 15%", Vector2(131, 139), 18, MINT)
	if game.supply_attack_scale > 1.0 or game.supply_damage_scale < 1.0:
		var supplies := PackedStringArray()
		if game.supply_attack_scale > 1.0:
			supplies.append("攻擊 +20%")
		if game.supply_damage_scale < 1.0:
			supplies.append("減傷 20%")
		_label("補給  " + "  /  ".join(supplies), Vector2(24, 164), 18, MINT)
	if game.team_time >= 0.0:
		if paused:
			_overlay(stop)
		return
	if street_reward_time > 0.0:
		draw_rect(Rect2(505, 98, 270, 26), Color("10152be8"))
		_center(street_reward, 119, 19, MINT)
	if not game.started:
		_center("WASD / 方向鍵  移動     J  快拳 / 長按蓄力放開衝拳     K  踢擊     空白鍵  跳躍     P  暫停     M  靜音", 696, 22)
	elif game.station == null and game.state in ["clear", "rest"] and not shopping:
		_right("往%s  →" % Route.STOPS[Route.next_stage(game.stage)].name, 1250 + sin(elapsed * 6) * 9, 221, 29, GOLD)
	if game.state == "rest" and not shopping:
		var rest_hint := "靠近單車按 E 買小吃，或直接往右前進"
		if _near_river_bench():
			rest_hint = "E  看紀念圖　 →  繼續" if race_won else "E  看底片　 →  繼續"
		_center(rest_hint, 694, 22)
	if not shopping and not paused and game.boss_stun <= 0.0 and game.state not in ["won", "lost"] and visit_time < 4.0:
		var line: String = stop.line if game.stage != Route.FINAL_STAGE else "阿凱就在貨櫃裡，快讓吊櫃機停下！"
		var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		draw_rect(Rect2(620 - width / 2, 126, width + 40, 44), Color("10152bdf"))
		draw_rect(Rect2(620 - width / 2, 126, 5, 44), MINT)
		_center(line, 156, 22)
	if shopping and not paused:
		_draw_shop()
	if paused or game.state == "lost":
		_overlay(stop)
	elif game.state == "won":
		EndingView.fade_out_battle(self, ending_time)

func _draw_station_progress() -> void:
	var progress := game.station
	var total: int = progress.waves.size()
	var current := mini(progress.cleared + 1, total)
	var width := minf((total + 1) * 93.0 + 24.0, 544.0)
	var start_x := 640.0 - width * 0.5
	var padding := 18.0
	var step := (width - 2.0 * padding) / (total + 1)
	# Alternate narrow labels around the track so names keep their full size.
	var stagger_labels := step < 80.0
	var track_y := 64 if stagger_labels else 53
	draw_rect(Rect2(start_x, 19, width, 74), Color("10152be8"))
	_center("WAVE %d / %d" % [current, total], 38 if stagger_labels else 43, 22, GOLD)
	for i in range(total + 1):
		var exit := i == total
		var cleared := game.state == "clear" if exit else i < progress.cleared
		var active := not exit and progress.active and i == progress.cleared
		var color := MINT if cleared else (GOLD if active else Color("b3bfca"))
		var x := start_x + padding + step * i
		draw_rect(Rect2(roundf(x + 3.0), track_y, roundf(step - 6.0), 4),
			color if active or cleared else Color("546173"))
		var name: String = "出口" if exit else progress.waves[i].landmark
		var baseline := 80
		if stagger_labels:
			baseline = 57 if i % 2 == 0 else 87
		var name_width := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		_label(name, Vector2(roundf(x + (step - name_width) * 0.5), baseline), 16, color)
	if progress.flash > 0.0:
		var alpha := minf(0.8, progress.flash * 2.0)
		for i in range(9):
			var x := 448 + i * 47
			draw_rect(Rect2(x, 96 + int(i % 3) * 3, 10, 3), Color(MINT, alpha))
	if progress.active:
		var intro: String = progress.waves[progress.cleared].get("intro", "")
		if not intro.is_empty() and game.enemies.size() == 1:
			_center(intro, 215, 24, GOLD)
	if progress.rear_pending:
		draw_rect(Rect2(24, 181, 126, 40), Color("10152be8"))
		draw_rect(Rect2(24, 181, 5, 40), GOLD)
		_label("背後增援", Vector2(40, 209), 23, GOLD)
	if game.state == "clear":
		var x := 1020.0 + roundf(sin(elapsed * 9.0) * 8)
		var lit := Color.WHITE if int(elapsed * 6) % 2 == 0 else GOLD
		draw_rect(Rect2(x - 12, 175, 224, 89), Color("10152be8"))
		_label("GO  →", Vector2(x + 14, 224), 44, lit)
		_label(Route.STOPS[Route.next_stage(game.stage)].name, Vector2(x + 17, 251), 20, GOLD)


func _right(value: String, x: float, y: float, size: int, color := Color.WHITE) -> void:
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_label(value, Vector2(roundf(x - width), y), size, color)

func _overlay(stop: Dictionary) -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("090c23c8"))
	if paused:
		_center("中港直直挵", 203, 54, GOLD)
		_center("第 %d 章    %s     /     %s" % [stop.chapter, Route.TITLES[stop.chapter - 1], stop.name], 263, 28)
		draw_line(Vector2(220, 333), Vector2(1060, 333), Color("566179"), 6)
		draw_line(Vector2(220, 333), Vector2(220 + 120 * (stop.chapter - 1), 333), MINT, 6)
		for i in Route.TITLES.size():
			var x := 220 + 120 * i
			var active: bool = i + 1 == stop.chapter
			var color := GOLD if active else (MINT if i < stop.chapter else Color("8993a9"))
			draw_circle(Vector2(x, 333), 12 if active else 7, color)
			var name: String = Route.TITLES[i]
			var w := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
			_label(name, Vector2(x - w / 2, 383), 19, color)
		_draw_volume_menu()
		_center("P  繼續      M  %s      R  從車站重玩" % ("解除靜音" if quiet else "靜音"), 635, 22, MINT)
	else:
		_center("再來一場！", 346, 56, GOLD)
		var hint := "R  從車站開始"
		if game.can_retry_boss():
			_center("C  立即再戰     B  返回%s補給     R  從車站開始" % Route.STOPS[game.checkpoint_stage].name,
				408, 26)
			if game.can_accept_boss_assistance():
				_center("E  接受援助   /   滿血再戰、本場減傷 15%", 461, 23, MINT)
			return
		if game.station != null:
			var retry_label := "C  援助重試" if game.station.assisted else "C  重試本站"
			hint = retry_label + "     " + hint
		elif game.checkpoint_stage > 0:
			hint = "C  回%s重新補給     " % Route.STOPS[game.checkpoint_stage].name + hint
		_center(hint, 408, 26)
		if game.can_accept_street_assistance():
			_center("E  接受援助   /   滿血重試、本站減傷 15%", 461, 23, MINT)


func _draw_volume_menu() -> void:
	draw_rect(Rect2(382, 413, 516, 178), Color("10152bea"))
	_label("↑ ↓ 選擇     ← → 調整", Vector2(409, 444), 19, MINT)
	for i in VOLUME_LABELS.size():
		var y := 476 + i * 31
		var value: int = sound.get_volume(i)
		var selected := i == volume_channel
		var color := GOLD if selected else Color.WHITE
		if selected:
			_label("→", Vector2(409, y), 18, color)
		_label(VOLUME_LABELS[i], Vector2(443, y), 19, color)
		draw_rect(Rect2(565, y - 14, 232, 8), Color("546173"))
		draw_rect(Rect2(565, y - 14, value * 2.32, 8), color)
		_right("%d%%" % value, 872, y, 19, color)
