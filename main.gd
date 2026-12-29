extends Node2D

const RunSession = preload("res://run_session.gd")
const StartMenu = preload("res://start_menu.gd")
const PortView = preload("res://port_view.gd")
const DaduView = preload("res://dadu_view.gd")
const TunghaiView = preload("res://tunghai_view.gd")
const Combat = preload("res://combat.gd")
const ChaomaView = preload("res://chaoma_view.gd")
const Traffic = preload("res://chaoma_traffic.gd")
const Sound = preload("res://sound.gd")
const Station = preload("res://station.gd")
const DistrictView = preload("res://district_view.gd")
const DistrictTextures = preload("res://district_textures.gd")
const DistrictErrandView = preload("res://district_errand_view.gd")
const DistrictPropView = preload("res://district_prop_view.gd")
const DistrictGuardians = preload("res://district_guardians.gd")
const BossIntro = preload("res://boss_intro.gd")
const BossFinish = preload("res://boss_finish.gd")
const GhostView = preload("res://ghost_view.gd")
const GhostEnding = preload("res://ghost_ending.gd")
const SHIP_ROOMS := ["甲板", "鏡廊", "舞廳", "機房", "船長室", "台中城之怨"]
const EndingView = preload("res://ending_view.gd")
const StreetEnemiesView = preload("res://street_enemies_view.gd")
const StationView = preload("res://station_view.gd")
static var RIVER: Texture2D:
	get: return DistrictTextures.art("res://assets/river.png")
static var MARKET: Texture2D:
	get: return DistrictTextures.art("res://assets/market.png")
static var OLD_CITY_DISTRICTS: Texture2D:
	get: return DistrictTextures.art("res://assets/district0.png")
const Route = preload("res://route.gd")
const OBJECTS := preload("res://assets/props/objects.png")
const NOODLE_FRAMES := [Rect2(62, 71, 326, 317), Rect2(464, 71, 327, 317), Rect2(868, 71, 326, 317)]
static var VENDOR: Texture2D:
	get: return DistrictTextures.art("res://assets/vendor.png")
const SpecialChargeFx = preload("res://special_charge_fx.gd")
const UltimateFx = preload("res://ultimate_fx.gd")
const ThrowFx = preload("res://throw_fx.gd")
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
const DASH_TAP_WINDOW := 0.30
const DASH_BUFFER_TIME := 0.10
const RACE_KEYS := ["west", "east", "north", "south", "punch", "kick", "hop",
	"interact", "checkpoint", "return_to_shop", "race_drift", "race_reduced",
	"item1", "item2", "item3", "item4", "item5"]
const HeroView = preload("res://hero_view.gd")
const TeamFx = preload("res://team_fx.gd")
const BaseballView = preload("res://baseball_view.gd")
const HeroFeedback = preload("res://hero_feedback.gd")
const SHEET = HeroFeedback.SHEET
const ContinueView = preload("res://continue_view.gd")
const VOLUME_LABELS := ["主音量", "背景音樂", "戰鬥音效", "環境音效"]
const INK = Color("151831")
const GOLD = Color("ffda52")
const MINT = Color("68ffe0")
const KEYS = {
	"west": [KEY_A, KEY_LEFT], "east": [KEY_D, KEY_RIGHT],
	"north": [KEY_W, KEY_UP], "south": [KEY_S, KEY_DOWN],
	"punch": [KEY_J], "kick": [KEY_K], "hop": [KEY_SPACE],
	"grab": [KEY_L], "guard": [KEY_SHIFT], "special": [KEY_I],
	"interact": [KEY_E], "checkpoint": [KEY_C], "return_to_shop": [KEY_B],
	"item1": [KEY_1], "item2": [KEY_2], "item3": [KEY_3],
	"item4": [KEY_4], "item5": [KEY_5],
	"mute": [KEY_M], "save_retry": [KEY_F, KEY_F5],
	"retry": [KEY_R], "pause_game": [KEY_P], "back": [KEY_ESCAPE],
	"race_drift": [KEY_SHIFT], "race_reduced": [KEY_V],
}

var save_directory := "user://saves"
var chapters := preload("res://chapter_loader.gd").new()
var _after_load: Callable
var session: RunSession
var menu := StartMenu.new()
var shake_enabled := true
var scenery := Node2D.new()
var chief := Node2D.new()
var _focus := ColorRect.new()
var game := Combat.new()
var sound := Sound.new()
var station_view := StationView.new()
var _throw_fx := ThrowFx.new()
var _teammates: Array = []
var street_reward := ""
var street_reward_time := 0.0
var _basket_gain := 0
var _basket_gain_time := 0.0
var _basket_launch := -1.0
var _damage: Combat.HeroDamage
var _damage_age := 0.0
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
var defeat_time := 0.0
var _deck_started_at := 0.0
var _fallen: Combat.Fighter
var intro: BossIntro
var finish: BossFinish
var shopping := false
var receipt := ""
var elapsed := 0.0
var _midnight_start := 0.0
var _movie_start := 0.0
var camera_x := 0.0
var _wide_hold := 0.0
var impact := 0.0
var _impact_duration := 0.0
var hit_stop := 0.0
var _hit_kind := StrikeInk.Hit.HURT
var _dash_pass_hit := false
var _hit_facing := 1
var spark := Vector2.ZERO
var _air_kick_hit := false
var _strike_spark := Vector2.ZERO
var punch_lead := 0.0
var _ground_punch_hit := false
var _air_punch_hit: bool:
	get:
		return _hit_kind in [StrikeInk.Hit.AIR_JAB, StrikeInk.Hit.AIR_CROSS, StrikeInk.Hit.AIR_HOOK]
var _hook_hit: bool:
	get:
		return _hit_kind in [StrikeInk.Hit.HOOK, StrikeInk.Hit.AIR_HOOK]
# Negative during the attack wind-up, then 0..1 over the remaining impact.
var spark_progress: float:
	get:
		if impact <= 0.0:
			return 1.0
		var duration := _impact_duration
		if _hit_kind == StrikeInk.Hit.KICK:
			duration -= HeroView.KICK_CONTACT_TIME
		elif _ground_punch_hit or _air_punch_hit:
			duration -= HeroView.HOOK_CONTACT_TIME if _hook_hit else HeroView.STRAIGHT_CONTACT_TIME
		return 0.0 if is_equal_approx(impact, duration) else 1.0 - impact / duration
var boss_hit_direction := 0
var boss_hit_flash: bool:
	get:
		if _hook_hit:
			return spark_progress >= 0.0 and _impact_duration - impact < HeroView.HOOK_CONTACT_TIME + 0.08
		if _air_punch_hit:
			return impact > 0.0 and spark_progress >= 0.0 and _impact_duration - impact < HeroView.STRAIGHT_CONTACT_TIME + 0.08
		if _hit_kind == StrikeInk.Hit.KICK:
			return spark_progress >= 0.0 and impact > 0.0 and _impact_duration - impact < HeroView.KICK_CONTACT_TIME + 0.08
		return boss_hit_direction == 0 and impact > 0.08
var transition := 0.0
const COMBAT_ACTIONS := ["west", "east", "north", "south", "punch", "kick", "hop", "special", "grab", "guard"]
var wait_for_release := false
var _photo_exchange := -1.0
var buffered := {"punch": 0.0, "kick": 0.0, "hop": 0.0}
var _punch_hold := 0.0
var _charge_released := false
var _special_hold := -1.0
var _special_cue_tier := 1
var _special_rise := -1.0
var _power_flash_start := -1.0
var _special_move := Vector2.ZERO
var _charged_strike := false
var _dash_path := PackedVector2Array()
var _jump_trail := PackedVector2Array()
var _air_time := 0.0
var _jump_ticks: int:
	get:
		return roundi(_air_time * HeroView.PUNCH_FPS)
var _dash_facing := 0
var _full_charge_time := 0.0
var _touch := preload("res://touch_controls.gd").new()
var _attack_tap := ""
var _parcel_down := false
var _parcel_grab_tapped := false
var _guard_pressed := false
var _guard_held := false
var _throw_move := Vector2.ZERO
var _first_tap: InputEventKey
var _tap_released := false
var _tap_remaining := 0.0
var _dash_direction := 0
var _dash_buffer := 0.0
var _kick_blocked := false
var _hop_blocked := false
var _kick_landed := false
var _combo_taps: Array[String] = []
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
	_focus.size = Vector2(1280, 720)
	_focus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus.visible = false
	var focus_shader := ShaderMaterial.new()
	focus_shader.shader = preload("res://assets/finish_focus.gdshader")
	_focus.material = focus_shader
	add_child(_focus)
	for action: String in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for code: int in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			InputMap.action_add_event(action, event)
	session = RunSession.new(save_directory)
	add_child(_touch)
	_apply_preferences(session.settings)
	if menu.page == "title":
		sound.set_scene(1, "station")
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
	_touch.cancel_all()
	if menu.page == "egg":
		menu.egg.pause_on_focus_loss(self)
		return
	_clear_dash_input()
	if game.started and is_instance_valid(sound) and sound.is_node_ready():
		paused = true
		_reset_combat_input()
		sound.set_paused(true)
		if race != null:
			_clear_race_input()
			_race_audio.update(race, true)


# A canceled release must not cash in a charge or finish a double tap.
func cancel_touch(action: String) -> void:
	match action:
		"special":
			_special_hold = -1.0
		"punch":
			_punch_hold = 0.0
			_charge_released = false
			buffered.punch = 0.0
		"race_drift":
			if race != null:
				race.p.drift = 0.0
				race.p.charge = 0.0
		"west", "east":
			_clear_dash_input()
	if _attack_tap == action:
		_attack_tap = ""


func _reset_combat_input() -> void:
	_special_hold = -1.0
	_guard_held = false
	_guard_pressed = false
	_cancel_pending_attack()


func _cancel_pending_attack() -> void:
	_combo_taps.clear()
	_clear_dash_input()
	_attack_tap = ""
	_punch_hold = 0.0
	# Only K auto-repeats. Cancelling J must leave a fresh K available.
	_kick_blocked = Input.is_action_pressed("kick")
	for key: String in buffered:
		buffered[key] = 0.0


func _clear_dash_input() -> void:
	_first_tap = null
	_dash_direction = 0


func _track_dash(event: InputEventKey) -> void:
	# Changing lanes between horizontal presses is walking, even while charging.
	if event.get_meta("touch", "") == "slide" or event.is_action_pressed("north") or event.is_action_pressed("south"):
		_first_tap = null
		return
	# Aliases share a movement action, but a double tap must use the same key.
	var same_key := _first_tap != null and event.device == _first_tap.device \
		and event.physical_keycode == _first_tap.physical_keycode \
		and event.has_meta("touch") == _first_tap.has_meta("touch")
	if event.is_action_released("west") or event.is_action_released("east"):
		if same_key:
			_tap_released = true
		return
	if not event.is_action_pressed("west") and not event.is_action_pressed("east"):
		return
	if same_key:
		if _tap_released:
			# Cancel immediately so later taps during hit-stop survive.
			_combo_taps.clear()
			if _attack_tap in ["punch", "kick"] and game.remaining_ground_hits() > 0:
				_attack_tap = ""
			_dash_buffer = DASH_BUFFER_TIME
			_dash_direction = -1 if event.is_action_pressed("west") else 1
			_first_tap = null
		return
	_first_tap = event
	_tap_released = false
	_tap_remaining = DASH_TAP_WINDOW


func _prefetch_after_boss() -> void:
	if game.stage == Route.FINAL_STAGE:
		chapters.prefetch("ending")
	elif game.is_chapter_end():
		chapters.prefetch("chapter_%02d" % Route.STOPS[Route.next_stage(game.stage)].chapter)


func _set_scene_music(retry: bool = false) -> void:
	if game.ghost_room >= 0:
		sound.set_scene(8, "boss" if game.ghost_room >= 4 else "outlet", retry)
		return
	var stop: Dictionary = Route.STOPS[game.stage]
	if stop.type == "boss" and game.traffic == null:
		_prefetch_after_boss()
	var mode: String = stop.get("music", stop.type)
	sound.set_scene(stop.chapter, mode, retry)


func _input(event: InputEvent) -> void:
	if menu.page != "" or chapters.waiting != "":
		return
	for action: String in _race_held.duplicate():
		if event.is_action_released(action) and not Input.is_action_pressed(action):
			_race_held.erase(action)
	if race != null or not _race_held.is_empty():
		return
	if event.is_action_released("kick"):
		_kick_blocked = false
		return
	if event.is_action_released("hop"):
		_hop_blocked = false
		return
	if event.is_action_released("guard"):
		_guard_held = false
		return
	if game.team_time >= 0.0 or game.super_time >= 0.0:
		return
	if paused or wait_for_release or shopping or finish != null or game.state == "dialogue":
		return
	if intro != null and intro.time < BossIntro.FIGHT:
		return
	if game.ghost_enemy != null and game.ghost_enemy.in_intro():
		return
	if event.is_action_pressed("guard"):
		_guard_pressed = true
		_guard_held = true
		return
	if _attack_tap == "special":
		return
	if event is InputEventKey and game.state in ["fight", "clear"] and game.grabbed == null and not _guard_held:
		_track_dash(event)
	if event.is_action_pressed("special") and _special_hold < 0.0 and game.can_special():
		_special_hold = 0.0
		_special_cue_tier = 1
		_special_rise = -1.0
		return
	if event.is_action_released("special") and _special_hold >= 0.0:
		# The direction key can also be released before the next physics tick.
		_special_move = Input.get_vector("west", "east", "north", "south")
		_attack_tap = "special"
		return
	if event.is_action_pressed("grab"):
		# A later attack may replace the tap, but L still forces a drop for this tick.
		_parcel_grab_tapped = game.carrying_parcel
		if game.carrying_parcel and _attack_tap in ["punch", "kick"]:
			_parcel_down = false
			return
		_attack_tap = "grab"
		_throw_move = Input.get_vector("west", "east", "north", "south")
	if _attack_tap == "grab" and not game.carrying_parcel:
		return
	if _punch_hold >= CHARGE_TIME:
		# Keep the release through hit-stop and recovery, even if J is pressed again.
		if event.is_action_released("punch"):
			_charge_released = true
		if event.is_action_pressed("kick"):
			_kick_blocked = true
			return
		if event.is_action_pressed("punch"):
			return
	if event.is_action_pressed("punch") or event.is_action_pressed("kick"):
		_parcel_down = game.carrying_parcel and not _parcel_grab_tapped and Input.is_action_pressed("south")
		_attack_tap = "punch" if event.is_action_pressed("punch") else "kick"


func default_settings() -> Dictionary:
	return {"volumes": [100, 100, 100, 100], "quiet": false, "shake": true, "fullscreen": false}


func current_settings() -> Dictionary:
	var volumes := []
	for channel in VOLUME_LABELS.size():
		volumes.append(sound.get_volume(channel))
	return {"volumes": volumes, "quiet": quiet, "shake": shake_enabled,
		"fullscreen": DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN}


func _apply_preferences(data: Dictionary) -> void:
	var volumes: Array = data.get("volumes", default_settings().volumes)
	for channel in VOLUME_LABELS.size():
		sound.set_volume(channel, volumes[channel])
	quiet = data.get("quiet", false)
	sound.set_quiet(quiet)
	shake_enabled = data.get("shake", true)
	if data.has("fullscreen") and DisplayServer.get_name() != "headless":
		var fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		if data.fullscreen != fullscreen:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if data.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func apply_settings(data: Dictionary) -> void:
	_apply_preferences(data)
	session.save_settings(data)


func _reset_camera() -> void:
	camera_x = 0.0
	_wide_hold = 0.0
	transform = Transform2D.IDENTITY
	if game.station != null and game.station.segment_wave > 0:
		camera_x = Station.camera_target(game.hero.pos.x, game.station.world_right)
		if Station.has_segments(game.stage):
			station_view.update_station(game, roundf(camera_x), 0.0)


func _reset_street_view() -> void:
	_damage = null
	_basket_gain_time = 0.0
	_basket_launch = -1.0
	station_view.reset()
	DistrictTextures.begin_visit(game.stage)


func _reset_presentation() -> void:
	_movie_start = elapsed
	ending_time = 0.0
	defeat_time = 0.0
	_fallen = null
	_clear_intro()
	finish = null
	_teammates.clear()
	_reset_street_view()
	_throw_fx.impacts.clear()
	street_reward_time = 0.0
	shopping = false
	wait_for_release = true
	_reset_combat_input()
	_charged_strike = false
	_kick_landed = false
	paused = false
	sound.set_paused(false)
	_reset_camera()
	impact = 0
	hit_stop = 0.0
	punch_lead = 0.0
	_ground_punch_hit = false
	transition = 0
	visit_time = 0
	_photo_exchange = -1.0
	_dash_path.clear()
	_jump_trail.clear()
	_parcel_down = false
	_special_rise = -1.0
	_power_flash_start = -1.0
	receipt = ""
	sound.set_shop_open(false)


func reset_run() -> void:
	if race != null:
		_leave_race()
	race_won = false
	game.reset()
	run_time = 0.0
	failed_attempt_time = 0.0
	_attempt_started_at = 0.0
	_deck_started_at = 0.0
	_reset_presentation()


func show_title() -> void:
	reset_run()
	session.active = 0
	menu.page = "title"
	menu.cursor = 0
	sound.set_scene(1, "station", true)


func _wait_for_pack(pack: String, resume: Callable) -> bool:
	if chapters.require(pack):
		return false
	_after_load = resume
	_touch.cancel_all()
	_touch.set_process_input(false)
	_reset_combat_input()
	return true


func _stage_pack(stage: int) -> String:
	var chapter: int = Route.STOPS[stage].chapter
	if chapter == 1 and stage != 0:
		return "deferred"
	return "chapter_%02d" % chapter


