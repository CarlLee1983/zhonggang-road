extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FEET := Vector2i(764, 600)
# Stop, wave, move and contact cel in the approved right-facing sheets.
const CASES := {
	"driver": [0, 9, "dash", 10],
	"commuter": [0, 4, "dash", 3],
	"tourist": [0, 3, "melee", 3],
	"dancer": [1, 5, "dash", 4],
	"chef": [4, 3, "heavy", 4],
	"ghost": [4, 3, "mummy", 3],
	"midnight": [4, 5, "mummy", 5],
	"general": [Station.MUSEUM_PLAZA_STOP, 5, "container", 5],
}
var scene := preload("res://main.tscn").instantiate()
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Old city visuals need a renderer. Run without --headless.")
		quit(1)
		return
	preload("res://tests/test_game.gd").mount(root, scene)
	scene.set_physics_process(false)
	for id: String in CASES:
		await _check_actor(id)
	await _check_bouncers()
	await _check_old_city_polish()
	await _check_porter()
	await _check_guardians()
	await _check_guardian_followup()
	await _check_clockmaker()
	await _check_plaza_leader()
	await _check_night_boss()
	await _check_events()
	await _check_exhibit()
	await _check_clock_overlap()
	await _check_midnight_hud()
	await _check_street_warnings()
	await _check_traffic()
	print("Old city visuals: %d actors, %d failures" % [CASES.size() + 4, failures])
	quit(int(failures > 0))


func _check_actor(id: String) -> void:
	var sample: Array = CASES[id]
	var game := Combat.new()
	scene.game = game
	game.started = true
	game.stage = sample[0]
	game.station = Station.new(game.stage)
	game.station.cleared = sample[1] - 1
	game.station.active = true
	game.station.enemy_limit = 1  # Isolate this actor when the warning resolves.
	scene.camera_x = Station.camera_target(game.station.waves[game.station.cleared].at, game.station.world_right)
	game.station.arena_left = scene.camera_x
	var offset := Vector2(scene.camera_x, 0)
	game.hero.pos = offset + Vector2(516, FEET.y)
	var kind := 2 if id in ["chef", "general"] else 1
	var foe := Combat.Fighter.new(offset + Vector2(FEET), 90, kind, -1, sample[2])
	foe.old_city = id
	game.enemies.append(foe)
	if id == "driver":
		var cart := Combat.Fighter.new(Vector2(960, 600), 96, Station.CART_KIND, -1)
		game.enemies.append(cart)
		var warned: bool = scene._old_city_notice().contains("小心來車")
		game.enemies.erase(cart)
		if not warned or scene._old_city_notice() != "白牌車阿財":
			failures += 1
			printerr("Driver warning must end when the cart is destroyed")
	_check_frame(await _image(), foe, 0)
	foe.pose = "warn"
	foe.street_move = sample[2]
	foe._pose_time = 0.04
	_check_frame(await _image(id + "-warn"), foe, sample[3] - 1)
	foe._visible_time = Station.ENTRY_PROTECTION
	game.step(0.05, Vector2.ZERO, false, false, false, scene.camera_x)
	_check_frame(await _image(id + "-attack"), foe, sample[3])
	foe.facing = 1
	_check_frame(await _image(), foe, sample[3])


func _image(label := "") -> Image:
	# A second game window can trigger the pause menu before drawing.
	for attempt in 2:
		scene.paused = false
		scene.scenery.queue_redraw()
		scene.queue_redraw()
		await RenderingServer.frame_post_draw
		if not scene.paused:
			break
	var image := root.get_texture().get_image()
	var args := OS.get_cmdline_user_args()
	if label and not args.is_empty() and image.save_png(args[0].path_join(label + ".png")) != OK:
		failures += 1
	return image


func _check_frame(image: Image, foe: Combat.Fighter, frame: int, feet := FEET, sheet := "", tint := Color.WHITE) -> void:
	if sheet.is_empty():
		sheet = "station_driver" if foe.old_city == "driver" else foe.old_city
	var texture: Texture2D = load("res://assets/characters/%s.png" % sheet)
	var height := 192 if sheet in ["station_driver", "plaza_bouncer", "plaza_kingpin"] else 208
	var region := Rect2i(frame % 4 * 256, floori(frame / 4.0) * height, 256, height)
	var expected := texture.get_image().get_region(region)
	if foe.facing < 0:
		expected.flip_x()
	var matches := 0
	var samples := 0
	for y in range(0, height, 3):
		for x in range(0, 256, 3):
			var pixel := expected.get_pixel(x, y)
			if pixel.a < 0.98:
				continue
			pixel *= tint
			samples += 1
			var actual := image.get_pixel(feet.x + x - 128, feet.y + y - height)
			if abs(pixel.r8 - actual.r8) + abs(pixel.g8 - actual.g8) + abs(pixel.b8 - actual.b8) <= 12:
				matches += 1
	if samples < 300 or matches < samples * 0.75:
		failures += 1
		printerr("%s %s frame %d: %d/%d matching pixels" % [sheet, foe.pose, frame, matches, samples])


