extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	for roll in [0, 15]:
		var waves := Station.new(19, roll).waves
		_expect(waves.size() == 15 and waves[1].foes[0][2] == Station.PEARL_KIND
			and waves.back().landmark == "日出茶樓" and waves.back().foes[0][2] == Station.JELLY_KIND
			and waves.back().foes[0][4] and waves.back().foes[0][1] == 350 and waves.back().foes[0][6],
			"餐館街 keeps its pearl machine and 雞腳凍大王 guards 日出茶樓")
	_test_attacks()
	_test_split(false)
	_test_split(true)
	_test_split_power()
	_test_box()
	_test_last_hit_at_exit()
	_test_dodge()
	_test_damage_before_pickup()
	_test_defeated_target()
	print("Dadu street failures: ", failures)
	quit(1 if failures else 0)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _finale() -> Combat:
	var game := Combat.new()
	game.stage = 19
	game.station = Station.new(19)
	game.station.cleared = game.station.waves.size() - 1
	game.hero.pos.x = game.station.waves.back().at
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	return game


func _tick(game: Combat, frames := 1) -> void:
	for frame in frames:
		game.step(FRAME, Vector2.ZERO, false, false, false)


func _test_attacks() -> void:
	var game := _finale()
	var king := game.enemies[0]
	var tells := []
	var airborne := false
	var landed := false
	var previous := ""
	var palm_hits := 0
	for frame in 900:
		var hp := game.hero.hp
		_tick(game)
		if king.pose == "punch" and previous != king.pose \
				and king.street_move in ["slap_left", "slap_right"] and game.hero.hp == hp - 12:
			palm_hits += 1
		if king.pose == "warn" and previous != king.pose:
			tells.append(king.street_move)
		if king.height > 60.0 and game.hero.hp == 76:
			airborne = true
		if king.pose == "land" and game.hero.hp == 62:
			landed = true
		previous = king.pose
		if tells.size() >= 5 and king.pose == "punch":
			break
	_expect(tells == ["jelly_frost", "jelly_slide", "jelly_jump", "slap_left", "slap_right"]
		and airborne and landed and palm_hits == 2 and game.hero.hp == 38,
		"frost and slide precede the jump, landing damage and two telegraphed palms")


func _test_split(lethal: bool) -> void:
	var game := _finale()
	var king := game.enemies[0]
	game.hero.pos = king.pos - Vector2(65, 0)
	king.hp = 10 if lethal else 95
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(king.pose == "inflate" and game.state == "fight", "even a fatal hit starts 買十送一")
	_tick(game, 42)
	_expect(king.pose == "split", "inflation is followed by the split")
	_tick(game, 32)
	_expect(game.enemies.size() == (2 if lethal else 3) and game.state == "fight",
		"two mini jellies block the exit even after a fatal blow")
	var jumped := false
	for frame in 160:
		_tick(game)
		for enemy in game.enemies:
			if enemy.kind == Station.MINI_KIND and enemy.height > 40.0:
				jumped = true
	_expect(jumped, "the minis can jump")
	game.energy = Combat.TEAM_COST
	_expect(game.call_team(), "the team can finish the split wave")
	game.step(Combat.TEAM_DURATION, Vector2.ZERO, false, false, false)
	_tick(game, 75)
	_expect(game.state == "clear" and game.enemies_defeated == 3, "no second split on KO")


func _test_split_power() -> void:
	for scenario in ["fatal", "survivor", "fatal with ally"]:
		var game := _finale()
		var king := game.enemies[0]
		game.hero.pos = king.pos - Vector2(65, 0)
		king.hp = 95 if scenario == "survivor" else 10
		if scenario == "fatal with ally":
			var ally := Combat.Fighter.new(game.hero.pos + Vector2(200, 0), 100, 1, -1, "melee")
			ally._recovery = 2.0
			game.enemies.append(ally)
		game.energy = 8
		game.noodle_time = 15.0
		_expect(game.use_special(0.0, Vector2.ZERO, 1), "activate power before the split")
		game.step(FRAME, Vector2.ZERO, true, false, false)
		_expect(king.pose == "inflate" and (king.hp > 0) == (scenario == "survivor"),
			"the powered punch triggers the intended split (%s)" % scenario)
		var remaining := game.power_time
		var noodles := game.noodle_time
		_tick(game, 70)
		_expect(game.enemies.any(func(foe: Combat.Fighter) -> bool: return foe.kind == Station.MINI_KIND),
			"the minis have spawned")
		var elapsed := 0.0 if scenario == "fatal" else 70 * FRAME
		_expect(is_equal_approx(game.power_time, remaining - elapsed),
			"only a split without live targets pauses power (%s)" % scenario)
		_expect(is_equal_approx(game.noodle_time, noodles - 70 * FRAME)
			and is_equal_approx(game.rating.remaining, 2.0 - 70 * FRAME), "noodles and rating keep ticking")
		_tick(game)
		_expect(is_equal_approx(game.power_time, remaining - elapsed - FRAME),
			"power ticks again when the minis can be hit (%s)" % scenario)


