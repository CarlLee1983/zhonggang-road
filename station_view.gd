extends RefCounted

const StreetEnemiesView = preload("res://street_enemies_view.gd")
const Station = preload("res://station.gd")
const DistrictView = preload("res://district_view.gd")
const STREET = preload("res://assets/station-street.png")
const PLAZA = preload("res://assets/plaza-street.png")
const NIGHT = preload("res://assets/night-street.png")
const SPEAKER = preload("res://assets/neon-speaker.png")
const STALL = preload("res://assets/runaway-stall.png")
const CART = preload("res://assets/luggage-cart.png")
const TRAFFIC = preload("res://assets/station-traffic.png")
const TAXI_FRAME := Rect2(74, 292, 730, 373)
const COMMUTER_FRAME := Rect2(1198, 245, 255, 438)
const FIGHTERS = preload("res://assets/fighters.png")
const INK := Color("151831")
const GOLD := Color("ffda52")
const MINT := Color("68ffe0")
const SMOKE := Color("eee0be")
const BURST_LENGTH := 0.46
var bursts: Array[Dictionary] = []
var _evade_time := 0.0
var _evade_feet := Vector2.ZERO
var _evade_direction := 1


func reset() -> void:
	bursts.clear()
	_evade_time = 0.0


func evade(feet: Vector2, direction: int) -> void:
	_evade_feet = feet
	_evade_direction = direction
	_evade_time = 0.24


func defeat(feet: Vector2, kind: int, direction: int) -> void:
	bursts.append({"feet": feet, "kind": kind, "direction": direction, "age": 0.0})


func tick(dt: float) -> void:
	_evade_time = maxf(0.0, _evade_time - dt)
	for i in range(bursts.size() - 1, -1, -1):
		bursts[i].age += dt
		if bursts[i].age >= BURST_LENGTH:
			bursts.remove_at(i)


func street(canvas: CanvasItem, offset: float, time: float, stop: int) -> void:
	if DistrictView.PANORAMAS.has(stop):
		DistrictView.draw_street(canvas, stop, offset, time)
		return
	var background: Texture2D = PLAZA if stop == 1 else (NIGHT if stop == 4 else STREET)
	canvas.draw_texture_rect(background, Rect2(-12.0 - offset, -10.0, Station.WORLD_RIGHT + 24.0, 742.0), false)
	var traffic := Vector2(fposmod(time * 118.0 + 2650.0, Station.WORLD_RIGHT + 400) - 180.0 - offset, 490).round()
	canvas.draw_set_transform(traffic + Vector2(65, 0), 0, Vector2(1, 0.075))
	canvas.draw_circle(Vector2.ZERO, 65, Color("2a29445c"))
	canvas.draw_set_transform(Vector2.ZERO)
	var tint := Color("bb9dd5") if stop == 4 else Color.WHITE
	canvas.draw_texture_rect_region(TRAFFIC, Rect2(traffic + Vector2(0, -66), Vector2(132, 67)), TAXI_FRAME, tint)
	var step := absf(roundf(sin(time * 13) * 2.0))
	var passerby := Vector2(fposmod(650 + time * 44, Station.WORLD_RIGHT + 160) - 80 - offset, 431).round()
	canvas.draw_rect(Rect2(passerby + Vector2(-8, -1), Vector2(16, 3)), Color("2a294442"))
	canvas.draw_texture_rect_region(TRAFFIC, Rect2(passerby + Vector2(-10, -37 - step), Vector2(21, 37)), COMMUTER_FRAME)
	if stop == 1:
		_sign_lights(canvas, Vector2(1480 - offset, 312), Color("b5fff4"), time)
		_sign_lights(canvas, Vector2(1860 - offset, 345), Color("ffc7fa"), time + 0.7)
		return
	if stop == 4:
		_sign_lights(canvas, Vector2(218 - offset, 263), Color("ffe46a"), time)
		_sign_lights(canvas, Vector2(1935 - offset, 314), Color("ffc870"), time + 0.7)
		return
	var flicker := Color("c8ffda") if fposmod(time, 1.8) < 1.4 else Color("469b9a")
	canvas.draw_rect(Rect2(1792 - offset, 337, 42, 6), Color("1d363f"))
	for i in 6:
		canvas.draw_rect(Rect2(1795 + (i * 7) - offset, 339, 4, 2), flicker)


