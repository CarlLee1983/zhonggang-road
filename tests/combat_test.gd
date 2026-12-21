extends SceneTree

const TrafficTactics = preload("res://tests/traffic_tactics.gd")
const Station = preload("res://station.gd")
const Combat = preload("res://combat.gd")
const MarketCases = preload("res://tests/market_boss_cases.gd")
const MuseumCases = preload("res://tests/museum_boss_cases.gd")
const MuseumTactics = preload("res://tests/museum_tactics.gd")
const ExecutiveCases = preload("res://tests/executive_boss_cases.gd")
const ExecutiveTactics = preload("res://tests/executive_tactics.gd")
const ChapterTactics = preload("res://tests/chapter_boss_tactics.gd")
const FRAME := 1.0 / 60.0

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	for stop in [7, 10, 13, 16, 19, 22, 29, 25]:
		if not Station.is_district(stop):
			_expect(false, "all eight district streets are active (missing %d)" % stop)
			quit(1)
			return
	var tests: Array[Callable] = [
		_test_hero_damage, _test_hero_damage_defense, _test_hero_damage_loss,
		_test_station_first_wave, _test_noodle_alley, _test_arena_edges, _test_rear_at_left_edge, _test_front_at_right_edge,
		_test_staggered_wave, _test_arrival_capacity, _test_riposte_waits_for_crates,
		_test_station_exploration, _test_station_retry_health,
		_test_station_reward_health, _test_cart_charge, _test_station_reentry,
		_test_movement, _test_attacks, _test_jump_dodge, _test_loss_and_reset,
		_test_plaza_pulse, _test_plaza_retry, _test_plaza_kingpin, _test_kingpin_strikes, _test_heavy_punch_armor, _test_night_street, _test_sogo_opening, _test_sogo_volley, _test_sogo_retry,
		_test_campaign, _test_river_purchases, _test_market_boss, _test_market_retry,
		_test_boss_rewards, _test_ultimate_boss, _test_museum_boss, _test_executive_boss, _test_checkpoint_retry, _test_museum_assistance_scope, _test_later_upgrades_and_fight_retry, _test_late_local_enemies, _test_pearl_wave, _test_pearl_volley,
		_test_pearl_interrupt, _test_pearl_edge, _test_pearl_reentry, _test_local_human_strikes, _test_skater_charge, _test_full_campaign,
	]
	for test: Callable in tests:
		if test.call() != true:
			_expect(false, "%s completed" % test.get_method())
	print("Combat: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _test_hero_damage() -> bool:
	for direction in [-1, 1]:
		var game := Combat.new()
		_enter_station_wave(game)
		var origin := game.hero.pos
		game.hero.hp = 50
		game.supply_damage_scale = 0.8
		game.noodle_alley = origin
		game.station.projectiles.append({"pos": origin, "direction": direction, "remaining": 100.0})
		game.step(FRAME, Vector2.ZERO, false, false, false)
		var hit := game.hero_damage
		_expect(game.hero.hp == 62 and game.hero.pos.x != origin.x, "box damage precedes the noodle heal")
		_expect(hit != null and hit.hp_before == 50 and hit.hp_after == 42 and not hit.blocked
			and hit.direction == direction and hit.contact == origin - Vector2(0, 88),
			"record mitigated loss and contact before knockback and same-step healing")
	return true


func _test_hero_damage_defense() -> bool:
	for defense in ["block", "break", "perfect", "dodge", "invulnerable"]:
		var game := Combat.new()
		_enter_station_wave(game)
		var controls := Combat.Controls.new()
		controls.guard_held = defense in ["block", "break", "perfect"]
		controls.guard_pressed = defense == "perfect"
		if defense == "invulnerable":
			game.hero.invuln = 0.5
		if defense == "dodge":
			controls.dash_direction = -1
		game.station.projectiles.append({"pos": game.hero.pos, "direction": -1,
			"remaining": 100.0, "quake": defense == "break"})
		game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
		var hit := game.hero_damage
		_expect(game.station.projectiles.is_empty(), "%s encounters the projectile" % defense)
		match defense:
			"block":
				_expect(game.hero.pose == "guard" and hit != null and hit.blocked
					and hit.hp_before == 100 and hit.hp_after == 95, "a standing block records chip damage")
				game.step(FRAME, Vector2.ZERO, false, false, false)
				_expect(game.hero_damage == null, "the next step clears chip damage")
			"break":
				_expect(game.hero.pose == "knocked_down" and hit != null and not hit.blocked
					and hit.hp_after == 84, "a quake breaks guard and deals full damage")
			_:
				_expect(game.hero.hp == 100 and hit == null, "%s records no damage" % defense)
	return true


func _test_hero_damage_loss() -> bool:
	for guarded in [false, true]:
		var game := Combat.new()
		_enter_station_wave(game)
		game.hero.hp = 3
		var controls := Combat.Controls.new()
		controls.guard_held = guarded
		game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": 100.0})
		game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
		var hit := game.hero_damage
		_expect(game.state == "lost" and game.deaths == 1 and hit != null and hit.blocked == guarded
			and hit.hp_before == 3 and hit.hp_after == 0, "lethal loss retains block status and clamps HP")
		if guarded:
			game.step(FRAME, Vector2.ZERO, false, false, false)
			_expect(game.hero_damage == null, "stepping while lost clears the lethal hit")
		else:
			game.retry_checkpoint()
			_expect(game.state == "fight" and game.hero_damage == null, "retry clears the lethal hit")
	return true


func _test_station_first_wave() -> bool:
	var game := Combat.new()
	for frame in range(120):
		game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(game.enemies.is_empty(), "waiting at the station entrance does not trigger an encounter")
	var travel := 0.0
	while game.enemies.is_empty() and travel < 2.0:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		travel += FRAME
	_expect(travel >= 1.0 and travel <= 2.0 and game.enemies.size() == 1 and game.enemies[0].kind == 1,
		"the old station landmark starts with a lone ordinary opponent after 1–2 seconds of walking")
	if not game.enemies.is_empty():
		_expect(game.enemies[0].pos.x - game.hero.pos.x >= 350.0, "first encounter leaves 350 px of approach space")
	return true


func _test_noodle_alley() -> bool:
	for outcome in ["miss", "hit", "clear", "skip"]:
		var game := Combat.new()
		_enter_station_wave(game)
		var pile := game.cargo_pos
		game.hero.pos = pile - Vector2(70, 0)
		game.hero.hp -= 40
		var foe := game.enemies[0]
		foe.pos = pile + Vector2(240, 65 if outcome == "miss" else 0)
		foe.pose = "hurt"
		foe._pose_time = 2.0
		if outcome in ["clear", "skip"]:
			foe.hp = 1
		var controls := Combat.Controls.new()
		controls.grab_pressed = true
		game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
		for frame in 40:
			game.step(FRAME, Vector2.ZERO, false, false, false)
		if outcome == "skip":
			_enter_station_wave(game)
			_expect(game.noodle_alley == Vector2.ZERO and game.noodle_time == 0.0,
				"walking past the alley closes it at the next encounter")
			continue
		var before := game.hero.hp
		for frame in 9:
			game.step(FRAME, Vector2.RIGHT, false, false, false)
		for frame in 45:
			game.step(FRAME, Vector2.UP, false, false, false)
		_expect(game.hero.hp == before + (0 if outcome == "miss" else 20),
			"only a collision opens the original pile's alley for one meal (%s)" % outcome)
		if outcome == "hit":
			game.state = "lost"
			game.retry_checkpoint()
			_expect(game.noodle_time == 0.0 and game.noodle_alley == Vector2.ZERO,
				"retry clears the meal and the alley")
		if outcome == "clear":
			game.step(16.0, Vector2.ZERO, false, false, false)
			_enter_station_wave(game)
			var cart := game.enemies[0]
			cart.pos = game.hero.pos + Vector2(95, 0)
			game.step(FRAME, Vector2.ZERO, true, false, false)
			_expect(cart.hp == cart.max_hp - 20, "noodles add five damage even after waiting between waves")
			cart.pose = "hurt"
			cart._pose_time = 20.0
			for frame in 910:
				game.step(FRAME, Vector2.ZERO, false, false, false)
			cart.pos = game.hero.pos + Vector2(95, 0)
			var hp := cart.hp
			game.step(FRAME, Vector2.ZERO, true, false, false)
			_expect(cart.hp == hp - 15, "the bonus expires after fifteen seconds of fighting")
	return true


func _test_arena_edges() -> bool:
	var game := Combat.new()
	_enter_station_wave(game)
	for frame in 180:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.hero.pos.x > 1500 and game.station.active, "ordinary fights travel beyond the opening view")
	for direction in [Vector2.LEFT, Vector2.RIGHT]:
		game = Combat.new()
		game.station.cleared = 11
		game.hero.pos.x = game.station.waves[11].at
		game.step(FRAME, Vector2.RIGHT, false, false, false, 12100.0)
		var edge := 12170.0 if direction == Vector2.LEFT else 13310.0
		for frame in 180:
			game.step(FRAME, direction, false, false, false)
		_expect(game.hero.pos.x == edge and game.station.active, "the porter fight locks the captured view")
		var hp := game.hero.hp
		for frame in 540:
			game.step(FRAME, Vector2.ZERO, false, false, false)
			if game.hero.hp < hp:
				break
		_expect(game.hero.hp < hp and game.hero.pos.x == edge, "the porter can reach the edge without pushing the hero out")
		game.enemies.clear()
		game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(game.station.cleared == 12 and game.hero.pos.x == edge, "clearing the arena does not snap the hero back")
	game = Combat.new()
	game.station.cleared = 7
	game.hero.pos = Vector2(game.station.waves[7].at, 530)
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.hero.pos.y == 565, "the underpass narrows the upper lane on arrival")
	for frame in 120:
		game.step(FRAME, Vector2.DOWN, false, false, false)
	_expect(game.hero.pos.y == 635, "the underpass narrows the lower lane")
	for enemy in game.enemies:
		_expect(enemy.pos.y >= 565 and enemy.pos.y <= 635, "underpass enemies share the narrower lanes")
	return true


func _test_rear_at_left_edge() -> bool:
	var game := Combat.new()
	game.station.waves[0].rear = [Vector2(0, 600), 58, 1, "melee"]
	_enter_station_wave(game)
	game.hero.pos.x = game.station.hero_left()
	_wait_for_station_foes(game, 2)
	_expect(not game.station.rear_pending and game.enemies.size() == 2
		and game.enemies[1].pos.x >= game.hero.pos.x + 215.0
		and game.enemies[1].pos.x <= game.station.forward_limit() and game.enemies[1].facing == -1,
		"camping at the left edge lets the delayed reinforcement enter safely from the right")
	return true


