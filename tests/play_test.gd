extends SceneTree

const TrafficTactics = preload("res://tests/traffic_tactics.gd")
const ChapterBossTactics = preload("res://tests/chapter_boss_tactics.gd")
const ExecutiveTactics = preload("res://tests/executive_tactics.gd")
const MuseumTactics = preload("res://tests/museum_tactics.gd")

const ENDINGS := ["port", "ghost", "true"]
const EndingView = preload("res://ending_view.gd")
const Route = preload("res://route.gd")
const Station = preload("res://station.gd")
const MITSUKOSHI := 10
const MUSEUM_PLAZA := 28
const OUTLET := 29
# Expected waves, defeated foes (including rear arrivals), and cash (including elites).
const STREET_RESULTS := {
	0: {"waves": 12, "foes": 35, "cash": 390},
	1: {"waves": 12, "foes": 35, "cash": 390},
	4: {"waves": 12, "foes": 36, "cash": 390},
	MUSEUM_PLAZA: {"waves": 12, "foes": 35, "cash": 390},
	7: {"waves": 12, "foes": 39, "cash": 455},
	MITSUKOSHI: {"waves": 13, "foes": 42, "cash": 533},
	13: {"waves": 14, "foes": 54, "cash": 533},
	16: {"waves": 14, "foes": 56, "cash": 533},
	Route.BRIDGE_STAGE: {"waves": 1, "foes": 0, "cash": 0},
	19: {"waves": 15, "foes": 63, "cash": 611},
	22: {"waves": 15, "foes": 63, "cash": 611},
	OUTLET: {"waves": 15, "foes": 61, "cash": 546},
	25: {"waves": 15, "foes": 61, "cash": 611},
}
const RETRY_STREETS := [MUSEUM_PLAZA, MITSUKOSHI, OUTLET]
const LOCAL_ENEMIES := {
	1: ["pulse", "dancer", "kingpin"],
	4: ["stall", "chef", "ghost", "midnight"],
	MUSEUM_PLAZA: ["mummy", "general"],
	7: ["loader", "queen", "mannequin", "captain"],
	MITSUKOSHI: ["patrol", "pom", "skater", "madam", "guard", "boutique"],
	13: ["tow", "ghost_driver", "conductor"],
	16: ["gurney", "paper", "nurse"],
	Route.BRIDGE_STAGE: ["float_dash"],
	19: ["courier", "pearl", "jelly"],
	22: ["broadcast", "chief"],
	OUTLET: ["shopper", "skater", "dive", "shopper_king"],
	25: ["container", "flying_kick", "foreman"],
}
const STOP_AUDIO_KEYS := {
	0: "station", 1: "plaza", 2: "river", 3: "market", 4: "night_market", 5: "park",
	MUSEUM_PLAZA: "museum_plaza", 6: "museum",
	7: "sogo", 8: "dinghe", 9: "executive",
	MITSUKOSHI: "mitsukoshi", 11: "top_city", 12: "skater",
	13: "chaoma", 14: "chaoma_crossing", 15: "mechanic",
	16: "chengching", 17: "veterans", Route.BRIDGE_STAGE: "tunghai_market", 18: "boxer",
	19: "tunghai_market", 20: "metropolitan", 21: "wind_spirit",
	22: "providence", 23: "shalu", 24: "captain",
	OUTLET: "outlet", 25: "port_gate", 26: "warehouse", Route.FINAL_STAGE: "crane",
}
const DAYTIME_STREETS := [0, 1, MUSEUM_PLAZA, 13, 16, 22]
const AUDIO_PATH := "res://assets/audio/"
const BOSS_SCORE := AUDIO_PATH + "peritune/rapid5.ogg"
const FIGHT_KEYS := [KEY_A, KEY_D, KEY_W, KEY_S, KEY_K, KEY_SPACE, KEY_I]

var failures := 0
var previous_lineups: Dictionary = {}

func _initialize() -> void:
	call_deferred("_run")

