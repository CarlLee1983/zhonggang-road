extends SceneTree

const Combat = preload("res://combat.gd")
const BossIntro = preload("res://boss_intro.gd")
const POWER_HUD := Rect2i(21, 119, 327, 32)
# Exclude the energy bars and the release prompt below the hero.
const HERO_AREA := Rect2i(190, 320, 340, 310)
var scene := preload("res://main.tscn").instantiate()
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Special charge visuals need a renderer. Run without --headless.")
		quit(1)
		return
	preload("res://tests/test_game.gd").mount(root, scene)
	scene.set_physics_process(false)
	scene.sound.set_quiet(true)
	# Window activation can clear a held key and pause a live fight on startup.
	for frame in 90:
		await process_frame
		if root.has_focus():
			break
	var game: Combat = scene.game
	await _check_wave_flash(game)
	scene.reset_run()
	_advance(1)
	game.started = true
	game.stage = 3
	game._load_encounter()
	game.hero.pos.x = 360
	game.boss_stun = 3
	await process_frame

	game.energy = Combat.ENERGY_BAR
	_press_i(true)
	_advance(66)
	await _check_charge(1)
	game.energy = 0
	_advance(1)
	_press_i(false)
	_advance(1)
	if scene._special_hold >= 0 or game.super_time >= 0 or game.power_time > 0:
		failures += 1
		printerr("Losing all energy must cancel the hold and its release")

	await _check_power(game)
	game.energy = Combat.MAX_ENERGY
	_press_i(true)
	# Sample 0.2 seconds into each tier, after the short transition shake.
	_advance(12)
	await _check_charge(1)
	_advance(12)
	_check_rise(2)
	_advance(12)
	await _check_charge(2)
	_advance(18)
	_check_rise(3)
	_advance(12)
	await _check_charge(3)
	_press_i(false)
	_advance(1)
	if game.super_kind != "ultimate" or scene._special_hold >= 0:
		failures += 1
		printerr("Releasing I must end the charge and trigger the ultimate")
	print("Special charge visuals: %d failures" % failures)
	quit(int(failures > 0))


func _check_wave_flash(game: Combat) -> void:
	for tick in 150:
		game.step(1.0 / 60, Vector2.RIGHT, false, false, false)
		if not game.enemies.is_empty():
			break
	var foe := game.enemies[0]
	foe.pos = game.hero.pos + Vector2(55, 0)
	foe.hp = 1
	# Freeze the first encounter and compare only the row below the energy bars.
	game.energy = Combat.ENERGY_BAR - 1
	var below := (await _frame()).get_region(POWER_HUD).get_data()
	game.energy = Combat.ENERGY_BAR
	var ready := (await _frame()).get_region(POWER_HUD).get_data()
	_press_i(true)
	var held := (await _frame()).get_region(POWER_HUD).get_data()
	if ready == below or held != below:
		failures += 1
		printerr("The first full bar must show the tap hint until I is held")
	_press_i(false)
	_advance(1)
	_press_key(KEY_J, true)
	_advance(1)
	_press_key(KEY_J, false)
	var remaining := game.power_time
	_advance(30)
	var between := await _frame()
	if game.station.cleared != 1 or remaining <= 0.0 or game.power_time != remaining or not game.enemies.is_empty():
		failures += 1
		printerr("Expected the jab to clear wave one and freeze the power timer")
	game.power_time = 0.0
	var plain := await _frame()
	if between.get_region(HERO_AREA).get_data() != plain.get_region(HERO_AREA).get_data():
		failures += 1
		printerr("The flash must fade between waves even when the power timer stops")