func _test_front_at_right_edge() -> bool:
	var game := Combat.new()
	game.station.waves[0].foes.append([Vector2(1390, 600), 58, 1, "melee"])
	_enter_station_wave(game)
	game.hero.pos.x = game.station.forward_limit()
	_wait_for_station_foes(game, 2)
	_expect(game.enemies.size() == 2 and game.enemies[1].pos.x <= game.hero.pos.x - 120.0
		and game.enemies[1].pos.x >= game.station.hero_left() and game.enemies[1].facing == 1,
		"an occupied spawn at the right edge shifts into the arena and faces the hero")
	return true


func _test_staggered_wave() -> bool:
	var game := Combat.new()
	game.station.waves[0].foes = [[Vector2(890, 600), 1, 1], [Vector2(1000, 600), 40, 2]]
	game.hero.hp = 1
	for attempt in [1, 2]:
		_enter_station_wave(game)
		_expect(game.enemies.size() == 1 and game.enemies[0].pos.x - game.hero.pos.x >= 350 and game.enemies[0].hp == 1,
			"attempt %d opens with just the first assigned opponent" % attempt)
		# Put the one-hit opener in jab range after verifying its safe arrival.
		game.enemies[0].pos = game.hero.pos + Vector2(90, 0)
		game.step(FRAME, Vector2.ZERO, true, false, false)
		var waits_for_second := true
		var edge := game.station.forward_limit()
		for frame in 64:
			waits_for_second = waits_for_second and game.enemies.is_empty() and game.station.active \
				and game.station.cleared == 0 and game.cash == 0 and game.station.forward_limit() == edge
			game.step(FRAME, Vector2.RIGHT, false, false, false)
		_expect(waits_for_second and game.hero.pos.x > 850.0 and game.hero.pos.x < edge,
			"attempt %d keeps the arena and payout locked after an immediate kill while a foe is queued" % attempt)
		var delay := 65.0 * FRAME
		while game.enemies.is_empty() and delay < 1.4:
			game.step(FRAME, Vector2.ZERO, false, false, false)
			delay += FRAME
		_expect(delay >= 1.1 and delay <= 1.3 and game.enemies.size() == 1 and game.enemies[0].kind == 2,
			"attempt %d introduces the same second opponent after a separate arrival" % attempt)
		if attempt == 1:
			_wait_for_loss(game)
			_expect(game.state == "lost", "the second opponent can defeat the player before the wave pays")
			game.retry_checkpoint()
	_fight_encounter(game, false, false, 1)
	_expect(game.station.cleared == 1 and game.cash == 60, "the replayed wave pays once after its second foe falls")
	return true


func _test_arrival_capacity() -> bool:
	var game := Combat.new()
	game.station.attack_limit = 0
	game.station.enemy_limit = 2
	game.station.waves[0].foes = [[Vector2(830, 600), 1, 1], [Vector2(1050, 600), 45, 2]]
	game.station.waves[0].rear = [Vector2(0, 600), 58, 1, "melee"]
	_enter_station_wave(game)
	_wait_for_station_foes(game, 2)
	if game.enemies.size() != 2:
		return false
	var opener := game.enemies[0]
	var rear := game.enemies[1]
	_expect(rear.facing == 1 and rear.max_hp == 58, "the warned rear arrival uses the second live slot")
	var held_slot := true
	for frame in 120:
		game.step(FRAME, Vector2.ZERO, false, false, false)
		held_slot = held_slot and game.enemies.size() == 2
	_expect(held_slot, "a queued third foe waits even after its arrival delay has elapsed")
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(opener.hp == 0 and game.enemies.size() == 2 and game.enemies[1].max_hp == 45
		and game.station.active and game.cash == 0,
		"the third foe fills the vacancy while the wave and its unpaid reward stay open")
	return true


func _test_riposte_waits_for_crates() -> bool:
	var game := Combat.new()
	game.station.waves[0].foes = [
		[Vector2(900, 600), 1, Station.LOADER_KIND, "loader"],
		[Vector2(900, 650), 60, Station.PATROL_KIND, "patrol"],
	]
	_enter_station_wave(game)
	# Set up the close-range overlap after the actors have entered safely.
	game.enemies[0].pos = Vector2(900, 600)
	for frame in 120:
		game.step(FRAME, Vector2.ZERO, false, false, false)
		if not game.station.projectiles.is_empty():
			break
	_expect(not game.station.projectiles.is_empty(), "the loader commits to throwing crates")
	game.hero.pos = Vector2(760, 630)
	for frame in 35:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	if game.enemies.size() != 2 or game.station.projectiles.is_empty():
		return false
	var patrol := game.enemies[1]
	patrol.pos = Vector2(875, 650)
	_expect(patrol.pose != "warn", "the patrol waits while the loader is throwing")
	game.step(FRAME, Vector2.ZERO, false, true, false)
	_expect(game.enemies.size() == 1 and patrol.block_time > 0.0,
		"a kick defeats the loader and triggers the patrol's frontal block")
	var waited := true
	for frame in 60:
		if game.station.projectiles.is_empty():
			break
		waited = waited and patrol.pose != "warn"
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(waited and game.station.projectiles.is_empty(),
		"the patrol cannot threaten a riposte while surviving crates are in flight")
	for frame in 3:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(patrol.pose == "warn" and patrol.street_move == "riposte",
		"the blocked strike triggers its riposte when the last crate leaves")
	return true


func _test_station_exploration() -> bool:
	var game := Combat.new()
	_enter_station_wave(game)
	var original_lineup := []
	for enemy: Combat.Fighter in game.enemies:
		original_lineup.append([enemy.pos, enemy.kind, enemy.max_hp])
	var edge := game.station.forward_limit()
	for frame in range(60):
		game.step(FRAME, Vector2.RIGHT, false, true, false)
		if game.station.cleared == 1:
			break
	_expect(game.hero.pos.x > 850.0 and game.hero.pos.x < edge, "the hero can pass the old gate while fighting")
	var hp_before_clear := game.hero.hp
	for frame in range(400):
		if game.station.cleared == 1:
			break
		hp_before_clear = game.hero.hp
		var move := Vector2.ZERO if game.enemies.is_empty() else (game.enemies[0].pos - game.hero.pos).sign()
		game.step(FRAME, move, false, true, false)
	_expect(game.station.cleared == 1 and game.state == "fight", "the last hit releases the first arena immediately")
	_expect(game.cash == 60 and game.hero.hp == hp_before_clear,
		"the first clear immediately pays $60 without mid-segment healing")
	if game.station.cleared != 1:
		return false
	for frame in range(30):
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.hero.pos.x > 850.0 and game.enemies.is_empty(), "advancing resumes in the same street after the clear")
	var frontier: float = game.hero.pos.x
	var effective: float = game.station.effective
	var payout: int = game.cash
	for frame in range(180):
		game.step(FRAME, Vector2.LEFT, false, false, false)
	_expect(game.hero.pos.x == 300.0 and game.enemies.is_empty() and game.cash == payout,
		"cleared street is reversible all the way to the entrance without respawns or repeat rewards")
	var backtrack: float = game.station.backtrack
	_expect(backtrack > 1.0 and is_equal_approx(game.station.effective, effective), "backtracking has its own timer")
	var idle: float = game.station.idle
	for frame in range(120):
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.enemies.is_empty() and game.station.cleared == 1
		and is_equal_approx(game.station.idle - idle, 2.0)
		and is_equal_approx(game.station.effective, effective), "idle time at the entrance neither starts a new wave nor adds effective time")
	for frame in range(200):
		if game.hero.pos.x >= frontier - 6:
			break
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.station.backtrack > backtrack and is_equal_approx(game.station.effective, effective),
		"returning to the former frontier is exploration, not new progress")
	_enter_station_wave(game)
	_expect(game.enemies.size() == 1 and game.enemies[0].kind == Combat.Station.CART_KIND,
		"the second landmark introduces the baggage cart alone")
	_wait_for_loss(game)
	_expect(game.state == "lost" and game.cash == payout, "a failed attempt can contain an already paid wave")
	game.retry_checkpoint()
	_expect(game.station.attempt == 2 and game.cash == 0 and game.hero.hp == 100 and game.station.cleared == 0,
		"retry rewinds all waves and rolls back attempt rewards")
	_enter_station_wave(game)
	var retry_lineup := []
	for enemy: Combat.Fighter in game.enemies:
		retry_lineup.append([enemy.pos, enemy.kind, enemy.max_hp])
	_expect(retry_lineup == original_lineup, "retry retains the original opponents, order and spawn positions")
	return true


func _test_station_retry_health() -> bool:
	for entry_hp in [43, 108]:
		var game := Combat.new()
		game.hero.hp = entry_hp
		game.hero.max_hp = 125
		game.cash = 75
		game.attack_bonus = 3
		game.supply_attack_scale = 1.2
		game.supply_damage_scale = 0.8
		_enter_station_wave(game)
		_fight_encounter(game, false, false, 1)
		_expect(game.station.cleared == 1 and game.cash == 135, "street earnings are added to existing cash")
		_enter_station_wave(game)
		game.hero.max_hp = 160
		game.attack_bonus = 12
		game.supply_attack_scale = 1.0
		game.supply_damage_scale = 1.0
		_wait_for_loss(game)
		_expect(game.state == "lost", "retry fixture loses after earning a wave reward")
		game.retry_checkpoint()
		_expect(game.hero.hp == (88 if entry_hp == 43 else 108) and game.hero.max_hp == 125,
			"a normal retry rounds the 70% minimum up and preserves higher entry HP")
		_expect(game.cash == 75 and game.attack_bonus == 3
			and game.supply_attack_scale == 1.2 and game.supply_damage_scale == 0.8,
			"the paid wave rolls back without removing the street entry wallet, attack or supplies")
		if entry_hp == 43:
			for attempt in range(2, 4):
				_enter_station_wave(game)
				_wait_for_loss(game)
				if attempt == 2:
					game.retry_checkpoint()
			game.retry_checkpoint(true)
			_expect(game.hero.hp == 125 and game.station.cleared == 0,
				"accepted assistance fills past the usual 70% minimum")
	return true


func _test_station_reward_health() -> bool:
	var game := Combat.new()
	var health_after := [80, 80, 85, 80, 80, 85, 80, 80, 85, 80, 80, 90]
	var wallet_after := [60, 80, 100, 120, 140, 160, 180, 200, 270, 290, 310, 390]
	for wave in 12:
		game.hero.hp = 80
		if wave == 9:
			_enter_station_wave(game)
			_expect(game.cargo_has_top and not game.cargo_is_cart, "luggage storage offers a cargo pile")
		game.hero.invuln = 120.0
		_fight_encounter(game, false, false, wave + 1)
		_expect(game.station.cleared == wave + 1 and game.cash == wallet_after[wave]
			and game.hero.hp == health_after[wave], "wave %d pays once and only segment clears heal" % (wave + 1))
	return true


