extends SceneTree

const Combat = preload("res://combat.gd")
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
	if scene._special_hold >= 0 or game.super_time >= 0:
		failures += 1
		printerr("Losing all energy must cancel the hold and its release")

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


func _check_rise(tier: int) -> void:
	if scene._shake() == 0.0 or scene.game.special_tier(scene._special_hold) != tier:
		failures += 1
		printerr("Expected brief shake on reaching tier %d" % tier)


func _press_i(down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_I
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _advance(frames: int) -> void:
	for frame in frames:
		scene._physics_process(1.0 / 60)


func _image() -> Image:
	scene.queue_redraw()
	scene.scenery.queue_redraw()
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_region(HERO_AREA)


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
