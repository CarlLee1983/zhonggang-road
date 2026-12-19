extends SceneTree

const DistrictView = preload("res://district_view.gd")
const Station = preload("res://station.gd")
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
var _midnight_age := -1.0
var _failures := 0
var _elite: Combat.Fighter


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Scenery test needs a renderer. Run without --headless.")
		quit(1)
		return
	await _check_walker()
	_viewport.size = VIEW
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_viewport.add_child(_canvas)
	_canvas.draw.connect(_draw_scenery)
	await _check_sidewalks()
	await _check_station_route()
	await _check_segmented_route(1)
	await _check_segmented_route(4)
	await _check_segmented_route(28)
	for stage in [28]:
		_stage = stage
		for camera in [0, 2350, 5050, 7450, 9820, 11524]:
			_left = camera
			var frame := await _image()
			_expect(_covered(frame), "street %d covers x=%d" % [stage, camera])
			_left += 32
			var shift := roundi(0.7 * _left) - roundi(0.7 * camera)
			_expect(_shared_pixels(frame, await _image(), shift), "street %d scrolls at x=%d" % [stage, camera])
			_left = camera
			_expect(frame.get_data() == (await _image()).get_data(), "street %d backtracks at x=%d" % [stage, camera])
	_left = 0
	await _check_street_scale()
	await _check_music_clock()
	await _check_city_hall()
	var fingerprints := {}
	for stage in range(7, Route.STOPS.size()):
		if stage < 10 and not Station.is_district(stage):
			continue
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
		if Station.is_district(stage):
			_left = 100
			var advanced := await _image()
			_expect(_near_branches(first, advanced), "%s canopy moves at 125%%" % stop_name)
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
					var shift := roundi(0.7 * _left) - roundi(0.7 * camera)
					if Station.is_district(stage):
						_expect(_shared_pixels(section, shifted, shift, 130, 360, stage == 16),
								"%s skyline moves at 70%%" % stop_name)
						_expect(_shared_pixels(section, shifted, 32, 520, 700),
								"%s asphalt moves with the fighters" % stop_name)
					else:
						_expect(_shared_pixels(section, shifted, shift if stage == 28 else 32),
								"%s landmarks stay anchored to the street" % stop_name)
			_left = 0
			var returned := await _image()
			_expect(hash(returned.get_data()) == fingerprint, "%s shows the same entrance when walking back" % stop_name)
		else:
			_left = 76
			_expect(_covered(await _image()), "%s covers the fixed arena with hit shake" % stop_name)
	await _check_elite_entry()
	print("Scenery: original city hall, %d other stops, backtracking and elite entry, %d failures" %
			[fingerprints.size(), _failures])
	quit(int(_failures > 0))