func begin_slot(slot: int, resume: bool) -> bool:
	var pack := "chapter_01"
	if resume:
		var run: Dictionary = session.slots[slot - 1]
		if not session.can_resume(slot):
			return false
		pack = "ending" if run.checkpoint.won or run.chapter == 9 else _stage_pack(run.checkpoint.stage)
	if _wait_for_pack(pack, begin_slot.bind(slot, resume)):
		return true
	var opened := session.resume_run(self, slot) if resume else session.start(self, slot)
	if opened:
		_reset_camera()
		menu.page = ""
		if game.state == "won":
			sound.set_scene(8, "won")
		else:
			_set_scene_music()
	return opened


func _start_ending() -> void:
	session.finish_port_load()
	sound.set_scene(8, "won")


func _physics_process(dt: float) -> void:
	if chapters.waiting != "":
		if chapters.poll():
			# Key releases can go to the browser's retry button instead of the canvas.
			for action in COMBAT_ACTIONS:
				if Input.is_action_pressed(action):
					Input.action_release(action)
			_touch.set_process_input(true)
			wait_for_release = false
			var resume := _after_load
			_after_load = Callable()
			resume.call()
		return
	if menu.step(self, dt):
		_focus.visible = false
		if session.active == 0:
			transform = Transform2D.IDENTITY
			_wide_hold = 0.0
			elapsed += dt
		queue_redraw()
		scenery.queue_redraw()
		chief.queue_redraw()
		return
	var before := elapsed
	_play_frame(dt)
	if chapters.waiting != "":
		return
	if elapsed > before and game.station != null and Station.has_segments(game.stage):
		station_view.update_station(game, roundf(camera_x) - _shake(), dt)
	_update_street_zoom(dt)
	_focus.visible = finish != null and finish.kind == BossFinish.Kind.HUMAN and finish.time < BossFinish.LAND and not paused
	if _focus.visible:
		var t := finish.time
		var contact := (spark - Vector2(camera_x, 0)) / _focus.size
		var push := (0.12 + 0.11 * smoothstep(0.0, 0.12, t)) * (1.0 - smoothstep(0.18, BossFinish.LAND, t))
		_focus.material.set_shader_parameter("contact", contact.clamp(Vector2.ZERO, Vector2.ONE))
		_focus.material.set_shader_parameter("push", push if shake_enabled else 0.0)
		_focus.material.set_shader_parameter("monochrome", 1.0 - smoothstep(0.12, 0.23, t))
	if session.active != 0:
		session.observe(self)


