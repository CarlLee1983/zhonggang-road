extends SceneTree

const DistrictView = preload("res://district_view.gd")
const StationView = preload("res://station_view.gd")
const Route = preload("res://route.gd")
const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const StreetEnemiesView = preload("res://street_enemies_view.gd")
const ORIGINAL_HALL_ATLAS := preload("res://assets/district1.png")
const VIEW := Vector2i(1280, 720)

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
	_canvas.draw.disconnect(_draw_scenery)
	_canvas.draw.connect(_draw_warnings)
	_elapsed = 0.0
	var warnings := await _image()
	_elapsed = 0.2
	var later := await _image()
	_expect(warnings.get_data() == later.get_data(), "street warning bands stay fixed through wind-up")
	# Front edge, lane half-width and facing. The skater has only 60 px to roll.
	for sample in [[250, 180, 23, 1], [400, 135, 54, -1], [550, 92, 25, 1]]:
		var y: int = sample[0]
		var reach: int = sample[1]
		var lane: int = sample[2]
		var facing: int = sample[3]
		var origin := 930 if facing == 1 else 929
		var front := origin + facing * (reach - 1)
		var bounds := Rect2i(mini(origin, front), y - lane, reach, lane * 2)
		_expect(_readable_lane(warnings, bounds) and warnings.get_pixel(front + facing, y).a == 0.0,
			"human warning at %d matches the strike lane and stops at its reach" % y)
	_expect(warnings.get_region(Rect2i(814, 66, 152, 68)).get_used_rect().size == Vector2i.ZERO,
		"the two pearl sprays leave the entire close-range gap clear")
	for direction in [-1, 1]:
		var left := 966 if direction == 1 else 638
		_expect(warnings.get_pixel(890 + direction * 260, 100).a == 0.0,
			"pearl warning ends at the spray reach")
		_expect(_readable_lane(warnings, Rect2i(left, 66, 176, 68)),
			"pearl spray shows a continuous lane in direction %d" % direction)
	var cart_travel := Station.CART_CHARGE_SPEED * Station.CART_CHARGE_TIME
	var dash_travel := Station.DASH_SPEED * Station.DASH_TIME
	for sample in [
		[200, Station.MELEE_LANE, -20.0, Station.MELEE_REACH],
		[350, Station.CART_LANE, -Station.CART_HALF_WIDTH, cart_travel + Station.CART_HALF_WIDTH],
		[470, Station.CART_LANE, -Station.CART_HALF_WIDTH, dash_travel + Station.CART_HALF_WIDTH],
		[600, Station.BOX_LANE, Station.BOX_OFFSET - Station.BOX_HALF_WIDTH,
			Station.BOX_OFFSET + Station.BOX_RANGE + Station.BOX_HALF_WIDTH],
	]:
		var y: int = sample[0]
		var lane := int(sample[1])
		var left := roundi(sample[2])
		var width := roundi(sample[3]) - left
		_expect(_readable_lane(warnings, Rect2i(340 + left, y - lane, width, lane * 2)),
			"street warning at %d has readable edges and a translucent interior" % y)
	print("Scenery: original city hall, 20 other stops, 8 continuous streets with backtracking and elite entry, %d failures" % _failures)
	quit(int(_failures > 0))


func _readable_lane(image: Image, bounds: Rect2i) -> bool:
	var center_y := bounds.get_center().y
	var samples := 0
	var opaque := 0
	for x in range(bounds.position.x + 4, bounds.end.x - 4):
		if image.get_pixel(x, center_y).a < 0.08:
			return false
		var upper := 0.0
		var lower := 0.0
		for offset in range(4):
			upper = maxf(upper, image.get_pixel(x, bounds.position.y + offset).a)
			lower = maxf(lower, image.get_pixel(x, bounds.end.y - 1 - offset).a)
		if minf(upper, lower) < 0.15:
			return false
		for y in range(bounds.position.y + 4, bounds.end.y - 4, 3):
			opaque += int(image.get_pixel(x, y).a > 0.80)
			samples += 1
	return opaque < samples * 0.25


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
	_street.warning(_canvas, Vector2(930, 250), 0, 1, 1, "mummy", Combat.street_attack("mummy"))
	_street.warning(_canvas, Vector2(930, 400), 0, -1, 2, "shopper", Combat.street_attack("shopper"))
	_street.warning(_canvas, Vector2(930, 550), 0, 1, 1, "skater", Combat.street_attack("skater"), 990.0)
	for direction in [-1, 1]:
		var pearl := Combat.Fighter.new(Vector2(890, 100), 100, Combat.Station.PEARL_KIND, direction, "pearl")
		pearl.pose = "warn"
		pearl.street_move = "pearl"
		StreetEnemiesView.draw_floor(_canvas, pearl, 0.0, null, _elapsed)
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
