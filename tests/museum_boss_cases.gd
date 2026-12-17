extends RefCounted

const Combat = preload("res://combat.gd")
const Tactics = preload("res://tests/museum_tactics.gd")
const FRAME := 1.0 / 60.0

var _enter: Callable
var _advance_to_museum: Callable
var _expect: Callable


func run(enter_museum: Callable, advance_to_museum: Callable, check: Callable) -> void:
	_enter = enter_museum
	_advance_to_museum = advance_to_museum
	_expect = check
	_stomp()
	_pounce_and_tail()
	_counter_and_enrage()
	_meteors()
	_retry()
	_timed_fights()


func _stomp() -> void:
	for sample: Array in [[54.75, false, true], [55.25, false, false], [-54.75, true, false], [-55.25, false, false]]:
		var game: Combat = _enter.call()
		var boss := game.enemies[0]
		game.hero.pos = boss.pos - Vector2(240, 0)
		var health := game.hero.hp
		_tick(game)
		_expect.call(boss.pose == "warn" and game.museum.move == "stomp", "mid-range announces a stomp")
		game.hero.pos.y = boss.pos.y + float(sample[0])
		_tick(game, 59)
		_expect.call(game.hero.hp == health and game.museum.phase == "warn", "the frame before the stomp cannot deal damage")
		_tick(game)
		_expect.call(game.hero.hp == health and boss.pose == "punch", "the stomp lands before the wave reaches 240 pixels")
		_tick(game, 14)
		game.step(FRAME, Vector2.ZERO, false, false, sample[1])
		_tick(game, 9)
		_expect.call(game.hero.hp == health, "the wave cannot hit before the front reaches the player")
		_tick(game)
		_expect.call(game.hero.hp == health - (20 if sample[2] else 0),
			"the arriving wave hits grounded feet inside its lane, and can be jumped over")
		if sample[1]:
			_expect.call(game.museum.result == "dodge" and game.hero.height > 27.0,
				"a jump over the live front gives immediate dodge feedback")
		_tick(game, 15)
		_expect.call(game.hero.hp == health - (20 if sample[2] else 0), "the crossed wave does not hit again")

	var mirrored: Combat = _enter.call()
	mirrored.enemies[0].pos.x = 600.0
	mirrored.hero.pos = Vector2(840, 600)
	var health := mirrored.hero.hp
	_tick(mirrored)
	_expect.call(mirrored.museum.direction == 1, "the rightward stomp locks the mirrored direction")
	_tick(mirrored, 84)
	_expect.call(mirrored.hero.hp == health, "the rightward wave is safe before arrival")
	_tick(mirrored)
	_expect.call(mirrored.hero.hp == health - 20, "the rightward wave reaches the same edge on the same frame")


func _pounce_and_tail() -> void:
	for sample: Array in [[90, "tail", 48.75, true], [90, "tail", 49.25, false],
			[365, "pounce", 30.75, true], [365, "pounce", 31.25, false]]:
		var game: Combat = _enter.call()
		var boss := game.enemies[0]
		game.hero.pos = boss.pos - Vector2(float(sample[0]), 0)
		var health := game.hero.hp
		_tick(game)
		_expect.call(game.museum.move == sample[1] and game.museum.phase == "warn",
			"distance selects %s" % sample[1])
		game.hero.pos.y = boss.pos.y + float(sample[2])
		var warning := game.museum.zone
		_until(game, "active")
		if sample[1] == "pounce":
			_tick(game, 14)
			_expect.call(game.hero.hp == health, "the pounce cannot reach the distant end of its tell early")
		_until(game, "recover")
		_expect.call(game.museum.zone == warning and (game.hero.hp < health) == sample[3],
			"%s active animation shares its warned outside edge" % sample[1])
		var wait := _until(game, "warn")
		var expected := 45 if sample[1] == "tail" else 57
		_expect.call(wait >= expected and game.museum.move != sample[1], "%s recovers and cannot repeat immediately" % sample[1])