func _play_frame(dt: float) -> void:
	if _first_tap != null:
		_tap_remaining -= dt
		if _tap_remaining < -1e-9:
			_first_tap = null
	# Focus changes can clear the key state without sending a release event.
	if not Input.is_action_pressed("kick"):
		_kick_blocked = false
	if not Input.is_action_pressed("hop"):
		_hop_blocked = false
	var attack_tap := _attack_tap
	_attack_tap = ""
	_parcel_grab_tapped = false
	var special_held := _special_hold
	if attack_tap == "special":
		_special_hold = -1.0
	elif _special_hold >= 0.0:
		if not Input.is_action_pressed("special") or not game.can_special():
			_special_hold = -1.0
		else:
			_special_hold += dt
			var tier := game.special_tier(_special_hold)
			if tier > _special_cue_tier:
				_special_cue_tier = tier
				_special_rise = _special_hold
				sound.cue("special_burst")
				sound.cue("punch_ready" if tier == 3 else "station_dodge")
	var controls := Combat.Controls.new()
	controls.guard_pressed = _guard_pressed
	_guard_pressed = false
	_guard_held = _guard_held and Input.is_action_pressed("guard")
	controls.guard_held = _guard_held or controls.guard_pressed
	queue_redraw()
	if Input.is_action_just_pressed("mute"):
		quiet = not quiet
		sound.set_quiet(quiet)
		session.save_settings(current_settings())
	for action: String in _race_held.duplicate():
		if not Input.is_action_pressed(action):
			_race_held.erase(action)
	if race != null:
		_step_race(dt)
		return
	scenery.queue_redraw()
	chief.queue_redraw()
	var boss_retry := game.can_retry_boss()
	var assisted_retry := (game.can_accept_street_assistance() or game.can_accept_boss_assistance()) \
		and Input.is_action_just_pressed("interact")
	var retry := assisted_retry or (Input.is_action_just_pressed("checkpoint") and game.can_retry())
	var return_to_shop := boss_retry and Input.is_action_just_pressed("return_to_shop")
	if retry or return_to_shop:
		if return_to_shop:
			if game.ghost_room >= 0:
				run_time = _deck_started_at
				_attempt_started_at = run_time
			game.retry_checkpoint()
		elif retry and boss_retry:
			game.retry_boss(assisted_retry)
		elif retry:
			game.retry_checkpoint(assisted_retry)
		_reset_presentation()
		_set_scene_music(true)
		if not return_to_shop:
			sound.cue("continue")
		return
	var pause_requested := Input.is_action_just_pressed("pause_game")
	if not shopping or paused:
		pause_requested = pause_requested or Input.is_action_just_pressed("back")
	if pause_requested and (paused or finish != null or game.state in ["fight", "clear", "rest", "dialogue"]):
		paused = not paused
		_reset_combat_input()
		sound.set_paused(paused)
		return
	if paused:
		_adjust_volume()
		return
	if game.ghost_enemy != null and game.ghost_enemy.in_intro():
		transition = maxf(0, transition - dt)
		if Input.is_action_just_pressed("interact"):
			game.ghost_enemy.skip_intro()
			transition = 0.0
		else:
			game.step(dt, Vector2.ZERO, false, false, false)
		return
	if game.state == "dialogue":
		run_time += dt
		_step_ghost_dialogue(dt)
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
			_frame_boss_portrait()
			return
		# The stamp fades over live play. Accept the very first punch on the cue.
		if intro.time >= BossIntro.DURATION:
			_clear_intro()
	if finish != null:
		# Let the last strike recover, without spending run time or crossing the exit.
		var before := finish.time
		finish.time += dt
		hit_stop = 0.0
		impact = maxf(0, impact - dt)
		if finish.time > BossFinish.HOLD:
			game._step_hero(dt, Vector2.ZERO, false, false, false)
		elif _ground_punch_hit or _air_punch_hit or _hit_kind in [StrikeInk.Hit.CHARGED, StrikeInk.Hit.KICK]:
			punch_lead += dt
		finish.play_cues(sound, before)
		if finish.time >= BossFinish.DURATION:
			finish = null
		return
	if wait_for_release:
		if _combat_key_held():
			return
		wait_for_release = false
	if not _race_held.is_empty():
		return
	if game.state == "clear" and Input.is_action_just_pressed("interact") and game.review_clue():
		if game.stage == 4:
			_movie_start = elapsed
		sound.cue("hour_chime")
	if not shopping and _near_river_bench() and Input.is_action_just_pressed("interact"):
		_enter_race()
		return
	if game.state == "won":
		ending_time += dt
		if game.ghost_room < 0 and game.can_board():
			var time := ending_time - EndingView.DAWN
			if time >= GhostEnding.FLASH and not game.has_fourth_flash and game.record_flash():
				sound.cue("hour_chime")
			if time >= GhostEnding.DURATION and game.board_ship():
				_deck_started_at = run_time
				_attempt_started_at = run_time
				ending_time = 0.0
				visit_time = 0.0
				transition = 0.34
				camera_x = 0.0
				_reset_combat_input()
				_set_scene_music()
				sound.cue("station_whoosh")
				return
	elif game.started and game.state != "lost":
		run_time += dt
	if shopping:
		_shop_input()
		return
	elapsed += dt
	if game.state == "lost":
		defeat_time += dt
	if _damage != null:
		_damage_age += dt
		if _damage_age >= HeroFeedback.DURATION:
			_damage = null
	station_view.tick(dt)
	_throw_fx.tick(dt)
	street_reward_time = maxf(0.0, street_reward_time - dt)
	_basket_gain_time = maxf(0.0, _basket_gain_time - dt)
	if game.started:
		visit_time += dt
	transition = maxf(0, transition - dt)
	impact = maxf(0, impact - dt)
	var move := Input.get_vector("west", "east", "north", "south")
	if _near_stall() and Input.is_action_just_pressed("interact"):
		shopping = true
		receipt = _stop_line()
		sound.set_shop_open(true)
		sound.cue("rest")
		return
	# Cleared street space remains traversable during the final hit effect.
	var frozen := hit_stop >= dt * 0.5 and (game.station == null or game.station.active)
	hit_stop = maxf(0.0, hit_stop - dt)
	# A queued tap survives hit-stop. Ground attack intervals already include it.
	for key: String in buffered:
		if not frozen or key == "hop":
			buffered[key] = maxf(0, buffered[key] - dt)
	var grappling := game.grabbed != null
	if grappling and attack_tap == "grab":
		move = _throw_move
	var counter := game.counter_time > 0.0 or game.dodge_counter_time > 0.0
	# Combat ticks the pose before checking the strike window. Keep earlier taps in the normal buffer.
	var dash_left := game.hero._pose_time - dt
	var dash_tap := game.hero.pose == "dodge" and attack_tap in ["punch", "kick"] \
		and dash_left > 1e-9 and dash_left <= Combat.DODGE_TIME - Combat.PERFECT_DODGE_TIME + 1e-9
	controls.parcel_down = game.carrying_parcel and _parcel_down and attack_tap in ["punch", "kick"]
	var follow_up := grappling or dash_tap or (counter and attack_tap != "") or controls.parcel_down
	if attack_tap != "special" and (follow_up or attack_tap == "grab" or controls.guard_held):
		controls.grab_pressed = attack_tap == "grab"
		controls.grab_down = controls.grab_pressed and _throw_move.y > 0.0
		controls.punch_pressed = follow_up and attack_tap == "punch"
		controls.kick_pressed = follow_up and attack_tap == "kick"
		_cancel_pending_attack()
		if frozen and (follow_up or controls.grab_pressed):
			_attack_tap = attack_tap
		attack_tap = ""
	var power_started := false
	if attack_tap == "special":
		attack_tap = ""
		var aim := int(signf(_special_move.x)) if _special_move.x != 0.0 else game.hero.facing
		if game.use_special(special_held, _special_move, aim):
			# The FIGHT stamp can still be fading after input opens. Show the HUD now.
			if intro != null:
				_clear_intro()
			if game.team_time < 0.0 and game.super_time < 0.0:
				# Power takes effect even during hit-stop, without interrupting the current pose.
				power_started = true
				_power_flash_start = elapsed
				_cancel_pending_attack()
				sound.cue("power_up")
			else:
				_reset_combat_input()
				_kick_landed = false
				_charged_strike = false
				impact = 0.0
				hit_stop = 0.0
				frozen = false
				sound.cue("team_call" if game.team_time >= 0.0 else "executive_ultimate")
	if attack_tap != "":
		_punch_hold = 0.0
		var remaining := game.remaining_ground_hits()
		if remaining > 0:
			if _combo_taps.size() < remaining:
				_combo_taps.append(attack_tap)
			elif remaining == 1:
				_combo_taps[0] = attack_tap
		else:
			buffered.punch = ATTACK_BUFFER_TIME if attack_tap == "punch" else 0.0
			buffered.kick = ATTACK_BUFFER_TIME if attack_tap == "kick" else 0.0
	if power_started or game.team_time >= 0.0 or game.super_time >= 0.0:
		# Held keys must be released before auto-repeat resumes.
		_kick_blocked = Input.is_action_pressed("kick")
		_hop_blocked = Input.is_action_pressed("hop")
	elif Input.is_action_just_pressed("hop"):
		buffered.hop = 0.28
	if frozen:
		_guard_pressed = controls.guard_pressed
		# Count only ticks that actually froze recovery. Clearing a wave skips hit-stop.
		if _ground_punch_hit or _air_punch_hit or _hit_kind in [StrikeInk.Hit.CHARGED, StrikeInk.Hit.KICK]:
			punch_lead += dt
		if _ground_punch_hit or (_kick_landed and game.hero.height == 0.0):
			game.tick_ground_attack_interval(dt)
		if game.station != null:
			game.station.tick(dt, game.hero.pos.x, game.hero.pos.x)
		return
	var first_step := not game.started
	var previous := game.state
	var room := game.ghost_room
	var warned := room >= 0 and not game.ghost_enemy.hint.is_empty()
	var stage := game.stage
	var hp := game.hero.hp
	var cash := game.cash
	var previous_x := game.hero.pos.x
	var height := game.hero.height
	var targets := game.enemies.duplicate()
	var health: Array[int] = []
	var contacts: Array[Vector2] = []
	for enemy: Combat.Fighter in targets:
		health.append(enemy.hp)
		contacts.append(enemy.pos - Vector2(0, 92 + enemy.height))
	if _punch_hold < CHARGE_TIME:
		_charge_released = false
	var holding := Input.is_action_pressed("punch") and not _charge_released
	_full_charge_time = _full_charge_time + dt if _punch_hold >= CHARGE_TIME else 0.0
	var charged := not holding and _punch_hold >= CHARGE_TIME
	# A missed hook can still be recovering when the charge becomes ready.
	# Keep a full release until the dash starts or the attack is cancelled.
	if not holding and not charged:
		_punch_hold = 0.0
	elif _punch_hold > 0.0 and _punch_hold < CHARGE_TIME:
		_punch_hold = minf(CHARGE_TIME, _punch_hold + dt)
		if _punch_hold >= CHARGE_TIME:
			sound.cue("punch_ready")
	# A held J can outlast the tap buffer while a missed strike recovers.
	if attack_tap == "punch" and holding and buffered.punch > 0.0 and game.hero._recovery > 0.0 \
			and game.hero.pose in ["walk", "idle", "punch", "kick", "jump"] and not game.dashing:
		_punch_hold = dt
	var next_tap := "" if _combo_taps.is_empty() else _combo_taps[0]
	var punch := charged or next_tap == "punch" or float(buffered.punch) > 0
	var repeat_held := Input.is_action_pressed("kick") and not _kick_blocked
	var kick := not punch and (repeat_held or next_tap == "kick" or float(buffered.kick) > 0)
	var jump := not _hop_blocked and (Input.is_action_pressed("hop") or float(buffered.hop) > 0)
	if _dash_direction != 0:
		if punch or kick or game.hero.height > 0.0 or game.dashing or move.x * _dash_direction < 0.0:
			_dash_direction = 0
		else:
			controls.dash_direction = _dash_direction
			_dash_buffer -= dt
			if _dash_buffer < -1e-9:
				_dash_direction = 0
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
	var was_midnight := game.station != null and game.station.midnight
	var bags_before := game.luggage_count()
	var station_clears := game.station.cleared if game.station != null else 0
	var rear_notice := game.station.rear_notice if game.station != null else 0.0
	var station_poses: Array[String] = []
	var guardian_frame := -1
	var guardian_facing := 0
	var guardian_height := 0.0
	if game.station != null:
		for enemy: Combat.Fighter in targets:
			station_poses.append(enemy.pose)
			if enemy.porter or enemy.guardian:
				# Save the last visible cel before combat replaces the pose and facing.
				guardian_frame = StationView.guardian_frame(enemy, elapsed - dt)
				guardian_facing = enemy.facing
				guardian_height = enemy.height
	if charged:
		_dash_path.clear()
		_dash_path.append(game.hero.pos - Vector2(0, height))
	var team_before := game.team_time
	var super_before := game.super_time
	var awaiting_hit := super_before >= 0.0 and game.super_hits.is_empty()
	var was_dashing := game.dashing
	# A held K repeats the basic kick. Only a fresh tap can branch into a knee or spin.
	var repeat_kick := kick and next_tap != "kick" and float(buffered.kick) <= 0.0
	var broken_before := game.boss_broken
	var dodge_window := game.dodge_counter_time
	var guard_flash := game.guard_flash
	var dodging := game.hero.pose == "dodge"
	var crossing := game.traffic != null
	var warning := game.traffic.warning if crossing else 0.0
	var walk_phase := game.hero.walk_phase
	# Breaking at the end of a push clears the cart flag before reporting the impact.
	var was_cart := game.cargo_is_cart
	var was_carrying := game.carrying_parcel
	game.step(dt, move, punch, kick, jump, camera_x, charged, holding and _punch_hold > 0.0, repeat_kick, controls)
	if stage == 0 and game.stage == 0 and game.started and (first_step or move != Vector2.ZERO or punch or kick or jump):
		chapters.prefetch("deferred")
	# A pickup can restore more HP than the hit removed in this same step.
	var damage := game.hero_damage
	if game.hero.pose in ["dodge", "hurt", "knocked_down"] or damage != null or stage != game.stage:
		_dash_direction = 0
	var crossed := crossing and game.traffic == null
	if crossed:
		_prefetch_after_boss()
	if room != game.ghost_room:
		_fallen = null
		_set_scene_music()
		sound.cue("station_whoosh")
	elif room >= 0:
		if previous == "fight" and game.state in ["clear", "won"]:
			_fallen = targets[0]
			_reset_combat_input()
			if game.state == "clear":
				sound.cue("station_won")
		elif not warned and not game.ghost_enemy.hint.is_empty():
			sound.cue("station_warn")
	if game.traffic != null and game.traffic.passed < game.traffic.cars.size():
		if game.traffic.warning > warning:
			sound.cue("station_warn")
		elif warning > 0.0 and game.traffic.warning == 0.0:
			sound.cue("station_whoosh")
	if game.carrying_parcel and not was_carrying:
		sound.cue("station_dodge")
	elif was_carrying and game.hero.pose == "throw":
		sound.cue("station_whoosh")
	if game.cargo_pushed:
		_kick_landed = false
		sound.cue("station_whoosh")
	var station_foley := stage == game.stage and Station.has_segments(stage) and game.station != null
	var collision_directions := {}
	for event in game.throw_impacts:
		_throw_fx.add(event, stage == 4)
		if event.target != null:
			collision_directions[event.target] = event.direction
		if event.has("fixture"):
			continue  # Each thrown fixture has its own material sound.
		if event.get("shield", false):
			sound.cue("executive_briefcase")
		elif station_foley and event.get("parcel", false):
			sound.cue("station_parcel")
		elif station_foley and (event.has("cart_hit") or (event.cargo and was_cart)):
			sound.cue("station_cart")
		elif station_foley and event.cargo:
			sound.cue("station_crate")
		else:
			sound.cue("team_impact" if event.cargo else "museum_impact")
	if not broken_before and game.boss_broken:
		sound.cue("station_dodge")
	if game.dodge_counter_time > dodge_window:
		# An attack queued before contact must not start recovery over the counter prompt.
		buffered.punch = 0.0
		buffered.kick = 0.0
		_kick_blocked = Input.is_action_pressed("kick")
		sound.cue("perfect_dodge")
	if game.guard_flash > guard_flash and damage == null:
		sound.cue("station_dodge" if game.perfect_guard else "museum_impact")
	if not dodging and game.hero.pose == "dodge":
		sound.cue("station_whoosh")
	if game.hero.dash_jump_direction != 0 and game.hero.pose == "jump" and _punch_hold == 0.0:
		_jump_trail.append(game.hero.pos - Vector2(0, game.hero.height))
		if _jump_trail.size() > 7:
			_jump_trail.remove_at(0)
	else:
		_jump_trail.clear()
	# Advance the takeoff drawings only on live movement ticks.
	_air_time = (dt if height == 0.0 else _air_time + dt) if game.hero.height > 0.0 else 0.0
	if impact > 0.0 and impact + dt > 8.0 / 60.0 + 0.00001:
		if _hit_kind == StrikeInk.Hit.KICK:
			_pin_kick_spark()
		elif _air_punch_hit:
			_strike_spark = HeroView.air_punch_contact(game.hero)
	if charged and (game.dashing or game.attack_count != attack_count):
		_dash_facing = game.hero.facing
		_kick_landed = false
		sound.cue("station_whoosh")
		_punch_hold = 0.0
	# Stop extending the trail once the dash ends, even if the player walks during recovery.
	var dash_step := game.dashing or ((was_dashing or charged) and game.attack_count != attack_count)
	if dash_step:
		_dash_path.append(game.hero.pos - Vector2(0, game.hero.height))
	if team_before >= 0.0:
		if team_before < BaseballView.PITCH_TIME and game.team_time >= BaseballView.PITCH_TIME:
			sound.cue("team_pitch")
		if team_before < Combat.TEAM_IMPACT and game.team_time >= Combat.TEAM_IMPACT:
			sound.cue("team_impact")
			spark = targets[0].pos - Vector2(0, 92)
	if awaiting_hit and not game.super_hits.is_empty():
		spark = game.super_hits[0] - Vector2(0, 90)
		if game.station == null:
			sound.cue("boss_hit")
		sound.cue("boss_land")
		sound.cue("museum_impact")
	if (stage != game.stage or crossed or room != game.ghost_room) and game.state == "fight":
		_attempt_started_at = run_time
	if previous == "fight" and game.state == "lost":
		_clear_intro()
		_basket_gain_time = 0.0
		failed_attempt_time += run_time - _attempt_started_at
		run_time = _attempt_started_at
	if game.station != null:
		if game.station.midnight and not was_midnight:
			_midnight_start = elapsed
			sound.cue("midnight")
		if station_foley:
			if game.basket_heal > 0:
				_basket_gain = game.basket_heal
				_basket_gain_time = 0.8
				if "station_dodge" not in game.prop_cues:
					sound.cue("station_dodge")
			if Station.is_district(stage):
				for cue in game.prop_cues:
					sound.cue(cue)
				if game.street_events.rewarded and game.basket_heal == 0:
					sound.cue("station_dodge")
			if game.street_events.call_number:
				sound.cue("order_ready")
			if game.street_events.bell:
				sound.cue("hour_chime")
			if game.hero.pose == "walk" and game.hero.height == 0.0 and game.hero.hp > 0:
				# The run atlas has one contact per half cycle. Only actual ground travel advances it.
				if (walk_phase < PI) != (game.hero.walk_phase < PI):
					var surface := _station_surface(game.hero.pos.x)
					sound.cue("station_" + surface + ("_2" if game.hero.walk_phase < PI else "_1"))
			for arrival: Combat.Fighter in game.enemies:
				if arrival not in targets:
					sound.cue("station_enter_left" if arrival.pos.x < game.hero.pos.x else "station_enter_right")
		if rear_notice == 0.0 and game.station.rear_notice > 0.0:
			sound.cue("street_rear")
		var elite_defeated := false
		for i in station_poses.size():
			var enemy: Combat.Fighter = targets[i]
			if enemy.elite and enemy.pose == "defeated":
				elite_defeated = true
				if enemy.old_city == "general":
					sound.cue("hour_chime")
			if station_poses[i] != "warn" and enemy.pose == "warn" and enemy.old_city == "general" and not enemy.guardian:
				sound.cue("hour_chime")
			elif station_poses[i] != "warn" and enemy.pose == "warn" and (
					enemy.guardian or enemy.mirror_active or StationView.OldCityView.MALL.has(enemy.old_city) or enemy.old_city == "ghost_driver"
					or (stage == 0 and enemy.kind == Station.CART_KIND) or enemy.kind >= Station.LOADER_KIND):
				sound.cue("station_warn")
			if station_poses[i] == "warn" and enemy.pose in ["punch", "charge", "pulse", "canopy", "throw", "quake", "broadcast"]:
				if enemy.kind == Station.KIOSK_KIND and enemy.street_move == "paper":
					station_view.print_slip(enemy.pos, enemy.facing)
				if enemy.district >= 0:
					sound.cue_district_move(enemy.street_move, enemy.chain)
				else:
					sound.cue("street_pulse" if enemy.pose in ["pulse", "broadcast"] else "station_whoosh")
				if enemy.pose in ["pulse", "canopy"] and enemy._charge_dodged:
					station_view.evade(game.hero.pos - Vector2(0, game.hero.height), game.hero.facing)
					sound.cue("station_dodge")
			if station_poses[i] == "charge" and enemy.pose in ["idle", "retreat"] and enemy._charge_dodged and not enemy._charge_hit:
				station_view.evade(game.hero.pos - Vector2(0, game.hero.height), game.hero.facing)
				sound.cue("station_dodge")
		if game.station.cleared > station_clears:
			if game.stage == 4 and game.state == "clear":
				_movie_start = elapsed
			var milestone := "本站通關" if game.state == "clear" else "波次清場"
			street_reward = "%s  +$%d" % [milestone, game.cash - cash]
			var other_heal := game.hero.hp - hp - game.basket_heal
			if other_heal > 0:
				street_reward += "  +%d HP" % other_heal
			street_reward_time = 2.0
			if game.state != "clear":
				sound.cue("clear")
		elif stage == 0 and game.luggage_count() > bags_before:
			street_reward = "找回行李  %d / 3" % game.luggage_count()
			if game.luggage_count() == Combat.LUGGAGE.size():
				street_reward = "舊車站明信片  +$%d" % Combat.LUGGAGE_BONUS
			street_reward_time = 2.0
		elif elite_defeated:
			street_reward = "ELITE  +$%d" % Combat.ELITE_CASH
			street_reward_time = 2.0
	if room < 0 and previous == "fight" and game.state in ["clear", "won"] and Route.STOPS[stage].type == "boss":
		finish = BossFinish.new(stage, targets[0], game.hero.facing, game.cash - cash, game.hero.hp - hp)
		for key: String in buffered:
			buffered[key] = 0.0
		if game.state == "clear":
			sound.boss_victory()
	if game.attack_count != attack_count or game.hero.pose not in ["punch", "kick"] or stage != game.stage:
		punch_lead = 0.0
		# On a wave clear the pose can end before the last fragments fade.
		if impact <= 0.0 or stage != game.stage:
			_ground_punch_hit = false
	if game.attack_count != attack_count:
		_charged_strike = charged or was_dashing
		var can_charge := not follow_up or (dash_tap and not counter)
		_punch_hold = maxf(dt, _punch_hold) if holding and not kick and can_charge and not _charged_strike else 0.0
		if not _combo_taps.is_empty():
			_combo_taps.pop_front()
		_kick_landed = game.kick_connected
		buffered.punch = 0.0
		buffered.kick = 0.0
	elif height == 0.0 and game.hero.height > 0.0 and holding \
			and not _combo_taps.is_empty() and _combo_taps.back() == "punch":
		# Takeoff discards the ground combo, but a held J can still start charging.
		_punch_hold = dt
	if game.remaining_ground_hits() == 0 or damage != null or stage != game.stage or game.state != "fight":
		_combo_taps.clear()
	if damage != null or stage != game.stage or game.state not in ["fight", "clear"]:
		_punch_hold = 0.0
	if _special_hold >= 0.0 and (stage != game.stage or not game.can_special()):
		_special_hold = -1.0
	if game.hero.pose != "punch":
		_charged_strike = false
	if height == 0 and game.hero.height > 0 and super_before < 0.0:
		buffered.hop = 0.0
		sound.cue("jump")
	# Changing to the ending score stops existing cues. Start the final hit afterwards.
	if previous != game.state and game.state == "won":
		if _wait_for_pack("ending", _start_ending):
			session.observe(self, true)
			return
		_start_ending()
	var hit_shown := false
	var contact_delay := 0.0
	# The last movement tick can sweep one foe and land the finishing punch on another.
	var pass_hit := dash_step and game.charge_finisher == null
	for i in targets.size():
		if targets[i].hp < health[i] and (game.charge_finisher == null or targets[i] == game.charge_finisher):
			if not collision_directions.has(targets[i]) and not hit_shown and team_before < 0.0 and super_before < 0.0:
				if grappling and controls.grab_pressed:
					# A throw has no fist or boot contact to anchor fragments to.
					impact = 0.0
					hit_stop = 0.075
					sound.cue("boss_land")
				else:
					_hit(targets[i], "kick" if _kick_landed else "punch", dt, contacts[i], pass_hit)
					if _hit_kind == StrikeInk.Hit.KICK:
						contact_delay = HeroView.KICK_CONTACT_TIME
					elif _hook_hit:
						contact_delay = HeroView.HOOK_CONTACT_TIME
					elif _air_punch_hit or _ground_punch_hit:
						contact_delay = HeroView.STRAIGHT_CONTACT_TIME
				hit_shown = true
		# A lethal hit can leave the king splitting at zero HP until both minis appear.
		if room < 0 and targets[i].pose == "defeated" and (targets[i].hp < health[i] or targets[i].kind == Station.JELLY_KIND):
			var away: int = collision_directions.get(targets[i], game.hero.facing)
			if team_before >= 0.0 or super_before >= 0.0:
				var origin := game.super_origin if super_before >= 0.0 else game.team_origin
				away = 1 if targets[i].pos.x >= origin.x else -1
			else:
				sound.cue("station_defeat")
			var delay := 0.0 if collision_directions.has(targets[i]) else contact_delay
			if targets[i] == game.basket_dropper:
				# Hit stop advances the strike animation while the pickup clock is frozen.
				_basket_launch = elapsed + delay
			var feet: Vector2 = targets[i].pos
			var before_contact := -1
			var facing: int = targets[i].facing
			if delay > 0.0 and (targets[i].guardian or targets[i].porter) and guardian_frame != -1:
				before_contact = guardian_frame
				facing = guardian_facing
				# Combat already applied knockback. The guardian slides from contact in the fall animation.
				feet.x = contacts[i].x
			station_view.defeat(feet, targets[i].kind, away, targets[i]._style, targets[i].elite,
					stage, game._street_roll, targets[i].old_city, targets[i].porter,
					delay, targets[i].guardian, facing, before_contact, guardian_height)
	if room < 0 and game.street_events != null:
		if game.street_events.puppet_hit:
			if not hit_shown and team_before < 0.0 and super_before < 0.0:
				var puppet_pos := game.street_events.puppet if game.street_events.puppet != Vector2.ZERO else game.street_events.puppet_stop_pos
				_hit(null, "kick" if game.hero.pose == "kick" else "punch", dt, puppet_pos - Vector2(0, 72))
				hit_shown = true
			hit_stop = maxf(hit_stop, 0.04)
		if game.street_events.puppet_stop_pos != Vector2.ZERO:
			station_view.puppet_exit(game.street_events.puppet_stop_pos, game.street_events.puppet_broken)
			if game.street_events.puppet_broken:
				sound.cue("station_defeat")
	if stage != game.stage and _stage_pack(stage) != _stage_pack(game.stage):
		# Commit the new entrance even if the browser reloads during the download.
		session.observe(self)
		if not _wait_for_pack(_stage_pack(game.stage), _set_scene_music):
			_set_scene_music()
	elif first_step and game.started or stage != game.stage:
		_set_scene_music()
	# Switching to the defeat score stops active players, including the final hit.
	if previous != game.state and game.state == "lost":
		sound.set_scene(Route.STOPS[game.stage].chapter, game.state)
	if damage != null:
		_damage = damage
		_damage_age = 0.0
		_kick_landed = false
		if damage.blocked:
			sound.cue("guard_chip")
		else:
			_hit(game.hero, "hurt", dt, damage.contact)
	if game.state == "dialogue":
		_photo_exchange = -1.0
		_reset_combat_input()
		impact = 0.0
		hit_stop = 0.0
		_teammates.clear()
		return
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
	if stage != game.stage or crossed or room != game.ghost_room:
		_kick_landed = false
		_reset_combat_input()
		_reset_street_view()
		_throw_fx.impacts.clear()
		visit_time = 0
		transition = 0.34
		camera_x = 0
		if game.ghost_room < 0 and Route.STOPS[game.stage].type == "boss" and game.traffic == null:
			transition = 0.0
			intro = BossIntro.new(game.stage)
			_frame_boss_portrait()
			sound.cue("station_whoosh")
	if game.team_time >= 0.0:
		BaseballView.update_actors(_teammates, game, camera_x)
		return
	_teammates.clear()
	const PAN_SPEED := 620.0
	var pan_step := PAN_SPEED * dt
	var street_follow := game.station != null and Station.has_segments(game.stage) and game.state != "clear"
	if game.super_time >= 0.0:
		if not street_follow or game.station.arena_locked:
			return
		# Finish framing the landing on impact, then recover during the follow-through.
		if super_before < game.super_impact_time():
			var landing := clampf(game.super_origin.x + game.hero.facing * Combat.ULTIMATE_TRAVEL,
				game.station.hero_left(), game.station.enemy_right)
			# Hold the shot only while there is time to finish following before control returns.
			var budget := PAN_SPEED * maxf(0.0, game.super_duration() - game.super_time)
			var view := move_toward(_street_camera_target(landing), camera_x, budget)
			var safe_view := game.station.keep_hero_visible(view, landing)
			# Combat._step_super travels after 30% windup and may hit a street edge early.
			var fraction := absf(landing - game.super_origin.x) / Combat.ULTIMATE_TRAVEL
			var arrival := game.super_impact_time() * lerpf(0.3, 1.0, fraction)
			var remaining := maxf(dt, arrival - super_before)
			if remaining > 0.0:
				pan_step = maxf(pan_step, absf(safe_view - camera_x) * dt / remaining)
			camera_x = game.station.keep_hero_visible(move_toward(camera_x, safe_view, pan_step), game.hero.pos.x)
			return
	if game.station != null and game.station.arena_locked:
		var lock_pan := move_toward(camera_x, game.station.arena_left, pan_step)
		camera_x = game.station.keep_hero_visible(lock_pan, game.hero.pos.x)
		return
	var target_x: float
	if street_follow:
		target_x = _street_camera_target(game.hero.pos.x)
	elif game.station != null:
		target_x = Station.camera_target(game.hero.pos.x, game.station.world_right)
	else:
		target_x = clampf((game.hero.pos.x - 490) * 0.1, 0, 72)
	if game.station != null:
		target_x = game.station.reserve_rear_space(target_x, game.hero.pos.x)
	var follow := target_x if street_follow else lerpf(camera_x, target_x, 1.0 - exp(-10.0 * dt))
	# The player can clear a wave from either edge. Ease back without a one-frame jump.
	if game.station == null:
		camera_x = follow
		return
	if game.state == "clear" and game.hero.pos.x > previous_x:
		# Let a held direction carry the hero toward the exit even during attack recovery.
		pan_step = maxf(0.0, game.hero.pos.x - previous_x - 66.0 * dt)
	var pan := move_toward(camera_x, follow, pan_step)
	camera_x = game.station.keep_hero_visible(pan, game.hero.pos.x)


# Screen x 435–495 absorbs short turns while keeping the usual street framing
# and enough time to pan for a full leftward ultimate.
func _street_camera_target(hero_x: float) -> float:
	var forward_x := Station.camera_target(hero_x - 5.0, game.station.world_right)
	var backtrack_x := Station.camera_target(hero_x + 55.0, game.station.world_right)
	return clampf(camera_x, forward_x, backtrack_x)


# Follow the landmarks in world space, including when retracing a cleared wave.
func _station_surface(x: float) -> String:
	var waves := game.station.waves
	var surface: String = waves[0].get("surface", "tile")
	for wave: Dictionary in waves:
		if x < wave.at:
			break
		surface = wave.get("surface", surface)
	return surface