func _check_walker() -> void:
	const STARTLED := [[0, -92, "583e45"], [2, -54, "d2922a"],
			[10, -30, "2f3562"], [-3, -4, "e4d7c4"]]
	const PHONE := [[2, -92, "5e3e49"], [0, -70, "e2a82a"],
			[-5, -14, "424974"], [-4, -4, "e7d2b9"]]
	var scene := preload("res://main.tscn").instantiate()
	preload("res://tests/test_game.gd").mount(root, scene)
	scene.set_physics_process(false)
	scene.game.started = true
	var entrance := await _street_frame(scene)
	_expect(_walker_x(entrance, [[2, -97, "492f3c"], [-3, -70, "fdc756"], [7, -13, "444874"],
			[15, -4, "e6d4be"]], 1) in [549, 550], "100 px commuter walks outside the station")
	var start := Rect2i(510, 330, 80, 101)
	scene.paused = true
	_advance(scene, 60)
	scene.paused = false
	scene.shopping = true
	_advance(scene, 60)
	scene.shopping = false
	_expect(entrance.get_region(start).get_data() ==
			(await _street_frame(scene)).get_region(start).get_data(),
			"pause and shop freeze the commuter")
	_advance(scene, 85)
	var phone := _walker_x(await _street_frame(scene), PHONE, 1)
	_expect(abs(phone - 626) <= 2, "commuter stops after walking to check her phone")
	scene.game.hero.pos.x = 760
	_advance(scene, 13)
	var startled := _walker_x(await _street_frame(scene), STARTLED, -1)
	_expect(scene.game.station.active and abs(startled + 0.7 * scene.camera_x - phone) < 3,
			"first encounter startles the commuter in place as the camera tracks the player")
	scene.game.hero.invuln = 10
	_advance(scene, 37)
	var fleeing := _walker_x(await _street_frame(scene), [[5, -92, "482d3a"], [-13, -55, "f8c49e"],
			[-12, -30, "373a66"], [26, -14, "e4d1b5"]], -1)
	_expect(fleeing > 320 and fleeing < 370, "commuter sprints to the nearer edge")
	_advance(scene, 124)
	var sidewalk := Rect2i(0, 330, 460, 23) # Above the taxi roof.
	var empty := (await _street_frame(scene)).get_region(sidewalk)
	_advance(scene, 30)
	_expect(scene.game.station.active and empty.get_data() == (await _street_frame(scene)).get_region(sidewalk).get_data(),
			"sidewalk stays empty during the fight")
	var edge := Rect2i(1190, 330, 90, 100)
	var before_clear := (await _street_frame(scene)).get_region(edge)
	scene.game.enemies.clear()
	_advance(scene, 15)
	_expect(not scene.game.station.active and before_clear.get_data() == (await _street_frame(scene)).get_region(edge).get_data(),
			"commuter waits offscreen immediately after the fight")
	_advance(scene, 90)
	var returned := _walker_x(await _street_frame(scene), PHONE, -1)
	_expect(not scene.game.station.active and returned > 1230,
			"commuter comes back from the right after the wave clears")
	scene.game.hero.pos.x = 300
	_advance(scene, 100)
	var reverse := _walker_x(await _street_frame(scene), PHONE, 1)
	_expect(reverse > 130 and reverse < 200, "walking back brings a commuter in from the newly revealed edge")
	scene.game.hero.pos.x = 1660
	scene.camera_x = 1170
	_advance(scene, 85)
	scene.game.hero.pos.x = 1700
	_advance(scene, 13)
	_expect(scene.game.station.active and _walker_x(await _street_frame(scene), STARTLED, 1) > 1160,
			"second encounter sends the commuter toward the right edge")
	scene.game.state = "lost"
	Input.action_press("checkpoint")
	await physics_frame
	_advance(scene, 1)
	Input.action_release("checkpoint")
	_expect(scene.game.state == "fight" and entrance.get_region(start).get_data() ==
			(await _street_frame(scene)).get_region(start).get_data(), "retry restores the walking commuter")
	scene.queue_free()


func _advance(scene: Node, ticks: int) -> void:
	for tick in ticks:
		scene._physics_process(1.0 / 60)


func _street_frame(scene: Node) -> Image:
	scene.transform = Transform2D.IDENTITY
	# Losing window focus during the draw can pause the manually stepped clock.
	# Redraw that same tick before comparing pixels or advancing the walker.
	for attempt in 2:
		if scene.paused:
			scene.paused = false
			scene.sound.set_paused(false)
		scene.scenery.queue_redraw()
		scene.queue_redraw()
		await RenderingServer.frame_post_draw
		if not scene.paused:
			break
	_expect(not scene.paused, "could not render the unpaused station")
	return root.get_texture().get_image()


# Opaque samples from approved 1x cels relative to the feet on the sidewalk.
func _walker_x(image: Image, samples: Array, direction: int, feet := 431) -> int:
	for x in range(30, VIEW.x - 30):
		var matches := true
		for sample in samples:
			var dx: int = sample[0] if direction > 0 else -1 - sample[0]
			var pixel := image.get_pixel(x + dx, feet + sample[1])
			var expected := Color(sample[2])
			if abs(pixel.r8 - expected.r8) + abs(pixel.g8 - expected.g8) + abs(pixel.b8 - expected.b8) > 22:
				matches = false
				break
		if matches:
			return x
	return -1


