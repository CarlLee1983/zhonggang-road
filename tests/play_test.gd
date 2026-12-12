extends SceneTree

const ChapterBossTactics = preload("res://tests/chapter_boss_tactics.gd")
const ExecutiveTactics = preload("res://tests/executive_tactics.gd")
const MuseumTactics = preload("res://tests/museum_tactics.gd")

const Route = preload("res://route.gd")
const Station = preload("res://station.gd")
# Confirmed wave counts for the ten streets, independent of the route implementation.
const STREET_WAVES := {0: 3, 1: 3, 4: 3, 7: 3, 10: 4, 13: 4, 16: 4, 19: 5, 22: 5, 25: 5}
const RETRY_STREET := 10
const SCORE_PREFIXES := [
	"sogo", "dinghe", "executive",
	"mitsukoshi", "top_city", "skater",
	"chaoma", "chaoma_crossing", "mechanic",
	"chengching", "veterans", "boxer",
	"tunghai_market", "metropolitan", "wind_spirit",
	"providence", "shalu", "captain",
	"port_gate", "warehouse", "crane",
]
const FIGHT_KEYS := [KEY_A, KEY_D, KEY_W, KEY_S, KEY_K, KEY_SPACE]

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

func _play(main: Node) -> bool:
	var game = main.game
	_key(KEY_D, true)
	for i in 8:
		await physics_frame
	_expect(game.hero.pos.x > 300, "D moves hero")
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
	_key(KEY_K, true)
	_key(KEY_RIGHT, true)
	for i in 2600:
		await physics_frame
		if game.state in ["clear", "lost"]:
			break
	_expect(game.state == "clear", "held kick and right clear the three station waves")
	_key(KEY_K, false)
	for i in 300:
		await physics_frame
		if game.stage == 1:
			break
	_key(KEY_RIGHT, false)
	_expect(game.stage == 1, "right arrow enters plaza")
	await _fight(game, false)
	_expect(game.state == "clear", "advancing and fighting clear the three plaza waves")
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
	_expect(game.cash == 40 and game.attack_bonus == 3 and game.hero.max_hp == 115, "buy two upgrades")
	await _tap(KEY_3)
	_expect(game.cash == 40 and game.attack_bonus == 3, "repeat purchase rejected")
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
	if not _expect(game.state == "fight" and game.stage == 3 and game.cash == 40
			and game.attack_bonus == 3 and game.hero.hp == 115 and game.enemies[0].hp == 300,
			"C immediately restarts the market with purchases intact"):
		return false
	for i in 1800:
		await physics_frame
		if game.state == "lost":
			break
	await _tap(KEY_B)
	_expect(absf(main.run_time - market_entry_time) < 0.1, "B discards only the boss attempt and retains previous shopping")
	_expect(game.state == "rest" and game.cash == 600 and game.attack_bonus == 0, "B returns to the river and restores the pre-purchase wallet")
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
	for i in 10:
		await physics_frame
	_expect(not game.started and game.stage == 0, "restart")
	_key(KEY_J, false)
	for i in 4:
		await physics_frame
	_key(KEY_A, false)
	for i in 4:
		await physics_frame
	_expect(not game.started, "opposite directions require release")
	_key(KEY_D, false)
	for i in 3:
		await physics_frame
	main.impact = 0.16
	_key(KEY_SPACE, true)
	await physics_frame
	_key(KEY_SPACE, false)
	for i in 5:
		await physics_frame
	_expect(game.hero.height > 0, "jump tap survives hitstop")
	_key(KEY_K, true)
	for i in 14:
		await physics_frame
	main.impact = 0.16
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
	_expect(game.state == "clear" and game.cash == 300, "assistance preserves all street rewards")
	_expect(not game.station.assisted, "street assistance ends when the last wave is defeated")