func _test_cart_charge() -> bool:
	for dodge: bool in [false, true]:
		var game := Combat.new()
		_fight_encounter(game, false, false, 1)
		_enter_station_wave(game)
		if game.enemies.size() != 1 or game.station.cleared != 1:
			return false
		var cart: Combat.Fighter = game.enemies[0]
		var arrived := 0.0
		while cart.pose != "warn" and arrived < 3.0:
			game.step(FRAME, Vector2.RIGHT, false, false, false)
			arrived += FRAME
		_expect(cart.pose == "warn" and arrived >= 0.5, "cart warns only after half a second on screen")
		var warned_at := cart.pos
		var direction := cart.facing
		var hp := game.hero.hp
		var warmup := 0.0
		while cart.pose == "warn" and warmup < 1.0:
			game.step(FRAME, Vector2.UP if dodge else Vector2.ZERO, false, false, false)
			warmup += FRAME
		_expect(warmup >= 0.59 and warmup <= 0.63 and cart.pose == "charge", "a visible 0.6 second tell precedes the cart's charge")
		for frame in 50:
			game.step(FRAME, Vector2.ZERO, false, false, false)
			if game.hero.pose == "knocked_down" or cart.pose != "charge":
				break
		_expect(cart.pos.y == warned_at.y and cart.facing == direction and (cart.pos.x - warned_at.x) * direction > 0,
			"the charge follows its announced lane and direction")
		if dodge:
			_expect(game.hero.hp == hp, "moving up out of the marked lane evades the entire charge")
		else:
			_expect(game.hero.hp == hp - 18 and game.hero.pose == "knocked_down", "staying in the lane takes a single heavy hit")
			for frame in 40:
				if game.hero.pose != "knocked_down":
					break
				game.step(FRAME, Vector2.ZERO, false, false, false)
			_expect(game.hero.invuln >= 1.18 and game.hero.invuln <= 1.20, "getting up grants a full 1.2 seconds of immunity")
	return true


func _test_station_reentry() -> bool:
	var game := Combat.new()
	_enter_station_wave(game)
	var fighter: Combat.Fighter = game.enemies[0]
	var hp := game.hero.hp
	# Feed a view that has scrolled past the foe to exercise the full recovery timeout.
	for frame in 299:
		game.step(FRAME, Vector2.ZERO, false, false, false, 1200.0)
	_expect(fighter.pos.x < 1200.0 and game.hero.hp == hp and fighter.pose != "warn",
		"offscreen opponents pursue without starting an attack")
	for frame in 5:
		game.step(FRAME, Vector2.ZERO, false, false, false, 1200.0)
	_expect(fighter.pos.x >= 1280.0 and fighter.pos.x < 2480.0 and fighter.hp == fighter.max_hp,
		"after five seconds the opponent returns near the visible edge with the same health")
	_expect(game.hero.hp == hp and game.cash == 0, "reentry deals no immediate damage and earns no rewards")
	return true


func _test_movement() -> bool:
	var game := Combat.new()
	var start: Vector2 = game.hero.pos
	game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(not game.started and game.hero.pos == start, "idle game waits for input")

	game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.started and game.hero.pos.x > start.x, "direction starts the game and moves the hero")
	game.step(FRAME, Vector2.LEFT, false, false, true)
	_expect(game.hero.height > 0.0 and game.hero.facing == -1, "jump raises the hero while moving")
	return true


func _test_attacks() -> bool:
	var game := Combat.new()
	_enter_station_wave(game)
	var enemy: Combat.Fighter = game.enemies[0]
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(game.hero.pose == "punch" and enemy.hp == enemy.max_hp, "an out-of-range punch misses")

	# Approach the first opponent before either fighter is in striking range.
	for frame in range(130):
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		if enemy.pos.x - game.hero.pos.x < 135.0:
			break
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(enemy.hp < enemy.max_hp and enemy.pose == "hurt", "punch damages and staggers an opponent in range")

	for frame in range(80):
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		if game.can_attack() and enemy.pos.x - game.hero.pos.x < 120.0:
			break
	var after_punch: int = enemy.hp
	game.step(FRAME, Vector2.ZERO, false, true, false)
	_expect(game.hero.pose == "kick" and enemy.hp < after_punch, "kick lands after punch recovery")
	_expect(game.cash == 0, "damage alone does not award cash")
	return true


func _test_jump_dodge() -> bool:
	var game := Combat.new()
	_enter_station_wave(game)
	var enemy: Combat.Fighter = game.enemies[0]
	game.step(FRAME, Vector2.ZERO, true, false, false)
	for frame in range(250):
		game.step(FRAME, Vector2.ZERO, false, false, false)
		if enemy.pose == "warn":
			break
	_expect(enemy.pose == "warn", "first opponent shows a windup")
	for frame in range(10):
		game.step(FRAME, Vector2.ZERO, false, false, false)
	for frame in range(20):
		game.step(FRAME, Vector2.ZERO, false, false, true)
		if enemy.pose == "punch":
			break
	_expect(enemy.pose == "punch" and game.hero.pose == "jump", "opponent strikes while the hero is airborne")
	_expect(game.hero.hp == game.hero.max_hp, "jump clears the enemy strike")
	return true


func _test_loss_and_reset() -> bool:
	var game := Combat.new()
	_enter_station_wave(game)
	game.step(FRAME, Vector2.ZERO, true, false, false)
	var warned: bool = false
	var took_damage: bool = false
	for frame in range(2000):
		game.step(FRAME, Vector2.ZERO, false, false, false)
		for enemy: Combat.Fighter in game.enemies:
			if enemy.pose == "warn" and game.hero.hp == game.hero.max_hp:
				warned = true
		if game.hero.hp < game.hero.max_hp and not took_damage:
			took_damage = true
			_expect(game.hero.pose == "hurt" and is_equal_approx(game.hero.invuln, 0.75), "ordinary hit grants 0.75 seconds of immunity")
		if game.state == "lost":
			break
	_expect(warned and took_damage, "opponents telegraph before first damage")
	_expect(game.state == "lost" and game.hero.hp == 0, "an undefended hero loses")
	game.retry_checkpoint()
	_expect(game.state == "fight" and game.started and game.stage == 0 and game.station.cleared == 0, "retry returns to the station entrance before the first encounter")
	game.reset()
	_expect(game.state == "fight" and not game.started and game.stage == 0, "reset returns to station and awaits input")
	_expect(game.cash == 0 and game.hero.hp == game.hero.max_hp and game.enemies.is_empty(), "reset restores health, cash, and pending encounters")
	return true


func _test_plaza_pulse() -> bool:
	for retreat: bool in [false, true]:
		var game := Combat.new()
		_fight_encounter(game)
		_walk_to_exit(game)
		_enter_station_wave(game)
		_expect(game.stage == 1 and game.station.elapsed >= 1.0 and game.station.elapsed <= 2.0,
			"plaza triggers after 1–2 seconds of forward movement")
		if game.enemies.size() != 1:
			return false
		var machine: Combat.Fighter = game.enemies[0]
		_expect(machine.kind == Combat.Station.SPEAKER_KIND and machine.pos.x > game.hero.pos.x,
			"the plaza introduces its speaker alone from the front")
		for frame in 240:
			game.step(FRAME, Vector2.RIGHT, false, false, false)
			if machine.pose == "warn":
				break
		if machine.pose != "warn":
			return false
		var hp := game.hero.hp
		var start_x := game.hero.pos.x
		var elapsed := 0.0
		while machine.pose == "warn" and elapsed < 1.2:
			game.step(FRAME, Vector2.LEFT if retreat else Vector2.ZERO, false, false, false)
			elapsed += FRAME
		_expect(elapsed >= 0.98 and machine.pose == "pulse", "the speaker gives a one-second area tell")
		if retreat:
			_expect(game.hero.hp == hp, "retreating beyond the pulse radius avoids damage")
		else:
			_expect(game.hero.hp == hp - 13 and game.hero.pos.x < start_x - 80.0,
				"the pulse damages and knocks back a hero who stays in range")
	return true


func _test_plaza_retry() -> bool:
	var game := Combat.new()
	_fight_encounter(game)
	game.hero.hp = 25
	_walk_to_exit(game)
	_expect(game.stage == 1 and game.cash == 390 and game.hero.hp == 25, "the plaza starts with the station winnings and current HP")
	_fight_encounter(game, false, false, 1)
	_enter_station_wave(game)
	_wait_for_station_foes(game, 3)
	var opening: Array[int] = []
	for enemy: Combat.Fighter in game.enemies:
		opening.append(enemy.max_hp)
	_expect(opening.size() == 3 and game.cash == 450, "clearing the speaker pays once and reveals the mixed wave")
	_wait_for_loss(game)
	if game.state != "lost":
		return false
	game.retry_checkpoint()
	_expect(game.cash == 390 and game.hero.hp == 70 and game.station.cleared == 0 and game.hero.pos.x == 300.0,
		"plaza retry rolls back the wave bonus and restores at least 70 percent HP")
	_fight_encounter(game, false, false, 1)
	_enter_station_wave(game)
	_wait_for_station_foes(game, 3)
	var replay: Array[int] = []
	for enemy: Combat.Fighter in game.enemies:
		replay.append(enemy.max_hp)
	_expect(replay == opening, "the plaza preserves its mixed wave across a retry")
	_fight_encounter(game)
	_walk_to_exit(game)
	_expect(game.stage == 2 and game.cash == 780, "two street clears bring exactly $780 to Green River")
	return true


func _plaza_bridge() -> Combat:
	var game := Combat.new()
	_fight_encounter(game)
	_walk_to_exit(game)
	_fight_encounter(game, false, false, 10)
	_enter_station_wave(game)
	_wait_for_station_foes(game, 5)
	return game


func _kingpin(game: Combat) -> Combat.Fighter:
	for enemy in game.enemies:
		if enemy._style == "kingpin":
			return enemy
	return null


func _test_plaza_kingpin() -> bool:
	var game := _plaza_bridge()
	var kingpin := _kingpin(game)
	if game.enemies.size() != 5 or kingpin == null or game.station.cleared != 10:
		_expect(false, "the bridge pairs the kingpin with four foes in wave eleven")
		return false
	var speaker := game.enemies[0]
	_expect(speaker.kind == Station.SPEAKER_KIND and speaker.hp == 88, "the bridge speaker still opens the wave")
	_expect(kingpin.kind == 2 and kingpin.hp == 180 and kingpin.max_hp == 180 and not kingpin.elite,
		"the bridge reinforcement is a full-health kingpin")
	game.hero.hp = 70
	_expect(game.call_team(), "the team can attack the bridge crowd")
	game.step(Combat.TEAM_DURATION, Vector2.ZERO, false, false, false)
	_expect(game.enemies.size() == 1 and kingpin.hp == 30 and kingpin.pose == "knocked_down"
		and game.state == "fight" and game.cash == 680, "team damage leaves the kingpin alive and the arena locked")
	_expect(game.energy == 8 and not game.call_team(), "a single remaining bar cannot summon the team again")
	game.energy = 16
	_expect(game.call_team(), "a second team attack can finish the kingpin after refilling")
	game.step(Combat.TEAM_DURATION, Vector2.ZERO, false, false, false)
	_expect(game.state == "fight" and game.station.cleared == 11 and game.cash == 700 and game.hero.hp == 70,
		"the bridge pays only the wave reward and keeps the exit closed")
	for frame in 180:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(not game.station.active and game.enemies.is_empty(), "the guardian waits for the player to advance")
	_fight_encounter(game)
	_expect(game.state == "clear" and game.cash == 780, "only the guardian pays the remaining plaza reward")
	return true


