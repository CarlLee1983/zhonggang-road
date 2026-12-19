extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	for stage: int in Station.DISTRICT_STOPS:
		_test_arrivals(stage)
		_test_low_health(stage)
		if stage in [10, 13, 29, 25]:
			_test_last_hit(stage)
		if stage in [13, 19, 22, 29]:
			_test_rush_contact(stage)
		if stage in [19, 29]:
			_test_projectile(stage)
		for hz in [30, 60, 144]:
			_test_rotation(stage, hz)
			if stage in [10, 13]:
				_test_melee_chain(stage, hz)
			if stage == 22:
				_test_reserve_spacing(hz)
	if Station.is_district(10):
		_test_mirror()
	if Station.is_district(25):
		_test_jump()
	if Station.is_district(19):
		_test_split()
	if Station.is_district(22):
		_test_interrupted_call()
	if Station.is_district(7):
		_test_guard()
	if Station.is_district(16):
		_test_heal()
	print("District battle: ", Station.DISTRICT_STOPS.size(), " active, ", failures, " failed")
	quit(int(failures > 0))


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _wave(stage: int, index := -1) -> Combat:
	var game := Combat.new()
	game.stage = stage
	game.station = Station.new(stage)
	game.station.cleared = index if index >= 0 else game.station.waves.size() - 1
	game.hero.pos.x = game.station.waves[game.station.cleared].at
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	return game


func _tick(game: Combat, frames := 1) -> void:
	for frame in frames:
		game.step(FRAME, Vector2.ZERO, false, false, false)


func _test_arrivals(stage: int) -> void:
	var game := _wave(stage, 1)
	_expect(game.cargo_pos == Vector2.ZERO, "No implicit cargo in fixture wave at %d" % stage)
	game = _wave(stage)
	var leader := game.enemies[0]
	_expect(leader.district == stage and leader.guardian and leader.pose == "entry" and not leader.is_light(), "Leader enters at %d" % stage)
	if stage not in [7, 16, 22]:
		return
	var count := 2 if stage == 22 else 1
	game.hero.pos = leader.pos - Vector2(80, 0)
	leader.hp = 1
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(game.state == "fight" and leader.pose == "defeated", "Leader KO cannot skip reserves at %d" % stage)
	_tick(game, 90)
	_expect(game.enemies.size() == count, "All reserves arrive promptly after KO at %d" % stage)
	for ally in game.enemies:
		_expect(ally.district == -1 and not ally.guardian and ally.is_light(), "Reserves remain ordinary fighters at %d" % stage)
	game.energy = Combat.TEAM_COST
	_expect(game.call_team(), "Team can clear scheduled allies")
	game.step(Combat.TEAM_DURATION, Vector2.ZERO, false, false, false)
	_expect(game.state == "clear" and game.enemies_defeated == count + 1 and game.station.porter_fall == 0.0,
		"Last reserve cannot replay a guardian fall at %d" % stage)


func _test_rotation(stage: int, hz: int) -> void:
	var expected := {
		7: ["captain_guard", "captain_radio"],
		10: ["boutique_kicks", "boutique_kicks", "boutique_mirror"],
		13: ["coach_dash", "coach_cases", "coach_cases"],
		16: ["nurse_heal", "nurse_whistle"],
		19: ["jelly_frost", "jelly_slide", "jelly_jump", "slap_left", "slap_right"],
		22: ["club_command", "club_rush"],
		29: ["shop_cart", "shop_cart", "shop_gift"],
		25: ["dock_crate", "dock_hook"],
	}
	var game := _wave(stage)
	var foe := game.enemies[0]
	game.hero.invuln = 40.0
	game.hero.pos = foe.pos - Vector2(100, 0)
	if stage == 16:
		foe.hp -= 12
	var previous := ""
	var seen := []
	var support := {}
	var overlap := false
	for frame in 25 * hz:
		game.step(1.0 / hz, Vector2.ZERO, false, false, false)
		var attacks := 0
		for enemy in game.enemies:
			if enemy.pose in ["warn", "charge", "punch"]:
				attacks += 1
			if enemy != foe and enemy.boost_time > 0.0:
				support[enemy] = true
		overlap = overlap or attacks > 1
		if foe.pose == "warn" and previous != foe.pose:
			seen.append(foe.street_move)
		previous = foe.pose
		if seen.size() == expected[stage].size() and foe.pose in ["idle", "walk"]:
			break
	var label := "%d at %d Hz" % [stage, hz]
	_expect(seen == expected[stage] and foe.pose in ["idle", "walk"], "%s ordered tells, got %s" % [label, seen])
	_expect(not overlap, "%s uses one attack slot" % label)
	if stage in [7, 16, 22]:
		_expect(support.size() == (2 if stage == 22 else 1), "%s boosts each scheduled reserve" % label)
	if stage == 16:
		_expect(foe.hp == foe.max_hp, "Heal caps at max HP")


