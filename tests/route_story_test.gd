extends SceneTree

const Combat = preload("res://combat.gd")
const Route = preload("res://route.gd")
const THOUGHT_CLUES := {
	"has_plaza_shadow": [1, 2],
	"has_movie": [4, 5],
	"has_photo": [Route.BRIDGE_STAGE, 18],
}
const BOSS_CLUES := {Route.DADU_PEAK: "has_ship_shadow", Route.WUQI: "has_wuqi_warning"}

var failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main := preload("res://main.tscn").instantiate()
	preload("res://tests/test_game.gd").mount(root, main)
	if not _check_story(main):
		failed += 1
	main.free()
	print("Route story failures: ", failed)
	quit(1 if failed else 0)


func _check_story(main: Node) -> bool:
	var game: Combat = main.game
	var thoughts := {}
	for stage in Route.ORDER:
		game.stage = stage
		var stop: Dictionary = Route.STOPS[stage]
		var thought: String = main._route_thought()
		_expect(thought == stop.thought and _fits(thought, 36) and not thoughts.has(thought),
			"distinct default thought at %d" % stage)
		_expect(_fits(main._stop_line(), 22), "opening fits at %d" % stage)
		thoughts[thought] = true
		for clue in THOUGHT_CLUES:
			game.set(clue, true)
			var expected := thought
			if stage in THOUGHT_CLUES[clue]:
				expected = stop.clue_thought
				_expect(expected != thought and _fits(expected, 36), "clue thought at %d" % stage)
			_expect(main._route_thought() == expected, "%s at %d" % [clue, stage])
			game.set(clue, false)
			_expect(main._route_thought() == thought, "reset %s at %d" % [clue, stage])

		game.state = "fight"
		_expect(main._cleared_boss_line() == "", "no victory hint during battle at %d" % stage)
		if stage == Route.FINAL_STAGE:
			_expect(main._stop_line() != stop.line, "port opening hides the ending")
		game.state = "clear"
		if stage in [0, 7, 10, 16, 19, 22]:
			game._load_encounter()
			game.state = "clear"
			game.station.cleared = game.station.waves.size()
			_expect(main._old_city_notice() == stop.clear_line and _fits(stop.clear_line, 22),
				"the cleared street points to the next stop at %d" % stage)
		if stop.type != "boss" or stage == Route.FINAL_STAGE:
			_expect(main._cleared_boss_line() == "", "no boss hint at %d" % stage)
			continue
		if stage in BOSS_CLUES:
			_expect(main._cleared_boss_line() == "", "missing clue at %d" % stage)
			for other in BOSS_CLUES:
				if other != stage:
					game.set(BOSS_CLUES[other], true)
					_expect(main._cleared_boss_line() == "", "wrong clue at %d" % stage)
					game.set(BOSS_CLUES[other], false)
			game.set(BOSS_CLUES[stage], true)
		var line: String = main._cleared_boss_line()
		_expect(line == stop.clear_line and _fits(line, 22), "boss victory hint at %d" % stage)
		game.ghost_room = 0
		_expect(main._cleared_boss_line() == "", "ghost room hides boss hint at %d" % stage)
		game.ghost_room = -1
		if stage in BOSS_CLUES:
			game.set(BOSS_CLUES[stage], false)
	return true


func _fits(line: String, limit: int) -> bool:
	return not line.strip_edges().is_empty() and line.length() <= limit and "\n" not in line


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL: ", label)
