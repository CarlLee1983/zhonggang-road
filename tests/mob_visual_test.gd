extends SceneTree

const Combat = preload("res://combat.gd")
const NightHumansView = preload("res://night_humans_view.gd")
const Route = preload("res://route.gd")
const Station = preload("res://station.gd")
const StationView = preload("res://station_view.gd")
const StreetEnemiesView = preload("res://street_enemies_view.gd")
const CELL := Vector2i(400, 336)
const CELL_FEET := Vector2i(CELL.x / 2, CELL.y - 99)
const COLUMNS := 6
const DT := 1.0 / 60.0
const DRIVE_SAMPLE := 0.08
const LOCAL_HUMANS := ["01-mummy", "01-skater", "02-shopper"]
const SHARED_IDLE_HEIGHTS := {
	"01": 150, "02": 155, "02-heavy": 169, "02-shopper": 153,
	"01-dash": 152, "02-dash": 151, "01-skater": 150, "01-mummy": 151,
}
const STREET_HUMANS := ["01", "01-dash", "01-mummy", "01-skater", "02", "02-dash", "02-heavy", "02-kingpin", "02-shopper"]

var _viewport := SubViewport.new()
var _canvas := Node2D.new()
var _station_view := StationView.new()
var _cases: Dictionary = {}
var _spawn_styles: Dictionary = {}
var _keys: Array = []
var _time := 0.0
var _failures := 0
var _floor_foe: Combat.Fighter
var _floor_camera_x := 0.0
var _quake_pos := Vector2.ZERO
var _quake_facing := 0
var _pearl_foe: Combat.Fighter
var _human_foe: Combat.Fighter
var _human_stop := -1
var _defeat := false
var _stall_stop := -1


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Mob visual test needs a renderer. Run without --headless.")
		quit(1)
		return
	for stop in Route.ORDER:
		if not Station.is_street(stop):
			continue
		for roll in range(32):
			for wave: Dictionary in Station.new(stop, roll).waves:
				for spawn: Array in wave.foes:
					_add_spawn(spawn)
				if wave.has("rear"):
					_add_spawn(wave.rear)
	# The madam replaced the elite patrol. Keep its shield and defeat art under test.
	_add_spawn(Station.new(10, 0)._spawn("patrol", 0, 0, true))
	# The king still uses his original jelly poses while jumping and splitting.
	var king: Array = Station.new(19, 0).waves.back().foes[0]
	_add_spawn([Vector2.ZERO, king[1], king[2], "jelly_jump", king[4]])
	_keys = _cases.keys()
	_keys.sort()
	for key in STREET_HUMANS:
		_expect(_cases.has(key), "%s appears in the street roster" % key)
	_viewport.size = Vector2i(COLUMNS * CELL.x, ceili(float(_keys.size()) / COLUMNS) * CELL.y)
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_viewport.add_child(_canvas)
	_canvas.draw.connect(_draw_mobs)

	_time = DRIVE_SAMPLE
	var idle := await _image()
	var silhouettes := {}
	for i in _keys.size():
		var key: String = _keys[i]
		var tile := idle.get_region(Rect2i(_cell(i), CELL) if SHARED_IDLE_HEIGHTS.has(key) else _portrait(i))
		var mask := tile.duplicate() as Image
		for y in mask.get_height():
			for x in mask.get_width():
				mask.set_pixel(x, y, Color.WHITE if tile.get_pixel(x, y).a > 0.75 else Color.TRANSPARENT)
		var height := mask.get_used_rect().size.y
		if SHARED_IDLE_HEIGHTS.has(key):
			_expect(absi(height - SHARED_IDLE_HEIGHTS[key]) <= 2,
				"%s keeps its approved idle height (%d px)" % [key, height])
		_expect(height > 55, "%s draws a visible body above its shadow" % key)
		var fingerprint := hash(mask.get_data())
		_expect(not silhouettes.has(fingerprint), "%s has a distinct body silhouette" % key)
		silhouettes[fingerprint] = key

	_time = 0.18
	for foe: Combat.Fighter in _cases.values():
		foe.pose = "warn"
		foe._pose_time = 0.25
		foe.street_move = "forks" if foe.kind == Station.ELITE_KIND else foe._style
	var warning := await _image()
	for i in _keys.size():
		_expect(hash(idle.get_region(_portrait(i)).get_data()) != hash(warning.get_region(_portrait(i)).get_data()),
			"%s changes visibly during attack wind-up" % _keys[i])
	_check_machine_surfaces(idle, "idle")
	_check_machine_surfaces(warning, "wind-up")
	var attack := await _check_attacks(idle)
	_check_attack_pixels(idle, warning, attack)
	var boss: Combat.Fighter = _cases["02-kingpin"]
	var region := _portrait(_keys.find("02-kingpin"))
	boss.street_move = "kingpin_jab"
	var jab := await _image()
	_expect(attack.get_region(region).get_data() != jab.get_region(region).get_data(),
		"plaza kingpin quick jab and heavy punch have different release poses")
	boss.street_move = "kingpin"
	await _check_contact()
	await _check_elite_loader_throw(attack)
	await _check_loader_fork_travel()
	await _check_canopy_reach()
	await _check_night_stall()
	var defeat := await _check_defeat_variants()
	await _check_machine_movement(idle)
	await _check_patrol_guard()
	await _check_machine_facing()
	await _check_tunghai_poses()
	await _check_jelly_jump()
	await _check_human_walk_cycles()
	await _check_human_combat_poses()
	await _check_human_defeat_spin()
	await _check_station_humans()
	await _check_night_humans()
	var arguments := OS.get_cmdline_user_args()
	await _check_local_humans(idle, warning, defeat)
	var output := arguments[0] if not arguments.is_empty() else ""
	await _check_local_human_attacks(output)
	await _check_human_charge_cycles(output)
	if not arguments.is_empty():
		_expect(idle.save_png(arguments[0] + "-idle.png") == OK, "writes idle contact sheet")
		_expect(warning.save_png(arguments[0] + "-warn.png") == OK, "writes warning contact sheet")
		_expect(attack.save_png(arguments[0] + "-attack.png") == OK, "writes attack contact sheet")
		_expect(defeat.save_png(arguments[0] + "-defeat.png") == OK, "writes defeat contact sheet")
		print(_keys)
	await _check_pearl_spray()
	await _check_clear_windup_floor()
	await _check_quake_front()
	await _check_cargo_handoff()
	print("Mob visuals: %d wave variants, %d silhouettes, movement, attack and defeat, guard, facing and clear wind-up floors, %d failures"
		% [_spawn_styles.size(), _keys.size(), _failures])
	quit(int(_failures > 0))


func _add_spawn(spawn: Array) -> void:
	# District leaders have dedicated sheets and attack checks in district_guardian_visual_test.
	if spawn.size() > 6 and spawn[6]:
		return
	# Named chapter-one enemies have dedicated rendering cases in old_city_visual_test.
	if spawn.size() > 5 and (spawn[5] == "driver" or StationView.OldCityView.SHEETS.has(spawn[5])):
		return
	var kind: int = spawn[2]
	var style: String = spawn[3] if spawn.size() > 3 else ""
	var elite: bool = kind == Station.ELITE_KIND or (spawn.size() > 4 and spawn[4])
	var role := style if kind < Station.CART_KIND and style != "melee" else ""
	var key := "%02d%s%s" % [kind, "-" + role if not role.is_empty() else "", "-elite" if elite else ""]
	var source := [kind, style, elite]
	if _spawn_styles.has(source):
		return
	_spawn_styles[source] = true
	if _cases.has(key):
		var previous: Combat.Fighter = _cases[key]
		# Empty and named melee styles select the same art on these early waves.
		var melee_alias := kind <= Station.CART_KIND and style in ["", "melee"] and previous._style in ["", "melee"]
		_expect(melee_alias, "style %s for kind %d (elite %s) needs its own visual case" % [style, kind, elite])
		return
	var foe := Combat.Fighter.new(Vector2.ZERO, spawn[1], kind, 1, style)
	foe.elite = elite
	_cases[key] = foe


