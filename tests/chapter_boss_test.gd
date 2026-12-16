extends SceneTree

const Combat = preload("res://combat.gd")
const Tactics = preload("res://tests/chapter_boss_tactics.gd")
const FRAME := 1.0 / 60.0
const CASES := {
	12: {"peck": 78, "wing_guard": 179, "low_rush": 340, "rampage": 210},
	15: {"heavy_slam": 78, "double_slam": 153, "traffic_charge": 340, "gridlock": 210},
	18: {"jab": 78, "counter": 145, "horn_charge": 340, "hundred_fists": 210},
	21: {"wind_blade": 78, "tornado": 164, "gust": 340, "turbulence": 210},
	24: {"oar_sweep": 78, "anchor": 195, "geyser": 340, "tidal_wave": 210},
	27: {"arm_sweep": 78, "container_drop": 195, "hook": 478, "twin_containers": 226, "collapse": 210, "conveyor": 406},
}
const COUNTER_TIMES := {12: Vector2(75, 90), 15: Vector2(75, 105), 18: Vector2(90, 120),
	21: Vector2(90, 120), 24: Vector2(105, 135), 27: Vector2(150, 180)}
const ULTIMATES := ["rampage", "gridlock", "hundred_fists", "turbulence", "tidal_wave", "collapse"]

var passes := 0
var failures := 0


func _initialize() -> void:
	for stage: int in CASES:
		for move: String in CASES[stage]:
			_move_timing(stage, move)
		_five_challenges(stage)
	_guard_brood()
	_wing_return()
	_beak_reach()
	_phase_lock()
	_horn_charge()
	_counter_guard()
	_hurt_protection()
	_pressure()
	_anchor_return()
	_timing_and_clearance()
	_retry()
	print("Chapter bosses: %d passed, %d failed" % [passes, failures])
	quit(int(failures > 0))


func _move_timing(stage: int, move: String) -> void:
	var game := _start_move(stage, move)
	var battle := game.chapter_boss
	expect(battle.phase == "warn" and battle.move == move, "%s announces the expected move" % move)
	if battle.phase != "warn" or battle.move != move:
		print("  got %s in %s at %d" % [battle.move, battle.phase, stage])
		return
	var marks := battle.danger_zones().duplicate()
	expect(not marks.is_empty(), "%s displays its danger area" % move)
	if move == "wing_guard":
		expect(marks.size() == 3, "the wing guard marks three successive sweeps")
	var health := game.hero.hp
	var warning := battle.duration()
	tick(game, maxi(1, ceili(warning * 60) - 1))
	expect(battle.phase == "warn" and battle.danger_zones() == marks and game.hero.hp == health,
		"%s keeps the announced geometry harmless throughout windup" % move)
	var hurt := 0
	var active := false
	var confined := true
	while battle.phase in ["warn", "active"] and game.state == "fight":
		var past := game.hero.hp
		tick(game)
		for area in battle.active_zones():
			active = true
			var inside_mark := false
			for mark: Rect2 in marks:
				inside_mark = inside_mark or mark.grow(0.01).encloses(area)
			confined = confined and inside_mark
		hurt += int(past > game.hero.hp)
	expect(confined, "%s confines live geometry to its announced area" % move)
	expect(active or move == "counter", "%s enters a live strike" % move)
	expect(hurt > 0 or move == "counter", "%s can hurt a stationary hero in its path" % move)
	expect(battle.phase == "recover" and battle.duration() >= 0.6, "%s exposes a counter window" % move)
	if battle.is_ultimate():
		expect(warning >= 1.2 and hurt == 2 and health - game.hero.hp == 35 and battle.duration() >= 1.8,
			"%s warns, caps damage and visibly tires the boss" % move)
		_ultimate_safe(stage, move)
		_ultimate_cooldown(stage, move)
	print("Move %s %s with %d hits" % [move, battle.result, hurt])


func _ultimate_safe(stage: int, move: String) -> void:
	var game := _start_move(stage, move)
	var battle := game.chapter_boss
	var distance := 0.0
	while battle.phase == "warn" and not battle.safe_lane.has_point(game.hero.pos):
		var direction := signf(battle.safe_lane.get_center().y - game.hero.pos.y)
		game.step(FRAME, Vector2(0, direction), false, false, false)
		distance += FRAME
	expect(battle.phase == "warn" and distance < 1.2, "%s offers a refuge reachable during warning" % move)
	await_phase(game, "recover")
	expect(game.hero.hp == 100 and battle.result == "dodge", "%s refuge remains safe through both beats" % move)


