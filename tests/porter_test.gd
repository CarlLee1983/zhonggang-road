extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0

var failed := 0


func _initialize() -> void:
	var game := _encounter()
	var porter := game.enemies[0]
	_expect(porter.kind == Station.CART_KIND and porter.pose == "entry" and porter.hp == 300, "porter opens with a protected introduction")
	for charged in [false, true]:
		game = _encounter()
		porter = game.enemies[0]
		for frame in 240:
			game.step(FRAME, Vector2.ZERO, false, false, false)
			if porter.pose == "warn":
				break
		_expect(porter.pose == "warn", "cart charge has a visible tell")
		game.hero.pos = porter.pos - Vector2(90, 0)
		game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, charged)
		_expect(porter.pose == ("hurt" if charged else "warn"), "only a charged punch interrupts the charge tell")
	for hp in [150, 149]:
		game = _encounter()
		porter = game.enemies[0]
		porter.hp = hp
		game.hero.invuln = 12.0
		var moves := []
		var last_pose := ""
		var shots: Array[Dictionary] = []
		for frame in 660:
			game.step(FRAME, Vector2.ZERO, false, false, false)
			if porter.pose == "warn" and last_pose != "warn":
				moves.append(porter.facing if porter.street_move == "cart" else porter.street_move)
			last_pose = porter.pose
			for box in game.station.projectiles:
				if box not in shots:
					shots.append(box)
			if moves.size() == (4 if hp < 150 else 3):
				break
		var expected := [-1, 1, "loader", -1] if hp < 150 else [-1, "loader", 1]
		_expect(moves == expected and shots.size() == 3, "cart alternates with three parcels, turning only below half HP: %s / %s" % [moves, shots.size()])
	_test_special_damage()
	_test_exit_during_fall()
	print("Porter failures: ", failed)
	quit(1 if failed else 0)


func _encounter() -> Combat:
	var game := Combat.new()
	game.station.cleared = 11
	game.hero.pos.x = game.station.waves[11].at
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	return game


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)


func _test_special_damage() -> void:
	for team in [true, false]:
		var game := _encounter()
		var porter := game.enemies[0]
		porter.pos = Vector2(game.station.exit_x, 600)
		game.hero.pos = porter.pos + Vector2(-90 if team else 90, 0)
		porter.facing = 1 if team else -1
		game.energy = Combat.MAX_ENERGY
		_expect(game.use_special(0.5 if team else 1.0, Vector2.RIGHT, 1), "activate a full-screen attack")
		var duration := Combat.TEAM_DURATION if team else game.super_duration()
		var damage := Combat.TEAM_DAMAGE if team else Combat.ULTIMATE_DAMAGE
		game.step(duration, Vector2.ZERO, false, false, false)
		_expect(porter.hp == 300 - damage and porter.pose == "knocked_down" and game.state == "fight",
			"the porter takes guardian damage instead of the ordinary crowd clear (%d)" % damage)
		_expect(porter.facing == (-1 if team else 1), "the fallen porter faces the source of this strike")


func _test_exit_during_fall() -> void:
	var game := _encounter()
	var porter := game.enemies[0]
	for frame in 55:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	porter.hp = 1
	porter.pos = Vector2(game.station.exit_x + 90, 600)
	game.hero.pos = Vector2(game.station.exit_x, 600)
	for frame in 30:
		game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
		if game.state == "clear":
			break
	_expect(game.state == "clear" and game.checkpoint_data().stage == 1, "settle the porter before the walk out")
	_expect(is_equal_approx(game.station.porter_fall, 1.12 - FRAME), "1.12s fall starts on the impact step")
	for frame in 66:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.stage == 0, "holding right at the exit leaves time to see the porter land")
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.stage == 1, "held movement continues to the plaza after the fall")
