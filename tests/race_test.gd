extends SceneTree

const Race = preload("res://race.gd")
const FRAME := 1.0 / 60.0

var failed := 0


func _initialize() -> void:
	_test_start()
	_test_powerups()
	_test_obstacles()
	_test_opponent_obstacle()
	_test_two_laps()
	_test_photo_finish()
	print("Race: %d failed" % failed)
	quit(1 if failed > 0 else 0)


func _test_start() -> void:
	var race := Race.new()
	_expect(race.mode == "ready" and race.position == 4, "four scooters wait at the grid")
	race.start()
	_expect(race.mode == "count", "starting begins the countdown")
	for frame in 149:
		race.step(FRAME, 0.0, true, false, false, false)
	_expect(race.p.s == 0.0 and race.clock == 0.0, "holding gas cannot jump the grid")
	race.step(FRAME, 0.0, true, false, false, false)
	_expect(race.mode == "race" and race.events.has("go"), "countdown turns into GO")
	race.step(FRAME, 0.0, true, false, false, false)
	_expect(race.p.s > 0.0 and not race.events.has("go"), "gas moves the rider and GO only fires once")


func _test_powerups() -> void:
	var race := Race.new()
	race.start()
	var saw_charge := false
	var saw_turbo := false
	for frame in 720:
		var turning: bool = race.p.s > 102.0 and race.p.s < 179.0
		var steer := 1.0 if turning and race.p.drift == 0.0 else 0.0
		race.step(FRAME, steer, true, false, turning, false)
		saw_charge = saw_charge or race.events.has("charge")
		saw_turbo = saw_turbo or race.events.has("turbo")
		if race.p.s > 224.0:
			break
	_expect(saw_charge and saw_turbo and race.stats.turbo == 1, "holding then releasing Shift in a bend boosts the rider")
	race.step(FRAME, 0.0, true, false, false, true)
	_expect(race.events.has("tea") and race.p.tea == 0 and race.stats.tea == 1, "clean exit fills the tea for one Space boost")
	var before_brake: float = race.p.v
	race.step(FRAME, 0.0, true, true, false, false)
	_expect(race.p.v < before_brake and race.p.turbo == 0.0, "brake overrides gas and cancels a boost")


func _test_obstacles() -> void:
	for avoid: bool in [false, true]:
		var race := Race.new()
		race.start()
		var bump := false
		for frame in 1600:
			var lane := 0.0
			if race.p.s > 500.0:
				lane = 0.4 if avoid else -0.41
			_riding_frame(race, lane, false, false)
			if race.p.s > 550.0 and race.p.s < 570.0:
				bump = bump or race.events.has("bump")
			if race.p.s > 570.0:
				break
		_expect(race.p.s > 570.0, "rider reaches the first road works")
		_expect(race.stats.obstacles == (0 if avoid else 1), "moving out of the cone lane avoids contact")
		_expect(bump != avoid, "only the collision triggers the bump sound")


func _test_opponent_obstacle() -> void:
	var race := Race.new()
	race.start()
	for frame in 179:
		race.step(FRAME, 0.0, false, false, false, false)

	# Put the leading rider back in the cone lane immediately before contact.
	var bot: Dictionary = race.bots[0]
	bot.s = 557.8
	bot.x = -0.41
	bot.v = 38.0
	race.step(FRAME, 0.0, false, false, false, false)
	_expect(bot.s > 558.0 and absf(bot.x + 0.41) < 0.1 and bot.v < 30.0,
		"a rival caught in the cone lane slows without snapping sideways")
	_expect(race.stats.obstacles == 0, "the player's collision tally excludes the rival's impact")


func _riding_frame(race: Race, lane: float, drift: bool, tea: bool) -> void:
	var bend := Race.curve(race.p.s + 5.0)
	var speed: float = race.p.v / Race.V
	var pull := bend * (0.65 * speed * speed + 0.12 * speed)
	var desired: float = pull + 2.1 * (lane - race.p.x) - 0.51 * race.p.vx
	var steer := 0.0
	if drift and race.p.drift == 0.0:
		steer = signf(bend)
	else:
		if drift:
			desired = (desired - 0.63 * race.p.drift) / 0.35
		elif desired * bend > 0.0:
			desired /= 0.8
		if absf(desired) > (0.44 if drift else 0.19):
			steer = signf(desired)
	race.step(FRAME, steer, true, false, drift, tea)