func _ultimate_cooldown(stage: int, move: String) -> void:
	var game := _start_move(stage, move)
	var battle := game.chapter_boss
	for frame in range(1, 1201):
		game.hero.hp = game.hero.max_hp
		tick(game)
		if battle.phase == "warn" and battle.time == 0.0 and battle.move == move:
			expect(frame >= 900, "%s has an independent fifteen-second cooldown" % move)
			return
	expect(false, "%s can fire again after its cooldown" % move)


func _guard_brood() -> void:
	var game := _start_move(12, "wing_guard")
	var battle := game.chapter_boss
	var swan := game.enemies[0]
	expect(swan.max_hp == 746 and game.enemies.size() == 1, "the brood is never a combat target")
	for frame in 12:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	game.step(FRAME, Vector2.ZERO, true, false, false)
	expect(swan.hp < 746 and battle.phase == "warn", "one hit does not break the wing guard")
	var before := swan.hp
	for frame in 30:
		game.step(FRAME, Vector2.ZERO, true, false, false)
		if swan.hp < before:
			break
	expect(battle.phase == "recover" and swan.pose == "recover" and battle.danger_zones().is_empty(),
		"two hits during windup break the guard and cancel all three wing sweeps")
	tick(game, 55)
	expect(game.hero.hp == 100 and battle.phase == "recover", "the interrupted guard leaves a safe opening")

	game = _start_move(12, "wing_guard")
	battle = game.chapter_boss
	expect(battle.brood_pos == Vector2(860, 600), "the swan stands between the player and the brood")
	game.energy = Combat.TEAM_COST
	expect(game.call_team() and game.team_targets.size() == 1 and game.team_targets[0] == game.enemies[0],
		"team support targets only the adult swan")
	game.step(Combat.TEAM_DURATION, Vector2.ZERO, false, false, false)
	expect(battle.phase == "approach" and battle.brood_pos == Vector2.ZERO and battle.danger_zones().is_empty(),
		"team support clears the guard and its temporary brood position")


func _wing_return() -> void:
	for facing: int in [-1, 1]:
		for front: bool in [true, false]:
			var game := enter_boss(12)
			var swan := game.enemies[0]
			swan.pos = Vector2(680, 600)
			game.hero.pos = swan.pos + Vector2(facing * 179, 0)
			tick(game)
			# The first sweep crosses y=600. Meet the return halfway along the diagonal.
			game.hero.pos = swan.pos + Vector2(facing * 174, 32)
			var start := game.hero.pos
			game.hero.facing = facing if front else -facing
			var controls := Combat.Controls.new()
			controls.guard_held = true
			for frame in 110:
				game.step(FRAME, Vector2.ZERO, false, false, false, -1.0, false, false, false, controls)
				if game.hero.hp < 100:
					break
			if front:
				expect(game.hero.hp == 91 and game.guard_flash > 0.0 and game.hero.pos == start,
					"facing the returning wing blocks the sweep without pushback")
			else:
				expect(game.hero.hp == 83 and game.hero.pos == start - Vector2(facing * 24, 0),
					"the unguarded return pushes along the second sweep")


func _beak_reach() -> void:
	for facing: int in [-1, 1]:
		for distance: float in [319.0, 321.0]:
			var game := enter_boss(12)
			var swan := game.enemies[0]
			swan.pos = Vector2(680, 600)
			game.hero.pos = swan.pos + Vector2(facing * 78, 0)
			tick(game)
			game.hero.pos = swan.pos + Vector2(facing * distance, 0)
			expect(game.chapter_boss.danger_zones()[0].has_point(game.hero.pos) == (distance < 320),
				"the peck tell reaches the extended beak")
			await_phase(game, "recover")
			expect(game.hero.hp == (88 if distance < 320 else 100), "the beak hits only inside the tell")
		for distance: float in [236.0, 340.0, 480.0]:
			var rush := enter_boss(12)
			var swan := rush.enemies[0]
			var target := Vector2(70 if facing < 0 else 1280, 600)
			swan.pos = target - Vector2(facing * distance, 55)
			rush.hero.pos = target
			tick(rush)
			expect(rush.chapter_boss.move == "low_rush" and rush.chapter_boss.danger_zones()[0].has_point(target),
				"the low rush keeps its landing tell at the arena edge")
			await_phase(rush, "active")
			for frame in 30:
				if rush.hero.hp < 100:
					break
				tick(rush)
			expect(rush.hero.hp == 82 and swan.pos + Vector2(facing * 236, 0) == target,
				"the diving beak reaches the warned target on the first damaging frame")
		var close := enter_boss(12)
		close.enemies[0].pos = Vector2(680, 600)
		close.hero.pos = Vector2(680 + facing * 120, 660)
		await_phase(close, "warn")
		expect(close.chapter_boss.move == "wing_guard", "at close range the swan lines up a sweep instead of overshooting")