func _update_street_zoom(dt: float) -> void:
	if game.station == null or game.stage == Route.BRIDGE_STAGE or race != null:
		transform = Transform2D.IDENTITY
		_wide_hold = 0.0
		return
	if paused:
		return
	var left := false
	var right := false
	var count := 0
	var intro_x := -1.0
	for enemy in game.enemies:
		if enemy.hp <= 0:
			continue
		count += 1
		if (enemy.porter or enemy.guardian) and enemy.pose == "entry":
			intro_x = enemy.pos.x - camera_x
		left = left or enemy.pos.x < game.hero.pos.x - 32.0
		right = right or enemy.pos.x > game.hero.pos.x + 32.0
	if count >= 5 or (left and right):
		_wide_hold = 0.45
	else:
		_wide_hold = maxf(0.0, _wide_hold - dt)
	# The widest frame uses the full 1280 x 720 artwork, with no exposed edges.
	var target := 1.0 if _wide_hold > 0.0 else 1.03
	if intro_x >= 0.0:
		target = 1.08
	var zoom := move_toward(scale.x, target, 0.075 * dt)
	scale = Vector2.ONE * zoom
	# Ease the crop toward the entering guardian without moving the arena bounds.
	var crop := Vector2(640, 360) * (1.0 - zoom)
	if intro_x >= 0.0:
		crop.x = clampf(intro_x, 480.0, 800.0) * (1.0 - zoom)
	position = position.move_toward(crop, 120.0 * dt)


func _combat_key_held() -> bool:
	for action in COMBAT_ACTIONS:
		if Input.is_action_pressed(action):
			return true
	return false


func _step_ghost_dialogue(dt: float) -> void:
	if _photo_exchange >= 0.0:
		_photo_exchange += dt
		if _photo_exchange < 3.0:
			return
		game.answer_ghost(true)
	elif Input.is_action_just_pressed("item2"):
		game.answer_ghost(false)
	elif game.has_ticket and Input.is_action_just_pressed("item1"):
		_photo_exchange = 0.0
		return
	else:
		return
	_photo_exchange = -1.0
	wait_for_release = _combat_key_held()
	sound.cue("station_won")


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
	_reset_combat_input()
	_kick_landed = false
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
	_race_view.release_riders()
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
		session.save_settings(current_settings())


func _hit(target: Combat.Fighter, cue: String, dt: float, contact: Vector2, pass_hit := false) -> void:
	spark = contact
	# The fragments can outlast the dash when the final punch misses.
	_dash_pass_hit = pass_hit
	_hit_facing = game.hero.facing
	_hit_kind = StrikeInk.Hit.HURT
	# Legacy hits counted the contact tick toward their duration.
	hit_stop = 0.045 - dt * 0.5
	boss_hit_direction = 0
	if target == game.hero and game.ghost_enemy != null:
		boss_hit_direction = game.ghost_enemy.direction
		spark.x -= boss_hit_direction * 38
	elif target == game.hero and Route.STOPS[game.stage].type == "boss":
		# Record the contact before knockback. The hero can be facing away.
		for battle in [game.market, game.museum, game.executive, game.chapter_boss]:
			if battle != null:
				boss_hit_direction = battle.direction
				if game.chapter_boss != null:
					boss_hit_direction = ChapterBossFx.contact_direction(game.chapter_boss, game.enemies[0].facing)
				spark = battle.result_pos - Vector2(0, 88 + target.height)
				break
	if cue == "kick":
		_hit_kind = StrikeInk.Hit.KICK
		if game.hero.height == 0.0:
			hit_stop = 0.060
	elif _dash_pass_hit:
		_hit_kind = StrikeInk.Hit.CHARGED
		hit_stop = 0.0
	elif cue == "punch" and _charged_strike:
		_hit_kind = StrikeInk.Hit.CHARGED
		hit_stop = 0.090 if game.hero.height == 0.0 else 0.085 - dt * 0.5
		cue = "kick"
	elif cue == "punch":
		var step := game.hero.punch_step
		if game.hero.height > 0.0:
			hit_stop += (step - 1) / 60.0
			_hit_kind = [StrikeInk.Hit.AIR_JAB, StrikeInk.Hit.AIR_CROSS, StrikeInk.Hit.AIR_HOOK][step]
		else:
			_hit_kind = [StrikeInk.Hit.JAB, StrikeInk.Hit.CROSS, StrikeInk.Hit.HOOK][step]
			hit_stop = 0.050 if step == 2 else 0.030
		if step == 2:
			spark.y -= 16.0
	if target != game.hero and game.hero.height == 0.0:
		# Round once at contact so subtracting dt cannot turn a half-tick tie into a shorter stop.
		hit_stop = roundi(hit_stop * Engine.physics_ticks_per_second) * dt
	_impact_duration = 0.20 if _hit_kind == StrikeInk.Hit.CHARGED else 0.16
	_ground_punch_hit = _hit_kind in [StrikeInk.Hit.JAB, StrikeInk.Hit.CROSS, StrikeInk.Hit.HOOK] and game.hero.ground_punch_facing != 0
	if _dash_pass_hit:
		_strike_spark = contact
	elif _hit_kind == StrikeInk.Hit.CHARGED:
		var hand_y := -59.0 - game.hero.height if game.hero.height > 0.0 else -70.0
		_strike_spark = game.hero.pos + Vector2(94 * _dash_facing, hand_y)
	elif _air_punch_hit:
		_impact_duration = (HeroView.HOOK_CONTACT_TIME if _hook_hit else HeroView.STRAIGHT_CONTACT_TIME) + 8.0 / 60.0
		_strike_spark = HeroView.air_punch_contact(game.hero)
	elif _hit_kind == StrikeInk.Hit.KICK:
		_impact_duration = HeroView.KICK_CONTACT_TIME + 8.0 / 60.0
		_pin_kick_spark()
	elif _hook_hit:
		# The animation advances through hit-stop. Keep damage at the original contact.
		_impact_duration = 0.23
		var reach := minf(48.0, absf(contact.x - game.hero.pos.x))
		_strike_spark = game.hero.pos + Vector2(_hit_facing * reach, -126)
	elif _ground_punch_hit and _hit_kind == StrikeInk.Hit.CROSS:
		# Keep spark at the target for boss tint and finish. Only the fragments follow the glove.
		_impact_duration = 0.18 # 50 ms wind-up plus eight visible ticks at 60 Hz.
		var reach := minf(74.0, absf(contact.x - game.hero.pos.x))
		_strike_spark = game.hero.pos + Vector2(_hit_facing * reach, -85)
	elif _ground_punch_hit:
		# The extended glove ends 88 px from the planted feet. Keep distant sparks at its edge.
		spark.x = game.hero.pos.x + _hit_facing * minf(90.0, absf(contact.x - game.hero.pos.x))
		spark.y = game.hero.pos.y - 87.0
	impact = _impact_duration
	sound.cue(cue)
	if target != game.hero and not _dash_pass_hit:
		if _hook_hit or _hit_kind == StrikeInk.Hit.CHARGED or game.hero.spin_kick and cue == "kick":
			sound.cue("heavy_hit")
		if game.station == null:
			sound.cue("boss_hit")


# Track the shoe or knee through wind-up, then leave the fragments at the point of extension.
# Keep spark itself at the enemy for boss tint and finishing blows.
func _pin_kick_spark() -> void:
	_air_kick_hit = game.hero.air_kick and game.hero.height > 0.0
	_strike_spark = HeroView.kick_contact(game.hero)


func _draw_hero(canvas: CanvasItem, feet: Vector2, silhouette: HeroView.Silhouette = null) -> void:
	if game.super_time >= 0.0:
		HeroView.draw_special(canvas, feet, game, silhouette)
		return
	var trail := Vector2.ZERO
	var facing := 0
	if game.dashing or _charged_strike:
		facing = _dash_facing
		if not _dash_path.is_empty():
			trail = _dash_path[0] - _dash_path[-1]
	var tier := _held_tier()
	var origin := feet - Vector2(0, roundf(game.hero.height))
	var light := Color.WHITE
	var rim := Color.TRANSPARENT
	if tier > 0:
		var accent: Color = SPECIAL_COLORS[tier - 1]
		var pulse := 0.24 + tier * 0.05 + 0.07 * sin(_special_hold * 18.0)
		light = Color(1.0 + accent.r * pulse, 1.0 + accent.g * pulse, 1.0 + accent.b * pulse)
		rim = Color(accent * 9.0, (0.4 + pulse) * smoothstep(SpecialChargeFx.HOLD_NOTICE, 0.18, _special_hold))
	elif game.power_time > 0.0 and game.state == "fight" and game.team_time < 0.0:
		# The animation clock keeps moving between waves and stops on pause.
		var age := elapsed - _power_flash_start if _power_flash_start >= 0.0 else 1.0
		SpecialChargeFx.aura(canvas, origin, elapsed, MINT, age)
		SpecialChargeFx.countdown(canvas, origin, game.power_time, MINT)
		SpecialChargeFx.power(canvas, origin, age, MINT)
		var pulse := 0.42 * (1.0 - smoothstep(0.0, 0.23, age))
		light = Color(1.0, 1.0 + pulse, 1.0 + pulse)
	if game.hero.dash_jump_direction != 0 and _jump_trail.size() > 2:
		HeroView.draw_jump_trail(canvas, origin, game.hero.dash_jump_direction, _jump_trail)
	HeroView.draw_hero(canvas, feet, game.hero, elapsed, silhouette, _punch_hold / CHARGE_TIME,
		trail, punch_lead, facing, game.dashing, _dash_path, _jump_ticks, light, rim)
	if tier > 0:
		SpecialChargeFx.front(canvas, origin, tier, _special_hold, SPECIAL_COLORS[tier - 1])
	_draw_punch_power(canvas, feet)


func _draw_punch_power(canvas: CanvasItem, feet: Vector2) -> void:
	if game.dashing or _charged_strike:
		return
	var facing := game.hero.facing
	var chest := feet - Vector2(0, 81 + game.hero.height)
	if _punch_hold >= 0.12:
		var ratio := _punch_hold / CHARGE_TIME
		var color := GOLD if ratio >= 1.0 else MINT
		var bar := chest - Vector2(37, 107)
		canvas.draw_rect(Rect2(bar - Vector2(2, 2), Vector2(78, 11)), INK)
		canvas.draw_rect(Rect2(bar, Vector2(74 * ratio, 7)), color)
		if HeroView.charging_pose(game.hero, ratio):
			var hand := HeroView.charge_hand(game.hero, ratio, _jump_ticks)
			# The first 24 frames gather at the fist. Loop the gold cells while held.
			var frame := clampi(roundi(ratio * 36.0) - 12, 0, 23)
			if ratio >= 1.0:
				frame = 24 + floori(_full_charge_time * 60.0) % 24
			StrikeInk.charge_gather(canvas, feet + Vector2(hand.x * facing, hand.y), facing, frame)
		else:
			StrikeInk.charge(canvas, chest + Vector2(44 * facing, 0), ratio, color, Color.WHITE)


func _held_tier() -> int:
	return game.special_tier(_special_hold) if _special_hold >= 0.0 and game.can_special() else 0


func _shake() -> float:
	if not shake_enabled:
		return 0.0
	if finish != null:
		return finish.shake()
	if _special_hold >= 0.0 and _special_rise >= 0.0:
		var since_rise := _special_hold - _special_rise
		if since_rise < 0.1:
			var amplitude := 4.0 if _special_cue_tier == 3 else 2.0
			return roundf(amplitude * cos(since_rise * 145.0) * (1.0 - since_rise / 0.1))
	if game.super_time >= 0.0 and not game.super_hits.is_empty():
		var since_hit := game.super_time - game.super_impact_time()
		var span := 0.26
		if since_hit >= 0.0 and since_hit < span:
			return roundf(9.0 * cos(since_hit * 121.0) * (1.0 - since_hit / span))
	var age := game.team_time - Combat.TEAM_IMPACT
	if age >= 0 and age < 0.18:
		return roundf(5.0 * cos(age * 117) * (1.0 - age / 0.18))
	if impact > 0.0 and _hit_kind != StrikeInk.Hit.HURT:
		var strength := 1.0
		match _hit_kind:
			StrikeInk.Hit.JAB, StrikeInk.Hit.AIR_JAB:
				return 0.0
			StrikeInk.Hit.HOOK, StrikeInk.Hit.AIR_HOOK:
				strength = 4.0
			StrikeInk.Hit.KICK:
				strength = 5.0
			StrikeInk.Hit.CHARGED:
				if _dash_pass_hit:
					return 0.0
				strength = 6.0
		var time := _impact_duration - impact
		if _hook_hit or _hit_kind == StrikeInk.Hit.KICK:
			time -= HeroView.HOOK_CONTACT_TIME if _hook_hit else HeroView.KICK_CONTACT_TIME
			if time < -0.00001:
				return 0.0
		return roundf(strength * cos(time * 145.0) * maxf(0.0, 1.0 - time / 0.11))
	return roundf(sin(impact * 160) * impact * 25)


# A checkpoint can restore a different stage after reset. Both canvases can draw first.
func _sync_textures() -> void:
	var mode := "race" if race != null else ""
	if menu.page != "" and session.active == 0:
		mode = "egg" if menu.page == "egg" else "menu"
	DistrictTextures.sync_stage(game.stage, mode)
	if game.stage == 0 and mode.is_empty():
		StationView.prepare()
	else:
		StationView.release_cutouts()


func _draw_scenery() -> void:
	if chapters.waiting != "":
		return
	_sync_textures()
	if menu.page != "" and session.active == 0:
		station_view.street(scenery, 100, elapsed + 5, 0, true)
		# The illuminated panels above the station entrance are part of the panorama.
		if fposmod(elapsed, 2.4) < 1.9:
			scenery.draw_rect(Rect2(499, 336, 17, 7), Color("71f6ff70"))
			scenery.draw_rect(Rect2(529, 336, 30, 6), Color("ffe98866"))
		return
	if game.state == "won" and ending_time >= EndingView.CUT:
		return
	if game.station != null:
		var left := roundf(camera_x) - _shake()
		var reveal := 0.0
		if game.stage == 1 and game.state == "clear":
			reveal = smoothstep(0.18, 0.8, Station.PLAZA_LEADER_FALL_TIME - game.station.porter_fall)
		var movie_age := elapsed - _movie_start if game.stage == 4 and game.state == "clear" else -1.0
		station_view.street(scenery, left, elapsed, game.stage, false, reveal, movie_age,
				game.station.midnight, elapsed - _midnight_start)
		if Station.is_district(game.stage) and not game.station.active \
				and game.station.cleared == game.station.segment_wave:
			DistrictTextures.prepare_next(game.stage, visit_time)
		if movie_age >= 0.0 and game.has_movie:
			station_view.review_movie(scenery, left, movie_age)
		if game.stage == 16 and game.station.cleared >= game.station.waves.size() - 1:
			scenery.draw_rect(Rect2(0, 0, 1280, 720), Color("16134470"))
		var taxi := game.station.taxi_x()
		if taxi != -INF:
			DistrictView.draw_taxi(scenery, Vector2(taxi - left, 553).round(), Color.WHITE)
		station_view.draw_carriage(scenery, game.station, left)
		if game.station.coach_time >= 0.0:
			station_view.draw_coach(scenery, game.station, left, game.hero.pos.x)
		for enemy: Combat.Fighter in game.enemies:
			if enemy.district >= 0:
				continue
			if enemy.mirror_visible:
				StationView.OldCityView.mirror(scenery, enemy, left, elapsed)
			else:
				StreetEnemiesView.draw_contact(scenery, enemy, left)
		return
	if game.ghost_room >= 0:
		GhostView.background(scenery, mini(game.ghost_room + 1, 5))
	elif game.stage >= 8:
		DistrictView.draw(scenery, game.stage, roundf(camera_x) - _shake(), elapsed)
		if game.stage == Route.DADU_PEAK and game.state == "clear" and game.has_ship_shadow:
			var reveal := smoothstep(BossFinish.LAND, BossFinish.DURATION, finish.time) if finish != null else 1.0
			DaduView.draw(scenery, DaduView.EXTRAS, 8, Vector2(1140 - 60 * reveal, 259), -1, Color(1, 1, 1, reveal))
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
			var radius := 118.0 * ChapterBossFx.swan_scale(intro.time) if game.stage == 12 else 77.0
			if game.stage == Traffic.STAGE:
				radius = 135.0
			scenery.draw_circle(Vector2.ZERO, radius, Color("15112699"))
			scenery.draw_set_transform(Vector2.ZERO)
			return
	if game.executive != null and game.executive.father:
		ExecutiveFx.draw_son_at_sideline(scenery, Vector2(roundf(camera_x) - _shake(), 0))
	if finish != null:
		if game.stage == 12:
			ChapterBossFx.draw_brood(scenery, game.chapter_boss, Vector2(roundf(camera_x) - _shake(), 0), true)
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
		scenery.draw_circle(Vector2.ZERO, 118 if game.stage == 12 else (135 if game.stage == Traffic.STAGE else 77), Color("15112699"))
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
				_draw_hero(scenery, actor.pos.round() - offset)


func _add_allies(actors: Array, behind_boss: bool) -> void:
	var boss_y := -INF
	if not _teammates.is_empty() and not game.enemies.is_empty() and game.enemies[0].kind == 3:
		boss_y = game.enemies[0].pos.y
	if (game.hero.pos.y < boss_y) == behind_boss:
		actors.append(game.hero)
	for player in _teammates:
		if (player.pos.y < boss_y) == behind_boss:
			actors.append(player)