func _check_bouncers() -> void:
	const FRAME := 1.0 / 60.0
	var game := Combat.new()
	scene.game = game
	game.started = true
	game.stage = 1
	game._street_roll = 0
	game._load_encounter()
	scene._reset_presentation()
	scene.wait_for_release = false
	game.station.cleared = 1
	game.hero.pos.x = game.station.waves[1].at
	game.hero.invuln = 20.0
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	game.cargo_pos = Vector2.ZERO
	scene.camera_x = Station.camera_target(game.hero.pos.x, game.station.world_right)
	var foe0 := game.enemies[0]
	var start0 := foe0.pos
	if foe0.pose != "entry":
		failures += 1
		printerr("First plaza bouncer must start in entry pose")
		return
	var offset := Vector2i(int(roundf(scene.camera_x)), 0)
	for sample in [[0, 0], [7, 1], [12, 2]]:
		while sample[0] > 0 and roundi(scene.elapsed * 60.0) < sample[0]:
			game.step(FRAME, Vector2.ZERO, false, false, false, scene.camera_x)
			scene.elapsed += FRAME
		if foe0.pos != start0:
			failures += 1
			printerr("Bouncer 0 must stay put while rising from chair")
		var image := await _image("chairs-" + str(sample[1]))
		_check_frame(image, foe0, sample[1], Vector2i(foe0.pos.round()) - offset, "plaza_bouncer")
	for tick in 18:
		game.step(FRAME, Vector2.ZERO, false, false, false, scene.camera_x)
		scene.elapsed += FRAME
	if foe0.pose != "walk" or foe0.pos == start0:
		failures += 1
		printerr("Bouncer 0 must transition to walking after rising")
	var walk_frame: int = preload("res://plaza_bouncer_view.gd").WALK[posmod(floori(scene.elapsed * 9.0), 4)]
	_check_frame(await _image("chairs-walk"), foe0, walk_frame, Vector2i(foe0.pos.round()) - offset, "plaza_bouncer")
	for tick in 60:
		game.step(FRAME, Vector2.ZERO, false, false, false, scene.camera_x)
		scene.elapsed += FRAME
		if game.enemies.size() >= 2:
			break
	if game.enemies.size() < 2 or game.enemies[1].pose != "entry":
		failures += 1
		printerr("Second bouncer must enter independently in entry pose")
		return
	var foe1 := game.enemies[1]
	var start1 := foe1.pos
	for tick in 7:
		game.step(FRAME, Vector2.ZERO, false, false, false, scene.camera_x)
		scene.elapsed += FRAME
	if foe1.pos != start1:
		failures += 1
		printerr("Bouncer 1 must stay put while rising from chair")
	var pair_img := await _image("chairs-second")
	_check_frame(pair_img, foe1, 1, Vector2i(foe1.pos.round()) - offset, "plaza_bouncer")
	var walk0: int = preload("res://plaza_bouncer_view.gd").WALK[posmod(floori(scene.elapsed * 9.0), 4)]
	_check_frame(pair_img, foe0, walk0, Vector2i(foe0.pos.round()) - offset, "plaza_bouncer")
	# Interrupting a bouncer mid-entry switches immediately to hurt at his actual position.
	game.hero.pos = foe1.pos - Vector2(70, 0)
	game.hero.facing = 1
	game.step(FRAME, Vector2.ZERO, true, false, false, scene.camera_x)
	scene.elapsed += FRAME
	if foe1.pose != "hurt" or absf(foe1.pos.x - start1.x) > 12.0:
		failures += 1
		printerr("Interrupting bouncer entry must hurt in place without teleporting")
	_check_frame(await _image("chairs-interrupt"), foe1, 10, Vector2i(foe1.pos.round()) - offset, "plaza_bouncer", Color("ffb9a2"))
	# Verify tell, strike, and recovery poses.
	foe0.pose = "warn"
	foe0.street_move = "melee"
	foe0._pose_time = 0.2
	_check_frame(await _image("chairs-warn"), foe0, 7, Vector2i(foe0.pos.round()) - offset, "plaza_bouncer")
	foe0.pose = "punch"
	foe0._pose_time = 0.18
	_check_frame(await _image("chairs-punch"), foe0, 8, Vector2i(foe0.pos.round()) - offset, "plaza_bouncer")
	foe0.pose = "idle"
	foe0._recovery = 0.6
	_check_frame(await _image("chairs-recover"), foe0, 3, Vector2i(foe0.pos.round()) - offset, "plaza_bouncer")
	scene._reset_presentation()


func _check_old_city_polish() -> void:
	# 1. Kingpin does not freeze on frame 0 when newly visible while walking.
	var game := Combat.new()
	scene.game = game
	scene.camera_x = 0.0
	game.started = true
	game.stage = 1
	game._load_encounter()
	scene._reset_presentation()
	game.station.active = true
	var kingpin := Combat.Fighter.new(Vector2(FEET), 180, 2, -1, "kingpin")
	kingpin.pose = "walk"
	kingpin._visible_time = 0.05
	game.enemies.append(kingpin)
	scene.elapsed = 0.15
	var kingpin_walk: int = preload("res://plaza_kingpin_view.gd").WALK[posmod(floori(scene.elapsed * 8.0), 4)]
	_check_frame(await _image("kingpin-walk"), kingpin, kingpin_walk, FEET, "plaza_kingpin")

	# 2. Station driver does not play dash brake immediately on spawn when street_move is empty.
	game = Combat.new()
	scene.game = game
	scene.camera_x = 0.0
	game.started = true
	game.stage = 0
	game._load_encounter()
	scene._reset_presentation()
	game.station.active = true
	var driver := Combat.Fighter.new(Vector2(FEET), 108, 1, -1, "dash")
	driver.pose = "walk"
	driver._recovery = 1.1
	driver.street_move = ""
	game.enemies.append(driver)
	scene.elapsed = 0.10
	var driver_walk := 4 + posmod(floori(scene.elapsed * 12.0), 4)
	_check_frame(await _image("driver-walk"), driver, driver_walk, FEET, "station_driver")

	# 3. Night stall guardian: walk, hurt, stationary wheel on cart warn, knocked_down chef, rear defeat origin.
	game = Combat.new()
	scene.game = game
	scene.camera_x = 0.0
	game.started = true
	game.stage = 4
	game._load_encounter()
	scene._reset_presentation()
	game.station.cleared = 11
	game.station.active = true
	var stall := Combat.Fighter.new(Vector2(FEET), 320, Station.STALL_KIND, -1, "stall")
	stall.guardian = true
	game.enemies.append(stall)
	var chef_area := Rect2i(FEET.x + 85 - 50, FEET.y - 160, 100, 160)
	var wheel_area := Rect2i(FEET.x - 40, FEET.y - 45, 80, 45)
	stall.pose = "walk"
	scene.elapsed = 0.0
	var walk_a := (await _image()).get_region(chef_area)
	scene.elapsed = 0.10
	var walk_b := (await _image()).get_region(chef_area)
	if walk_a.get_data() == walk_b.get_data():
		failures += 1
		printerr("Night stall guardian chef must animate while walking")
	stall.pose = "idle"
	var stall_idle := (await _image()).get_region(chef_area)
	stall.pose = "hurt"
	var stall_hurt := (await _image()).get_region(chef_area)
	if stall_idle.get_data() == stall_hurt.get_data():
		failures += 1
		printerr("Night stall guardian chef must show hurt pose")
	stall.pose = "warn"
	stall.street_move = "cart"
	stall._pose_time = 0.3
	scene.elapsed = 0.0
	var warn_wheel_a := (await _image()).get_region(wheel_area)
	scene.elapsed = 0.12
	var warn_wheel_b := (await _image()).get_region(wheel_area)
	if warn_wheel_a.get_data() != warn_wheel_b.get_data():
		failures += 1
		printerr("Night stall cart wheel must not spin during windup")
	stall.pose = "knocked_down"
	stall._pose_time = 0.25
	var down_img := await _image()
	stall.guardian = false
	var down_no_chef := await _image()
	if down_img.get_region(chef_area).get_data() == down_no_chef.get_region(chef_area).get_data():
		failures += 1
		printerr("Night stall guardian must keep driver visible during knockdown")
	game.enemies.clear()
	scene.station_view.defeat(Vector2(FEET), Station.STALL_KIND, -1, "", false, 4, 0, "", false, 0.0, true, -1)
	scene.station_view.tick(0.01)
	var rear_defeat := await _image()
	scene.station_view.reset()
	var empty_scene := await _image()
	if rear_defeat.get_region(chef_area).get_data() == empty_scene.get_region(chef_area).get_data():
		failures += 1
		printerr("Night stall guardian rear defeat must start at driver's side behind cart")

	# 4. Y-axis sorting for cargo and clockwork puppet + puppet hurt tint + guardian armor sparks.
	game = Combat.new()
	scene.game = game
	scene.camera_x = 0.0
	game.started = true
	game.stage = 1
	game._load_encounter()
	scene._reset_presentation()
	game.station.active = true
	game.cargo_pos = Vector2(FEET)
	game.cargo_has_top = true
	var mover := Combat.Fighter.new(Vector2(FEET.x, 565), 74, 2, -1, "heavy")
	game.enemies.append(mover)
	var box_region := Rect2i(FEET.x - 45, FEET.y - 75, 90, 75)
	var behind_box := (await _image()).get_region(box_region)
	mover.pos.y = 635
	var front_box := (await _image()).get_region(box_region)
	if behind_box.get_data() == front_box.get_data():
		failures += 1
		printerr("Cargo box must sort by Y against fighters")

	game.cargo_pos = Vector2.ZERO
	game.stage = Station.MUSEUM_PLAZA_STOP
	game._load_encounter()
	scene._reset_presentation()
	game.station.active = true
	game.street_events.puppet = Vector2(FEET)
	game.street_events.puppet_hp = 24
	mover.pos = Vector2(FEET.x, 565)
	game.enemies.append(mover)
	var puppet_region := Rect2i(FEET.x - 50, FEET.y - 135, 100, 135)
	var behind_puppet := (await _image()).get_region(puppet_region)
	mover.pos.y = 635
	var front_puppet := (await _image()).get_region(puppet_region)
	if behind_puppet.get_data() == front_puppet.get_data():
		failures += 1
		printerr("Clockwork puppet must sort by Y against fighters")
	game.enemies.clear()
	var calm_puppet := (await _image()).get_region(puppet_region)
	game.street_events.puppet_hurt = 0.16
	var hurt_puppet := (await _image()).get_region(puppet_region)
	if calm_puppet.get_data() == hurt_puppet.get_data():
		failures += 1
		printerr("Clockwork puppet must react visually when hurt")

	game = Combat.new()
	scene.game = game
	scene.camera_x = 0.0
	game.started = true
	game.stage = 1
	game._load_encounter()
	scene._reset_presentation()
	game.station.cleared = 11
	game.station.active = true
	var boss := Combat.Fighter.new(Vector2(FEET), 300, 1, -1, "dash")
	boss.old_city = "dancer"
	boss.guardian = true
	boss.pose = "entry"
	game.enemies.append(boss)
	var spark_region := Rect2i(FEET.x + 22 - 36, FEET.y - 80 - 36, 72, 72)
	var entry_sparks := _blue_pixels((await _image()).get_region(spark_region))
	boss.pose = "warn"
	boss.street_move = "rhythm"
	boss._pose_time = 0.24
	var warn_sparks := _blue_pixels((await _image()).get_region(spark_region))
	if warn_sparks <= entry_sparks + 20:
		failures += 1
		printerr("Guardian must show armor sparks during warn (%d vs %d)" % [warn_sparks, entry_sparks])
	scene._reset_presentation()