func _warn(stage: int, move: String, hp := -1, hz := 60) -> Combat:
	var game := _wave(stage)
	var foe := game.enemies[0]
	if hp > 0:
		foe.hp = hp
	game.hero.invuln = 35.0
	game.hero.pos = foe.pos - Vector2(90, 0)
	for frame in 30 * hz:
		game.step(1.0 / hz, Vector2.ZERO, false, false, false)
		if foe.pose == "warn" and foe.street_move == move:
			break
	_expect(foe.pose == "warn" and foe.street_move == move, "Reaches " + move)
	game.hero.invuln = 0.0
	return game


func _test_melee_chain(stage: int, hz: int) -> void:
	var move := "boutique_kicks" if stage == 10 else "coach_cases"
	var damage := 10 if stage == 10 else 12
	for low in [false, true]:
		for dodge in ["none", "first", "second"]:
			var game := _warn(stage, move, -1, hz)
			var foe := game.enemies[0]
			foe.hp = (foe.max_hp >> 1) - int(low)
			# The first hit pushes 26 px. Stay in reach unless we change lanes.
			game.hero.pos = foe.pos + Vector2(foe.facing * 90, 0)
			var hp_after_hits := []
			for frame in 3 * hz:
				var step := Vector2.ZERO
				if dodge == "first":
					if foe.chain == 0:
						step = Vector2.UP
					elif game.hero.pos.y < foe.pos.y:
						step = Vector2.DOWN
				elif dodge == "second" and foe.chain == 1:
					step = Vector2.UP
				var warning := foe.pose == "warn"
				game.step(1.0 / hz, step, false, false, false)
				if warning and foe.pose == "punch":
					hp_after_hits.append(game.hero.hp)
				if foe.pose in ["walk", "idle"]:
					break
			var first := 100 if dodge == "first" else 100 - damage
			var second := first if dodge == "second" else first - damage
			_expect(hp_after_hits == [first, second] and foe.pose in ["walk", "idle"],
				"%s at %d Hz low=%s dodge=%s HP %s" % [move, hz, low, dodge, hp_after_hits])


func _test_reserve_spacing(hz: int) -> void:
	for interrupt in [false, true]:
		var game := _warn(22, "club_command", -1, hz)
		var leader := game.enemies[0]
		var dt := 1.0 / hz
		# Schedule the automatic arrival one frame before the command resolves.
		leader._pose_time = 1.5 * dt
		game._arrival_delay = dt
		game.step(dt, Vector2.ZERO, false, false, false)
		var label := "station 22, %d Hz KO=%s" % [hz, interrupt]
		_expect(game.enemies.size() == 2 and leader.pose == "warn", "Automatic reserve at " + label)
		if interrupt:
			leader.hp = 1
		game.step(dt, Vector2.ZERO, interrupt, false, false)
		_expect(leader.pose == ("defeated" if interrupt else "punch"), "Command outcome at " + label)
		var target := 2 if interrupt else 3
		var frames := 1
		while game.enemies.size() < target and frames < hz:
			game.step(dt, Vector2.ZERO, false, false, false)
			frames += 1
		_expect(game.enemies.size() == target and frames >= 0.6 * hz and frames <= 0.6 * hz + 1,
			"Reserve spacing at %s was %d frame(s)" % [label, frames])
		for ally in game.enemies:
			if ally != leader:
				_expect((ally.boost_time > 0.0) != interrupt, "Command boost at " + label)


func _test_guard() -> void:
	for attack in ["front", "charged", "behind", "team"]:
		var game := _warn(7, "captain_guard")
		var foe := game.enemies[0]
		if attack == "team":
			game.energy = Combat.TEAM_COST
			_expect(game.call_team(), "Call team during guard")
			game.step(Combat.TEAM_DURATION, Vector2.ZERO, false, false, false)
			_expect(foe.hp == 320 - Combat.TEAM_DAMAGE, "Team bypasses captain guard")
			continue
		if attack == "behind":
			game.hero.pos = foe.pos + Vector2(90, 0)
			game.hero.facing = -1
		game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, attack == "charged")
		if attack == "front":
			_expect(foe.hp == 320 and foe.block_time > 0.0 and game.energy == 0, "Block earns no meter")
			_tick(game, 65)
			_expect(game.hero.hp == 88, "Blocked attack leads to the announced counter")
		else:
			_expect(foe.pose == "hurt" and foe.hp < 320 and game.energy == 1, attack + " breaks guard")


