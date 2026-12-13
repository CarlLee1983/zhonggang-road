extends SceneTree

# Exercise the same 1280x720 drawing surface used by main.
const Race = preload("res://race.gd")
const RaceView = preload("res://race_view.gd")
const ROAD := Rect2i(210, 300, 860, 310)
const SCENERY := Rect2i(0, 150, 410, 220)
const MARKET_SIDES := [Rect2i(0, 245, 310, 155), Rect2i(970, 245, 310, 155)]
const FONT = preload("res://assets/fonts/noto-sans-tc-800-subset.ttf")

var viewport: SubViewport
var canvas: Node2D
var race := Race.new()
var view := RaceView.new()
var race_paused := false
var album := false
var failures := 0

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Race visual test needs a renderer.")
		quit(1)
		return
	viewport = SubViewport.new()
	canvas = Node2D.new()
	viewport.size = Vector2i(1280, 720)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.add_child(canvas)
	canvas.draw.connect(_draw)
	view.attach(canvas)
	var grid := await _capture("grid")
	race.start()
	var count := await _capture("count")
	_expect(_different(grid, count), "countdown replaces the start prompt")
	for frame in 150:
		race.step(1.0 / 60.0, 0.0, true, false, false, false)
	race.life = 0.0
	race.p.v = Race.V
	var scenery := {}
	for distance in [40, 259, 523, 1164, 1590, 2030]:
		race.p.s = float(distance)
		var image := await _capture("road_%d" % distance)
		scenery[hash(image.get_region(SCENERY).get_data())] = true
	_expect(scenery.size() == 6, "the six road views have distinct scenery")
	race.p.s = 155.0
	var upright := await _capture("upright")
	race.p.lean = 0.85
	race.p.drift = 1.0
	race.p.charge = 1.2
	var leaning := await _capture("drift")
	_expect(_different(upright, leaning, ROAD), "rider leans on the road")
	race_paused = true
	var pause := await _capture("pause")
	_expect(_different(leaning, pause, ROAD), "pause feedback is visible")
	race_paused = false
	race.p.lean = 0.0
	race.p.drift = 0.0
	race.p.charge = 0.0
	for hazard: Array in Race.HAZARDS:
		race.p.s = hazard[0] - 13.0
		var approach := await _capture("%s_%d" % [hazard[2], hazard[0]])
		_expect(_warning_visible(approach, hazard[1]), "red warning stripes for %s at %d m" % [hazard[2], hazard[0]])
	for lap in [1, 2]:
		race.lap = lap
		race.p.s = 1698.0 + (lap - 1) * Race.L
		var market := await _capture("night_market_lap_%d" % lap)
		_expect(_market_detail_visible(market), "lap %d shows detailed night market storefronts at 1698 m" % lap)
	race.p.s = 2.0 * Race.L
	race.lap = 2
	race.position = 2
	race.clock = 107.2
	race.bots[0].s = 2.0 * Race.L + 0.03
	race.finish_gap = 0.42
	race.mode = "finish"
	var loss := await _capture("loss")
	race.finish_gap = 0.000789
	var close_loss := await _capture("close_loss")
	race.finish_gap = 0.0
	var rounded := await _capture("rounded")
	_expect(_different(close_loss, rounded, Rect2i(305, 233, 670, 50)), "a narrow loss must not display a zero gap")
	race.bots[0].s = 2.0 * Race.L - 1.4
	race.position = 1
	var win := await _capture("win")
	_expect(_different(loss, win, ROAD), "the result panel distinguishes winning from losing")
	album = true
	var photo := await _capture("album")
	_expect(_different(photo, win, ROAD), "the souvenir photo replaces the result panel")
	viewport.queue_free()
	await process_frame
	print("Race visuals: %d failures" % failures)
	quit(int(failures > 0))


func _draw() -> void:
	view.draw(canvas, FONT, race, race_paused, album, false)


func _capture(label: String) -> Image:
	canvas.queue_redraw()
	await RenderingServer.frame_post_draw
	# Let the race view’s nested viewport reach the outer capture.
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	var folder := OS.get_environment("RACE_CAPTURES")
	if not folder.is_empty():
		_expect(image.save_png(folder.path_join(label + ".png")) == OK, "write " + label)
	return image


func _market_detail_visible(image: Image) -> bool:
	if image.is_empty():
		return false
	# Sample both roadsides below the HUD. Coarse RGB bins ignore tiny
	# antialiasing changes while still measuring the stalls and facades.
	for bounds: Rect2i in MARKET_SIDES:
		var colors := {}
		for y in range(bounds.position.y, bounds.end.y, 3):
			for x in range(bounds.position.x, bounds.end.x, 3):
				var sample := image.get_pixel(x, y)
				if sample.a > 0.99:
					colors[Vector3i(sample.r8 >> 3, sample.g8 >> 3, sample.b8 >> 3)] = true
		if colors.size() < 100:
			return false
	return true


func _warning_visible(image: Image, lane: float) -> bool:
	# At 13 m the nearest stripe extends into the foreground. Look for
	# its orange-red ends on the obstructed side, away from the HUD.
	var first := 205 if lane < -0.24 else 750 if lane > 0.24 else 420
	var matches := 0
	for y in range(475, 616, 4):
		for x in range(first, first + 325, 4):
			var sample := image.get_pixel(x, y)
			if sample.r > 0.86 and sample.g < 0.47 and sample.b < 0.39:
				matches += 1
	return matches > 20


func _different(first: Image, second: Image, bounds := Rect2i(0, 0, 1280, 720)) -> bool:
	return first.get_region(bounds).get_data() != second.get_region(bounds).get_data()


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + label)
