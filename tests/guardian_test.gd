extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0
var failed := 0


func _initialize() -> void:
	var normal := _kick_delay(150)
	var delayed := _kick_delay(149)
	_expect(normal >= 15 and delayed - normal == 15, "Only below half HP does the last kick wait another half beat")
	_test_interruption()
	for hp in [160, 159]:
		_test_cart(hp)
	for hp in [170, 169]:
		_test_clock(hp)
	for broken in [false, true]:
		_test_clock_exit(broken)
	for stage in [1, 4, 28]:
		_test_fall(stage)
	print("Guardian failures: ", failed)
	quit(1 if failed else 0)


func _encounter(stage: int, health: int) -> Combat:
	var game := Combat.new()
	game.stage = stage
	game.station = Station.new(stage)
	game.station.cleared = 11
	game.hero.pos.x = game.station.waves[11].at
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	var foe := game.enemies[0]
	_expect(foe.pose == "entry" and not foe.elite and not foe.is_light(), "Guardian enters separately from the elite")
	foe.hp = health
	game.hero.pos = foe.pos - Vector2(80, 0)
	return game


func _tick(game: Combat) -> void:
	game.step(FRAME, Vector2.ZERO, false, false, false)


func _kick_delay(health: int) -> int:
	var game := _encounter(1, health)
	var foe := game.enemies[0]
	var held := 0
	for frame in 360:
		_tick(game)
		if foe.street_move == "rhythm" and foe.pose == "warn":
			game.hero.pos = foe.pos + Vector2(70, 60)
		if foe.street_move == "finale" and foe.pose == "warn":
			held += 1
			_expect(foe.facing == -1, "The last kick stays on the announced side")
		if foe.street_move == "sonic" and foe.pose == "pulse":
			_expect(game.hero.hp == game.hero.max_hp - 15, "Changing lanes avoids both kicks, but the pulse hits behind")
			return held
	_expect(false, "The dance leader follows kicks with a sound pulse")
	return held


func _test_interruption() -> void:
	for charged in [false, true]:
		var game := _encounter(4, 320)
		var foe := game.enemies[0]
		for frame in 180:
			_tick(game)
			if foe.pose == "warn":
				break
		game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, charged)
		_expect(foe.hp < 320 and foe.pose == ("hurt" if charged else "warn"), "Only charged punches interrupt the stall keeper's windup")


func _test_cart(health: int) -> void:
	var game := _encounter(4, health)
	var foe := game.enemies[0]
	var brake := 0
	var windup := 0
	var charged := false
	for frame in 420:
		_tick(game)
		if foe.pose == "warn" and foe.street_move == "cart":
			game.hero.pos.y = 665
		if foe.pose == "charge":
			charged = true
		if foe.street_move == "brake":
			brake += 1
		if foe.pose == "warn" and foe.street_move == "flip":
			windup += 1
			game.hero.pos.x = foe.pos.x + foe.facing * 215
		if foe.pose == "canopy":
			_expect(charged and game.hero.hp == game.hero.max_hp, "Sidestep the charge and retreat from the table")
			_expect(windup >= 54, "The flip always gives at least 0.9 seconds to back away")
			_expect(brake >= 18 if health < 160 else brake == 0, "Only below half HP does braking link the two attacks")
			return
	_expect(false, "Stall keeper flips the table")


func _test_clock(health: int) -> void:
	var game := _encounter(28, health)
	var foe := game.enemies[0]
	game.hero.invuln = 20.0
	var first := ""
	var gears := false
	var after_bell := false
	for frame in 900:
		_tick(game)
		if foe.pose == "warn" and first == "":
			first = foe.street_move
			_expect(first == ("summon" if health < 170 else "gears"), "Only below half HP does the clockmaker summon first")
		if foe.pose == "warn" and foe.street_move == "gears" and not gears:
			gears = true
			if health < 170:
				_expect(game.street_events.since_bell >= 1.0, "The hero can land after the bell before a gear combo starts")
		if foe.pose == "warn" and foe.street_move == "gears" and game.street_events.puppet != Vector2.ZERO and not after_bell:
			after_bell = true
			var elapsed := game.street_events.since_bell
			_expect(elapsed >= 1.0 and (elapsed < 1.2 if health < 170 else elapsed >= 1.5), "Below half HP the gear combo starts sooner after the bell")
		if gears and after_bell and foe.street_move == "gear_finish" and foe.pose == "punch":
			return
	_expect(false, "Clockmaker summons and finishes a gear combo")