func _blue_pixels(img: Image) -> int:
	var count := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.b8 > c.r8 + 40 and c.g8 > 140:
				count += 1
	return count


func _check_porter() -> void:
	var game := Combat.new()
	scene.game = game
	game.started = true
	game.station.cleared = 11
	game.hero.pos.x = game.station.waves[11].at
	game.step(1.0 / 60.0, Vector2.RIGHT, false, false, false)
	var foe := game.enemies[0]
	scene.camera_x = game.station.arena_left
	foe.pos = Vector2(FEET) + Vector2(scene.camera_x, 0)
	game.hero.pos = foe.pos - Vector2(390, 0)
	var sheet := preload("res://assets/characters/station_porter.png").get_image()
	var intro := await _image("porter-entry")
	_check_porter_cel(intro, sheet, Rect2i(0, 0, 440, 402), 91, -1)
	foe.pose = "warn"
	foe.street_move = "cart"
	foe._pose_time = 0.04
	var warning := await _image("porter-warn")
	_check_porter_cel(warning, sheet, Rect2i(440, 0, 425, 402), 72, -1)
	var road := Rect2i(505, 585, 150, 31)
	if intro.get_region(road).get_data() != warning.get_region(road).get_data():
		failures += 1
		printerr("Porter must leave the street clear")
	foe.pose = "charge"
	foe._pose_time = Station.CART_CHARGE_TIME
	_check_porter_cel(await _image("porter-charge"), sheet, Rect2i(865, 0, 445, 402), 76, -1)
	foe.facing = 1
	foe.rush_return = true
	foe._pose_time -= 0.10
	_check_porter_cel(await _image("porter-return"), sheet, Rect2i(1310, 0, 464, 402), 94, 1)

	foe.facing = -1
	foe.pose = "warn"
	foe.street_move = "loader"
	foe._visible_time = Station.ENTRY_PROTECTION
	foe._pose_time = Station.BOX_WARN
	_check_porter_cel(await _image("porter-pickup"), sheet, Rect2i(0, 444, 440, 400), 91, -1)
	foe._pose_time = 0.2
	_check_porter_cel(await _image("porter-lift"), sheet, Rect2i(440, 444, 425, 400), 72, -1)
	for shot in 3:
		foe._pose_time = 0.04
		_check_porter_cel(await _image("porter-throw%d" % shot), sheet, Rect2i(865, 444, 445, 400), 76, -1)
		game.step(0.05, Vector2.ZERO, false, false, false, scene.camera_x)
		_check_porter_cel(await _image("porter-release%d" % shot), sheet, Rect2i(1310, 444, 464, 400), 94, -1)

	game.station.projectiles.clear()
	var fall := preload("res://assets/characters/station_porter_fall.png").get_image()
	foe.pose = "hurt"
	_check_porter_cel(await _image("porter-hurt"), fall, Rect2i(161, 82, 438, 366), 69.25, -1, 0.51)
	foe.pose = "launched"
	foe._pose_time = Combat.SPIN_DOWN_TIME - Combat.SPIN_LAUNCH_DELAY - Combat.SPIN_FLIGHT_TIME * 0.5
	_check_porter_cel(await _image("porter-launch"), fall, Rect2i(816, 80, 581, 368), 91.86, -1, 0.51, 96)
	foe.pose = "knocked_down"
	_check_porter_cel(await _image("porter-down"), fall, Rect2i(751, 717, 763, 235), 120.63, -1, 0.51)
	foe.hp = 1
	foe.pose = "warn"
	foe.street_move = "cart"
	foe._pose_time = 0.18
	var arena_camera: float = scene.camera_x
	game.hero.pos = foe.pos - Vector2(80, 0)
	scene.buffered.punch = 0.1
	scene._play_frame(1.0 / 60.0)
	scene.impact = 0.0
	game.hero.pos.x -= 300
	var before := await _before_contact(3, arena_camera, "porter-before")
	_check_porter_cel(before, sheet, Rect2i(440, 0, 425, 402), 72, -1)
	var impact := await _image("porter-contact")
	_check_porter_cel(impact, fall, Rect2i(161, 82, 438, 366), 69.25, -1, 0.51)
	if before.get_pixel(884, 71).to_rgba32() != scene.GOLD.to_rgba32() \
			or impact.get_pixel(884, 71).to_rgba32() != scene.MINT.to_rgba32() \
			or before.get_pixel(1080, 180).r8 < 90 or impact.get_pixel(1080, 180).r8 > 65 \
			or before.get_pixel(512, 104).r8 < 90 or impact.get_pixel(512, 104).r8 > 65:
		failures += 1
		printerr("The final bar, exit arrow and reward must wait for contact")
	scene.station_view.tick(0.13)
	_check_porter_cel(await _image("porter-fall"), fall, Rect2i(816, 80, 581, 368), 91.86, -1, 0.51)
	scene.station_view.tick(0.22)
	_check_porter_cel(await _image("porter-flip"), fall, Rect2i(39, 572, 626, 345), 98.97, -1, 0.51)
	scene.station_view.tick(0.20)
	_check_porter_cel(await _image("porter-defeat"), fall, Rect2i(751, 717, 763, 235), 120.63, -1, 0.51)
	scene.station_view.reset()


