extends RefCounted

const Station := preload("res://station.gd")
const SOGO := preload("res://assets/sogo-night.png")
const REST := preload("res://assets/dinghecuo-night.png")
const LANDMARKS := [
	preload("res://assets/district1.png"), preload("res://assets/district2.png"),
	preload("res://assets/district3.png"), preload("res://assets/district4.png"),
	preload("res://assets/district5.png"),
]
# The two plazas share an atlas. The other street textures are full panoramas.
const PLAZAS := preload("res://assets/museum-outlet.png")
const PANORAMAS := {
	Station.MUSEUM_PLAZA_STOP: PLAZAS,
	Station.OUTLET_STOP: PLAZAS,
	10: preload("res://assets/shinkong-street.png"),
	13: preload("res://assets/chaoma-street.png"),
	16: preload("res://assets/chengching-street.png"),
	19: preload("res://assets/tunghai-market-street.png"),
	22: preload("res://assets/providence-street.png"),
	25: preload("res://assets/harbor-street.png"),
}
const TRAFFIC := preload("res://assets/station-traffic.png")
const TAXI_FRAME := Rect2(74, 292, 730, 373)
const INK := Color("25263c")


static func draw(canvas: Node2D, stage: int, left: float, elapsed: float, midnight := false) -> void:
	var backdrop: Texture2D
	match stage:
		7:
			backdrop = SOGO
		8:
			backdrop = REST
		_:
			_draw_landmark(canvas, stage, left, elapsed)
			return
	var offset := roundf(left) + 12.0
	canvas.draw_texture_rect(backdrop, Rect2(Vector2(-offset, 0), backdrop.get_size() * 2), false)
	match stage:
		7:
			if midnight:
				canvas.draw_rect(Rect2(-12, 0, 1304, 720), Color("130e4180"))
			else:
				_sogo_activity(canvas, offset, elapsed)
			_music_clock(canvas, Vector2(1736 - offset, 286), elapsed, midnight)
		8:
			_rest_activity(canvas, offset, elapsed)


static func draw_street(canvas: CanvasItem, stage: int, left: float, elapsed: float) -> void:
	var offset := roundf(left)
	var backdrop: Texture2D = PANORAMAS[stage]
	canvas.draw_set_transform(Vector2(-offset, 0))
	if stage == Station.MUSEUM_PLAZA_STOP:
		canvas.draw_texture_rect_region(backdrop, Rect2(-12, -16, 2524, 742), Rect2(0, 0, 1672, 466))
		_breeze(canvas, Rect2(25, 351, 2390, 133), Color("e8f299"), elapsed)
	elif stage == Station.OUTLET_STOP:
		# Extend the first shopfront to the left so the wheel keeps its proportions.
		canvas.draw_texture_rect_region(backdrop, Rect2(602, -8, 2870, 736), Rect2(0, 471, 1672, 470))
		canvas.draw_set_transform(Vector2(602 - offset, 0), 0, Vector2(-1, 1))
		canvas.draw_texture_rect_region(backdrop, Rect2(0, -8, 614, 736), Rect2(0, 471, 358, 470))
		canvas.draw_set_transform(Vector2(-offset, 0))
		for bulb in 24:
			var angle := TAU * bulb / 24.0
			var light := Vector2(2807, 183) + Vector2(cos(angle) * 166, sin(angle) * 153)
			_lamp(canvas, light.round(), Color("fff6ac"), elapsed - bulb / 12.0, 0.5)
		_reflections(canvas, Rect2(3010, 397, 448, 62), Color("ffcf84"), elapsed)
	else:
		canvas.draw_texture_rect(backdrop, Rect2(-12, -8, 3484, 736), false)
	match stage:
		10: # Covered pickup and loading docks
			_chase(canvas, Vector2(2510, 333), 13, 57, Color("ffe5af"), elapsed)
			for x in [1718, 1916, 2159]:
				_lamp(canvas, Vector2(x, 359), Color("ffad66"), elapsed + x * 0.006, 0.8)
		13: # Coach platforms and dispatch lane
			for x in [1288, 1657, 1933, 2171]:
				_chase(canvas, Vector2(x - 31, 331), 5, 13, Color("fff2cb"), elapsed * 0.75)
			_lamp(canvas, Vector2(2498, 343), Color("91efb4"), elapsed, 1.2)
			_lamp(canvas, Vector2(2621, 343), Color("ffa87e"), elapsed + 0.4, 1.2)
		16: # Ambulance beacons
			for x in [2414, 2796]:
				_lamp(canvas, Vector2(x, 378), Color("ff7476"), elapsed, 2.9)
				_lamp(canvas, Vector2(x + 13, 378), Color("a7d1ff"), elapsed + 0.16, 2.9)
		19: # Food arcade lanterns
			for x in [166, 332, 478, 628, 756]:
				_lamp(canvas, Vector2(x, 207), Color("ffca81"), elapsed + x * 0.005, 0.7)
			_chase(canvas, Vector2(2498, 348), 11, 36, Color("a9eece"), elapsed + 1.5)
		22: # Leaves crossing the campus
			_breeze(canvas, Rect2(150, 382, 3140, 77), Color("d7edaf"), elapsed)
		25: # Port checkpoints and floodlights
			for point in [Vector2(482, 369), Vector2(689, 369), Vector2(1183, 156),
				Vector2(2589, 133), Vector2(2851, 328), Vector2(3131, 328)]:
				_lamp(canvas, point, Color("ffcd7d"), elapsed + point.x * 0.002, 1.1)
	canvas.draw_set_transform(Vector2.ZERO)
	if stage in [10, 13]:
		var x := roundf(3560.0 - fposmod(3000 + elapsed * 153.0, 3720.0) - offset)
		canvas.draw_rect(Rect2(x + 11, 512, 102, 5), Color("1d20374d"))
		canvas.draw_set_transform(Vector2(x + 118, 454), 0, Vector2(-1, 1))
		canvas.draw_texture_rect_region(TRAFFIC, Rect2(0, 0, 118, 60), TAXI_FRAME, Color("cec0cb"))
		canvas.draw_set_transform(Vector2.ZERO)
	elif stage in [19, 25]:
		var x := roundf(fposmod(216.0 + elapsed * 114.0, 3630.0) - 70 - offset)
		_scooter(canvas, Vector2(x, 506), elapsed)
	for i in 4:
		var x := roundf(fposmod(428.0 + i * 870.0 + elapsed * 29.0, 3560.0) - 40 - offset)
		if x > -20 and x < 1300:
			var coat := Color("a48d84") if i % 2 == 0 else Color("74899b")
			_walker(canvas, Vector2(x, 467 + i % 2 * 6), elapsed + i, coat)


