extends SceneTree

const DistrictView = preload("res://district_view.gd")
const StationView = preload("res://station_view.gd")
const Route = preload("res://route.gd")
const Combat = preload("res://combat.gd")
const StreetEnemiesView = preload("res://street_enemies_view.gd")
const ORIGINAL_HALL_ATLAS := preload("res://assets/district1.png")
const VIEW := Vector2i(1280, 720)

var _viewport := SubViewport.new()
var _canvas := Node2D.new()
var _street := StationView.new()
var _stage := 10
var _left := 0
var _elapsed := 0.0
var _midnight_age := 0.0
var _failures := 0
var _elite: Combat.Fighter


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Scenery test needs a renderer. Run without --headless.")
		quit(1)
		return
	_viewport.size = VIEW
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_viewport.add_child(_canvas)
	_canvas.draw.connect(_draw_scenery)
	await _check_street_scale()
	await _check_music_clock()
	await _check_city_hall()
	var fingerprints := {}
	for stage in range(10, Route.STOPS.size()):
		_stage = stage
		_left = 0
		_elapsed = 0
		var first := await _image()
		var stop_name: String = Route.STOPS[stage].name
		_expect(_covered(first), "%s entrance fills the viewport" % stop_name)
		var fingerprint := hash(first.get_data())
		_expect(not fingerprints.has(fingerprint), "%s has a distinct backdrop" % stop_name)
		fingerprints[fingerprint] = true
		_elapsed = 1.17
		var later := await _image()
		_expect(hash(later.get_data()) != fingerprint, "%s has environmental motion" % stop_name)
		_elapsed = 0
		if Route.STOPS[stage].type == "fight":
			var sections: Array[int] = [fingerprint]
			var camera_end := int(Combat.Station.new(stage).world_right) - VIEW.x
			var midpoint := camera_end / 2
			for camera in [midpoint, camera_end + 4]:
				_left = camera
				var section := await _image()
				_expect(_covered(section), "%s covers camera x=%d including hit shake" % [stop_name, camera])
				var signature := hash(section.get_data())
				_expect(not sections.has(signature), "%s changes landmarks as camera advances" % stop_name)
				sections.append(signature)
				_left += 32
				if camera == midpoint:
					var shifted := await _image()
					_expect(_shared_pixels(section, shifted), "%s landmarks stay anchored to the street" % stop_name)
			_left = 0
			var returned := await _image()
			_expect(hash(returned.get_data()) == fingerprint, "%s shows the same entrance when walking back" % stop_name)
		else:
			_left = 76
			_expect(_covered(await _image()), "%s covers the fixed arena with hit shake" % stop_name)
	await _check_elite_entry()
	print("Scenery: original city hall, 20 other stops, 8 continuous streets with backtracking and elite entry, %d failures" % _failures)
	quit(int(_failures > 0))


func _check_street_scale() -> void:
	_stage = 0
	_elapsed = 8.0
	var station := await _image()
	_elapsed += 0.2
	_expect(_moving_height(station, await _image(), 300, 800) >= 110, "station taxi fills the traffic lane")
	for stage in [10, 19]:
		_stage = stage
		_elapsed = 0.0
		var first := await _image()
		_elapsed = 0.2
		var next := await _image()
		# The far sidewalk is behind the traffic lane. Sample each subject in isolation.
		_expect(_moving_height(first, next, 350, 430) >= 72, "sidewalk walkers read as adults")
		if stage == 10:
			_expect(_moving_height(first, next, 440, 810) >= 110, "taxi roof clears the walkers' shoulders")
		else:
			_expect(_moving_height(first, next, 70, 250) >= 90, "scooter rider fills the near lane")


func _moving_height(first: Image, next: Image, left: int, right: int) -> int:
	var rows := 0
	for y in range(365, 520):
		for x in range(left, right):
			if first.get_pixel(x, y) != next.get_pixel(x, y):
				rows += 1
				break
	return rows


func _check_music_clock() -> void:
	_stage = 7
	_left = 1100
	_elapsed = 0.1
	var clock := Rect2i(590, 310, 68, 38)
	var doors := (await _image()).get_region(clock)
	_midnight_age = 0.8
	_expect(doors.get_data() != (await _image()).get_region(clock).get_data(), "midnight doors open to reveal the band")
	_midnight_age = 2.4
	_expect(doors.get_data() == (await _image()).get_region(clock).get_data(), "band returns inside after the chime")


func _check_city_hall() -> void:
	_stage = 9
	_elapsed = 1.17
	for camera in [-4, 0, 76]:
		_left = camera
		var hall := await _image()
		_canvas.draw.disconnect(_draw_scenery)
		_canvas.draw.connect(_draw_original_hall)
		var original := await _image()
		_canvas.draw.disconnect(_draw_original_hall)
		_canvas.draw.connect(_draw_scenery)
		_expect(_covered(hall), "city hall fills the arena at camera x=%d" % camera)
		_expect(hall.get_data() == original.get_data(), "city hall matches its original framing at camera x=%d" % camera)


func _draw_original_hall() -> void:
	var quadrant := ORIGINAL_HALL_ATLAS.get_size() / 2
	var source := Rect2(Vector2(quadrant.x, 0), quadrant).grow(-3)
	_canvas.draw_texture_rect_region(ORIGINAL_HALL_ATLAS, Rect2(-6 - _left, -32, 1364, 768), source)


func _check_elite_entry() -> void:
	_elite = Combat.Fighter.new(Vector2(640, 600), 120, Combat.Station.PATROL_KIND, -1, "patrol")
	_elite.elite = true
	var idle := hash((await _image()).get_data())
	_elite.pose = "entry"
	_elite._pose_time = 0.55
	var early := hash((await _image()).get_data())
	_elite._pose_time = 0.15
	var late := hash((await _image()).get_data())
	_expect(early != idle and late != idle and early != late, "elite entry animates visibly beyond the idle tint")


func _draw_scenery() -> void:
	if _elite != null:
		StreetEnemiesView.draw_enemy(_canvas, _elite.pos, _elite, 0.0)
		return
	if _stage == 7:
		DistrictView.draw(_canvas, _stage, _left, _elapsed, true, _midnight_age)
	elif Route.STOPS[_stage].type == "fight":
		_street.street(_canvas, _left, _elapsed, _stage)
	else:
		DistrictView.draw(_canvas, _stage, _left, _elapsed)


func _image() -> Image:
	_canvas.queue_redraw()
	await RenderingServer.frame_post_draw
	return _viewport.get_texture().get_image()


func _covered(image: Image) -> bool:
	for y in [0, 300, 520, 719]:
		for x in [0, 320, 640, 960, 1279]:
			if image.get_pixel(x, y).a < 0.99:
				return false
	return true


func _shared_pixels(before: Image, after: Image) -> bool:
	var matches := 0
	for y in range(40, 700, 40):
		for x in range(0, 1248, 40):
			if before.get_pixel(x + 32, y).is_equal_approx(after.get_pixel(x, y)):
				matches += 1
	return matches >= 460


func _expect(result: bool, description: String) -> void:
	if not result:
		_failures += 1
		printerr("FAIL: ", description)
