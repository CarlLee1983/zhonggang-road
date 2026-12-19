extends SceneTree

const DistrictSteps = preload("res://tests/district_test_steps.gd")
const Combat = preload("res://combat.gd")
const OldCityView = preload("res://old_city_view.gd")
const Station = preload("res://station.gd")
const StationView = preload("res://station_view.gd")
const FRAME := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	for test in [_test_platform, _test_parking, _test_coach, _test_disembark, _test_attacks, _test_handoff, _test_early_defeat]:
		if test.call() != true:
			failures += 1
	print("Chaoma street failures: ", failures)
	quit(1 if failures else 0)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _test_platform() -> bool:
	for roll in 8:
		var waves := Station.new(13, roll).waves
		var wave: Dictionary = waves[9]
		var driver: Array = wave.foes.back()
		_expect(wave.landmark == "聯排月台" and wave.coach and wave.foes.size() == 3 and driver.size() > 5 and driver[5] == "ghost_driver"
			and driver[4], "the third arrival at the coach is the elite ghost driver")
		_expect(waves.back().landmark == "第零月台" and waves.back().guardian, "the conductor guards platform zero")
	return true


func _tick(game: Combat, frames: int, move := Vector2.ZERO) -> void:
	for frame in frames:
		game.step(FRAME, move, false, false, false)


func _platform() -> Combat:
	var game := Combat.new()
	game.stage = 13
	game.station = Station.new(13)
	_expect(DistrictSteps.advance(game, 9), "advance through wave 9")
	_expect(game.cash == 249, "nine waves precede the coach")
	game.hero.pos.x = game.station.waves[9].at
	_tick(game, 1, Vector2.RIGHT)
	_tick(game, 75)
	return game


func _team_attack(game: Combat) -> void:
	game.energy = Combat.TEAM_COST
	_expect(game.call_team(), "team attack starts")
	game.step(Combat.TEAM_DURATION, Vector2.ZERO, false, false, false)


func _test_coach() -> bool:
	var game := _platform()
	_team_attack(game)
	_tick(game, 115)
	_expect(game.enemies.is_empty() and game.station.active, "driver waits through arrival and door opening")
	_tick(game, 20)
	_expect(game.enemies.size() == 1 and game.enemies[0].old_city == "ghost_driver",
		"driver steps out at the end of the coach arrival")
	return true


func _test_handoff() -> bool:
	var game := _platform()
	_team_attack(game)
	_tick(game, 150)
	var driver := game.enemies[0]
	_team_attack(game)
	_expect(driver.hp == 38 and game.cash == 249 and game.station.ticket_time == 0.0,
		"the driver survives one team attack without paying the bounty or handing over the ticket")
	_team_attack(game)
	_tick(game, 70, Vector2.RIGHT)
	_expect(game.stage == 13 and game.station.ticket_time > 1.0 and game.cash == 299,
		"the ticket stays visible before departure, including after a finishing special")
	_tick(game, 120)
	_expect(game.state == "fight" and game.station.cleared == 10 and game.cash == 322 and game.has_ticket
		and game.station.ticket_time == 0.0 and game.station.coach_x == 0.0,
		"the ticket and $23 settle before the coach leaves")
	_expect(DistrictSteps.advance(game, 13), "advance through wave 13")
	_expect(game.cash == 391 and game.has_ticket, "the ticket survives to platform zero without another bounty")
	_expect(DistrictSteps.advance(game, 14), "advance through wave 14")
	_expect(game.state == "clear" and game.cash == 533, "the conductor pays $22 and $120 once")
	_tick(game, 180, Vector2.RIGHT)
	_expect(game.stage == 14 and game.state == "rest" and game.cash == 533 and game.has_ticket, "the route continues to the interchange")
	return true


func _test_attacks() -> bool:
	for dodge in [true, false]:
		var game := _platform()
		_team_attack(game)
		_tick(game, 150)
		var driver := game.enemies[0]
		for move in ["dash", "ticket"]:
			for frame in 220:
				if driver.pose == "warn":
					break
				_tick(game, 1)
			_expect(driver.pose == "warn" and driver.street_move == move, "driver signals " + move)
			var hp := game.hero.hp
			var sidestep := Vector2.UP if game.hero.pos.y >= 600 else Vector2.DOWN
			_tick(game, 32 if move == "dash" else 44, sidestep if dodge else Vector2.ZERO)
			_expect(driver.pose == "warn" and game.hero.hp == hp, "warning gives time to avoid " + move)
			_tick(game, 24)
			_expect((game.hero.hp == hp) == dodge, "only hits in the announced lane for " + move)
	return true