func _check_porter_cel(image: Image, sheet: Image, crop: Rect2i, front: float, facing: int, scale := 0.58, lift := 0) -> void:
	var expected := sheet.get_region(crop)
	var size := Vector2(crop.size) * scale
	var matches := 0
	var samples := 0
	for y in range(-floori(size.y), 0, 3):
		for x in range(ceili(front - size.x), floori(front), 3):
			var u := floori((x + 0.5 - front + size.x) / scale)
			var v := floori((y + 0.5 + size.y) / scale)
			if u < 0 or u >= crop.size.x:
				continue
			var pixel := expected.get_pixel(u, v)
			if pixel.a < 0.98:
				continue
			samples += 1
			var actual := image.get_pixel(FEET.x + (x if facing > 0 else -x - 1), FEET.y + y - lift)
			if abs(pixel.r8 - actual.r8) + abs(pixel.g8 - actual.g8) + abs(pixel.b8 - actual.b8) <= 12:
				matches += 1
	if samples < 300 or matches < samples * 0.75:
		failures += 1
		printerr("Porter %s: %d/%d matching pixels" % [crop, matches, samples])


func _check_midnight_hud() -> void:
	var game := Combat.new()
	scene.game = game
	game.started = true
	game.stage = Station.SOGO_STOP
	game._load_encounter()
	game.station.resume_segment(9, 0)
	game.hero.pos = Vector2(game.station.waves[9].at, 600)
	scene.camera_x = Station.camera_target(game.hero.pos.x, game.station.world_right)
	for frame in 50:
		game.step(1.0 / 60.0, Vector2.ZERO, false, false, false, scene.camera_x)
	game.energy = Combat.TEAM_COST
	if not game.station.midnight or game.enemies.is_empty() or not game.enemies[0].mirror_active or not game.call_team():
		failures += 1
		printerr("Expected team special during a mirror warning")
		return
	# The 36px gold team title extends above the 22px warning's lettering.
	var image := await _image("midnight-team")
	var gold := 0
	for y in range(184, 192):
		for x in range(548, 732):
			if image.get_pixel(x, y).to_rgba32() == scene.GOLD.to_rgba32():
				gold += 1
	if gold < 100:
		failures += 1
		printerr("Street hint obscures the special title (gold pixels: %d)" % gold)


func _check_street_warnings() -> void:
	for sample in [[10, "guard", "shoulder"], [10, "pom", "pounce"], [13, "ghost_driver", "dash"]]:
		var game := Combat.new()
		scene.game = game
		scene.camera_x = 0.0
		game.started = true
		game.stage = sample[0]
		game._load_encounter()
		game.station.active = true
		var foe := Combat.Fighter.new(Vector2(FEET), 90, 1, -1, sample[2])
		foe.old_city = sample[1]
		game.enemies.append(foe)
		var idle := await _image()
		foe.pose = "warn"
		foe.street_move = sample[2]
		foe._pose_time = 0.1
		var warning := await _image()
		var road := Rect2i(605, 583, 40, 35)
		var actor := Rect2i(710, 465, 110, 135)
		if idle.get_region(road).get_data() != warning.get_region(road).get_data() \
				or idle.get_region(actor).get_data() == warning.get_region(actor).get_data():
			failures += 1
			printerr(sample[1], " must telegraph on the actor and leave the street clear")


func _check_traffic() -> void:
	var game := Combat.new()
	scene.game = game
	scene.camera_x = 0.0
	game.started = true
	game.stage = Combat.Traffic.STAGE
	game._load_encounter(false, true)
	var road := Rect2i(420, 530, 124, 145)
	var first := await _image()
	game.traffic.cars[0].pos.x = -200.0
	game.traffic.cars[0].moving = true
	game.traffic.passed = 1
	var second := await _image()
	if first.get_region(road).get_data() != second.get_region(road).get_data():
		failures += 1
		printerr("Traffic switching lanes must leave the road clear")