func _test_kingpin_strikes() -> bool:
	# Isolate the opening punch before the full crowd can advance his attack cycle.
	var game := Combat.new()
	game.stage = 1
	game.station = Station.new(1)
	game.station.cleared = 10
	var bridge: Dictionary = game.station.waves[10]
	bridge.foes = [bridge.foes[1]]
	bridge.erase("rear")
	game.hero.pos.x = bridge.at
	_enter_station_wave(game)
	var kingpin := _kingpin(game)
	if kingpin == null:
		return false
	kingpin.hp = 30
	for strike: Array in [["kingpin", 57, 18], ["kingpin_jab", 27, 10], ["kingpin", 57, 0]]:
		for frame in 240:
			if kingpin.pose == "warn":
				break
			game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(kingpin.pose == "warn" and kingpin.street_move == strike[0], "the kingpin announces %s" % strike[0])
		var health := game.hero.hp
		for frame in strike[1] - 1:
			game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(kingpin.pose == "warn" and game.hero.hp == health, "%s is safe through its warning" % strike[0])
		var counter: bool = strike[2] == 0
		# The bridge approach can leave the kingpin on either side after knockback.
		var aim := Vector2(signf(kingpin.pos.x - game.hero.pos.x), 0) if counter else Vector2.ZERO
		game.step(FRAME, aim, false, counter, false)
		game.step(FRAME, Vector2.ZERO, false, false, false)
		if counter:
			_expect(kingpin.pose == "hurt" and kingpin.hp == 6 and game.hero.hp == health,
				"a last-moment kick interrupts the returning heavy punch")
		else:
			_expect(kingpin.pose == "punch" and game.hero.hp == health - strike[2], "%s hits on cue" % strike[0])
	return true


func _test_heavy_punch_armor() -> bool:
	var game := Combat.new()
	_fight_encounter(game)
	_walk_to_exit(game)
	_fight_encounter(game, false, false, 3)
	_enter_station_wave(game)
	var heavy: Combat.Fighter
	for enemy: Combat.Fighter in game.enemies:
		if enemy._style == "heavy" and enemy.max_hp == 74:
			heavy = enemy
			break
	if heavy == null:
		_expect(false, "the plaza side-door wave opens with the heavy enemy")
		return false
	for frame in 180:
		if heavy.pose == "warn":
			break
		var toward := heavy.pos - game.hero.pos
		var move := Vector2(1.0 if toward.x > 70.0 else 0.0, signf(toward.y) if absf(toward.y) > 8.0 else 0.0)
		game.step(FRAME, move, false, false, false)
	_expect(heavy.pose == "warn" and not heavy.has_armor(), "winding up does not grant armor")
	for frame in 60:
		if heavy.has_armor():
			break
		# Step out of punch reach for the strike, then counter during its active pose.
		var move := Vector2.LEFT if heavy.pos.x - game.hero.pos.x < 135.0 else Vector2.ZERO
		game.step(FRAME, move, false, false, false)
	var armored: bool = heavy.pose == "punch" and heavy.has_armor()
	_expect(armored, "armor is visible during the punch")
	if not armored:
		return false
	var before := heavy.hp
	game.step(FRAME, Vector2.RIGHT, false, true, false)
	_expect(heavy.hp == before - 24 and heavy.pose == "punch", "a counterkick damages armor without interrupting the punch")
	for frame in 20:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(not heavy.has_armor(), "armor ends with the punch")
	return true


func _test_night_street() -> bool:
	var game := Combat.new()
	_reach_river(game)
	game.buy(1)
	game.buy(2)
	_walk_to_exit(game)
	_fight_encounter(game, true)
	_walk_to_exit(game)
	_enter_station_wave(game)
	if game.stage != 4 or game.enemies.size() != 1:
		return false
	var stall: Combat.Fighter = game.enemies[0]
	_expect(stall.kind == Combat.Station.STALL_KIND, "the night market introduces the stall cart alone")
	for frame in 240:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		if stall.pose == "warn":
			break
	_expect(stall.pose == "warn" and stall.pos.x < game.station.forward_limit() - 32,
		"the stall deploys with room to slip around its rear before the wave boundary")
	if stall.pose != "warn":
		return false
	game.step(FRAME, Vector2.ZERO, false, true, false)
	_expect(stall.hp == stall.max_hp, "the rising canopy blocks a frontal kick")
	var facing := stall.facing
	var approach_hp := game.hero.hp
	var lateral := Vector2.DOWN if stall.pos.y < 600.0 else Vector2.UP
	for frame in 26:
		game.step(FRAME, lateral, false, false, false)
	for frame in 24:
		game.step(FRAME, Vector2(-facing, 0), false, false, false)
	for frame in 30:
		var move := -lateral if absf(game.hero.pos.y - stall.pos.y) >= 40.0 else Vector2.ZERO
		if move == Vector2.ZERO:
			_expect(stall.pose == "canopy", "the rear counter lands while the canopy is open")
			game.step(FRAME, Vector2(facing, 0), false, true, false)
			break
		game.step(FRAME, move, false, false, false)
	_expect(game.hero.hp == approach_hp and stall.hp < stall.max_hp and stall.pose == "hurt",
		"stepping around the canopy lets the hero strike its unguarded rear during deployment")
	_fight_encounter(game, false, false, 1)
	_expect(game.station.cleared == 1, "the cart can be defeated without receiving reinforcements")
	if game.station.cleared != 1:
		return false
	var clear_time := game.station.elapsed
	_enter_station_wave(game)
	_expect(game.station.elapsed - clear_time >= 0.5 and game.station.elapsed - clear_time <= 3.0,
		"walking through the cleared night market reaches the next landmark")
	_expect(game.station.rear_notice == 1.0 and game.enemies.size() == 1,
		"the rear cue precedes the ambush while the first front opponent arrives alone")
	for frame in 59:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.enemies.size() == 1 and game.station.rear_pending, "the left reinforcement waits a full second")
	var elapsed := 59.0 * FRAME
	while game.enemies.size() == 1 and elapsed < 1.35:
		game.step(FRAME, Vector2.ZERO, false, false, false)
		elapsed += FRAME
	if game.enemies.size() != 2:
		return false
	var rear: Combat.Fighter = game.enemies[1]
	_expect(elapsed >= 1.1 and elapsed <= 1.3 and rear.pos.x <= game.hero.pos.x - 215.0 and rear.facing == 1,
		"the rear enemy arrives separately at a safe distance behind the hero")
	var within_limits := true
	var attackers := {}
	game.hero.hp = game.hero.max_hp
	for frame in 380:
		game.step(FRAME, Vector2.ZERO, false, false, false)
		var attacking := 0
		for enemy: Combat.Fighter in game.enemies:
			if enemy.pose in ["warn", "punch", "charge", "pulse", "canopy"]:
				attacking += 1
				attackers[enemy] = true
		within_limits = within_limits and attacking <= 1 and game.enemies.size() <= 3
	_expect(within_limits and attackers.size() == 3,
		"all three night ambushers take turns while at most one attacks at a time")
	return true


func _test_campaign() -> bool:
	var game := Combat.new()
	_fight_encounter(game)
	_expect(game.state == "clear" and game.cash == 390, "the grouped wave rewards and one-time station bonus total $390")
	var hp_on_clear := game.hero.hp
	# Check the marked threshold after the porter has landed.
	for frame in ceili(Station.PORTER_FALL_TIME / FRAME):
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.stage == 0 and game.cash == 390 and game.hero.hp == hp_on_clear,
		"waiting after the final wave does not pay or heal again")
	for frame in 60:
		if game.hero.pos.x <= game.station.exit_x - 20.0:
			break
		game.step(FRAME, Vector2.LEFT, false, false, false)
	var exit_x := game.station.exit_x
	var x_before_exit := 0.0
	for frame in range(300):
		x_before_exit = game.hero.pos.x
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		if game.stage == 1:
			break
	_expect(game.stage == 1 and game.state == "fight" and game.enemies.is_empty(), "plaza starts with room to approach the first landmark")
	_expect(game.hero.hp == hp_on_clear, "the street exit adds no further recovery")
	_expect(x_before_exit > exit_x - 6.0 and x_before_exit < exit_x, "the station exit opens at its marked threshold")
	_fight_encounter(game)
	_expect(game.stage == 1 and game.state == "clear" and game.cash == 780 and game.enemies.is_empty(), "defeating the plaza encounter awards its cash and opens the exit")
	game.hero.hp = 13
	_walk_to_exit(game)
	_expect(game.stage == 2 and game.state == "rest" and game.cash == 780 and game.enemies.is_empty(), "plaza exit reaches the river with the earned cash and no enemies")
	_expect(game.hero.hp == 70, "the river raises health to the 70 percent minimum on arrival")
	var river_start: Vector2 = game.hero.pos
	var attack_count: int = game.attack_count
	for frame in range(90):
		game.step(FRAME, Vector2.RIGHT, true, true, false)
	_expect(game.stage == 2 and game.hero.pos.x > river_start.x and game.attack_count == attack_count, "river allows movement and suppresses attacks")
	for frame in range(1200):
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.stage == 2 and game.state == "rest", "rest waits indefinitely for the player to leave")
	_walk_to_exit(game)
	_expect(game.stage == 3 and game.state == "fight" and game.enemies.size() == 1 and game.enemies[0].kind == 3, "leaving without buying reaches the market miniboss")
	return true