func _phase_lock() -> void:
	for sample in [[12, "wing_guard", 50, 2], [27, "container_drop", 65, 2], [27, "twin_containers", 30, 3]]:
		var game := _start_move(sample[0], sample[1])
		var battle := game.chapter_boss
		var boss := game.enemies[0]
		var tier := battle.tier
		var direction := battle.direction
		var duration := battle.duration()
		var marks := battle.danger_zones().duplicate()
		boss.hp = floori(boss.max_hp * float(sample[2]) / 100.0)
		await_phase(game, "active")
		expect(battle.move == sample[1] and battle.direction == direction and battle.tier == tier
			and battle.danger_zones() == marks and battle.time <= FRAME and duration > 0.0,
			"%s resolves the locked move after crossing the threshold" % sample[1])
		await_phase(game, "recover")
		var opening := battle.duration()
		tick(game, ceili(opening * 60) - 1)
		expect(battle.phase == "recover" and battle.tier == tier, "%s preserves the full recovery" % sample[1])
		tick(game)
		if sample[0] == 27:
			expect(game.chapter_boss == battle and battle.tier == tier and battle.phase != "enrage",
				"port opponents fight until their own HP reaches zero")
		else:
			expect(battle.phase == "enrage" and battle.tier == sample[3], "the swan enrages after recovery")


func _horn_charge() -> void:
	for facing: int in [-1, 1]:
		for sidestep: bool in [false, true]:
			var game := enter_boss(18)
			var bull := game.enemies[0]
			bull.pos = Vector2(680, 600)
			game.hero.pos = bull.pos + Vector2(340 * facing, 0)
			var battle := game.chapter_boss
			tick(game)
			expect(battle.move == "horn_charge" and battle.duration() >= 0.7, "the bull lowers its horns before charging")
			if sidestep:
				game.hero.pos.y += 48
			await_phase(game, "active")
			expect(game.hero.hp == 100, "the horns cannot hit across the arena")
			while battle.phase == "active" and game.hero.hp == 100:
				tick(game)
			if sidestep:
				expect(game.hero.hp == 100 and bull.pos.y == 600 and battle.result == "dodge",
					"the bull stays in its lane when the hero steps aside")
			else:
				expect(game.hero.hp < 100 and absf(game.hero.pos.x - bull.pos.x) <= 165,
					"the bull must reach the hero to land its shoulder hit")
			await_phase(game, "recover")
			expect(battle.duration() >= 0.9 and battle.damage_taken(24) == 24, "the charge leaves an opening")


func _counter_guard() -> void:
	var game := _start_move(18, "counter")
	await_phase(game, "recover")
	expect(game.hero.hp == 100, "standing still lures the guarded bull into a whiff")

	game = _start_move(18, "counter", 133.0)
	var boss := game.enemies[0]
	var health := boss.hp
	game.step(FRAME, Vector2.ZERO, false, true, false)
	expect(boss.hp == health, "attacking the guard does not damage the bull")
	await_phase(game, "recover")
	expect(game.hero.hp == 79, "attacking the guard triggers the announced retaliation")
	game.hero.pos = boss.pos - Vector2(105, 0)
	game.step(FRAME, Vector2.ZERO, false, true, false)
	expect(boss.hp == health - 24, "the exposed bull takes full damage after retaliation")