func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _expect(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		push_error(message)
	return condition

func _tap(code: Key) -> void:
	_key(code, true)
	await physics_frame
	await physics_frame
	_key(code, false)
	await physics_frame

func _right_until(game: RefCounted, stage: int) -> bool:
	_key(KEY_D, true)
	for i in 360:
		await physics_frame
		if game.stage == stage:
			break
	_key(KEY_D, false)
	return _expect(game.stage == stage, "right exit reaches stage %d (was %d)" % [stage, game.stage])

func _walk_to_stall(game: RefCounted) -> void:
	_key(KEY_D, true)
	for i in 120:
		await physics_frame
		if game.hero.pos.x >= 800:
			break
	_key(KEY_D, false)

func _expect_track(player: AudioStreamPlayer, expected: String, label: String, synchronized := false) -> void:
	var track := player.stream
	if synchronized:
		var score := track as AudioStreamSynchronized
		track = score.get_sync_stream(0) if score != null and score.stream_count > 0 else null
	var actual := track.resource_path if track != null else ""
	_expect(player.playing and actual == expected, "%s plays %s (was %s)" % [label, expected, actual])

func _expect_stop_audio(main: Node, stage: int, label: String) -> void:
	var music := main.sound.get_node("Music") as AudioStreamPlayer
	var ambience := main.sound.get_node("Ambience") as AudioStreamPlayer
	var key: String = STOP_AUDIO_KEYS[stage]
	_expect_track(ambience, AUDIO_PATH + key + "_ambience.ogg", label)
	match Route.STOPS[stage].type:
		"rest":
			_expect_track(music, AUDIO_PATH + "peritune/chinatown.ogg", label)
		"boss":
			_expect_track(music, AUDIO_PATH + key + "_intro.ogg", label)
		"fight":
			var score := "battle_fun" if stage in DAYTIME_STREETS else "cyberpunk_city"
			_expect_track(music, AUDIO_PATH + "peritune/" + score + ".ogg", label, true)

func _luggage_reward(game: RefCounted) -> int:
	return 60 if game.luggage_count() == 3 else 0


func _play(main: Node) -> bool:
	var game = main.game
	_key(KEY_D, true)
	for i in 8:
		await physics_frame
	_expect(game.hero.pos.x > 300, "D moves hero")
	_expect_stop_audio(main, 0, "station after the first input")
	_key(KEY_P, true)
	await physics_frame
	await physics_frame
	_key(KEY_P, false)
	var here: Vector2 = game.hero.pos
	var tracked_time: float = game.station.elapsed
	await physics_frame
	_expect(main.paused and here == game.hero.pos and game.station.elapsed == tracked_time,
		"pause freezes both movement and the station clock")
	_key(KEY_D, false)
	_key(KEY_P, true)
	await physics_frame
	await physics_frame
	_key(KEY_P, false)
	await _fight(game, false, 3, true)
	if not _expect(game.station.cleared == 3 and game.luggage_count() == 3 and game.cash == 160,
			"collecting three bags adds $60 to the first segment's $100"):
		return false
	var checkpoint_hp: int = game.hero.hp
	_key(KEY_D, true)
	for frame in 300:
		await physics_frame
		if game.station.active:
			break
	_key(KEY_D, false)
	if not await _wait_for_defeat(game):
		return false
	await _tap(KEY_C)
	if not _expect(game.state == "fight" and game.station.cleared == 3 and game.cash == 160
			and game.luggage_count() == 3 and game.hero.hp == maxi(checkpoint_hp, 70),
			"C resumes at wave four with the luggage reward and checkpoint health floor"):
		return false
	await _fight(game, false)
	if not _expect(game.state == "clear" and game.station.cleared == 12, "fighting clears all twelve station waves"):
		return false
	var river_cash := 390 + 60 + 390
	_key(KEY_RIGHT, true)
	for i in 300:
		await physics_frame
		if game.stage == 1:
			break
	_key(KEY_RIGHT, false)
	_expect(game.stage == 1, "right arrow enters plaza")
	await _fight(game, false)
	_expect(game.state == "clear" and game.station.cleared == 12, "advancing and fighting clear all twelve plaza waves")
	await _right_until(game, 2)
	await _tap(KEY_E)
	_expect(not main.shopping, "river interaction requires proximity")
	await _walk_to_stall(game)
	await _tap(KEY_E)
	_expect(main.shopping, "E opens river menu")
	await _tap(KEY_P)
	_expect(main.shopping and main.paused, "P pauses while preserving the open shop")
	await _tap(KEY_M)
	_expect(main.quiet, "M mutes while paused")
	await _tap(KEY_M)
	_expect(not main.quiet, "M unmutes")
	await _tap(KEY_P)
	_expect(main.shopping and not main.paused, "P resumes shopping")
	var river_pos: Vector2 = game.hero.pos
	var shopping_time: float = main.run_time
	await _tap(KEY_D)
	_expect(game.hero.pos == river_pos, "shop blocks movement")
	_expect(main.run_time > shopping_time, "shopping counts toward the clear clock")
	await _tap(KEY_2)
	await _tap(KEY_3)
	_expect(game.cash == river_cash - 560 and game.attack_bonus == 3 and game.hero.max_hp == 115, "buy two upgrades")
	await _tap(KEY_3)
	_expect(game.cash == river_cash - 560 and game.attack_bonus == 3, "repeat purchase rejected")
	await _tap(KEY_ESCAPE)
	_expect(not main.shopping and not main.paused, "escape closes shop")
	await _right_until(game, 3)
	var market_entry_time: float = main.run_time
	for i in 1800:
		await physics_frame
		if game.state == "lost":
			break
	_expect(game.state == "lost", "boss punishes idle hero")
	await _tap(KEY_C)
	_expect(absf(main.run_time - market_entry_time) < 0.1, "C preserves the time through market entry")
	if not _expect(game.state == "fight" and game.stage == 3 and game.cash == river_cash - 560
			and game.attack_bonus == 3 and game.hero.hp == 115 and game.enemies[0].hp == 510,
			"C immediately restarts the market with purchases intact"):
		return false
	for i in 1800:
		await physics_frame
		if game.state == "lost":
			break
	await _tap(KEY_B)
	_expect(absf(main.run_time - market_entry_time) < 0.1, "B discards only the boss attempt and retains previous shopping")
	_expect(game.state == "rest" and game.cash == river_cash and game.attack_bonus == 0, "B returns to the river and restores the pre-purchase wallet")
	await _walk_to_stall(game)
	await _tap(KEY_E)
	await _tap(KEY_2)
	await _tap(KEY_3)
	await _tap(KEY_E)
	await _right_until(game, 3)
	var second_market_entry_time: float = main.run_time
	_expect(second_market_entry_time > market_entry_time + 2.0, "returning to the stall and shopping again count")
	for i in 1800:
		await physics_frame
		if game.state == "lost":
			break
	if not _expect(game.state == "lost", "third idle attempt loses at the market"):
		return false
	await _tap(KEY_E)
	_expect(absf(main.run_time - second_market_entry_time) < 0.1, "E excludes the failed boss attempt from the clear clock")
	if not _expect(game.state == "fight" and game.boss_assisted and game.hero.hp == 115,
			"E accepts the boss aid offer and retries immediately"):
		return false
	await _fight(game, true)
	_expect(game.state == "clear" and not game.boss_assisted, "the upgraded player defeats the market boss and aid ends")
	_key(KEY_J, true)
	_key(KEY_A, true)
	_key(KEY_D, true)
	_key(KEY_R, true)
	await physics_frame
	await physics_frame
	_key(KEY_R, false)
	_key(KEY_J, false)
	await _tap(KEY_DOWN)
	_key(KEY_J, true)
	for i in 10:
		await physics_frame
	_expect(game.started and game.stage == 0 and game.attack_count == 0, "confirmed restart")
	var origin: Vector2 = game.hero.pos
	_key(KEY_J, false)
	for i in 4:
		await physics_frame
	_key(KEY_A, false)
	for i in 4:
		await physics_frame
	_expect(game.hero.pos == origin and game.attack_count == 0, "opposite directions require release")
	_key(KEY_D, false)
	for i in 3:
		await physics_frame
	main.hit_stop = 0.033
	_key(KEY_SPACE, true)
	await physics_frame
	_key(KEY_SPACE, false)
	for i in 5:
		await physics_frame
	_expect(game.hero.height > 0, "jump tap survives hitstop")
	_key(KEY_K, true)
	for i in 14:
		await physics_frame
	main.hit_stop = 0.033
	_key(KEY_J, true)
	await physics_frame
	_key(KEY_J, false)
	var punched := false
	for i in 19:
		await physics_frame
		if game.hero.pose == "punch":
			punched = true
	_key(KEY_K, false)
	_expect(punched, "fresh punch overrides held kick")
	return true

func _first_street_hit(game: RefCounted) -> int:
	_key(KEY_D, true)
	for frame in 160:
		await physics_frame
		if not game.enemies.is_empty():
			break
	_key(KEY_D, false)
	var hp: int = game.hero.hp
	for frame in 240:
		await physics_frame
		if game.hero.hp < hp:
			return hp - game.hero.hp
	return 0


func _street_assistance(main: Node) -> void:
	var game = main.game
	await _tap(KEY_R)
	await _tap(KEY_DOWN)
	await _tap(KEY_J)
	await physics_frame
	var ordinary_hit := 0
	# Try the help key before it is available and choose ordinary retry even after the offer.
	for attempt in range(1, 5):
		var hit := await _first_street_hit(game)
		if attempt == 1:
			ordinary_hit = hit
		_expect(hit > 0 and hit == ordinary_hit, "ordinary attempts preserve the same damage")
		for frame in 1600:
			await physics_frame
			if game.state == "lost":
				break
		if not _expect(game.state == "lost", "waiting loses attempt %d at the station" % attempt):
			return
		if attempt < 3:
			await _tap(KEY_E)
			_expect(game.state == "lost", "E cannot enable help before three defeats")
		if attempt < 4:
			await _tap(KEY_C)
			_expect(game.state == "fight" and game.cash == 0, "C retries without assistance")
	await _tap(KEY_E)
	if not _expect(game.state == "fight" and game.hero.hp == game.hero.max_hp,
			"E accepts assistance and restarts at full health"):
		return
	var assisted_hit := await _first_street_hit(game)
	_expect(assisted_hit > 0 and assisted_hit == roundi(ordinary_hit * 0.85),
		"assistance reduces incoming damage by 15% with integer rounding")
	await _fight(game, false)
	_expect(game.state == "clear" and game.cash == 390 + _luggage_reward(game), "assistance preserves all street rewards")
	_expect(not game.station.assisted, "street assistance ends when the last wave is defeated")


func _fight(game: RefCounted, boss: bool, stop_after_wave := 0, collect_luggage := false) -> Dictionary:
	var held: Array[Key] = []
	var seen_styles: Dictionary = {}
	var sidestep := 0
	var team_hold := 0
	for i in 14400:
		if game.state != "fight" or (stop_after_wave > 0 and game.station.cleared >= stop_after_wave):
			break
		if game.enemies.is_empty():
			team_hold = 0
			if game.station == null:
				break
			for key in held:
				_key(key, false)
			held = [KEY_D]
			if collect_luggage and not game.remaining_luggage().is_empty():
				var delta: Vector2 = game.remaining_luggage()[0] - game.hero.pos
				held.clear()
				if absf(delta.x) > 20:
					held.append(KEY_D if delta.x > 0 else KEY_A)
				if absf(delta.y) > 20:
					held.append(KEY_S if delta.y > 0 else KEY_W)
			for key in held:
				_key(key, true)
			await physics_frame
			continue
		var target = game.enemies[0]
		var feet: Vector2 = game.hero.pos
		for enemy in game.enemies:
			seen_styles[enemy._style] = true
			if not enemy.old_city.is_empty():
				seen_styles[enemy.old_city] = true
			if enemy.pos.distance_squared_to(feet) < target.pos.distance_squared_to(feet):
				target = enemy
		var offset: Vector2 = target.pos - feet
		var turn: bool = offset.x * game.hero.facing < -16.0
		var approach := turn or absf(offset.x) > 155.0
		var dodge: bool = boss and target.pose == "warn"
		# Jump over elite windups and the busy street attacks that precede them.
		var jump: bool = dodge or (target.pose == "warn" and (game.stage in [4, 19, 25] or target.elite or Station.is_district(game.stage)))
		# Move into kick range, then release the attack on a boss warning to jump.
		var buttons := [
			approach and offset.x < 0, approach and offset.x > 0,
			offset.y < -30, offset.y > 30,
			not dodge and not approach and absf(offset.y) < 48, jump,
		]
		if game.market != null or game.museum != null or game.executive != null or game.chapter_boss != null:
			var inputs: Array
			if game.museum != null:
				inputs = MuseumTactics.inputs(game)
			elif game.executive != null:
				inputs = ExecutiveTactics.inputs(game)
			else:
				inputs = ChapterBossTactics.inputs(game)
			var movement: Vector2 = inputs[0]
			buttons = [movement.x < 0, movement.x > 0, movement.y < 0, movement.y > 0, inputs[1], inputs[2]]
		elif game.ghost_room >= 0:
			# Follow the on-screen lane cue until the attack ends, then close in again.
			if game.ghost_enemy.hint.is_empty():
				sidestep = 0
			else:
				if sidestep == 0:
					sidestep = -1 if feet.y >= 600 else 1
				buttons = [false, false, sidestep < 0, sidestep > 0, false, false]
		elif target.guardian and target.pose == "warn" and target.street_move == "sonic":
			buttons = [offset.x >= 0, offset.x < 0, false, false, false, false]
		elif (target.guardian and target.pose == "warn" and target.street_move != "summon") \
				or (game.station != null and target.uses_cart() and target.pose in ["warn", "charge"]):
			buttons = [false, false, target.pos.y >= 600.0, target.pos.y < 600.0, false, false]
		# Approach groups with a charged I, using only energy earned in combat.
		if Station.is_district(game.stage):
			if not held.has(KEY_I) and game.enemies.size() >= 3 and game.can_call_team():
				team_hold = 26  # Hold for 25 physics ticks (over 0.4 s), then release.
			if team_hold > 0:
				buttons = [false, false, target.pos.y >= 600.0, target.pos.y < 600.0, false, false]
				team_hold -= 1
		buttons.append(team_hold > 0)
		for index in FIGHT_KEYS.size():
			var key: Key = FIGHT_KEYS[index]
			var pressed: bool = buttons[index]
			if pressed != held.has(key):
				_key(key, pressed)
				if pressed:
					held.append(key)
				else:
					held.erase(key)
		await physics_frame
	for key in held:
		_key(key, false)
	return seen_styles

func _report_stop(event: String, game: RefCounted) -> void:
	print("Campaign %s %02d %s hp=%d cash=%d" % [
		event, game.stage, Route.STOPS[game.stage].name, game.hero.hp, game.cash])


func _wait_for_defeat(game: RefCounted) -> bool:
	for frame in 14400:
		if game.state != "fight":
			break
		await physics_frame
	return _expect(game.state == "lost", "idling in combat loses at stage %d" % game.stage)


func _retry_later_street(game: RefCounted) -> bool:
	var street = game.station
	var waves: Array = street.waves.duplicate(true)
	var cash: int = game.cash
	var defeated: int = game.enemies_defeated
	var stage: int = game.stage
	var label: String = Route.STOPS[stage].name
	var hp: int = game.hero.hp
	var max_hp: int = game.hero.max_hp
	var attack: int = game.attack_bonus
	var attack_scale: float = game.supply_attack_scale
	var damage_scale: float = game.supply_damage_scale
	await _fight(game, false, 1)
	var first_reward := 60 if stage == MUSEUM_PLAZA else 70
	if not _expect(street.cleared == 1 and game.cash == cash + first_reward and game.enemies_defeated == defeated + 1,
			"%s defeats the first opponent and earns $%d before the failed attempt" % [label, first_reward]):
		return false
	_key(KEY_D, true)
	for frame in 200:
		await physics_frame
		if street.active:
			break
	_key(KEY_D, false)
	if not await _wait_for_defeat(game):
		return false
	_report_stop("loss", game)
	await _tap(KEY_C)
	if not _expect(game.state == "fight" and game.stage == stage and game.station.cleared == 0
			and game.station.waves == waves and game.enemies.is_empty() and game.cash == cash
			and game.enemies_defeated == defeated + 1
			and game.hero.hp == maxi(hp, ceili(max_hp * 0.7)) and game.hero.max_hp == max_hp
			and game.attack_bonus == attack and game.supply_attack_scale == attack_scale
			and game.supply_damage_scale == damage_scale,
			"C restores %s's original waves and entry progress" % label):
		return false
	_report_stop("retry", game)
	return true


func _retry_final_boss(game: RefCounted) -> bool:
	var hp: int = game.hero.hp
	var cash: int = game.cash
	var attack: int = game.attack_bonus
	var attack_scale: float = game.supply_attack_scale
	var damage_scale: float = game.supply_damage_scale
	var boss_hp: int = game.enemies[0].hp
	# Move into range before releasing the keys for a real defeat.
	_key(KEY_D, true)
	for frame in 110:
		await physics_frame
		if game.enemies[0].pos.distance_to(game.hero.pos) < 130.0:
			break
	_key(KEY_D, false)
	if not await _wait_for_defeat(game):
		return false
	_report_stop("loss", game)
	await _tap(KEY_C)
	if not _expect(game.state == "fight" and game.stage == Route.FINAL_STAGE and game.hero.hp == hp
			and game.cash == cash and game.attack_bonus == attack and game.supply_attack_scale == attack_scale
			and game.supply_damage_scale == damage_scale and game.enemies[0].hp == boss_hp
			and game.chapter_boss.tier == 1,
			"C restores the final boss entry and returns the boss to tier one"):
		return false
	_report_stop("retry", game)
	return true


func _cross_interchange(main: Node) -> bool:
	var game = main.game
	if not _expect(game.traffic != null and game.enemies.is_empty() and main.intro == null,
			"the interchange opens with traffic before the boss intro"):
		return false
	var hp: int = game.hero.hp
	var held := KEY_NONE
	_key(KEY_D, true)
	for frame in 600:
		if game.traffic == null or game.state != "fight":
			break
		var lane := TrafficTactics.direction(game).y
		var key := KEY_W if lane < 0 else (KEY_S if lane > 0 else KEY_NONE)
		if held != key:
			if held != KEY_NONE:
				_key(held, false)
			held = key
			if held != KEY_NONE:
				_key(held, true)
		await physics_frame
	_key(KEY_D, false)
	if held != KEY_NONE:
		_key(held, false)
	return _expect(game.traffic == null and game.hero.hp == hp and main.intro != null,
		"keyboard lane changes avoid the taxis and truck and trigger the boss intro")


func _answer_bridge(game: RefCounted, ask: bool) -> bool:
	if not _expect(game.state == "dialogue" and game.has_ticket and not game.has_photo,
			"the Chaoma ticket opens the bridge choice"):
		return false
	await _tap(KEY_1 if ask else KEY_2)
	for frame in 210:
		if game.state != "dialogue":
			break
		await physics_frame
	return _expect(game.state == "clear" and game.has_photo == ask,
		"only asking the ghost with 1 awards the photo, and either choice opens the exit")


func _start_slot(main: Node, slot: int) -> bool:
	if not _expect(main.menu.page == "title", "start from title"):
		return false
	await _tap(KEY_J)
	for step in slot - 1:
		await _tap(KEY_RIGHT)
	await _tap(KEY_J)
	await physics_frame
	var game = main.game
	return _expect(main.menu.page == "" and main.session.active == slot
		and game.stage == 0 and game.state == "fight" and game.started
		and game.cash == 0 and game.attack_bonus == 0 and game.hero.hp == 100 and game.hero.max_hp == 100
		and not game.has_ticket and not game.has_photo and not game.has_manifest and not game.has_warehouse_badge
		and game.enemies_defeated == 0 and game.deaths == 0 and main.run_time < 0.1,
		"slot %d begins a fresh campaign at the station" % slot)


func _campaign(main: Node, strategy: String, slot: int, exercise_retries := true) -> bool:
	if not await _start_slot(main, slot):
		return false
	var game = main.game
	var music := main.sound.get_node("Music") as AudioStreamPlayer
	_expect_stop_audio(main, 0, "station after file selection")
	if not _expect(Route.ORDER.size() == 31 and Route.STOPS.size() == 31 and Route.TITLES.size() == 8,
			"campaign has 31 stops across eight chapters"):
		return false
	var upgraded_chapter := 0
	var expected_deaths := 0
	var expected_defeated := 0
	var lineups: Dictionary = {}
	for stage in Route.ORDER:
		var next_stage := Route.next_stage(stage)
		var stop: Dictionary = Route.STOPS[stage]
		var label := "%d-%d %s" % [stop.chapter, stop.number, stop.name]
		if not _expect(game.stage == stage, "%s is entered in route order" % label):
			return false
		_report_stop("enter", game)
		if stage != 0:
			_expect_stop_audio(main, stage, label)
		if stage == 15 and not await _cross_interchange(main):
			return false
		if stop.type == "rest":
			if not _expect(game.state == "rest", "%s is a rest stop" % label):
				return false
			if strategy == "skill":
				if not await _right_until(game, next_stage):
					return false
				continue
			await _walk_to_stall(game)
			await _tap(KEY_E)
			if not _expect(main.shopping, "E opens shop at %s" % label):
				return false
			var new_chapter: bool = upgraded_chapter != stop.chapter
			var hp_before: int = game.hero.max_hp
			var attack_before: int = game.attack_bonus
			var cash_before: int = game.cash
			var buys_snack: bool = strategy == "growth" or stop.chapter % 2 == 1
			await _tap(KEY_2)
			if buys_snack:
				await _tap(KEY_3)
			var upgrade_cost := (560 if buys_snack else 240) if new_chapter else 0
			if not _expect(game.hero.max_hp == hp_before + (15 if new_chapter else 0)
					and game.attack_bonus == attack_before + (3 if new_chapter and buys_snack else 0)
					and game.cash == cash_before - upgrade_cost,
					"one set of paid upgrades per chapter at %s" % label):
				return false
			upgraded_chapter = stop.chapter
			if (strategy == "general" and stage == 5) or (strategy == "growth" and stage in [17, 26]):
				var cash_before_supplies: int = game.cash
				await _tap(KEY_4)
				await _tap(KEY_5)
				_expect(game.cash == cash_before_supplies - 330 and game.supply_attack_scale == 1.2
					and game.supply_damage_scale == 0.8, "4 and 5 buy both tactical dishes at %s" % label)
				var cash_after_supplies: int = game.cash
				await _tap(KEY_4)
				await _tap(KEY_5)
				_expect(game.cash == cash_after_supplies, "4 and 5 respect per-stall purchase limits")
			if strategy == "general" and game.hero.hp < game.hero.max_hp:
				var cash_before_heal: int = game.cash
				var expected_hp: int = mini(game.hero.hp + 40, game.hero.max_hp)
				await _tap(KEY_1)
				if not _expect(game.hero.hp == expected_hp and game.cash == cash_before_heal - 90,
						"1 pays for healing when wounded at %s" % label):
					return false
			await _tap(KEY_E)
			_expect(not main.shopping, "E closes shop at %s" % label)
			_report_stop("shop_purchases", game)
		else:
			var street = game.station
			var street_result: Dictionary = STREET_RESULTS.get(stage, {})
			var is_street := not street_result.is_empty()
			var is_boss: bool = stop.type == "boss"
			if not _expect((street != null) == is_street, "%s opens the correct encounter type" % label):
				return false
			if is_street:
				if not _expect(street.waves.size() == street_result.waves and street.cleared == 0
						and game.enemies.is_empty(), "%s starts with the complete wave layout" % label):
					return false
				lineups[stage] = street.waves.duplicate(true)
			elif not _expect(is_boss and game.enemies.size() == 1 and game.enemies[0].hp > 0
					and (stop.chapter < 3 or game.chapter_boss != null), "%s starts its dedicated boss" % label):
				return false

			if exercise_retries and strategy == "general" and stage in RETRY_STREETS:
				if not await _retry_later_street(game):
					return false
				expected_deaths += 1
				expected_defeated += 1
			if exercise_retries and strategy == "growth" and stage == Route.FINAL_STAGE:
				if not await _retry_final_boss(game):
					return false
				_expect_track(music, BOSS_SCORE, "final boss after a keyboard retry", true)
				expected_deaths += 1

			var cash_before: int = game.cash
			var defeated_before: int = game.enemies_defeated
			if strategy == "growth" and stage == 18:
				_expect(game.supply_attack_scale == 1.2 and game.supply_damage_scale == 0.8,
					"both dishes from the veterans hospital are active on entering the university boss fight")
			var seen_styles := await _fight(game, is_boss)
			if stage == OUTLET:
				_expect(game.has_manifest and not game.has_warehouse_badge, "the passenger hands over the manifest")
			if stage == 25:
				_expect(game.has_manifest and game.has_warehouse_badge, "the warehouse badge joins the manifest")
			if stage == Route.BRIDGE_STAGE:
				if not await _answer_bridge(game, strategy != "skill"):
					return false
			var expected := "won" if stage == Route.FINAL_STAGE else "clear"
			if not _expect(game.state == expected and game.enemies.is_empty(),
					"%s reaches %s (was %s, HP %d)" % [label, expected, game.state, game.hero.hp]):
				return false
			if is_street:
				for style in LOCAL_ENEMIES.get(stage, []):
					_expect(seen_styles.has(style), "%s encounters the %s during combat" % [label, style])
				var reward: int = street_result.cash + (_luggage_reward(game) if stage == 0 else 0)
				_expect(street.cleared == street_result.waves and game.cash == cash_before + reward,
					"%s clears every wave and earns $%d" % [label, reward])
				_expect(game.enemies_defeated == defeated_before + street_result.foes,
					"%s counts all %d defeated enemies, including rear arrivals" % [label, street_result.foes])
				expected_defeated += street_result.foes
			else:
				var chapter_end: bool = next_stage == -1 or Route.STOPS[next_stage].chapter != stop.chapter
				var bonus: int = game.rating.peak * 20 if chapter_end else 0
				_expect(game.cash == cash_before + 300 + bonus and game.enemies_defeated == defeated_before + 1,
					"%s awards one defeat, boss cash and the grade bonus only at chapter end" % label)
				expected_defeated += 1
			if strategy == "growth" and stage == Route.BRIDGE_STAGE:
				_expect(game.supply_attack_scale == 1.2 and game.supply_damage_scale == 0.8,
					"the bridge dialogue preserves both tactical dishes")
			else:
				_expect(game.supply_attack_scale == 1.0 and game.supply_damage_scale == 1.0,
					"%s consumes any active tactical dishes" % label)
			if strategy == "growth" and stage in [1, 4]:
				await _tap(KEY_E)
				if not _expect(game.has_plaza_shadow if stage == 1 else game.has_movie,
						"E reviews the clue before leaving %s" % label):
					return false
			_report_stop("fight_clear", game)
		if next_stage != -1:
			var street = game.station if stage in [4, 7] else null
			var cleared_at: float = street.elapsed if street != null else 0.0
			var idle_before_exit: float = street.idle if street != null else 0.0
			if not await _right_until(game, next_stage):
				return false
			if street != null:
				var exit_time: float = street.elapsed - cleared_at
				_expect(is_equal_approx(street.idle, idle_before_exit), "after %s clears, holding right keeps the hero moving" % label)
				_expect(exit_time <= 2.0, "holding right leaves %s within 2 seconds after clearing (%.3f s)" % [label, exit_time])
	_expect(previous_lineups.is_empty() or previous_lineups != lineups,
		"replaying from the credits rerolls at least one street lineup")
	previous_lineups = lineups
	var expected_hp := 100 if strategy == "skill" else 220
	var expected_attack: int = [0, 12, 24][["skill", "general", "growth"].find(strategy)]
	_expect(game.hero.max_hp == expected_hp and game.attack_bonus == expected_attack,
		"%s route reached the ending with its expected growth" % strategy)
	var ending_music := main.sound.get_node("Music") as AudioStreamPlayer
	if not _expect(ending_music.playing and ending_music.stream != null
			and ending_music.stream.resource_path.ends_with("/crane_victory.ogg"),
			"the final clear plays the crane's victory phrase"):
		return false
	# The headless mixer needs real time while fixed-FPS simulation advances ahead of it.
	var wait_for_mixer := DisplayServer.get_name() == "headless" and not OS.has_feature("movie")
	for frame in 1200:
		if (ending_music.playing and ending_music.stream != null
				and ending_music.stream.resource_path.ends_with("/ending_score.ogg")
				and ending_music.get_playback_position() > 0.0 and main.ending_time >= EndingView.SCORE_REVEAL + 0.4):
			break
		if wait_for_mixer:
			OS.delay_msec(8)
		await physics_frame
	if not _expect(ending_music.playing and ending_music.stream != null
			and ending_music.stream.resource_path.ends_with("/ending_score.ogg")
			and ending_music.get_playback_position() > 0.0, "the ending theme plays after the crane's victory"):
		return false
	if not _expect(main.ending_time >= EndingView.SCORE_REVEAL + 0.4 and main.run_time > 0.0
			and game.deaths == expected_deaths and game.enemies_defeated == expected_defeated,
			"rescue preserves the expected deaths and enemy count"):
		return false
	var time: float = main.run_time
	await _tap(KEY_D)
	_expect(game.state == "won" and game.stage == Route.FINAL_STAGE and main.run_time == time,
		"right stays at final victory with the finished clock")
	_report_stop("ending", game)
	if strategy == "skill":
		for frame in 600:
			await physics_frame
		_expect(game.state == "won" and game.ghost_room == -1 and not game.has_fourth_flash,
			"declining the photo leaves the original ending on screen")
	elif not await _ship_route(main, strategy == "growth"):
		return false
	var store := preload("res://save_store.gd").new(main.save_directory)
	var records := store.read("records")
	_expect(records.get("total") == slot, "one recorded clear per route")
	for index in slot:
		var saved := store.read("slot%d" % (index + 1))
		_expect(saved.get("ending") == ENDINGS[index] and records.get("endings", {}).has(ENDINGS[index]),
			"slot %d and shared collection retain %s" % [index + 1, ENDINGS[index]])
	await _tap(KEY_R)
	return _expect(main.menu.page == "title", "R returns to title after final victory")


func _ship_route(main: Node, complete: bool) -> bool:
	var game = main.game
	for frame in 900:
		if game.ghost_room == 0:
			break
		await physics_frame
	if not _expect(game.ghost_room == 0 and game.has_fourth_flash and game.all_clues() == complete,
			"the lighthouse interrupts the credits for both three-item routes"):
		return false
	var before: int = game.enemies_defeated
	var cash: int = game.cash
	for room in 6:
		if not _expect(game.state == "fight" and game.ghost_room == room, "entered ship room %d" % room):
			return false
		await _fight(game, true)
		var expected := "won" if room == 5 else "clear"
		if not _expect(game.state == expected and game.enemies_defeated == before + room + 1,
				"ship room %d clears once (state=%s, hp=%d)" % [room, game.state, game.hero.hp]):
			return false
		if room != 5:
			_key(KEY_D, true)
			for frame in 420:
				await physics_frame
				if game.ghost_room != room:
					break
			_key(KEY_D, false)
	if not _expect(game.cash == cash + 300 + 20 * game.rating.peak, "one final ship payout"):
		return false
	var end_time: float = main.run_time
	for frame in 1500:
		await physics_frame
	print("Ship ending: complete=", game.all_clues(), " hp=", game.hero.hp)
	return _expect(game.state == "won" and game.all_clues() == complete and main.run_time == end_time,
		"ship ending preserves the selected branch and stops the run clock")


func _run() -> void:
	seed(2908)
	var main := preload("res://main.tscn").instantiate()
	preload("res://tests/test_game.gd").mount(root, main, true)
	await physics_frame
	if await _start_slot(main, 1):
		_expect(await _play(main), "first chapter controls test completes")
		await _street_assistance(main)
	main.queue_free()
	await process_frame
	main = preload("res://main.tscn").instantiate()
	preload("res://tests/test_game.gd").mount(root, main, true)
	await physics_frame
	var slot := 0
	for strategy in ["skill", "general", "growth"]:
		slot += 1
		print("Campaign strategy: ", strategy)
		var before_campaign := failures
		if not await _campaign(main, strategy, slot) and failures == before_campaign:
			_expect(false, "%s campaign stopped unexpectedly" % strategy)
	# Fixed FPS advances simulation faster than the audio mixer. Drain queued voices.
	main.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("Play test failures: ", failures)
	quit(int(failures > 0))
