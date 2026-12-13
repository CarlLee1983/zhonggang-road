extends SceneTree

const Combat = preload("res://combat.gd")
const HeroView = preload("res://hero_view.gd")
const DT := 1.0 / 60.0
const ANCHOR := Vector2i(172, 274)
const FRAME := Vector2i(344, 296)
const GROUND_TOLERANCE := 4
const STRIDE_FLIGHT := 10
const SOLE_BAND := 8
const SOLE_DRIFT := 12

var _viewport := SubViewport.new()
var _canvas := Node2D.new()
var _fighter: Combat.Fighter
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Hero visual test needs a renderer. Run without --headless.")
		quit(1)
		return
	_viewport.size = FRAME
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_viewport.add_child(_canvas)
	_canvas.draw.connect(_draw_hero)

	await _check_jump()
	var right_jab := await _check_facing(Vector2.RIGHT)
	var left_jab := await _check_facing(Vector2.LEFT)
	right_jab.flip_x()
	_expect(_overlap(left_jab, right_jab) > 0.94, "left and right punch silhouettes face opposite directions")
	print("Hero visuals: connected poses, grounded footwork, strike recovery, movement release, facing and jump, %d failures" % _failures)
	quit(int(_failures > 0))


func _check_facing(direction: Vector2) -> Image:
	var facing := "right" if direction.x > 0 else "left"
	var standing := Combat.new()
	standing.hero.facing = int(direction.x)
	var guard := await _silhouette(standing.hero)
	_connected(guard, facing + " guard")
	var guard_support := _grounded(guard, facing + " guard")
	var moving := Combat.new()
	# Leave room for both cycles and the moving strike and release checks.
	if direction == Vector2.LEFT:
		moving.hero.pos.x += 600.0
	var strides: Array[Image] = []
	var stride_shapes := {}
	var previous_support := PackedInt32Array()
	var flight_ticks := 0
	var highest_head := ANCHOR.y
	var lowest_head := 0
	# Observe two full running cycles, including the wrap from the last pose to the first.
	for tick in 64:
		moving.step(DT, direction, false, false, false)
		var stride := await _silhouette(moving.hero)
		var label := "%s stride %d" % [facing, tick]
		var support := _grounded(stride, label, roundi(moving.hero.pos.x), true)
		flight_ticks = flight_ticks + 1 if support.is_empty() else 0
		_expect(flight_ticks <= 4, label + " lands after a brief running flight")
		if tick >= 4 and not support.is_empty() and not previous_support.is_empty():
			var transfer := _support_distance(previous_support, support)
			_expect(transfer <= 24, "%s keeps the next planted sole near the last contact (%d px)" % [label, transfer])
			var center_shift := absf(_support_center(previous_support) - _support_center(support))
			_expect(center_shift <= 30.0, "%s keeps the grounded sole center continuous (%.1f px)" % [label, center_shift])
		previous_support = support
		if tick >= 4:
			var head := _top(stride)
			highest_head = mini(highest_head, head)
			lowest_head = maxi(lowest_head, head)
		var fingerprint := hash(stride.get_data())
		if not stride_shapes.has(fingerprint):
			_connected(stride, label)
			stride_shapes[fingerprint] = true
			strides.append(stride)
	var distinct: Array[Image] = []
	for stride in strides:
		if _overlap(stride, guard) > 0.98:
			continue
		var duplicate := false
		for other in distinct:
			if _overlap(stride, other) >= 0.98:
				duplicate = true
				break
		if not duplicate:
			distinct.append(stride)
	_expect(distinct.size() >= 14, "%s shows at least 14 running silhouettes (got %d)" % [facing, distinct.size()])
	_expect(lowest_head - highest_head <= 10, "%s strides keep the head within a 10 px bob (got %d)" %
		[facing, lowest_head - highest_head])

	var strikes: Array[Image] = []
	# The view accepts the displayed attack variant directly. Combo input tests cover how it is earned.
	for step in 3:
		var game := Combat.new()
		game.hero.facing = int(direction.x)
		game.step(DT, Vector2.ZERO, true, false, false)
		game.hero.punch_step = step
		var label := "%s punch %d" % [facing, step + 1]
		var contact := await _silhouette(game.hero)
		_connected(contact, label)
		_expect(_support_distance(_grounded(contact, label), guard_support) <= SOLE_DRIFT,
			label + " keeps its grounded support near guard")
		_expect(_overlap(contact, guard) < 0.96, label + " visibly extends from guard")
		for other in strikes:
			_expect(_overlap(contact, other) < 0.96, label + " has its own strike silhouette")
		strikes.append(contact)
		for tick in 10:
			game.step(DT, Vector2.ZERO, false, false, false)
			var recovery := await _silhouette(game.hero)
			var recovery_label := "%s recovery tick %d" % [label, tick]
			_expect(_support_distance(_grounded(recovery, recovery_label), guard_support) <= SOLE_DRIFT,
				recovery_label + " stays planted")
		_expect(_overlap(await _silhouette(game.hero), guard) > 0.94, label + " retracts to guard")

	var kicking := Combat.new()
	kicking.hero.facing = int(direction.x)
	kicking.step(DT, Vector2.ZERO, false, true, false)
	var kick := await _silhouette(kicking.hero)
	_connected(kick, facing + " kick")
	_grounded(kick, facing + " kick")
	for punch in strikes:
		_expect(_overlap(kick, punch) < 0.96, facing + " kick reads differently from each punch")

	moving.step(DT, direction, true, false, false)
	var traveling_punch := await _silhouette(moving.hero)
	_connected(traveling_punch, facing + " traveling punch")
	_grounded(traveling_punch, facing + " traveling punch")
	_expect(_overlap(traveling_punch, strikes[0]) > 0.65, facing + " traveling punch still shows the strike")
	for tick in 9:
		moving.step(DT, direction, false, false, false)
	var traveling_recovery := await _silhouette(moving.hero)
	_grounded(traveling_recovery, facing + " traveling recovery", 0, true)
	var stride_match := 0.0
	for stride in strides:
		stride_match = maxf(stride_match, _overlap(traveling_recovery, stride))
	_expect(stride_match > 0.87 and _overlap(traveling_recovery, guard) < 0.93,
		facing + " held movement resumes a stride during punch recovery")

	await _check_release(moving, guard, facing + " punch")
	for tick in 15:
		moving.step(DT, direction, false, false, false)
	var before_release_step := moving.hero.pos.x
	moving.step(DT, direction, false, false, false)
	var release_speed := (moving.hero.pos.x - before_release_step) * direction.x / DT
	_expect(moving.hero.pose == "walk" and is_equal_approx(release_speed, Combat.HERO_SPEED),
		facing + " is still running at full speed when movement is released")
	await _check_release(moving, guard, facing + " run")

	for tick in 10:
		moving.step(DT, direction, false, false, false)
	moving.step(DT, direction, false, true, false)
	var traveling_kick := await _silhouette(moving.hero)
	_connected(traveling_kick, facing + " traveling kick")
	_grounded(traveling_kick, facing + " traveling kick")
	_expect(_overlap(traveling_kick, kick) > 0.65, facing + " moving kick still shows the full kick")
	return strikes[0]


