extends SceneTree

const TestGame = preload("res://tests/test_game.gd")
const Textures = preload("res://district_textures.gd")
const ART := {
	"2": "res://assets/streets/stage-%d-2.png",
	"3": "res://assets/streets/stage-%d-3.png",
	"4": "res://assets/streets/stage-%d-4.png",
	"errand": "res://assets/props/errand_%d.png",
	"body": "res://assets/characters/guardian_%d.png",
	"fall": "res://assets/characters/guardian_%d_fall.png",
}
var scene := preload("res://main.tscn").instantiate()
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("District textures require a renderer.")
		quit(1)
		return
	TestGame.mount(root, scene)
	scene.set_physics_process(false)
	_enter(29)
	await _draw_frame()
	_expect(29, ["2"], "first frame")
	await _draw_frame(5)
	_expect(29, ["2"], "opening delay")
	for count in range(2, 7):
		await _draw_frame(3 if count == 2 else 6)
		_expect(29, ART.keys().slice(0, count), "opening frame %d" % count)
	scene.game.state = "lost"
	scene.game.retry_checkpoint()
	scene._reset_presentation()
	_expect(29, ART.keys(), "retry keeps the current street")

	_enter(25)
	await _draw_frame()
	_expect(29, [], "leaving the outlet")
	_expect(25, ["2"], "port entrance")
	scene.visit_time = 0.2
	scene.camera_x = scene.game.station.world_right - 1280
	await _draw_frame()
	_expect(25, ["2", "4"], "distant panel replaces scheduled preparation")
	await _draw_frame(24)
	_expect(25, ["2", "3", "4"], "one preparation after a long frame")
	await _draw_frame(1)
	_expect(25, ["2", "3", "4"], "no catch-up on the next frame")
	scene.game.hero.pos.x = scene.game.station.waves[0].at
	await _draw_frame(6)
	_expect(25, ["2", "3", "4"], "no preparation in combat")

	# Restoring a checkpoint can change the street after the view was reset.
	scene.reset_run()
	var game = scene.game
	game.started = true
	game.stage = 7
	game._load_encounter()
	game.street_events.pickup = Vector2(420, 620)
	await _draw_frame()
	_expect(7, ["2", "errand"], "pickup on a cold street")
	game.station.cleared = game.station.waves.size() - 1
	game.hero.pos.x = game.station.waves.back().at
	game.step(1.0 / 60.0, Vector2.RIGHT, false, false, false)
	if game.enemies.is_empty() or not game.enemies[0].guardian:
		printerr("Guardian did not arrive")
		quit(1)
		return
	scene.camera_x = game.station.arena_left
	game.enemies[0].pose = "knocked_down"
	await _draw_frame()
	_expect(7, ["2", "4", "errand", "fall"], "cold knockdown and last panel")
	game.enemies[0].pose = "idle"
	await _draw_frame()
	_expect(7, ["2", "4", "errand", "body", "fall"], "guardian stands")
	scene.show_title()
	await _draw_frame()
	_expect(7, [], "back at the title")
	scene.menu.page = ""
	_enter(10)
	await _draw_frame()
	_expect(10, ["2"], "return to a new street")
	await process_frame
	# Both requests arrive in one process frame, even though their times span several intervals.
	Textures.prepare_next(10, 0.2)
	Textures.prepare_next(10, 0.7)
	_expect(10, ["2", "3"], "only one scheduled load per process frame")
	scene.queue_free()
	await process_frame
	# Let the audio thread retire streams before shutting down the renderer.
	OS.delay_msec(150)
	await process_frame
	print("District textures: %d failures" % failures)
	quit(int(failures > 0))


func _enter(stage: int) -> void:
	scene.game.stage = stage
	scene.game.started = true
	scene.game._load_encounter()
	scene._reset_presentation()


func _draw_frame(steps := 0) -> void:
	scene.paused = false
	for step in steps:
		scene._physics_process(1.0 / 60.0)
	scene.scenery.queue_redraw()
	scene.queue_redraw()
	await RenderingServer.frame_post_draw


func _expect(stage: int, expected: Array, label: String) -> void:
	var cached := []
	for key: String in ART:
		if ResourceLoader.has_cached(ART[key] % stage):
			cached.append(key)
	if cached != expected:
		printerr("Stage %d %s: expected %s, cached %s" % [stage, label, expected, cached])
		failures += 1
