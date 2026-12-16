extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FEET := Vector2i(764, 600)
# Stop, wave, move and contact cel in the approved right-facing sheets.
const CASES := {
	"driver": [0, 7, "dash", 10],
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
	await _check_midnight_hud()
	await _check_street_warnings()
	await _check_traffic()
	print("Old city visuals: %d actors, %d failures" % [CASES.size(), failures])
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
	scene.scenery.queue_redraw()
	scene.queue_redraw()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var args := OS.get_cmdline_user_args()
	if label and not args.is_empty() and image.save_png(args[0].path_join(label + ".png")) != OK:
		failures += 1
	return image


func _check_frame(image: Image, foe: Combat.Fighter, frame: int) -> void:
	var sheet := "station_driver" if foe.old_city == "driver" else foe.old_city
	var texture: Texture2D = load("res://assets/characters/%s.png" % sheet)
	var height := 192 if foe.old_city == "driver" else 208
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
			var actual := image.get_pixel(FEET.x + x - 128, FEET.y + y - height)
			if abs(pixel.r8 - actual.r8) + abs(pixel.g8 - actual.g8) + abs(pixel.b8 - actual.b8) <= 12:
				matches += 1
	if samples < 300 or matches < samples * 0.75:
		failures += 1
		printerr("%s %s frame %d: %d/%d matching pixels" % [foe.old_city, foe.pose, frame, matches, samples])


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