func _test_river_purchases() -> bool:
	var game := Combat.new()
	var outside_message: String = game.buy(0)
	_expect(not outside_message.is_empty() and game.cash == 0 and game.hero.hp == 100, "station rejects purchases")
	_reach_river(game)
	game.hero.hp = 20
	for index in [-1, 5]:
		var invalid_message: String = game.buy(index)
		_expect(not invalid_message.is_empty() and game.cash == 780 and game.hero.hp == 20, "invalid menu selection leaves wallet and health intact")
	var heal_message: String = game.buy(0)
	_expect(not heal_message.is_empty() and game.cash == 690 and game.hero.hp == 60, "tea heals 40 HP and costs NT$90")
	game.buy(1)
	_expect(game.cash == 450 and game.hero.hp == 115 and game.hero.max_hp == 115, "meal increases max HP and fully heals")
	game.buy(0)
	game.buy(1)
	_expect(game.cash == 450 and game.hero.max_hp == 115, "full health and the max HP cap prevent waste")
	game.cash = 270
	game.buy(2)
	_expect(game.cash == 270 and game.attack_bonus == 0, "the snack cannot be bought with $270")
	game.cash = 320
	game.buy(2)
	_expect(game.cash == 0 and game.attack_bonus == 3, "the snack can use the exact balance")
	game.cash = 320
	game.buy(2)
	_expect(game.cash == 320 and game.attack_bonus == 3, "repeat attack upgrades do not charge")
	game.hero.hp = 110
	game.buy(0)
	_expect(game.cash == 230 and game.hero.hp == 115, "healing tops out at the upgraded max HP")
	game.cash = 400
	game.buy(3)
	game.buy(4)
	_expect(game.cash == 70 and game.supply_damage_scale == 0.8 and game.supply_attack_scale == 1.2,
		"both next-fight snacks can be purchased and active together")
	game.cash = 400
	game.buy(3)
	game.buy(4)
	_expect(game.cash == 400, "the same rest stop rejects repeat tactical purchases")
	game.cash = 89
	game.hero.hp = 90
	game.buy(0)
	_expect(game.cash == 89 and game.hero.hp == 90, "insufficient funds leave wallet and health intact")
	game.reset()
	_expect(game.cash == 0 and game.hero.hp == 100 and game.hero.max_hp == 100 and game.attack_bonus == 0, "new game removes purchased upgrades")
	return true


func _enter_market() -> Combat:
	var game := Combat.new()
	_reach_river(game)
	_walk_to_exit(game)
	return game


func _test_market_boss() -> bool:
	MarketCases.new().run(_enter_market, _expect)
	var game := Combat.new()
	_reach_river(game)
	game.buy(1)
	game.buy(2)
	_walk_to_exit(game)
	_fight_encounter(game, true)
	_expect(game.state == "clear" and game.enemies.is_empty() and game.hero.hp > 0, "held kick with purchased upgrades clears the market")
	game.retry_checkpoint()
	_expect(game.state == "clear" and game.stage == 3, "retry leaves the cleared market awaiting the exit")
	_walk_to_exit(game)
	_expect(game.state == "fight" and game.stage == 4, "the right exit from the market opens the night market")
	return true


func _test_market_retry() -> bool:
	var game := Combat.new()
	_reach_river(game)
	game.buy(1)
	game.hero.hp = 82
	game.buy(3)
	game.buy(4)
	_walk_to_exit(game)
	_expect(game.enemies[0].hp == 510 and game.hero.hp == 82, "the market begins at the player's entry health")
	for attempt in range(1, 5):
		var initial_hp := game.hero.hp
		for frame in range(300):
			game.step(FRAME, Vector2.ZERO, false, false, false)
			if game.hero.hp < initial_hp:
				break
		_expect(initial_hp - game.hero.hp == 12, "the first sidekick deals 12 HP with the defensive snack")
		_wait_for_loss(game)
		_expect(game.state == "lost" and game.hero.hp == 0, "idle play loses the boss challenge")
		_expect(game.can_accept_boss_assistance() == (attempt >= 3), "boss aid is offered after three losses even after a return to the stall")
		if attempt < 3:
			game.retry_boss(true)
			_expect(game.state == "lost", "early assistance leaves the failed fight unchanged")
		if attempt == 2:
			game.retry_checkpoint()
			_expect(game.stage == 2 and game.started and game.state == "rest" and game.enemies.is_empty(),
				"returning to the river skips the streets and restores an active rest stop")
			_expect(game.cash == 780 and game.hero.max_hp == 100 and game.hero.hp == 100
				and game.supply_damage_scale == 1.0 and game.supply_attack_scale == 1.0,
				"returning to the stall restores the pre-purchase wallet, growth, health and supplies")
			game.buy(1)
			game.hero.hp = 82
			game.buy(3)
			game.buy(4)
			_walk_to_exit(game)
		elif attempt < 4:
			game.retry_boss()
		_expect(game.cash == 210 and game.hero.max_hp == 115, "boss retries preserve purchases or allow buying them again")
		if attempt < 4:
			_expect(game.stage == 3 and game.state == "fight" and game.enemies[0].hp == 510
				and game.hero.hp == 82 and not game.boss_assisted and not game.market.enraged,
				"immediate retry restores entry life and restarts the boss at full health in phase one")
	game.retry_boss(true)
	_expect(game.hero.hp == 115 and game.boss_assisted, "accepted boss aid retries at full health")
	for frame in range(300):
		game.step(FRAME, Vector2.ZERO, false, false, false)
		if game.hero.hp < 115:
			break
	_expect(game.hero.hp == 105, "defensive snack and aid multiply to 68 percent received damage")
	_wait_for_loss(game)
	game.retry_boss()
	_expect(game.hero.hp == 115 and game.boss_assisted, "aid persists for retries of the same boss")
	game.hero.pos.x = game.enemies[0].pos.x - 135.0
	game.step(FRAME, Vector2.ZERO, false, true, false)
	_expect(game.enemies[0].hp == 503, "the offensive snack still increases damage after a retry")
	_fight_encounter(game, false, true)
	_expect(game.state == "clear" and game.cash == 510 and not game.boss_assisted
		and game.supply_attack_scale == 1.0 and game.supply_damage_scale == 1.0,
		"boss victory awards the same cash and ends aid and next-fight effects")
	return true


func _test_ultimate_boss() -> bool:
	var game := _enter_market()
	var wallet := game.cash
	_expect(game.use_special(0.9, Vector2.UP, 1) and game.super_kind == "ultimate" and game.energy == 0,
		"three bars override directional selection at the market entrance")
	game.step(game.super_duration(), Vector2.ZERO, false, false, false)
	_expect(game.enemies[0].hp == 270 and game.boss_stun == 3.0 and game.energy == 0,
		"the ultimate damages and stuns the surviving boss once without recharging")
	game.state = "lost"
	game.retry_boss()
	_expect(game.energy == 24 and game.boss_stun == 0.0 and game.enemies[0].hp == 510,
		"retry restores entry energy and clears ultimate stun")
	game.enemies[0].hp = 1
	_expect(game.use_special(1.0, Vector2.ZERO, 1), "the ultimate can start again after retry")
	game.step(game.super_impact_time(), Vector2.ZERO, false, false, false)
	_expect(game.state == "fight" and game.cash == wallet and game.enemies[0].hp == 0,
		"keep the defeated boss through the ultimate's follow-through")
	game.step(game.super_duration() - game.super_time, Vector2.ZERO, false, false, false)
	_expect(game.state == "clear" and game.cash == wallet + 300 and game.enemies.is_empty()
		and game.super_time < 0.0 and game.boss_stun == 0.0, "the ultimate ends with a single boss reward and no stun")
	return true


func _test_boss_rewards() -> bool:
	var game := _enter_market()
	var wallet := game.cash
	game.hero.hp = 61
	game.enemies[0].hp = 1
	for frame in range(240):
		if game.state != "fight":
			break
		game.step(FRAME, Vector2.RIGHT, false, true, false)
	var victory_hp := game.hero.hp
	_expect(game.state == "clear" and game.cash == wallet + 300 and victory_hp == 91,
		"defeating the first boss immediately pays $300 and heals 30 HP")
	for frame in 90:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_walk_to_exit(game)
	_expect(game.stage == 4 and game.cash == wallet + 300 and game.hero.hp == victory_hp,
		"waiting and exiting after a boss victory do not award the reward again")
	return true


func _enter_museum() -> Combat:
	var game := _enter_market()
	_fight_encounter(game, false, true)
	_walk_to_exit(game)
	_fight_encounter(game)
	_walk_to_exit(game)
	_advance_to_museum(game)
	return game


func _advance_to_museum(game: Combat) -> void:
	_walk_to_exit(game)
	if game.stage == 28:
		_fight_encounter(game)
		_walk_to_exit(game)


func _test_museum_boss() -> bool:
	var game := _enter_museum()
	if game.stage != 6 or game.enemies.is_empty():
		return false
	MuseumCases.new().run(_enter_museum, _advance_to_museum, _expect)
	return true


func _enter_executive() -> Combat:
	var game := _enter_museum()
	for stage in [6, 7]:
		if game.stage != stage:
			break
		_fight_encounter(game, false, true)
		_walk_to_exit(game)
	# Compare executive attacks at the same shop-entry HP across random street lineups.
	game.hero.hp = 70
	_walk_to_exit(game)
	return game


func _test_executive_boss() -> bool:
	var game := _enter_executive()
	if game.stage != 9 or game.enemies.is_empty():
		return false
	game.hero.pos = game.enemies[0].pos - Vector2(70.0, 0.0)
	var health := game.hero.hp
	game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.enemies[0].pose == "warn", "close approach announces the son's flying kick")
	for frame in 26:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.hero.hp == health, "the 0.45-second flying kick tell is safe")
	game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.hero.hp == health - 13 and game.enemies[0].pose == "kick",
		"the son's flying kick connects only as announced")
	ExecutiveCases.new().run(_enter_executive, _expect)
	return true


func _test_checkpoint_retry() -> bool:
	var game := Combat.new()
	_reach_river(game)
	game.buy(1)
	game.buy(2)
	_walk_to_exit(game)
	_fight_encounter(game, true)
	_walk_to_exit(game)
	_fight_encounter(game)
	_walk_to_exit(game)
	_expect(game.stage == 5 and game.state == "rest", "night market exit reaches the second rest")
	if game.stage != 5 or game.state != "rest":
		return false
	_expect(game.checkpoint_stage == 5, "arriving at the park moves the checkpoint forward")
	var entry_cash: int = game.cash
	game.buy(1)
	game.buy(2)
	_expect(game.cash == entry_cash and game.hero.max_hp == 115 and game.attack_bonus == 3, "a second rest in the same chapter keeps purchase limits")
	var unprotected_hit := 0
	for attempt in range(2):
		game.hero.hp = 30
		game.buy(0)
		_expect(game.cash == entry_cash - 90 and game.hero.hp == 70, "tea purchases are available at the new checkpoint")
		if attempt == 1:
			game.buy(3)
			game.buy(4)
			_expect(game.cash == entry_cash - 420, "the park sells both next-fight snacks")
		_walk_to_exit(game)
		_expect(game.stage == 28 and game.checkpoint_stage == 5, "the museum plaza keeps the park checkpoint")
		_enter_station_wave(game)
		var initial_hp := game.hero.hp
		for frame in 360:
			game.step(FRAME, Vector2.ZERO, false, false, false)
			if game.hero.hp < initial_hp:
				break
		if attempt == 0:
			unprotected_hit = initial_hp - game.hero.hp
		else:
			_expect(unprotected_hit > 0 and initial_hp - game.hero.hp == roundi(unprotected_hit * 0.8),
				"the park defensive snack reduces received damage in the plaza")
			for wave in [3, 6, 9]:
				_fight_encounter(game, false, false, wave)
				_expect(game.station.cleared == wave and game.supply_attack_scale == 1.2
					and game.supply_damage_scale == 0.8, "both park snacks survive plaza wave %d" % wave)
		_fight_encounter(game)
		_expect(game.state == "clear" and game.supply_damage_scale == 1.0 and game.supply_attack_scale == 1.0,
			"clearing the plaza consumes the park's next-fight snacks")
		_walk_to_exit(game)
		_expect(game.stage == 6, "the plaza exit reaches the science museum boss")
		_wait_for_loss(game)
		_expect(game.state == "lost", "the science museum boss can defeat an undefended hero")
		game.retry_checkpoint()
		_expect(game.stage == 5 and game.state == "rest" and game.cash == entry_cash, "retry restores the park checkpoint's wallet on each attempt")
		_expect(game.hero.hp == 115 and game.hero.max_hp == 115 and game.attack_bonus == 3, "retry retains prior upgrades and restores HP")
		game.buy(1)
		game.buy(2)
		_expect(game.cash == entry_cash and game.supply_attack_scale == 1.0 and game.supply_damage_scale == 1.0,
			"returning to the park restores purchase limits and rolls back tactical dishes")
	return true