func _check_guardians() -> void:
	for sample in [[1, "rhythm", "sonic"], [4, "cart", "flip"], [28, "gears", "summon"]]:
		var game := Combat.new()
		scene.game = game
		game.started = true
		game.stage = sample[0]
		game._load_encounter()
		scene._reset_presentation()
		scene.wait_for_release = false
		game.station.cleared = 11
		game.hero.pos.x = game.station.waves[11].at
		game.step(1.0 / 60, Vector2.RIGHT, false, false, false)
		scene.camera_x = game.station.arena_left
		var foe := game.enemies[0]
		foe.pos = Vector2(FEET) + Vector2(scene.camera_x, 0)
		game.hero.pos = foe.pos - Vector2(390, 0)
		var entry := await _image(str(game.stage) + "-entry")
		foe.hp = 1
		foe.pose = "warn"
		foe._pose_time = 0.24
		foe.street_move = sample[1]
		var first := await _image(sample[1])
		foe.street_move = sample[2]
		var second := await _image(sample[2])
		var body := Rect2i(640, 395, 240, 205)
		var road := Rect2i(478, 575, 110, 45)
		var bar := Rect2i(585, 136, 240, 10)
		if first.get_region(body).get_data() == second.get_region(body).get_data() \
				or first.get_region(road).get_data() != entry.get_region(road).get_data() \
				or second.get_region(road).get_data() != entry.get_region(road).get_data() \
				or first.get_region(bar).get_data() == entry.get_region(bar).get_data():
			failures += 1
			printerr("Guardian needs a dedicated health bar, distinct tells and clear ground at ", game.stage)
		for i in [1, 2]:
			foe.pose = "warn"
			foe.street_move = sample[i]
			foe._pose_time = 0.01
			foe._visible_time = Station.ENTRY_PROTECTION
			game.step(0.02, Vector2.ZERO, false, false, false, scene.camera_x)
			var strike := await _image(sample[i] + "-strike")
			var warning := first if i == 1 else second
			if strike.get_region(body).get_data() == warning.get_region(body).get_data():
				failures += 1
				printerr("Guardian holds warning through impact for ", sample[i])
		foe.pose = "idle"
		game.street_events.puppet = Vector2.ZERO
		game.street_events.hint = ""
		var recovery := await _image(str(game.stage) + "-recover")
		if recovery.get_region(body).get_data() == second.get_region(body).get_data():
			failures += 1
			printerr("Guardian must recover at ", game.stage)
		# Walk crosses a cel boundary on this physics step. Hold the last visible cel.
		foe.pose = "walk"
		scene.elapsed = 0.192 if game.stage == 4 else 0.108
		# Leave enough of the wide cart visible for atlas sampling behind the hero.
		game.hero.pos = foe.pos - Vector2(112 if game.stage == 4 else 80, 16 if game.stage == 1 else 0)
		var arena_camera: float = scene.camera_x
		scene.buffered.punch = 0.1
		scene._play_frame(1.0 / 60.0)
		scene.impact = 0.0
		var before := await _before_contact(3, arena_camera, str(game.stage) + "-punch-before")
		if game.stage == 1:
			# His feet are closer to the camera. The incoming fist must stay behind his body.
			_check_atlas(before, preload("res://assets/characters/plaza_leader.png").get_image(),
					4, -1, FEET, Vector2i(288, 224), 220, 0.98)
			_check_leader_cel(await _image("leader-punch-contact"),
					preload("res://assets/characters/plaza_leader_fall.png").get_image(), 0, -1)
		elif game.stage == 4:
			_check_atlas(before, preload("res://assets/characters/night_boss.png").get_image(),
					3, -1, FEET, Vector2i(352, 240), 234)
			_check_atlas(await _image("night-punch-contact"),
					preload("res://assets/characters/night_boss_fall.png").get_image(), 0, -1,
					FEET, Vector2i(352, 240), 234)
			game.hero.pos.x -= 300
		else:
			_check_atlas(before, preload("res://assets/characters/clockmaker.png").get_image(),
					4, -1, FEET, Vector2i(352, 240), 232)
			_check_atlas(await _image("clock-punch-contact"),
					preload("res://assets/characters/clockmaker_fall.png").get_image(), 0, -1,
					FEET, Vector2i(352, 240), 232)
			game.hero.pos.x -= 300
		scene.station_view.tick(0.47)
		var fallen := await _image(str(game.stage) + "-fall")
		scene.station_view.tick(1.0)
		var clear := await _image(str(game.stage) + "-clear")
		var ground := Rect2i(770, 505, 295, 110)
		if game.state != "clear" or fallen.get_region(ground).get_data() == clear.get_region(ground).get_data():
			failures += 1
			printerr("Guardian must land before leaving at ", game.stage)
		scene.station_view.reset()


func _check_guardian_followup() -> void:
	for stage in [0, 1, 4, Station.MUSEUM_PLAZA_STOP]:
		var game := Combat.new()
		scene.game = game
		game.started = true
		game.stage = stage
		game._load_encounter()
		scene._reset_presentation()
		scene.wait_for_release = false
		game.station.cleared = 11
		game.hero.pos.x = game.station.waves[11].at
		game.step(1.0 / 60, Vector2.RIGHT, false, false, false)
		var arena := game.station.arena_left
		scene.camera_x = arena
		var foe := game.enemies[0]
		foe.pos = Vector2(FEET) + Vector2(arena - 120, 0)
		foe.hp = Combat.TEAM_DAMAGE + 1
		foe.facing = 1
		game.hero.pos = foe.pos - Vector2(10, 16)
		game.energy = Combat.TEAM_COST
		game.call_team()
		game.step(Combat.TEAM_DURATION, Vector2.ZERO, false, false, false, arena)
		if foe.pose != "knocked_down" or foe.hp != 1:
			failures += 1
			printerr("Team attack must leave a vulnerable guardian at ", stage)
			continue
		var down := await _image()
		scene.buffered.punch = 0.1
		scene._play_frame(1.0 / 60.0)
		scene.impact = 0.0
		var held := await _before_contact(3, arena, str(stage) + "-down-before")
		# Both cart drivers land to the right of the wheels. Avoid sampling road through the spokes.
		var area := Rect2i(FEET + Vector2i(75 if stage in [0, 4] else -36, -65), Vector2i(85, 52))
		if stage == 4:
			var sheet := preload("res://assets/characters/night_boss_fall.png").get_image()
			for image: Image in [down, held]:
				_check_atlas(image, sheet, 2, -1, FEET, Vector2i(352, 240), 234, 0.95)
		if game.state != "clear" or down.get_region(area).get_data() != held.get_region(area).get_data():
			failures += 1
			printerr("Lethal follow-up must keep the grounded guardian until contact at ", stage)
		scene.station_view.reset()
	await _check_porter_ultimate()


func _check_porter_ultimate() -> void:
	var game := Combat.new()
	scene.game = game
	game.started = true
	scene._reset_presentation()
	scene.wait_for_release = false
	game.station.cleared = 11
	game.hero.pos.x = game.station.waves[11].at
	game.step(1.0 / 60, Vector2.RIGHT, false, false, false)
	var arena := game.station.arena_left
	scene.camera_x = arena
	var foe := game.enemies[0]
	foe.pos = Vector2(FEET) + Vector2(arena + 120, 0)
	foe.hp = Combat.ULTIMATE_DAMAGE + 1
	game.hero.pos = foe.pos + Vector2(40, 0)
	game.energy = Combat.MAX_ENERGY
	game.use_special(1.0, Vector2.LEFT, -1)
	game.step(game.super_duration(), Vector2.ZERO, false, false, false, arena)
	if foe.pose != "knocked_down" or foe.hp != 1:
		failures += 1
		printerr("Ultimate must leave the porter on the ground")
		return
	game.hero.pos = foe.pos + Vector2(85, -16)
	game.hero.facing = -1
	var sheet := preload("res://assets/characters/station_porter_fall.png").get_image()
	var crop := Rect2i(751, 717, 763, 235)
	_check_porter_cel(await _image("porter-ultimate"), sheet, crop, 120.63, 1, 0.51)
	scene.buffered.punch = 0.1
	scene._play_frame(1.0 / 60)
	scene.impact = 0.0
	var held := await _before_contact(3, arena, "porter-ultimate-before")
	_check_porter_cel(held, sheet, crop, 120.63, 1, 0.51)
	if game.state != "clear":
		failures += 1
		printerr("Punch from the right must finish the porter")
	scene.station_view.reset()


func _before_contact(ticks: int, camera: float, label: String) -> Image:
	for tick in ticks - 1:
		scene._play_frame(1.0 / 60.0)
	scene.camera_x = camera
	var before := await _image(label)
	scene._play_frame(1.0 / 60.0)
	scene.camera_x = camera
	return before