func _check_jump() -> void:
	var game := Combat.new()
	var guard := await _silhouette(game.hero)
	var guard_top := _top(guard)

	game.step(DT, Vector2.ZERO, false, false, true)
	var takeoff := await _silhouette(game.hero)
	_expect(_top(takeoff) <= guard_top - 4, "the hero rises as soon as he leaves the ground")
	for tick in 18:
		game.step(DT, Vector2.ZERO, false, false, false)
	var airborne := await _silhouette(game.hero)
	_connected(airborne, "airborne hero")
	var apex_top := _top(airborne)
	_expect(apex_top > 0, "the jumping hero fits inside the rendered frame")
	_expect(apex_top <= _top(takeoff) - 30, "the hero continues rising toward the apex")
	for tick in 15:
		game.step(DT, Vector2.ZERO, false, false, false)
	var descending_top := _top(await _silhouette(game.hero))
	_expect(descending_top >= apex_top + 15 and descending_top < guard_top,
		"the hero descends toward the grounded head height")
	for tick in 12:
		game.step(DT, Vector2.ZERO, false, false, false)
	var landing := await _silhouette(game.hero)
	_grounded(landing, "jump landing")
	_expect(_overlap(landing, guard) > 0.94, "landing returns the hero to guard")


func _top(mask: Image) -> int:
	return floori(mask.get_data().find(255) / float(FRAME.x))