func _check_attacks(idle: Image) -> Image:
	# Show each move on its release frame, matching Combat's pose countdowns.
	for foe: Combat.Fighter in _cases.values():
		match foe.street_move:
			"loader":
				foe.pose = "throw"
				foe._pose_time = Station.BOX_INTERVAL
			"dash", "skater", "tow", "gurney", "courier", "float_dash", "dive", "flying_kick":
				foe.pose = "charge"
				foe._pose_time = Combat.charge_time(foe)
			"broadcast":
				foe.pose = "broadcast"
				foe._pose_time = 0.42
			"container":
				foe.pose = "quake"
				foe._pose_time = 0.45
			"pulse":
				foe.pose = "pulse"
				foe._pose_time = 0.38
			"stall":
				foe.pose = "canopy"
				foe._pose_time = 0.84
			_:
				foe.pose = "punch"
				foe._pose_time = 0.22
		if foe.kind == Station.CART_KIND:
			foe.pose = "charge"
			foe._pose_time = Combat.charge_time(foe)
	var image := await _image()
	_check_machine_surfaces(image, "attack")
	for i in _keys.size():
		var foe: Combat.Fighter = _cases[_keys[i]]
		if foe.pose in ["pulse", "broadcast"]:
			var road := Rect2i(_cell(i) + Vector2i(0, CELL_FEET.y + 28), Vector2i(CELL.x, 60))
			_expect(not image.get_region(road).get_used_rect().has_area(), "%s leaves the floor clear" % _keys[i])
		if foe.kind >= Station.LOADER_KIND or foe.pose == "pulse":
			_expect(hash(image.get_region(_portrait(i)).get_data()) != hash(idle.get_region(_portrait(i)).get_data()),
				"%s changes visibly while attacking" % _keys[i])
	return image


func _check_attack_pixels(idle: Image, warning: Image, attack: Image) -> void:
	# Isolate the opaque highlights so a change of body pose alone cannot pass.
	var highlights := {"01": Color("fff8d6"), "09": Color("fff5bd")}
	for key in highlights:
		var portrait := _portrait(_keys.find(key))
		var color: Color = highlights[key]
		var baseline := _highlight_blocks(idle.get_region(portrait), color)
		_expect(_highlight_blocks(warning.get_region(portrait), color) >= baseline + 3,
			"%s wind-up shows pixel highlights" % key)
		_expect(_highlight_blocks(attack.get_region(portrait), color) >= baseline + 3,
			"%s strike shows pixel highlights" % key)


func _highlight_blocks(tile: Image, color: Color) -> int:
	var blocks := 0
	var target := color.to_rgba32()
	for y in tile.get_height() - 1:
		for x in tile.get_width() - 1:
			if tile.get_pixel(x, y).to_rgba32() == target and tile.get_pixel(x + 1, y).to_rgba32() == target \
					and tile.get_pixel(x, y + 1).to_rgba32() == target and tile.get_pixel(x + 1, y + 1).to_rgba32() == target:
				blocks += 1
	return blocks


func _check_contact() -> void:
	_floor_foe = Combat.Fighter.new(Vector2(820, 100), 90, 1, 1, "melee")
	_floor_foe.pose = "punch"
	_floor_foe._pose_time = 0.19
	_floor_camera_x = 500.0
	var right := await _image()
	var bounds := right.get_used_rect()
	_expect(bounds.has_area() and Rect2i(160, 60, 160, 80).encloses(bounds),
		"strike kicks up dust behind the camera-relative feet")
	_floor_foe.facing = -1
	_floor_camera_x = 400.0
	var left := await _image()
	var reflected := left.get_region(Rect2i(420, 60, 160, 80))
	reflected.flip_x()
	_expect(right.get_region(Rect2i(160, 60, 160, 80)).get_data() == reflected.get_data(),
		"strike dust mirrors around the feet as the camera moves")
	_floor_foe._pose_time = 0.02
	_expect(not (await _image()).get_used_rect().has_area(), "strike dust clears before recovery")
	_floor_foe = null
	_floor_camera_x = 0.0


func _check_elite_loader_throw(forks: Image) -> void:
	var elite: Combat.Fighter = _cases["08-elite"]
	elite.street_move = "loader"
	elite.pose = "warn"
	elite._pose_time = 0.25
	var warning := await _image()
	var portrait := _portrait(_keys.find("08-elite"))
	_expect(_material_shades(warning.get_region(portrait), 0.9) >= 160,
		"elite loader keeps its modeled chassis while raising cargo")

	elite.pose = "throw"
	elite._pose_time = Station.BOX_INTERVAL
	var attack := await _image()
	var cargo_attack := attack.get_region(portrait)
	_expect(_material_shades(cargo_attack, 0.9) >= 160, "elite loader renders its modeled chassis while throwing")
	var smoke_pixels := 0
	var feet := CELL_FEET
	for y in range(-38, -16):
		for x in range(43, 96):
			if cargo_attack.get_pixelv(feet + Vector2i(x, y)).to_rgba32() == StationView.SMOKE.to_rgba32():
				smoke_pixels += 1
	_expect(smoke_pixels >= 65, "elite loader shows a visible smoke trail as the box leaves")
	_expect(hash(cargo_attack.get_data()) != hash(forks.get_region(portrait).get_data()),
		"elite cargo launch differs visibly from the fork strike")
	_expect(hash(cargo_attack.get_data()) != hash(attack.get_region(_portrait(_keys.find("07"))).get_data()),
		"elite loader remains visually distinct from the ordinary loader while throwing")


func _check_loader_fork_travel() -> void:
	var fronts := {"07": 73, "08-elite": 82}
	var heights := {"07": [], "08-elite": []}
	_time = 0.0
	for remaining in [0.64, 0.50, 0.38, 0.26, 0.14, 0.02]:
		for key in fronts:
			var foe: Combat.Fighter = _cases[key]
			foe.pose = "warn"
			foe.street_move = "loader"
			foe._pose_time = remaining
		var image := await _image()
		for key in fronts:
			var feet := _cell(_keys.find(key)) + CELL_FEET
			var height := _fork_top(image, feet, fronts[key])
			if height == 0:
				continue
			var far_enough := true
			for previous: int in heights[key]:
				far_enough = far_enough and absi(previous - height) >= 3
			if far_enough:
				heights[key].append(height)
	for key in fronts:
		_expect(heights[key].size() >= 3,
			"%s raises its fork through intermediate heights during cargo wind-up (found %s)" % [key, heights[key]])


func _fork_top(image: Image, feet: Vector2i, front: int) -> int:
	for y in range(-86, -4):
		var pixels := 0
		for x in range(front, front + 7):
			var pixel := image.get_pixelv(feet + Vector2i(x, y))
			pixels += int(pixel.a > 0.9 and pixel.r > 0.55 and pixel.r > 1.6 * pixel.b)
		if pixels >= 3:
			return y
	return 0


