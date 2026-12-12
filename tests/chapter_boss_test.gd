extends SceneTree

const Combat = preload("res://combat.gd")
const Tactics = preload("res://tests/chapter_boss_tactics.gd")
const FRAME := 1.0 / 60.0
const CASES := {
	12: {"skate_kick": 78, "zigzag": 179, "flying_spin": 340, "afterimage": 210},
	15: {"wrench_slam": 78, "wrench_spin": 153, "tire": 340, "machine_combo": 210},
	18: {"jab": 78, "counter": 145, "straight": 225, "hundred_fists": 210},
	21: {"wind_blade": 78, "tornado": 164, "gust": 340, "turbulence": 210},
	24: {"oar_sweep": 78, "anchor": 195, "geyser": 340, "tidal_wave": 210},
	27: {"arm_sweep": 78, "container_drop": 195, "hook": 478, "twin_containers": 226, "collapse": 210, "conveyor": 406},
}
const COUNTER_TIMES := {12: Vector2(75, 90), 15: Vector2(75, 105), 18: Vector2(90, 120),
	21: Vector2(90, 120), 24: Vector2(105, 135), 27: Vector2(150, 180)}
const ULTIMATES := ["afterimage", "machine_combo", "hundred_fists", "turbulence", "tidal_wave", "collapse"]

var passes := 0
var failures := 0


func _initialize() -> void:
	for stage: int in CASES:
		for move: String in CASES[stage]:
			_move_timing(stage, move)
		_five_challenges(stage)
	_phase_lock()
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
	if move == "zigzag":
		expect(marks.size() == 3, "the Z rush marks three spaced skating passes")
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


func _phase_lock() -> void:
	for sample in [[12, "zigzag", 50, 2], [27, "container_drop", 65, 2], [27, "twin_containers", 30, 3]]:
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
		await_phase(game, "enrage")
		expect(battle.tier == sample[3], "%s changes tier after recovery" % sample[1])


func _counter_guard() -> void:
	var game := _start_move(18, "counter")
	await_phase(game, "recover")
	expect(game.hero.hp == 100, "standing still lures the guarded boxer into a whiff")

	game = _start_move(18, "counter", 133.0)
	var boss := game.enemies[0]
	var health := boss.hp
	game.step(FRAME, Vector2.ZERO, false, true, false)
	expect(boss.hp == health, "attacking the guard does not damage the boxer")
	await_phase(game, "recover")
	expect(game.hero.hp == 79, "attacking the guard triggers the announced retaliation")
	game.hero.pos = boss.pos - Vector2(105, 0)
	game.step(FRAME, Vector2.ZERO, false, true, false)
	expect(boss.hp == health - 24, "the exposed boxer takes full damage after retaliation")


func _hurt_protection() -> void:
	var game := _start_move(12, "skate_kick")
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
				"mirrored skate kick respects both sides of the lane edge")
	var game := _start_move(15, "tire")
	tick(game, 55)
	expect(game.hero.hp == 100 and game.chapter_boss.phase == "active", "the tire is still harmless before reaching the player")
	game.step(FRAME, Vector2.ZERO, false, false, true)
	await_phase(game, "recover")
	expect(game.hero.hp == 100 and game.chapter_boss.result == "dodge", "a timed hop clears the rolling tire")


func _retry() -> void:
	for stage: int in [12, 27]:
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
			var window: Vector2 = COUNTER_TIMES[stage]
			expect(frames * FRAME >= window.x and frames * FRAME <= window.y,
				"landing one counter per opening in stage %d meets the fight duration target" % stage)
		print("Challenge %d %s %+d one-counter=%s %.2fs hp=%d %s moves=%s" % [
			stage, "punch" if punch else "kick", loadout[0], one_counter, frames * FRAME, game.hero.hp, game.state, ", ".join(seen.keys())])


func _start_move(stage: int, move: String, distance := -1.0) -> Combat:
	var game := enter_boss(stage)
	var boss := game.enemies[0]
	boss.pos = Vector2(780, 600)
	var gap := float(CASES[stage][move]) if distance < 0.0 else distance
	game.hero.pos = boss.pos - Vector2(gap, 0)
	if move in ULTIMATES or move == "conveyor":
		boss.hp = floori(boss.max_hp * (0.30 if stage == 27 else 0.50))
	elif move == "twin_containers":
		boss.hp = floori(boss.max_hp * 0.65)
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
	# Enter from the shop exit so combat initializes the boss and its retry snapshot.
	game.stage = stage - 1
	game.state = "rest"
	game.station = null
	game.hero.pos.x = Combat.EXIT_X
	game.step(FRAME, Vector2.RIGHT, false, false, false)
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