func _sign_lights(canvas: CanvasItem, at: Vector2, tint: Color, time: float) -> void:
	for i in 9:
		var flicker := 0.38 + 0.62 * maxf(0.0, sin(time * 6 - i * 0.62))
		canvas.draw_rect(Rect2(at + Vector2(i * 13, 0), Vector2(4, 4)), Color(tint, flicker))


func rear_arrow(canvas: CanvasItem, y: float, time: float) -> void:
	var intensity := 0.62 + 0.38 * sin(time * 31)
	canvas.draw_rect(Rect2(14, y - 29, 68, 60), Color(INK, 0.93))
	for i in 7:
		var x := 22 + i * 4
		var rise := i * 3
		canvas.draw_rect(Rect2(x, y - rise, 5, 4), Color(GOLD, intensity))
		canvas.draw_rect(Rect2(x, y + rise, 5, 4), Color(GOLD, intensity))
	canvas.draw_rect(Rect2(47, y, 16, 4), Color(GOLD, intensity))


func gate(canvas: CanvasItem, x: float, time: float) -> void:
	var opacity := 0.36 + sin(time * 8) * 0.10
	for y in range(523, 680, 17):
		canvas.draw_rect(Rect2(x + 4, y, 9, 4), Color(INK, 0.45))
		canvas.draw_rect(Rect2(x, y, 9, 4), Color(GOLD, opacity))


func warning(canvas: CanvasItem, world_feet: Vector2, left: float, facing: int, kind: int, role: String, strike: Dictionary, time: float, right := Station.ENEMY_RIGHT, enemy_left := Station.START_X) -> void:
	var feet := world_feet - Vector2(left, 0)
	if kind == Station.SPEAKER_KIND:
		canvas.draw_set_transform(feet, 0, Vector2(1, Station.PULSE_RADII.y / Station.PULSE_RADII.x))
		canvas.draw_circle(Vector2.ZERO, Station.PULSE_RADII.x, Color(INK, 0.44))
		canvas.draw_set_transform(Vector2.ZERO)
		for i in 60:
			var point := (feet + Vector2.RIGHT.rotated(TAU * i / 60.0) * Station.PULSE_RADII).round()
			var bright := int(time * 18) % 6 == i % 6
			canvas.draw_rect(Rect2(point - Vector2(3, 2), Vector2(6, 4)), MINT if bright else Color("b3abc0"))
		return
	if role == "loader":
		_cargo_warning(canvas, feet, facing, time)
		return
	var is_cart := kind == Station.CART_KIND
	var charging := is_cart or role == "dash"
	var front := Station.charge_distance(world_feet.x, facing, kind, right, enemy_left) + Station.CART_HALF_WIDTH if charging else float(strike.get("reach", Station.MELEE_REACH))
	var rear := Station.CART_HALF_WIDTH if charging else 20.0
	var lane := Station.CART_LANE if charging else float(strike.get("lane", Station.MELEE_LANE))
	canvas.draw_set_transform(feet.round(), 0, Vector2(facing, 1))
	canvas.draw_rect(Rect2(-rear, -lane, front + rear, lane * 2), Color(0.07, 0.09, 0.18, 0.35))
	for x in range(-int(rear), int(front) - 8, 17):
		for y in [-lane, lane - 3]:
			canvas.draw_rect(Rect2(x, y, 10, 3), SMOKE)
	var travel := fposmod(time * 48, 24)
	for x in range(5, int(front) - 36, 42):
		var base := Vector2(x + travel, 0).round()
		for pixel in range(4):
			var corner := base + Vector2((3 - pixel) * 4, pixel * 3)
			canvas.draw_rect(Rect2(corner, Vector2(5, 3)), GOLD)
			canvas.draw_rect(Rect2(corner.x, -corner.y, 5, 3), GOLD)
	canvas.draw_set_transform(Vector2.ZERO)


