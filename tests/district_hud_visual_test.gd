extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const Guardians = preload("res://district_guardians.gd")
const TestGame = preload("res://tests/test_game.gd")
const DT := 1.0 / 60.0
var scene := preload("res://main.tscn").instantiate()
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("District HUD needs a renderer")
		quit(1)
		return
	if Station.DISTRICT_STOPS.size() != 8:
		printerr("District HUD tests require all eight stops.")
		quit(1)
		return
	TestGame.mount(root, scene)
	scene.set_physics_process(false)
	await _check_rest_story()
	for stage in [2, 5]:
		for explored in [false, true]:
			await process_frame
			var game := Combat.new()
			scene.game = game
			game.stage = stage
			game.started = true
			game._load_encounter()
			game.has_plaza_shadow = explored if stage == 2 else true
			game.has_movie = stage == 5 and explored
			game.hero.pos.x = scene.STALL_X
			scene._reset_presentation()
			scene.wait_for_release = false
			Input.action_press("interact")
			scene._play_frame(DT)
			Input.action_release("interact")
			_expect(scene.receipt.length() <= 22, "shop story fits the opening caption")
			var hint := "船影" if stage == 2 else "銀幕"
			var next_stop := "第二市場" if stage == 2 else "科博館"
			_expect(scene.shopping and scene.receipt.contains(next_stop) and scene.receipt.contains(hint) == explored
				and (explored or not scene.receipt.contains("電影")),
				"shop only recalls a clue seen on this run (explored=%s): %s" % [explored, scene.receipt])
	for stage: int in Station.DISTRICT_STOPS:
		await _check_hud(stage)
	print("District HUD: %d routes, %d failures" % [Station.DISTRICT_STOPS.size(), failures])
	quit(int(failures > 0))


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("Stage ", scene.game.stage, ": ", message)


func _image(label: String) -> Image:
	for attempt in 2:
		scene.paused = false
		scene.scenery.queue_redraw()
		scene.queue_redraw()
		await RenderingServer.frame_post_draw
		if not scene.paused:
			break
	var image := root.get_texture().get_image()
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		var name := "%d-%s.png" % [scene.game.stage, label]
		_expect(image.save_png(args[0].path_join(name)) == OK, "write " + name)
	return image


func _check_rest_story() -> void:
	var game := Combat.new()
	scene.game = game
	game.stage = 14
	game.started = true
	game._load_encounter()
	scene._reset_presentation()
	# Hold the backdrop still. Only the thought row changes at these boundaries.
	var row := Rect2i(380, 242, 520, 44)
	scene.visit_time = 4.0 - DT
	var before := (await _image("before-thought")).get_region(row).get_data()
	scene.visit_time = 4.0
	var first := (await _image("first-thought")).get_region(row).get_data()
	scene.visit_time = 10.0 - DT
	var last := (await _image("last-thought")).get_region(row).get_data()
	scene.visit_time = 10.0
	var after := (await _image("after-thought")).get_region(row).get_data()
	_expect(before != first and first == last and after == before, "rest thought is visible from 4s until 10s")


