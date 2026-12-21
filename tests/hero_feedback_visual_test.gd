extends SceneTree

const Combat = preload("res://combat.gd")
const DT := 1.0 / 60
const PORTRAIT := Rect2i(21, 20, 74, 74)

var scene := preload("res://main.tscn").instantiate()
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Hero feedback needs a renderer. Run without --headless.")
		quit(1)
		return
	preload("res://tests/test_game.gd").mount(root, scene)
	scene.set_physics_process(false)
	scene.sound.set_quiet(true)
	for frame in 90:
		await process_frame
		if root.has_focus():
			break
	var game: Combat = scene.game
	game.started = true
	game.hero.pos.x = 760
	game.step(DT, Vector2.RIGHT, false, false, false)
	scene._reset_camera()
	await _warning(game)
	await _windup(game)
	await _charge_in_melee(game)
	for hp in [20, 50]:
		await _stacked_feedback(game, hp)
	for defense in ["direct", "guard", "perfect", "heal", "lethal"]:
		await _damage(game, defense)
	await _edge_digits(game)
	await _menu_portraits()
	scene.queue_free()
	await process_frame
	print("Hero feedback visuals: %d failures" % failures)
	quit(int(failures > 0))


func _warning(game: Combat) -> void:
	var feet := Vector2i(game.hero.pos) - Vector2i(roundi(scene.camera_x), 0)
	var heart := Rect2i(feet - Vector2i(19, 226), Vector2i(39, 33))
	var healthy := await _frame()
	for levels in [[100, 51, 50, 26, 25], [115, 58, 57, 29, 28]]:
		game.hero.max_hp = levels[0]
		var half: Image
		for hp in [levels[1], levels[2], levels[3], levels[4], levels[3], levels[1]]:
			game.hero.hp = hp
			var frame := await _frame()
			var label := "%d/%d HP" % [hp, game.hero.max_hp]
			if hp == levels[1]:
				_expect(_changes(healthy, frame, PORTRAIT) + _changes(healthy, frame, heart) == 0,
					label + " clears both warnings")
				continue
			if hp == levels[2]:
				half = frame
			var suffix := Rect2i(281, 63, 60, 21)
			_expect(_pixels(frame, suffix, Color.WHITE) > 25 and _changes(half, frame, suffix) == 0,
				label + " keeps the maximum and HP aligned at the right edge")
			var border := frame.get_pixel(22, 21)
			var left := frame.get_pixelv(heart.position + Vector2i(10, 13))
			var right := frame.get_pixelv(heart.position + Vector2i(28, 13))
			var bang := _pixels(frame, heart, Color.WHITE)
			_expect(_changes(healthy, frame, PORTRAIT) > 500 and left == border,
				label + " matches the portrait and heart")
			if hp == levels[4]:
				_expect(left.r > 0.85 and left.g < 0.5 and right == left and bang >= 30,
					label + " shows a red heart with !")
			else:
				_expect(left.r > 0.85 and left.g > 0.5 and right.r < 0.55 and bang == 0,
					label + " shows an amber half heart without !")
	for inactive in ["dead", "waiting", "clear"]:
		game.hero.hp = 0 if inactive == "dead" else 45
		game.started = inactive != "waiting"
		game.state = "clear" if inactive == "clear" else "fight"
		var plain := await _frame()
		_expect(_changes(healthy, plain, PORTRAIT) + _changes(healthy, plain, heart) == 0,
			inactive + " hides the warning")
	game.state = "fight"


func _windup(game: Combat) -> void:
	var enemy := game.enemies[0]
	enemy.pose = "warn"
	game.power_time = 2.5
	for dx in [-80, 0, 80]:
		enemy.pos = game.hero.pos + Vector2(dx, 0)
		var feet := Vector2i(enemy.pos) - Vector2i(roundi(scene.camera_x), 0)
		var mark := Rect2i(feet - Vector2i(15, 224), Vector2i(30, 46))
		game.hero.hp = game.hero.max_hp
		var healthy := await _frame()
		for hp in [50, 20]:
			game.hero.hp = hp
			var low := await _frame()
			_expect(_changes(healthy, low, mark) == 0, "%d HP leaves the enemy windup clear at x=%d" % [hp, dx])