func _test_early_defeat() -> bool:
	for retry in [true, false]:
		var game := _platform()
		var heavy := game.enemies[0]
		heavy.pos = game.hero.pos + Vector2(70, 0)
		heavy.hp = 1
		game.step(FRAME, Vector2.ZERO, false, true, false)
		_tick(game, 150)
		var driver: Combat.Fighter = game.enemies.back()
		game.enemies[0].pos = game.hero.pos + Vector2(-350, 0)
		driver.hp = 1
		driver.pos = game.hero.pos + Vector2(70, 0)
		game.step(FRAME, Vector2.RIGHT, false, true, false)
		_tick(game, 10)
		_expect(driver.hp == 0 and game.cash == 299 and game.station.ticket_time == 0.0,
			"the driver bounty pays immediately but the ticket waits for the other foe")
		if retry:
			game.hero.hp = 0
			_tick(game, 1)
			game.retry_checkpoint()
			_expect(game.station.cleared == 7 and game.station.coach_time < 0 and game.cash == 203 and not game.has_ticket,
				"retry removes the coach and rolls back the bounty")
		else:
			_team_attack(game)
			_tick(game, 65)
			_expect(game.station.ticket_time > 1.0, "driver returns to deliver the ticket after the last foe")
	return true


func _test_parking() -> bool:
	var view := StationView.new()
	for side: int in [1, -1]:
		view.reset()
		var previous := view.ticket_driver_x(640.0 + 185.0 * side, 640.0)
		_expect(previous == 640.0 + 370.0 * side, "the driver starts beside the parked coach")
		for step in range(-180, 1901, 5):
			var coach_x: float = 640.0 - step * side
			var driver := view.ticket_driver_x(coach_x, 640.0)
			_expect(driver >= 150.0 and driver <= Station.VIEW_WIDTH - 150.0
				and (driver - 640.0) * side >= 185.0 and absf(driver - previous) <= 5.0,
				"the driver stays visible on the same side when crossing the coach at %s" % coach_x)
			previous = driver
		_expect(view.ticket_driver_x(640.0 + 1900.0 * side, 640.0) == (1130.0 if side > 0 else 150.0),
			"the driver can hand over the ticket far from the coach")
	for offset in [1200.0, 936.0, 620.0]:
		var station := Station.new(13)
		station.cleared = 9
		var trigger: float = station.waves[9].at
		var left: float = trigger - offset
		_expect(station.arrive(trigger, left), "the coach arrives at its platform")
		var parked := station.coach_x
		_expect(parked - left >= 260 and parked - left <= 1020,
			"the whole coach fits inside the captured arena at %s" % left)
		station.tick(FRAME, trigger, trigger + 100.0)
		_expect(not station.arena_locked and station.coach_x == parked, "the coach stays parked as the camera tracks")
		station.clear_wave()
		_expect(station.coach_x == 0.0, "the parked coach leaves before the next wave")
	return true


func _test_disembark() -> bool:
	for hero_x in [410.0, 945.0, 1040.0]:
		var game := _platform()
		_team_attack(game)
		var door := game.station.coach_x + 105.0
		var camera := Vector2(game.station.arena_left, 0)
		game.hero.pos.x = camera.x + hero_x
		for frame in 150:
			if not game.enemies.is_empty():
				break
			_tick(game, 1)
		var driver := game.enemies[0]
		var start := OldCityView.entry_feet(driver.pos - camera, driver)
		_expect(start.is_equal_approx(Vector2(945, 505)), "first frame at the coach door with hero at %s" % hero_x)
		if hero_x >= 945:
			_expect(absf(driver.pos.x - game.hero.pos.x) >= Combat.FRONT_CLEARANCE and driver.pose == "entry",
				"camping the door preserves the normal arrival clearance and delay")
			_tick(game, 21)
			var halfway := OldCityView.entry_feet(driver.pos - camera, driver)
			_expect(halfway.is_equal_approx(Vector2(945, 505).lerp(driver.pos - camera, 0.5)),
				"the driver steps from the door toward the safe position")
		else:
			_expect(absf(driver.pos.x - door) <= 5 and driver.pos.y <= 550,
				"the driver disembarks at the open door instead of the right edge")
			_tick(game, 60)
			_expect(driver.pose == "walk" and driver.pos.x < door and driver.pos.y > 540,
				"the driver steps into the street toward the hero")
	return true
