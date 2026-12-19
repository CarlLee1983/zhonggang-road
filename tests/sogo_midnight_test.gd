extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	var game := _midnight()
	_expect(game.station.midnight and game.enemies[0].old_city == "queen",
		"the music clock strikes midnight and the window queen appears")
	_tick(game, 75)
	_expect(game.enemies.size() == 2 and game.enemies[1].old_city == "mannequin",
		"the window mannequin joins the queen")
	game.hero.hp = 0
	_tick(game, 1)
	game.retry_checkpoint()
	_expect(game.station.cleared == 0 and not game.station.midnight and game.enemies.is_empty(),
		"retry rewinds the clock and clears both arrivals")
	_test_mirror()
	_test_interrupt()
	_test_grab_and_power()
	_test_clear()
	print("SOGO midnight failures: ", failures)
	quit(1 if failures else 0)


func _midnight() -> Combat:
	var game := Combat.new()
	game.stage = Station.SOGO_STOP
	game.station = Station.new(game.stage, 0)
	game.station.cleared = 4
	game.hero.pos = Vector2(2010, 600)
	_tick(game, 1, Vector2.RIGHT)
	_expect(not game.station.midnight and game.enemies.is_empty(), "approaching the clock keeps the street quiet")
	game.hero.pos.x = 2030
	_tick(game, 1)
	return game


func _tick(game: Combat, frames: int, move := Vector2.ZERO) -> void:
	for frame in frames:
		game.step(FRAME, move, false, false, false)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _test_mirror() -> void:
	for sidestep in [false, true]:
		var game := _midnight()
		var queen := game.enemies[0]
		_tick(game, 40)
		_expect(queen.mirror_active and queen.pose == "warn" and absf(queen.pos.x - game.hero.pos.x) > 130,
			"the queen telegraphs from beyond melee range")
		_expect(game.enemies.size() == 2 and game.enemies[1].boost_time > 0.0,
			"the queen orders the mannequin forward")
		var hp := game.hero.hp
		var feet := game.hero.pos
		_tick(game, 35, Vector2.UP if sidestep else Vector2.ZERO)
		_expect(game.hero.hp == hp, "the mirror gives time to leave the marked lane")
		_tick(game, 10)
		if sidestep:
			_expect(game.hero.hp == hp, "switching lanes avoids the mirror")
			for frame in 15:
				if queen.pose != "warn":
					break
				_tick(game, 1)
			_expect(queen.pose == "punch" and not queen.mirror_active, "danger ends when the mirror strikes")
			game.hero.pos = feet
			_tick(game, 5)
			_expect(game.hero.hp == hp, "re-entering the lane during follow-through is safe")
		else:
			_expect(game.hero.hp < hp and (game.hero.pos.x - feet.x) * queen.mirror_facing > 0, "the mirror hits from behind")


func _test_interrupt() -> void:
	for lethal in [false, true]:
		var game := _midnight()
		var queen := game.enemies[0]
		_tick(game, 40)
		var partner := game.enemies[1]
		queen.pos = game.hero.pos + Vector2(60, 0)
		if lethal:
			queen.hp = 1
		var hp := game.hero.hp
		game.step(FRAME, Vector2.ZERO, false, true, false)
		_expect(queen.hp < queen.max_hp and (queen.hp == 0) == lethal and not queen.mirror_active,
			"interrupting or defeating the queen breaks the reflection immediately")
		_expect(partner.boost_time == 0.0, "a broken command releases the mannequin")
		_tick(game, 45)
		_expect(game.hero.hp == hp, "a broken mirror cannot land a delayed hit")


func _test_grab_and_power() -> void:
	for grab in [true, false]:
		var game := _midnight()
		var queen := game.enemies[0]
		_tick(game, 40)
		var partner := game.enemies[1]
		_expect(queen.mirror_active and not queen.elite, "the queen casts without a second elite bounty")
		if grab:
			queen.pos = game.hero.pos + Vector2(60, 0)
			var controls := Combat.Controls.new()
			controls.grab_pressed = true
			game.step(FRAME, Vector2.ZERO, false, false, false, -1.0, false, false, false, controls)
			_expect(game.grabbed == queen, "the queen can be grabbed while casting")
		else:
			queen.pos = game.hero.pos + Vector2(60, 0)
			game.energy = Combat.ENERGY_BAR
			_expect(game.use_special(0.0, Vector2.DOWN, 1), "power starts during the cast")
			_tick(game, 18)
			_expect(queen.hp == queen.max_hp and queen.mirror_active and partner.boost_time > 0.0,
				"power alone leaves the mirror and command intact")
			game.step(FRAME, Vector2.ZERO, true, false, false)
			_expect(queen.hp == queen.max_hp - 23 and queen.pose == "hurt", "a powered jab interrupts the queen")
		_expect(not queen.mirror_active and partner.boost_time == 0.0,
			"a grab or powered jab breaks the reflection and the command")


func _test_clear() -> void:
	var game := _midnight()
	_tick(game, 40)
	game.energy = Combat.TEAM_COST
	_expect(game.call_team(), "team support can break the final cast")
	game.step(Combat.TEAM_DURATION, Vector2.ZERO, false, false, false)
	_expect(game.state == "clear" and game.enemies.is_empty() and game.station.cleared == 5
		and game.station.midnight and game.cash == 150,
		"the last wave pays $30 and the $120 street bonus without another elite reward")