func _check_cargo_handoff() -> void:
	# Exercise the actual scene order. A box must not slip behind its own
	# mast when the loader hands the drawing off to a moving projectile.
	var scene := preload("res://main.tscn").instantiate()
	preload("res://tests/test_game.gd").mount(root, scene)
	scene.set_physics_process(false)
	var game: Combat = scene.game
	game.started = true
	for kind in [Station.LOADER_KIND, Station.ELITE_KIND]:
		for facing in [-1, 1]:
			var foe := Combat.Fighter.new(Vector2(640, 600), 100, kind, facing, "loader")
			foe.elite = kind == Station.ELITE_KIND
			foe.street_move = "loader"
			foe.pose = "warn"
			foe._pose_time = 0.01
			game.enemies.assign([foe])
			game.station.projectiles.clear()
			var origin := foe.pos + Vector2(Station.BOX_OFFSET * facing, 0)
			var label := Rect2i(Vector2i(origin) + Vector2i(-17, -89), Vector2i(34, 30))
			scene.queue_redraw()
			await RenderingServer.frame_post_draw
			var loaded := root.get_texture().get_image().get_region(label)
			foe.pose = "throw"
			foe._pose_time = Station.BOX_INTERVAL
			game.station.projectiles.append({"pos": origin, "direction": facing, "remaining": Station.BOX_RANGE})
			scene.queue_redraw()
			await RenderingServer.frame_post_draw
			var released := root.get_texture().get_image().get_region(label)
			_expect(_material_shades(loaded, 0.9, 0) >= 12, "raised parcel has shaded cardboard and packing tape")
			_expect(loaded.get_data() == released.get_data(),
				"loader %d facing %d keeps the entire box visible as it leaves the fork" % [kind, facing])
			# One tick later the box still overlaps the mast. A nearby jump
			# must not move the parcel behind its own loader.
			game.hero.pose = "jump"
			game.hero.height = 41.0
			game.hero.pos = origin + Vector2(facing * 87, -12)
			foe._pose_time -= DT
			game._step_station_projectiles(DT)
			var center: Vector2 = game.station.projectiles[0].pos
			var carton := Rect2i(Vector2i(center.round()) + Vector2i(-16, -90), Vector2i(32, 28))
			scene.queue_redraw()
			await RenderingServer.frame_post_draw
			var with_mast := root.get_texture().get_image().get_region(carton)
			game.enemies.clear()
			scene.queue_redraw()
			await RenderingServer.frame_post_draw
			var box_only := root.get_texture().get_image().get_region(carton)
			_expect(with_mast.get_data() == box_only.get_data(),
				"loader %d facing %d stays behind its moving parcel during a nearby jump" % [kind, facing])
			# A second fighter in the foreground must stay in front of the
			# jump, even if its feet lie between the hero and the parcel.
			var other := Combat.Fighter.new(game.hero.pos + Vector2(0, 6), 78, 1, facing, "dash")
			game.enemies.assign([foe, other])
			var bar := Rect2i(Vector2i(other.pos) + Vector2i(-38, -187), Vector2i(76, 11))
			scene.queue_redraw()
			await RenderingServer.frame_post_draw
			var during_jump := root.get_texture().get_image().get_region(bar)
			game.station.projectiles.clear()
			scene.queue_redraw()
			await RenderingServer.frame_post_draw
			var without_box := root.get_texture().get_image().get_region(bar)
			_expect(during_jump.get_data() == without_box.get_data(),
				"jumping a parcel preserves foreground fighter depth for loader %d facing %d" % [kind, facing])
			game.hero.pos = Vector2(-1024, 600)
	for facing in [-1, 1]:
		await _check_cargo_jump(scene, game, facing, 0.0)
		await _check_cargo_jump(scene, game, facing, 12.0)
		await _check_cargo_jump(scene, game, facing, 12.0, 30.0)
		await _check_cargo_jump(scene, game, facing, 12.0, 0.0, "kick")
		await _check_cargo_jump(scene, game, facing, 24.0)
	for facing in [-1, 1]:
		await _check_porter_release(scene, facing)
	scene.queue_free()


func _check_porter_release(scene: Node2D, facing: int) -> void:
	var game := Combat.new()
	scene.game = game
	game.station.cleared = 11
	game.hero.pos.x = game.station.waves[11].at
	game.step(DT, Vector2.RIGHT, false, false, false)
	scene.camera_x = game.station.arena_left
	var foe := game.enemies[0]
	foe.pos = Vector2(scene.camera_x + 640, 600)
	foe.facing = facing
	foe.pose = "warn"
	foe.street_move = "loader"
	foe._visible_time = Station.ENTRY_PROTECTION
	foe._pose_time = DT * 0.5
	game.hero.pos = foe.pos + Vector2(facing * 300, 0)
	game.step(DT, Vector2.ZERO, false, false, false, scene.camera_x)
	_expect(game.station.projectiles.size() == 1, "porter releases one parcel")
	# The last painted box is above the trolley, 145 px above the road.
	var hand := Rect2i(640 + facing * 48 - 14, 443, 28, 24)
	scene.queue_redraw()
	await RenderingServer.frame_post_draw
	var released := root.get_texture().get_image().get_region(hand)
	game.station.projectiles.clear()
	scene.queue_redraw()
	await RenderingServer.frame_post_draw
	var empty := root.get_texture().get_image().get_region(hand)
	_expect(released.get_data() != empty.get_data(), "porter parcel leaves the raised hand facing %d" % facing)
	scene.camera_x = 0


func _check_cargo_jump(scene: Node2D, game: Combat, facing: int, forward_depth: float,
		horizontal_gap := 0.0, pose := "jump") -> void:
	var origin := Vector2(640, 600)
	var box := {"pos": origin, "direction": facing, "remaining": Station.BOX_RANGE}
	var hero_pos := origin + Vector2(facing * (Station.BOX_SPEED * DT + horizontal_gap), -forward_depth)
	game.enemies.clear()
	game.hero.pos = hero_pos
	game.hero.facing = -facing if pose == "kick" else facing
	game.hero.pose = pose
	game.hero._pose_time = 0.0
	# The lower jump still overlaps the box on screen in the next lane.
	game.hero.height = 41.0 if forward_depth <= Station.BOX_LANE else 28.0
	if pose == "kick":
		game._hero_attack(true, false)
	game.station.projectiles.assign([box])
	var health := game.hero.hp
	game._step_station_projectiles(DT)
	_expect(game.hero.hp == health and game.station.projectiles.size() == 1,
		"jump clears the moving box at %d px depth" % forward_depth)
	# Include the exposed ends of all three smoke streaks as well as the box.
	var area := Rect2i(Vector2i(box.pos) + Vector2i(-66, -100), Vector2i(132, 48))
	var frames: Array[Image] = []
	for mask in 4:
		game.hero.pos = hero_pos if mask & 1 else Vector2(-1024, hero_pos.y)
		game.station.projectiles.clear()
		if mask & 2:
			game.station.projectiles.append(box)
		scene.queue_redraw()
		await RenderingServer.frame_post_draw
		frames.append(root.get_texture().get_image().get_region(area))
	var overlap := 0
	var covered := 0
	var missing := 0
	for y in area.size.y:
		for x in area.size.x:
			var background := frames[0].get_pixel(x, y)
			var hero_only := frames[1].get_pixel(x, y)
			var box_only := frames[2].get_pixel(x, y)
			if hero_only == background and box_only != background and frames[3].get_pixel(x, y) == background:
				missing += 1
			# Ignore the sprite's nearly transparent fringe after 8-bit blending.
			var difference := hero_only - background
			if maxf(absf(difference.r), maxf(absf(difference.g), absf(difference.b))) < 0.08 \
					or box_only == background or hero_only == box_only:
				continue
			overlap += 1
			covered += int(frames[3].get_pixel(x, y) == box_only)
	var sample := "%s, cargo facing %d, depth %.0f, x gap %.0f" % [pose, facing, forward_depth, horizontal_gap]
	_expect(missing <= 5, "parcel and smoke remain visible outside the hero %s (%d missing pixels)" % [sample, missing])
	_expect(overlap >= 100, "jump and box overlap on screen %s (%d pixels)" % [sample, overlap])
	if forward_depth <= Station.BOX_LANE:
		_expect(covered <= 5, "box stays behind the jumping hero %s (%d hero pixels covered)" % [sample, covered])
	else:
		_expect(covered >= 100, "foreground box keeps its depth outside the jump lane %s (%d pixels covered)" %
			[sample, covered])


func _check_canopy_reach() -> void:
	var stall: Combat.Fighter = _cases["06"]
	var feet := _cell(_keys.find("06")) + CELL_FEET
	var roof := Rect2i(feet + Vector2i(-150, -122), Vector2i(300, 55))
	stall.pose = "canopy"
	stall._pose_time = 0.84
	for facing in [-1, 1]:
		stall.facing = facing
		var cloth := (await _image()).get_region(roof)
		if facing < 0:
			cloth.flip_x()
		var reach := cloth.get_used_rect().end.x - 150
		_expect(absf(reach - Station.STALL_REACH) <= 3,
			"stall facing %d opens the canopy to its hit distance on contact (got %d)" % [facing, reach])


func _check_night_stall() -> void:
	_stall_stop = 4
	await _check_canopy_reach()
	var stall: Combat.Fighter = _cases["06"]
	var index := _keys.find("06")
	var region := Rect2i(_cell(index), CELL)
	var bar := Rect2i(CELL_FEET + Vector2i(-39, -192), Vector2i(78, 11))
	for pose in ["idle", "warn", "knocked_down", "defeated"]:
		stall.pose = pose
		stall._pose_time = 0.25
		_defeat = pose == "defeated"
		_stall_stop = 19
		var shared := (await _image()).get_region(region)
		_stall_stop = 4
		var night := (await _image()).get_region(region)
		_expect(night.get_used_rect().size.y > 55 and night.get_data() != shared.get_data(),
			"night market stall keeps its own model during %s" % pose)
		if pose in ["idle", "warn"]:
			_expect(night.get_region(bar).get_used_rect().size == Vector2i.ZERO,
				"night market stall leaves its health bar clear during %s" % pose)
	_defeat = false
	_stall_stop = -1
	stall.pose = "canopy"
	stall._pose_time = 0.84


