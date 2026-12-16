extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")

# Capture the text actually submitted by the game's draw pass, even without a GPU.
class Display extends "res://main.gd":
	var title := ""
	var boosts: Array[Vector2] = []

	func _label(value: String, pos: Vector2, size: int, color := Color.WHITE) -> void:
		if pos.y == 46:
			title = value
		if value == "強化":
			boosts.append(pos)
		super(value, pos, size, color)


var view := Display.new()
var game := view.game
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	preload("res://tests/test_game.gd").mount(root, view)
	view.set_physics_process(false)
	game.started = true
	for attack in [[9, "banknotes"], [12, "rampage"], [15, "gridlock"], [18, "hundred_fists"],
			[21, "turbulence"], [24, "tidal_wave"], [27, "collapse"]]:
		game.stage = attack[0]
		game._load_encounter()
		var battle = game.executive if game.executive != null else game.chapter_boss
		for start in [550, 650]:
			game.hero.pos.y = start
			battle._begin(attack[1], game.enemies[0], game.hero)
			var arrow := "↓" if start == 550 else "↑"
			await _check_hint(arrow)
			battle.phase = "active"
			await _check_hint(arrow)
			game.hero.pos.y = 670 if start == 550 else 530
			await _check_hint("安全區")
			battle.phase = "recover"
			await _check_hint("")
	await _market()
	await _buffs()
	print("Telegraphs: %d failures" % failures)
	quit(int(failures > 0))


func _market() -> void:
	game.stage = 3
	game._load_encounter()
	game.hero.pos.x = game.enemies[0].pos.x - 300
	game.market._begin("tornado", game.enemies[0])
	for phase in ["warn", "active"]:
		game.market.phase = phase
		# Both outside lanes are safe. Rect2 excludes the bottom edge.
		for sample in [[555, "安全區"], [556, "↑"], [600, "↓"], [643, "↓"], [644, "安全區"]]:
			game.hero.pos.y = sample[0]
			await _check_hint(sample[1])
	game.market.phase = "recover"
	await _check_hint("")


func _check_hint(expected: String) -> void:
	await _render()
	var actual := ""
	for token in ["↑", "↓", "安全區"]:
		if view.title.contains(token):
			actual += token
	if view.title.is_empty() or actual != expected:
		failures += 1
		printerr("Stage %d at y=%d expected '%s', got '%s'" % [game.stage, game.hero.pos.y, expected, view.title])


func _buffs() -> void:
	for stage in [7, 22]:
		game.stage = stage
		game._load_encounter()
		var ally: Combat.Fighter
		if stage == 7:
			ally = Combat.Fighter.new(Vector2(790, 600), 90, 1, -1, "melee")
			ally.old_city = "mannequin"
		else:
			ally = Combat.Fighter.new(Vector2(790, 600), 90, Station.SPEAKER_KIND, -1, "pulse")
		game.enemies.append(ally)
		game.enemies.append(Combat.Fighter.new(Vector2(430, 600), 90, 1, -1, "melee"))
		ally.boost_time = 0.1
		await _render()
		if view.boosts.size() != 1 or absf(view.boosts[0].x - ally.pos.x) > 100 or view.boosts[0].y > 470:
			failures += 1
			printerr("Stage %d must identify the boosted unit above its body: %s" % [stage, view.boosts])
		ally.boost_time = 0.0
		await _render()
		if not view.boosts.is_empty():
			failures += 1
			printerr("Stage %d kept an expired boost" % stage)


func _render() -> void:
	view.title = ""
	view.boosts.clear()
	view.queue_redraw()
	await process_frame
	await process_frame
