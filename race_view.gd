extends RefCounted

const Race = preload("res://race.gd")
const Hud = preload("res://race_hud.gd")
const Scenery = preload("res://race_scenery.gd")
const MarketWorld = preload("res://market_world.gd")
const RIDERS := preload("res://assets/race/riders.png")
const SKY := preload("res://assets/race/sky.png")

const HALF := 6.4
const HORIZON := 197.0
const CENTER := Vector2(480, 270)
const SCREEN := Transform2D(0.0, Vector2.ONE * (4.0 / 3.0), 0.0, Vector2.ZERO)
const DRAW_DISTANCE := 148.0
const SAMPLES := 164
const ASPHALT := [Color("#534763"), Color("#505568"), Color("#55566d"), Color("#37304d")]
const SHOULDER := [Color("#b28078"), Color("#9d877a"), Color("#697d47"), Color("#684865")]
const SKY_TINT := [Color.WHITE, Color("#dedfbf"), Color("#dcf3ff"), Color("#534d94")]
const INK := Color("#211830")
const CREAM := Color("#fff3d5")
const WARNING := Color("#f1624e")

var _hud := Hud.new()
var _scenery := Scenery.new()
var _market := MarketWorld.new()
var _centers := PackedFloat32Array()
var _slices := PackedVector3Array()
var _vertices := PackedVector2Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()
var _distance := 0.0
var _origin := 0.0
var _focal := 513.0
var _view := 6.16
var _camera := 0.0
var _phase := 0.0


func _init() -> void:
	_centers.resize(SAMPLES)
	_slices.resize(SAMPLES)


func attach(canvas: Node2D) -> void:
	_market.attach(canvas)


func draw(canvas: Node2D, font: Font, race: Race, paused: bool, album: bool, reduced: bool) -> void:
	canvas.draw_set_transform_matrix(SCREEN)
	var modeled := (not album and not reduced and race.mode != "finish"
		and MarketWorld.covers(race.p.s) and _market.is_attached(canvas))
	if not modeled:
		_market.disable()
	if not album:
		_phase = race.clock
		_configure_camera(race.p, reduced)
		if not reduced:
			var bank := -float(race.p.roll)
			var shake := pow(float(race.p.shake), 2.0) * 56.0
			var shift := Vector2(sin(_phase * 93.0), cos(_phase * 81.0)) * shake
			var scale := Vector2.ONE * (1.0 + absf(bank) * 1.96 + shake * 0.006)
			var world := Transform2D(bank, scale, 0.0, CENTER + shift)
			canvas.draw_set_transform_matrix(SCREEN * world.translated_local(-CENTER))
		_draw_road(canvas, race.offset, modeled)
		if modeled:
			_market.paint(canvas, self, race)
		_draw_objects(canvas, font, race, reduced, paused, modeled)
	canvas.draw_set_transform_matrix(SCREEN)
	_hud.draw(canvas, font, race, paused, album)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


func _configure_camera(p: Dictionary, reduced: bool) -> void:
	_distance = p.s
	_origin = floorf(_distance) - 5.0
	var zoom: float = 0.0 if reduced else p.zoom
	_focal = 513.0 - zoom * 38.0
	_view = 6.16 + zoom * 0.22
	_camera = float(p.cam) * HALF * 0.92
	var slope: float = -float(p.lean) * 0.044 - (float(p.x) - float(p.cam)) * 0.13
	var center := 0.0
	for i in range(SAMPLES):
		var s := _origin + i
		if s > _distance:
			slope += Race.curve(s) * 0.0115
			center += slope
		_centers[i] = center
		_slices[i] = _screen_position(s, center)


func _screen_position(s: float, center: float) -> Vector3:
	var scale := _focal / maxf(0.9, s - _distance + _view)
	return Vector3(480.0 + (center - _camera) * scale, HORIZON + 3.24 * scale, scale)


func _project(s: float) -> Vector3:
	var rel := s - _origin
	var i := clampi(floori(rel), 0, SAMPLES - 2)
	return _screen_position(s, lerpf(_centers[i], _centers[i + 1], clampf(rel - i, 0, 1)))