func _test_clock_exit(broken: bool) -> void:
	var game := _encounter(28, 1)
	var foe := game.enemies[0]
	var events := game.street_events
	for frame in 270:
		_tick(game)
		if events.bell:
			break
	_expect(events.bell and not game.station.projectiles.is_empty(), "Start the finish with a live quake")
	if broken:
		# Keep another source's shockwave and a parcel in flight outside the hero's lane.
		var other := game.hero.pos - Vector2(80, 100)
		var quake := {"pos": other, "direction": -1, "remaining": Station.QUAKE_REACH, "quake": true}
		var parcel := {"pos": other, "direction": -1, "remaining": Station.BOX_RANGE}
		game.station.projectiles.append(quake)
		game.station.projectiles.append(parcel)
		game.hero.invuln = 0.0
		var before := game.hero.hp
		events.hit(24)
		_expect(events.puppet_broken, "Break the summoned puppet before the last hit")
		_expect(game.station.projectiles == [quake, parcel], "Only the broken puppet's waves disappear immediately")
		for frame in 24:
			_tick(game)
		_expect(foe.hp > 0 and game.state == "fight" and game.hero.hp == before,
			"A broken puppet cannot hit a vulnerable hero while the clockmaker is alive")
	game.hero.pos = foe.pos - Vector2(80, 0)
	game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
	_expect(game.state == "clear" and events.bell and events.puppet == Vector2.ZERO
		and game.station.projectiles.is_empty(), "The last bell clears both the puppet and the quake")
	var health := game.hero.hp
	var x := game.hero.pos.x
	for frame in 42:
		game.step(FRAME, Vector2.LEFT, false, false, false)
		_expect(not events.bell and game.hero.hp == health, "No more bells or damage after the last hit")
	_expect(game.hero.pos.x < x and game.stage == 28, "The player can move during the clockmaker's fall")
	game.hero.pos.x = game.station.exit_x
	for frame in 15:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		if game.stage != 28:
			break
	_expect(game.stage == 6 and game.museum != null and game.hero.hp == health,
		"Enter the museum only by crossing the exit after the last bell")


func _test_fall(stage: int) -> void:
	var game := _encounter(stage, 1)
	var foe := game.enemies[0]
	for frame in 48:
		_tick(game)
	game.hero.pos = Vector2(game.station.exit_x, 600)
	foe.pos = game.hero.pos + Vector2(75, 0)
	var expected_fall: float = {1: 1.15, 4: 1.24, 28: 0.82}[stage]
	for frame in 30:
		game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
		if game.state == "clear":
			break
	_expect(game.state == "clear" and is_equal_approx(game.station.porter_fall, expected_fall - FRAME),
		"The guardian settles on the last hit at stop %d with %.2fs fall lock" % [stage, expected_fall])
	if stage == 1:
		_expect(game.review_clue() and game.has_plaza_shadow, "The ship clue is available immediately")
	var street := game.station
	var idle := street.idle
	for frame in floori(expected_fall / FRAME) - 2:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.stage == stage, "Holding right must not clip the defeat at stop %d" % stage)
	for frame in 4:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		if game.stage != stage:
			break
	_expect(game.stage != stage, "The held direction exits within two seconds")
	_expect(is_equal_approx(street.idle, idle), "Waiting at the exit for a fall is not player idle time")


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)