func _cargo_warning(canvas: CanvasItem, feet: Vector2, facing: int, time: float) -> void:
	var start := Station.BOX_OFFSET - Station.BOX_HALF_WIDTH
	var length := Station.BOX_RANGE + Station.BOX_HALF_WIDTH * 2.0
	var lane := Station.BOX_LANE
	canvas.draw_set_transform(feet.round(), 0, Vector2(facing, 1))
	canvas.draw_rect(Rect2(start, -lane, length, lane * 2), Color(INK, 0.42))
	for x in range(int(start), int(start + length) - 12, 18):
		var color := GOLD if int(time * 16.0) % 4 == x % 4 else SMOKE
		canvas.draw_rect(Rect2(x, -lane, 12, 3), color)
		canvas.draw_rect(Rect2(x, lane - 3, 12, 3), color)
	for i in range(5):
		var x := start + 21 + i * 56 + fposmod(time * 65.0, 36.0)
		canvas.draw_line(Vector2(x, -9), Vector2(x + 10, 0), GOLD, 4)
		canvas.draw_line(Vector2(x + 10, 0), Vector2(x, 9), GOLD, 4)
	canvas.draw_set_transform(Vector2.ZERO)


func cargo(canvas: CanvasItem, feet: Vector2, direction: int, time: float) -> void:
	var shadow := Rect2(feet.round() - Vector2(Station.BOX_HALF_WIDTH, 6), Vector2(Station.BOX_HALF_WIDTH * 2.0, 12))
	canvas.draw_rect(shadow, Color(INK, 0.65))
	var center := feet + Vector2(0, -30 + roundf(sin(time * 30.0) * 3.0))
	for i in range(3):
		canvas.draw_rect(Rect2((center - Vector2(direction * (30 + 12 * i), -i * 9)).round(), Vector2(10, 3)),
			Color(SMOKE, 0.85 - i * 0.22))
	_cardboard(canvas, center.round())


func _cardboard(canvas: CanvasItem, center: Vector2) -> void:
	canvas.draw_rect(Rect2(center - Vector2(19, 17), Vector2(38, 34)), INK)
	canvas.draw_rect(Rect2(center - Vector2(16, 14), Vector2(32, 28)), Color("ce834e"))
	canvas.draw_rect(Rect2(center - Vector2(16, 14), Vector2(32, 9)), Color("ffd29a"))
	canvas.draw_rect(Rect2(center - Vector2(4, 14), Vector2(8, 25)), Color("ffe3ac"))
	canvas.draw_rect(Rect2(center + Vector2(8, 1), Vector2(8, 7)), Color("a35a3f"))
	canvas.draw_rect(Rect2(center + Vector2(-13, 4), Vector2(7, 3)), Color("fff0d0"))


func heavy_debris(canvas: CanvasItem, feet: Vector2, charge: float) -> void:
	for i in 8:
		var side := -1 if i % 2 == 0 else 1
		var lift := sin(charge * PI * 0.86) * (12.0 + 5.0 * (i % 3))
		var point := (feet + Vector2(side * (16.0 + i * 6.0 + charge * 13.0), (i % 3) * 5.0 - lift)).round()
		var size := Vector2(5.0 + 2.0 * (i % 3), 5.0)
		canvas.draw_rect(Rect2(point + Vector2(0, lift + 1), size), Color(INK, 0.72))
		canvas.draw_rect(Rect2(point, size), Color("594a52"))
		canvas.draw_rect(Rect2(point, Vector2(size.x - 2.0, 2.0)), Color("c5ada0"))


func armor_sparks(canvas: CanvasItem, feet: Vector2, facing: int, time: float) -> void:
	var center := feet + Vector2(69 * facing, -106)
	for i in 8:
		var ray := Vector2.RIGHT.rotated(TAU * i / 8.0 + PI / 8.0)
		var flight := fposmod(time * 38.0 + i * 7.0, 13.0)
		var inner := (center + ray * (13.0 + flight)).round()
		var outer := (center + ray * (32.0 + flight)).round()
		canvas.draw_line(inner, outer, INK, 6.0)
		canvas.draw_line(inner, outer, Color("9fdcf7"), 3.0)
		canvas.draw_rect(Rect2(outer - Vector2(2, 2), Vector2(4, 4)), Color.WHITE)