func _counter_and_enrage() -> void:
	var changed: Combat = _enter.call()
	var normal: Combat = _enter.call()
	for game: Combat in [changed, normal]:
		# Random street encounters can leave different HP before the same stomp.
		game.hero.hp = game.hero.max_hp
		game.hero.pos = game.enemies[0].pos - Vector2(145, 0)
		_tick(game)
	var boss := changed.enemies[0]
	var zone := changed.museum.zone
	var heading := changed.museum.direction
	boss.hp = int(boss.max_hp * 0.5) + 6
	_tick(normal, 15)
	_tick(changed, 14)
	_tick(changed, 1, Vector2.ZERO, true)
	_expect.call(boss.hp * 2 == boss.max_hp and not changed.museum.enraged,
		"a kick during the announced stomp crosses half health with only chip damage")
	var warning := _until(normal, "active")
	_expect.call(_until(changed, "active") == warning and changed.museum.move == "stomp"
		and changed.museum.zone == zone and changed.museum.direction == heading,
		"crossing half preserves the stomp's launch frame, lane, and direction")
	var active := _until(normal, "recover")
	_expect.call(_until(changed, "recover") == active and changed.hero.hp == normal.hero.hp,
		"crossing half preserves the original active length and damage")

	for boundary: bool in [false, true]:
		var game: Combat = _enter.call()
		var target := game.enemies[0]
		game.hero.pos = target.pos - Vector2(140, 0)
		_tick(game)
		_until(game, "active")
		_tick(game, 53 + int(boundary))
		game.hero.pos = target.pos - Vector2(110, -36)
		var before := target.hp
		_tick(game, 1, Vector2.ZERO, true)
		_expect.call(before - target.hp == (24 if boundary else 6),
			"stomp counter damage starts on the first recover frame")

	for boundary: bool in [false, true]:
		var game: Combat = _enter.call()
		var target := game.enemies[0]
		game.hero.pos = target.pos - Vector2(140, -60)
		_tick(game)
		game.hero.pos.y = target.pos.y
		_until(game, "recover")
		_tick(game, 83 + int(boundary))
		game.hero.pos = target.pos - Vector2(95, 0)
		var before := target.hp
		_tick(game, 1, Vector2.ZERO, true)
		_expect.call(before - target.hp == (6 if boundary else 24),
			"stomp counter damage ends after the last recover frame")

	_expect.call(_until(changed, "enrage") == 84, "the stomp exposes its foot for all 84 recover frames before rage")
	_expect.call(changed.museum.enraged and boss.pose == "enrage", "the museum plays its rage animation after the stomp")
	_expect.call(_until(changed, "warn") == 63 and changed.museum.move == "meteors", "rage unlocks fossil meteors")


func _meteors() -> void:
	for sample: Array in [[50.75, 100, 1, 24], [51.25, 100, 0, 0], [-51.25, 100, 0, 0],
			[0.0, 100, 2, 35], [0.0, 125, 2, 43]]:
		var game := _begin_meteors()
		game.hero.max_hp = sample[1]
		game.hero.hp = sample[1]
		var health := game.hero.hp
		game.hero.pos.y = 600.0 + float(sample[0])
		_tick(game, 86)
		_expect.call(game.museum.phase == "warn" and game.hero.hp == health, "craters are safe throughout the 1.45-second warning")
		var hits := 0
		while game.museum.phase in ["warn", "active"]:
			var before := game.hero.hp
			_tick(game)
			hits += int(game.hero.hp < before)
		_expect.call(hits == sample[2] and health - game.hero.hp == sample[3],
			"fossils respect the crater boundary, both safe lanes, and the 35-percent cap")
		if sample[0] == 0 and sample[1] == 100:
			_meteor_cooldown(game)

	var late := _begin_meteors()
	late.hero.pos.y = 652.0
	var health := late.hero.hp
	_until(late, "active")
	_tick(late, 8)
	late.hero.pos.y = 600.0
	_tick(late)
	_expect.call(late.hero.hp == health, "the first crater stops damaging on its ninth active frame")

	var safe := _begin_meteors()
	health = safe.hero.hp
	_tick(safe, 26, Vector2.UP)
	_expect.call(safe.hero.pos.y <= 549.0 and safe.museum.phase == "warn",
		"movement reaches the sidewalk within the meteor warning")
	_until(safe, "recover")
	_expect.call(safe.hero.hp == health and safe.museum.result == "dodge", "staying on the sidewalk dodges both volleys")


