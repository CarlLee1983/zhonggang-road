extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const DistrictSteps = preload("res://tests/district_test_steps.gd")
const FRAME := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	_expect(_door_objects(), "door interaction finished")
	for action in ["early", "hit", "arrive"]:
		_expect(_entry(action), "entry scenario finished")
	for stage in [29, 25]:
		for roll in [0, 15]:
			var waves := Station.new(stage, roll).waves
			_expect(waves.size() == (15 if Station.is_district(stage) else 8) and waves[0].foes[0][3] == ("shopper" if stage == 29 else "container"),
				"original first wave and expected encounter count")
			var lead: Array = waves[10 if Station.is_district(stage) else 7].foes[0]
			_expect(lead[4] and lead[3] == ("dive" if stage == 29 else "flying_kick"),
				"port elite leads the clue wave")
			if not Station.is_district(stage):
				continue
			var boss: Array = waves.back().foes[0]
			_expect(boss[6] and boss[3] == ("shopper_king" if stage == 29 else "foreman")
				and boss[1] == (370 if stage == 29 else 380), "district guardian leads the finale")
		_expect(_retry(stage), "retry scenario finished")
		_expect(_clue(stage), "clue scenario finished")
		for action in ["wait", "evade", "interrupt"]:
			_expect(_attack(stage, action), "attack scenario finished")
	print("Port street failures: ", failures)
	quit(1 if failures else 0)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _elite(stage: int) -> Combat:
	var game := Combat.new()
	# Enter through 沙鹿老街 to keep a valid shop fallback for checkpoint restores.
	game.station = null
	game.has_ticket = true
	game.has_photo = true
	for previous in [22, 24 if stage == 29 else 29]:
		game.stage = previous
		game.state = "clear"
		game.hero.pos.x = Combat.EXIT_X
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.stage == stage, "arrive with a shop checkpoint")
	var wave := 10 if Station.is_district(stage) else 7
	if not DistrictSteps.advance(game, wave):
		_expect(false, "reach the elite wave")
		return game
	game.station.waves[wave].foes.resize(1)
	game.hero.pos.x = game.station.waves[wave].at
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	if stage == 29:
		_expect(game.enemies.is_empty(), "carriage opens before passenger becomes targetable")
	var running := 0
	for frame in 240:
		game.step(FRAME, Vector2.ZERO, false, false, false)
		if not game.enemies.is_empty() and game.enemies[0].pose == "walk":
			running += 1
		if not game.enemies.is_empty() and game.enemies[0].pose == "warn":
			break
	if stage == 25:
		_expect(running >= 24, "son sprints before crouching")
	return game


func _attack(stage: int, action: String) -> bool:
	var game := _elite(stage)
	var foe := game.enemies[0]
	_expect(foe.pose == "warn" and game.hero.hp == game.hero.max_hp, "safe warning before attack")
	if action == "interrupt":
		game.hero.pos = foe.pos - Vector2(90, 0)
		game.step(FRAME, Vector2.ZERO, true, false, false)
		_expect(foe.pose == "hurt", "warning interrupted")
		return true
	var airborne := false
	var landed := false
	for frame in 95:
		game.step(FRAME, Vector2.DOWN if action == "evade" else Vector2.ZERO, false, false, false)
		airborne = airborne or foe.height > 48
		landed = landed or foe.pose == "land"
	_expect(airborne and landed, "rush rises and lands")
	_expect((game.hero.hp < game.hero.max_hp) == (action == "wait"), "rush stays on warned lane")
	return true