func _check_station_humans() -> void:
	var original_size := _viewport.size
	_viewport.size = Vector2i(256, 224)
	var kid_knockdown: Image
	for kind in [1, 2]:
		_human_stop = 0
		_human_foe = Combat.Fighter.new(Vector2(128, 200), 90, kind, 1, "melee")
		for sample in 5:
			_human_foe.pose = "idle" if sample == 0 else "walk"
			_time = maxf(0.0, (sample - 0.5) / 8.0)
			var body := await _image()
			var top := floori(float(_body_mask(body, 0.85).find(1)) / body.get_width())
			var height := 200 - top
			var expected := 169 if kind == 2 else (148 if sample == 0 else 146)
			_expect(absi(height - expected) <= 2 and absi(_shoe_row(body) - 199) <= 1,
				"station kind %d sample %d keeps its approved scale and footing (%d px)" % [kind, sample, height])
		_human_foe.pose = "knocked_down"
		var station := await _image()
		_human_stop = -1
		var shared := await _image()
		_expect(station.get_used_rect().size.x > 120 and station.get_data() != shared.get_data(),
			"station kind %d retains its own model during the team knockdown" % kind)
		if kind == 1:
			kid_knockdown = station
	_human_foe = Combat.Fighter.new(Vector2(128, 200), 90, 1, 1, "dash")
	_human_foe.pose = "knocked_down"
	_human_stop = 0
	var driver := await _image()
	_human_stop = -1
	var jade := await _image()
	_expect(driver.get_used_rect().size.x > 120 and driver.get_data() != jade.get_data()
		and driver.get_data() != kid_knockdown.get_data(),
		"station driver retains his own model during the team knockdown")
	_human_foe = null
	_viewport.size = original_size


func _check_night_humans() -> void:
	var original_size := _viewport.size
	_viewport.size = Vector2i(400, 324)
	var models := {}
	for role in [[1, "dash", 15], [2, "heavy", 16], [1, "melee", 17], [2, "melee", 18]]:
		_expect(NightHumansView.variant(4, role[0], role[1]) == role[2], "night market maps %s to its model" % [role])
		for stop in Route.ORDER:
			if stop != 4:
				_expect(NightHumansView.variant(stop, role[0], role[1]) == 0, "stop %d excludes %s" % [stop, role])
		_human_foe = Combat.Fighter.new(Vector2(200, 300), 90, role[0], 1, role[1])
		var frames := {}
		for pose in ["idle", "walk", "stride", "warn", "ready", "attack", "follow", "recover", "hurt", "knocked_down", "defeated"]:
			var label := "night market %s %s" % [role, pose]
			_time = 0.21 if pose == "stride" else 0.05
			_defeat = pose == "defeated"
			if _defeat:
				_time = 0.17
			var phase: String = {"stride": "walk", "ready": "warn", "follow": "attack", "recover": "idle"}.get(pose, pose)
			_set_human_pose(_human_foe, phase, 0.8 if pose in ["ready", "follow"] else 0.2)
			_human_foe._recovery = 0.0
			if pose == "recover":
				var rest := float(Combat.street_attack(role[1]).get("rest", 0.95))
				_human_foe._recovery = rest - (0.15 if role[1] == "dash" else 0.32)
			_human_foe.facing = 1
			_human_stop = 19
			var shared := await _image()
			_human_stop = 4
			var right := await _image()
			_human_foe.facing = -1
			var left := await _image()
			_check_attack_mirror(right, left, label)
			_expect(right.get_used_rect().size.y > 55 and right.get_data() != shared.get_data(),
				label + " keeps its own model")
			var fingerprint := hash(right.get_data())
			_expect(not frames.has(fingerprint), label + " has a distinct pose")
			frames[fingerprint] = true
			if not models.has(pose):
				models[pose] = {}
			_expect(not models[pose].has(fingerprint), label + " remains distinct from other night market roles")
			models[pose][fingerprint] = true
	_human_foe = null
	_human_stop = -1
	_defeat = false
	_viewport.size = original_size


func _check_machine_movement(idle: Image) -> void:
	_time = DRIVE_SAMPLE
	for foe: Combat.Fighter in _cases.values():
		foe.pose = "walk"
	var image := await _image()
	_check_machine_surfaces(image, "movement")
	for i in _keys.size():
		var foe: Combat.Fighter = _cases[_keys[i]]
		if foe.kind >= Station.LOADER_KIND and foe.kind not in [Station.JELLY_KIND, Station.MINI_KIND]:
			_expect(hash(image.get_region(_portrait(i)).get_data()) != hash(idle.get_region(_portrait(i)).get_data()),
				"%s moves visibly while driving" % _keys[i])
	var wheel_changes := {}
	var wheel_offsets := {}
	var blocked_bars := {}
	_time = 0.0
	var first := await _image()
	for instant in [PI / 32.0, 3.0 * PI / 32.0]:
		_time = instant
		var later := await _image()
		for i in _keys.size():
			var key: String = _keys[i]
			var foe: Combat.Fighter = _cases[key]
			if foe.kind < Station.CART_KIND or foe.kind > Station.PEARL_KIND:
				continue
			var feet := _cell(i) + CELL_FEET
			var changed := _wheel_changes(first, later, feet)
			wheel_changes[key] = maxi(wheel_changes.get(key, 0), changed)
			var wheels := later.get_region(Rect2i(feet + Vector2i(-76, -70), Vector2i(152, 88)))
			var offset := _shoe_row(wheels) - 70
			if absi(offset) > 8:
				wheel_offsets[key] = offset
			var bar := later.get_region(Rect2i(feet + Vector2i(-39, -159), Vector2i(78, 11)))
			if bar.get_used_rect().has_area():
				blocked_bars[key] = true
	for key in wheel_changes:
		_expect(wheel_changes[key] >= 30,
			"%s moves rolling parts independently of its chassis (%d changed pixels)" % [key, wheel_changes[key]])
		_expect(not wheel_offsets.has(key), "%s stays grounded while moving (wheel offset %d px)" % [key, wheel_offsets.get(key, 0)])
		_expect(not blocked_bars.has(key), "%s leaves space for its health bar while moving" % key)


func _check_jelly_jump() -> void:
	var original_size := _viewport.size
	_viewport.size = Vector2i(400, 400)
	var feet := Vector2(200, 320)
	for kind in [Station.JELLY_KIND, Station.MINI_KIND]:
		_human_foe = Combat.Fighter.new(feet, 100, kind, -1, "jelly_jump")
		_human_foe.elite = kind == Station.JELLY_KIND
		_human_foe.street_move = "jelly_jump"
		var standing := (await _image()).get_used_rect()
		_human_foe.pose = "warn"
		var crouch := (await _image()).get_used_rect()
		_expect(crouch.position.y > standing.position.y + 15, "jelly %d crouches before jumping" % kind)
		_human_foe.pose = "charge"
		_human_foe._pose_time = Combat.charge_time(_human_foe) * 0.5
		var bottom := _shoe_row(await _image())
		_expect(absf(feet.y - bottom - (105 if _human_foe.elite else 64)) < 10, "jelly %d rises above its shadow" % kind)
		_human_foe.pose = "land"
		_expect(absf(feet.y - _shoe_row(await _image())) < 6, "jelly %d lands back on the road" % kind)
	_human_foe = null
	_viewport.size = original_size