func _check_clockmaker() -> void:
	var game := Combat.new()
	scene.game = game
	game.started = true
	game.stage = 28
	game._load_encounter()
	scene._reset_presentation()
	scene.wait_for_release = false
	game.station.cleared = 11
	game.hero.pos.x = game.station.waves[11].at
	game.step(1.0 / 60.0, Vector2.RIGHT, false, false, false)
	var arena := game.station.arena_left
	scene.camera_x = arena
	var foe := game.enemies[0]
	foe.pos = Vector2(FEET) + Vector2(arena, 0)
	game.hero.pos = foe.pos - Vector2(390, 0)
	var sheet := preload("res://assets/characters/clockmaker.png").get_image()
	var fall := preload("res://assets/characters/clockmaker_fall.png").get_image()
	var cell := Vector2i(352, 240)
	for sample in [["entry", "", 0.68, 0], ["entry", "", 0.2, 1], ["idle", "", 0, 2],
			["walk", "", 0, 4], ["warn", "gears", 0.65, 8], ["warn", "gears", 0.24, 9],
			["punch", "gears", 0.1, 10], ["punch", "gear_finish", 0.1, 11],
			["warn", "summon", 0.65, 12], ["warn", "summon", 0.24, 13],
			["broadcast", "summon", 0.42, 14], ["hurt", "", 0.1, 15]]:
		foe.pose = sample[0]
		foe.street_move = sample[1]
		foe._pose_time = sample[2]
		scene.elapsed = 0.0
		_check_atlas(await _image("clock-%d" % sample[3]), sheet, sample[3], -1, FEET, cell, 232)
	foe.pose = "knocked_down"
	_check_atlas(await _image("clock-knockdown"), fall, 2, -1, FEET, cell, 232)
	foe.pose = "idle"
	foe.hp = 1
	game.hero.pos = foe.pos - Vector2(80, 0)
	scene.elapsed = 0.0
	scene.buffered.kick = 0.1
	scene._play_frame(1.0 / 60.0)
	scene.impact = 0.0
	scene.camera_x = arena
	var before_kick := await _before_contact(6, arena, "clock-kick-before")
	_check_atlas(before_kick, sheet, 2, -1, FEET, cell, 232)
	_check_atlas(await _image("clock-kick-contact"), fall, 0, -1, FEET, cell, 232)
	game.hero.pos.x -= 300
	for i in 3:
		scene.station_view.tick(0.17)
		_check_atlas(await _image("clock-fall-%d" % i), fall, i + 1, -1,
				FEET + [Vector2i(20, -17), Vector2i(40, 0), Vector2i(40, 0)][i], cell, 232)
	scene.station_view.reset()
	for away in [-1, 1]:
		var x := 70 if away < 0 else 1210
		scene.station_view.defeat(Vector2(arena + x, FEET.y), 2, away, "container", false,
				28, 0, "general", false, 0.0, true, -away)
		scene.station_view.tick(0.6)
		_check_atlas(await _image("clock-edge-%d" % away), fall, 3, -away,
				Vector2i(176 if away < 0 else 1104, FEET.y), cell, 232)
		scene.station_view.reset()


func _check_night_boss() -> void:
	var game := Combat.new()
	scene.game = game
	game.started = true
	# Enter via the previous shop so the clear can be restored from a real checkpoint.
	game.stage = 1
	game.station = null
	for stop in [1, 2, 3]:
		game.enemies.clear()
		game.state = "rest" if stop == 2 else "clear"
		game.hero.pos.x = Combat.EXIT_X
		game.step(1.0 / 60.0, Vector2.RIGHT, false, false, false)
	game.station.resume_segment(9, Combat.ELITE_CASH)
	scene._reset_presentation()
	scene.wait_for_release = false
	game.station.cleared = 11
	game.hero.pos.x = game.station.waves[11].at
	game.step(1.0 / 60.0, Vector2.RIGHT, false, false, false)
	var arena_camera := game.station.arena_left
	scene.camera_x = arena_camera
	var foe := game.enemies[0]
	foe.pos = Vector2(FEET) + Vector2(arena_camera, 0)
	game.hero.pos = foe.pos - Vector2(390, 0)
	# Preview the three models together without changing the live encounter.
	var stall := Combat.Fighter.new(foe.pos - Vector2(485, 0), 108, Station.STALL_KIND, -1, "stall")
	game.enemies.append(stall)
	game.cargo_pos = foe.pos - Vector2(260, 0)
	game.cargo_is_cart = true
	game.cargo_has_top = false
	game.hero.pos = foe.pos - Vector2(650, 0)
	await _image("night-three-carts")
	game.enemies.erase(stall)
	game.cargo_pos = Vector2.ZERO
	game.cargo_is_cart = false
	game.hero.pos = foe.pos - Vector2(390, 0)
	var sheet := preload("res://assets/characters/night_boss.png").get_image()
	foe.hp = 1
	var frame := 0
	for sample in [["entry", ""], ["warn", "cart"], ["charge", "cart"], ["charge", "cart"],
			["idle", "brake"], ["warn", "flip"], ["canopy", "flip"], ["hurt", ""]]:
		foe.pose = sample[0]
		foe.street_move = sample[1]
		foe._pose_time = 0.24
		scene.elapsed = frame * 0.15 + 0.01
		_check_atlas(await _image("night-boss-%d" % frame), sheet, frame, -1, FEET, Vector2i(352, 240), 234)
		frame += 1
	foe.pose = "idle"
	game.hero.pos = foe.pos - Vector2(80, 0)
	scene.elapsed = 0.0
	scene.buffered.kick = 0.1
	scene._play_frame(1.0 / 60.0)
	scene.impact = 0.0
	scene.camera_x = arena_camera
	var fall := preload("res://assets/characters/night_boss_fall.png").get_image()
	var before_kick := await _before_contact(6, arena_camera, "night-kick-before")
	_check_atlas(before_kick, sheet, 0, -1, FEET, Vector2i(352, 240), 234)
	_check_atlas(await _image("night-kick-contact"), fall, 0, -1, FEET, Vector2i(352, 240), 234)
	game.hero.pos.x -= 300
	for i in 3:
		scene.station_view.tick(0.2)
		_check_atlas(await _image("night-fall-%d" % i), fall, i + 1, -1,
				FEET + Vector2i([24, 40, 40][i], 0), Vector2i(352, 240), 234)
	scene.station_view.reset()
	# A lethal hit at either arena edge must leave both the owner and cart visible.
	game.hero.pos.x = arena_camera + 640
	for away in [-1, 1]:
		var x := 70 if away < 0 else 1210
		scene.station_view.defeat(Vector2(arena_camera + x, FEET.y), Station.STALL_KIND,
				away, "stall", false, 4, 0, "", false, 0.0, true, -away)
		scene.station_view.tick(0.80)
		var edge := await _image("night-stool-%d" % away)
		_check_atlas(edge, fall, 3, -away, Vector2i(176 if away < 0 else 1104, FEET.y), Vector2i(352, 240), 234)
		scene.station_view.reset()
	# On a resumed clear, the first shot plays without granting the clue.
	var restored := Combat.new()
	if not restored.resume_checkpoint(game.checkpoint_data()) or restored.state != "clear":
		failures += 1
		printerr("Night market did not resume at the cleared exit")
		return
	game = restored
	scene.game = game
	scene._reset_presentation()
	scene.camera_x = arena_camera
	var area := Rect2i(800, 238, 185, 65)
	var start: float = scene.elapsed
	var frames := []
	var last_shot: Image
	for i in 4:
		scene.elapsed = start + 0.1 + i * 0.75
		var movie := await _image("night-film-%d" % i)
		var shot := movie.get_region(area)
		var signature := hash(shot.get_data())
		var monochrome := 0
		for y in range(0, area.size.y, 5):
			for x in range(0, area.size.x, 5):
				var pixel := shot.get_pixel(x, y)
				if abs(pixel.r8 - pixel.b8) <= 8 and pixel.r8 < 210:
					monochrome += 1
		if frames.has(signature) or monochrome < 240 or game.has_movie:
			failures += 1
			printerr("Night cinema must project distinct black-and-white frames before E at ", i)
		frames.append(signature)
		last_shot = shot
	scene.elapsed += 1.5
	scene.camera_x -= 100
	area.position.x += 70
	# Texture sampling on the sloped screen can round one column differently.
	var shifted := (await _image("night-film-pan")).get_region(area)
	var matches := 0
	for y in area.size.y:
		for x in area.size.x:
			if last_shot.get_pixel(x, y) == shifted.get_pixel(x, y):
				matches += 1
	if matches < area.get_area() * 0.99:
		failures += 1
		printerr("Last movie shot must hold on the scrolling screen")
	scene.wait_for_release = false
	Input.action_press("interact")
	scene._play_frame(1.0 / 60.0)
	Input.action_release("interact")
	scene.camera_x = arena_camera
	area.position.x -= 70
	var replay := await _image("night-film-replay")
	if not game.has_movie or hash(replay.get_region(area).get_data()) != frames[0]:
		failures += 1
		printerr("E must record the clue and restart the film on a resumed clear")
	# Walk back beyond the cinema. The camera must follow the hero through a second review.
	game.hero.pos.x = 11600
	for frame_index in 130:
		scene._play_frame(1.0 / 60.0)
	var backtrack: float = scene.camera_x
	Input.action_press("interact")
	scene._play_frame(1.0 / 60.0)
	Input.action_release("interact")
	var strip := preload("res://assets/props/night_movie.png").get_image()
	for shot in 4:
		for frame_index in 45 if shot > 0 else 1:
			scene._play_frame(1.0 / 60.0)
		var inset := await _image("night-review-%d" % shot)
		_check_atlas(inset, strip, shot, 1, Vector2i(926, 323), Vector2i(352, 198), 198)
	if absf(backtrack - 11110) > 1 or absf(scene.camera_x - backtrack) > 1 or game.stage != 4:
		failures += 1
		printerr("Movie review must leave the backtracking hero and camera in place")