func _clue(stage: int) -> bool:
	var game := _elite(stage)
	var foe := game.enemies[0]
	game.hero.pos = foe.pos - Vector2(90, 0)
	foe.hp = 1
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(game.state == "fight" and game.enemies.is_empty(), "defeat waits for the clue sequence")
	var phases := []
	var cleared := 11 if Station.is_district(stage) else 8
	for frame in 300:
		if game.station.cleared == cleared:
			break
		_expect(not game.has_manifest and not game.has_warehouse_badge, "clue pending until clear")
		if not phases.has(game.station.port_phase):
			phases.append(game.station.port_phase)
		game.step(FRAME, Vector2.ZERO, false, false, false)
	var expected := ["case", "manifest", "farewell", "pickup"] if stage == 29 else ["badge", "flee", "pickup"]
	_expect(phases == expected and game.station.cleared == cleared and game.state == ("fight" if Station.is_district(stage) else "clear"), "full sequence plays once")
	_expect(game.has_manifest == (stage == 29) and game.has_warehouse_badge == (stage == 25), "station grants its own clue")
	_expect(game.can_board() == (stage == 29), "only the manifest completes boarding requirements")
	var cash := game.cash
	for frame in 30:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.cash == cash, "no duplicate settlement")
	var next := 25 if stage == 29 else 26
	if Station.is_district(stage):
		var prior := game.checkpoint_data()
		_expect(prior.segment_wave == 8 and not prior.progress.has_manifest and not prior.progress.has_warehouse_badge,
			"the clue is pending until wave 12")
		if not DistrictSteps.advance(game, 12):
			return false
		_expect(game.station.port_phase.is_empty() and game.station.carriage == Vector2.ZERO,
			"no repeat carriage or clue")
		var resumed := Combat.new()
		_expect(resumed.resume_checkpoint(game.checkpoint_data()) and resumed.stage == stage
			and resumed.station.cleared == 12 and resumed.has_manifest == (stage == 29)
			and resumed.has_warehouse_badge == (stage == 25), "wave 12 banks the clue")
		if not DistrictSteps.advance(game, 15):
			return false
		_expect(game.cash == (546 if stage == 29 else 611), "elite and guardian rewards settle once")
		var saved := Combat.new()
		_expect(game.state == "clear" and saved.resume_checkpoint(game.checkpoint_data()) and saved.stage == next
			and saved.has_manifest == (stage == 29) and saved.has_warehouse_badge == (stage == 25),
			"clearing the street saves the clue at the next stop")
	game.hero.pos.x = game.station.exit_x
	for frame in 120:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		if game.stage != stage:
			break
	_expect(game.stage == next, "walk to next stop after the guardian falls")
	game.step(FRAME, Vector2.ZERO, false, false, false)
	game.state = "lost"
	game.retry_checkpoint()
	_expect(game.has_manifest == (stage == 29) and game.has_warehouse_badge == (stage == 25), "next checkpoint preserves clue")
	game.reset()
	_expect(not game.has_manifest and not game.has_warehouse_badge, "new run clears clues")
	return true


func _retry(stage: int) -> bool:
	var game := _elite(stage)
	var foe := game.enemies[0]
	game.hero.pos = foe.pos - Vector2(90, 0)
	foe.hp = 1
	game.enemies.append(Combat.Fighter.new(foe.pos + Vector2(180, 0), 50, 1, -1))
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(foe.hp == 0 and game.station.port_phase.is_empty(), "waits for surviving ally")
	game.state = "lost"
	game.retry_checkpoint()
	_expect(game.station.port_pos == Vector2.ZERO and game.station.carriage == Vector2.ZERO
		and not game.has_manifest and not game.has_warehouse_badge, "retry drops unearned evidence")
	return true


func _outlet() -> Combat:
	var game := Combat.new()
	game.stage = Station.OUTLET_STOP
	game.station = Station.new(game.stage)
	game.station.cleared = 10
	game.hero.pos.x = game.station.waves[10].at
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.cargo_is_cart and game.station.port_phase == "door", "full passenger wave has cart and carriage")
	return game


func _door_objects() -> bool:
	var game := _outlet()
	game.hero.pos = game.cargo_pos
	game.hero.facing = -1
	var controls := Combat.Controls.new()
	controls.grab_pressed = true
	controls.grab_down = true
	game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
	_expect(game.carrying_parcel, "can take parcel while door opens")
	controls = Combat.Controls.new()
	controls.parcel_down = true
	controls.punch_pressed = true
	game.step(FRAME, Vector2.ZERO, true, false, false, -1, false, false, false, controls)
	_expect(game.parcel_swing and game.parcel_direction == 0, "swing consumes parcel on attack frame")
	for frame in 36:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(not game.parcel_swing and game.parcel_pos == Vector2.ZERO, "no projectile after swing")
	var origin := game.cargo_pos
	controls = Combat.Controls.new()
	controls.grab_pressed = true
	game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
	_expect(game.cargo_pushed and game.cargo_pos.x < origin.x, "cart moves while door opens")
	for frame in 80:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.cargo_pos == Vector2.ZERO and game.parcel_direction == 0
		and game.enemies[0].hp == game.enemies[0].max_hp, "expired objects cannot hit passenger")
	return true


func _entry(action: String) -> bool:
	var game := _outlet()
	game.hero.pos = game.station.waves[10].foes[0][0]
	game.hero.facing = -1
	var landing := game.hero.pos + Vector2(350, 0)
	for frame in 110:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.enemies.is_empty(), "passenger waits for full door animation")
	game.step(FRAME, Vector2.ZERO, false, false, false)
	var foe := game.enemies[0]
	_expect(foe.pos == game.station.carriage, "passenger enters at carriage")
	if action == "early":
		game.step(FRAME, Vector2.ZERO, true, false, false)
		_expect(foe.hp == foe.max_hp, "punch on future lane misses")
		return true
	for frame in 21:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(foe.pos.distance_to(game.station.carriage.lerp(landing, 0.5)) < 1, "halfway at half entry")
	if action == "hit":
		game.hero.pos = foe.pos + Vector2(90, 0)
		var before := foe.pos
		game.step(FRAME, Vector2.ZERO, true, false, false)
		_expect(foe.pose == "hurt" and foe.pos.distance_to(before) <= 11, "hit interrupts without teleporting")
		return true
	for frame in 21:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(foe.pos.distance_to(landing) < 1, "arrives at original landing on time")
	for frame in 35:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(game.enemies.size() == 2, "reinforcement arrives on schedule")
	return true