func local_enemy(canvas: CanvasItem, feet: Vector2, kind: int, facing: int, pose: String, remaining: float, time: float, street_move: String) -> void:
	if kind in [Station.LOADER_KIND, Station.ELITE_KIND]:
		_loader(canvas, feet, kind == Station.ELITE_KIND, facing, pose, remaining, time, street_move)
		return
	if kind == Station.CART_KIND:
		cart(canvas, feet, facing, pose, time)
		return
	var speaker := kind == Station.SPEAKER_KIND
	var warning_now := pose == "warn"
	var attacking := pose in ["pulse", "canopy"]
	canvas.draw_set_transform(feet, 0, Vector2(1, 0.16))
	canvas.draw_circle(Vector2.ZERO, 67, Color("151126aa"))
	canvas.draw_set_transform(Vector2.ZERO)
	if pose == "pulse":
		var progress := clampf(1.0 - remaining / 0.38, 0.0, 1.0)
		if progress < 0.22:
			canvas.draw_set_transform(feet, 0, Vector2(1, Station.PULSE_RADII.y / Station.PULSE_RADII.x))
			canvas.draw_circle(Vector2.ZERO, Station.PULSE_RADII.x, Color(MINT, 0.30 * (1.0 - progress / 0.22)))
			canvas.draw_set_transform(Vector2.ZERO)
		for ring in 3:
			var radius := clampf(progress * 1.36 - ring * 0.18, 0.09, 1.0)
			for i in 48:
				var point := (feet + Vector2.RIGHT.rotated(TAU * i / 48.0) * Station.PULSE_RADII * radius).round()
				canvas.draw_rect(Rect2(point, Vector2(7, 4)), Color(MINT if ring == 0 else GOLD, 1.0 - progress))
	var jitter := 3.0 * roundf(sin(time * 31)) if warning_now else 0.0
	var bounce := 3.0 * sin(time * 16) if pose == "walk" else 0.0
	var tint := Color("ffc0aa") if pose == "hurt" else Color.WHITE
	var body_tilt := 0.05 * jitter if speaker else 0.0
	canvas.draw_set_transform(feet + Vector2(jitter, bounce), body_tilt, Vector2(facing, 1))
	_draw_local_texture(canvas, kind, tint)
	if speaker and (warning_now or attacking):
		for i in 5:
			var height := roundf(4 + 13 * absf(sin(time * 18 + i * 1.2)))
			canvas.draw_rect(Rect2(14 + i * 7, -80 - height, 4, height), Color(MINT, 0.82))
	elif not speaker and (warning_now or attacking):
		var extension := 77.0 if attacking else 22.0 + 55.0 * clampf(1.0 - remaining / 0.9, 0.0, 1.0)
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(11, -124), Vector2(58, -119), Vector2(58 + extension, -101), Vector2(17 + extension, -101),
		]), Color("541638"))
		for i in 6:
			var x := 14.0 * i
			canvas.draw_rect(Rect2(25 + x * extension / 82, -111 + i * 2, 9 + extension / 12, 13), Color("fff0b6") if i % 2 else Color("f46449"))
		canvas.draw_line(Vector2(38 + extension, -98), Vector2(38 + extension, -63), Color("ffc065"), 4)
	canvas.draw_set_transform(Vector2.ZERO)