func _test_heal() -> void:
	var game := _warn(16, "nurse_heal", 200)
	var nurse := game.enemies[0]
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(nurse.pose == "hurt" and nurse.hp == 185, "Normal hit interrupts healing")
	_tick(game, 75)
	_expect(nurse.hp == 185, "Interrupted heal cannot finish early")
	_tick(game, 40)
	_expect(nurse.hp == 225, "Retry heals once for 40 HP")
	game.hero.invuln = 11.0
	_tick(game, 600)
	_expect(nurse.hp == 225, "Never heal twice")


func _test_projectile(stage: int) -> void:
	var move := "jelly_frost" if stage == 19 else "shop_gift"
	for response in ["stay", "dodge", "guard"]:
		var game := _warn(stage, move)
		var foe := game.enemies[0]
		game.hero.pos = foe.pos + Vector2(foe.facing * 230, 0)
		for frame in 90:
			if foe.pose != "warn":
				break
			_tick(game)
		if game.station.projectiles.is_empty():
			_expect(false, "%s needs a visible projectile" % move)
			return
		var shot: Dictionary = game.station.projectiles[0]
		_expect(shot.get("district") == stage and shot.direction == foe.facing and shot.height > 0,
			"%s has an on-screen owner, height and direction" % move)
		var controls := Combat.Controls.new()
		controls.guard_held = response == "guard"
		game.hero.facing = -foe.facing
		for frame in 55:
			game.step(FRAME, Vector2.UP if response == "dodge" else Vector2.ZERO, false, false, false,
				-1.0, false, false, false, controls)
		_expect(game.station.projectiles.is_empty(), "Shot expires once")
		var damage := 10 if stage == 19 else 12
		if response == "guard":
			damage >>= 1
		_expect(game.hero.hp == (100 if response == "dodge" else 100 - damage), "%s vs %s" % [move, response])
		if stage == 19 and response == "stay":
			var before := game.hero.pos
			game.step(FRAME, Vector2.DOWN, false, false, false)
			var travel := game.hero.pos.y - before.y
			_expect(travel > 0.0 and travel < 3.0, "Frost slows walking")
			game.hero.invuln = 5.0
			_tick(game, 180)
			before = game.hero.pos
			game.step(FRAME, Vector2.DOWN, false, false, false)
			_expect(game.hero.pos.y - before.y > 3.0, "Frost wears off")
		else:
			_expect(game.hero.frost_time == 0.0, "Only an unblocked frost shot slows the hero")


func _test_low_health(stage: int) -> void:
	var moves := {7: "captain_guard", 10: "boutique_kicks", 13: "coach_cases", 16: "nurse_whistle",
		19: "jelly_slide", 22: "club_rush", 29: "shop_cart", 25: "dock_crate"}
	var delays := {7: 1.05, 10: 0.85, 13: 0.60, 16: 0.60, 19: 0.82, 22: 0.80, 29: 0.68, 25: 0.95}
	for low in [false, true]:
		var game := _warn(stage, moves[stage])
		var foe := game.enemies[0]
		foe.hp = (foe.max_hp >> 1) - int(low)
		var facing := foe.facing
		var origin := foe.pos
		var follow: String = "dock_hook" if stage == 25 else moves[stage]
		# Sidestep on the opening tell. A return rush must warn at its new end.
		for frame in 150:
			game.step(FRAME, Vector2.UP, false, false, false)
			if foe.chain == 1 or foe.pose in ["idle", "walk"]:
				break
		var label := "%d low=%s" % [stage, low]
		_expect(game.hero.hp == 100 and foe.height == 0.0, "Can dodge on the warned lane at " + label)
		if not low and stage not in [10, 13, 29]:
			_expect(foe.chain == 0 and foe.pose == "idle", "No early follow-up at " + label)
			continue
		var delay: float = delays[stage] if low else {10: 0.60, 13: 0.82, 29: 0.90}[stage]
		_expect(foe.chain == 1 and foe.pose == "warn" and foe.street_move == follow
			and is_equal_approx(foe._pose_time, delay), "Second tell at " + label)
		if stage in [19, 22, 29]:
			_expect(foe.facing == -facing and absf(foe.pos.x - origin.x) > 275.0,
				"Rush crosses before turning at " + label)
		else:
			_expect(foe.facing == facing and foe.pos == origin, "Melee follow-up stays put at " + label)
		_tick(game, ceili(delay * 60.0) + 35)
		_expect(foe.pose in ["walk", "idle"] and game.hero.hp == 100, "Dodge both steps at " + label)


