extends SceneTree

const Combat = preload("res://combat.gd")
var failed := 0


func _initialize() -> void:
	var game := Combat.new()
	game.stage = 19
	game._load_encounter()
	game.has_photo = true
	game.has_ticket = true
	game.cash = 500
	game.state = "clear"
	game.station.cleared = game.station.waves.size()
	game.hero.pos.x = game.station.exit_x
	game.step(1.0 / 60, Vector2.RIGHT, false, false, false)
	_expect(game.stage == 20 and game.buy(3).begins_with("已購買"), "Metropolitan Park sells defense")
	_leave(game)
	_expect(game.stage == 21 and not game.has_ship_shadow, "entry cannot award the clue")
	game.state = "lost"
	game.retry_boss()
	_expect(game.stage == 21 and not game.has_ship_shadow and game.supply_damage_scale == 0.8,
		"direct retry keeps the purchase without granting the clue")
	game.state = "lost"
	game.retry_checkpoint()
	_expect(game.stage == 20 and game.cash == 500 and game.supply_damage_scale == 1.0
		and game.has_photo and game.has_ticket and not game.has_ship_shadow, "back to park restores the pre-shop run")
	_leave(game)
	game.enemies.clear()
	game.step(1.0 / 60, Vector2.ZERO, false, false, false)
	_expect(game.state == "clear" and game.has_ship_shadow, "wind god defeat reveals ship")
	_leave(game)
	game.step(1.0 / 60, Vector2.ZERO, false, false, false)
	game.state = "lost"
	game.retry_checkpoint()
	_expect(game.stage == 22 and game.has_ticket and game.has_photo and game.has_ship_shadow,
		"all three clues survive the next street retry")
	game.reset()
	_expect(not game.has_ship_shadow, "new run forgets ship")
	print("Dadu ship failures: ", failed)
	quit(int(failed > 0))


func _leave(game: Combat) -> void:
	game.hero.pos.x = Combat.EXIT_X
	game.step(1.0 / 60, Vector2.RIGHT, false, false, false)


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failed += 1
		push_error(message)