func _loader(canvas: CanvasItem, feet: Vector2, elite: bool, facing: int, pose: String, remaining: float, time: float, street_move: String) -> void:
	canvas.draw_set_transform(feet, 0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 72.0, Color("151126bb"))
	canvas.draw_set_transform(Vector2.ZERO)
	var forks := street_move == "forks"
	var tell := pose == "warn"
	var lift := (1.0 - remaining / (0.9 if forks else Station.BOX_WARN)) * 33.0 if tell else 0.0
	if pose == "entry":
		var progress := 1.0 - remaining / Station.ELITE_ENTRY
		for i in range(12):
			var ray := Vector2.RIGHT.rotated(TAU * i / 12.0)
			var point := (feet - Vector2(0, 12) + ray * Vector2(149, 45) * progress).round()
			canvas.draw_rect(Rect2(point, Vector2(10, 4)), Color(GOLD if i % 2 else Color.WHITE, 1.0 - progress))
		lift = 10.0 * roundf(sin(progress * PI))
	var bob := roundf(absf(sin(time * 18.0)) * 4.0) if pose == "walk" else 0.0
	var tilt := -0.11 if tell else (0.14 if pose in ["throw", "punch"] else 0.0)
	canvas.draw_set_transform(feet.round() - Vector2(0, bob), tilt * facing, Vector2(facing, 1))
	var tint := Color("ffc0aa") if pose == "hurt" else Color.WHITE
	_loader_body(canvas, elite, tint, lift)
	if tell and not forks:
		_cardboard(canvas, Vector2(81, -69 - lift).round())
	elif pose == "throw":
		for i in range(4):
			canvas.draw_rect(Rect2(82 + i * 12, -42 - i * 4, 10, 3), SMOKE)
	elif pose == "punch" and forks:
		for i in range(4):
			canvas.draw_rect(Rect2(80 + 11 * i, -32 - 5 * i, 18, 4), GOLD)
	canvas.draw_set_transform(Vector2.ZERO)
	if tell and forks:
		heavy_debris(canvas, feet, lift / 33.0)


func _loader_body(canvas: CanvasItem, elite: bool, tint: Color, lift := 0.0) -> void:
	var base := (Color("903c6b") if elite else Color("a67539")) * tint
	var plate := (Color("db634f") if elite else Color("e4b94d")) * tint
	var lit := (Color("ffcb89") if elite else Color("fff0a0")) * tint
	var steel := Color("6e7893") * tint
	var hub := Color("26233c") * tint
	canvas.draw_rect(Rect2(-60, -32, 126, 33), INK * tint)
	canvas.draw_rect(Rect2(-54, -28, 113, 24), hub)
	for x in range(-48, 58, 13):
		canvas.draw_rect(Rect2(x, -23, 8, 12), steel)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(-62, -30), Vector2(-62, -79), Vector2(-46, -94), Vector2(32, -94),
		Vector2(55, -72), Vector2(55, -26), Vector2(-45, -26),
	]), INK * tint)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(-55, -35), Vector2(-55, -76), Vector2(-42, -87), Vector2(29, -87),
		Vector2(48, -68), Vector2(48, -33), Vector2(-41, -33),
	]), base)
	canvas.draw_rect(Rect2(-46, -74, 83, 12), plate)
	canvas.draw_rect(Rect2(-42, -80, 67, 6), lit)
	canvas.draw_rect(Rect2(-33, -58, 65, 13), hub)
	for i in range(5):
		canvas.draw_rect(Rect2(-27 + i * 11, -56, 7, 8), lit if i % 2 == 0 else plate)
	canvas.draw_rect(Rect2(-12, -126, 52, 50), INK * tint)
	canvas.draw_rect(Rect2(-5, -120, 36, 33), steel)
	canvas.draw_rect(Rect2(0, -115, 28, 22), hub)
	canvas.draw_rect(Rect2(6, -111, 8, 13), lit)
	canvas.draw_rect(Rect2(20, -111, 8, 13), lit)
	canvas.draw_rect(Rect2(42, -103, 17, 73), INK * tint)
	canvas.draw_rect(Rect2(47, -99, 7, 65), steel)
	for y in [-47.0, -31.0]:
		canvas.draw_rect(Rect2(50, y - lift, 58, 11), INK * tint)
		canvas.draw_rect(Rect2(54, y - lift + 2, 53, 4), lit)
	if elite:
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(-58, -82), Vector2(-81, -87), Vector2(-73, -52), Vector2(-49, -44),
		]), INK * tint)
		canvas.draw_rect(Rect2(-73, -79, 19, 9), plate)
		canvas.draw_rect(Rect2(-63, -68, 15, 7), lit)
		canvas.draw_rect(Rect2(-18, -137, 34, 11), INK * tint)
		canvas.draw_rect(Rect2(-13, -134, 24, 6), lit)
		canvas.draw_rect(Rect2(18, -137, 17, 10), plate)