func _hurt_protection() -> void:
	var game := _start_move(12, "peck")
	for frame in 180:
		tick(game)
		if game.hero.hp < 100:
			break
	expect(game.hero.hp < 100 and is_equal_approx(game.hero.invuln, 0.75),
		"a normal hit from a later boss grants 0.75 seconds of protection")


func _pressure() -> void:
	var game := _start_move(21, "tornado")
	game.hero.pos.x += 73
	var start := game.hero.pos.x
	await_phase(game, "recover")
	expect(game.hero.pos.x < start - 20, "the visible tornado field pulls the player toward its eye")
	game = _start_move(24, "anchor")
	var before := game.hero.pos.x
	await_phase(game, "recover")
	expect(game.hero.pos.x > before and game.hero.hp < 100, "the anchor can catch and drag the player toward the captain")


func _anchor_return() -> void:
	var game := _start_move(24, "anchor", 195.0)
	var captain := game.enemies[0]
	# Stay out of the outbound throw, then step into the return near the captain.
	game.hero.pos = Vector2(520, 660)
	game.hero.hp = 100
	await_phase(game, "active")
	for frame in 47:
		tick(game)
	game.hero.pos = captain.pos + Vector2(-51, 5)
	var before := game.hero.pos.distance_to(captain.pos)
	for frame in 36:
		tick(game)
		if game.hero.hp < 100:
			break
	expect(game.hero.hp == 89 and game.hero.pos.distance_to(captain.pos) < before
		and game.hero.pos.is_equal_approx(captain.pos),
		"the anchor return pulls toward the captain without passing through him")


func _timing_and_clearance() -> void:
	for height_delta: float in [23.5, 24.5]:
		for facing: int in [-1, 1]:
			var game := enter_boss(12)
			var boss := game.enemies[0]
			boss.pos = Vector2(780, 600)
			game.hero.pos = boss.pos + Vector2(facing * 78, 0)
			tick(game)
			game.hero.pos.y += height_delta
			await_phase(game, "recover")
			expect(game.hero.hp == (88 if height_delta < 24 else 100),
				"mirrored peck respects both sides of the lane edge")
	for facing: int in [-1, 1]:
		var game := enter_boss(15)
		var boss := game.enemies[0]
		boss.pos = Vector2(680, 600)
		game.hero.pos = boss.pos + Vector2(facing * 430, 0)
		tick(game)
		var battle := game.chapter_boss
		expect(battle.move == "traffic_charge" and battle.duration() >= 0.7, "the beast telegraphs its charge")
		var start := boss.pos
		await_phase(game, "active")
		expect(game.hero.hp == 100 and boss.pos.distance_to(start) < 10.0, "the charge starts without a remote hit")
		game.hero.pos.y = 660
		await_phase(game, "recover")
		expect(game.hero.hp == 100 and battle.result == "dodge" and boss.pos.y == 600
			and (boss.pos.x - start.x) * facing > 200, "the beast commits to the marked lane after a sidestep")
		expect(battle.duration() >= 0.9 and battle.damage_taken(24) == 24, "a missed charge leaves a full damage opening")


func _retry() -> void:
	for stage: int in [12, 15, 18, 27]:
		var game := enter_boss(stage)
		var full := game.enemies[0].max_hp
		game.enemies[0].hp = floori(full * 0.25)
		game.hero.hp = 1
		for index in 1800:
			if game.state == "lost":
				break
			tick(game)
		expect(game.can_retry_boss(), "the player can retry after a loss in stage %d" % stage)
		game.retry_boss()
		var battle := game.chapter_boss
		expect(game.state == "fight" and game.hero.hp == 100 and battle.tier == 1 and game.enemies[0].hp == full
			and battle.danger_zones().is_empty() and not battle.safe_lane.has_area(),
			"retry restores health, clears hazards and restarts tier one in stage %d" % stage)