func _check_tunghai_poses() -> void:
	var original_size := _viewport.size
	_viewport.size = CELL
	var feet := Vector2(CELL_FEET)
	_human_foe = Combat.Fighter.new(feet, 175, Station.GHOST_KIND, 1, "float_dash")
	_human_foe.pose = "walk"
	_time = PI / 8
	var high := _shoe_row(await _image())
	_time = 3 * PI / 8
	var low := _shoe_row(await _image())
	_expect(high > 0 and high + 10 <= low and low < CELL_FEET.y - 3,
		"the student floats above her shadow and changes altitude")
	_human_foe.pose = "wait"
	var kneeling := await _image()
	_time = PI / 8
	_expect(absi(_shoe_row(kneeling) - CELL_FEET.y) <= 5 and kneeling.get_data() == (await _image()).get_data(),
		"the student settles on the bridge and stops hovering during dialogue")

	_human_foe = Combat.Fighter.new(feet, 108, Station.KIOSK_KIND, 1, "paper")
	_human_foe.pose = "warn"
	for remaining in [0.62, 0.12]:
		_human_foe._pose_time = remaining
		_human_foe.street_move = "paper"
		var lash := await _image()
		_human_foe.street_move = "ram"
		var ram := await _image()
		_expect(_masks_differ(_body_mask(lash), _body_mask(ram)),
			"kiosk lash and ram have distinct wind-up silhouettes at %.2f s remaining" % remaining)
	var poses := {}
	for pose in ["idle", "entry", "walk", "warn", "punch", "charge", "hurt", "defeated"]:
		_human_foe.pose = pose
		_human_foe.street_move = "ram" if pose == "charge" else "paper"
		_human_foe._pose_time = 0.12
		_defeat = pose == "defeated"
		_time = 0.5
		var image := await _image()
		var body := image.get_region(Rect2i(0, 0, CELL.x, CELL_FEET.y - 14))
		_expect(body.get_used_rect().size.y > 70 and not poses.has(hash(body.get_data())),
			"kiosk shows a distinct full-body %s pose" % pose)
		poses[hash(body.get_data())] = true
		if pose == "walk":
			_expect(absi(_shoe_row(image) - CELL_FEET.y) <= 8, "the sliding kiosk keeps its wheels on the street")
	_defeat = false
	_human_foe = null
	_viewport.size = original_size


func _wheel_changes(first: Image, later: Image, feet: Vector2i) -> int:
	var body := Rect2i(feet + Vector2i(-25, -93), Vector2i(50, 43))
	var best_shift := 0
	var best_match := body.get_area() + 1
	# Register chassis position before judging the pixels on its wheels or treads.
	for dy in range(-4, 5):
		var changes := _opaque_color_changes(first, later, body, dy)
		if changes < best_match:
			best_match = changes
			best_shift = dy
	var wheels := Rect2i(feet + Vector2i(-65, -35), Vector2i(130, 31))
	return _opaque_color_changes(first, later, wheels, best_shift)


func _opaque_color_changes(first: Image, later: Image, area: Rect2i, dy: int) -> int:
	var changed := 0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var a := first.get_pixel(x, y)
			var b := later.get_pixel(x, y + dy)
			changed += int(minf(a.a, b.a) > 0.88 and maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b))) > 0.15)
	return changed


func _check_human_walk_cycles() -> void:
	var cycles := {}
	var shoe_rows := {}
	var detached_frames := {}
	for key in _keys:
		var foe: Combat.Fighter = _cases[key]
		if foe.kind < Station.CART_KIND:
			foe.pose = "walk"
			foe.facing = 1
			cycles[key] = []
			shoe_rows[key] = Vector2i(100, -100)
			detached_frames[key] = 0
	for sample in 16:
		_time = (sample + 0.5) / 24.0
		var image := await _image()
		for key in cycles:
			var feet := _cell(_keys.find(key)) + CELL_FEET
			# The kingpin's leading shoe extends beyond the regular 116 px crop.
			var body := image.get_region(Rect2i(feet + Vector2i(-80, -107), Vector2i(160, 123)))
			var bottom := _shoe_row(body)
			var extremes: Vector2i = shoe_rows[key]
			shoe_rows[key] = Vector2i(mini(extremes.x, bottom - 107), maxi(extremes.y, bottom - 107))
			var legs := _walk_leg_mask(body, bottom)
			if _has_detached_leg(body, bottom):
				detached_frames[key] += 1
			var poses: Array = cycles[key]
			var distinct := not legs.is_empty()
			for previous: PackedByteArray in poses:
				if not _masks_differ(legs, previous):
					distinct = false
					break
			if distinct:
				poses.append(legs)
	for key in cycles:
		var count: int = cycles[key].size()
		_expect(count >= 4, "%s shows at least four distinct leg poses while moving (found %d)" % [key, count])
		var extremes: Vector2i = shoe_rows[key]
		_expect(extremes.x >= -8 and extremes.y <= 8,
			"%s keeps a shoe on its ground plane while moving (sole offset %d to %d px)" % [key, extremes.x, extremes.y])
		_expect(detached_frames[key] == 0,
			"%s keeps its shoes connected to its body while moving (%d detached frames)" % [key, detached_frames[key]])
		cycles[key] = _motion_masks(cycles[key])
	var humans := cycles.keys()
	for i in humans.size():
		for j in range(i):
			var first: Array = cycles[humans[i]]
			var second: Array = cycles[humans[j]]
			_expect(not _contains_gait(first, second) or not _contains_gait(second, first),
				"%s and %s move their legs differently" % [humans[i], humans[j]])


func _shoe_row(body: Image) -> int:
	# The floor shadow is translucent even where the shoe touches it.
	for bottom in range(body.get_height() - 1, 35, -1):
		var grounded := 0
		for x in body.get_width():
			grounded += int(body.get_pixel(x, bottom).a > 0.90)
		if grounded >= 3:
			return bottom
	return -1


func _walk_leg_mask(body: Image, bottom: int) -> PackedByteArray:
	const LEG_HEIGHT := 36
	var mask := PackedByteArray()
	if bottom < LEG_HEIGHT:
		return mask
	# Align on the lowest shoe to remove vertical bob.
	mask.resize(body.get_width() * LEG_HEIGHT)
	for y in LEG_HEIGHT:
		for x in body.get_width():
			mask[y * body.get_width() + x] = int(body.get_pixel(x, bottom - LEG_HEIGHT + 1 + y).a > 0.90)
	return mask


func _has_detached_leg(body: Image, bottom: int) -> bool:
	if bottom < 64:
		return true
	var width := body.get_width()
	var start := bottom - 60
	var solid := _body_mask(body)
	var connected := PackedVector2Array()
	for x in width:
		if solid[start * width + x]:
			connected.append(Vector2(x, start))
			solid[start * width + x] = 0
	var next := 0
	while next < connected.size():
		var at := Vector2i(connected[next])
		next += 1
		for y in range(maxi(start, at.y - 1), mini(bottom + 1, at.y + 2)):
			for x in range(maxi(0, at.x - 1), mini(width, at.x + 2)):
				if solid[y * width + x]:
					connected.append(Vector2(x, y))
					solid[y * width + x] = 0
	var detached := 0
	for y in range(bottom - 23, bottom + 1):
		for x in width:
			detached += solid[y * width + x]
	return detached >= 24


func _body_mask(image: Image, min_alpha := 0.90) -> PackedByteArray:
	var mask := PackedByteArray()
	var width := image.get_width()
	mask.resize(width * image.get_height())
	for y in image.get_height():
		for x in width:
			mask[y * width + x] = int(image.get_pixel(x, y).a > min_alpha)
	return mask


func _masks_differ(first: PackedByteArray, second: PackedByteArray, difference := 0.10) -> bool:
	if first.is_empty():
		return false
	var occupied := 0
	var changed := 0
	for i in first.size():
		occupied += int(first[i] or second[i])
		changed += int(first[i] != second[i])
	return float(changed) > difference * occupied


func _motion_masks(poses: Array) -> Array:
	if poses.is_empty():
		return []
	# Remove pixels shared by every phase so a decorative silhouette cannot distinguish two cycles.
	var stationary: PackedByteArray = poses[0].duplicate()
	for pose: PackedByteArray in poses:
		for i in stationary.size():
			stationary[i] &= pose[i]
	var moving_poses := []
	for pose: PackedByteArray in poses:
		var moving := pose.duplicate()
		for i in stationary.size():
			moving[i] ^= stationary[i]
		moving_poses.append(moving)
	return moving_poses


func _contains_gait(first: Array, second: Array) -> bool:
	if first.is_empty() or second.is_empty():
		return false
	for pose: PackedByteArray in first:
		var has_match := false
		for candidate: PackedByteArray in second:
			if not _masks_differ(pose, candidate, 0.22):
				has_match = true
				break
		if not has_match:
			return false
	return true