static func _draw_landmark(canvas: Node2D, stage: int, left: float, elapsed: float) -> void:
	var offset := roundf(left)
	var atlas: Texture2D = LANDMARKS[stage / 4 - 2]
	var tile := atlas.get_size() / 2
	var source := Rect2(Vector2(stage % 2, (stage % 4) / 2) * tile, tile).grow(-3)
	# Keep the original City Hall framing with the restored atlas tile.
	var frame := Rect2(-6 - offset, -32, 1364, 768) if stage == 9 else Rect2(-8 - offset, -12, 1376, 748)
	canvas.draw_texture_rect_region(atlas, frame, source)
	canvas.draw_set_transform(Vector2(-offset, 0))
	match stage:
		11: # Top City entrance arch
			_chase(canvas, Vector2(476, 421), 13, 23, Color("ffe5ab"), elapsed)
		12: # Maple Garden pond beneath the bridge
			_reflections(canvas, Rect2(340, 475, 940, 46), Color("c1d3ff"), elapsed)
		14: # Chaoma intersection signals
			_lamp(canvas, Vector2(141, 111), Color("ff6f59"), elapsed, 1.2)
			_lamp(canvas, Vector2(159, 110), Color("65d8a4"), elapsed + 0.6, 1.2)
		15: # Traffic on the interchange flyover
			_overpass(canvas, elapsed)
		17: # Veterans General Hospital ambulance beacons
			_lamp(canvas, Vector2(1147, 492), Color("fb7775"), elapsed, 3.3)
			_lamp(canvas, Vector2(1161, 492), Color("8ab7ff"), elapsed + 0.25, 3.3)
		18: # Lawn in front of Luce Chapel
			_breeze(canvas, Rect2(140, 455, 1140, 79), Color("ffde96"), elapsed)
		20: # Breeze along the Metropolitan Park path
			_breeze(canvas, Rect2(45, 432, 1260, 101), Color("e7d98d"), elapsed)
		21: # Coastal wind at Dadu Mountain
			_breeze(canvas, Rect2(350, 170, 960, 306), Color("dce7dd"), elapsed * 2.1)
		23: # Shalu shopfront lanterns
			for x in [356, 505, 662, 814]:
				_lamp(canvas, Vector2(x, 444), Color("ffe0a5"), elapsed + x * 0.01, 0.7)
		24: # Ripples between the Wuqi fishing boats
			_reflections(canvas, Rect2(650, 512, 670, 48), Color("ffd6a1"), elapsed)
		26: # Warehouse door lights
			_chase(canvas, Vector2(113, 371), 11, 113, Color("ffdc9c"), elapsed * 0.7)
		27: # Crane beacon lights and dock reflections
			for point in [Vector2(121, 45), Vector2(565, 116), Vector2(697, 76), Vector2(884, 143)]:
				_lamp(canvas, point, Color("ff806b"), elapsed + point.x / 313.0, 1.2)
			_reflections(canvas, Rect2(385, 551, 850, 42), Color("98c6f5"), elapsed)
	canvas.draw_set_transform(Vector2.ZERO)
	if stage in [11, 17, 20, 23]:
		var x := roundf(fposmod(180.0 + elapsed * 26.0, 1470.0) - 45 - offset)
		_walker(canvas, Vector2(x, 514), elapsed, Color("8f8593"))
	elif stage == 14:
		var x := roundf(fposmod(1140.0 + elapsed * 121.0, 1570.0) - 145 - offset)
		_scooter(canvas, Vector2(x, 520), elapsed)