func _fight(game: RefCounted, boss: bool, stop_after_wave := 0) -> void:
	var held: Array[Key] = []
	for i in 14400:
		if game.state != "fight" or (stop_after_wave > 0 and game.station.cleared >= stop_after_wave):
			break
		if game.enemies.is_empty():
			if game.station == null:
				break
			for key in held:
				_key(key, false)
			held = [KEY_D]
			_key(KEY_D, true)
			await physics_frame
			continue
		var target = game.enemies[0]
		var feet: Vector2 = game.hero.pos
		for enemy in game.enemies:
			if enemy.pos.distance_squared_to(feet) < target.pos.distance_squared_to(feet):
				target = enemy
		var offset: Vector2 = target.pos - feet
		var turn: bool = offset.x * game.hero.facing < -16.0
		var approach := turn or absf(offset.x) > 155.0
		var dodge: bool = boss and target.pose == "warn"
		# Move into kick range, then release the attack on a boss warning to jump.
		var buttons := [
			approach and offset.x < 0, approach and offset.x > 0,
			offset.y < -30, offset.y > 30,
			not dodge and not approach and absf(offset.y) < 48, dodge,
		]
		if game.museum != null or game.executive != null or game.chapter_boss != null:
			var inputs: Array
			if game.museum != null:
				inputs = MuseumTactics.inputs(game)
			elif game.executive != null:
				inputs = ExecutiveTactics.inputs(game)
			else:
				inputs = ChapterBossTactics.inputs(game)
			var movement: Vector2 = inputs[0]
			buttons = [movement.x < 0, movement.x > 0, movement.y < 0, movement.y > 0, inputs[1], inputs[2]]
		elif game.station != null and target.kind == Station.CART_KIND and target.pose in ["warn", "charge"]:
			buttons = [false, false, target.pos.y >= 600.0, target.pos.y < 600.0, false, false]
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
	var hp: int = game.hero.hp
	await _fight(game, false, 1)
	if not _expect(street.cleared == 1 and game.cash > cash, "later street earns a wave reward before defeat"):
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
	if not _expect(game.state == "fight" and game.stage == RETRY_STREET and game.station.cleared == 0
			and game.station.waves == waves and game.cash == cash
			and game.hero.hp == maxi(hp, ceili(game.hero.max_hp * 0.7)),
			"C restores the later street's original waves, entry wallet and HP"):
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
	if not _expect(game.state == "fight" and game.stage == 27 and game.hero.hp == hp
			and game.cash == cash and game.attack_bonus == attack and game.supply_attack_scale == attack_scale
			and game.supply_damage_scale == damage_scale and game.enemies[0].hp == boss_hp
			and game.chapter_boss.tier == 1,
			"C restores the final boss entry and returns the boss to tier one"):
		return false
	_report_stop("retry", game)
	return true


