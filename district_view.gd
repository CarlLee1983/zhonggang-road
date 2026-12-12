extends RefCounted

const SOGO := preload("res://assets/sogo-night.png")
const REST := preload("res://assets/dinghecuo-night.png")
const CITY_HALL := preload("res://assets/city-hall-night.png")
const TRAFFIC := preload("res://assets/station-traffic.png")
const TAXI_FRAME := Rect2(74, 292, 730, 373)
const INK := Color("25263c")


static func draw(canvas: Node2D, stage: int, left: float, elapsed: float) -> void:
	var backdrop: Texture2D
	match stage:
		7:
			backdrop = SOGO
		8:
			backdrop = REST
		9:
			backdrop = CITY_HALL
		_:
			return
	var offset := roundf(left) + 12.0
	canvas.draw_texture_rect(backdrop, Rect2(Vector2(-offset, 0), backdrop.get_size() * 2), false)
	match stage:
		7:
			_sogo_activity(canvas, offset, elapsed)
		8:
			_rest_activity(canvas, offset, elapsed)
		9:
			_hall_activity(canvas, offset, elapsed)


static func _sogo_activity(canvas: Node2D, offset: float, elapsed: float) -> void:
	var westbound := roundf(2660.0 - fposmod(148.0 * elapsed + 160, 2800.0) - offset)
	canvas.draw_rect(Rect2(westbound + 16, 502, 98, 6), Color("20203899"))
	canvas.draw_set_transform(Vector2(westbound + 114, 451), 0, Vector2(-1, 1))
	canvas.draw_texture_rect_region(TRAFFIC, Rect2(0, 0, 114, 55), TAXI_FRAME, Color("e8b8c4"))
	canvas.draw_set_transform(Vector2.ZERO)
	var eastbound := roundf(fposmod(123.0 * elapsed + 754, 2810.0) - 105 - offset)
	_scooter(canvas, Vector2(eastbound, 512), elapsed)
	for i in range(4):
		var x := roundf(fposmod(180.0 + i * 680.0 + elapsed * 29.0, 2680.0) - 34 - offset)
		var coat := Color("c88786") if i % 2 == 0 else Color("6585a0")
		_walker(canvas, Vector2(x, 475 + i % 2 * 5), elapsed + i, coat)
	_chase(canvas, Vector2(328 - offset, 389), 18, 29, Color("ffdcad"), elapsed)
	_chase(canvas, Vector2(1560 - offset, 386), 14, 20, Color("92ffff"), elapsed + 1.2)
	var phase := int(elapsed * 2.5) % 3
	canvas.draw_rect(Rect2(2098 + phase * 92 - offset, 388, 5, 4), Color("ffd19d"))


static func _rest_activity(canvas: Node2D, offset: float, elapsed: float) -> void:
	var x := roundf(fposmod(180.0 + elapsed * 22.0, 1460.0) - 65 - offset)
	_walker(canvas, Vector2(x, 454), elapsed, Color("808eb8"))
	for i in range(9):
		var place := Vector2(
			457 + i * 17 - offset + roundf(sin(elapsed * 0.8 + i * 2.2) * 12),
			422 + i % 3 * 7 + roundf(cos(elapsed * 1.1 + i) * 11)
		)
		var glow := 0.26 + 0.37 * (1.0 + sin(elapsed * 2.7 + i)) * 0.5
		canvas.draw_rect(Rect2(place, Vector2(3, 2)), Color("eedba3", glow))


static func _hall_activity(canvas: Node2D, offset: float, elapsed: float) -> void:
	for i in range(3):
		var x: float = [390, 654, 902][i] - offset
		var y: float = 100 if i == 1 else 228
		var shift := roundf(sin(elapsed * 5.2 + i * 0.7) * 2.0)
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(x + 6, y + 10), Vector2(x + 26, y + 7), Vector2(x + 52 + shift, y + 5 + shift),
			Vector2(x + 54 + shift, y + 26 + shift), Vector2(x + 27, y + 31), Vector2(x + 6, y + 33)
		]), Color("965e7c"))
		canvas.draw_rect(Rect2(x + 6, y + 11, 18, 12), Color("5c5a83"))
		canvas.draw_rect(Rect2(x + 12, y + 15, 4, 4), Color("cbc0ce"))
	_chase(canvas, Vector2(429 - offset, 392), 14, 34, Color("ffe1b9"), elapsed * 0.35)


static func _chase(canvas: Node2D, at: Vector2, count: int, spacing: int, light: Color, elapsed: float) -> void:
	for i in range(count):
		var glow := 0.27 + 0.64 * maxf(0.0, sin(elapsed * 4.0 - i * 0.58))
		canvas.draw_rect(Rect2(at + Vector2(i * spacing, 0), Vector2(5, 2)), Color(light, glow))


static func _walker(canvas: Node2D, feet: Vector2, elapsed: float, coat: Color) -> void:
	var stride := roundf(sin(elapsed * 11) * 3)
	canvas.draw_set_transform(feet)
	canvas.draw_rect(Rect2(-8, 0, 17, 3), Color("2a23437a"))
	canvas.draw_rect(Rect2(-4 - stride, -10, 4, 10), Color("333956"))
	canvas.draw_rect(Rect2(1 + stride, -10, 4, 10), INK)
	canvas.draw_rect(Rect2(-6, -22, 12, 13), coat)
	canvas.draw_rect(Rect2(-6, -22, 3, 11), coat.darkened(0.35))
	canvas.draw_rect(Rect2(4 + stride, -19, 4, 9), coat.lightened(0.13))
	canvas.draw_rect(Rect2(-3, -31, 7, 9), Color("ca9580"))
	canvas.draw_rect(Rect2(-4, -32, 9, 5), INK)
	canvas.draw_rect(Rect2(0, -31, 3, 2), Color("705968"))
	canvas.draw_set_transform(Vector2.ZERO)


static func _scooter(canvas: Node2D, feet: Vector2, elapsed: float) -> void:
	var rise := roundf(sin(elapsed * 18))
	canvas.draw_set_transform(feet)
	canvas.draw_rect(Rect2(-16, 1, 37, 3), Color("191a305e"))
	for x in [-11, 13]:
		canvas.draw_rect(Rect2(x - 4, -7, 9, 9), INK)
		canvas.draw_rect(Rect2(x - 2, -5, 5, 5), Color("837286"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(-18, -12), Vector2(-8, -17), Vector2(1, -11), Vector2(8, -11),
		Vector2(10, -19), Vector2(16, -18), Vector2(19, -11), Vector2(12, -6), Vector2(-14, -6)
	]), Color("782f63"))
	canvas.draw_rect(Rect2(-17, -13, 12, 3), Color("c45c87"))
	canvas.draw_rect(Rect2(17, -16, 3, 4), Color("fff0bb"))
	canvas.draw_rect(Rect2(-19, -12, 3, 3), Color("ed849c"))
	canvas.draw_rect(Rect2(-8, -27 - rise, 11, 12), Color("75a5aa"))
	canvas.draw_rect(Rect2(2, -25 - rise, 9, 4), Color("527786"))
	canvas.draw_rect(Rect2(-5, -35 - rise, 10, 8), Color("545177"))
	canvas.draw_rect(Rect2(-3, -34 - rise, 8, 2), Color("c8bac8"))
	canvas.draw_set_transform(Vector2.ZERO)