func _test_two_laps() -> void:
	var race := Race.new()
	for skilled: bool in [false, true]:
		race.start()
		_expect(race.mode == "count" and race.p.s == 0.0 and race.stats.obstacles == 0
			and race.clock == 0.0 and race.lap == 1 and race.position == 4,
			"rematch restores the original grid and clears race results")
		var lap_events := 0
		var movement_continuous := true
		var last: Array[Vector2] = []
		for bot: Dictionary in race.bots:
			last.append(Vector2(bot.s, bot.x))
		for frame in 60 * 175:
			if skilled:
				_compete(race)
			else:
				race.step(FRAME, 0.0, true, false, false, false)
			for index in race.bots.size():
				var bot: Dictionary = race.bots[index]
				var current := Vector2(bot.s, bot.x)
				movement_continuous = movement_continuous and current.x >= last[index].x
				movement_continuous = movement_continuous and current.distance_to(last[index]) < 1.0
				last[index] = current
			if race.events.has("lap"):
				lap_events += 1
			if race.mode == "finish":
				break
		_expect(movement_continuous, "AI advances continuously without teleporting")
		_expect(race.mode == "finish" and race.p.s == 4320.0 and lap_events == 1,
			"the race finishes after 4320 m and exactly one last-lap announcement")
		_expect(race.position == (1 if skilled else 4), "cornering and boost can win, throttle alone loses")
		_expect(race.finish_gap == 0.0 if skilled else race.finish_gap > 0.0,
			"finish records the gap to the actual winner")
		if not skilled:
			var first_time := race.clock
			var last_time := 0.0
			for bot: Dictionary in race.bots:
				_expect(bot.time != null and bot.s > race.p.s, "opponents keep rolling after recording their finish")
				first_time = minf(first_time, bot.time)
				last_time = maxf(last_time, bot.time)
			_expect(last_time - first_time < 3.0, "all three opponents contest the lead")
		print("Race %s: place %d at %.3fs, gap %.3fs, %s" %
			["driving" if skilled else "gas only", race.position, race.clock, race.finish_gap, race.stats])


func _test_photo_finish() -> void:
	for lead: float in [0.0, 0.03]:
		var race := Race.new()
		race.start()
		race.step(2.5, 0.0, false, false, false, false)
		race.clock = 110.0
		race.lap = 2
		race.stats.laps = [55.0]
		race.p.s = 4319.8
		race.p.x = -0.5
		race.p.v = 38.0
		var rival: Dictionary = race.bots[0]
		rival.s = 4319.8 + lead
		rival.x = 0.5
		rival.v = 38.0
		rival.top = 38.0

		race.step(FRAME, 0.0, true, false, false, false)
		_expect(race.mode == "finish" and absf(race.clock - 110.0052631579) < 0.000001,
			"the result records the crossing within the physics tick")
		_expect(absf(rival.s - (4320.0 + lead)) < 0.000001, "the finish snapshot freezes both riders at the same instant")
		if lead == 0.0:
			_expect(race.position == 1 and race.finish_gap == 0.0, "an exact tie shares first place")
		else:
			_expect(race.position == 2 and absf(race.finish_gap - 0.0007894737) < 0.000001,
				"a rival crossing earlier within the same tick wins")


func _compete(race: Race) -> void:
	var distance := fposmod(race.p.s, Race.L)
	var arc := Race.next_arc(race.p.s)
	var bend := Race.curve(race.p.s + 5.0)
	var lane := 0.0
	for pad: Array in Race.PADS:
		if pad[0] - distance < 40.0 and pad[0] - distance > -4.0:
			lane = pad[1]
	for obstacle: Array in Race.HAZARDS:
		if obstacle[0] - distance < 42.0 and obstacle[0] - distance > -4.0:
			var center: float = obstacle[1]
			lane = -0.53 if center >= 0.0 else 0.53
	var drift: bool = absf(bend) > 0.17 and arc[0] < 0.0 and arc[1] > 28.0
	var tea: bool = race.p.tea == 2 and arc[0] > 52.0 and race.p.turbo <= 0.0
	_riding_frame(race, lane, drift, tea)


func _expect(condition: bool, description: String) -> void:
	if not condition:
		failed += 1
		push_error(description)
