extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const StationView = preload("res://station_view.gd")
const StreetEnemiesView = preload("res://street_enemies_view.gd")
const CELL := Vector2i(280, 244)
const COLUMNS := 6
const DRIVE_SAMPLE := 0.08

var _viewport := SubViewport.new()
var _canvas := Node2D.new()
var _station_view := StationView.new()
var _cases: Dictionary = {}
var _keys: Array = []
var _time := 0.0
var _failures := 0
var _lane_foe: Combat.Fighter
var _defeat := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Mob visual test needs a renderer. Run without --headless.")
		quit(1)
		return
	for stop in range(28):
		if not Station.is_street(stop):
			continue
		for roll in range(32):
			for wave: Dictionary in Station.new(stop, roll).waves:
				for spawn: Array in wave.foes:
					_add_spawn(spawn)
				if wave.has("rear"):
					_add_spawn(wave.rear)
	_keys = _cases.keys()
	_keys.sort()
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
		var tile := idle.get_region(_portrait(i))
		var mask := tile.duplicate() as Image
		for y in mask.get_height():
			for x in mask.get_width():
				mask.set_pixel(x, y, Color.WHITE if tile.get_pixel(x, y).a > 0.75 else Color.TRANSPARENT)
		_expect(mask.get_used_rect().size.y > 55, "%s draws a visible body above its shadow" % key)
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
	await _check_elite_loader_throw(attack)
	var defeat := await _check_defeat_variants()
	await _check_machine_movement(idle)
	await _check_patrol_guard()
	await _check_machine_facing()
	var arguments := OS.get_cmdline_user_args()
	if not arguments.is_empty():
		_expect(idle.save_png(arguments[0] + "-idle.png") == OK, "writes idle contact sheet")
		_expect(warning.save_png(arguments[0] + "-warn.png") == OK, "writes warning contact sheet")
		_expect(attack.save_png(arguments[0] + "-attack.png") == OK, "writes attack contact sheet")
		_expect(defeat.save_png(arguments[0] + "-defeat.png") == OK, "writes defeat contact sheet")
		print(_keys)
	await _check_charge_lane()
	print("Mob visuals: %d silhouettes and wind-ups, modeled machines through movement, attack and defeat, guard, facing, charge lane, %d failures" % [_keys.size(), _failures])
	quit(int(_failures > 0))


func _add_spawn(spawn: Array) -> void:
	var kind: int = spawn[2]
	var style: String = spawn[3] if spawn.size() > 3 else ""
	var elite: bool = kind == Station.ELITE_KIND or (spawn.size() > 4 and spawn[4])
	var role := style if kind < Station.CART_KIND and style in ["dash", "heavy"] else ""
	var key := "%02d%s%s" % [kind, "-" + role if not role.is_empty() else "", "-elite" if elite else ""]
	if _cases.has(key):
		return
	var foe := Combat.Fighter.new(Vector2.ZERO, spawn[1], kind, 1, style)
	foe.elite = elite
	_cases[key] = foe


func _check_attacks(idle: Image) -> Image:
	for foe: Combat.Fighter in _cases.values():
		match foe.street_move:
			"loader":
				foe.pose = "throw"
			"tow", "gurney", "courier":
				foe.pose = "charge"
			"broadcast":
				foe.pose = "broadcast"
			"container":
				foe.pose = "quake"
			"pulse":
				foe.pose = "pulse"
			"stall":
				foe.pose = "canopy"
			_:
				foe.pose = "punch"
		foe._pose_time = 0.19
	var image := await _image()
	_check_machine_surfaces(image, "attack")
	for i in _keys.size():
		var foe: Combat.Fighter = _cases[_keys[i]]
		if foe.kind >= Station.LOADER_KIND:
			_expect(hash(image.get_region(_portrait(i)).get_data()) != hash(idle.get_region(_portrait(i)).get_data()),
				"%s changes visibly while attacking" % _keys[i])
	return image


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
	var feet := Vector2i(CELL.x / 2 - 10, CELL.y - 19)
	for y in range(-38, -16):
		for x in range(43, 96):
			if cargo_attack.get_pixelv(feet + Vector2i(x, y)).to_rgba32() == StationView.SMOKE.to_rgba32():
				smoke_pixels += 1
	_expect(smoke_pixels >= 65, "elite loader shows a visible smoke trail as the box leaves")
	_expect(hash(cargo_attack.get_data()) != hash(forks.get_region(portrait).get_data()),
		"elite cargo launch differs visibly from the fork strike")
	_expect(hash(cargo_attack.get_data()) != hash(attack.get_region(_portrait(_keys.find("07"))).get_data()),
		"elite loader remains visually distinct from the ordinary loader while throwing")


func _check_machine_movement(idle: Image) -> void:
	_time = DRIVE_SAMPLE
	for foe: Combat.Fighter in _cases.values():
		foe.pose = "walk"
	var image := await _image()
	_check_machine_surfaces(image, "movement")
	for i in _keys.size():
		var foe: Combat.Fighter = _cases[_keys[i]]
		if foe.kind >= Station.LOADER_KIND:
			_expect(hash(image.get_region(_portrait(i)).get_data()) != hash(idle.get_region(_portrait(i)).get_data()),
				"%s moves visibly while driving" % _keys[i])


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
			var feet := _cell(index) + Vector2i(CELL.x / 2 - 10, CELL.y - 19)
			var shield := Rect2i(feet + Vector2i(35, -65), Vector2i(50, 45))
			_expect(hash(ready.get_region(shield).get_data()) != hash(recovering.get_region(shield).get_data()),
				"%s front shield signals block readiness during %s" % [key, pose])
	for key in patrols:
		var foe: Combat.Fighter = _cases[key]
		foe._recovery = 0.0