func _test_mirror() -> void:
	for dodge in [false, true]:
		var game := _warn(10, "boutique_mirror")
		var foe := game.enemies[0]
		var target := foe.mirror_pos
		var direction := foe.mirror_facing
		_expect(direction == -foe.facing and target.x + direction * 85 == game.hero.pos.x, "Mirror faces inward")
		for frame in 60:
			game.step(FRAME, Vector2.UP if dodge else Vector2.ZERO, false, false, false)
		_expect(foe.pose == "punch" and foe.mirror_pos == target and foe.mirror_facing == direction,
			"Mirror commits to the announced position")
		_expect(game.hero.hp == (100 if dodge else 86), "Only the locked mirror lane hits")
		_tick(game, 20)
		_expect(foe.mirror_pos == Vector2.ZERO, "No mirror after recovery")


func _test_jump() -> void:
	var game := _warn(25, "dock_crate")
	_tick(game, 40)
	game.step(FRAME, Vector2.ZERO, false, false, true)
	_tick(game, 20)
	_expect(game.enemies[0].pose == "punch" and game.hero.height > 28.0 and game.hero.hp == 100,
		"Jump clears the crate impact")


func _test_split() -> void:
	var game := _wave(19)
	var king := game.enemies[0]
	game.hero.pos = king.pos - Vector2(80, 0)
	game.energy = Combat.ENERGY_BAR
	_expect(game.use_special(0.0, Vector2.ZERO, 1), "Power up at the jelly king")
	king.hp = 20
	game.step(FRAME, Vector2.ZERO, true, false, false)
	var left := game.power_time
	_expect(king.hp == 0 and king.pose == "inflate", "Powered KO still starts a split")
	for frame in 90:
		_tick(game)
		if king.pose == "defeated":
			break
	_expect(king.pose == "defeated" and game.station.porter_fall > 0.0 and game.enemies_defeated == 1,
		"A zero-HP king starts his fall only when splitting finishes")
	_expect(game.power_time == left and game.enemies.size() == 2 and game.station.jelly_box == king.pos,
		"Split pauses power and leaves both minis and the pickup")
	game.energy = Combat.TEAM_COST
	_expect(game.call_team(), "Team can clear minis")
	game.step(Combat.TEAM_DURATION, Vector2.ZERO, false, false, false)
	_expect(game.enemies_defeated == 3 and game.state == "clear", "Exactly three KOs after split")


func _test_rush_contact(stage: int) -> void:
	var moves := {13: "coach_dash", 19: "jelly_slide", 22: "club_rush", 29: "shop_cart"}
	var reach := {13: 100.0, 19: 120.0, 22: 85.0, 29: 150.0}
	for behind in [false, true]:
		var game := _warn(stage, moves[stage])
		var foe := game.enemies[0]
		for frame in 90:
			if foe.pose != "warn":
				break
			_tick(game)
		var direction := foe.facing
		var gap: float = -65.0 if behind else reach[stage] + 40.0
		game.hero.pos = foe.pos + Vector2(direction * gap, 0)
		_tick(game, 2)
		_expect(game.hero.hp == 100, "No contact before the leading edge reaches the hero at %d" % stage)
		_tick(game, 3)
		_expect((game.hero.hp == 100) == behind, "Rush only hits with the visible front at %d" % stage)


func _test_last_hit(stage: int) -> void:
	var game := _wave(stage)
	var foe := game.enemies[0]
	foe.hp = 1
	game.hero.pos.x = game.station.exit_x
	foe.pos = game.hero.pos + Vector2(80, 0)
	game.step(FRAME, Vector2.RIGHT, true, false, false)
	_expect(game.state == "clear" and foe.pose == "defeated" and game.enemies_defeated == 1,
		"Last hit settles immediately at %d" % stage)
	var cash := game.cash
	for frame in 45:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.stage == stage and game.cash == cash, "Fall delays the exit without replaying the reward at %d" % stage)
	for frame in 8:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.stage != stage, "Cross as soon as the fall ends at %d" % stage)


func _test_interrupted_call() -> void:
	var game := _warn(22, "club_command")
	var leader := game.enemies[0]
	game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
	_expect(leader.pose == "hurt", "Charged punch interrupts a command")
	game.hero.invuln = 10.0
	_tick(game, 100)
	_expect(game.enemies.size() == 1, "Interrupted command does not dispatch troops")
	_tick(game, 330)
	_expect(game.enemies.size() == 3, "Reserves still arrive after interruption")