func _test_box() -> void:
	for action in ["retry", "heal", "cap"]:
		var game := _finale()
		var king := game.enemies[0]
		game.hero.pos = king.pos - Vector2(65, 0)
		king.hp = 10
		game.step(FRAME, Vector2.ZERO, true, false, false)
		_tick(game, 74)
		var box := game.station.jelly_box
		_expect(box == king.pos, "a fatal split leaves one box at the king's feet")
		if box == Vector2.ZERO:
			continue
		if action == "retry":
			game.hero.hp = 0
			_tick(game)
			game.retry_checkpoint()
			_expect(game.station.jelly_box == Vector2.ZERO and game.enemies.is_empty(), "retry removes box and minis")
			continue
		game.energy = Combat.TEAM_COST
		game.call_team()
		game.step(Combat.TEAM_DURATION, Vector2.ZERO, false, false, false)
		game.hero.hp = 50 if action == "heal" else 95
		game.hero.pos = box
		_tick(game, 25)
		_expect(game.state == "clear" and game.hero.hp == (70 if action == "heal" else 100)
			and game.station.jelly_box == Vector2.ZERO, "after clearing, touching the box heals once up to max HP")


func _test_last_hit_at_exit() -> void:
	var game := _finale()
	var king := game.enemies[0]
	# Two 150-damage team attacks cross half health, then finish the king.
	king.hp = 300
	game.energy = Combat.TEAM_COST
	game.call_team()
	game.step(Combat.TEAM_DURATION, Vector2.ZERO, false, false, false)
	_tick(game, 76)
	_expect(king.hp == 150 and game.enemies.size() == 3, "team damage also triggers the split")
	game.hero.pos.x = game.station.exit_x
	# Leave the drop behind the hero so walking right cannot collect it.
	king.pos = game.hero.pos - Vector2(90, 0)
	game.energy = Combat.TEAM_COST
	game.call_team()
	game.step(Combat.TEAM_DURATION, Vector2.ZERO, false, false, false)
	for frame in 60:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.stage == 19 and game.state == "clear" and game.station.porter_fall == 0.0
		and game.station.jelly_box != Vector2.ZERO and game.station.jelly_box.x < game.hero.pos.x,
		"when the king dies last, walking right still leaves time to turn back for the box")
	for frame in 60:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.stage == 20, "taking the box is optional")


func _test_dodge() -> void:
	var game := _finale()
	var king := game.enemies[0]
	for frame in 600:
		_tick(game)
		if king.pose == "warn" and king.street_move == "jelly_jump":
			break
	_expect(king.pose == "warn" and king.street_move == "jelly_jump" and game.hero.hp == 76, "jump follows frost and slide")
	var target := game.hero.pos
	game.hero.pos.y += 65.0
	_tick(game, 72)
	_expect(king.pose == "land" and king.pos.is_equal_approx(target) and game.hero.hp == 76,
		"stepping out of the warned lane avoids the landing")


func _test_damage_before_pickup() -> void:
	var game := _finale()
	var king := game.enemies[0]
	game.hero.pos = king.pos - Vector2(65, 0)
	king.hp = 10
	game.step(FRAME, Vector2.ZERO, true, false, false)
	game.hero.hp = 60
	for frame in 240:
		_tick(game)
		if game.enemies[0].pose == "charge":
			break
	var mini_jelly := game.enemies[0]
	game.station.jelly_box = game.hero.pos + Vector2(mini_jelly.facing * 65, 0)
	for frame in 40:
		_tick(game)
		if mini_jelly.pose == "land":
			break
	_expect(game.hero.hp == 53 and game.station.jelly_box != Vector2.ZERO,
		"mini landing damage remains visible when knockback reaches the box")
	_tick(game)
	_expect(game.hero.hp == 73 and game.station.jelly_box == Vector2.ZERO,
		"the next frame collects the box exactly once")


func _test_defeated_target() -> void:
	for swing in [true, false]:
		var game := _finale()
		var king := game.enemies[0]
		game.hero.pos = king.pos - Vector2(65, 0)
		king.hp = 10
		game.step(FRAME, Vector2.ZERO, true, false, false)
		_tick(game, 22)
		var hits := game.rating.hits
		var live := Combat.Fighter.new(game.hero.pos + Vector2(140, 0), 100, 1, -1, "melee")
		game.enemies.append(live)
		game.carrying_parcel = true
		var controls := Combat.Controls.new()
		controls.parcel_down = true
		controls.punch_pressed = swing
		controls.kick_pressed = not swing
		game.step(FRAME, Vector2.ZERO, swing, not swing, false, -1.0, false, false, false, controls)
		_tick(game, 6)
		_expect(king.hp == 0 and king.pose == "inflate" and live.hp == 84 and game.rating.hits == hits + 1,
			"a parcel ignores a defeated king and scores only against the live target (swing %s)" % swing)