func _check_defeat_variants() -> Image:
	_defeat = true
	var image := await _image()
	for pair in [["01", "01-dash"], ["02", "02-heavy"], ["09", "09-elite"]]:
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
			"%s renders shaded machine surfaces during %s" % [_keys[i], pose])
		if pose != "defeat":
			var feet := _cell(i) + Vector2i(CELL.x / 2 - 10, CELL.y - 19)
			# The gameplay health bar occupies these coordinates above the machine.
			var bar := image.get_region(Rect2i(feet + Vector2i(-39, -159), Vector2i(78, 11)))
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
		if foe.kind < Station.LOADER_KIND:
			continue
		var centered := Rect2i(_cell(i) + Vector2i(30, 0), Vector2i(200, CELL.y - 33))
		var first := right.get_region(centered)
		var second := left.get_region(centered)
		second.flip_x()
		var different := 0
		for y in centered.size.y:
			for x in centered.size.x:
				if absf(first.get_pixel(x, y).a - second.get_pixel(x, y).a) > 0.5:
					different += 1
		_expect(different < 100, "%s mirrors the whole machine when it turns" % _keys[i])


func _check_charge_lane() -> void:
	for sample in [
		[Station.TOW_KIND, "tow", 25, false], [Station.TOW_KIND, "tow", 25, true],
		[Station.GURNEY_KIND, "gurney", 25, false], [Station.COURIER_KIND, "courier", 25, false],
		[Station.CONTAINER_KIND, "container", 64, false],
	]:
		var return_pass: bool = sample[3]
		var label: String = sample[1] + (" return" if return_pass else "")
		_lane_foe = Combat.Fighter.new(Vector2(120, 100), 100, sample[0], 1, sample[1])
		_lane_foe.pose = "warn"
		_lane_foe.street_move = sample[1]
		_lane_foe.rush_return = return_pass
		_lane_foe._rush_lane = 145.0
		var lane: int = sample[2]
		_time = 0.0
		var first := await _image()
		_time = 0.18
		var later := await _image()
		_expect(first.get_data() == later.get_data(), label + " warning is static")
		var uniform := true
		var continuous := true
		for x in range(135, 229):
			var rise := roundi((x - 120) * Station.TOW_TURN_SPEED / Combat.charge_speed(_lane_foe)) if return_pass else 0
			var center_y := 100 + rise
			for y in range(center_y - lane + 4, center_y + lane - 4):
				uniform = uniform and absf(first.get_pixel(x, y).a - 0.4) < 0.02
			continuous = continuous and first.get_pixel(x, center_y - lane + 1).a > 0.82 \
				and first.get_pixel(x, center_y + lane - 2).a > 0.82
		_expect(uniform, label + " floor warning has a clear shaded interior")
		_expect(continuous, label + " floor warning has continuous edges")

func _draw_mobs() -> void:
	if _lane_foe != null:
		StreetEnemiesView.draw_floor(_canvas, _lane_foe, 0.0, Station.new(13), _time)
		return
	for i in _keys.size():
		var foe: Combat.Fighter = _cases[_keys[i]]
		var feet := Vector2(_cell(i) + Vector2i(CELL.x / 2 - 10, CELL.y - 19))
		if _defeat:
			_station_view.reset()
			_station_view.defeat(feet, foe.kind, -foe.facing, foe._style, foe.elite)
			_station_view.tick(0.06)
			_station_view.draw_effects(_canvas, 0.0)
		elif foe.kind >= Station.CART_KIND and foe.kind < Station.PATROL_KIND:
			_station_view.local_enemy(_canvas, feet, foe.kind, foe.facing, foe.pose, foe._pose_time, _time, foe.street_move)
		else:
			StreetEnemiesView.draw_enemy(_canvas, feet, foe, _time)


func _material_shades(tile: Image, min_alpha: float) -> int:
	var shades := {}
	for y in tile.get_height():
		for x in tile.get_width():
			var pixel := tile.get_pixel(x, y)
			if pixel.a < min_alpha:
				continue
			var shade := (pixel.r8 >> 4) << 8 | (pixel.g8 >> 4) << 4 | (pixel.b8 >> 4)
			shades[shade] = true
	return shades.size()


func _cell(index: int) -> Vector2i:
	return Vector2i(index % COLUMNS, floori(float(index) / COLUMNS)) * CELL


func _portrait(index: int) -> Rect2i:
	return Rect2i(_cell(index), Vector2i(CELL.x, CELL.y - 33))


func _image() -> Image:
	_canvas.queue_redraw()
	await RenderingServer.frame_post_draw
	return _viewport.get_texture().get_image()


func _expect(result: bool, description: String) -> void:
	if not result:
		_failures += 1
		printerr("FAIL: ", description)
