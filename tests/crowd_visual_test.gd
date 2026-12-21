extends SceneTree

const Combat = preload("res://combat.gd")
const FULL := 0.83
const FEET := Vector2(640, 600)
const AREA := Rect2i(575, 441, 130, 140)

var scene := preload("res://main.tscn").instantiate()
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Crowd visuals require a renderer. Run without --headless.")
		quit(1)
		return
	preload("res://tests/test_game.gd").mount(root, scene)
	scene.set_physics_process(false)
	var game: Combat = scene.game
	game.started = true
	game.stage = 16
	game._load_encounter()
	game.station.active = true
	game.hero.pos = FEET
	game.hero.pose = "guard"
	# The two occluding enemies from the hospital's penultimate wave.
	var near := Combat.Fighter.new(FEET + Vector2(-4, 2), 69, 1, 1, "melee")
	var other := Combat.Fighter.new(FEET + Vector2(61, 21), 73, 1, -1, "dash")
	game.enemies.assign([near, other])
	for facing in [-1, 1]:
		game.hero.facing = facing
		await _check("guard %d" % facing, FULL)
	game.healing_basket = FEET + Vector2(120, 10)
	game.basket_age = Combat.BASKET_DROP_TIME
	await _check("guard with nearby basket", FULL)
	game.healing_basket = Vector2.ZERO
	game.basket_age = 0.0
	other.pos.x = FEET.x + 71
	await _check("partly dispersed", FULL * 0.5)
	other.pos.x = FEET.x + 61
	game.power_time = 1.0
	scene._power_flash_start = scene.elapsed
	await _check("power flash", FULL)
	scene._power_flash_start = -1.0
	await _check("active power", FULL)
	game.power_time = 0.0
	game.hero.pose = "walk"
	game.hero.walk_weight = 1.0
	game.hero.walk_phase = 2.48
	await _check("run", FULL)
	game.hero.walk_weight = 0.0
	game.hero.pose = "hurt"
	game.hero._pose_time = 0.17
	await _check("hurt", FULL)
	game.hero.pose = "jump"
	game.hero.height = 41.0
	await _check("jump", 0.0)
	game.hero.height = 0.0
	game.hero.pose = "knocked_down"
	await _check("down", 0.0)
	game.hero.hp = 0
	await _check("defeated", 0.0)
	game.hero.hp = 100
	game.hero.pose = "guard"
	game.cargo_pos = FEET + Vector2(0, 26)
	game.cargo_is_cart = true
	game.cargo_has_top = true
	await _check("cart", 0.0)
	game.cargo_pos = Vector2.ZERO
	other.pose = "warn"
	other.pos = FEET + Vector2(12, 40)
	await _check("warning at head height", 0.0)
	other.pose = "knocked_down"
	await _check("fallen foe", 0.0)
	other.pose = "idle"
	for gap in [Vector2(0, 0), Vector2(0, -20), Vector2(155, 7), Vector2(0, 100)]:
		other.pos = FEET + gap
		await _check("second foe at %s" % gap, 0.0)
	game.enemies.pop_back()
	await _check("one foe", 0.0)
	await _check_markers()
	await _check_driver_entry()
	await _check_port_guard()
	await _check_rush_overlap()
	await _check_plaza_overlap()
	print("Crowd visuals: %d failures" % failures)
	quit(int(failures > 0))


func _check_markers() -> void:
	var game: Combat = scene.game
	for stage in [10, 16]:
		game.stage = stage
		game._load_encounter()
		game.station.active = true
		game.hero.pose = "guard"
		var front := FEET + Vector2(0, 12)
		var foe := Combat.Fighter.new(front, 54, 1, 1, "pounce")
		var bar := Rect2i(27, 55, 76, 11)
		if stage == 10:
			foe.old_city = "pom"
			foe.pose = "warn"
		else:
			foe = Combat.Fighter.new(front, 94, Combat.Station.GURNEY_KIND, 1, "gurney")
			bar = Rect2i(26, 12, 78, 11)
		game.enemies.assign([Combat.Fighter.new(FEET + Vector2(61, 2), 73, 1, -1, "dash"), foe])
		game.hero.pos = Vector2(200, FEET.y)
		var reference := await _frame()
		game.hero.pos = FEET
		var overlapped := await _frame()
		var fill: Color = Color("ff644b") if stage == 10 else scene.GOLD
		if reference.get_pixelv(bar.get_center()).to_rgba32() != fill.to_rgba32() \
				or reference.get_region(bar).get_data() != overlapped.get_region(bar).get_data():
			failures += 1
			printerr("Crowd obscures the stage %d health bar" % stage)
		if stage == 10:
			var glyph := 0
			var visible := 0
			for y in range(18, 51):
				for x in range(53, 80):
					if reference.get_pixel(x, y).to_rgba32() == scene.GOLD.to_rgba32():
						glyph += 1
						visible += int(overlapped.get_pixel(x, y).to_rgba32() == scene.GOLD.to_rgba32())
			print("Pomeranian warning: %d / %d" % [visible, glyph])
			if glyph < 30 or visible != glyph:
				failures += 1
				printerr("Pomeranian warning visible: %d / %d" % [visible, glyph])