func _check_sidewalks() -> void:
	var game := Combat.new()
	for stop in [0, 1, 4, 28] + Station.DISTRICT_STOPS:
		_stage = stop
		_street.reset()
		game.stage = stop
		game._load_encounter()
		# Keep traffic clear of the pedestrian and the returning animal.
		_elapsed = 1.6 if Station.is_district(stop) else 0.0
		var feet: int = {0: 431, 1: 445, 4: 431, 28: 510}.get(stop, 443)
		var phone := [[2, -92, "5e3e49"], [0, -70, "e2a82a"],
				[-5, -14, "424974"], [-4, -4, "e7d2b9"]]
		if Station.is_district(stop):
			var walking := await _image()
			_sidewalk_ticks(game, 12)
			_expect(_moving_height(walking, await _image(), 510, 610, 338, 444) >= 92,
					"%d commuter walks at full size" % stop)
			_sidewalk_ticks(game, 73)
		else:
			_sidewalk_ticks(game, 85)
		_expect(_walker_x(await _image(), phone, 1, feet) > 600, "%d commuter checks her phone" % stop)
		game.station.active = true
		_sidewalk_ticks(game, 240)
		var empty := await _image()
		_sidewalk_ticks(game, 120)
		_expect(empty.get_data() == (await _image()).get_data(), "%d waits out reinforcements" % stop)
		game.station.active = false
		game.station.cleared = 1
		_sidewalk_ticks(game, 105)
		var returned := await _image()
		_expect(_walker_x(returned, phone, -1, feet) > 1230, "%d commuter returns after clear" % stop)
		# Keep the panorama clock fixed and sample the lane ahead of the commuter.
		var lane := Rect2i(940, feet - 45, 260, 54)
		var background := empty.get_region(lane).get_data()
		var stride := returned.get_region(lane).get_data()
		_sidewalk_ticks(game, 6)
		var next := (await _image()).get_region(lane).get_data()
		_expect(stride != background and next != background and stride != next,
				"%d a running animal crosses after the first wave" % stop)
		game.station.active = true
		_sidewalk_ticks(game, 1)
		_expect((await _image()).get_region(lane).get_data() == background,
				"%d the animal takes cover at the next encounter" % stop)
		if Station.is_district(stop):
			# Uneven blocks have different first waves after each checkpoint.
			for start: int in Station.segment_starts(stop):
				if start == 0:
					continue
				_sidewalk_ticks(game, 120)
				game.station.active = false
				game.station.cleared = start + 1
				_sidewalk_ticks(game, 105)
				_expect((await _image()).get_region(lane).get_data() != background,
						"%d animal returns after wave %d" % [stop, start + 1])
				game.station.active = true
				_sidewalk_ticks(game, 1)
	_street.reset()


func _sidewalk_ticks(game: Combat, ticks: int) -> void:
	for tick in ticks:
		_street.update_station(game, _left, 1.0 / 60.0)


func _check_station_route() -> void:
	_stage = 0
	# The taxi crossed its old loop boundary at t=1.57, in full view here.
	_left = 2300
	_elapsed = 1.6
	var taxi := await _image()
	_elapsed = 1.8
	_expect(_moving_height(taxi, await _image(), 250, 600) >= 110, "taxi keeps moving beyond the first block")
	_elapsed = 8.0
	var landmarks := {}
	# Compare the same crop of each panorama, so a repeated station cannot pass.
	for camera in [1210, 4770, 8330, 11890]:
		_left = camera
		var view := await _image()
		_expect(_covered(view), "station covers the camera at %d" % camera)
		var signature := hash(view.get_region(Rect2i(0, 0, 1280, 320)).get_data())
		_expect(not landmarks.values().has(signature), "station landmarks change at %d" % camera)
		landmarks[camera] = signature
	for camera in [2600, 6150, 9700]:
		_left = camera
		var before := await _image()
		_left += 100
		var after := await _image()
		_expect(_shared_pixels(before, after, 70, 120, 360),
				"station skyline scrolls continuously across the join at %d" % camera)
		_expect(_shared_pixels(before, after, 100, 520, 680),
				"station road tracks the combat lane across the join at %d" % camera)
	_left = 0
	var trees := await _image()
	var shadow := 0
	for y in range(460, 490):
		for x in range(90):
			if trees.get_pixel(x, y).r < 0.31:
				shadow += 1
	_expect(shadow > 300, "station tree still casts a shadow below the curb")
	_left = 100
	var advanced := await _image()
	var canopy := 0
	var lane := 0
	for y in range(0, 145, 2):
		for x in range(570, 940, 2):
			# Foliage is translucent over a slower sky. Match the green silhouette.
			var before := trees.get_pixel(x + 125, y)
			var after := advanced.get_pixel(x, y)
			if after.g8 > after.b8 + 35:
				var road := trees.get_pixel(x + 100, y)
				canopy += int(before.g8 > before.b8 + 35)
				lane += int(road.g8 > road.b8 + 35)
	print("Canopy: %d green samples at foreground speed, %d at lane speed" % [canopy, lane])
	_expect(canopy > 2000 and canopy > lane, "a broad foreground branch passes faster than the lane")
	_left = 0
	_elapsed += 1.1
	_expect(trees.get_region(Rect2i(620, 0, 520, 300)).get_data() !=
			(await _image()).get_region(Rect2i(620, 0, 520, 300)).get_data(),
			"wind continues overhead while standing still")
	_elapsed = 8.0
	_left = 1210
	_expect(hash((await _image()).get_region(Rect2i(0, 0, 1280, 320)).get_data()) == landmarks[_left],
			"returning to the station restores the entrance")
	_left = 0