func _draw_road(canvas: Node2D, offset: float, modeled: bool) -> void:
	var zone := Race.zone_index(_distance)
	var sky_color: Color = SKY_TINT[zone]
	var ground: Color = SHOULDER[zone]
	canvas.draw_rect(Rect2(-200, -200, 1360, 1000), ground.darkened(0.29))
	var shift := -fposmod(_camera * 20.0 - offset, 1280.0)
	for tile in range(2):
		canvas.draw_texture_rect(SKY, Rect2(shift + tile * 1280.0, -10, 1280, 207), false, sky_color)
	_vertices.clear()
	_colors.clear()
	for i in range(SAMPLES - 2, -1, -1):
		# The far road occupies only a few scanlines at the horizon.
		if i >= 78 and i % 3 != 0:
			continue
		var a := _slices[i]
		var b := _slices[mini(i + (3 if i >= 78 else 1), SAMPLES - 1)]
		if b.y > 640:
			continue
		var s := int(fposmod(_origin + i, Race.L))
		zone = Race.zone_index(s)
		var dark := s % 6 < 3
		var shoulder: Color = SHOULDER[zone]
		var pavement: Color = ASPHALT[zone]
		_stripe(a, b, -2.14, 2.14, shoulder if dark else shoulder.darkened(0.08))
		if zone == 2:
			_stripe(a, b, -3.28, -1.80, Color("#697173") if dark else Color("#62696c"))
			if s % 24 < 10:
				_stripe(a, b, -2.57, -2.50, CREAM)
		elif s >= 866 and s < 1010:
			var spread := sin((s - 866.0) / 144.0 * PI) * 0.83
			_stripe(a, b, 1.0, 1.09 + spread, pavement.darkened(0.17))
			_stripe(a, b, 1.065 + spread, 1.09 + spread, Color("#dbbda2"))
		_stripe(a, b, -1.065, 1.065, Color("#f4bca8") if dark else Color("#ce5951"))
		_stripe(a, b, -1.0, 1.0, pavement if dark else pavement.darkened(0.075))
		if modeled and s >= 1504 and s <= 1980:
			_draw_market_light(a, b, s)
		if s >= 299 and s < 346:
			_stripe(a, b, -1.08, 1.08, Color("#19163363"))
		for side: float in [-1.0, 1.0]:
			_stripe(a, b, side * 0.936, side * 0.959, Color("#ffd295"))
			if s % 10 < 5:
				_stripe(a, b, side * 0.325, side * 0.351, Color("#e4d6d7"))
			if zone != 2:
				var raised_a := Vector3(a.x, a.y - a.z * 0.60, a.z)
				var raised_b := Vector3(b.x, b.y - b.z * 0.60, b.z)
				if s % 4 == 1:
					var post := _lane_point(raised_a, side * 1.08)
					var right := post + Vector2(a.z * 0.10, 0)
					_quad(post, right, Vector2(right.x, a.y), Vector2(post.x, a.y), INK)
				_stripe(raised_a, raised_b, side * 1.071, side * 1.085, Color("#f0a476"))
		if s < 2:
			for n in range(20):
				_stripe(a, b, n * 0.1 - 1.0, (n + 1) * 0.1 - 1.0, CREAM if (n + s) % 2 else INK)
	_draw_road_markers()
	# Keep painter order, but submit pavement, rails and markings together.
	var count := _vertices.size() / 4
	while _indices.size() < count * 6:
		var base := _indices.size() / 6 * 4
		_indices.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _indices.slice(0, count * 6), _vertices, _colors)


func _draw_market_light(a: Vector3, b: Vector3, s: int) -> void:
	# Narrow bands pick up the lights from the passing awnings.
	for side: float in [-1.0, 1.0]:
		var offset := s + (2 if side < 0 else 0)
		var strength := 0.5 + 0.5 * cos(offset * TAU / 8.0)
		var color := Color("53cfcf") if floori(offset / 8.0) % 4 == 2 else Color("ff9860")
		for band in 4:
			var edge := 0.99 - band * 0.096
			var opacity := (0.035 + 0.033 * strength) * (1.0 - band * 0.22)
			_stripe(a, b, edge * side, (edge - 0.097) * side, Color(color, opacity))
		if s % 3 != 0:
			var x := 0.89 - 0.11 * absf(sin(s * 19.7))
			_stripe(a, b, x * side, (x - 0.055 * strength) * side, Color(color, 0.08))
	var spill := maxf(0, 1.0 - absf(fposmod(s - 1519.0 + 12.0, 24.0) - 12.0) / 5.0)
	if spill > 0.0:
		_stripe(a, b, -0.97, 0.97, Color(1.0, 0.49, 0.18, spill * 0.045))


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	_vertices.append(a)
	_vertices.append(b)
	_vertices.append(c)
	_vertices.append(d)
	for i in 4:
		_colors.append(color)


