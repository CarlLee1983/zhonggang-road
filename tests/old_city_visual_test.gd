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
	await _check_porter()
	await _check_guardians()
	await _check_events()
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


func _check_frame(image: Image, foe: Combat.Fighter, frame: int, feet := FEET, sheet := "") -> void:
	if sheet.is_empty():
		sheet = "station_driver" if foe.old_city == "driver" else foe.old_city
	var texture: Texture2D = load("res://assets/characters/%s.png" % sheet)
	var height := 192 if sheet in ["station_driver", "plaza_bouncer"] else 208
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
			samples += 1
			var actual := image.get_pixel(feet.x + x - 128, feet.y + y - height)
			if abs(pixel.r8 - actual.r8) + abs(pixel.g8 - actual.g8) + abs(pixel.b8 - actual.b8) <= 12:
				matches += 1
	if samples < 300 or matches < samples * 0.75:
		failures += 1
		printerr("%s %s frame %d: %d/%d matching pixels" % [sheet, foe.pose, frame, matches, samples])


func _check_bouncers() -> void:
	var game := Combat.new()
	scene.game = game
	game.started = true
	game.stage = 1
	game.station = Station.new(1, 0)
	game.station.cleared = 1
	game.station.active = true
	game._street_roll = 0
	scene.camera_x = 0
	game.hero.pos = Vector2(230, 600)
	for x in [630, 1040]:
		var foe := Combat.Fighter.new(Vector2(x, 600), 58, 1, -1, "melee")
		foe.pose = "walk"
		game.enemies.append(foe)
	# Even while combat advances, the seat stays put until each man lifts it.
	for sample in [[0.0, 0], [0.12, 1], [0.20, 2], [0.50, 4], [0.60, 5], [0.70, 6]]:
		scene.elapsed = sample[0]
		for i in 2:
			game.enemies[i].pos.x = 630 + 410 * i - roundf(scene.elapsed * 120)
		var image := await _image("chairs-" + str(sample[1]))
		for i in 2:
			var feet := Vector2i(630 + 410 * i, 600) if sample[1] <= 2 else Vector2i(game.enemies[i].pos)
			_check_frame(image, game.enemies[i], sample[1], feet, "plaza_bouncer")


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
	foe.pose = "idle"
	game.hero.pos = foe.pos - Vector2(80, 0)
	scene.buffered.punch = 0.1
	scene._play_frame(1.0 / 60.0)
	scene.impact = 0.0
	scene.camera_x = foe.pos.x - FEET.x
	game.hero.pos.x -= 300
	scene.station_view.tick(0.18)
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
	game.station.cleared = 4
	game.hero.pos = Vector2(2030, 600)
	scene.camera_x = Station.camera_target(2030, game.station.world_right)
	for frame in 50:
		game.step(1.0 / 60.0, Vector2.ZERO, false, false, false, scene.camera_x)
	game.energy = Combat.TEAM_COST
	if not game.enemies[0].mirror_active or not game.call_team():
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
		game.hero.pos = foe.pos - Vector2(80, 0)
		scene.buffered.punch = 0.1
		scene._play_frame(1.0 / 60.0)
		scene.impact = 0.0
		scene.camera_x = foe.pos.x - FEET.x
		game.hero.pos.x -= 300
		scene.station_view.tick(0.52)
		var fallen := await _image(str(game.stage) + "-fall")
		scene.station_view.tick(1.0)
		var clear := await _image(str(game.stage) + "-clear")
		var ground := Rect2i(770, 505, 295, 110)
		if game.state != "clear" or fallen.get_region(ground).get_data() == clear.get_region(ground).get_data():
			failures += 1
			printerr("Guardian must land before leaving at ", game.stage)
		scene.station_view.reset()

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
		if before.get_data() == active.get_data() or active.get_data() == after.get_data() or before.get_data() == after.get_data():
			failures += 1
			printerr("Street event must be visible and change state at ", stage)