func _test_museum_assistance_scope() -> bool:
	var game := _enter_museum()
	for attempt in 3:
		_wait_for_loss(game)
		_expect(game.stage == 6 and game.state == "lost", "an undefended museum attempt ends in defeat")
		if attempt < 2:
			var cash := game.cash
			game.retry_boss()
			_expect(game.stage == 6 and game.museum != null and game.station == null and game.cash == cash,
				"immediate retry keeps the settled plaza reward and restarts only the museum boss")
	_expect(game.can_accept_boss_assistance(), "three museum losses unlock boss assistance")
	game.retry_boss(true)
	_expect(game.state == "fight" and game.boss_assisted, "accepting assistance restarts the museum boss")
	_wait_for_loss(game)
	_expect(game.state == "lost", "the assisted museum attempt can still end in defeat")
	game.retry_checkpoint()
	_expect(game.stage == 5 and game.state == "rest" and not game.is_assisted(),
		"the assisted boss retry returns to the park without active assistance there")
	_walk_to_exit(game)
	_expect(game.stage == 28 and game.station != null and not game.is_assisted(),
		"leaving the park replays the museum plaza without assistance")
	_enter_station_wave(game)
	var health := game.hero.hp
	for frame in 360:
		game.step(FRAME, Vector2.ZERO, false, false, false)
		if game.hero.hp < health:
			break
	_expect(health - game.hero.hp == 8, "the mummy deals its full damage while the boss still has assistance")
	_fight_encounter(game)
	game.hero.hp = 37
	var before := game.checkpoint_data()
	_walk_to_exit(game)
	_expect(game.stage == 6 and game.is_assisted() and game.hero.hp == 37,
		"returning to the museum restores assistance without healing plaza damage")
	game.hero.hp = 1
	for checkpoint in [before, game.checkpoint_data()]:
		var fresh := Combat.new()
		_expect(fresh.resume_checkpoint(checkpoint) and fresh.stage == 6 and fresh.is_assisted()
			and fresh.hero.hp == 37, "both checkpoints retain plaza HP even during the assisted museum fight")
	return true


func _reach_sogo() -> Combat:
	var game := Combat.new()
	while game.stage != 7:
		var stop := game.stage
		_fight_encounter(game, false, true)
		_walk_to_exit(game)
		if game.stage == stop:
			break
	return game


func _test_sogo_opening() -> bool:
	var game := _reach_sogo()
	_expect(game.stage == 7 and game.enemies.is_empty() and game.station != null,
		"SOGO opens into a scrollable street before the first encounter")
	if game.station == null:
		return false
	var elapsed := 0.0
	while game.enemies.is_empty() and elapsed < 3.0:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		elapsed += FRAME
	_expect(elapsed >= 1.0 and elapsed <= 2.0 and game.enemies.size() == 1,
		"the first landmark introduces a single local machine after a short approach")
	return true


func _test_sogo_volley() -> bool:
	var game := _reach_sogo()
	if game.station == null:
		return false
	_enter_station_wave(game)
	var loader := game.enemies[0]
	_expect(loader.kind == Combat.Station.LOADER_KIND, "the lone enemy is the department-store loader")
	for frame in 150:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		if loader.pose == "warn":
			break
	_expect(loader.pose == "warn", "the loader lifts a crate before throwing")
	var facing := loader.facing
	var lane := loader.pos.y
	var hero_hp := game.hero.hp
	var tell_frames := 0
	while game.station.projectiles.is_empty() and tell_frames < 60:
		game.step(FRAME, Vector2.DOWN, false, false, false)
		tell_frames += 1
	_expect(tell_frames >= 41 and tell_frames <= 43, "the first crate leaves after a 0.7-second tell")
	var peak_boxes := 0
	var locked := true
	for frame in 31:
		game.step(FRAME, Vector2.ZERO, false, false, false)
		peak_boxes = maxi(peak_boxes, game.station.projectiles.size())
		for box: Dictionary in game.station.projectiles:
			locked = locked and box.direction == facing and is_equal_approx(box.pos.y, lane)
	_expect(peak_boxes == 3 and locked, "three sequential crates stay on the announced course")
	_expect(game.hero.hp == hero_hp, "moving out of the marked lane evades the full volley")
	for frame in 150:
		var move := Vector2.UP if game.hero.pos.y > lane + 2.0 else Vector2.ZERO
		game.step(FRAME, move, false, false, false)
		if game.hero.hp < hero_hp:
			break
	_expect(game.hero.hp == hero_hp - 10, "a crate can hit a player who remains in the lane")
	return true


func _enter_sogo_elite(game: Combat, elite_wave: int) -> bool:
	_fight_encounter(game, false, false, elite_wave - 1)
	# Reinforcements keep their distance from the hero. Compare the same approach on retry.
	game.hero.pos = Vector2(game.station.waves[elite_wave - 1].at, 600)
	_enter_station_wave(game)
	return game.station.cleared == elite_wave - 1 and not game.enemies.is_empty()


func _test_sogo_retry() -> bool:
	var game := _reach_sogo()
	if game.station == null:
		return false
	var waves := game.station.waves.duplicate(true)
	var entry_cash := game.cash
	_fight_encounter(game, false, false, 1)
	_expect(game.cash == entry_cash + 60, "the first wave grants the standard $60")
	var checkpoint := 3
	var elite_wave := 5
	_fight_encounter(game, false, false, checkpoint)
	var checkpoint_hp := game.hero.hp
	_expect(game.station.cleared == checkpoint and game.cash == entry_cash + 100,
		"the first SOGO segment banks three wave rewards")
	if not _enter_sogo_elite(game, elite_wave):
		return false
	var elite := game.enemies[0]
	_expect(game.enemies.size() == 1 and elite.kind == Combat.Station.ELITE_KIND and elite.pose == "entry",
		"wave %d gives the elite a solo visible entry" % elite_wave)
	_expect(elite.hp == 180 and elite.max_hp == 180, "the elite loader can survive a 150 damage hit")
	_wait_for_station_foes(game, 2)
	if game.enemies.size() != 2:
		return false
	var companion := game.enemies[1]
	var lineup := [companion.kind, companion.pos]
	for frame in 240:
		var dx := elite.pos.x - game.hero.pos.x
		game.step(FRAME, Vector2(signf(dx) if absf(dx) > 75.0 else 0.0, 0), false, false, false)
		if elite.pose == "warn" and elite.street_move == "forks":
			break
	_expect(elite.pose == "warn" and elite.street_move == "forks",
		"the elite can wind up a separate close-range fork smash")
	for frame in 600:
		var offset := elite.pos - game.hero.pos
		var move := Vector2(signf(offset.x) if absf(offset.x) > 112.0 or offset.x * game.hero.facing < 0.0 else 0.0,
			signf(offset.y) if absf(offset.y) > 14.0 else 0.0)
		game.step(FRAME, move, false, true, false)
		if elite.hp == 0 or game.state == "lost":
			break
	var bounty_total := 170 + (20 if game.station.cleared == elite_wave else 0)
	_expect(elite.hp == 0 and game.cash == entry_cash + bounty_total,
		"defeating the elite awards exactly $50 in addition to wave rewards")
	if game.station.cleared == elite_wave:
		_enter_station_wave(game)
	game.hero.hp = 1
	_wait_for_loss(game)
	_expect(game.state == "lost", "the attempt can end after earning the elite bounty")
	game.retry_checkpoint()
	_expect(game.station.waves == waves, "SOGO retry keeps every wave, including the randomized rear arrivals")
	_expect(game.stage == 7 and game.cash == entry_cash + 100 and game.station.cleared == checkpoint
		and game.station.projectiles.is_empty() and game.hero.hp == maxi(70, checkpoint_hp),
		"SOGO retry restores checkpoint cash and health and resets failed waves and projectiles")
	if not _enter_sogo_elite(game, elite_wave):
		return false
	_wait_for_station_foes(game, 2)
	if game.enemies.size() != 2:
		return false
	var replayed := game.enemies[1]
	_expect([replayed.kind, replayed.pos] == lineup, "retry preserves the elite-wave companion")
	_fight_encounter(game)
	var total := 455
	_expect(game.state == "clear" and game.cash == entry_cash + total and game.station.cleared == 12,
		"SOGO pays $%d including a single $50 elite bounty" % total)
	_walk_to_exit(game)
	_expect(game.stage == 8 and game.state == "rest" and game.cash == entry_cash + total,
		"SOGO leads directly to the Dinghecuo shop")
	var shop_cash := game.cash
	game.buy(3)
	game.buy(4)
	_expect(game.cash == shop_cash - 330 and game.supply_damage_scale == 0.8 and game.supply_attack_scale == 1.2,
		"Dinghecuo offers both short-term supplies")
	game.buy(4)
	_expect(game.cash == shop_cash - 330, "Dinghecuo rejects buying the same effect twice")
	return true