func _actor_rank(actor) -> int:
	if actor is BaseballView.Player:
		return 0
	if actor is Dictionary:
		if actor.get("spraying", false):
			return 3
		if actor.has("held_guardian"):
			return 2
		return 1 if actor.has("prop") else 3
	if actor is Combat.Fighter and actor == game.hero:
		return 4
	return 2


func _actor_before(a, b) -> bool:
	if a.pos.y != b.pos.y:
		return a.pos.y < b.pos.y
	return _actor_rank(a) < _actor_rank(b)


# In a crowd, show the hero through a pile-up or a fighter covering him at close range.
# Keep the original foot order when checking who is in front.
func _crowd_overlap(actors: Array) -> float:
	var hero := game.hero
	if game.station == null or game.enemies.size() < 2 or hero.hp <= 0 or hero.height > 0.0 \
			or hero.pose in ["knocked_down", "launched"] or game.super_time >= 0.0 or game.team_time >= 0.0 \
			or game.carrying_parcel or game.parcel_swing:
		return 0.0
	var coverage := 0.0
	var centre := 0.0
	var close_overlap := 0.0
	var active_foes := 0
	var clear := 1.0
	for actor in actors:
		var active: bool = actor is Combat.Fighter and actor != hero and actor.hp > 0 \
				and actor.pose not in ["knocked_down", "launched"]
		if active:
			active_foes += 1
		var gap: Vector2 = actor.pos - hero.pos
		if gap.y <= 0.0:
			continue
		var dx := absf(gap.x)
		if not active:
			if actor is Dictionary and actor.get("prop") == "healing_basket":
				continue
			# Keep foreground props, projectiles and fallen bodies in front.
			var margin := 170.0 if hero.pose in ["idle", "guard", "walk", "hurt"] else 220.0
			clear = minf(clear, smoothstep(margin, margin + 24.0, dx))
			continue
		# A deeper lane can put the attack warning at head height.
		if actor.pose == "warn" and dx < 120.0:
			clear = minf(clear, 1.0 - smoothstep(22.0, 34.0, gap.y))
		var depth := 1.0 - smoothstep(24.0, 65.0, absf(gap.y - actor.height))
		var width := 1.0 - smoothstep(62.0, 80.0, dx)
		# Basic melee fighters stop at 80 px. Keep that stance visible
		# and fade as they move beyond striking distance.
		if actor.kind in [1, 2] and actor._style in ["", "melee"]:
			width = 1.0 - smoothstep(80.0, Station.MELEE_REACH, dx)
		# Rushers and these wide plaza poses can hide the hero without a second foe in front.
		if (actor.kind == 1 and actor._style == "dash") \
				or StationView.PlazaKingpinView.applies(game.stage, actor.kind, actor._style) \
				or StationView.PlazaBouncerView.applies(game.stage, actor.kind, actor._style):
			close_overlap = maxf(close_overlap, depth * (1.0 - smoothstep(16.0, 48.0, dx)))
		coverage += depth * width
		centre = maxf(centre, depth * (1.0 - smoothstep(32.0, 54.0, dx)))
	if active_foes < 2:
		return 0.0
	return minf(clear, minf(centre, maxf(close_overlap, coverage - 1.0)))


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


func _draw_special_hits(offset: Vector2) -> void:
	var seconds := game.super_time - game.super_impact_time()
	if seconds < 0.0 or seconds > 0.34:
		return
	for feet in game.super_hits:
		UltimateFx.impact(self, feet - offset - Vector2(0, 84), game.hero.facing, seconds)


func _draw_grand_slam(origin: Vector2, age: float) -> void:
	# Send the final ball over the far stands, away from the closest screen edge.
	var side := 1 if origin.x < 640 else -1
	var travel := Vector2(930 * side, -670)
	var t := clampf(age / 0.65, 0.0, 1.0)
	var ball := origin + travel * t
	StrikeInk.sweep(self, origin, origin + travel * t * 0.52, ball, 30, Color("f64823"), GOLD, 1.0 - t)
	BaseballView.draw_ball(self, ball, 38, BaseballView.spin_frame(age))


func _draw_port_ending() -> void:
	EndingView.draw_full(self, font, ending_time, run_time, game.enemies_defeated, game.deaths, game.cash, session.active == 0)
	if session.active == 0 and ending_time >= EndingView.SCORE_REVEAL:
		var opacity := smoothstep(EndingView.SCORE_REVEAL, EndingView.SCORE_REVEAL + 0.4, ending_time)
		draw_string(font, Vector2(84, 674), _rating_summary(), HORIZONTAL_ALIGNMENT_LEFT,
			-1, 20, Color(EndingView.GOLD, opacity))


func _draw() -> void:
	if chapters.waiting != "":
		return
	_sync_textures()
	if menu.page != "" and session.active == 0:
		_draw_hero(self, game.hero.pos)
	else:
		_draw_game()
	menu.draw(self)