func _check_release(game: Combat, guard: Image, label: String) -> void:
	var previous := _grounded(await _silhouette(game.hero), label + " before release", 0, true)
	var frame: Image
	for tick in 8:
		game.step(DT, Vector2.ZERO, false, false, false)
		frame = await _silhouette(game.hero)
		var support := _grounded(frame, "%s release tick %d" % [label, tick], 0, true)
		if not support.is_empty() and not previous.is_empty():
			var distance := _support_distance(support, previous)
			_expect(distance <= SOLE_DRIFT, "%s release leaves a sole near the last step (%d px)" % [label, distance])
		previous = support
	_grounded(frame, label + " settled guard")
	_expect(_overlap(frame, guard) > 0.94, label + " settles into the same guard after release")


func _draw_hero() -> void:
	HeroView.draw_hero(_canvas, Vector2(ANCHOR), _fighter, 0.0)


func _silhouette(fighter: Combat.Fighter) -> Image:
	_fighter = fighter
	_canvas.queue_redraw()
	await RenderingServer.frame_post_draw
	var rendered := _viewport.get_texture().get_image()
	rendered.convert(Image.FORMAT_RGBA8)
	var pixels := rendered.get_data()
	var mask := PackedByteArray()
	mask.resize(FRAME.x * FRAME.y)
	# Keep the body and exclude the translucent ground shadow and impact trails.
	for pixel in mask.size():
		if pixels[pixel * 4 + 3] >= 180:
			mask[pixel] = 255
	return Image.create_from_data(FRAME.x, FRAME.y, false, Image.FORMAT_L8, mask)


func _grounded(mask: Image, label: String, world_x := 0, allow_flight := false) -> PackedInt32Array:
	var pixels := mask.get_data()
	var top := floori(pixels.find(255) / float(FRAME.x))
	var bottom := floori(pixels.rfind(255) / float(FRAME.x))
	var lift := ANCHOR.y - bottom
	if allow_flight and bottom - top >= 70 and lift > GROUND_TOLERANCE and lift <= STRIDE_FLIGHT:
		return PackedInt32Array()
	_expect(bottom - top >= 70 and absi(lift) <= GROUND_TOLERANCE,
		"%s reaches the ground at the draw anchor (bottom %d)" % [label, bottom])
	var columns := PackedByteArray()
	columns.resize(FRAME.x)
	for pixel in range(maxi(0, bottom - SOLE_BAND + 1) * FRAME.x, (bottom + 1) * FRAME.x):
		if pixels[pixel] != 0:
			columns[pixel % FRAME.x] = 1
	var support := PackedInt32Array()
	for x in columns.size():
		if columns[x] != 0:
			support.append(x + world_x)
	return support


func _support_center(support: PackedInt32Array) -> float:
	return (support[0] + support[-1]) * 0.5


func _support_distance(first: PackedInt32Array, second: PackedInt32Array) -> int:
	# A step can change which shoe supports the body or bring both to the ground.
	var nearest := FRAME.x
	for a in first:
		for b in second:
			nearest = mini(nearest, absi(a - b))
	return nearest


func _connected(mask: Image, label: String) -> void:
	var pixels := mask.get_data()
	var islands := 0
	for start in pixels.size():
		if pixels[start] == 0:
			continue
		var pending: Array[int] = [start]
		pixels[start] = 0
		var area := 0
		while not pending.is_empty():
			var pixel: int = pending.pop_back()
			area += 1
			for offset in [-FRAME.x - 1, -FRAME.x, -FRAME.x + 1, -1, 1, FRAME.x - 1, FRAME.x, FRAME.x + 1]:
				var neighbor: int = pixel + offset
				if neighbor >= 0 and neighbor < pixels.size() and pixels[neighbor] != 0:
					pending.append(neighbor)
					pixels[neighbor] = 0
		# Tiny disconnected raster flecks do not read as detached anatomy.
		if area >= 12:
			islands += 1
	_expect(islands == 1, "%s draws one connected body (%d visible pieces)" % [label, islands])


func _overlap(first: Image, second: Image) -> float:
	var first_pixels := first.get_data()
	var second_pixels := second.get_data()
	var shared := 0
	var either := 0
	for pixel in first_pixels.size():
		var first_ink := first_pixels[pixel] != 0
		var second_ink := second_pixels[pixel] != 0
		if first_ink or second_ink:
			either += 1
			if first_ink and second_ink:
				shared += 1
	return float(shared) / maxi(either, 1)


func _expect(result: bool, description: String) -> void:
	if not result:
		_failures += 1
		printerr("FAIL: " + description)