func _check_driver_entry() -> void:
	var game: Combat = scene.game
	game.stage = Combat.Station.CHAOMA_STOP
	game._load_encounter()
	game.station.active = true
	game.hero.pos = Vector2(200, FEET.y)
	var driver := Combat.Fighter.new(Vector2(745, 575), 99, 2, -1, "dash")
	driver.old_city = "ghost_driver"
	driver.pose = "entry"
	driver.entry_offset = Vector2(200, -70)
	game.enemies.assign([driver])
	var area := Rect2i(660, 284, 350, 132)
	for step in [1.0, 0.5, 0.0]:
		driver._pose_time = Combat.Station.ELITE_ENTRY * step
		var image := await _frame(area)
		# At both endpoints and halfway the interpolated offset equals step.
		var feet := Vector2i(driver.pos + driver.entry_offset * step)
		var center := feet - Vector2i(0, 196) - area.position
		if image.get_pixelv(center).to_rgba32() != Color("ff644b").to_rgba32():
			failures += 1
			printerr("Driver health bar detached from entry at ", feet)


func _check_port_guard() -> void:
	var game: Combat = scene.game
	game.stage = 25
	game._load_encounter()
	game.station.active = true
	game.hero.pose = "guard"
	# Port wave 14, before and after the container's shockwave.
	var first := Combat.Fighter.new(FEET + Vector2(-30, 2), 76, 1, 1, "melee")
	var second := Combat.Fighter.new(FEET + Vector2(80, 6), 76, 1, -1, "melee")
	game.enemies.assign([first, second])
	await _check("port guard between two fighters", FULL)
	first.pos = FEET + Vector2(18, 2)
	first.facing = -1
	second.pos = FEET + Vector2(79, 2)
	await _check("port guard after getting up", FULL)
	second.pos.x = FEET.x + 94
	await _check("port melee dispersing", FULL * 0.5)
	second.pos.x = FEET.x + 110
	await _check("port melee out of reach", 0.0)


func _check_rush_overlap() -> void:
	var game: Combat = scene.game
	# A rusher can stop directly on the guard while other enemies approach.
	for stage in [0, Combat.Station.MUSEUM_PLAZA_STOP]:
		game.stage = stage
		game._load_encounter()
		game.station.active = true
		game.hero.pose = "guard"
		var gap := Vector2(-15, 23) if stage == 0 else Vector2(-13, 4)
		var rush := Combat.Fighter.new(FEET + gap, 58, 1, 1, "dash")
		var rear := Combat.Fighter.new(FEET + Vector2(125, -6), 48, 1, -1, "melee")
		game.enemies.assign([rush, rear])
		await _check("rush stops in front at %d" % stage, FULL)
		rush.pos.x = FEET.x - 32
		await _check("rush moves aside at %d" % stage, FULL * 0.5)
		rush.pos.x = FEET.x - 50
		await _check("rush moves clear at %d" % stage, 0.0)
		rush.pos = FEET + gap
		for pose in ["launched", "knocked_down"]:
			rear.pose = pose
			await _check("rusher with %s rear foe at %d" % [pose, stage], 0.0)
		rear.pose = "idle"
		rear.hp = 0
		await _check("rusher with defeated rear foe at %d" % stage, 0.0)
		game.enemies.pop_back()
		await _check("lone rusher at %d" % stage, 0.0)


