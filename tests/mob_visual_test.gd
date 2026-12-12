extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const StationView = preload("res://station_view.gd")
const StreetEnemiesView = preload("res://street_enemies_view.gd")
const CELL := Vector2i(280, 204)
const COLUMNS := 6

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
	var arguments := OS.get_cmdline_user_args()
	if not arguments.is_empty():
		_expect(idle.save_png(arguments[0] + "-idle.png") == OK, "writes idle contact sheet")
		_expect(warning.save_png(arguments[0] + "-warn.png") == OK, "writes warning contact sheet")
		print(_keys)
	await _check_defeat_variants()
	await _check_charge_lane()
	print("Mob visuals: %d silhouettes and wind-ups, defeat variants, charge lane, %d failures" % [_keys.size(), _failures])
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


func _check_defeat_variants() -> void:
	_defeat = true
	var image := await _image()
	for pair in [["01", "01-dash"], ["02", "02-heavy"], ["09", "09-elite"]]:
		var base := image.get_region(_portrait(_keys.find(pair[0])))
		var variant := image.get_region(_portrait(_keys.find(pair[1])))
		_expect(hash(base.get_data()) != hash(variant.get_data()), "%s stays distinct when defeated" % pair[1])
	_defeat = false


func _check_charge_lane() -> void:
	_lane_foe = Combat.Fighter.new(Vector2(120, 100), 100, Station.TOW_KIND, 1, "tow")
	_lane_foe.pose = "warn"
	_lane_foe.street_move = "tow"
	_time = 0.0
	var first := await _image()
	_time = 0.18
	var later := await _image()
	_expect(absf(first.get_pixel(160, 100).a - 0.4) < 0.02,
		"charge warning still shades the lane")
	_expect(first.get_pixel(158, 75).a > 0.9, "charge warning still marks the lane edge")
	_expect(hash(first.get_data()) == hash(later.get_data()), "charge warning has no traveling arrow")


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