func _charge_in_melee(game: Combat) -> void:
	var foe := game.enemies[0]
	game.energy = Combat.MAX_ENERGY
	game.power_time = 0.0
	var feet := Vector2i(game.hero.pos.round()) - Vector2i(roundi(scene.camera_x), 0)
	foe.pos = game.hero.pos + Vector2(81, -5)
	var plain := await _frame()
	scene._special_hold = 1.35
	var charged := await _frame()
	var face := Rect2i(feet + Vector2i(62, -136), Vector2i(24, 38))
	# Semi-transparent sprite pixels pick up a little of the light behind them.
	_expect(_changes(charged, plain, face, 6) < face.get_area() / 4, "I flames leave a nearby attacker's face visible")
	for kind in ["", "pom"]:
		foe.old_city = kind
		foe.pos = game.hero.pos + Vector2(0, -44 if kind == "pom" else 18)
		var marker := Rect2i(feet - Vector2i(10, 210), Vector2i(20, 50))
		scene._special_hold = 1.35
		var warning := await _frame()
		scene._special_hold = -1.0
		var expected := _pixels(await _frame(), marker, scene.GOLD)
		_expect(expected > 20 and _pixels(warning, marker, scene.GOLD) >= expected,
			"I keeps an overlapping enemy's ! visible at y=%d" % foe.pos.y)
	foe.old_city = ""
	scene.scale = Vector2.ONE * 1.03
	scene.position = Vector2(640, 360) * (1.0 - scene.scale.x)
	scene.camera_x = 0.0
	scene._special_hold = 1.35
	for x in [40, 1240]:
		game.hero.pos.x = x
		var edge := Rect2i(0 if x == 40 else 1180, feet.y - 196, 100, 44)
		_expect(_pixels(await _frame(), edge, scene.SPECIAL_COLORS[2]) > 530, "Full tier badge at edge %d" % x)
	scene._special_hold = -1.0
	scene.transform = Transform2D.IDENTITY


func _stacked_feedback(game: Combat, hp: int) -> void:
	scene.reset_run()
	game.started = true
	game.hero.pos.x = 640
	game.power_time = 5.0
	var feet := Vector2i(game.hero.pos)
	scene._punch_hold = 0.5
	var full := await _frame()
	game.hero.hp = hp
	var charging := await _frame()
	var bar := Rect2i(feet - Vector2i(39, 190), Vector2i(78, 11))
	_expect(_changes(full, charging, bar) == 0, "The low HP heart stays clear of J charge")
	scene._punch_hold = 0.0
	var low := await _frame()
	game.guard_flash = Combat.GUARD_FLASH_TIME
	game.perfect_guard = true
	game.counter_time = 0.3
	var blocked := await _frame()
	var heart := Rect2i(feet - Vector2i(20, 226), Vector2i(40, 36))
	_expect(_changes(low, blocked, heart) == 0, "Perfect guard leaves the low HP heart intact")
	game.guard_flash = 0.0
	game.perfect_guard = false
	game.counter_time = 0.0
	var enemy := Combat.Fighter.new(game.hero.pos, 20, 1, -1)
	enemy.pose = "warn"
	game.enemies.append(enemy)
	var threatened := await _frame()
	game.dodge_counter_time = 0.3
	var dodged := await _frame()
	heart.position.y = feet.y - 274
	_expect(_changes(threatened, dodged, heart) == 0, "A dodge prompt clears a raised heart in a crowd")


func _frame() -> Image:
	scene.queue_redraw()
	scene.scenery.queue_redraw()
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _changes(before: Image, after: Image, area: Rect2i, tolerance := 0) -> int:
	var count := 0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var a := before.get_pixel(x, y)
			var b := after.get_pixel(x, y)
			if absi(a.r8 - b.r8) > tolerance or absi(a.g8 - b.g8) > tolerance \
					or absi(a.b8 - b.b8) > tolerance or a.a != b.a:
				count += 1
	return count


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)