func _check_plaza_leader() -> void:
	var game := Combat.new()
	scene.game = game
	game.started = true
	game.stage = 1
	game._load_encounter()
	scene._reset_presentation()
	scene.wait_for_release = false
	game.station.cleared = 11
	game.hero.pos.x = game.station.waves[11].at
	game.step(1.0 / 60.0, Vector2.RIGHT, false, false, false)
	scene.camera_x = game.station.arena_left
	var foe := game.enemies[0]
	foe.pos = Vector2(FEET) + Vector2(scene.camera_x, 0)
	game.hero.pos = foe.pos - Vector2(390, 0)
	var sheet := preload("res://assets/characters/plaza_leader.png").get_image()
	_check_leader_cel(await _image("leader-entry"), sheet, 0, -1)
	foe.pose = "warn"
	foe.street_move = "rhythm"
	foe._pose_time = 0.24
	_check_leader_cel(await _image("leader-rhythm-warn"), sheet, 9, -1)
	foe.pose = "punch"
	foe._pose_time = 0.14
	_check_leader_cel(await _image("leader-rhythm-strike"), sheet, 10, -1)
	foe.pose = "warn"
	foe.street_move = "sonic"
	foe._pose_time = 0.24
	var arena_camera: float = scene.camera_x
	var lit := await _image("leader-sonic-warn")
	_check_leader_cel(lit, sheet, 13, -1)
	var fall := preload("res://assets/characters/plaza_leader_fall.png").get_image()
	foe.hp = 1
	foe.pose = "idle"
	game.hero.pos = foe.pos - Vector2(80, 0)
	foe.facing = 1  # Rear hit must preserve the original facing until contact.
	scene.elapsed = 0.0
	scene.buffered.kick = 0.1
	scene._play_frame(1.0 / 60.0)
	scene.impact = 0.0
	scene.camera_x = arena_camera
	var before_kick := await _before_contact(6, arena_camera, "leader-kick-before")
	_check_leader_cel(before_kick, sheet, 2, 1)
	_check_leader_cel(await _image("leader-kick-contact"), fall, 0, -1)
	scene.station_view.tick(0.42)
	_check_leader_cel(await _image("leader-fall"), fall, 3, -1, Vector2i(105, 0))
	for frame in 75:
		game.step(1.0 / 60, Vector2.ZERO, false, false, false)
	scene.station_view.reset()
	scene.camera_x = arena_camera
	var clear := await _image("leader-glass")
	var before := 0.0
	var after := 0.0
	for x in range(110, 180):
		for y in range(180, 210):
			before += lit.get_pixel(x, y).get_luminance()
			after += clear.get_pixel(x, y).get_luminance()
	if after > before * 0.6:
		failures += 1
		printerr("The stage lights must dim after the leader falls")
	_check_ship_windows(clear, 0)
	# Clearing against the left edge pans the glass 350 px to the right.
	game.hero.pos.x -= 500
	scene.camera_x -= 500
	_check_ship_windows(await _image("leader-glass-left"), 350)


func _check_ship_windows(image: Image, shift: int) -> void:
	# The liner's amber portholes rise toward the bow across two panes of blue glass.
	for area: Rect2i in [Rect2i(265, 298, 100, 65), Rect2i(390, 265, 125, 65)]:
		var amber := 0
		for x in range(area.position.x, area.end.x):
			for y in range(area.position.y, area.end.y):
				var pixel := image.get_pixel(x + shift, y)
				if pixel.r8 > 135 and pixel.g8 > 95 and pixel.b8 < pixel.g8 - 25:
					amber += 1
		if amber < 25:
			failures += 1
			printerr("Reflection missing ship lights at ", area, " shift ", shift, ": ", amber)


