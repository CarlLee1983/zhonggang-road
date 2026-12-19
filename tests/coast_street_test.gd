extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	for roll in [0, 15]:
		var waves := Station.new(22, roll).waves
		_expect(waves.size() == 15 and waves[0].foes[0][2] == Station.BROADCAST_KIND
			and waves[5].foes[0][2] == Station.BROADCAST_KIND, "午夜廣播 keeps fifteen waves and early broadcasts")
		_expect(waves[12].landmark == "蓋夏圖書館" and waves[12].foes[0][2] == Station.GUARDIAN_KIND
			and waves[12].foes[0][4], "library elite leads wave 13")
		_expect(waves[12].foes[0][1] == 219 and waves[0].foes[0][1] == 108,
			"the elite guardian has extra health while the opening broadcast stays unchanged")
		_expect(waves.back().foes.size() == 3 and waves.back().foes[0][3] == "chief"
			and waves.back().foes[0][1] == 340 and waves.back().foes[0][6], "社團總召 and two allies guard the exit")
	_test_noise()
	_test_book(false)
	_test_book(true)
	_test_interrupt(false)
	_test_interrupt(true)
	print("Coast street failures: ", failures)
	quit(1 if failures else 0)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _library() -> Combat:
	var game := Combat.new()
	game.stage = 22
	game.station = Station.new(22)
	game.station.cleared = 12
	var wave: Dictionary = game.station.waves[game.station.cleared]
	wave.foes.resize(1)
	game.hero.pos.x = wave.at
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	return game


func _test_noise() -> void:
	var game := _library()
	game.step(FRAME, Vector2.ZERO, true, false, false)
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(game.station.noise == 1, "a whiff adds noise once, ignored input adds none")
	game.state = "lost"
	game.retry_checkpoint()
	_expect(game.station.noise == 0, "retry clears noise")


func _warning() -> Combat:
	var game := _library()
	for frame in 100:
		game.step(FRAME, Vector2.ZERO, game.attack_count < 3, false, false)
		if game.enemies[0].pose == "warn":
			break
	var guardian := game.enemies[0]
	_expect(guardian.pose == "warn" and guardian.street_move == "hush"
		and game.hero.hp == game.hero.max_hp, "three attacks trigger 噓 before any damage")
	return game


func _test_book(evade: bool) -> void:
	var game := _warning()
	var book_seen := false
	for frame in 110:
		game.step(FRAME, Vector2.DOWN if evade else Vector2.ZERO, false, false, false)
		if not game.station.projectiles.is_empty():
			if not book_seen:
				_expect(frame >= 46 and game.station.projectiles[0].get("book", false),
					"book follows the full tell")
			book_seen = true
	_expect(book_seen and game.station.projectiles.is_empty() and game.station.noise == 0,
		"book resolves once and consumes noise")
	_expect(game.hero.hp == game.hero.max_hp - (0 if evade else 10),
		"book stays on its original lane")


func _test_interrupt(lethal: bool) -> void:
	var game := _warning()
	var guardian := game.enemies[0]
	for frame in 55:
		game.step(FRAME, Vector2.ZERO, false, false, false)
		if not lethal and frame == 28:
			break
		if not game.station.projectiles.is_empty():
			break
	if lethal:
		_expect(not game.station.projectiles.is_empty(), "a book is in flight before the knockout")
		guardian.hp = 1
		game.enemies.append(Combat.Fighter.new(guardian.pos + Vector2(180, 0), 50, 1, -1))
	game.hero.pos = guardian.pos - Vector2(90, 0)
	game.step(FRAME, Vector2.ZERO, true, false, false)
	if lethal:
		_expect(guardian.hp == 0 and game.station.noise == 0 and game.station.projectiles.is_empty(),
			"defeating the guardian removes its book and noise even with surviving allies")
	else:
		_expect(guardian.pose == "hurt", "a punch interrupts 噓")
		for frame in 125:
			game.step(FRAME, Vector2.ZERO, false, false, false)
			if guardian.pose == "punch":
				break
		_expect(guardian.pose == "punch" and guardian.street_move == "melee"
			and game.hero.hp == game.hero.max_hp - 11, "normal melee resumes without a stray book")