func _check_human_combat_poses() -> void:
	_time = DRIVE_SAMPLE
	var human_keys := []
	var silhouettes := {}
	for key in _keys:
		var foe: Combat.Fighter = _cases[key]
		foe.pose = "idle"
		if foe.kind < Station.CART_KIND:
			human_keys.append(key)
			silhouettes[key] = {}
	for pose in ["idle", "walk", "warn", "attack", "hurt", "defeat"]:
		_defeat = pose == "defeat"
		for key in human_keys:
			var foe: Combat.Fighter = _cases[key]
			foe.facing = 1
			_set_human_pose(foe, pose, 0.18 if pose == "attack" else 0.82)
		var right := await _image()
		for key in human_keys:
			var foe: Combat.Fighter = _cases[key]
			foe.facing = -1
		var left := await _image()
		for key in human_keys:
			var feet := _cell(_keys.find(key)) + CELL_FEET
			var body := Rect2i(feet + Vector2i(-70, -186), Vector2i(140, 174))
			# The defeat burst has independent particles around the waist and floor.
			var mirror_area := Rect2i(body.position, Vector2i(body.size.x, 77)) if _defeat else body
			var reflected := left.get_region(mirror_area)
			reflected.flip_x()
			var right_mask := _body_mask(right.get_region(body), 0.69)
			var left_mask := _body_mask(reflected, 0.69)
			var mirror_mask := _body_mask(right.get_region(mirror_area), 0.69) if _defeat else right_mask
			_expect(not _masks_differ(mirror_mask, left_mask, 0.055), "%s mirrors its %s silhouette" % [key, pose])
			if not _defeat:
				var bar := Rect2i(feet + Vector2i(-38, -187), Vector2i(76, 11))
				if key == "02-kingpin":
					bar = Rect2i(feet + Vector2i(-80, -198), Vector2i(160, 13))
				_expect(not right.get_region(bar).get_used_rect().has_area() and not left.get_region(bar).get_used_rect().has_area(),
					"%s leaves space for its health bar during %s" % [key, pose])
			if pose in ["warn", "attack", "hurt", "defeat"]:
				var poses: Dictionary = silhouettes[key]
				for earlier in poses:
					_expect(_masks_differ(right_mask, poses[earlier], 0.08),
						"%s changes its body shape between %s and %s" % [key, earlier, pose])
			if pose != "walk":
				silhouettes[key][pose] = right_mask
		if pose not in ["warn", "attack"]:
			continue
		for key in human_keys:
			var foe: Combat.Fighter = _cases[key]
			foe.facing = 1
			_set_human_pose(foe, pose, 0.82 if pose == "attack" else 0.18)
		var another_phase := await _image()
		for key in human_keys:
			var foe: Combat.Fighter = _cases[key]
			if pose == "attack" and foe.pose != "charge":
				continue
			var feet := _cell(_keys.find(key)) + CELL_FEET
			var body := Rect2i(feet + Vector2i(-70, -186), Vector2i(140, 174))
			var first: PackedByteArray = silhouettes[key][pose]
			var later := _body_mask(another_phase.get_region(body), 0.69)
			_expect(_masks_differ(first, later, 0.07),
				"%s animates its body between early and late %s" % [key, foe.pose])
	_defeat = false


func _set_human_pose(foe: Combat.Fighter, pose: String, progress: float) -> void:
	foe.street_move = foe._style
	foe.pose = pose
	var duration := 0.0
	match pose:
		"warn":
			duration = float(Combat.street_attack(foe.street_move).get("warn", Station.MELEE_WARN))
		"attack":
			var rush := foe.street_move == "dash" or Combat.street_attack(foe.street_move).has("rush")
			foe.pose = "charge" if rush else "punch"
			duration = Combat.charge_time(foe) if rush else 0.22
		"hurt":
			duration = 0.21
	foe._pose_time = duration * (1.0 - progress)


func _check_local_humans(idle: Image, warning: Image, defeat: Image) -> void:
	for key in LOCAL_HUMANS:
		_expect(_cases.has(key), "%s is discovered in a street wave" % key)
		if not _cases.has(key):
			return
		var foe: Combat.Fighter = _cases[key]
		foe.facing = 1
		foe.pose = "walk"
	_time = 0.05
	var first_step := await _image()
	_time = 0.21
	var next_step := await _image()
	for key in LOCAL_HUMANS:
		var portrait := _portrait(_keys.find(key))
		var feet := Rect2i(portrait.position + CELL_FEET - Vector2i(61, 44), Vector2i(118, 38))
		_expect(first_step.get_region(feet).get_data() != next_step.get_region(feet).get_data(),
			"%s changes foot positions over its walk cycle" % key)
		var foe: Combat.Fighter = _cases[key]
		foe.pose = "charge" if key == "01-skater" else "punch"
		foe._pose_time = 0.19
	var attack := await _image()
	for key in LOCAL_HUMANS:
		var foe: Combat.Fighter = _cases[key]
		foe.pose = "hurt"
	var hurt := await _image()
	for key in LOCAL_HUMANS:
		var portrait := _portrait(_keys.find(key))
		var views := {}
		for image in [idle, warning, attack, hurt, defeat]:
			var tile: Image = image.get_region(portrait)
			_expect(_material_shades(tile, 0.7, 0) >= 17, "%s shows shaded materials" % key)
			views[hash(tile.get_data())] = true
		_expect(views.size() == 5, "%s has distinct idle, wind-up, attack, hurt and defeat poses" % key)


func _check_local_human_attacks(output: String) -> void:
	var feet := Vector2i(320, 190)
	var region := Rect2i(feet - Vector2i(200, 176), Vector2i(400, 192))
	var sheet := Image.create_empty(800, 576, false, Image.FORMAT_RGBA8)
	for i in LOCAL_HUMANS.size():
		var key: String = LOCAL_HUMANS[i]
		if not _cases.has(key):
			continue
		var sample: Combat.Fighter = _cases[key]
		_human_foe = Combat.Fighter.new(Vector2(feet), 90, sample.kind, 1, sample._style)
		_human_foe.street_move = sample._style
		_human_foe.pose = "charge" if key == "01-skater" else "punch"
		_human_foe._pose_time = Combat.charge_time(_human_foe) if key == "01-skater" else 0.22
		var right := (await _image()).get_region(region)
		_human_foe.facing = -1
		var left := (await _image()).get_region(region)
		sheet.blit_rect(right, Rect2i(Vector2i.ZERO, region.size), Vector2i(0, i * region.size.y))
		sheet.blit_rect(left, Rect2i(Vector2i.ZERO, region.size), Vector2i(region.size.x, i * region.size.y))
		_check_attack_mirror(right, left, key)
		if key != "01-skater":
			var reach := 180 if key == "01-mummy" else 135
			var tip := right.get_region(Rect2i(198 + reach - 10, 56, 14, 98))
			_expect(tip.get_used_rect().has_area(), "%s shows its weapon near hit range" % key)
			var extent := right.get_used_rect().end.x - region.size.x / 2
			_expect(extent + 8 <= CELL.x - CELL_FEET.x, "%s stays inside its attack sheet cell" % key)
	_human_foe = null
	if not output.is_empty():
		_expect(sheet.save_png(output + "-human-attacks.png") == OK, "writes mirrored human attack poses")


func _check_attack_mirror(right: Image, left: Image, label: String) -> void:
	left.flip_x()
	var differences := 0
	for y in right.get_height():
		for x in right.get_width():
			if absf(right.get_pixel(x, y).a - left.get_pixel(x, y).a) > 0.5:
				differences += 1
	_expect(differences < 42, "%s mirrors its body, gear and attack effects" % label)