func _check_hud(stage: int) -> void:
	var game := Combat.new()
	scene.game = game
	game.stage = stage
	game.started = true
	game._load_encounter()
	scene._reset_presentation()
	scene.wait_for_release = false
	var street := game.station
	var starts := Station.segment_starts(stage)
	var total := street.waves.size()
	var first: int = starts[1]
	var last: int = starts[2] - 1
	var point := Vector2(street.waves[first].at, 540)
	var event := game.street_events
	game.hero.pos = point + Vector2(10, 60)
	scene.camera_x = Station.camera_target(game.hero.pos.x, street.world_right)
	street.cleared = first + 1
	event.tick(DT, street, game.hero, [], Vector2.ZERO)
	var pickup := event.pickup
	var loose := await _image("pickup")
	_check_strip(loose, starts, total, first + 1)
	_check_errand(loose, 0, pickup)
	game.hero.pos = pickup
	event.tick(DT, street, game.hero, [], Vector2.ZERO)
	_expect(event.pickup == Vector2.ZERO and event.destination == Vector2.ZERO, "item leaves the road")
	street.cleared = last
	game.hero.pos = point + Vector2(320, 60)
	event.tick(DT, street, game.hero, [], Vector2.ZERO)
	_expect(event.destination == point, "return point")
	_check_errand(await _image("wait"), 1, point)
	game.hero.pos = point + Vector2(36, 0)
	game.hero.facing = -1
	event.tick(DT, street, game.hero, [], Vector2.ZERO)
	_expect(event.rewarded and scene._old_city_notice().contains("+$30"), "return notice")
	_check_errand(await _image("give"), 2, point)
	event.tick(0.75, street, game.hero, [], Vector2.ZERO)
	_check_errand(await _image("thanks"), 3, point)
	event.tick(3.0, street, game.hero, [], Vector2.ZERO)
	_expect(event.destination == Vector2.ZERO and scene._old_city_notice().is_empty(), "receipt clears")
	street.cleared = total - 1
	game.hero.pos.x = street.waves.back().at
	game.step(DT, Vector2.RIGHT, false, false, false)
	scene.camera_x = street.arena_left
	if game.enemies.is_empty():
		_expect(false, "guardian arrived")
		return
	var foe := game.enemies[0]
	_expect(foe.guardian and scene._old_city_notice() == Guardians.line(stage), "entry line")
	var entry := await _image("entry")
	_check_strip(entry, starts, total, total - 1)
	_expect(entry.get_pixel(450, 140).to_rgba32() == Color("ff6445").to_rgba32(), "dedicated guardian HP bar")
	for move: String in Guardians.ROTATIONS[stage]:
		if move not in Guardians.HINTS:
			continue
		foe.pose = "warn"
		foe.street_move = move
		_expect(scene._old_city_notice() == Guardians.hint(move), move + " warning")
		foe.pose = "idle"
		_expect(scene._old_city_notice() != Guardians.hint(move), move + " warning disappears")
	if stage == Station.DADU_STOP:
		var mini := Combat.Fighter.new(foe.pos, 10, Station.MINI_KIND, -1)
		mini.pose = "warn"
		game.enemies.append(mini)
		for pose in ["idle", "walk", "hurt"]:
			foe.pose = pose
			_expect(scene._old_city_notice().contains("跳壓"), "mini jump during " + pose)
		game.hero.frost_time = 1.0
		_expect(scene._old_city_notice().contains("跳壓"), "mini warning takes priority over frost")
		mini.pose = "idle"
		_expect(scene._old_city_notice().contains("結冰"), "frost notice returns")
	if stage in [7, 16, 22]:
		var wave: Dictionary = street.waves.back()
		game.enemies.clear()
		game.enemies.append(game._station_fighter(wave.foes[1], foe.pos, -1))
		var label := Rect2i(428, 181, 424, 44)
		var survivor := (await _image("support")).get_region(label)
		wave.erase("intro")
		var plain := (await _image("support-no-title")).get_region(label)
		_expect(survivor.get_data() == plain.get_data(), "a lone reserve does not inherit the leader's title")
	if stage in [10, 22]:
		await _check_contact(foe, "cone" if stage == 10 else "bin")
	if stage == Station.CHAOMA_STOP:
		game.enemies.clear()
		street.ticket_time = 1.55
		_expect(scene._old_city_notice().contains("單程車票"), "show the ticket during the driver's handoff")
		street.ticket_time = 0.0
		game.has_ticket = true
		game.state = "clear"
		_expect(scene._old_city_notice().is_empty(), "do not repeat the handoff when the conductor falls")
	if stage == 16:
		game.enemies.clear()
		game.state = "clear"
		var note: String = scene._old_city_notice()
		_expect(note.contains("掛號單") and note.contains("女鬼橋") and not note.contains("掛號機"),
			"the hospital exit shows the bridge clue on the slip after the kiosk is gone")
	if stage in [Station.OUTLET_STOP, 25]:
		game.enemies.clear()
		if stage == Station.OUTLET_STOP:
			street.port_phase = "door"
			_expect(scene._old_city_notice() == "第 37 號車廂……", "identify the cabin before the doors open")
			street.port_phase = "case"
			_expect(not scene._old_city_notice().contains("你們兩個"), "keep the names hidden until the page opens")
			street.port_phase = "manifest"
			var page: String = scene._old_city_notice()
			street.port_phase = "farewell"
			_expect(page.contains("你們兩個") and page == scene._old_city_notice(), "hold the passenger's revelation")
		else:
			street.port_phase = "badge"
			_expect(scene._old_city_notice().contains("掉了識別證"), "show the dropped badge before pickup")
			street.port_phase = "flee"
			_expect(not scene._old_city_notice().contains("到手"), "the son flees before pickup")
		street.port_phase = "pickup"
		var clue := "乘客名冊上有我和阿凱" if stage == Station.OUTLET_STOP else "倉庫識別證到手"
		_expect(scene._old_city_notice().contains(clue), "show the clue while picking it up")
		street.port_phase = ""
		game.has_manifest = true
		game.has_warehouse_badge = stage == 25
		game.state = "clear"
		_expect(scene._old_city_notice().is_empty(), "do not repeat a port pickup after the guardian falls")