func _draw_game() -> void:
	if race != null:
		_race_view.draw(self, font, race, paused, race_album, race_reduced, shake_enabled)
		return
	if game.state == "won" and ending_time >= EndingView.CUT:
		if game.ghost_room >= 0:
			GhostEnding.draw_ending(self, font, ending_time - EndingView.CUT, game.all_clues(),
				run_time, game.enemies_defeated, game.deaths, game.cash, _rating_summary(), session.active == 0)
		elif game.can_board() and ending_time >= EndingView.DAWN:
			GhostEnding.draw_intro(self, font, ending_time - EndingView.DAWN)
		else:
			_draw_port_ending()
		if paused:
			_center("P  繼續", 688, 22, MINT)
		return
	if game.state == "dialogue":
		_draw_ghost_dialogue()
		if paused:
			_overlay(Route.STOPS[game.stage])
		return
	if intro != null and intro.time < BossIntro.FIGHT:
		_draw_intro()
		return
	var shake := _shake()
	if game.state == "rest":
		var x := roundf(STALL_X - camera_x)
		if game.stage == 26:
			PortView.draw(self, PortView.EXTRAS, 5, Vector2(x, 547), 1)
		else:
			draw_texture_rect(VENDOR, Rect2(x - 116, 327, 232, 232), false)
		_label("E  買小吃" if _near_stall() else "小吃補給", Vector2(x - 51, 324 + sin(elapsed * 4) * 4), 24, GOLD)
	var actors: Array = []
	actors.append_array(game.enemies)
	_add_allies(actors, false)
	_throw_fx.station_scale = game.stage == 0 and game.station != null and not ThrowFx.supply.is_empty()
	var offset := Vector2(roundf(camera_x) - shake, 0)
	if game.traffic != null:
		actors.append_array(game.traffic.cars)
	if game.station != null:
		if game.healing_basket != Vector2.ZERO and elapsed + 1e-9 >= _basket_launch:
			var airborne_time := clampf(elapsed - _basket_launch, 0.0, game.basket_age)
			var remaining := Combat.BASKET_DROP_TIME - game.basket_age
			var drop := airborne_time / (airborne_time + remaining) if remaining > 0.0 else 1.0
			actors.append({"pos": game.healing_basket, "prop": "healing_basket",
				"height": roundf(4.0 * 42.0 * drop * (1.0 - drop))})
		for bag in game.remaining_luggage():
			actors.append({"pos": bag, "prop": "luggage", "id": Combat.LUGGAGE.find(bag)})
		if game.stage == 0:
			station_view.draw_pickup(self, offset.x, game.hero.pos.x)
		if Station.is_district(game.stage):
			DistrictErrandView.append_actors(actors, game.street_events)
			DistrictPropView.append_actors(actors, game.district_prop)
		elif game.stage in [1, 4, Station.MUSEUM_PLAZA_STOP]:
			_draw_street_event(offset)
			if game.stage == Station.MUSEUM_PLAZA_STOP and game.street_events.puppet != Vector2.ZERO:
				actors.append({"pos": game.street_events.puppet, "prop": "puppet"})
		if game.noodle_alley != Vector2.ZERO:
			_draw_noodle_alley(game.noodle_alley - offset)
		if game.cargo_pos != Vector2.ZERO:
			actors.append({"pos": game.cargo_pos, "prop": "cargo"})
		if game.parcel_pos != Vector2.ZERO and game.parcel_direction == 0:
			actors.append({"pos": game.parcel_pos, "prop": "parcel"})
		station_view.draw_effects(self, offset.x, game.station.phone_phase != "", actors)
		if game.station.jelly_box != Vector2.ZERO:
			var box := game.station.jelly_box - offset
			var age := game.station.jelly_age
			var t := minf(1.0, age / Station.JELLY_DROP_TIME)
			var lift := (1.0 - t) * (106.0 + 380.0 * t)
			var frame := 4 if t < 1.0 else 5 - (int((age - Station.JELLY_DROP_TIME) / 0.36) % 2)
			draw_set_transform(box, 0.0, Vector2(1, 0.14))
			draw_circle(Vector2.ZERO, 36.0, Color("15112688"))
			draw_set_transform(Vector2.ZERO)
			DaduView.draw(self, DaduView.EXTRAS, frame, box - Vector2(0, 37 + lift), -1)
			if t >= 1.0:
				_label("雞腳凍 +20", box - Vector2(49, 83), 18, MINT)
		for projectile: Dictionary in game.station.projectiles:
			if projectile.get("quake", false):
				StreetEnemiesView.quake(self, projectile.pos - offset, projectile.direction, elapsed)
			else:
				actors.append(projectile)
	if game.dodge_counter_time > 0.0:
		HeroView.draw_dodge_echo(self, game.dodge_point - offset, game.dodge_facing,
			Combat.DODGE_COUNTER_TIME - game.dodge_counter_time)
	if game.super_kind == "ultimate":
		UltimateFx.backdrop(self, game.super_time, game.hero.facing, game.super_origin - offset,
			game.hero.pos - offset, game.super_impact_time())
	# Draw the tall flames behind the whole melee, including enemies one lane up.
	var tier := _held_tier()
	var charge_feet := game.hero.pos.round() - offset - Vector2(0, roundf(game.hero.height))
	if tier > 0:
		SpecialChargeFx.behind(self, charge_feet, tier, _special_hold, SPECIAL_COLORS[tier - 1])
	# At one depth, draw the mast, then its box, then the hero.
	actors.sort_custom(_actor_before)
	var airborne: HeroView.Silhouette
	var crowd: HeroView.Silhouette
	var foreground_markers: Dictionary[Combat.Fighter, Vector2] = {}
	var windups: Array[Vector2] = []
	var overlap := _crowd_overlap(actors)
	for actor in actors:
		if actor is BaseballView.Player:
			BaseballView.draw_player(self, actor, offset)
			continue
		if actor is Traffic.Vehicle:
			var feet: Vector2 = actor.pos - offset
			draw_set_transform(feet, 0, Vector2(1, 0.14))
			draw_circle(Vector2.ZERO, 120 if actor.actor == 2 else 133, Color("15112688"))
			draw_set_transform(Vector2.ZERO)
			var covers_hero: bool = actor.pos.y > game.hero.pos.y and absf(actor.pos.x - game.hero.pos.x) < 170.0
			var tint := Color(1, 1, 1, 0.58) if covers_hero else Color.WHITE
			ChaomaView.draw(self, feet, -1, actor.actor, 2 if actor.hit else int(actor.moving), tint)
			if not actor.moving and actor == game.traffic.cars[game.traffic.passed]:
				_windup_label(feet - Vector2(6, 190 if actor.actor == 3 else 155), windups, 38)
			continue
		if actor is Dictionary:
			if actor.has("held_guardian"):
				StationView.draw_before_contact(self, actor.pos - offset, actor.held_guardian)
				continue
			if actor.has("prop"):
				match actor.prop:
					"fixture", "supply", "healing_basket":
						DistrictPropView.draw(self, game.district_prop, actor, offset, game.hero.pos)
						if actor.prop == "healing_basket" and game.basket_age >= Combat.BASKET_DROP_TIME:
							var feet: Vector2 = (actor.pos - offset).round()
							_label("+%d HP" % Combat.BASKET_HEAL, feet - Vector2(31, 53), 18, MINT)
					"errand":
						_draw_errand(actor, offset)
					"luggage":
						const Cels = preload("res://station_cels.gd")
						var feet: Vector2 = actor.pos - offset
						var id: int = actor.id
						Cels.shadow(self, feet, Cels.SHADOW[id], 0.55)
						Cels.bag(self, feet, id)
						_label("行李", feet - Vector2(18, Cels.BAG_HEIGHT[id] + 9), 18, MINT)
					"puppet":
						_draw_clockwork_puppet(offset)
					"cargo":
						_throw_fx.pile(self, game.cargo_pos - offset, game.cargo_has_top, game.cargo_is_cart, game.cargo_direction,
							_throw_fx.cart_bumped(), game.stage == 4)
					"parcel":
						_throw_fx.parcel(self, game.parcel_pos - offset)
				continue
			if actor.get("book", false):
				station_view.book(self, actor.pos - offset, actor.direction, actor.remaining)
				continue
			if actor.has("district"):
				var center: Vector2 = actor.pos - offset - Vector2(0, actor.height)
				StationView.DistrictGuardianView.projectile(self, center, actor.district, actor.direction)
				continue
			var travel := Station.BOX_RANGE - float(actor.remaining)
			var jump := airborne if actor.pos.y - game.hero.pos.y <= Station.BOX_LANE else null
			station_view.cargo(self, actor.pos - offset, actor.direction, elapsed, travel, jump, actor.get("porter", false))
			continue
		var fighter: Combat.Fighter = actor
		if fighter.pose == "launched":
			var feet := fighter.pos - offset
			if StationView.StationHumansView.applies(game.stage, fighter.kind) and not StationView.OldCityView.SHEETS.has(fighter.old_city):
				StationView.StationHumansView.spin_launch(self, feet, fighter)
			else:
				# Other streets already draw a 96 px arc. Lift throws clear of the hero.
				if fighter.thrown and fighter.district != Station.OUTLET_STOP and not StationView.OldCityView.FALLS.has(fighter.old_city):
					feet.y -= 60.0 * sin(PI * fighter.launch_progress)
				station_view.knockdown(self, fighter, feet, fighter.launch_progress, -fighter.facing, game.stage, game._street_roll)
			continue
		if fighter != game.hero and fighter.pose == "knocked_down":
			var flight := 1.0
			var feet := fighter.pos - offset
			if game.team_time >= Combat.TEAM_IMPACT:
				flight = clampf((game.team_time - Combat.TEAM_IMPACT) / 0.46, 0, 1)
				var start := game.team_starts[game.team_targets.find(fighter)]
				feet = start.lerp(fighter.pos, flight) - offset
			station_view.knockdown(self, fighter, feet, flight, -fighter.facing, game.stage, game._street_roll)
			continue
		if fighter.guardian:
			var feet := fighter.pos - offset
			if fighter.district >= 0:
				StationView.DistrictGuardianView.draw(self, feet, fighter, elapsed)
			else:
				StationView.OldCityView.guardian(self, feet, fighter, elapsed)
			if (fighter.has_armor() and fighter.pose != "entry") or fighter.block_time > 0.0:
				StreetEnemiesView.armor_sparks(self, feet - Vector2(0, fighter.height), fighter.facing, elapsed)
			continue
		var feet_on_screen := fighter.pos - offset
		if fighter.kind >= Station.CART_KIND:
			var feet := feet_on_screen
			if fighter.porter:
				StationView.StationPorterView.draw(self, feet, fighter, elapsed)
				if fighter.has_armor() and fighter.pose != "entry":
					StreetEnemiesView.armor_sparks(self, feet, fighter.facing, elapsed)
				continue
			var speaker := StationView.PlazaSpeakerView.applies(game.stage, fighter.kind, fighter._style)
			if speaker:
				StationView.PlazaSpeakerView.draw(self, feet, fighter, elapsed)
			elif fighter.kind >= Station.PATROL_KIND:
				StreetEnemiesView.draw_enemy(self, feet, fighter, elapsed)
				if fighter.has_armor():
					StreetEnemiesView.armor_sparks(self, feet, fighter.facing, elapsed)
			else:
				station_view.local_enemy(self, feet, fighter.kind, fighter.facing, fighter.pose, fighter._pose_time, elapsed, fighter.street_move, fighter._boxes_left, game.stage)
		elif fighter == game.hero:
			if fighter.height >= 40.0 and game.station != null and not game.station.projectiles.is_empty():
				airborne = HeroView.Silhouette.new()
			elif overlap > 0.0:
				crowd = HeroView.Silhouette.new()
			_draw_hero(self, fighter.pos.round() - offset, airborne if airborne != null else crowd)
			if game.carrying_parcel:
				var hand := Vector2(fighter.facing * Combat.PARCEL_RELEASE, -77)
				_throw_fx.held_parcel(self, (fighter.pos - offset + hand).round())
			elif game.parcel_swing and fighter.pose == "punch" and fighter.pose_progress < 0.55:
				var reach := smoothstep(0.0, 0.32, fighter.pose_progress)
				var hand := Vector2(fighter.ground_punch_facing * lerpf(31, 105, reach), -77 - 27 * reach)
				_throw_fx.held_parcel(self, (fighter.pos - offset + hand).round())
			continue
		elif fighter.kind in [1, 2]:
			var night := StationView.PlazaNightView.variant(game.stage, fighter.kind, fighter._style, game._street_roll)
			var old_city := StationView.OldCityView.SHEETS.has(fighter.old_city)
			if old_city:
				feet_on_screen = StationView.OldCityView.entry_feet(feet_on_screen, fighter)
				StationView.OldCityView.draw(self, feet_on_screen, fighter, elapsed)
			elif night:
				StationView.PlazaNightView.draw(self, feet_on_screen, fighter, elapsed, night)
			elif StationView.PlazaHeavyView.applies(game.stage, fighter.kind, fighter._style):
				StationView.PlazaHeavyView.draw(self, feet_on_screen, fighter, elapsed)
			else:
				StreetEnemiesView.draw_enemy(self, feet_on_screen, fighter, elapsed, game.stage)
			if fighter.has_armor():
				StreetEnemiesView.armor_sparks(self, feet_on_screen, fighter.facing, elapsed)
		else:
			if game.market != null:
				MarketFx.draw_effects(self, game.market, fighter, game.hero, offset, elapsed)
			elif game.museum != null:
				MuseumFx.draw_effects(self, game.museum, fighter, game.hero, offset)
			elif game.executive != null:
				ExecutiveFx.draw_effects(self, game.executive, fighter, game.hero, offset)
			elif game.chapter_boss != null:
				ChapterBossFx.draw_effects(self, game.chapter_boss, fighter, game.hero, offset)
			continue
		# The hero can cover even a shallow warning on a short enemy like the Pom.
		# Preserve the ordinary depth order for markers outside the replayed body.
		if crowd != null and crowd.bounds.intersects(Rect2(feet_on_screen - Vector2(90, 260), Vector2(180, 260))):
			foreground_markers[fighter] = feet_on_screen
		else:
			_draw_street_marker(fighter, feet_on_screen, windups)
	if crowd != null:
		crowd.draw_over_crowd(self, overlap)
		for fighter in foreground_markers:
			_draw_street_marker(fighter, foreground_markers[fighter], windups)
	if game.station != null and game.station.port_phase != "":
		station_view.draw_port(self, game.station, offset.x)
	if game.parcel_direction != 0:
		_throw_fx.parcel(self, game.parcel_pos - offset, game.parcel_height, game.parcel_direction)
	if game.super_time >= 0.0:
		_draw_special_hits(offset)
	elif game.team_time >= 0.0:
		var age := game.team_time - Combat.TEAM_IMPACT
		if game.station == null and game.team_targets[0].hp == 0 and age >= 0.0:
			_draw_grand_slam(game.team_starts[0] - offset - Vector2(0, 90), age)
		if age >= 0.0 and age < 0.18:
			for target in game.team_starts:
				StrikeInk.burst(self, target - offset - Vector2(0, 90), 1, 55, GOLD, Color.WHITE, 1.0 - age / 0.18)
	elif game.boss_stun > 0.0 and not game.enemies.is_empty():
		var boss_feet := game.enemies[0].pos - offset
		var rise := 205.0 if game.market != null else 255.0
		if game.stage == 12:
			rise = 302.0
		elif game.stage == Route.FINAL_STAGE and game.chapter_boss != null and game.chapter_boss.tier == 2:
			rise = 335.0
		TeamFx.stars(self, Vector2(boss_feet.x, maxf(125, boss_feet.y - rise)), game.boss_stun)
	if impact > 0 and boss_hit_direction != 0:
		# Draw over both fighters, even when the hero is nearer the camera.
		var age := 1.0 - impact / _impact_duration
		var color := MarketFx.CRIMSON
		if game.chapter_boss != null:
			color = ChapterBossFx.PALETTES[game.chapter_boss.chapter][0]
		elif game.museum != null:
			color = MuseumFx.EARTH
		elif game.executive != null:
			color = ExecutiveFx.VIOLET
		StrikeInk.contact(self, spark - offset, boss_hit_direction, age, color)
	elif impact > 0 and _hit_kind != StrikeInk.Hit.HURT:
		if _hit_kind == StrikeInk.Hit.CHARGED:
			StrikeInk.charge_hit(self, _strike_spark - offset, _hit_facing, _impact_duration - impact)
		elif _hook_hit:
			StrikeInk.ground_hook(self, _strike_spark - offset, _hit_facing, _impact_duration - impact)
		elif _hit_kind == StrikeInk.Hit.KICK:
			if spark_progress >= 0.0:
				StrikeInk.kick_hit(self, _strike_spark - offset, _hit_facing, spark_progress, _air_kick_hit)
		elif spark_progress >= 0.0 and _ground_punch_hit and _hit_kind == StrikeInk.Hit.CROSS:
			StrikeInk.ground_cross(self, _strike_spark - offset, _hit_facing, spark_progress)
		elif spark_progress >= 0.0:
			var point := _strike_spark if _air_punch_hit else spark
			StrikeInk.hero_hit(self, point - offset, _hit_facing, _hit_kind, spark_progress)
	if tier > 0 and _special_hold >= SpecialChargeFx.HOLD_NOTICE - 1e-9:
		var center := charge_feet - Vector2(0, 164 if _punch_hold >= 0.12 else 178)
		SpecialChargeFx.badge(self, font, center, tier, SPECIAL_COLORS[tier - 1], windups)
	if intro == null and finish == null and game.team_time < 0.0 and game.super_time < 0.0 \
			and (game.state != "lost" or defeat_time < ContinueView.REVEAL):
		HeroFeedback.world(self, font, game, offset, elapsed, _damage, _damage_age, boss_hit_direction)
	var push := game.can_push_cargo()
	var pickup := game.can_pick_parcel()
	if push or pickup:
		var prompt := ""
		var anchor := game.cargo_pos
		if push:
			var action := "連撞" if game.cargo_is_cart else "貨箱"
			prompt = ("L  %s →" if game.hero.facing > 0 else "L  ← %s") % action
		if pickup:
			if game.parcel_pos != Vector2.ZERO:
				anchor = game.parcel_pos
			prompt += ("    " if not prompt.is_empty() else "") + "↓ L  拿起"
		var width := font.get_string_size(prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 18
		var corner := DistrictPropView.prompt_corner(game, anchor, offset, width)
		draw_rect(Rect2(corner, Vector2(width, 32)), INK)
		_label(prompt, corner + Vector2(9, 23), 20, GOLD)
	if game.district_prop != null:
		DistrictPropView.prompt(self, font, game, offset)
	station_view.draw_slip(self, offset.x)
	_throw_fx.draw(self, font, offset)
	if finish != null:
		var left := roundf(camera_x) - shake
		finish.draw(self, font, spark - Vector2(left, 0), left, _cleared_boss_line())
		if paused:
			_overlay(Route.STOPS[game.stage])
		return
	if intro != null:
		_draw_intro()
		return
	# Draw the interface in screen space even when the street is zoomed in.
	draw_set_transform(-position / scale, 0.0, Vector2.ONE / scale)
	_hud()
	if transition > 0:
		draw_rect(Rect2(0, 0, 1280, 720), Color(INK, transition / 0.34))


func _draw_errand(actor: Dictionary, offset: Vector2) -> void:
	var feet: Vector2 = actor.pos - offset
	DistrictErrandView.draw(self, game.stage, actor.frame, feet)
	var text := ""
	var at := feet
	if actor.frame == 0:
		text = Combat.StreetEvents.ERRANDS[game.stage][0]
		at.y -= 85 + roundf(3 * sin(elapsed * 5))
	elif actor.frame == 1:
		text = "歸還處"
		at.y -= 178
	else:
		return
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	at.x -= roundf(width * 0.5)
	draw_rect(Rect2(at.x - 6, at.y - 20, width + 12, 26), Color("10152be8"))
	_label(text, at, 18, GOLD)


func _draw_street_event(offset: Vector2) -> void:
	var event := game.street_events
	if event.pickup != Vector2.ZERO:
		var at := event.pickup - offset
		if game.stage == 4:
			var bob := at - Vector2(0, 18 + roundf(4 * sin(elapsed * 5)))
			StationView.NightStallView._ticket(self, bob, 0, Color.WHITE)
			draw_set_transform(Vector2.ZERO)
			_label("一號", bob - Vector2(18, 23), 18, GOLD)
		elif game.stage == 1:
			StationView.PlazaLeaderView.draw_token(self, at, elapsed)
			_label("代幣", at - Vector2(20, 44 + roundf(4 * sin(elapsed * 5))), 18, GOLD)
		else:
			_label("代幣", at - Vector2(20, 18 + roundf(4 * sin(elapsed * 5))), 20, GOLD)
	if event.destination != Vector2.ZERO:
		if game.stage == 4:
			StationView.NightBossView.draw_counter(self, event.destination - offset, elapsed,
					event.calling, not event.discovery.is_empty())
			if event.calling:
				_label("櫃台", event.destination - offset - Vector2(94, 195), 20, GOLD)
			return
		if game.stage == Station.MUSEUM_PLAZA_STOP:
			var feet := event.destination - offset + Vector2(150, -22)
			var strike := event.since_bell >= 0.0 and event.since_bell < 0.3
			var bow := event.performance == 3 and not strike
			var frame := 3 if bow else (2 if strike else (1 if event.raising else 0))
			StationView.MuseumView.exhibit(self, feet, frame)
			if event.performance == 0 and not event.raising:
				_label("站定", event.destination - offset - Vector2(18, 190), 18, GOLD)
			var tag := "行禮" if bow else "展示窗  %d / 3" % event.performance
			_label(tag, feet - Vector2(18 if bow else 64, 214), 18, MINT)
			return
		StationView.PlazaLeaderView.draw_cabinet(self, event.destination - offset, elapsed)
		_label("老機台", event.destination - offset - Vector2(30, 174), 20, GOLD if sin(elapsed * 6) > 0 else MINT)


func _draw_clockwork_puppet(offset: Vector2) -> void:
	var event := game.street_events
	var feet := event.puppet - offset
	var frame := 1
	# The hammer must land visibly when the shockwave starts, even on a simultaneous hit.
	if event.since_bell >= 0.0 and event.since_bell < 0.3:
		frame = 5
	elif event.puppet_hurt > 0.0:
		frame = 6
	elif event.puppet_age < 0.12:
		frame = 0
	elif event.puppet_age < 0.34:
		frame = 2 if event.puppet_age < 0.23 else 3
	elif event.raising:
		frame = 4
	StationView.MuseumView.clockwork(self, feet, frame)
	draw_rect(Rect2(feet.x - 36, feet.y - 154, 72, 8), INK)
	draw_rect(Rect2(feet.x - 34, feet.y - 152, 68.0 * event.puppet_hp / 24, 4), GOLD)
	_label("報時木人", feet - Vector2(36, 162), 18, GOLD)


func _draw_noodle_alley(feet: Vector2) -> void:
	var frame: int = [0, 1, 2, 1][floori(elapsed * 3) % 4]
	draw_texture_rect_region(OBJECTS, Rect2(feet - Vector2(72, 153), Vector2(144, 153)), NOODLE_FRAMES[frame])
	_label("巷口炒麵", feet + Vector2(-20, -98), 12, GOLD)
	_label("↑", feet + Vector2(-16, -157 + roundf(sin(elapsed * 5) * 4)), 34, MINT)
	draw_rect(Rect2(feet - Vector2(48, 3), Vector2(96, 4)), MINT)


func _frame_boss_portrait() -> void:
	var feet := game.enemies[0].pos
	intro.frame_portrait(chief, feet)
	if game.stage in [12, 15]:
		# Keep the large silhouettes inside the portrait, anchored at the feet.
		var center := chief.position + feet * chief.scale
		if game.stage == 15:
			# Clear the six-character title, then return to the arena's actual feet.
			center.x += 110.0 * (1.0 - smoothstep(BossIntro.FIGHT - 0.29, BossIntro.FIGHT, intro.time))
		chief.scale = Vector2.ONE * minf(chief.scale.x, 1.48)
		chief.position = center - feet * chief.scale


func _draw_intro() -> void:
	intro.draw(self, font)
	if paused:
		_overlay(Route.STOPS[game.stage])


func _draw_chief() -> void:
	if chapters.waiting != "":
		return
	if intro == null or intro.time >= BossIntro.FIGHT:
		chief.transform = Transform2D.IDENTITY
	if game.boss_stun > 0.0 and not game.enemies.is_empty():
		var feet := game.enemies[0].pos - Vector2(roundf(camera_x) - _shake(), 0)
		var sway := Transform2D(0.085 * sin(game.boss_stun * 9), Vector2.ZERO)
		sway.y *= 0.86 + 0.025 * cos(game.boss_stun * 12)
		sway.origin = feet - sway.basis_xform(feet)
		chief.transform = sway
	var machine := finish != null and finish.kind == BossFinish.Kind.MACHINE
	var spirit := finish != null and finish.kind == BossFinish.Kind.SPIRIT
	chief.material.set_shader_parameter("rupture", BossFinish.Blast.flash(finish.time) if machine else 0.0)
	chief.material.set_shader_parameter("dissolve", BossFinish.Fall.fade(finish.time) if machine else 0.0)
	var fade := 0.0
	if finish != null and not machine:
		fade = smoothstep(1.12, 1.44, finish.time) if spirit else smoothstep(1.36, 1.78, finish.time)
	chief.material.set_shader_parameter("fade_out", fade)
	if finish != null:
		finish.draw_body(chief, roundf(camera_x) - _shake())
		return
	if game.ghost_room >= 0:
		var foe: Combat.Fighter = game.enemies[0] if not game.enemies.is_empty() else _fallen
		if foe != null:
			var ghost := game.ghost_enemy
			var feet := foe.pos - Vector2(roundf(camera_x) - _shake(), foe.height)
			var opacity: float = [0.80, 0.68, 0.86, 0.80, 1.0, 1.0][game.ghost_room]
			if game.ghost_room == 5 and ghost.key != "wrath":
				GhostView.draw(chief, "wrath", 2, Vector2(1060, 524), foe.facing, 0.47)
			GhostView.draw(chief, ghost.key, ghost.frame, feet, foe.facing, opacity)
		return
	if game.enemies.is_empty() or game.enemies[0].kind != 3:
		return
	# Hold the guard pose during the close-up, with a small shift of weight.
	var pose_time := elapsed
	if intro != null and intro.time < BossIntro.FIGHT:
		pose_time = -0.05 * sin(PI * intro.time / BossIntro.FIGHT)
	var f: Combat.Fighter = game.enemies[0]
	var tint := boss_hit_flash and f.pos.distance_to(spark + Vector2(0, 92)) < 65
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
		if intro != null and intro.time < BossIntro.FIGHT:
			if game.stage == 12:
				ChapterBossFx.draw_swan_intro(chief, f.pos, f.facing, intro.time)
				return
			if game.stage == Traffic.STAGE:
				ChapterBossFx.draw_jam_intro(chief, f.pos, f.facing, intro.time)
				return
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

func _windup_label(baseline: Vector2, windups: Array[Vector2], size := 36) -> void:
	_label("!", baseline, size, GOLD)
	windups.append(baseline + Vector2(7, -14))


func _draw_street_marker(fighter: Combat.Fighter, feet: Vector2, windups: Array[Vector2]) -> void:
	if fighter.kind >= Station.CART_KIND:
		var speaker := StationView.PlazaSpeakerView.applies(game.stage, fighter.kind, fighter._style)
		var night_stall := StationView.NightStallView.applies(game.stage, fighter.kind)
		var tall := speaker or night_stall or StationView.StationCartView.applies(game.stage, fighter.kind)
		var bar := feet + Vector2(-39, -192 if tall else -159)
		if fighter.kind in [Station.KIOSK_KIND, Station.GHOST_KIND, Station.GUARDIAN_KIND]:
			bar.y = feet.y - 230
		elif fighter.kind in [Station.PASSENGER_KIND, Station.SON_KIND]:
			bar.y = feet.y - fighter.height - 230
		elif fighter.kind in [Station.JELLY_KIND, Station.MINI_KIND]:
			bar.y = feet.y - fighter.height - (171 if fighter.kind == Station.JELLY_KIND else 100)
		draw_rect(Rect2(bar, Vector2(78, 11)), INK)
		draw_rect(Rect2(bar + Vector2(2, 2), Vector2(74.0 * fighter.hp / fighter.max_hp, 7)), GOLD)
		if fighter.boost_time > 0.0:
			_draw_boost(bar)
		if (speaker or night_stall) and fighter.pose == "warn":
			_windup_label(bar + Vector2(31, -5), windups)
		elif fighter.pose == "entry":
			_label("ELITE", bar + Vector2(7, -9), 22, GOLD)
		return
	var old_city := StationView.OldCityView.SHEETS.has(fighter.old_city)
	if StationView.PlazaKingpinView.applies(game.stage, fighter.kind, fighter._style):
		_draw_kingpin_bar(feet, fighter, windups)
		return
	var bar := feet + Vector2(-38, -201 if old_city else -187)
	if fighter.old_city == "pom":
		bar.y = feet.y - 116 - fighter.height
	draw_rect(Rect2(bar, Vector2(76, 11)), INK)
	draw_rect(Rect2(bar + Vector2(2, 2), Vector2(72.0 * fighter.hp / fighter.max_hp, 7)), Color("ff644b"))
	if fighter.boost_time > 0.0:
		_draw_boost(bar)
	if fighter.pose == "warn":
		_windup_label(bar + Vector2(31, -5), windups)


func _draw_boost(bar: Vector2) -> void:
	var x := bar.x + 84 if bar.x + 124 <= 1280 else bar.x - 42
	_label("強化", Vector2(x, bar.y + 12), 18, MINT)


func _draw_kingpin_bar(feet: Vector2, foe: Combat.Fighter, windups: Array[Vector2]) -> void:
	var origin := feet.round() - Vector2(80, 198)
	origin.x = clampf(origin.x, 8, 1112)
	draw_rect(Rect2(origin, Vector2(160, 13)), INK)
	draw_rect(Rect2(origin + Vector2(2, 2), Vector2(156, 9)), StationView.PlazaKingpinView.WINE)
	draw_rect(Rect2(origin + Vector2(2, 2), Vector2(156.0 * foe.hp / foe.max_hp, 9)), GOLD)
	_label("第一廣場扛霸子", origin + Vector2(3, -6), 22, GOLD)
	if foe.pose == "warn":
		_windup_label(origin + Vector2(73, -34), windups)


const POWER_PERCENT := roundi((Combat.POWER_SCALE - 1.0) * 100)
const SPECIAL_NAMES := {
	"power": "爆氣強化  攻擊 +%d%%  %d 秒" % [POWER_PERCENT, Combat.POWER_DURATION],
	"team": "全員出擊！", "ultimate": "中港路直直挵・究極版",
}
const SPECIAL_COLORS := [MINT, GOLD, Color("ff8550")]


func _draw_team_energy() -> void:
	var ready := game.can_special()
	var tier := _held_tier()
	draw_rect(Rect2(21, 94, 74, 24), INK)
	draw_rect(Rect2(25, 97, 22, 18), GOLD if ready else Color("b3bfca"))
	draw_string(font, Vector2(25, 112), "I", HORIZONTAL_ALIGNMENT_CENTER, 22, 17, INK)
	draw_string(font, Vector2(48, 112), "必殺", HORIZONTAL_ALIGNMENT_CENTER, 45, 16, Color.WHITE)
	for bar in 3:
		var x := 106 + bar * 82
		var hits := clampi(game.energy - bar * Combat.ENERGY_BAR, 0, Combat.ENERGY_BAR)
		draw_rect(Rect2(x, 94, 78, 24), INK)
		var tint: Color = SPECIAL_COLORS[bar] if hits == Combat.ENERGY_BAR else Color("64bcda")
		for i in Combat.ENERGY_BAR:
			draw_rect(Rect2(x + 4 + i * 9, 98, 8, 16), tint if i < hits else Color("354563"))
			if i < hits:
				draw_rect(Rect2(x + 4 + i * 9, 98, 8, 4), tint.lightened(0.5))
		if bar < tier:
			draw_rect(Rect2(x + 1, 95, 76, 22), Color.WHITE, false, 2)
	if tier > 0:
		var move := Input.get_vector("west", "east", "north", "south")
		var kind := game.special_kind(tier, move, game.hero.facing)
		var accent: Color = SPECIAL_COLORS[tier - 1]
		var prompt := "放開 I     %d 條    %s" % [tier, SPECIAL_NAMES[kind]]
		var width := maxf(406, font.get_string_size(prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 32)
		draw_rect(Rect2(640 - width / 2, 638, width, 60), INK)
		_center(prompt, 671, 23, accent)
		for i in 3:
			var x := 449 + i * 128
			var full := game.energy >= (i + 1) * Combat.ENERGY_BAR
			var progress := 1.0
			if i == 1:
				progress = minf(1.0, _special_hold / Combat.TEAM_HOLD)
			elif i == 2:
				progress = clampf(inverse_lerp(Combat.TEAM_HOLD, Combat.ULTIMATE_HOLD, _special_hold), 0, 1)
			draw_rect(Rect2(x, 682, 124, 6), Color("455471") if full else Color("292f43"))
			if full:
				draw_rect(Rect2(x, 682, 124 * progress, 6), SPECIAL_COLORS[i])
	elif game.super_time >= 0.0:
		UltimateFx.panel(self, font, game.super_time, game.super_impact_time())
		if not game.super_hits.is_empty():
			var contact := game.super_hits[0] - Vector2(roundf(camera_x) - _shake(), 0)
			UltimateFx.stamp(self, font, contact, game.super_time - game.super_impact_time())
	elif game.team_time >= 0.0:
		var slam := game.station == null and game.team_targets[0].hp == 0
		_center("滿貫全壘打！" if slam else SPECIAL_NAMES.team, 215, 48 if slam else 36, GOLD)
	elif ready and not paused and game.stage == 0 and game.station != null and game.station.segment_wave == 0 \
			and game.power_time <= 0.0 and game.noodle_time <= 0.0:
		draw_rect(Rect2(21, 122, 327, 28), Color("10152bf2"))
		draw_rect(Rect2(21, 122, 4, 28), GOLD)
		_label("點按 I  攻擊 +%d%%  %d 秒    長按選招" % [POWER_PERCENT, Combat.POWER_DURATION],
			Vector2(31, 143), 18, GOLD)


const RANK_COLORS := [Color("b3bfca"), Color("82ceff"), MINT, Color("c7ff68"),
	GOLD, Color("ffab54"), Color("ff7768"), Color("ff84dc")]


func _rating_summary() -> String:
	var rating := game.rating
	var summary := "本章最高連擊 %d    最高評級 %s %s" % [
		rating.best, rating.GRADES[rating.peak], rating.TITLES[rating.peak]]
	if game.is_chapter_end():
		summary += "    加成 +$%d" % rating.chapter_bonus()
	return summary


func _draw_rating() -> void:
	var rating := game.rating
	if game.state == "clear":
		var summary := _rating_summary()
		var width := font.get_string_size(summary, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		# Leave the cinema screen unobstructed, including the top of the clock.
		var corner := Vector2(1244, 116) if game.stage != 4 else Vector2(420 + width / 2, 232)
		draw_rect(Rect2(corner.x - width - 12, corner.y, width + 24, 46), Color("10152bf2"))
		_right(summary, corner.x, corner.y + 30, 18, GOLD)
		return
	# The hit clock drives the punch-in too, so pause and hit stop freeze both bars.
	var pulse := smoothstep(rating.HIT_WINDOW - 0.18, rating.HIT_WINDOW, rating.remaining)
	var accent: Color = RANK_COLORS[rating.rank]
	var grade: String = rating.GRADES[rating.rank]
	var size := 32 if grade.length() == 1 else 25
	draw_rect(Rect2(1060, 116, 196, 50), Color("10152bf2"))
	draw_rect(Rect2(1060, 116, 5, 50), accent)
	draw_string(font, Vector2(1066, 148 - roundf(pulse * 2)), grade,
		HORIZONTAL_ALIGNMENT_CENTER, 68, size, accent.lerp(Color.WHITE, pulse))
	draw_string(font, Vector2(1134, 146), rating.TITLES[rating.rank],
		HORIZONTAL_ALIGNMENT_CENTER, 114, 21, Color.WHITE)
	draw_rect(Rect2(1072, 155, 176, 5), Color("354563"))
	draw_rect(Rect2(1072, 155, roundf(176 * rating.progress()), 5), accent)
	if rating.hits > 0:
		var timer := rating.remaining / rating.HIT_WINDOW
		var tint := Color("ff7768") if timer < 0.25 else GOLD
		draw_rect(Rect2(930, 116, 124, 50), Color("10152bf2"))
		_right(str(rating.hits), 997, 148, 29 + roundi(pulse * 6), tint.lerp(Color.WHITE, pulse))
		_label("連擊", Vector2(1005, 146), 20)
		draw_rect(Rect2(938, 155, 108, 5), Color("354563"))
		draw_rect(Rect2(938, 155, roundf(108 * timer), 5), tint)


func _draw_ghost_dialogue() -> void:
	# Stage the exchange apart even when the last attack landed at point-blank range.
	draw_rect(Rect2(0, 0, 1280, 720), Color("090c2355"))
	var hero := Combat.Fighter.new(Vector2(432, 551), 1, 0, 1)
	HeroView.draw_hero(self, hero.pos, hero, elapsed)
	var t := _photo_exchange
	var pose := 6 if t < 0.55 else (7 if t < 1.5 else 8)
	var feet := Vector2(843, 551)
	draw_set_transform(feet, 0, Vector2(1, 0.16))
	draw_circle(Vector2.ZERO, 65, Color("15112699"))
	draw_set_transform(Vector2.ZERO)
	TunghaiView.draw(self, TunghaiView.GHOST, pose, feet, -1)
	draw_rect(Rect2(291, 91, 698, 100), Color("10152bf0"))
	draw_rect(Rect2(291, 91, 6, 100), MINT)
	if t < 0:
		_center("女鬼學姊　「末班車……還會來嗎？」", 130, 26)
		var choices := "2　直接通過"
		if game.has_ticket:
			choices = "1　妳是不是在等人？　　　" + choices
			TunghaiView.draw(self, TunghaiView.PROPS, 0, Vector2(640, 314), 1)
		_center(choices, 172, 24, GOLD)
	else:
		_center("阿豪　「妳是不是在等人？」", 130, 26, GOLD)
		if t >= 1.5:
			_center("女鬼學姊　「說好要一起回家的。」", 172, 24)
		var frame := 1 if t < 0.22 else 2
		if t >= 1.85:
			frame = 3 if t < 2.1 else (4 if t < 2.32 else 5)
		if t < 0.85 or t >= 1.85:
			TunghaiView.draw(self, TunghaiView.PROPS, frame, Vector2(640, 314), 1)


const BREAK_HINTS := {
	"air_kick": "跳躍 + K", "air_punch": "跳躍 + J",
	"charge": "J 蓄力拳", "spin_kick": "AA / DD + K",
}


func _draw_boss_break() -> void:
	if game.team_time >= 0.0 or game.super_time >= 0.0 or intro != null:
		return
	var weakness := game.boss_weakness()
	var stunned := game.boss_broken
	if not stunned and weakness.is_empty():
		return
	var label := "追擊！" if stunned else "中斷   " + str(BREAK_HINTS[weakness])
	var remaining := minf(1.0, game.boss_stun / Combat.BREAK_STUN) if stunned else game.break_window_left()
	var accent := GOLD if stunned else MINT
	var top := 88
	draw_rect(Rect2(510, top, 260, 38), Color("10152bec"))
	draw_rect(Rect2(510, top + 35, 260 * remaining, 3), accent)
	_center(label, top + 26, 23, accent)


func _boss_lane_hint() -> String:
	if game.stage == 18 and game.chapter_boss != null and game.chapter_boss.phase == "warn":
		match game.chapter_boss.move:
			"horn_charge": return "牛角衝撞 ↑↓ 換線"
			"counter": return "架防　停手"
	if game.market != null and game.market.move == "tornado" and game.market.phase in ["warn", "active"]:
		var danger := game.market.live_zone()
		if not danger.has_point(game.hero.pos):
			return "安全區"
		return "↑  換線" if game.hero.pos.y < danger.get_center().y else "↓  換線"
	var battle = game.executive if game.executive != null else game.chapter_boss
	if battle == null or battle.phase not in ["warn", "active"] or not battle.safe_lane.has_area():
		return ""
	var lane: Rect2 = battle.safe_lane
	if game.hero.pos.y < lane.position.y:
		return "↓  換線"
	if game.hero.pos.y >= lane.end.y and lane.end.y < 600.0:
		return "↑  換線"
	return "安全區"


func _hud() -> void:
	if game.state == "lost":
		if menu.page != "":
			return
		if paused:
			_overlay(Route.STOPS[game.stage])
		elif defeat_time < ContinueView.REVEAL:
			HeroFeedback.vitals(self, font, game, elapsed, _damage, _damage_age)
		else:
			ContinueView.draw(self, game, defeat_time, SHIP_ROOMS)
		return
	HeroFeedback.vitals(self, font, game, elapsed, _damage, _damage_age)
	var stop: Dictionary = Route.STOPS[game.stage]
	if game.ghost_room >= 0:
		_right("9-%d  %s" % [game.ghost_room + 1, SHIP_ROOMS[game.ghost_room]], 1251, 50, 30)
		_right("有去無回", 1251, 81, 20, GOLD)
	else:
		_right("%d-%d  %s" % [stop.chapter, stop.number, stop.name], 1251, 50, 30)
		_right(Route.TITLES[stop.chapter - 1], 1251, 81, 20, GOLD)
	if quiet:
		_right("M  靜音中", 1251, 109, 17, MINT)
	_draw_team_energy()
	if _basket_gain_time > 0.0:
		_label("+%d HP" % _basket_gain, Vector2(108, 202), 22, MINT)
	if game.started and game.state in ["fight", "clear"]:
		_draw_rating()
	if game.power_time > 0.0 and game.state == "fight":
		var seconds := SpecialChargeFx.power_seconds(game.power_time)
		var accent := Color.WHITE if seconds == 1 else MINT
		var width := 190 if game.noodle_time > 0.0 else 327
		draw_rect(Rect2(21, 122, 327, 29), INK)
		draw_rect(Rect2(21, 122, 43, 29), accent)
		draw_string(font, Vector2(25, 145), str(seconds), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, INK)
		draw_string(font, Vector2(44, 143), "秒", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
		_label("爆氣 攻擊 +%d%%" % POWER_PERCENT, Vector2(70, 142), 18, MINT)
		draw_rect(Rect2(21, 147, width, 4), Color("31516a"))
		draw_rect(Rect2(21, 147, width * game.power_time / Combat.POWER_DURATION, 4), accent)
		if game.noodle_time > 0.0:
			_right("炒麵 +%d  %d 秒" % [Combat.NOODLE_BONUS, ceili(game.noodle_time)], 340, 143, 18, GOLD)
	elif game.noodle_time > 0.0:
		_label("東泉加辣炒麵  攻擊 +%d  %d 秒" % [Combat.NOODLE_BONUS, ceili(game.noodle_time)],
			Vector2(24, 144), 20, GOLD)
	if game.traffic != null:
		var queue := game.traffic
		draw_rect(Rect2(425, 22, 430, 64), INK)
		var message := "GO  →"
		if queue.passed < queue.cars.size():
			var arrow := "↓" if queue.safe_y() > 600.0 else "↑"
			message = "車陣  %d / %d     %s 換線     → 往右前進" % [queue.passed + 1, queue.cars.size(), arrow]
			draw_rect(Rect2(425, 81, 430 * (1.0 - queue.warning / Traffic.WARN), 5), Color("ff7860"))
		_center(message, 63, 25, MINT)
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
		if game.stage == 12:
			var swan := game.chapter_boss
			phase_label = "  •  暴走" if angry else ""
			if swan.phase == "warn" and swan.move == "wing_guard":
				phase_label = "  •  護幼  連打兩次中斷" if swan.guard_hits == 0 else "  •  護幼  再打一次"
		if game.chapter_boss != null and game.chapter_boss.chapter == 8:
			phase_label = "  •  %d / 3" % game.chapter_boss.tier
		if game.stage == Route.WUQI and game.chapter_boss != null:
			var callout := game.chapter_boss.coast_call()
			if not callout.is_empty():
				if game.boss_weakness().is_empty():
					_center(callout, 112, 23, GOLD)
				else:
					phase_label += "  •  " + callout
		var hint := _boss_lane_hint()
		if not hint.is_empty():
			phase_label += "  •  " + hint
		var boss_name: String = Route.FATHER_NAME if game.executive != null and game.executive.father else stop.boss
		if game.ghost_room >= 0:
			boss_name = game.ghost_enemy.title
			phase_label = ""
			if not game.ghost_enemy.hint.is_empty() and game.state == "fight":
				draw_rect(Rect2(305, 156, 670, 44), INK)
				_center(game.ghost_enemy.hint, 187, 23, GOLD)
		elif game.stage == Route.FINAL_STAGE:
			boss_name = Route.PORT_BOSSES[game.chapter_boss.tier - 1]
		_center(boss_name + phase_label, 46, 26, GOLD if angry else Color.WHITE)
		_draw_boss_break()
		draw_rect(Rect2(420, 60, 440, 22), INK)
		draw_rect(Rect2(425, 65, 430.0 * boss.hp / boss.max_hp, 12), Color("ff5531") if angry else GOLD)
	# The checkpoint is immediate. Reveal the exit and reward on the visible hit.
	var pending_clear := game.station != null and game.state == "clear" and station_view.pending_guardian_contact()
	if game.station != null:
		_draw_station_progress(pending_clear)
	var supplies := PackedStringArray()
	if game.supply_attack_scale > 1.0:
		supplies.append("攻擊+20%")
	if game.supply_damage_scale < 1.0:
		supplies.append("減傷20%")
	if not supplies.is_empty() or game.is_assisted():
		draw_rect(Rect2(21, 152, 327, 25), Color("10152be8"))
		if not supplies.is_empty():
			_label("補給 " + " / ".join(supplies), Vector2(29, 171), 16, MINT)
		if game.is_assisted():
			_right("援助 減傷15%", 340, 171, 16, GOLD)
	if game.team_time >= 0.0 or game.super_time >= 0.0 or _special_hold >= 0.0:
		if paused:
			_overlay(stop)
		return
	var guardian_active := game.station != null and Station.has_segments(game.stage) and game.station.active and game.station.cleared == game.station.waves.size() - 1
	if street_reward_time > 0.0 and not guardian_active and not pending_clear:
		draw_rect(Rect2(505, 98, 270, 26), Color("10152be8"))
		_center(street_reward, 119, 19, MINT)
	if not game.started:
		_center("WASD / 方向鍵  移動    AA / DD  衝刺    J  拳 / 長按蓄力    K  踢    L  抓取    空白鍵  跳躍    Shift  防禦    I  必殺 / 長按選招    P  暫停看故事    M  靜音", 696, 20)
	elif game.carrying_parcel:
		draw_rect(Rect2(385, 661, 510, 44), INK)
		_center("L  投出      ↓ L  放下      ↓ J  揮箱      ↓ K  踢箱", 691, 22, GOLD)
	elif game.grabbed != null:
		var shield_hint := "正面防守中" if game.grab_shield else "Shift  盾牌"
		var accent := MINT if game.grab_shield else GOLD
		draw_rect(Rect2(310, 654, 660, 52), INK)
		_center("J  膝撞      K  踹飛      L  摔投      反方向 + L  背摔      " + shield_hint, 686, 21, accent)
		draw_rect(Rect2(314, 697, 652 * game.grab_remaining / Combat.GRAB_TIME, 5), accent)
	elif game.dodge_counter_time > 0.0:
		var center := clampf(game.hero.pos.x - roundf(camera_x), 110, 1170)
		var y := HeroFeedback.above_heart(game, game.hero.pos.y - 245, 22)
		var left := center - 85
		draw_rect(Rect2(left - 4, y - 28, 178, 43), Color("11142bea"))
		_label("完美閃避", Vector2(left + 3, y - 2), 21, MINT)
		_label("J  K  L", Vector2(left + 104, y - 2), 19, GOLD)
		draw_rect(Rect2(left, y + 6, 170, 4), Color("39506a"))
		draw_rect(Rect2(left, y + 6, 170 * game.dodge_counter_time / Combat.DODGE_COUNTER_TIME, 4), MINT)
	elif game.guard_flash > 0.0 or game.counter_time > 0.0:
		var point := game.hero.pos - Vector2(roundf(camera_x) - _shake(), 86)
		var side := game.hero.facing
		var accent := GOLD if game.perfect_guard else MINT
		var age := clampf(1.0 - game.guard_flash / Combat.GUARD_FLASH_TIME, 0.0, 1.0)
		for i in range(-3, 4):
			var ray := Vector2(side, i * 0.48).normalized()
			var start := point + Vector2(side * 48, 0) + ray * (5 + 32 * age)
			draw_line(start, start + ray * (22 - 17 * age), Color(accent, 1.0 - age), 3)
		if game.perfect_guard or game.counter_time > 0.0:
			var y := HeroFeedback.above_heart(game, point.y - 127, 12)
			_label("完美防禦", Vector2(clampf(point.x - 45, 12, 1168), y - age * 14), 23, GOLD)
	elif game.hero.pose == "guard":
		var hint := "按住防禦      放開後連按兩次 ← 或 → 衝刺" if _touch.visible else "按住 Shift 防禦      放開後按 AA / DD 左右衝刺"
		_center(hint, 696, 20, MINT)
	elif game.station == null and game.state in ["clear", "rest"] and not shopping:
		var destination: String = SHIP_ROOMS[game.ghost_room + 1] if game.ghost_room >= 0 else Route.STOPS[Route.next_stage(game.stage)].name
		_right("往%s  →" % destination, 1250 + sin(elapsed * 6) * 9, 221, 29, GOLD)
	var cleared_line := _cleared_boss_line()
	if not cleared_line.is_empty() and not paused:
		_draw_boss_line(cleared_line)
	if game.state == "rest" and not shopping:
		var rest_hint := "靠近單車按 E 買小吃，或直接往右前進"
		if game.stage == 26:
			rest_hint = "靠近補給箱按 E 買小吃，或直接往右前進"
		if _near_river_bench():
			rest_hint = "E  看紀念圖　 →  繼續" if race_won else "E  看底片　 →  繼續"
		_center(rest_hint, 694, 22)
	var calling := game.executive != null and game.executive.phase == "call"
	var opening := game.ghost_room < 0 and visit_time < 4.0 and (game.stage != Traffic.STAGE or game.traffic != null)
	if game.station != null and Station.has_segments(game.stage) and game.station.cleared > 0:
		opening = false
	var thinking := game.state == "rest" and visit_time >= 4.0 and visit_time < 10.0 and not _near_river_bench()
	if not shopping and not paused and game.boss_stun <= 0.0 and game.state not in ["won", "lost", "clear"] and (opening or calling or thinking):
		var line := "阿豪　「%s」" % _route_thought() if thinking else _stop_line()
		if calling:
			line = "少爺：爸！快來救我！"
		var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var top := 242 if thinking else 126
		draw_rect(Rect2(620 - width / 2, top, width + 40, 44), Color("10152bdf"))
		draw_rect(Rect2(620 - width / 2, top, 5, 44), MINT)
		_center(line, top + 30, 22)
	if shopping and not paused:
		_draw_shop()
	if paused:
		_overlay(stop)
	elif game.state == "won":
		EndingView.fade_out_battle(self, ending_time)


func _draw_boss_line(line: String) -> void:
	var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 40
	draw_rect(Rect2(roundf(640 - width / 2), 177, width, 44), Color("10152be8"))
	_center(line, 207, 23, MINT)


func _route_thought() -> String:
	var stop: Dictionary = Route.STOPS[game.stage]
	if (game.stage in [1, 2] and game.has_plaza_shadow) \
			or (game.stage in [4, 5] and game.has_movie) \
			or (game.stage in [Route.BRIDGE_STAGE, 18] and game.has_photo):
		return stop.clue_thought
	return stop.thought


func _cleared_boss_line() -> String:
	if game.state != "clear" or game.ghost_room >= 0 or game.stage == Route.FINAL_STAGE:
		return ""
	if finish != null and finish.time < BossFinish.LAND:
		return ""
	if game.stage == Route.DADU_PEAK and not game.has_ship_shadow:
		return ""
	if game.stage == Route.WUQI and not game.has_wuqi_warning:
		return ""
	var stop: Dictionary = Route.STOPS[game.stage]
	return stop.clear_line if stop.type == "boss" else ""


func _stop_line() -> String:
	if game.stage == 2 and game.has_plaza_shadow:
		return "攤主：你也見到船影？阿凱追貨車去第二市場了！"
	if game.stage == 5 and game.has_movie:
		return "阿豪：銀幕上阿凱身後那座鐘，就在科博館！"
	if game.stage == Route.FINAL_STAGE:
		return "阿豪：叩、叩。我在這啦！換我來接你了！"
	return Route.STOPS[game.stage].line


func _old_city_notice() -> String:
	match game.station.port_phase:
		"door": return "第 37 號車廂……"
		"case": return "箱子裡有本簿子！"
		"manifest", "farewell": return "第 37 號乘客：看這一頁。你們兩個都在。"
		"badge": return "少爺掉了識別證！"
		"flee": return "少爺：爸！等等我！"
		"pickup": return Route.STOPS[game.stage].clear_line
	if game.stage == Station.CHAOMA_STOP and game.station.ticket_time > 0.0:
		return Route.STOPS[Station.CHAOMA_STOP].clear_line
	if game.station.phone_phase == "call":
		return "喂？燈塔閃第四下就出貨。"
	if game.state == "clear":
		match game.stage:
			0, 7, 10, 16, 19, 22: return Route.STOPS[game.stage].clear_line
			Route.BRIDGE_STAGE:
				return "收到泛黃合照。兩人笑得好開心。" if game.has_photo else Route.STOPS[Route.BRIDGE_STAGE].clear_line
			1: return "霓虹燈熄了，玻璃映出一艘船。廣場上哪來的船？" if game.has_plaza_shadow else "E  回看玻璃上的倒影"
			4: return "銀幕亮了。黑白電影裡，阿凱站在一座大鐘下。" if game.has_movie else "E  回看黑白電影"
			Station.MUSEUM_PLAZA_STOP: return "鐘停了，館裡傳來低吼……"
		return ""
	if game.street_events.hint != "":
		return game.street_events.hint
	if not game.station.active:
		return ""
	for foe in game.enemies:
		if foe.district < 0:
			continue
		if foe.pose == "entry":
			return DistrictGuardians.line(game.stage)
		if foe.pose == "warn":
			var hint := DistrictGuardians.hint(foe.street_move)
			if not hint.is_empty():
				return hint
		if foe.district == Station.DADU_STOP:
			var warning := StreetEnemiesView.jelly_notice(game.enemies, false)
			if not warning.is_empty():
				return warning
			if game.hero.frost_time > 0.0:
				return "腳步結冰　移動變慢"
		return ""
	if game.stage == Station.DADU_STOP:
		return StreetEnemiesView.jelly_notice(game.enemies)
	var names := PackedStringArray()
	for foe in game.enemies:
		if foe.guardian:
			if foe.pose == "entry":
				return {1: "跟不上，就讓開！", 4: "這攤我顧的啦！", 28: "差一秒都不行。"}[game.stage]
			if foe.pose == "warn":
				match foe.street_move:
					"rhythm", "finale": return "節奏連擊　上下換線"
					"sonic": return "音波震盪　退後"
					"cart": return "攤車突進　上下換線"
					"flip": return "翻桌　退後"
					"gears", "gear_finish": return "齒輪連擊　上下換線"
					"summon": return "機關召喚　留意報時木人"
			if foe.street_move == "brake" and foe.pose == "idle":
				return "煞車！退後"
			return ""
		if foe.porter:
			if foe.pose == "entry":
				return "這裡的貨，都得過我這關！"
			if foe.pose == "warn":
				if foe.street_move == "loader":
					return "包裹連投　上下換線"
				return "回頭衝撞！" if foe.rush_return else "推車衝撞　蓄力拳打斷"
			return ""
		if foe.kind == Station.PASSENGER_KIND:
			return "第 37 號乘客　俯衝！上下閃開" if foe.pose == "warn" else "第 37 號乘客"
		if foe.kind == Station.SON_KIND:
			return "七期超跑少爺・改　飛踢！上下閃開" if foe.pose == "warn" else "七期超跑少爺・改"
		if foe.kind == Station.GUARDIAN_KIND:
			if foe.street_move == "hush" and foe.pose in ["warn", "throw"]:
				return "噓！飛書反擊　↑↓ 換線"
			return "蓋夏圖書館守護者　噪音值 %d%%" % roundi(100.0 * game.station.noise / Station.NOISE_LIMIT)
		if foe.kind == Station.KIOSK_KIND:
			if foe.pose == "warn":
				return "怨念掛號機　衝撞！上下閃開" if foe.street_move == "ram" else "怨念掛號機　甩紙帶！退後"
			return "午夜零號診間　怨念掛號機"
		if foe.kind == Station.GHOST_KIND:
			if foe.pose == "warn":
				return "女鬼學姊　飛撲！上下閃開" if foe.street_move == "float_dash" else "女鬼學姊　橫掃！退後"
			return "女鬼學姊"
		match foe.old_city:
			"ghost_driver":
				if foe.pose == "warn":
					return "幽靈末班車司機　遞票！退後" if foe.street_move == "ticket" else "幽靈末班車司機　突進！上下閃開"
			"driver":
				if foe.pose == "entry" or game.enemies.any(func(other): return other.kind == Station.CART_KIND):
					return "白牌車阿財　小心來車！"
				return "白牌車阿財"
			"dancer":
				return "霓虹舞王　打破音箱，打斷節奏！" if foe._style == "dash" else "霓虹舞王　節奏中斷！"
			"midnight":
				if foe.pose == "warn":
					return "午夜放映師　換片！快轉衝刺" if foe.street_move == "dash" else "午夜放映師　換片！膠卷橫掃"
				return "午夜放映師"
			"general":
				if foe.pose == "warn":
					return "水運機關大將　報時！跳起避震" if foe.street_move == "container" else "水運機關大將　重拳！"
				return "水運機關大將"
			"queen":
				if foe.mirror_active:
					return "午夜櫥窗女王　鏡像攻擊！上下移動閃避"
				return "音樂鐘響　午夜櫥窗女王"
			"mannequin": names.append("櫥窗假人")
			"madam":
				if foe.pose == "warn":
					return "七期建商夫人　揮包！退開閃避"
				names.append("七期建商夫人")
			"guard":
				if foe.pose == "warn":
					return "保鑣　肩撞！上下移動閃避" if foe.street_move == "shoulder" else "保鑣　直拳！"
				names.append("保鑣")
			"pom":
				if foe.pose == "warn":
					return "博美犬　飛撲！上下移動閃避"
				names.append("博美犬")
			"chef": names.append("蛇肉攤老闆")
			"ghost": names.append("幽靈放映師")
			"commuter": names.append("趕車上班族")
			"tourist": names.append("迷路觀光客")
	return "　／　".join(names)


func _draw_phone_call(line: String) -> void:
	var left := roundf(camera_x) - _shake()
	var feet := station_view.draw_phone(self, game.station, left, game.hero.pos.x - left)
	if line.is_empty():
		return
	var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 40
	var corner := Vector2(clampf(feet.x - width / 2, 12, 1268 - width), feet.y - 264).round()
	var box := Rect2(corner, Vector2(width, 48))
	draw_rect(box, Color("121528ed"))
	draw_rect(box, GOLD, false, 2)
	_label(line, corner + Vector2(20, 32), 22, Color("fff4d4"))


func _draw_station_route(current: int, total: int, pending_clear: bool) -> void:
	var section := Station.segment_index(game.stage, current - 1)
	var title: String = Station.SEGMENT_NAMES[game.stage][section]
	var landmark: String = "出口" if game.state == "clear" and not pending_clear else game.station.waves[current - 1].landmark
	draw_rect(Rect2(368, 19, 544, 74), Color("10152be8"))
	var location := title if title == landmark else "%s    /    %s" % [title, landmark]
	var line := "%s       %02d / %02d" % [location, current, total]
	if game.stage == 0 and game.station.segment_left == Station.START_X and game.started:
		line += "      行李 %d/3" % game.luggage_count()
	_center(line, 49, 22, GOLD)
	var cleared := game.station.cleared - int(pending_clear)
	# Preserve the 12-wave strip. Round the edges independently so 13–15 bars fit too.
	var step := 492.0 / total
	for i in total:
		var start := roundi(i * step)
		var x := 388 + start + Station.segment_index(game.stage, i) * 5
		var width := roundi((i + 1) * step) - start - 5
		var color := MINT if i < cleared else (GOLD if i == current - 1 else Color("546173"))
		draw_rect(Rect2(x, 67, width, 7), color)
	for foe in game.enemies:
		if foe.porter or foe.guardian:
			draw_rect(Rect2(410, 99, 460, 59), INK)
			_center("%s     %d / %d" % [game.station.waves.back().intro, foe.hp, foe.max_hp], 124, 20, GOLD)
			draw_rect(Rect2(425, 136, 430, 10), Color("546173"))
			draw_rect(Rect2(425, 136, 430.0 * foe.hp / foe.max_hp, 10), Color("ff6445"))
			break


func _draw_station_progress(pending_clear: bool) -> void:
	var progress := game.station
	var total: int = progress.waves.size()
	var current := mini(progress.cleared + 1, total)
	if Station.has_segments(game.stage):
		_draw_station_route(current, total, pending_clear)
		if pending_clear:
			return
	else:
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
	# The special title occupies the street hint row during the cinematic.
	if game.team_time >= 0.0 or game.super_time >= 0.0:
		return
	if game.stage == Station.CHAOMA_STOP and progress.ticket_time >= 1.0:
		var frame := 0 if progress.ticket_time < 1.55 else (1 if progress.ticket_time < 1.83 else 2)
		TunghaiView.draw(self, TunghaiView.PROPS, frame, Vector2(640, 298), 1)
	elif game.stage == 16 and game.state == "clear":
		TunghaiView.draw(self, TunghaiView.PROPS, 6, Vector2(640, 277), 1)
	var notice := _old_city_notice()
	if progress.phone_phase != "":
		_draw_phone_call(notice)
		return
	if not notice.is_empty():
		var width_px := font.get_string_size(notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 40
		var center := 420 if game.stage == 4 and game.state == "clear" else 640
		var left := roundf(center - width_px / 2)
		draw_rect(Rect2(left, 181, width_px, 44), Color("10152be8"))
		_label(notice, Vector2(left + 20, 211), 22, MINT if game.state == "clear" else GOLD)
	elif progress.active and not progress.waves[progress.cleared].get("guardian", false):
		var intro: String = progress.waves[progress.cleared].get("intro", "")
		if not intro.is_empty() and game.enemies.size() == 1 and not game.enemies[0].porter and not game.enemies[0].guardian:
			_center(intro, 215, 24, GOLD)
	if progress.rear_pending:
		var from_left := progress.rear_from_left(game.hero.pos.x)
		var notice_x := 24 if from_left else 1130
		draw_rect(Rect2(notice_x, 181, 126, 40), Color("10152be8"))
		draw_rect(Rect2(notice_x, 181, 5, 40), GOLD)
		_label("背後增援" if from_left else "前方增援", Vector2(notice_x + 16, 209), 23, GOLD)
	if game.state == "clear" or (progress.cleared > 0 and not progress.active):
		var x := 1020.0 + roundf(sin(elapsed * 9.0) * 8)
		var lit := Color.WHITE if int(elapsed * 6) % 2 == 0 else GOLD
		var top := 330 if game.stage == 4 and game.state == "clear" else 175
		draw_rect(Rect2(x - 12, top, 224, 89), Color("10152be8"))
		_label("GO  →", Vector2(x + 14, top + 49), 44, lit)
		var destination: String = Route.STOPS[Route.next_stage(game.stage)].name if game.state == "clear" else progress.waves[progress.cleared].landmark
		_label(destination, Vector2(x + 17, top + 76), 20, GOLD)


func _right(value: String, x: float, y: float, size: int, color := Color.WHITE) -> void:
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_label(value, Vector2(roundf(x - width), y), size, color)

func _draw_route(stop: Dictionary) -> void:
	_center("第 %d 章    %s     /     %s" % [stop.chapter, Route.TITLES[stop.chapter - 1], stop.name], 177, 28)
	var cleared_line := _cleared_boss_line()
	_center(_stop_line(), 226, 22)
	_center("阿豪　「%s」" % _route_thought() if cleared_line.is_empty() else cleared_line, 269, 24, MINT)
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


func _overlay(stop: Dictionary) -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("090c23c8"))
	_center("中港直直挵", 203 if game.ghost_room >= 0 else 117, 54, GOLD)
	if game.ghost_room >= 0:
		_center("第 9 章    有去無回     /     " + SHIP_ROOMS[game.ghost_room], 263, 28)
		_center("  →  ".join(SHIP_ROOMS), 345, 23, MINT)
	else:
		_draw_route(stop)
	_draw_volume_menu()
	_center("P  繼續      M  %s      R  從車站重玩" % ("解除靜音" if quiet else "靜音"), 635, 22, MINT)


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