func _draw_road_markers() -> void:
	for pad: Array in Race.PADS:
		var ahead := _ahead(pad[0])
		if ahead < -3.8 or ahead > DRAW_DISTANCE:
			continue
		var s: float = _distance + ahead
		var x: float = pad[1]
		for row in range(-4, 4):
			if ahead + row < -4.0:
				continue
			var a := _project(s + row)
			var b := _project(s + row + 1.0)
			_stripe(a, b, x - 0.228, x + 0.228, Color("#ff8a39"))
			_stripe(a, b, x - 0.193, x + 0.193, Color("#bb473e"))
			if row % 2 == 0:
				_chevron(a, b, x, 0.19, Color("#fff284"))
	for hazard: Array in Race.HAZARDS:
		var ahead := _ahead(hazard[0])
		if ahead < 0.0 or ahead > DRAW_DISTANCE:
			continue
		var s := _distance + ahead
		var x: float = hazard[1]
		var width: float = hazard[3]
		for row in range(-14, 0, 4):
			if ahead + row < -3.5:
				continue
			var a := _project(s + row)
			var b := _project(s + row + 1.25)
			_stripe(a, b, x - width, x + width, WARNING)
			_stripe(a, b, x - width * 0.61, x + width * 0.61, CREAM)


func _chevron(near_point: Vector3, far_point: Vector3, lane: float, width: float, color: Color) -> void:
	var tip := _lane_point(far_point, lane)
	var left := _lane_point(near_point, lane - width)
	var right := _lane_point(near_point, lane + width)
	var inner := _lane_point(near_point.lerp(far_point, 0.44), lane)
	_quad(tip, right, inner, left, color)


func _stripe(a: Vector3, b: Vector3, left: float, right: float, color: Color) -> void:
	var near_left := _lane_point(a, left) + Vector2(0, 0.45)
	var near_right := _lane_point(a, right) + Vector2(0, 0.45)
	var far_right := _lane_point(b, right) - Vector2(0, 0.32)
	var far_left := _lane_point(b, left) - Vector2(0, 0.32)
	_quad(near_left, near_right, far_right, far_left, color)


func _lane_point(point: Vector3, lane: float) -> Vector2:
	return Vector2(point.x + lane * HALF * point.z, point.y)


func _ahead(s: float) -> float:
	return fposmod(s - _distance + 4.0, Race.L) - 4.0


func _draw_objects(canvas: Node2D, font: Font, race: Race, reduced: bool, paused: bool, modeled: bool) -> void:
	var objects: Array = []
	for prop: Array in _scenery.props:
		if modeled and MarketWorld.replaces_prop(prop):
			continue
		var z := _ahead(prop[0])
		if z > DRAW_DISTANCE or (prop[1] == "gate" and z <= 1.8):
			continue
		var point := _project(_distance + z)
		var feet := _lane_point(point, prop[2])
		var height: float = point.z * prop[3]
		if feet.x + height * 1.9 < -45.0 or feet.x - height * 1.9 > 1005.0:
			continue
		objects.append([z, 0, point, feet, height, prop])
	for hazard: Array in Race.HAZARDS:
		if modeled and hazard[2] == "stall":
			continue
		var z := _ahead(hazard[0])
		if z <= DRAW_DISTANCE:
			var point := _project(_distance + z)
			objects.append([z, 1, point, _lane_point(point, hazard[1]), point.z * HALF * hazard[3], hazard[2]])
	if not modeled:
		for bot: Dictionary in race.bots:
			var z: float = bot.s - _distance
			if z >= -3.5 and z <= DRAW_DISTANCE:
				var point := _project(bot.s)
				objects.append([z, 2, point, _lane_point(point, bot.x), point.z * 2.28, bot])
	var base := _project(_distance)
	objects.append([0.0, 3, base, _lane_point(base, race.p.x), base.z * 2.28, race.p])
	objects.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for entry: Array in objects:
		var feet: Vector2 = entry[3]
		var height: float = entry[4]
		match entry[1]:
			0:
				_scenery.draw_prop(canvas, font, feet, height, entry[5], race.lap)
			1:
				_scenery.draw_hazard(canvas, feet, height, entry[5])
			2:
				_draw_rider(canvas, feet, height, entry[5], entry[0], reduced, false)
			3:
				_draw_effects(canvas, feet, race.p, reduced)
				_draw_rider(canvas, feet, height, race.p, 0.0, reduced, not paused and Input.is_physical_key_pressed(KEY_K))