func _campaign(main: Node, strategy: String, exercise_retries := true) -> bool:
	var game = main.game
	await _tap(KEY_R)
	if not _expect(game.stage == 0 and not game.started, "campaign begins at the station"):
		return false
	if not _expect(Route.STOPS.size() == 28 and Route.TITLES.size() == 8, "campaign has 28 stops across eight chapters"):
		return false
	var upgraded_chapter := 0
	var expected_deaths := 0
	var lineups: Dictionary = {}
	for stage in Route.STOPS.size():
		var stop: Dictionary = Route.STOPS[stage]
		var label := "%d-%d %s" % [stop.chapter, stop.number, stop.name]
		if not _expect(game.stage == stage, "%s is entered in route order" % label):
			return false
		_report_stop("enter", game)
		if stage >= 7:
			var music := main.sound.get_node("Music") as AudioStreamPlayer
			var track := music.stream
			if track is AudioStreamSynchronized:
				track = track.get_sync_stream(0)
			var expected_path := "res://assets/audio/%s_" % SCORE_PREFIXES[stage - 7]
			if not _expect(music.playing and track != null and track.resource_path.begins_with(expected_path),
					"%s plays its own score" % label):
				return false
		if stop.type == "rest":
			if not _expect(game.state == "rest", "%s is a rest stop" % label):
				return false
			if strategy == "skill":
				if not await _right_until(game, stage + 1):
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
			if (strategy == "general" and stage == 5) or (strategy == "growth" and stage == 26):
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
			var is_street := STREET_WAVES.has(stage)
			var is_boss: bool = stop.type == "boss"
			if not _expect((street != null) == is_street, "%s opens the correct encounter type" % label):
				return false
			if is_street:
				if not _expect(street.waves.size() == STREET_WAVES[stage] and street.cleared == 0
						and game.enemies.is_empty(), "%s starts with the complete wave layout" % label):
					return false
				lineups[stage] = street.waves.duplicate(true)
			elif not _expect(is_boss and game.enemies.size() == 1 and game.enemies[0].hp > 0
					and (stage < 12 or game.chapter_boss != null), "%s starts its dedicated boss" % label):
				return false

			if exercise_retries and strategy == "general" and stage == RETRY_STREET:
				if not await _retry_later_street(game):
					return false
				expected_deaths += 1
			if exercise_retries and strategy == "growth" and stage == 27:
				if not await _retry_final_boss(game):
					return false
				expected_deaths += 1

			var cash_before: int = game.cash
			var defeated_before: int = game.enemies_defeated
			await _fight(game, is_boss)
			var expected := "won" if stage == Route.STOPS.size() - 1 else "clear"
			if not _expect(game.state == expected and game.enemies.is_empty(),
					"%s reaches %s (was %s, HP %d)" % [label, expected, game.state, game.hero.hp]):
				return false
			if is_street:
				var elite_count := 0
				var defeated := 0
				for wave in street.waves:
					defeated += wave.foes.size() + int(wave.has("rear"))
					for foe in wave.foes:
						elite_count += int(foe[2] == Station.ELITE_KIND or (foe.size() > 4 and foe[4]))
				var street_cash: int = STREET_WAVES[stage] * 60 + 120 + elite_count * 50
				_expect(street.cleared == STREET_WAVES[stage] and game.cash == cash_before + street_cash,
					"%s clears every wave and earns %d" % [label, street_cash])
				_expect(game.enemies_defeated == defeated_before + defeated,
					"%s counts every defeated enemy including rear arrivals" % label)
			else:
				_expect(game.cash == cash_before + 300 and game.enemies_defeated == defeated_before + 1,
					"%s awards the boss bonus and one defeat" % label)
			_expect(game.supply_attack_scale == 1.0 and game.supply_damage_scale == 1.0,
				"%s consumes any active tactical dishes" % label)
			_report_stop("fight_clear", game)
		if stage < Route.STOPS.size() - 1:
			var street = game.station if stage in [4, 7] else null
			var cleared_at: float = street.elapsed if street != null else 0.0
			var idle_before_exit: float = street.idle if street != null else 0.0
			if not await _right_until(game, stage + 1):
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
				and ending_music.get_playback_position() > 0.0 and main.ending_time >= 3.0):
			break
		if wait_for_mixer:
			OS.delay_msec(8)
		await physics_frame
	if not _expect(ending_music.playing and ending_music.stream != null
			and ending_music.stream.resource_path.ends_with("/ending_score.ogg")
			and ending_music.get_playback_position() > 0.0, "the ending theme plays after the crane's victory"):
		return false
	if not _expect(main.ending_time >= 3.0 and main.run_time > 0.0
			and game.deaths == expected_deaths and game.enemies_defeated >= 19,
			"credits show a completed run with its expected deaths and enemy count"):
		return false
	var time: float = main.run_time
	await _tap(KEY_D)
	_expect(game.state == "won" and game.stage == 27 and main.run_time == time,
		"right stays at final victory with the finished clock")
	_report_stop("ending", game)
	await _tap(KEY_R)
	_expect(game.stage == 0 and game.state == "fight" and not game.started
		and game.cash == 0 and game.attack_bonus == 0 and game.hero.hp == 100 and game.hero.max_hp == 100
		and game.enemies_defeated == 0 and game.deaths == 0 and main.run_time == 0.0,
		"R resets the campaign after final victory")
	_report_stop("replay", game)
	return true

func _run() -> void:
	seed(2908)
	var main := preload("res://main.tscn").instantiate()
	root.add_child(main)
	await physics_frame
	_expect(await _play(main), "first chapter controls test completes")
	for strategy in ["skill", "general", "growth"]:
		print("Campaign strategy: ", strategy)
		var before_campaign := failures
		if not await _campaign(main, strategy) and failures == before_campaign:
			_expect(false, "%s campaign stopped unexpectedly" % strategy)
	await _street_assistance(main)
	# Fixed FPS advances simulation faster than the audio mixer. Drain queued voices.
	main.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("Play test failures: ", failures)
	quit(int(failures > 0))
