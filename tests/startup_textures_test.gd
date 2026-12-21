extends SceneTree

const RIVER := "res://assets/river.png"
const EGG := "res://assets/fengchia/plate.png"
const RIDERS := "res://assets/race/riders.png"
const LATER_ART := [
	"res://assets/baseball/slugger_a.png",
	"res://assets/characters/station_porter.png",
	"res://assets/characters/station_traveler.png",
	"res://assets/props/station_supply.png",
	"res://assets/characters/commuter_fall.png",
	"res://assets/streets/stage-25-2.png",
	"res://assets/harbor-street.png",
	"res://assets/district4.png",
	"res://assets/characters/port_son.png",
	"res://assets/ghost-ship/captain.png",
	EGG,
	RIDERS,
	"res://assets/bosses/market_boss.png",
	"res://assets/plaza-stage.png",
]
var scene := preload("res://main.tscn").instantiate()
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Startup textures require a renderer.")
		quit(1)
		return
	preload("res://tests/test_game.gd").mount(root, scene, true)
	scene.set_physics_process(false)
	await _draw_frame()
	_expect(RIVER, false, "title")
	for path: String in LATER_ART:
		_expect(path, false, "title")
	scene.menu.page = ""
	scene.game.started = true
	scene.game.stage = 2
	scene.game._load_encounter()
	await _draw_frame()
	_expect(RIVER, true, "river")
	scene.game.stage = 25
	scene.game._load_encounter()
	await _draw_frame()
	_expect(RIVER, false, "port")
	_expect("res://assets/harbor-street.png", true, "port")
	_expect("res://assets/shinkong-street.png", false, "port")
	scene.show_title()
	await _draw_frame()
	_expect(RIVER, false, "return to title")
	for path: String in LATER_ART:
		_expect(path, false, "return to title")
	scene.menu.page = "egg"
	scene.menu.egg.stage = "tutorial"
	await _draw_frame()
	_expect(EGG, true, "egg tutorial")
	scene.menu.page = "title"
	await _draw_frame()
	_expect(EGG, false, "leave egg tutorial")
	scene.menu.page = ""
	scene._enter_race()
	await _draw_frame()
	_expect(RIDERS, true, "race")
	scene._leave_race()
	await _draw_frame()
	_expect(RIDERS, false, "leave race")
	print("Startup textures: %d failures" % failures)
	quit(int(failures > 0))


func _draw_frame() -> void:
	scene.scenery.queue_redraw()
	scene.queue_redraw()
	await RenderingServer.frame_post_draw


func _expect(path: String, cached: bool, location: String) -> void:
	if ResourceLoader.has_cached(path) != cached:
		failures += 1
		push_error("%s at %s expected cached=%s" % [path, location, cached])
