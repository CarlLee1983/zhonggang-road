extends SceneTree

const DistrictView = preload("res://district_view.gd")
const StationView = preload("res://station_view.gd")
const Route = preload("res://route.gd")
const Combat = preload("res://combat.gd")
const StreetEnemiesView = preload("res://street_enemies_view.gd")
const ORIGINAL_HALL_ATLAS := preload("res://assets/district1.png")
const VIEW := Vector2i(1280, 720)
const CAMERA_END := 2180

var _viewport := SubViewport.new()
var _canvas := Node2D.new()
var _street := StationView.new()
var _stage := 10
var _left := 0
var _elapsed := 0.0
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
	await _check_city_hall()
	var fingerprints := {}
	for stage in range(10, 28):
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
			for camera in [1090, CAMERA_END + 4]:
				_left = camera
				var section := await _image()
				_expect(_covered(section), "%s covers camera x=%d including hit shake" % [stop_name, camera])
				var signature := hash(section.get_data())
				_expect(not sections.has(signature), "%s changes landmarks as camera advances" % stop_name)
				sections.append(signature)
				_left += 32
				if camera == 1090:
					var shifted := await _image()
					_expect(_shared_pixels(section, shifted), "%s landmarks stay anchored to the street" % stop_name)
			_left = 0
			var returned := await _image()
			_expect(hash(returned.get_data()) == fingerprint, "%s shows the same entrance when walking back" % stop_name)
		else:
			_left = 76
			_expect(_covered(await _image()), "%s covers the fixed arena with hit shake" % stop_name)
	await _check_elite_entry()
	_canvas.draw.disconnect(_draw_scenery)
	_canvas.draw.connect(_draw_warnings)
	_elapsed = 0.0
	var warnings := await _image()
	_elapsed = 0.2
	var later := await _image()
	_expect(warnings.get_data() == later.get_data(), "street warning bands stay fixed through wind-up")
	for y in [200, 350, 470, 600]:
		var interior := warnings.get_region(Rect2i(372, y - 13, 60, 26))
		var quiet := true
		for x in 60:
			for row in 26:
				var opacity := interior.get_pixel(x, row).a
				if opacity < 0.2 or opacity > 0.6:
					quiet = false
		_expect(quiet, "warning lane at %d has a clear interior without arrows" % y)
	for row in [Vector2i(350, int(Combat.Station.CART_LANE)), Vector2i(470, int(Combat.Station.CART_LANE)),
			Vector2i(600, int(Combat.Station.BOX_LANE))]:
		for y in [row.x - row.y + 1, row.x + row.y - 2]:
			var continuous := true
			for x in range(372, 432):
				continuous = continuous and warnings.get_pixel(x, y).a > 0.82
			_expect(continuous, "street warning edge is continuous at %d" % y)
	print("Scenery: original city hall, 18 other stops, 6 continuous streets with backtracking and elite entry, %d failures" % _failures)
	quit(int(_failures > 0))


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


func _draw_warnings() -> void:
	_street.warning(_canvas, Vector2(340, 200), 0, 1, 1, "melee", {})
	_street.warning(_canvas, Vector2(340, 350), 0, 1, Combat.Station.CART_KIND, "dash", {})
	_street.warning(_canvas, Vector2(340, 470), 0, 1, 1, "dash", {})
	_street.warning(_canvas, Vector2(340, 600), 0, 1, Combat.Station.LOADER_KIND, "loader", {})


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
		StreetEnemiesView.draw_floor(_canvas, _elite, 0.0, null, 0.0)
		StreetEnemiesView.draw_enemy(_canvas, _elite.pos, _elite, 0.0)
		return
	if Route.STOPS[_stage].type == "fight":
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