func _test_later_upgrades_and_fight_retry() -> bool:
	var game := Combat.new()
	_reach_river(game)
	game.buy(1)
	game.buy(2)
	while game.stage != 8:
		var current_stage := game.stage
		_fight_encounter(game, false, true)
		_walk_to_exit(game)
		if game.stage == current_stage:
			return false
	var entry_cash := game.cash
	game.buy(1)
	game.buy(2)
	_expect(game.cash == entry_cash - 560 and game.hero.hp == 130 and game.hero.max_hp == 130 and game.attack_bonus == 6,
		"a new chapter allows both upgrades again")
	game.buy(1)
	game.buy(2)
	_expect(game.cash == entry_cash - 560 and game.hero.max_hp == 130 and game.attack_bonus == 6,
		"chapter two rejects repeat upgrades")
	_walk_to_exit(game)
	_fight_encounter(game, false, true)
	_expect(game.stage == 9 and game.state == "clear" and game.cash > entry_cash - 560,
		"the boss pays its reward on defeat")
	game.hero.hp = 42
	_walk_to_exit(game)
	_expect(game.stage == 10 and game.station != null, "the third chapter opens the mall street")
	if game.station == null:
		return false
	var wallet := game.cash
	var layout := game.station.waves.duplicate(true)
	_fight_encounter(game, false, false, 1)
	_expect(game.station.cleared == 1 and game.cash == wallet + 70, "a later street pays the first wave immediately")
	_enter_station_wave(game)
	_wait_for_loss(game)
	_expect(game.stage == 10 and game.state == "lost", "a later street attempt can fail after earning a wave reward")
	game.retry_checkpoint()
	_expect(game.state == "fight" and game.stage == 10 and game.cash == wallet,
		"late street retry stays at the same stop and rolls back the failed attempt reward")
	_expect(game.hero.hp == 91 and game.hero.max_hp == 130 and game.attack_bonus == 6,
		"late street retry keeps upgrades and restores the seven-tenths health floor")
	_expect(game.station.cleared == 0 and game.enemies.is_empty() and game.station.waves == layout,
		"retry starts from the entrance with the same wave layout")
	return true


func _test_late_local_enemies() -> bool:
	var patrol := _late_street(10)
	var shield := patrol.enemies[0]
	var slots := patrol.station.attack_limit
	patrol.station.attack_limit = 0
	for frame in range(140):
		patrol.step(FRAME, Vector2.RIGHT, false, shield.pos.x - patrol.hero.pos.x <= 155.0, false)
		if shield.block_time > 0.0:
			break
	_expect(shield.block_time > 0.0 and shield.hp == shield.max_hp, "the patrol shield stops a frontal strike")
	_expect(shield.pose != "warn" and patrol.hero.hp == 100, "the riposte waits when there is no attack slot")
	patrol.station.attack_limit = slots
	for frame in 30:
		if shield.pose == "warn":
			break
		patrol.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(shield.pose == "warn" and shield.street_move == "riposte" and patrol.hero.hp == 100,
		"the blocked strike triggers a distinct counter tell at kick range")
	for frame in 60:
		patrol.step(FRAME, Vector2.ZERO, false, false, false)
		if patrol.hero.hp < 100:
			break
	_expect(patrol.hero.hp == 87, "waiting in front of the shield exposes the player to its counter")

	var towing := _late_street(13)
	var tow := towing.enemies[0]
	var outbound := 0
	for frame in 270:
		towing.step(FRAME, Vector2.RIGHT if towing.hero.pos.x < 792.0 else Vector2.ZERO, false, false, false)
		if tow.pose == "warn" and not tow.rush_return:
			towing.hero.pos.y = 651.0
		if tow.pose == "charge" and not tow.rush_return:
			outbound = tow.facing
		if tow.pose == "warn" and tow.rush_return:
			break
	_expect(outbound != 0 and tow.rush_return and tow.facing == -outbound and tow._pose_time >= 0.59,
		"the tow truck brakes, signals the reversal, and locks the returning direction")
	_expect(towing.hero.pos.x >= 792.0 and towing.hero.pos.x < 798.0 and towing.hero.pos.y == 651.0 and towing.hero.hp == 100,
		"the hero reaches the safe edge outside the return warning")
	for frame in 70:
		towing.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(towing.hero.hp == 100, "the tow truck return misses the hero just outside the warning")

	var hospital := _late_street(16)
	var bed := hospital.enemies[0]
	var before := Vector2.ZERO
	for frame in 270:
		hospital.step(FRAME, Vector2.RIGHT, false, false, false)
		if bed.pose == "charge" and before == Vector2.ZERO:
			before = bed.pos
		if before != Vector2.ZERO and bed.pose != "charge":
			break
	_expect(before.distance_to(bed.pos) >= 330.0 and bed._recovery >= 1.5, "the gurney shoots across the lane before its recovery")

	var shopping := _late_street(19)
	var courier := shopping.enemies[0]
	for frame in 270:
		shopping.step(FRAME, Vector2.RIGHT, false, false, false)
		if courier.pose == "retreat":
			break
	var brake := courier.pos.x
	for frame in 12:
		shopping.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(courier.pose == "retreat" and absf(courier.pos.x - brake) >= 65.0,
		"the courier pulls away immediately after the lunge")

	var university := _late_street(22)
	_fight_encounter(university, false, false, 1)
	_enter_station_wave(university)
	var supported := false
	# Let the new four-foe formation close in before the broadcast.
	for frame in 280:
		university.step(FRAME, Vector2.ZERO, false, false, false)
		for enemy: Combat.Fighter in university.enemies:
			supported = supported or (enemy.kind != Station.BROADCAST_KIND and enemy.boost_time > 0.0)
		if supported:
			break
	_expect(supported, "the campus loudspeaker boosts nearby enemies when it broadcasts")

	for jump in [false, true]:
		var port := _late_street(25)
		var container := port.enemies[0]
		for frame in 220:
			port.step(FRAME, Vector2.ZERO if container.pose == "warn" else Vector2.RIGHT, false, false, false)
			if container.pose == "warn" and container._pose_time < 0.16:
				break
		var spawned := false
		for frame in 34:
			port.step(FRAME, Vector2.ZERO, false, false, jump and frame == 0)
			for projectile: Dictionary in port.station.projectiles:
				spawned = spawned or projectile.get("quake", false)
		_expect(spawned and port.hero.hp == (100 if jump else 84), "the moving container quake %s" %
			("passes under a timed jump" if jump else "hits a grounded player in its lane"))
	return true


func _test_pearl_wave() -> bool:
	for roll in [0, 1]:
		# The district alley uses bit 2 for the third wave.
		var street := Station.new(19, roll << 2)
		var restaurant: Dictionary = street.waves[1]
		var alley: Dictionary = street.waves[2]
		_expect(restaurant.landmark == "餐館街" and restaurant.foes.size() == 4
			and restaurant.foes[0][2] == Station.PEARL_KIND and restaurant.foes[0][3] == "pearl"
			and alley.foes[0][3] == "courier" and alley.foes[1][3] == "heavy"
			and alley.foes[2][3] == "dash" and alley.rear[3] == ("dash" if roll == 0 else "melee"),
			"the restaurant opens with pearl and the alley has a rolled ambush %d" % roll)
	return true


func _test_pearl_volley() -> bool:
	for response in ["hold", "close", "cross", "jump", "sidestep"]:
		var game := _restaurant_wave()
		var machine := game.enemies[0]
		machine.pos.x = game.station.forward_limit() - 80.0
		game.hero.pos = machine.pos - Vector2(190.0, 0.0)
		game.station.attack_limit = 0
		for frame in 35:
			game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(machine.pose != "warn", "the pearl volley waits for a street attack slot")
		game.station.attack_limit = Station.ATTACK_LIMIT
		for frame in 60:
			game.step(FRAME, Vector2.ZERO, false, false, false)
			if machine.pose == "warn":
				break
		_expect(machine.pose == "warn" and machine.street_move == "pearl" and game.hero.hp == 100,
			"the pearl machine gives a ranged warning before damage (%s)" % response)
		if machine.pose != "warn":
			continue
		var origin := machine.pos
		var direction := machine.facing
		var tell_frames := 0
		while machine.pose == "warn" and tell_frames < 60:
			var movement := Vector2.ZERO
			if response == "cross" or (response == "close" and origin.x - game.hero.pos.x > 50.0):
				movement = Vector2.RIGHT
			if response == "sidestep":
				movement = Vector2.DOWN
			game.step(FRAME, movement, false, false, response == "jump" and tell_frames == 46)
			tell_frames += 1
		_expect(tell_frames in [54, 55] and machine.pos == origin and machine.facing == direction
			and machine.pose == "punch" and game.station.projectiles.is_empty(),
			"the pearl volley resolves in place at the end of the locked tell (%s)" % response)
		_expect(game.hero.hp == (88 if response == "hold" else 100),
			"the pearl volley does 12 damage for holding the lane and misses each counter (%s)" % response)
	return true


func _test_pearl_interrupt() -> bool:
	var game := _restaurant_wave()
	var machine := game.enemies[0]
	machine.pos.x = game.station.forward_limit() - 80.0
	game.hero.pos = machine.pos - Vector2(100.0, 0.0)
	game.hero.facing = 1
	for frame in 60:
		game.step(FRAME, Vector2.ZERO, false, false, false)
		if machine.pose == "warn":
			break
	if machine.pose != "warn":
		return false
	for frame in 48:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(machine.pose == "warn" and game.hero.height == 0.0 and game.hero.hp == 100,
		"a grounded player is in range at the end of the pearl warning")
	var hp_before := machine.hp
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(machine.pose == "hurt" and machine.hp == hp_before - 15 and machine.hp > 0,
		"a nonlethal punch immediately interrupts the pearl warning")
	for frame in 12:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.hero.hp == 100, "an interrupted pearl volley cannot hit at its original release time")
	return true


func _test_pearl_edge() -> bool:
	var game := _restaurant_wave()
	var machine := game.enemies[0]
	machine.pos.x = game.station.forward_limit()
	game.hero.pos = machine.pos - Vector2(160, 0)
	for frame in 180:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	var gap := machine.pos.x - game.hero.pos.x
	_expect(is_equal_approx(game.hero.pos.x, game.station.forward_limit()) and gap >= 0.0 and gap < 76.0
		and machine.pose == "idle" and game.hero.hp == 100,
		"the arena leaves room to enter the pearl machine's blind spot without a retreat loop")
	var hp_before := machine.hp
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(machine.hp == hp_before - 15, "the player can punch the pearl machine at the edge of the arena")
	return true


func _test_pearl_reentry() -> bool:
	var game := _restaurant_wave()
	var machine := game.enemies[0]
	machine.pos.x = game.station.forward_limit() - 80.0
	game.hero.pos = machine.pos - Vector2(190.0, 0.0)
	for frame in 29:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(machine.pose != "warn", "the pearl machine waits through on-screen entry protection")
	for frame in 5:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(machine.pose == "warn", "the pearl machine can warn once entry protection expires")
	for frame in 55:
		game.step(FRAME, Vector2.ZERO, false, false, false, 2500.0)
	_expect(machine.pose != "punch" and game.hero.hp == 100, "the pearl volley cancels when the machine leaves the view")
	for frame in 29:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(machine.pose != "warn", "the pearl machine honors entry protection on return")
	return true


func _restaurant_wave() -> Combat:
	var game := _late_street(19)
	_fight_encounter(game, false, false, 1)
	_enter_station_wave(game)
	var machine := game.enemies[0]
	var count := 4
	_wait_for_station_foes(game, count, 2500.0)
	_expect(game.enemies.size() == count and machine.kind == Station.PEARL_KIND,
		"the restaurant machine enters before its companion")
	game.enemies.assign([machine])
	game.hero.hp = game.hero.max_hp
	return game