func _check_human_charge_cycles(output: String) -> void:
	const CHARGE_PHASES := 6
	var feet := Vector2i(320, 600)
	var region := Rect2i(feet - Vector2i(200, 176), Vector2i(400, 192))
	var torso := Rect2i(Vector2i(160, 8), Vector2i(112, 120))
	for key in ["01-dash", "02-dash", "01-skater"]:
		if not _cases.has(key):
			continue
		var sample: Combat.Fighter = _cases[key]
		var game := Combat.new()
		game.started = true
		game.station.active = true
		_human_foe = Combat.Fighter.new(Vector2(feet) - Vector2(10, 0), 90, sample.kind, 1, sample._style)
		_human_foe.pose = "warn"
		_human_foe._pose_time = DT * 0.5
		_human_foe._visible_time = Station.ENTRY_PROTECTION
		_human_foe.street_move = sample._style
		game.enemies.append(_human_foe)
		game.hero.pos = _human_foe.pos + Vector2(40, 0)
		var hp_before := game.hero.hp
		game.step(DT, Vector2.ZERO, false, false, false, 0.0)
		_expect(_human_foe.pose == "charge" and game.hero.hp == hp_before, "%s starts its charge before moving" % key)
		game.step(DT, Vector2.ZERO, false, false, false, 0.0)
		_expect(_human_foe.pose == "charge" and game.hero.hp < hp_before, "%s hits at 40 px on the first charge tick" % key)
		var first_hit := hash(_body_mask((await _image()).get_region(region), 0.75))

		_human_foe.pose = "walk"
		var walking := {}
		for i in 24:
			_time = (i + 0.5) / 24.0
			walking[hash(_body_mask((await _image()).get_region(region), 0.75))] = true
		_expect(not walking.has(first_hit), "%s attacks with a dedicated silhouette when the charge first does damage" % key)

		_human_foe.pose = "charge"
		var phases := {}
		var overlaps_walk := false
		var sheet := Image.create_empty(region.size.x * CHARGE_PHASES, region.size.y * 2, false, Image.FORMAT_RGBA8)
		for i in CHARGE_PHASES:
			var progress := (i + 0.5) / CHARGE_PHASES
			_human_foe._pose_time = Combat.charge_time(_human_foe) * (1.0 - progress)
			_human_foe.facing = 1
			var right := (await _image()).get_region(region)
			_human_foe.facing = -1
			var left := (await _image()).get_region(region)
			var tile := Rect2i(Vector2i.ZERO, region.size)
			sheet.blit_rect(right, tile, Vector2i(i * region.size.x, 0))
			sheet.blit_rect(left, tile, Vector2i(i * region.size.x, region.size.y))
			_check_attack_mirror(right, left, "%s charge frame %d" % [key, i + 1])
			var silhouette := hash(_body_mask(right, 0.75))
			phases[hash(right.get_region(torso).get_data())] = true
			overlaps_walk = overlaps_walk or walking.has(silhouette)
		_expect(phases.size() == CHARGE_PHASES, "%s changes its body through all six charge frames" % key)
		_expect(not overlaps_walk, "%s keeps its charge and walk poses distinct" % key)
		if key == "01-skater" and not output.is_empty():
			_expect(sheet.save_png(output + "-skater-charge.png") == OK, "writes the skater charge cycle")
	_human_foe = null


func _check_human_defeat_spin() -> void:
	_human_foe = Combat.Fighter.new(Vector2(320, 400), 90, 1, 1, "skater")
	var region := Rect2i(80, 90, 490, 360)
	_defeat = true
	for direction in [1, -1]:
		_human_foe.facing = -direction
		_time = 0.11
		var early_axis := _defeat_body_axis((await _image()).get_region(region))
		_time = 0.23
		var mid_axis := _defeat_body_axis((await _image()).get_region(region))
		var rotation := wrapf(mid_axis - early_axis, -PI * 0.5, PI * 0.5)
		_expect(absf(rotation - direction * 0.496) < 0.10,
			"skater defeat rotates with the burst toward %d (measured %.1f degrees)" % [direction, rad_to_deg(rotation)])
	_defeat = false
	_human_foe = null


func _defeat_body_axis(image: Image) -> float:
	# Isolate the skater's blue gear from yellow and smoke-colored particles.
	var count := 0
	var total := Vector2.ZERO
	var products := Vector3.ZERO
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			if pixel.a > 0.42 and pixel.b > pixel.r + 0.07:
				count += 1
				total += Vector2(x, y)
				products += Vector3(x * x, y * y, x * y)
	_expect(count > 1000, "defeat burst shows enough of the skater to measure its angle")
	if count == 0:
		return 0.0
	var center := total / count
	var cov := products / count - Vector3(center.x * center.x, center.y * center.y, center.x * center.y)
	return atan2(2.0 * cov.z, cov.x - cov.y) * 0.5


func _check_patrol_guard() -> void:
	var patrols := ["09", "09-elite"]
	for pose in ["idle", "walk"]:
		for key in patrols:
			var foe: Combat.Fighter = _cases[key]
			foe.pose = pose
			foe._recovery = 0.0
		var ready := await _image()
		for key in patrols:
			var foe: Combat.Fighter = _cases[key]
			foe._recovery = 0.4
		var recovering := await _image()
		for key in patrols:
			var index := _keys.find(key)
			var feet := _cell(index) + CELL_FEET
			var shield := Rect2i(feet + Vector2i(35, -65), Vector2i(50, 45))
			_expect(hash(ready.get_region(shield).get_data()) != hash(recovering.get_region(shield).get_data()),
				"%s front shield signals block readiness during %s" % [key, pose])
	for key in patrols:
		var foe: Combat.Fighter = _cases[key]
		foe._recovery = 0.0


func _check_defeat_variants() -> Image:
	_defeat = true
	var image := await _image()
	for pair in [["01", "01-dash"], ["02", "02-heavy"], ["02", "02-kingpin"], ["09", "09-elite"]]:
		var base := image.get_region(_portrait(_keys.find(pair[0])))
		var variant := image.get_region(_portrait(_keys.find(pair[1])))
		_expect(hash(base.get_data()) != hash(variant.get_data()), "%s stays distinct when defeated" % pair[1])
	_check_machine_surfaces(image, "defeat", 0.74)
	_defeat = false
	return image


func _check_machine_surfaces(image: Image, pose: String, min_alpha := 0.9) -> void:
	for i in _keys.size():
		var foe: Combat.Fighter = _cases[_keys[i]]
		if foe.kind < Station.LOADER_KIND:
			continue
		_expect(_material_shades(image.get_region(_portrait(i)), min_alpha) >= 160,
			"%s renders shaded surfaces during %s" % [_keys[i], pose])
		if pose != "defeat":
			var feet := _cell(i) + CELL_FEET
			# The gameplay health bar occupies these coordinates above the machine.
			var height := 230 if foe.kind in [Station.KIOSK_KIND, Station.GHOST_KIND, Station.GUARDIAN_KIND, Station.PASSENGER_KIND, Station.SON_KIND] else 159
			var bar := image.get_region(Rect2i(feet + Vector2i(-39, -height), Vector2i(78, 11)))
			_expect(bar.get_used_rect().size == Vector2i.ZERO,
				"%s leaves its health bar clear during %s" % [_keys[i], pose])


func _check_machine_facing() -> void:
	for foe: Combat.Fighter in _cases.values():
		foe.pose = "idle"
	var right := await _image()
	for foe: Combat.Fighter in _cases.values():
		foe.facing = -1
	var left := await _image()
	for i in _keys.size():
		var foe: Combat.Fighter = _cases[_keys[i]]
		if foe.kind < Station.CART_KIND:
			continue
		var centered := Rect2i(_cell(i) + Vector2i(CELL_FEET.x - 100, 0), Vector2i(200, CELL.y - 3))
		var first := right.get_region(centered)
		var second := left.get_region(centered)
		second.flip_x()
		var different := 0
		for y in centered.size.y:
			for x in centered.size.x:
				if absf(first.get_pixel(x, y).a - second.get_pixel(x, y).a) > 0.5:
					different += 1
		_expect(different < 100, "%s mirrors the whole machine when it turns" % _keys[i])


func _check_pearl_spray() -> void:
	_time = 0.0
	var feet := Vector2(320, 190)
	_pearl_foe = Combat.Fighter.new(feet, 86, Station.PEARL_KIND, 1, "pearl")
	_pearl_foe.street_move = "pearl"
	for facing in [1, -1]:
		_pearl_foe.facing = facing
		var forward := Rect2i(526 if facing == 1 else 68, 92, 46, 104)
		var backward := Rect2i(68 if facing == 1 else 526, 92, 46, 104)
		_pearl_foe.pose = "warn"
		_pearl_foe._pose_time = 0.9
		var initial := await _image()
		_pearl_foe._pose_time = 0.44
		var feeding := await _image()
		var lid := Rect2i(Vector2i(feet) + Vector2i(-24, -108), Vector2i(48, 12))
		var newly_covered := 0
		for y in range(lid.position.y, lid.end.y):
			for x in range(lid.position.x, lid.end.x):
				if initial.get_pixel(x, y).a < 0.1 and feeding.get_pixel(x, y).a > 0.7:
					newly_covered += 1
		_expect(newly_covered > 90, "film moves across the cup lid during early wind-up")
		_pearl_foe._pose_time = 0.08
		var windup := await _image()
		var sealer := Rect2i(220, 36, 200, 160)
		_expect(initial.get_region(sealer).get_data() != windup.get_region(sealer).get_data(),
			"pearl sealer animates during pressure buildup")
		_expect(not windup.get_region(forward).get_used_rect().has_area(),
			"pearl wind-up holds the spray inside the sealer")
		_pearl_foe.pose = "punch"
		_pearl_foe._pose_time = 0.22
		var release := await _image()
		_expect(release.get_region(forward).get_used_rect().has_area(),
			"pearl spray appears at the far end of the locked lane on the first attack frame")
		_expect(not release.get_region(backward).get_used_rect().has_area(),
			"pearl spray faces the locked attack direction")
		var past_reach := Rect2i(572 if facing == 1 else 32, 92, 36, 104)
		_expect(not release.get_region(past_reach).get_used_rect().has_area(),
			"pearl spray stops at the end of the 252 px lane")
		_pearl_foe._pose_time = 0.02
		var returning := await _image()
		var raised := _press_bottom(initial, Vector2i(feet), facing)
		var down := _press_bottom(windup, Vector2i(feet), facing)
		var firing := _press_bottom(release, Vector2i(feet), facing)
		var back_up := _press_bottom(returning, Vector2i(feet), facing)
		_expect(raised < 0 and down < 0 and firing < 0 and back_up < 0,
			"pearl press is visible before, during and after the shot")
		_expect(down - raised >= 12 and firing - raised >= 12 and firing - back_up >= 12,
			"pearl press facing %d closes before spray and rises again (bottom offsets %s)" % [facing, [raised, down, firing, back_up]])
		_pearl_foe.pose = "hurt"
		var hurt := await _image()
		_expect(_material_shades(hurt.get_region(sealer), 0.9) > 90,
			"pearl sealer keeps its drawn chassis while recoiling")
		_expect(not hurt.get_region(forward).get_used_rect().has_area(),
			"pearl sealer stops spraying when hurt")
	_pearl_foe = null


