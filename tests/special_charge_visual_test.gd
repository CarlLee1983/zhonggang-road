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
	_advance(5)
	var bar := Vector2i(game.hero.pos.round()) + Vector2i(12, -173)
	if (await _frame()).get_pixelv(bar).to_rgba32() == scene.MINT.to_rgba32():
		failures += 1
		printerr("A quick tap must not flash the charge badge")
	_advance(1)
	if (await _frame()).get_pixelv(bar).to_rgba32() != scene.MINT.to_rgba32():
		failures += 1
		printerr("The first tier must be legible after 0.10 seconds")
	_advance(60)
	await _check_charge(1)
	game.energy = Combat.TEAM_COST
	await _check_charge(2)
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
	_check_aura(between, plain)


func _cyan_pixels(frame: Image, base: Image, rect: Rect2i) -> int:
	var cyan := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var color := frame.get_pixel(x, y)
			if color.g8 > 170 and color.b8 > color.r8 + 40 and color.g8 > base.get_pixel(x, y).g8 + 40:
				cyan += 1
	return cyan


func _flare_pixels(frame: Image, base: Image) -> int:
	# The opening burst reaches beyond the close currents and their sparks.
	var feet := Vector2i(scene.game.hero.pos.round()) - Vector2i(roundi(scene.camera_x), 0)
	return _cyan_pixels(frame, base, Rect2i(feet + Vector2i(92, -220), Vector2i(40, 220))) \
		+ _cyan_pixels(frame, base, Rect2i(feet - Vector2i(132, 220), Vector2i(40, 220)))


func _check_aura(frame: Image, base: Image) -> void:
	var feet := Vector2i(scene.game.hero.pos.round()) - Vector2i(roundi(scene.camera_x), 0)
	var close := Rect2i(feet - Vector2i(80, 155), Vector2i(160, 145))
	if _cyan_pixels(frame, base, close) < 250 or _flare_pixels(frame, base) > 0:
		failures += 1
		printerr("The outward flash must fade while the close aura remains visible")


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
	var cyan := _cyan_pixels(flash, base, HERO_AREA)
	print("Power release: %d cyan pixels" % cyan)
	if cyan < 100:
		failures += 1
		printerr("Expected a brief cyan flare around the hero")
	_advance(6)
	var burst := await _frame()
	remaining = game.power_time
	game.power_time = 0.0
	var quiet := await _frame()
	game.power_time = remaining
	var feet := Vector2i(game.hero.pos.round())
	if _flare_pixels(burst, quiet) < 10:
		failures += 1
		printerr("Release must expand beyond the steady aura")
	var segments := Rect2i(feet - Vector2i(36, 180), Vector2i(72, 14))
	var meter := Rect2i(21, 147, 190, 4)
	if _cyan_pixels(flash, base, segments) < 200 or _cyan_pixels(flash, base, meter) < 400:
		failures += 1
		printerr("The first playable tick needs both a hero indicator and full HUD meter")
	_advance(173)
	var middle := await _frame()
	var half := _cyan_pixels(middle, base, meter)
	var lit := _cyan_pixels(middle, base, segments)
	if half < 150 or half > 400 or lit < 80 or lit >= 200:
		failures += 1
		printerr("Both indicators must shrink as power runs out")
	_advance(179)
	var last := await _frame()
	remaining = game.power_time
	game.power_time = 0.0
	var without_power := await _frame()
	game.power_time = remaining
	if last.get_region(POWER_HUD).get_data() == without_power.get_region(POWER_HUD).get_data():
		failures += 1
		printerr("The last boosted tick must still show a timer")
	_check_aura(last, without_power)
	if last.get_region(segments).get_data() == without_power.get_region(segments).get_data() \
			or _cyan_pixels(last, without_power, segments) > 0:
		failures += 1
		printerr("The final second must switch the hero indicator away from cyan")
	_advance(1)
	var expired := await _frame()
	if expired.get_region(POWER_HUD).get_data() != without_power.get_region(POWER_HUD).get_data() or game.power_time != 0.0:
		failures += 1
		printerr("The boosted timer must disappear when power expires")
	if _cyan_pixels(expired, without_power, HERO_AREA) > 0 or scene._shake() != 0.0:
		failures += 1
		printerr("Power must expire quietly without a lingering aura")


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
	var feet := Vector2i(scene.game.hero.pos.round()) - Vector2i(roundi(scene.camera_x), 0) - HERO_AREA.position
	var accent: Color = scene.SPECIAL_COLORS[tier - 1]
	# The three rising bars must be countable even with sound off and colors muted.
	var lit := 0
	for i in 3:
		var p := feet + Vector2i(12 + i * 8, -173)
		if charged.get_pixel(p.x, p.y).to_rgba32() == accent.to_rgba32():
			lit += 1
	if lit != tier:
		failures += 1
		printerr("Expected %d lit bars over the hero, found %d" % [tier, lit])
	# Exclude the badge, head and floor. Both flanks should carry the charge.
	var flanks := [0, 0]
	var counts := [0, 0, 0]
	for y in HERO_AREA.size.y:
		for x in HERO_AREA.size.x:
			var color := charged.get_pixel(x, y)
			var base := idle.get_pixel(x, y)
			if absi(color.r8 - base.r8) + absi(color.g8 - base.g8) + absi(color.b8 - base.b8) < 60:
				continue
			var band := 0
			if color.g8 >= 170 and color.b8 > color.r8 + 40 and color.g8 > color.r8 + 40:
				band = 1
			elif color.r8 >= 190 and color.r8 > color.b8 + 70:
				if color.g8 > color.b8 + 60 and color.g8 >= color.r8 - 65:
					band = 2
				elif color.g8 < color.r8 - 65:
					band = 3
			if band > 0:
				counts[band - 1] += 1
			var dx := absi(x - feet.x)
			if band == tier and dx >= 43 and dx < 105 and y > feet.y - 150 and y <= feet.y - 24:
				flanks[int(x > feet.x)] += 1
	print("Tier %d light on each flank: %s, bars: %d" % [tier, flanks, lit])
	if flanks.min() < 1000:
		failures += 1
		printerr("Expected a continuous tier %d glow on both sides of the body" % tier)
	print("Tier %d at %.2fs, changed cyan/gold/orange pixels: %s" % [tier, held, counts])
	if counts[tier - 1] < 100 or counts[tier - 1] != counts.max():
		failures += 1
		printerr("Expected a visible tier %d charge around the hero" % tier)
