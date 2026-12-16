extends SceneTree

const Combat = preload("res://combat.gd")
const Route = preload("res://route.gd")
var failed := 0


func _initialize() -> void:
	var game := Combat.new()
	game.stage = 22
	game._load_encounter()
	game.has_ship_shadow = true
	game.cash = 500
	game.state = "clear"
	game.station.cleared = game.station.waves.size()
	game.hero.pos.x = game.station.exit_x
	game.step(1.0 / 60, Vector2.RIGHT, false, false, false)
	_expect(game.stage == 23 and game.buy(3).begins_with("已購買"), "Shalu sells defense")
	_leave(game)
	_expect(game.stage == 24 and Route.STOPS[24].boss == "梧棲海產阿姨", "meet the seafood vendor")
	_expect(not game.has_wuqi_warning, "no warning on entry")
	game.state = "lost"
	game.retry_boss()
	_expect(game.stage == 24 and not game.has_wuqi_warning and game.supply_damage_scale == 0.8,
		"retry keeps purchase without awarding warning")
	game.state = "lost"
	game.retry_checkpoint()
	_expect(game.stage == 23 and game.cash == 500 and game.supply_damage_scale == 1.0
		and game.has_ship_shadow and not game.has_wuqi_warning, "back to Shalu restores pre-shop progress")
	_leave(game)
	game.enemies.clear()
	game.step(1.0 / 60, Vector2.ZERO, false, false, false)
	_expect(game.state == "clear" and game.has_wuqi_warning, "victory earns warning")
	_leave(game)
	game.step(1.0 / 60, Vector2.ZERO, false, false, false)
	game.state = "lost"
	game.retry_checkpoint()
	_expect(game.stage == 29 and game.has_ship_shadow and game.has_wuqi_warning, "retry retains both clues")
	game.reset()
	_expect(not game.has_wuqi_warning, "new run forgets warning")
	print("Wuqi warning failures: ", failed)
	quit(int(failed > 0))


func _leave(game: Combat) -> void:
	game.hero.pos.x = Combat.EXIT_X
	game.step(1.0 / 60, Vector2.RIGHT, false, false, false)


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failed += 1
		push_error(message)