func _damage(game: Combat, defense: String) -> void:
	scene.reset_run()
	scene._physics_process(DT) # Release the input lock before pressing Shift.
	game.started = true
	game.hero.pos.x = 760
	game.step(DT, Vector2.RIGHT, false, false, false)
	scene._reset_camera()
	if defense == "heal":
		game.hero.hp = 50
		game.noodle_alley = game.hero.pos
	elif defense == "lethal":
		game.hero.hp = 8
	if defense in ["guard", "perfect"]:
		_guard(true)
	if defense == "guard":
		for tick in 12:
			scene._physics_process(DT)

	var origin := game.hero.pos
	game.station.projectiles.append({"pos": origin, "direction": -1, "remaining": 100.0})
	scene._physics_process(DT)
	_guard(false)
	var impact := await _frame()
	var expected := {"direct": 90, "guard": 95, "perfect": 100, "heal": 60, "lethal": 0}
	_expect(game.hero.hp == expected[defense], "Expected station projectile result for " + defense)
	var chest := Vector2i(origin) - Vector2i(roundi(scene.camera_x), 88)
	var number := Rect2i(chest - Vector2i(136, 56), Vector2i(84, 48))
	var core := Rect2i(chest - Vector2i(14, 14), Vector2i(28, 28))
	for tick in 45:
		scene._physics_process(DT)
	var expired := await _frame()
	if defense == "lethal":
		var first_cell := Rect2i(111, 65, 21, 16)
		_expect(_pixels(impact, first_cell, Color("fff6de")) > 180,
			"The fatal hit still shows the lost portion of the HP bar")
		_expect(_pixels(expired, first_cell, Color("fff6de")) == 0,
			"The HP bar clears on the continue screen")
	var trail := _changes(impact, expired, Rect2i(318, 65, 21, 16))
	if defense in ["direct", "guard"]:
		_expect(trail > 110, "Just-lost HP shines before it drains on " + defense)
	elif defense != "lethal":
		_expect(trail == 0, "No trailing loss on a full guard or healed bar")
	if defense == "heal":
		_expect(_changes(impact, expired, Rect2i(201, 65, 46, 16)) == 0,
			"Same-step healing remains visible across the lost segment")
	if defense == "perfect":
		_expect(_pixels(impact, number, Color("ff907e")) < 5, "No damage digits on a perfect guard")
	else:
		_expect(_pixels(impact, number, Color("ff907e")) > 20, "Floating loss on " + defense)
		_expect(_pixels(impact, core, Color("fff6de")) > 20, "Contact flash on " + defense)
		_expect(_pixels(expired, number, Color("ff907e")) < 5, "Damage digits expire")


func _edge_digits(game: Combat) -> void:
	scene.reset_run()
	game.started = true
	scene.scale = Vector2.ONE * 1.03
	scene.position = Vector2(640, 360) * (1.0 - scene.scale.x)
	var hit := Combat.HeroDamage.new()
	hit.hp_before = 100
	hit.hp_after = 90
	scene._damage = hit
	scene._damage_age = 0.2
	for direction in [-1, 1]:
		hit.direction = direction
		hit.contact = Vector2(40 if direction < 0 else 1240, 535)
		var frame := await _frame()
		var start_x := 0 if direction < 0 else 1200
		var left := 1280
		var right := 0
		for y in range(440, 515):
			for x in range(start_x, start_x + 80):
				if frame.get_pixel(x, y).to_rgba32() == Color("ff907e").to_rgba32():
					left = mini(x, left)
					right = maxi(x, right)
		_expect(left >= 4 and right < 1276 and right - left >= 40,
			"Zoom preserves the sign and both damage digits at edge %d" % direction)


func _menu_portraits() -> void:
	scene.show_title()
	scene.menu.page = "slots"
	var empty := await _frame()
	scene.begin_slot(1, false)
	scene.show_title()
	scene.menu.page = "slots"
	_expect(_changes(empty, await _frame(), Rect2i(86, 222, 76, 73)) > 1500,
		"An occupied slot shows the hero portrait")
	scene.menu.page = "records"
	var area := Rect2i(161, 121, 166, 166)
	_expect(_pixels(await _frame(), area, Color("263752")) < area.get_area() * 0.8,
		"Locked endings show the hero silhouette")


func _pixels(frame: Image, area: Rect2i, color: Color) -> int:
	var count := 0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if frame.get_pixel(x, y).to_rgba32() == color.to_rgba32():
				count += 1
	return count


func _guard(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_SHIFT
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