func _press_bottom(image: Image, feet: Vector2i, facing: int) -> int:
	# Follow the solid piston from the fixed crossbar to the gap above the
	# cup rim. The ribbon spanning that gap is translucent.
	var bottom := 0
	for y in range(-120, -96):
		var pixels := 0
		for x in range(9, 24):
			var screen_x := feet.x + x * facing - int(facing == -1)
			pixels += int(image.get_pixel(screen_x, feet.y + y).a > 0.97)
		if pixels < 5:
			break
		bottom = y
	return bottom


func _check_clear_windup_floor() -> void:
	var original_size := _viewport.size
	_viewport.size = Vector2i(1100, 240)
	_floor_camera_x = 300.0
	for source: Array in _spawn_styles:
		var kind: int = source[0]
		var style: String = source[1]
		_floor_foe = Combat.Fighter.new(Vector2(850, 120), 100, kind, 1, style)
		_floor_foe.elite = source[2]
		_floor_foe.pose = "warn"
		var moves := [style]
		if _floor_foe.elite:
			moves.append("forks")
		if style == "kingpin":
			moves.append("kingpin_jab")
		if style == "patrol":
			moves.append("riposte")
		if style == "tow":
			moves.append("return")
		if kind == Station.GUARDIAN_KIND:
			moves.append("hush")
		if kind == Station.KIOSK_KIND:
			moves.append("ram")
		if kind == Station.GHOST_KIND:
			moves.append("sweep")
		for move: String in moves:
			_floor_foe.rush_return = move == "return"
			_floor_foe._rush_lane = 165.0
			_floor_foe.street_move = style if _floor_foe.rush_return else move
			var strike := Combat.street_attack(_floor_foe.street_move)
			var duration := Station.CART_WARN if kind == Station.CART_KIND else float(strike.get("warn", Station.MELEE_WARN))
			for facing in [-1, 1]:
				_floor_foe.facing = facing
				for fraction in [0.85, 0.17]:
					_floor_foe._pose_time = duration * fraction
					var frame := await _image()
					_expect(not frame.get_used_rect().has_area(),
						"%s move %s facing %d keeps the floor clear at %.2f remaining" % [source, move, facing, fraction])
	_floor_foe = null
	_floor_camera_x = 0.0
	_viewport.size = original_size


func _check_quake_front() -> void:
	var half_size := Vector2i(Station.QUAKE_HALF_WIDTH, Station.QUAKE_LANE)
	for facing in [1, -1]:
		_quake_facing = facing
		for travel in [0, 71]:
			_quake_pos = Vector2(160 + travel * facing + 0.25, 100.125)
			_time = 0.10 + travel / 520.0
			var frame := await _image()
			var center := Vector2i(_quake_pos.round())
			var bounds := Rect2i(center - half_size, 2 * half_size)
			var label := "container quake facing %d after %d px" % [facing, travel]
			_expect(frame.get_used_rect() == bounds, label + " follows the full moving hit bounds")
			var covers_lane := true
			for x in [-20, 20]:
				for y in [-60, 0, 60]:
					covers_lane = covers_lane and frame.get_pixelv(center + Vector2i(x, y)).a >= 0.12
			_expect(covers_lane, label + " signals both sides of the crack across the lane")
	_quake_facing = 0


func _draw_mobs() -> void:
	if _floor_foe != null:
		StreetEnemiesView.draw_contact(_canvas, _floor_foe, _floor_camera_x)
		return
	if _quake_facing != 0:
		StreetEnemiesView.quake(_canvas, _quake_pos, _quake_facing, _time)
		return
	if _human_foe != null:
		if _defeat:
			_station_view.reset()
			_station_view.defeat(_human_foe.pos, _human_foe.kind, -_human_foe.facing, _human_foe._style, false, _human_stop)
			_station_view.tick(_time)
			_station_view.draw_effects(_canvas, 0.0)
		elif _human_foe.pose == "knocked_down":
			_station_view.knockdown(_canvas, _human_foe, _human_foe.pos, 0.55, -_human_foe.facing, _human_stop)
		else:
			StreetEnemiesView.draw_enemy(_canvas, _human_foe.pos, _human_foe, _time, _human_stop)
		return
	if _pearl_foe != null:
		StreetEnemiesView.draw_enemy(_canvas, _pearl_foe.pos, _pearl_foe, _time)
		return
	for i in _keys.size():
		var foe: Combat.Fighter = _cases[_keys[i]]
		var feet := Vector2(_cell(i) + CELL_FEET)
		var stop := 1 if foe._style == "kingpin" else -1
		if foe.kind == Station.STALL_KIND:
			stop = _stall_stop
		if _defeat and foe.kind in [Station.PASSENGER_KIND, Station.SON_KIND]:
			var progress := Station.new(29 if foe.kind == Station.PASSENGER_KIND else 25)
			progress.port_pos = feet
			progress.port_facing = foe.facing
			progress.play_port_clue(0.06)
			_station_view.draw_port(_canvas, progress, 0.0)
			continue
		if _defeat and foe.kind == Station.GHOST_KIND:
			foe.pose = "wait"
			StreetEnemiesView.draw_enemy(_canvas, feet, foe, _time)
		elif _defeat:
			_station_view.reset()
			_station_view.defeat(feet, foe.kind, -foe.facing, foe._style, foe.elite, stop)
			_station_view.tick(0.06)
			_station_view.draw_effects(_canvas, 0.0)
		elif foe.pose == "knocked_down":
			_station_view.knockdown(_canvas, foe, feet, 0.55, -foe.facing, stop)
		elif foe.kind >= Station.CART_KIND and foe.kind < Station.PATROL_KIND:
			_station_view.local_enemy(_canvas, feet, foe.kind, foe.facing, foe.pose, foe._pose_time, _time, foe.street_move, 0, stop)
		else:
			StreetEnemiesView.draw_enemy(_canvas, feet, foe, _time, stop)


func _material_shades(tile: Image, min_alpha: float, color_shift := 4) -> int:
	var shades := {}
	for y in tile.get_height():
		for x in tile.get_width():
			var pixel := tile.get_pixel(x, y)
			if pixel.a < min_alpha:
				continue
			var shade := (pixel.r8 >> color_shift) << 16 | (pixel.g8 >> color_shift) << 8 | (pixel.b8 >> color_shift)
			shades[shade] = true
	return shades.size()


func _cell(index: int) -> Vector2i:
	return Vector2i(index % COLUMNS, floori(float(index) / COLUMNS)) * CELL


func _portrait(index: int) -> Rect2i:
	return Rect2i(_cell(index), Vector2i(CELL.x, CELL_FEET.y - 14))


func _image() -> Image:
	_canvas.queue_redraw()
	await RenderingServer.frame_post_draw
	return _viewport.get_texture().get_image()


func _expect(result: bool, description: String) -> void:
	if not result:
		_failures += 1
		printerr("FAIL: ", description)