func _draw_rider(canvas: Node2D, feet: Vector2, height: float, rider: Dictionary, depth: float, reduced: bool, brake: bool) -> void:
	var id: int = rider.get("id", 0)
	var lean := clampi(roundi(float(rider.lean) * 10.0), -10, 10)
	var bob := int(not reduced and sin(_phase * 24.0) > 0.33)
	var region := Rect2((10 + lean) * 154, (id * 4 + int(brake or rider.get("brake", false)) * 2 + bob) * 108, 154, 108)
	var scale := height / 106.0
	var alpha := clampf(1.0 + depth * 0.37, 0.0, 1.0)
	var shadow := PackedVector2Array()
	for i in range(8):
		var edge := Vector2.from_angle(i * TAU / 8.0) * Vector2(0.31, 0.048)
		shadow.append(feet + edge * height)
	canvas.draw_colored_polygon(shadow, Color(0.13, 0.09, 0.19, alpha * 0.55))
	feet.y -= sin(clampf(rider.get("hop", 0.0) / 0.22, 0.0, 1.0) * PI) * 13.0
	canvas.draw_texture_rect_region(RIDERS, Rect2(feet - Vector2(77, 106) * scale, region.size * scale), region, Color(1, 1, 1, alpha))


func _draw_effects(canvas: Node2D, feet: Vector2, p: Dictionary, reduced: bool) -> void:
	var turbo: float = p.turbo
	if turbo > 0.0:
		var length := 45.0 if reduced else 54.0 + sin(_phase * 48.0) * 10.0
		for side: float in [-1.0, 1.0]:
			var pipe := feet + Vector2(side * 21.0, -21.0)
			canvas.draw_colored_polygon(PackedVector2Array([pipe - Vector2(11, 0), pipe + Vector2(11, 0), pipe + Vector2(side * 17.0, length)]), Color("#41eafa"))
			canvas.draw_colored_polygon(PackedVector2Array([pipe - Vector2(7, 0), pipe + Vector2(7, 0), pipe + Vector2(side * 8.0, length * 0.70)]), CREAM)
	if p.drift or p.shake > 0.0:
		var color := Color("#c5b5d373")
		if p.shake > 0.0 or p.charge >= 1.06:
			color = Color("#ff934a")
		elif p.charge >= 0.46:
			color = Color("#57edff")
		for i in range(5 if reduced else 13):
			var t := fposmod(i * 0.618 + _phase * 3.25, 1.0)
			var side := 1.0 if i % 2 else -1.0
			var spark := feet + Vector2(side * (10.0 + t * (42.0 + (i % 4) * 13.0)) - p.lean * 19.0 * t, -7.0 + t * 42.0 - sin(PI * t) * (i % 5) * 11.0)
			canvas.draw_line(spark, spark + Vector2(side * (4.0 + t * 13.0), 4.0), color, 3.0)
	if not reduced and p.zoom > 0.07:
		for i in range(20):
			var angle := i * 2.4
			var ray := Vector2(cos(angle) * 595.0, sin(angle) * 375.0)
			var reach := 0.64 + fposmod(_phase * 2.5 + i * 0.337, 1.0) * 0.42
			var color := Color("#fff3c6") if i % 3 else Color("#64f9ff")
			color.a = 0.58 * p.zoom
			canvas.draw_line(Vector2(480, 228) + ray * reach, Vector2(480, 228) + ray * (reach + 0.14), color, 2.0)