func _draw_local_texture(canvas: CanvasItem, kind: int, tint: Color) -> void:
	if kind >= Station.PATROL_KIND:
		StreetEnemiesView.texture(canvas, kind, tint)
		return
	if kind in [Station.LOADER_KIND, Station.ELITE_KIND]:
		_loader_body(canvas, kind == Station.ELITE_KIND, tint)
		return
	var texture: Texture2D = CART if kind == Station.CART_KIND else (SPEAKER if kind == Station.SPEAKER_KIND else STALL)
	var width := 159.0 if kind == Station.SPEAKER_KIND else 173.0
	var height := 157.0 if kind == Station.SPEAKER_KIND else 139.0
	if kind == Station.CART_KIND:
		width = 166
		height = 166
	canvas.draw_texture_rect(texture, Rect2(-width / 2.0, -height + 2.0, width, height), false, tint)


func cart(canvas: CanvasItem, feet: Vector2, facing: int, pose: String, time: float) -> void:
	var charging := pose == "charge"
	var warning_now := pose == "warn"
	canvas.draw_set_transform(feet, 0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 68, Color("151126aa"))
	canvas.draw_set_transform(feet)
	if charging or warning_now:
		for i in 5:
			var phase := fposmod(time * 9.0 + i / 5.0, 1.0)
			var site := Vector2((-53 - phase * 74) * facing, -phase * 32 - i * 2).round()
			var size := 4.0 + floorf(phase * 10)
			canvas.draw_rect(Rect2(site, Vector2(size * 1.5, size)), Color(SMOKE, 1.0 - phase))
	var shift := roundf(sin(time * 75) * 3) * facing if warning_now else 0.0
	var tilt := -0.11 if warning_now else (0.12 if charging else 0.0)
	canvas.draw_set_transform(feet + Vector2(shift, -2), tilt * facing, Vector2(facing, 1))
	if charging:
		for i in [3, 2, 1]:
			canvas.draw_texture_rect(CART, Rect2(-92 - 37 * i, -171, 184, 184), false, Color(MINT, 0.27 / i))
	canvas.draw_texture_rect(CART, Rect2(-92, -171, 184, 184), false, Color("ffc0aa") if pose == "hurt" else Color.WHITE)
	canvas.draw_set_transform(Vector2.ZERO)


func draw_effects(canvas: CanvasItem, left: float) -> void:
	if _evade_time > 0.0:
		var center := _evade_feet - Vector2(left, 0)
		for i in range(1, 4):
			var tint := Color(MINT, _evade_time * 0.86 / i)
			canvas.draw_set_transform(center + Vector2(-i * 23 * _evade_direction, -i * 7), 0, Vector2(_evade_direction, 1))
			canvas.draw_texture_rect_region(FIGHTERS, Rect2(-90, -166, 180, 180), Rect2(362, 0, 362, 362), tint)
		canvas.draw_set_transform(Vector2.ZERO)
	for burst: Dictionary in bursts:
		var age: float = burst.age / BURST_LENGTH
		var direction: int = burst.direction
		var feet: Vector2 = burst.feet
		var origin := feet + Vector2(direction * 126 * age - left, -sin(age * PI) * 106 - 25)
		canvas.draw_set_transform(origin.round(), direction * age * 1.9, Vector2(-direction, 1))
		var tint := Color(1.0, 0.83, 0.70, 1.0 - age)
		if burst.kind >= Station.CART_KIND:
			_draw_local_texture(canvas, burst.kind, tint)
		else:
			canvas.draw_texture_rect_region(FIGHTERS, Rect2(-90, -166, 180, 180), Rect2(0, burst.kind * 362, 362, 362), tint)
		canvas.draw_set_transform(Vector2.ZERO)
		for i in 9:
			var ray := Vector2.RIGHT.rotated(i * TAU / 9.0)
			var part := (feet - Vector2(left, 68) + ray * (17 + age * (60 + i * 9))).round()
			canvas.draw_rect(Rect2(part, Vector2(7, 5)), Color(GOLD if i % 2 else SMOKE, 1.0 - age))