func _check_power(game: Combat) -> void:
	game.energy = Combat.ENERGY_BAR
	# Keep the noodle countdown on the same second across the last two power frames.
	game.noodle_time = 14.9
	game.boss_stun = 10.0
	scene.intro = BossIntro.new(game.stage)
	scene.intro.time = BossIntro.FIGHT
	_press_i(true)
	_press_i(false)
	_advance(1)
	var flash := await _frame()
	if scene._shake() != 0.0 or game.power_time <= 0 or game.super_time >= 0:
		failures += 1
		printerr("A one-bar release must power up without shake or a cinematic")
	# Compare exactly the same pose with and without the effect.
	var remaining := game.power_time
	game.power_time = 0.0
	var base := await _frame()
	game.power_time = remaining
	if flash.get_region(POWER_HUD).get_data() == base.get_region(POWER_HUD).get_data():
		failures += 1
		printerr("The first playable boss tick must show the power timer immediately")
	var cyan := 0
	for y in range(HERO_AREA.position.y, HERO_AREA.end.y):
		for x in range(HERO_AREA.position.x, HERO_AREA.end.x):
			var color := flash.get_pixel(x, y)
			if color.g8 > 170 and color.b8 > color.r8 + 40 and color.g8 > base.get_pixel(x, y).g8 + 40:
				cyan += 1
	print("Power release: %d cyan pixels" % cyan)
	if cyan < 100:
		failures += 1
		printerr("Expected a brief cyan flare around the hero")
	_advance(358)
	var last := await _frame()
	remaining = game.power_time
	game.power_time = 0.0
	var without_power := await _frame()
	game.power_time = remaining
	if last.get_region(POWER_HUD).get_data() == without_power.get_region(POWER_HUD).get_data():
		failures += 1
		printerr("The last boosted tick must still show a timer")
	if last.get_region(HERO_AREA).get_data() != without_power.get_region(HERO_AREA).get_data():
		failures += 1
		printerr("The release flare must fade while the timer is active")
	_advance(1)
	var expired := await _frame()
	if expired.get_region(POWER_HUD).get_data() != without_power.get_region(POWER_HUD).get_data() or game.power_time != 0.0:
		failures += 1
		printerr("The boosted timer must disappear when power expires")


func _check_rise(tier: int) -> void:
	if scene._shake() == 0.0 or scene.game.special_tier(scene._special_hold) != tier:
		failures += 1
		printerr("Expected brief shake on reaching tier %d" % tier)


func _press_i(down: bool) -> void:
	_press_key(KEY_I, down)


func _press_key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _advance(frames: int) -> void:
	for frame in frames:
		scene._physics_process(1.0 / 60)


func _frame() -> Image:
	scene.queue_redraw()
	scene.scenery.queue_redraw()
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _image() -> Image:
	return (await _frame()).get_region(HERO_AREA)


func _check_charge(tier: int) -> void:
	# Render the same simulation tick twice, changing only the hold.
	var held: float = scene._special_hold
	if scene._shake() != 0.0:
		failures += 1
		printerr("Shake continued after tier transition")
	var charged := await _image()
	scene._special_hold = -1.0
	var idle := await _image()
	scene._special_hold = held
	var counts := [0, 0, 0]
	for y in HERO_AREA.size.y:
		for x in HERO_AREA.size.x:
			var color := charged.get_pixel(x, y)
			var base := idle.get_pixel(x, y)
			if absi(color.r8 - base.r8) + absi(color.g8 - base.g8) + absi(color.b8 - base.b8) < 60:
				continue
			if color.g8 >= 170 and color.b8 > color.r8 + 40 and color.g8 > color.r8 + 40:
				counts[0] += 1
			elif color.r8 >= 190 and color.r8 > color.b8 + 70:
				if color.g8 > color.b8 + 60 and color.g8 >= color.r8 - 65:
					counts[1] += 1
				elif color.g8 < color.r8 - 65:
					counts[2] += 1
	print("Tier %d at %.2fs, changed cyan/gold/orange pixels: %s" % [tier, held, counts])
	if counts[tier - 1] < 100 or counts[tier - 1] != counts.max():
		failures += 1
		printerr("Expected a visible tier %d charge around the hero" % tier)