static func _lamp(canvas: CanvasItem, at: Vector2, tint: Color, elapsed: float, rate: float) -> void:
	var glow := pow(0.5 + 0.5 * cos(elapsed * rate * TAU), 3)
	canvas.draw_rect(Rect2(at - Vector2(7, 4), Vector2(14, 8)), Color(tint, glow * 0.15))
	canvas.draw_rect(Rect2(at - Vector2(3, 2), Vector2(6, 4)), Color(tint, glow * 0.86))


static func _reflections(canvas: CanvasItem, area: Rect2, tint: Color, elapsed: float) -> void:
	for i in 22:
		var row := float(i % 7) / 7
		var drift := sin(elapsed * 2 + i * 1.7)
		var x := area.position.x + fposmod(i * 73.0 + drift * 14.0, area.size.x - 24.0)
		var at := Vector2(roundf(x), roundf(area.position.y + area.size.y * row))
		var glow := 0.06 + 0.19 * maxf(drift, 0)
		canvas.draw_rect(Rect2(at, Vector2(8 + i % 5 * 3, 2)), Color(tint, glow))


static func _breeze(canvas: CanvasItem, area: Rect2, tint: Color, elapsed: float) -> void:
	for i in 18:
		var x := fposmod(i * 136.0 + elapsed * (24.0 + i % 4 * 9), area.size.x)
		var y := fposmod(i * 29.0, area.size.y) + sin(elapsed * 2.6 + i) * 7
		var at := area.position + Vector2(x, y).round()
		canvas.draw_rect(Rect2(at, Vector2(3 + i % 3 * 2, 2)), Color(tint, 0.29 + i % 5 * 0.08))


static func _overpass(canvas: CanvasItem, elapsed: float) -> void:
	for i in 8:
		var x := roundf(fposmod(elapsed * (92.0 + i % 3 * 18.0) + i * 157.0, 1240.0))
		var y := roundf(221 + x * 0.12)
		canvas.draw_rect(Rect2(x - 17, y, 21, 2), Color("ffd0a46b"))
		canvas.draw_rect(Rect2(x, y - 1, 6, 3), Color("ffe4be"))


static func _music_clock(canvas: Node2D, center: Vector2, elapsed: float, midnight: bool) -> void:
	if center.x < -100:
		return
	var gold := Color("ffda75") if midnight else Color("bf9f7c")
	var mint := Color("7effed")
	if midnight:
		var pulse := fposmod(elapsed, 1.6) / 1.6
		canvas.draw_circle(center, 54 + roundf(pulse * 40), Color(mint, 0.42 * (1.0 - pulse)), false, 3)
		_reflections(canvas, Rect2(center.x - 175, 500, 350, 104), mint, elapsed)
		_chase(canvas, center + Vector2(-161, 84), 17, 20, mint, elapsed)
	canvas.draw_circle(center, 56, Color("161633"))
	canvas.draw_circle(center, 51, gold, false, 4)
	for hour in 12:
		var radial := Vector2.UP.rotated(hour * TAU / 12.0)
		canvas.draw_line(center + (radial * 35).round(), center + (radial * 43).round(), gold, 4)
	canvas.draw_line(center, center + Vector2(0, -24), gold, 7)
	canvas.draw_line(center, center + Vector2(0 if midnight else -8, -33), Color("fff1bd"), 4)
	canvas.draw_circle(center, 5, gold)
	if midnight:
		canvas.draw_rect(Rect2(center + Vector2(-39, 53), Vector2(78, 27)), Color("161633"))
		for x in [-29, -16, 7, 20]:
			canvas.draw_rect(Rect2(center + Vector2(x, 60), Vector2(9, 13)), gold, false, 3)
		for y in [62, 69]:
			canvas.draw_rect(Rect2(center + Vector2(-2, y), Vector2(4, 4)), gold)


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
