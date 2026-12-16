extends SceneTree

const Combat = preload("res://combat.gd")
const FRAME := 1.0 / 60.0

var failed := 0


func _initialize() -> void:
	if not _clues():
		_expect(false, "clue checks completed")
	if not _boarding():
		_expect(false, "boarding checks completed")
	if not _rooms():
		_expect(false, "rooms checks completed")
	if not _retries():
		_expect(false, "retries checks completed")
	print("Ghost ship: %d failed" % failed)
	quit(int(failed > 0))


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failed += 1
		push_error(message)


func _clues() -> bool:
	var game := Combat.new()
	game.stage = 1
	game.review_clue()
	_expect(not game.has_plaza_shadow, "review requires a cleared street")
	game.state = "clear"
	game.review_clue()
	_expect(game.has_plaza_shadow and not game.has_movie, "plaza shadow is separate from the film")
	game.stage = 4
	game.review_clue()
	_expect(game.has_movie, "night market film can be reviewed")
	game.stage = 27
	game.has_ticket = true
	game.has_manifest = true
	game.record_flash()
	_expect(not game.can_board() and not game.has_fourth_flash, "missing photo blocks boarding")
	game.has_photo = true
	game.record_flash()
	_expect(game.can_board() and not game.has_fourth_flash, "fourth flash waits for the port victory")
	game.state = "won"
	game.record_flash()
	_expect(game.has_fourth_flash and not game.all_clues(), "boarding evidence alone does not complete the clues")
	game.has_ship_shadow = true
	game.has_wuqi_warning = true
	_expect(game.all_clues(), "eight clues complete the set")
	game.has_plaza_shadow = false
	_expect(not game.all_clues() and game.can_board(), "missing only the plaza shadow leaves the normal ending")
	game.has_plaza_shadow = true
	game.has_movie = false
	_expect(not game.all_clues() and game.can_board(), "missing only the film leaves the normal ending")
	game.has_movie = true
	game.reset()
	_expect(not game.has_plaza_shadow and not game.has_movie and not game.has_fourth_flash, "reset clears reviews")
	return true


func _port() -> Combat:
	var game := Combat.new()
	game.started = true
	game.stage = 27
	game.state = "won"
	game.has_ticket = true
	game.has_manifest = true
	game.has_photo = true
	game.hero.hp = 1
	game.hero.max_hp = 200
	game.attack_bonus = 10
	game.cash = 800
	game.energy = 16
	game.rating.hit("jab")
	return game


func _boarding() -> bool:
	var game := _port()
	_expect(not game.board_ship(), "a port victory alone cannot skip the flash")
	game.record_flash()
	_expect(game.board_ship(), "three items and the flash allow boarding without optional clues")
	_expect(game.ghost_room == 0 and game.stage == 27 and game.state == "fight", "deck starts off the main route")
	_expect(game.enemies.size() == 1 and game.enemies[0].kind == 3 and game.chapter_boss == null, "only the deck foe is active")
	_expect(game.hero.hp == 200 and game.attack_bonus == 10 and game.energy == 16 and game.cash == 800, "boarding heals and preserves upgrades")
	_expect(game.rating.hits == 0 and not game.is_chapter_end(), "chapter nine has its own rating")
	_expect(not game.board_ship() and not game.record_flash(), "boarding cannot be repeated")
	game.reset()
	_expect(game.ghost_room == -1 and game.ghost_enemy == null and game.stage == 0, "reset leaves the ship")
	return true


func _rooms() -> bool:
	var game := _port()
	game.record_flash()
	game.board_ship()
	for room in range(6):
		if game.ghost_room != room or game.state != "fight":
			return false
		var foe := game.ghost_enemy
		if room >= 4:
			var start := game.hero.pos
			_expect(game.energy >= Combat.ENERGY_BAR and not game.can_special(), "intro blocks special attacks")
			game.step(FRAME, Vector2.RIGHT, false, false, false)
			_expect(game.hero.pos == start, "intro holds both fighters")
			for attempt in range(3):
				_lose(game)
				game.retry_boss(attempt == 2)
				_expect(game.can_special() and not game.ghost_enemy.in_intro(), "normal and assisted retries skip the intro")
			foe = game.ghost_enemy
		if room == 0:
			_expect(game.call_team(), "deck accepts a team attack")
		for frame in range(3600):
			if game.state != "fight":
				break
			var delta := game.enemies[0].pos - game.hero.pos
			var close := absf(delta.x) < 70.0
			game.step(FRAME, Vector2.ZERO if close else delta.normalized(), close, false, false)
		_expect(game.enemies.is_empty() and game.ghost_enemy == foe, "room %d retains the defeat frame" % room)
		if room < 5:
			_expect(game.state == "clear" and game.cash == 800, "room %d cannot award another port victory" % room)
			for frame in range(300):
				game.step(FRAME, Vector2.RIGHT, false, false, false)
				if game.state != "clear":
					break
	_expect(game.state == "won" and game.stage == 27 and game.is_chapter_end(), "wrath finishes the ship")
	game.step(FRAME, Vector2.RIGHT, true, false, false)
	_expect(game.cash == 1100 + game.rating.chapter_bonus(), "chapter bonus paid once")
	_expect(not game.board_ship() and not game.record_flash(), "wrath victory cannot enter the ship again")
	return true


func _lose(game: Combat) -> void:
	for frame in range(3600):
		game.step(FRAME, Vector2.ZERO, false, false, false)
		if game.state == "lost":
			return
	_expect(false, "unguarded hero loses the room")


func _retries() -> bool:
	var game := _port()
	game.record_flash()
	game.board_ship()
	game.call_team()
	game.step(Combat.TEAM_DURATION, Vector2.ZERO, false, false, false)
	for frame in range(300):
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		if game.ghost_room == 1:
			break
	for attempt in range(3):
		_lose(game)
		_expect(game.can_accept_boss_assistance() == (attempt == 2), "assistance requires three losses")
		game.retry_boss(attempt == 2)
		_expect(game.ghost_room == 1 and game.energy == 0 and game.hero.hp == 200, "C restores the current room")
	_expect(game.is_assisted(), "third loss unlocks assistance")
	_lose(game)
	game.retry_checkpoint()
	_expect(game.ghost_room == 0 and game.energy == 16 and game.cash == 800, "B restores the original deck snapshot")
	_expect(not game.is_assisted() and game.rating.hits == 0, "deck does not inherit assistance or rating")
	_lose(game)
	_expect(not game.can_accept_boss_assistance(), "deck has a separate failure count")
	game.retry_boss()
	_expect(game.ghost_room == 0 and game.energy == 16, "C now uses the deck snapshot")
	return true
