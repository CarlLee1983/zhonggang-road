extends RefCounted

const Station = preload("res://station.gd")
const STREET = preload("res://assets/station-street.png")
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


func street(canvas: CanvasItem, offset: float, time: float) -> void:
	canvas.draw_texture_rect(STREET, Rect2(-12.0 - offset, -10.0, Station.WORLD_RIGHT + 24.0, 742.0), false)
	var traffic := Vector2(fposmod(time * 118.0 + 2650.0, Station.WORLD_RIGHT + 400) - 180.0 - offset, 490).round()
	canvas.draw_set_transform(traffic + Vector2(65, 0), 0, Vector2(1, 0.075))
	canvas.draw_circle(Vector2.ZERO, 65, Color("2a29445c"))
	canvas.draw_set_transform(Vector2.ZERO)
	canvas.draw_texture_rect_region(TRAFFIC, Rect2(traffic + Vector2(0, -66), Vector2(132, 67)), TAXI_FRAME)
	var step := absf(roundf(sin(time * 13) * 2.0))
	var passerby := Vector2(fposmod(650 + time * 44, Station.WORLD_RIGHT + 160) - 80 - offset, 431).round()
	canvas.draw_rect(Rect2(passerby + Vector2(-8, -1), Vector2(16, 3)), Color("2a294442"))
	canvas.draw_texture_rect_region(TRAFFIC, Rect2(passerby + Vector2(-10, -37 - step), Vector2(21, 37)), COMMUTER_FRAME)
	var flicker := Color("c8ffda") if fposmod(time, 1.8) < 1.4 else Color("469b9a")
	canvas.draw_rect(Rect2(1792 - offset, 337, 42, 6), Color("1d363f"))
	for i in 6:
		canvas.draw_rect(Rect2(1795 + (i * 7) - offset, 339, 4, 2), flicker)


func gate(canvas: CanvasItem, x: float, time: float) -> void:
	var opacity := 0.36 + sin(time * 8) * 0.10
	for y in range(523, 680, 17):
		canvas.draw_rect(Rect2(x + 4, y, 9, 4), Color(INK, 0.45))
		canvas.draw_rect(Rect2(x, y, 9, 4), Color(GOLD, opacity))


func warning(canvas: CanvasItem, world_feet: Vector2, left: float, facing: int, is_cart: bool, time: float) -> void:
	var feet := world_feet - Vector2(left, 0)
	var front := Station.charge_distance(world_feet.x, facing) + Station.CART_HALF_WIDTH if is_cart else Station.MELEE_REACH
	var rear := Station.CART_HALF_WIDTH if is_cart else 20.0
	var lane := Station.CART_LANE if is_cart else Station.MELEE_LANE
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
		if burst.kind == Station.CART_KIND:
			canvas.draw_texture_rect(CART, Rect2(-83, -149, 166, 166), false, tint)
		else:
			canvas.draw_texture_rect_region(FIGHTERS, Rect2(-90, -166, 180, 180), Rect2(0, burst.kind * 362, 362, 362), tint)
		canvas.draw_set_transform(Vector2.ZERO)
		for i in 9:
			var ray := Vector2.RIGHT.rotated(i * TAU / 9.0)
			var part := (feet - Vector2(left, 68) + ray * (17 + age * (60 + i * 9))).round()
			canvas.draw_rect(Rect2(part, Vector2(7, 5)), Color(GOLD if i % 2 else SMOKE, 1.0 - age))