func _check_plaza_overlap() -> void:
	var game: Combat = scene.game
	game.stage = 1
	game._load_encounter()
	game.station.active = true
	game.hero.pose = "idle"
	# Wave 11. The fighters' feet round to the same pixel, but the jab draws in front.
	var pin := Combat.Fighter.new(FEET + Vector2(9.42, 0.00122), 180, 2, -1, "kingpin")
	pin.pose = "warn"
	pin.street_move = "kingpin_jab"
	pin._pose_time = 0.17
	var other := Combat.Fighter.new(FEET + Vector2(-153, 17), 38, 1, 1, "dash")
	game.enemies.assign([pin, other])
	var header := Rect2i(566, 328, 166, 88)
	game.hero.pos = Vector2(200, FEET.y)
	var warning := await _frame(header)
	await _check("plaza jab in front", FULL)
	var visible := await _frame(header)
	if warning.get_data() != visible.get_data() or visible.get_pixel(82, 80).to_rgba32() != scene.GOLD.to_rgba32():
		failures += 1
		printerr("Crowd obscures the kingpin's name, bar or warning")
	pin.pos.x = FEET.x + 32
	await _check("plaza jab moving aside", FULL * 0.5)
	pin.pos.x = FEET.x + 52
	await _check("plaza jab clear", 0.0)
	pin.pos = FEET + Vector2(9, 38)
	await _check("plaza warning at head height", 0.0)
	pin.pos = FEET + Vector2(9, 2)
	other.pose = "knocked_down"
	await _check("plaza rear foe down", 0.0)
	# The chair carrier covers the hero for 49 ticks even with his partner behind.
	var chair := Combat.Fighter.new(FEET + Vector2(-14, 4), 58, 1, 1, "melee")
	var partner := Combat.Fighter.new(FEET + Vector2(-73, -0.22), 58, 1, 1, "melee")
	game.enemies.assign([chair, partner])
	game.hero.facing = -1
	await _check("plaza chair in front", FULL)
	chair.pos.x = FEET.x - 32
	await _check("plaza chair moving aside", FULL * 0.5)
	chair.pos.x = FEET.x - 51
	await _check("plaza chair clear", 0.0)
	chair.pos.x = FEET.x - 14
	game.enemies.pop_back()
	await _check("plaza chair alone", 0.0)


func _frame(area := AREA) -> Image:
	scene.paused = false
	scene.scenery.queue_redraw()
	scene.queue_redraw()
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_region(area)


func _check(label: String, opacity: float) -> void:
	var game: Combat = scene.game
	var foes := game.enemies.duplicate()
	game.enemies.clear()
	game.hero.pos.x = 200
	var empty := await _frame()
	game.hero.pos = FEET
	var hero := await _frame()
	# Rear fighters do not contribute any of the occluding pixels.
	for foe: Combat.Fighter in foes:
		if foe.pos.y > FEET.y:
			game.enemies.append(foe)
	game.hero.pos.x = 200
	var crowd := await _frame()
	game.enemies.assign(foes)
	game.hero.pos = FEET
	var both := await _frame()
	if game.cargo_is_cart and game.cargo_pos != Vector2.ZERO:
		# The parcel face has alpha 252–253. Allow its normal translucency.
		for y in range(102, 112):
			for x in range(56, 86):
				if _distance(both.get_pixel(x, y), crowd.get_pixel(x, y)) > 0.02:
					failures += 1
					printerr("Hero overdraws the front cart")
					return
	var overlap := 0
	var matching := 0
	for y in AREA.size.y:
		for x in AREA.size.x:
			var front := crowd.get_pixel(x, y)
			var back := hero.get_pixel(x, y)
			var street := empty.get_pixel(x, y)
			# Ignore antialiased edges and colours too similar to distinguish.
			if _distance(street, back) < 0.15 or _distance(street, front) < 0.15 or _distance(front, back) < 0.35:
				continue
			overlap += 1
			var pixel := both.get_pixel(x, y)
			var expected := front.lerp(back, opacity)
			matching += int(_distance(pixel, expected) < 0.035)
	print("%s: matched %d/%d" % [label, matching, overlap])
	if overlap < 500 or matching < overlap * 0.75:
		failures += 1
		printerr("Expected crowd opacity %.2f for %s" % [opacity, label])


func _distance(a: Color, b: Color) -> float:
	return maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))