func _check_segmented_route(stop: int) -> void:
	_stage = stop
	var place: String = Route.STOPS[stop].name
	_elapsed = 0.0
	var landmarks := {}
	for camera in [1210, 4770, 8330, 11890]:
		_left = camera
		var view := await _image()
		_expect(_covered(view), "%s covers the camera at %d" % [place, camera])
		var signature := hash(view.get_region(Rect2i(0, 0, 1280, 320)).get_data())
		_expect(not landmarks.values().has(signature), "%s landmarks change at %d" % [place, camera])
		landmarks[camera] = signature
	for camera in [2600, 6150, 9700]:
		_left = camera
		var before := await _image()
		_left += 100
		var after := await _image()
		_expect(_shared_pixels(before, after, 70, 120, 360),
				"%s skyline scrolls continuously across the join at %d" % [place, camera])
	_left = 1210
	_expect(hash((await _image()).get_region(Rect2i(0, 0, 1280, 320)).get_data()) == landmarks[_left],
			"returning to %s restores the entrance" % place)
	_left = 0


func _check_street_scale() -> void:
	_stage = 0
	_elapsed = 8.0
	var station := await _image()
	_elapsed += 0.2
	_expect(_moving_height(station, await _image(), 300, 800) >= 110, "station taxi fills the traffic lane")
	for camera in [-4, 2480, 6500, int(Combat.Station.new(0).world_right) - VIEW.x + 4]:
		_left = camera
		_expect(_covered(await _image()), "station fills expanded route at %d" % camera)
	_left = 0
	for stage in [10, 19]:
		_stage = stage
		_elapsed = 0.0
		var first := await _image()
		_elapsed = 0.2
		var next := await _image()
		# The far sidewalk is behind the traffic lane. Sample each subject in isolation.
		if not Station.is_district(stage):
			_expect(_moving_height(first, next, 350, 430) >= 72, "sidewalk walkers read as adults")
		if stage == 10:
			_expect(_moving_height(first, next, 440, 810) >= 110, "taxi roof clears the walkers' shoulders")
		else:
			_expect(_moving_height(first, next, 70, 250) >= 90, "scooter rider fills the near lane")


func _moving_height(first: Image, next: Image, left: int, right: int, top := 365, bottom := 520) -> int:
	var rows := 0
	for y in range(top, bottom):
		for x in range(left, right):
			if first.get_pixel(x, y) != next.get_pixel(x, y):
				rows += 1
				break
	return rows


func _check_music_clock() -> void:
	_stage = 7
	_left = 9960 if Station.is_district(7) else 1100
	_elapsed = 0.1
	_midnight_age = 0.0
	var clock := Rect2i(564 if Station.is_district(7) else 590, 310, 68, 38)
	var doors := (await _image()).get_region(clock)
	_midnight_age = 0.8
	_expect(doors.get_data() != (await _image()).get_region(clock).get_data(), "midnight doors open to reveal the band")
	_midnight_age = 2.4
	_expect(doors.get_data() == (await _image()).get_region(clock).get_data(), "band returns inside after the chime")
	_midnight_age = -1.0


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
	if _stage == 7 and Station.is_district(_stage):
		_street.street(_canvas, _left, _elapsed, _stage, false, 0.0, -1.0, _midnight_age >= 0, _midnight_age)
	elif _stage == 7:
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


# Leaves are translucent. Require a distinct peak at exactly 125 pixels
# compared with either adjacent shift, excluding the two slower layers.
func _near_branches(before: Image, after: Image) -> bool:
	var matches := 0
	var short := 0
	var long := 0
	for y in range(1, 90, 3):
		for x in range(0, VIEW.x - 126, 3):
			var pixel := after.get_pixel(x, y)
			if pixel == before.get_pixel(x + 100, y) or pixel == before.get_pixel(x + 70, y):
				continue
			matches += int(_rgb_difference(pixel, before.get_pixel(x + 125, y)) <= 5)
			short += int(_rgb_difference(pixel, before.get_pixel(x + 124, y)) <= 5)
			long += int(_rgb_difference(pixel, before.get_pixel(x + 126, y)) <= 5)
	return matches > maxi(short, long) + 600


func _rgb_difference(a: Color, b: Color) -> int:
	return absi(a.r8 - b.r8) + absi(a.g8 - b.g8) + absi(a.b8 - b.b8)


func _shared_pixels(before: Image, after: Image, shift := 32, top := 40, bottom := 700, mist := false) -> bool:
	var matches := 0
	var samples := 0
	for y in range(top, bottom, 40):
		for x in range(0, VIEW.x - shift, 40):
			samples += 1
			var a := before.get_pixel(x + shift, y)
			var b := after.get_pixel(x, y)
			if a.is_equal_approx(b) or (mist and _rgb_difference(a, b) <= 3):
				matches += 1
	return matches >= samples * 0.90


func _expect(result: bool, description: String) -> void:
	if not result:
		_failures += 1
		printerr("FAIL: ", description)