func _late_street(stop: int) -> Combat:
	var game := Combat.new()
	game.stage = stop
	game.station = Station.new(stop, 0)
	_enter_station_wave(game)
	return game


func _test_local_human_strikes() -> bool:
	for sample: Array in [[28, "mummy", 1, 0.85, 180.0, 23.0], [29, "shopper", 2, 0.8, 135.0, 54.0]]:
		for edge: Vector2 in [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25)]:
			var game := _late_street(sample[0])
			_expect(game.enemies.size() == 1, "%s has a solo introduction" % sample[1])
			var foe := game.enemies[0]
			_expect(foe.kind == sample[2] and not foe.elite, "%s is an ordinary humanoid" % sample[1])
			foe.pos = Vector2(795, 600)
			game.hero.pos = Vector2(675, 600)
			for frame in 90:
				if foe.pose == "warn":
					break
				game.step(FRAME, Vector2.ZERO, false, false, false)
			_expect(foe.pose == "warn" and foe.street_move == sample[1], "%s announces its signature strike" % sample[1])
			game.hero.pos = foe.pos + Vector2(-float(sample[4]) - edge.x, float(sample[5]) + edge.y)
			var health := game.hero.hp
			var warning_frames := roundi(float(sample[3]) / FRAME)
			for frame in warning_frames - 1:
				game.step(FRAME, Vector2.ZERO, false, false, false)
			_expect(foe.pose == "warn" and game.hero.hp == health, "%s is safe through its warning" % sample[1])
			for frame in 2:
				game.step(FRAME, Vector2.ZERO, false, false, false)
			_expect(foe.pose == "punch" and (game.hero.hp < health) == (edge.x < 0.0 and edge.y < 0.0),
				"%s hits inside its announced reach and lane" % sample[1])
	return true


func _test_skater_charge() -> bool:
	for lane: float in [24.75, 25.25]:
		var game := _late_street(29)
		_fight_encounter(game, false, false, 1)
		_enter_station_wave(game)
		var foe := game.enemies[0]
		_expect(foe.kind == 1 and foe._style == "skater" and not foe.elite,
			"Outlet wave two opens with an ordinary skater")
		var count := 4
		_wait_for_station_foes(game, count, 2500.0)
		_expect(game.enemies.size() == count, "the skater's companions enter before isolating the charge")
		game.enemies.assign([foe])
		foe.pos = Vector2(1330, 600)
		game.hero.pos = Vector2(1210, 600)
		for frame in 90:
			if foe.pose == "warn":
				break
			game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(foe.pose == "warn" and foe.street_move == "skater", "the skater announces a charge")
		game.hero.pos.y = foe.pos.y + lane
		var origin := foe.pos
		var health := game.hero.hp
		for frame in 35:
			game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(foe.pose == "warn" and foe.pos == origin and game.hero.hp == health,
			"the skater holds still for its 0.6-second warning")
		for frame in 19:
			if foe.pose not in ["warn", "charge"]:
				break
			game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(foe.pose == "idle" and is_equal_approx(origin.x - foe.pos.x, 157.95) and foe.pos.y == origin.y,
			"the skater travels its full charge down the announced lane")
		_expect((game.hero.hp < health) == (lane < 25.0), "the skater hits only inside the announced lane")
	return true


func _test_full_campaign() -> bool:
	var district_waves := {7: 12, 10: 13, 13: 14, 16: 14, 19: 15, 22: 15, 29: 15, 25: 15}
	var district_rewards := {7: 455, 10: 533, 13: 533, 16: 533, 19: 611, 22: 611, 29: 546, 25: 611}
	var game := Combat.new()
	var rest_stages := [2, 5, 8, 11, 14, 17, 20, 23, 26]
	var boss_stages := [3, 6, 9, 12, 15, 18, 21, 24, 27]
	for stage in [0, 1, 2, 3, 4, 5, 28, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 30, 18, 19, 20, 21, 22, 23, 24, 29, 25, 26, 27]:
		_expect(game.stage == stage and game.hero.hp > 0, "the campaign reaches stop %d alive" % stage)
		if game.stage != stage:
			return false
		if stage == 28 or district_waves.has(stage):
			var wave_count: int = 12 if stage == 28 else district_waves[stage]
			_expect(game.station != null and game.station.waves.size() == wave_count,
				"stop %d opens a street with %d waves" % [stage, wave_count])
		if stage in rest_stages:
			_expect(game.state == "rest" and game.enemies.is_empty(), "stop %d is a safe rest" % stage)
			_expect(game.checkpoint_stage == stage, "stop %d becomes the current checkpoint" % stage)
		else:
			if stage == 15:
				_expect(game.traffic != null and game.enemies.is_empty() and game.chapter_boss == null,
					"traffic precedes the interchange boss")
				TrafficTactics.cross(game)
			var boss: bool = stage in boss_stages
			var expected_count: bool
			if game.station != null:
				expected_count = game.enemies.is_empty()
			else:
				expected_count = game.enemies.size() == 1 and game.enemies[0].kind == 3 if boss else game.enemies.size() >= 2
			_expect(game.state == "fight" and expected_count, "stop %d loads its fight" % stage)
			if not expected_count:
				return false
			var entry_cash := game.cash
			_fight_encounter(game, false, boss)
			if stage == 30:
				if game.state != "dialogue" or not game.has_ticket:
					_expect(false, "the no-shopping campaign reaches the bridge choice with the one-way ticket")
					return false
				game.answer_ghost(true)
				_expect(game.has_photo and game.cash == entry_cash, "the ghost leaves a photo without a cash reward")
			var outcome := "won" if stage == 27 else "clear"
			_expect(game.state == outcome and game.hero.hp > 0, "stop %d can be defeated without shopping (%s at %d HP)" % [stage, game.state, game.hero.hp])
			if game.state != outcome:
				return false
			if district_rewards.has(stage):
				_expect(game.cash == entry_cash + district_rewards[stage] and game.station.cleared == district_waves[stage],
					"stop %d pays the full guaranteed total for all district waves" % stage)
		if stage != 27:
			_walk_to_exit(game)
	game.retry_checkpoint()
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.stage == 27 and game.state == "won", "victory remains at the final boss")
	game.reset()
	_expect(game.stage == 0 and game.cash == 0 and game.checkpoint_stage == 0 and not game.started, "a completed campaign can restart from the station")
	return true


func _enter_station_wave(game: Combat) -> void:
	for frame in range(450):
		if not game.enemies.is_empty():
			return
		game.step(FRAME, Vector2.RIGHT, false, false, false)


func _wait_for_station_foes(game: Combat, count: int, visible_left: float = -1.0) -> void:
	for frame in 85 * (count - 1):
		if game.enemies.size() >= count:
			return
		game.step(FRAME, Vector2.ZERO, false, false, false, visible_left)


func _wait_for_loss(game: Combat) -> void:
	for frame in range(1500):
		game.step(FRAME, Vector2.ZERO, false, false, false)
		if game.state == "lost":
			return


func _wait_for_boss_kick(game: Combat, boss: Combat.Fighter) -> int:
	for frame in range(90):
		game.step(FRAME, Vector2.ZERO, false, false, false)
		if boss.pose == "kick":
			return frame + 1
	return 90


func _reach_river(game: Combat) -> void:
	_fight_encounter(game)
	_walk_to_exit(game)
	_fight_encounter(game)
	_walk_to_exit(game)


func _walk_to_exit(game: Combat) -> void:
	var stage: int = game.stage
	for frame in range(300):
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		if game.stage != stage:
			return


func _fight_encounter(game: Combat, hold_kick: bool = false, dodge: bool = false, clear_limit: int = -1) -> void:
	var frames := 1200
	var kicking := false
	if game.market != null or game.chapter_boss != null:
		frames = 12000
	elif game.museum != null or game.executive != null or game.station != null:
		frames = 18000 if Station.has_segments(game.stage) else 6000
	for frame in range(frames):
		if game.state != "fight" or (game.station != null and clear_limit >= 0 and game.station.cleared == clear_limit):
			return
		if game.enemies.is_empty():
			kicking = false
			if game.station != null:
				game.step(FRAME, Vector2.ZERO if game.station.active else Vector2.RIGHT, false, false, false)
				continue
			return
		if game.museum != null or game.executive != null or game.market != null or game.chapter_boss != null:
			var inputs: Array
			if game.museum != null:
				inputs = MuseumTactics.inputs(game)
			elif game.executive != null:
				inputs = ExecutiveTactics.inputs(game)
			else:
				inputs = ChapterTactics.inputs(game)
			var kick: bool = hold_kick or inputs[1]
			game.step(FRAME, inputs[0], false, kick, inputs[2], -1.0, false, false, kicking)
			kicking = kick
			if hold_kick and (game.hero.knee_kick or game.hero.spin_kick):
				_expect(false, "holding K against the boss cannot trigger a tapped combo")
				return
			continue
		# Spend earned energy against groups on full district runs.
		if clear_limit < 0 and Station.is_district(game.stage) and game.enemies.size() >= 3 and game.can_call_team():
			game.call_team()
		var nearest: Combat.Fighter = game.enemies[0]
		for enemy: Combat.Fighter in game.enemies:
			if enemy.pos.distance_squared_to(game.hero.pos) < nearest.pos.distance_squared_to(game.hero.pos):
				nearest = enemy
		var offset: Vector2 = nearest.pos - game.hero.pos
		var move := Vector2.ZERO
		if absf(offset.x) > 110.0 or offset.x * game.hero.facing < -5.0:
			move.x = signf(offset.x)
		if absf(offset.y) > 18.0:
			move.y = signf(offset.y)
		var can_reach: bool = absf(offset.x) <= 158.0 and absf(offset.y) <= 45.0
		if nearest.guardian and nearest.pose == "warn" and nearest.street_move != "summon":
			kicking = false
			var evade := Vector2.DOWN if nearest.pos.y < 600.0 else Vector2.UP
			if nearest.street_move == "sonic":
				evade = Vector2.LEFT if offset.x >= 0 else Vector2.RIGHT
			game.step(FRAME, evade, false, false, false)
			continue
		if game.station != null and nearest.uses_cart():
			if nearest.pose in ["warn", "charge"]:
				kicking = false
				game.step(FRAME, Vector2.DOWN if nearest.pos.y < 600.0 else Vector2.UP, false, false, false)
				continue
		var jump: bool = (dodge or game.stage == 1 or game.stage >= 4) and nearest.pose == "warn"
		# The street driver holds K while in reach, without tapping again each tick.
		game.step(FRAME, move, false, can_reach, jump, -1.0, false, false, kicking)
		kicking = can_reach


func _expect(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: " + label)