func _check_contact(foe: Combat.Fighter, fixture: String) -> void:
	var hit := Vector2(640, 416)
	scene._throw_fx.add({"target": foe, "fixture": fixture, "direction": 1,
		"pos": hit + Vector2(scene.camera_x, 0), "cargo": false})
	var screen := await _image(fixture)
	var art := preload("res://strike_ink.gd").CROSS_HIT.get_image()
	var samples := 0
	var matches := 0
	for y in 96:
		for x in 96:
			var pixel := art.get_pixel(x, y)
			if pixel.a < 0.98:
				continue
			var at := Vector2i(hit) - Vector2i(96, 92) + Vector2i(x, y) * 2
			var actual := screen.get_pixelv(at)
			if absi(pixel.r8 - actual.r8) + absi(pixel.g8 - actual.g8) + absi(pixel.b8 - actual.b8) < 15:
				matches += 1
			samples += 1
	_expect(samples > 16 and matches >= samples * 0.95, "%s hit centre (%d/%d)" % [fixture, matches, samples])


func _check_strip(image: Image, starts: Array, total: int, cleared: int) -> void:
	var spans := 0
	var gap := 0
	var run := 0
	var last := -1
	for x in range(380, 906):
		var pixel := image.get_pixel(x, 70).to_rgba32()
		if pixel in [scene.MINT.to_rgba32(), scene.GOLD.to_rgba32(), Color("546173").to_rgba32()]:
			if run == 0:
				var expected: Color = scene.MINT if spans < cleared else (scene.GOLD if spans == cleared else Color("546173"))
				_expect(pixel == expected.to_rgba32(), "wave colour %d" % spans)
				if spans > 0:
					_expect(gap == (10 if spans in starts else 5), "segment gap %d" % spans)
				spans += 1
			run += 1
			gap = 0
			last = x
		else:
			if run > 0:
				_expect(run >= 27, "wave strip stays legible")
			run = 0
			gap += 1
	_expect(spans == total and last in [889, 890, 891], "complete centred wave strip")


func _check_errand(image: Image, frame: int, point: Vector2) -> void:
	var sheet: Texture2D = load("res://assets/props/errand_%d.png" % scene.game.stage)
	var pixels := sheet.get_image()
	var foot := Vector2i(point) - Vector2i(roundi(scene.camera_x), 0)
	if frame > 0:
		foot += Vector2i(-108, -12)
	var samples := 0
	var matches := 0
	for y in range(0, 212, 3):
		for x in range(0, 288, 3):
			var original := pixels.get_pixel(frame * 288 + x, y)
			if original.a < 0.98:
				continue
			var screen := foot + Vector2i(143 - x if frame > 0 else x - 144, y - 204)
			var actual := image.get_pixelv(screen)
			if absi(original.r8 - actual.r8) + absi(original.g8 - actual.g8) + absi(original.b8 - actual.b8) < 15:
				matches += 1
			samples += 1
	_expect(samples > 50 and matches >= samples * 0.88, "errand frame %d retains the original art (%d/%d)" % [frame, matches, samples])
