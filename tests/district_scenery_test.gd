extends SceneTree

const DistrictView = preload("res://district_view.gd")
const Station = preload("res://station.gd")
const StationSidewalk = preload("res://station_sidewalk.gd")
const VIEW := Vector2i(1280, 720)

var _surface := SubViewport.new()
var _canvas := Node2D.new()
var _stage := 7
var _left := 0.0
var _time := 0.1
var _midnight_age := -1.0
var _broadcast := 0
var _sidewalk: StationSidewalk
var _failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("District scenery needs a renderer. Run without --headless.")
		quit(1)
		return
	if Station.DISTRICT_STOPS.size() != 8:
		printerr("District scenery tests require all eight stops.")
		quit(1)
		return
	preload("res://station_cels.gd").prepare()
	_surface.size = VIEW
	_surface.transparent_bg = true
	_surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_surface)
	_surface.add_child(_canvas)
	_canvas.draw.connect(_draw)
	for stop: int in Station.DISTRICT_STOPS:
		_stage = stop
		await _route(Station.new(stop))
		if stop == 7:
			await _clock()
		elif stop == 22:
			await _speakers()
		elif stop == 29:
			await _wheels()
	print("District scenery: %d routes, %d failures" % [Station.DISTRICT_STOPS.size(), _failures])
	quit(int(_failures > 0))


func _draw() -> void:
	DistrictView.draw_district(_canvas, _stage, _left, _time, _sidewalk, _midnight_age >= 0,
			_midnight_age, _broadcast)


func _image(camera: float) -> Image:
	_left = camera
	_canvas.queue_redraw()
	await RenderingServer.frame_post_draw
	return _surface.get_texture().get_image()


func _route(station: Station) -> void:
	_time = 0.1
	for edge in [-6, station.world_right - VIEW.x + 6]:
		_expect(_covered(await _image(edge)), "hit shake at x=%d" % edge)
	var views := {}
	var starts := Station.segment_starts(_stage)
	for wave: int in starts:
		var entry := Station.camera_target(station.waves[wave].at, station.world_right)
		var frame := await _image(entry)
		var key := hash(frame.get_region(Rect2i(280, 136, 740, 180)).get_data())
		_expect(not views.has(key), "different architecture after %d waves" % wave)
		views[key] = true
		if wave == 0:
			continue
		var camera := entry - 750
		var before := await _image(camera)
		var after := await _image(camera + 100)
		_expect(_covered(before), "join after %d waves" % wave)
		_expect(_shift(before, after, 70, 138, 355), "70 px skyline after %d waves" % wave)
		_expect(_shift(before, after, 100, 528, 710), "100 px lane after %d waves" % wave)
		_expect(before.get_data() == (await _image(camera)).get_data(), "reverse after %d waves" % wave)
	var empty := await _image(0)
	_sidewalk = StationSidewalk.new()
	var lane := Rect2i(510, 342, 80, 103)
	var person := (await _image(0)).get_region(lane).get_data()
	_expect(person != empty.get_region(lane).get_data(), "commuter stands on the curb")
	_sidewalk = null


func _clock() -> void:
	var doors := Rect2i(565, 310, 66, 38)
	_midnight_age = 0.1
	var closed := (await _image(9960)).get_region(doors).get_data()
	_midnight_age = 0.8
	_expect((await _image(9960)).get_region(doors).get_data() != closed, "midnight band over the entrance")
	_midnight_age = 2.4
	_expect((await _image(9960)).get_region(doors).get_data() == closed, "clock doors close")
	_midnight_age = -1.0


func _speakers() -> void:
	for shot in [[0, 200], [5970, 330], [10200, 615], [13260, 530], [15420, 970]]:
		var area := Rect2i(shot[1], 170, 152, 205)
		_broadcast = 0
		var quiet := (await _image(shot[0])).get_region(area).get_data()
		_broadcast = 2
		_expect((await _image(shot[0])).get_region(area).get_data() != quiet, "speaker at x=%d" % shot[0])
	_broadcast = 0


func _wheels() -> void:
	for shot in [[2780, 641], [15420, 586]]:
		var rim := Rect2i(shot[1] - 210, 128, 420, 104)
		_time = 0.0
		var first := (await _image(shot[0])).get_region(rim).get_data()
		_time = 0.43
		_expect((await _image(shot[0])).get_region(rim).get_data() != first, "wheel lights at x=%d" % shot[0])


func _covered(frame: Image) -> bool:
	for x in [0, 320, 622, 638, 653, 960, 1279]:
		for y in [0, 224, 449, 451, 474, 475, 520, 719]:
			if frame.get_pixel(x, y).a < 0.99:
				return false
	return true


func _shift(before: Image, after: Image, dx: int, top: int, bottom: int) -> bool:
	var matches := 0
	var total := 0
	for y in range(top, bottom, 13):
		for x in range(0, VIEW.x - dx, 19):
			var a := before.get_pixel(x + dx, y)
			var b := after.get_pixel(x, y)
			# Fog over the hospital intensifies gradually along the street.
			if absi(a.r8 - b.r8) + absi(a.g8 - b.g8) + absi(a.b8 - b.b8) <= 3:
				matches += 1
			total += 1
	return matches > total * 0.94


func _expect(valid: bool, label: String) -> void:
	if not valid:
		printerr("FAIL: %d %s" % [_stage, label])
		_failures += 1