func _meteor_cooldown(game: Combat) -> void:
	var frame := 168
	var seen := false
	var next_warn := -1
	while frame < 1120 and not seen:
		game.hero.hp = game.hero.max_hp
		var previous := game.museum.phase
		_tick(game)
		frame += 1
		if previous != "warn" and game.museum.phase == "warn":
			if next_warn < 0:
				next_warn = frame
			if game.museum.move == "meteors":
				seen = true
	_expect.call(next_warn >= 303, "the fossil rain leaves a 135-frame fatigue window")
	_expect.call(seen and frame >= 900 and frame <= 1080, "fossils use a separate 15-second cooldown")


func _retry() -> void:
	var game := _begin_meteors()
	for frame in 1800:
		if game.state == "lost":
			break
		_tick(game)
	_expect.call(game.state == "lost", "a first museum attempt can be lost after fossil rain")
	game.retry_checkpoint()
	_expect.call(game.stage == 5 and game.state == "rest" and game.museum == null,
		"retry clears museum hazards and returns to the park")
	_advance_to_museum.call(game)
	_expect.call(game.stage == 6 and game.museum != null, "the park checkpoint replays the plaza before the museum")
	if game.museum == null:
		return
	_expect.call(not game.museum.enraged and game.museum.meteor_marks().is_empty()
		and game.enemies[0].hp == game.enemies[0].max_hp, "re-entry restores the museum boss and removes stale craters")
	game.enemies[0].hp = floori(game.enemies[0].max_hp * 0.5)
	_until(game, "warn")
	_expect.call(game.museum.move == "meteors", "a previous attempt's cooldown does not delay the next meteor tell")


func _timed_fights() -> void:
	for build: Array in [[0, false, true], [0, false, false], [0, true, false], [10, false, false], [10, true, false]]:
		var game: Combat = _enter.call()
		game.attack_bonus = build[0]
		var elapsed := 0
		var counter_used := false
		var patient: bool = build[2]
		while game.state == "fight" and elapsed < 6000:
			var inputs := Tactics.inputs(game)
			var use_punch: bool = build[1]
			if game.museum.phase != "recover":
				counter_used = false
			var counter: bool = inputs[1] and (not patient or not counter_used)
			var attacks := game.attack_count
			game.step(FRAME, inputs[0], counter and use_punch, counter and not use_punch, inputs[2])
			counter_used = counter_used or game.attack_count != attacks
			elapsed += 1
		if patient:
			_expect.call(elapsed * FRAME >= 60.0 and elapsed * FRAME <= 75.0,
				"one confirmed counter per opening clears in the target 60 to 75 seconds")
		_expect.call(game.state == "clear", "timed museum run clears with %s and attack bonus %d" %
			["punch" if build[1] else "kick", build[0]])
		print("Museum: %s %+d, %.2f s, %d HP (%s%s)" %
			["punch" if build[1] else "kick", build[0], elapsed * FRAME, game.hero.hp, game.state,
				", one counter per opening" if patient else ""])


func _begin_meteors() -> Combat:
	var game: Combat = _enter.call()
	var boss := game.enemies[0]
	game.hero.pos = boss.pos - Vector2(130, 0)
	boss.hp = floori(boss.max_hp * 0.5)
	_until(game, "warn")
	return game


func _tick(game: Combat, frames := 1, movement := Vector2.ZERO, kick := false) -> void:
	for frame in frames:
		game.step(FRAME, movement, false, kick, false)


func _until(game: Combat, phase: String, limit := 720) -> int:
	for frame in limit:
		if game.museum.phase == phase:
			return frame
		_tick(game)
	return -1