func _five_challenges(stage: int) -> void:
	for loadout in [[0, false, false], [0, true, false], [3, false, true], [9, true, false], [12, false, false]]:
		var game := enter_boss(stage)
		game.attack_bonus = loadout[0]
		var punch: bool = loadout[1]
		var one_counter: bool = loadout[2]
		var committed := false
		var seen := {}
		var port_attacks := {2: {}, 3: {}}
		var previous := ""
		var repeat := false
		var frames := 0
		while game.state == "fight" and not game.enemies.is_empty() and frames < 13000:
			var battle := game.chapter_boss
			if battle.phase != "recover":
				committed = false
			if battle.phase == "warn" and battle.time == 0.0:
				repeat = repeat or previous == battle.move
				seen[battle.move] = true
				if stage == 27 and battle.tier > 1:
					var pose := "punch" if battle.move in ["arm_sweep", "hook", "conveyor"] else "slam"
					port_attacks[battle.tier][pose] = true
				previous = battle.move
			var inputs := Tactics.inputs(game, 138.0, 39.0) if punch else Tactics.inputs(game)
			var attack: bool = inputs[1] and (not one_counter or not committed)
			var hp := game.enemies[0].hp
			game.step(FRAME, inputs[0], attack and punch, attack and not punch, inputs[2])
			committed = committed or game.enemies.is_empty() or hp > game.enemies[0].hp
			frames += 1
		tick(game)
		var won := game.state == ("won" if stage == 27 else "clear")
		expect(won and not repeat and game.hero.hp > 0, "stage %d can be won without repeating consecutive attacks" % stage)
		expect(game.chapter_boss.tier == (3 if stage == 27 else 2), "the challenge reaches the final tier in stage %d" % stage)
		if one_counter:
			if stage == 27:
				expect(seen.size() == 6, "all six port moves appear in the full fight")
				for tier in [2, 3]:
					expect(port_attacks[tier].size() == 2, "opponent %d uses both punches and slams" % tier)
			var window: Vector2 = COUNTER_TIMES[stage]
			expect(frames * FRAME >= window.x and frames * FRAME <= window.y,
				"landing one counter per opening in stage %d meets the fight duration target" % stage)
		print("Challenge %d %s %+d one-counter=%s %.2fs hp=%d %s moves=%s" % [
			stage, "punch" if punch else "kick", loadout[0], one_counter, frames * FRAME, game.hero.hp, game.state, ", ".join(seen.keys())])


func _start_move(stage: int, move: String, distance := -1.0) -> Combat:
	var game := enter_boss(stage)
	if stage == 27 and move in ["twin_containers", "collapse", "conveyor"]:
		for bout in 1 if move == "twin_containers" else 2:
			game.enemies[0].hp = 1
			game.hero.pos = game.enemies[0].pos - Vector2(75, 0)
			game.step(FRAME, Vector2.ZERO, true, false, false)
			if bout == 0 and move != "twin_containers":
				await_phase(game, "warn")
	var boss := game.enemies[0]
	boss.pos = Vector2(780, 600)
	var gap := float(CASES[stage][move]) if distance < 0.0 else distance
	game.hero.pos = boss.pos - Vector2(gap, 0)
	if move in ULTIMATES and stage != 27:
		boss.hp = floori(boss.max_hp * 0.50)
	await_phase(game, "warn")
	if move == "conveyor":
		for attempt in 3:
			await_phase(game, "recover")
			game.hero.hp = game.hero.max_hp
			game.hero.pos = boss.pos - Vector2(gap, 0)
			await_phase(game, "warn")
			if game.chapter_boss.move == move:
				break
	return game


func enter_boss(stage: int) -> Combat:
	var game := Combat.new()
	# Enter from the previous stop so combat initializes the boss and its retry snapshot.
	game.stage = Combat.Route.ORDER[Combat.Route.ORDER.find(stage) - 1]
	game.state = "rest" if Combat.Route.STOPS[game.stage].type == "rest" else "clear"
	game.station = null
	game.hero.pos.x = Combat.EXIT_X
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	for frame in 600:
		if game.traffic == null:
			break
		var dy := game.traffic.safe_y() - game.hero.pos.y
		game.step(FRAME, Vector2(1, signf(dy) if absf(dy) > 4 else 0), false, false, false)
	expect(game.chapter_boss != null, "the route reaches the boss in stage %d" % stage)
	return game


func tick(game: Combat, frames := 1) -> void:
	for frame in frames:
		game.step(FRAME, Vector2.ZERO, false, false, false)


func await_phase(game: Combat, phase: String) -> void:
	for frame in 600:
		if game.chapter_boss.phase == phase or game.state == "lost":
			return
		tick(game)


func expect(condition: bool, label: String) -> void:
	if condition:
		passes += 1
	else:
		failures += 1
		push_error(label)