func _check_leader_cel(image: Image, sheet: Image, frame: int, facing: int, shift := Vector2i.ZERO) -> void:
	_check_atlas(image, sheet, frame, facing, FEET + shift, Vector2i(288, 224), 220)


func _check_atlas(image: Image, sheet: Image, frame: int, facing: int, feet: Vector2i,
		cell: Vector2i, baseline: int, min_match := 0.72) -> void:
	var cols := roundi(sheet.get_width() / float(cell.x))
	var region := Rect2i(Vector2i(frame % cols, floori(frame / float(cols))) * cell, cell)
	var expected := sheet.get_region(region)
	if facing < 0:
		expected.flip_x()
	var matches := 0
	var samples := 0
	for y in range(0, cell.y, 3):
		for x in range(0, cell.x, 3):
			var pixel := expected.get_pixel(x, y)
			if pixel.a < 0.98:
				continue
			samples += 1
			var actual := image.get_pixel(feet.x + x - (cell.x >> 1), feet.y + y - baseline)
			if abs(pixel.r8 - actual.r8) + abs(pixel.g8 - actual.g8) + abs(pixel.b8 - actual.b8) <= 12:
				matches += 1
	if samples < 300 or matches < samples * min_match:
		failures += 1
		printerr("Atlas %s frame %d: %d/%d matching pixels" % [cell, frame, matches, samples])


func _check_events() -> void:
	for stage in [1, 4, 28]:
		var game := Combat.new()
		scene.game = game
		scene.camera_x = 0
		game.stage = stage
		game.started = true
		game._load_encounter()
		scene._reset_presentation()
		game.station.cleared = {1: 1, 4: 4, 28: 6}[stage]
		var event := game.street_events
		var area := Rect2i(682, 382, 164, 235)
		var before := (await _image()).get_region(area)
		if stage == 28:
			event.puppet = Vector2(FEET)
			event.puppet_hp = 24
			event.raising = true
		else:
			event.pickup = Vector2(FEET)
		var active := (await _image(str(stage) + "-event")).get_region(area)
		event.pickup = Vector2.ZERO
		event.raising = false
		event.since_bell = 0.0
		if stage != 28:
			game.station.cleared = 3 if stage == 1 else 6
			event.destination = Vector2(FEET)
		var after := (await _image(str(stage) + "-return")).get_region(area)
		if stage == 4:
			var counter := preload("res://assets/props/night_counter.png").get_image()
			for frame in 4:
				event.calling = frame < 2
				event.discovery = "" if event.calling else "最後一號"
				scene.elapsed = 0.4 * (frame % 2)
				_check_atlas(await _image("night-counter-%d" % frame), counter, frame, 1,
						FEET - Vector2i(72, 42), Vector2i(240, 192), 186)
		if before.get_data() == active.get_data() or active.get_data() == after.get_data() or before.get_data() == after.get_data():
			failures += 1
			printerr("Street event must be visible and change state at ", stage)
		if stage == 28:
			var doll := preload("res://assets/props/clockwork.png").get_image()
			for frame in [5, 1, 4, 6]:
				event.raising = frame == 4
				event.since_bell = 0.0 if frame == 5 else 1.0
				event.puppet_hurt = 0.1 if frame == 6 else 0.0
				_check_atlas(await _image("clockwork-%d" % frame), doll, frame, -1, FEET, Vector2i(192, 152), 146)
			event.puppet = Vector2.ZERO
			for broken in [true, false]:
				scene.station_view.reset()
				scene.station_view.puppet_exit(Vector2(FEET), broken)
				scene.station_view.tick(0.1)
				var leaving := await _image("28-exit-broken" if broken else "28-exit-calm")
				_check_atlas(leaving, doll, 7 if broken else 0, -1, FEET, Vector2i(192, 152), 146)
				var fade := leaving.get_region(area)
				if fade.get_data() == before.get_data():
					failures += 1
					printerr("Clockwork exit fade must render when broken=", broken)
			scene.station_view.reset()


func _check_exhibit() -> void:
	var game := Combat.new()
	scene.game = game
	game.started = true
	game.stage = 28
	game._load_encounter()
	scene._reset_presentation()
	game.station.cleared = 9
	game.step(1.0 / 60.0, Vector2.ZERO, false, false, false)
	var display := game.street_events.destination
	game.hero.pos = display
	scene.camera_x = display.x - 500
	var sheet := preload("res://assets/props/exhibit.png").get_image()
	var feet := Vector2i(650, 518)
	for sample in [[1, 0], [30, 1], [36, 2], [132, 2], [25, 3]]:
		for tick in sample[0]:
			game.step(1.0 / 60.0, Vector2.ZERO, false, false, false)
		var image := await _image("exhibit-%d-%d" % [sample[1], game.street_events.performance])
		_check_atlas(image, sheet, sample[1], 1, feet, Vector2i(232, 216), 210)
		# The unchanged cabinet fills most of the atlas. Verify the moving figure inside it.
		var source := Vector2i(sample[1] % 2 * 232, (sample[1] >> 1) * 216)
		var face := Rect2i(82, 86, 74, 78)
		if sheet.get_region(Rect2i(source + face.position, face.size)).get_data() != \
				image.get_region(Rect2i(feet - Vector2i(116, 210) + face.position, face.size)).get_data():
			failures += 1
			printerr("Exhibition puppet must show the exact pose ", sample[1])
	scene.camera_x += 100
	_check_atlas(await _image("exhibit-pan"), sheet, 3, 1, feet - Vector2i(100, 0), Vector2i(232, 216), 210)


func _check_clock_overlap() -> void:
	var game := Combat.new()
	scene.game = game
	game.started = true
	game.stage = 28
	game._load_encounter()
	scene._reset_presentation()
	game.station.cleared = 6
	game.hero.pos.x = game.station.waves[6].at
	game.step(1.0 / 60.0, Vector2.RIGHT, false, false, false)
	var event := game.street_events
	scene.camera_x = event.puppet.x - FEET.x
	var sheet := preload("res://assets/props/clockwork.png").get_image()
	# The hero's non-lethal hit lands one frame before the 0.9 s bell.
	for tick in 52:
		game.step(1.0 / 60.0, Vector2.ZERO, false, false, false)
	# Keep foreground fighters outside the sampled hammer silhouette.
	for foe in game.enemies:
		foe.pos.x = event.puppet.x + 300
	event.hit(1)
	game.step(1.0 / 60.0, Vector2.ZERO, false, false, false)
	if not event.bell or game.station.projectiles.is_empty() or event.puppet_hurt <= 0.0:
		failures += 1
		printerr("The quake must start during non-lethal puppet hit feedback")
	_check_atlas(await _image("clockwork-overlap"), sheet, 5, -1, FEET, Vector2i(192, 152), 146)
	for tick in 7:
		game.step(1.0 / 60.0, Vector2.ZERO, false, false, false)
	_check_atlas(await _image("clockwork-overlap-hold"), sheet, 5, -1, FEET, Vector2i(192, 152), 146)
