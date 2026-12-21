extends RefCounted

const Textures = preload("res://district_textures.gd")
const DistrictScenery := preload("res://district_scenery.gd")
const CoastView = preload("res://coast_view.gd")
const DaduView = preload("res://dadu_view.gd")
const TunghaiView = preload("res://tunghai_view.gd")
const StationSidewalk := preload("res://station_sidewalk.gd")
const Station := preload("res://station.gd")
const Route := preload("res://route.gd")
static var SOGO: Texture2D:
	get: return Textures.art("res://assets/sogo-night.png")
static var REST: Texture2D:
	get: return Textures.art("res://assets/dinghecuo-night.png")
const LANDMARKS := [
	"res://assets/district1.png", "res://assets/district2.png",
	"res://assets/district3.png", "res://assets/district4.png",
	"res://assets/district5.png",
]
# The two plazas share an atlas. The other street textures are full panoramas.
const PLAZAS := "res://assets/museum-outlet.png"
const MUSEUM_BLOCKS := [
	PLAZAS, "res://assets/museum-walk.png",
	"res://assets/museum-clock.png", "res://assets/museum-gate.png",
]
const PANORAMAS := {
	Station.MUSEUM_PLAZA_STOP: PLAZAS,
	Station.OUTLET_STOP: PLAZAS,
	10: "res://assets/shinkong-street.png",
	13: "res://assets/chaoma-street.png",
	16: "res://assets/chengching-street.png",
	19: "res://assets/tunghai-market-street.png",
	Route.PROVIDENCE: CoastView.NIGHT,
	25: "res://assets/harbor-street.png",
}
const TRAFFIC := preload("res://assets/station-traffic.png")
const TAXI_FRAME := Rect2(74, 292, 730, 373)
static var STREET: Texture2D:
	get: return Textures.art("res://assets/props/street.png")
const OBJECTS := preload("res://assets/props/objects.png")
const WALKERS := [
	[Rect2(111, 47, 200, 327), Rect2(554, 46, 137, 327), Rect2(931, 48, 202, 327)],
	[Rect2(116, 464, 203, 333), Rect2(552, 464, 137, 334), Rect2(930, 464, 210, 333)],
]
const SCOOTER := [Rect2(60, 893, 297, 327), Rect2(475, 901, 301, 319), Rect2(886, 888, 311, 332)]
const CLOCK := [Rect2(33, 430, 361, 398), Rect2(441, 430, 363, 398), Rect2(830, 426, 417, 418)]


static func draw_district(canvas: CanvasItem, stage: int, left: float, elapsed: float,
		sidewalk: StationSidewalk, midnight: bool, midnight_age: float, broadcast: int) -> void:
	# Standalone draws must switch caches before the first panel is queued.
	Textures.sync_stage(stage)
	var sky := roundf(100.0 + (left - 100.0) * 0.7)
	var road := roundf(left)
	var original: Texture2D = SOGO if stage == Station.SOGO_STOP else Textures.art(PANORAMAS[stage])
	DistrictScenery.draw(canvas, stage, original, sky, road)
	_district_lights(canvas, stage, sky, elapsed, broadcast)
	DistrictScenery.weather(canvas, stage, sky, road, elapsed)
	if stage == Station.SOGO_STOP:
		if midnight:
			canvas.draw_rect(Rect2(0, 0, 1280, 720), Color("130e4180"))
		# The small clock opens above the department-store entrance, in the
		# first camera of the last block. The organ plaza lies further east.
		var x := DistrictScenery.join_x(stage, 3) + 484.0 - sky
		if x < 1480:
			_music_clock(canvas, Vector2(x, 286), elapsed, midnight, midnight_age)
	if sidewalk != null:
		sidewalk.draw(canvas, sky, 443)
	if stage in [10, 13]:
		var x := 1600.0 - fposmod(980 + elapsed * 153.0 + road, 3780.0)
		draw_taxi(canvas, Vector2(roundf(x), 514), Color("cec0cb"))
	elif stage in [19, 25]:
		var x := fposmod(216.0 + elapsed * 114.0 - road, 3630.0) - 70
		_scooter(canvas, Vector2(roundf(x), 506), elapsed)
	elif stage == 7 and not midnight:
		var x := fposmod(810.0 + elapsed * 141.0 - road, 5640.0) - 160
		_scooter(canvas, Vector2(roundf(x), 518), elapsed)
		# A single lane extends across the district. Alternate eastbound passes.
		x = fposmod(3630.0 + elapsed * 141.0 - road, 5640.0) - 160
		draw_taxi(canvas, Vector2(roundf(x), 506), Color("e8b8c4"), false)


# Light positions are registered to the artwork, never the independently
# scrolling lane. The dusk wheel disappears behind the pier's ticket hall.
static func _district_lights(canvas: CanvasItem, stage: int, sky: float, time: float, broadcast: int) -> void:
	var last := DistrictScenery.join_x(stage, 3) - 16.0
	canvas.draw_set_transform(Vector2(-sky, 0))
	match stage:
		7:
			_chase(canvas, Vector2(313, 346), 18, 29, Color("ffdcad"), time)
			_chase(canvas, Vector2(1536, 345), 14, 20, Color("92ffff"), time + 1.2)
			_chase(canvas, Vector2(last + 1774, 395), 18, 22, Color("ffca6e"), time)
		10:
			_chase(canvas, Vector2(341, 349), 13, 38, Color("ffe5af"), time)
			for x in [1630, 1817, 2046]:
				_lamp(canvas, Vector2(x, 337), Color("ffad66"), time + x * 0.006, 0.8)
		13:
			for x in [443, 1219, 1569, 1831, 2059]:
				_chase(canvas, Vector2(x - 31, 306), 5, 13, Color("fff2cb"), time * 0.75)
			_chase(canvas, Vector2(last + 1702, 229), 10, 40, Color("8bf2ff"), time)
		16:
			for x in [2283, DistrictScenery.join_x(stage, 2) + 2557]:
				_lamp(canvas, Vector2(x, 345), Color("ff7476"), time, 2.9)
				_lamp(canvas, Vector2(x + 13, 345), Color("a7d1ff"), time + 0.16, 2.9)
		19:
			for x in [154, 300, 452, 586, 711]:
				_lamp(canvas, Vector2(x, 189), Color("ffca81"), time + x * 0.005, 0.7)
			_chase(canvas, Vector2(2359, 315), 11, 34, Color("a9eece"), time + 1.5)
		Route.PROVIDENCE:
			canvas.draw_set_transform(Vector2.ZERO)
			for mount: Vector2 in [Vector2(272, 264), Vector2(1368, 260), Vector2(2601, 326),
					Vector2(DistrictScenery.join_x(stage, 1) + 1350, 280),
					Vector2(DistrictScenery.join_x(stage, 2) + 1532, 234),
					Vector2(last + 498, 264), Vector2(last + 2456, 313)]:
				if absf(mount.x - sky - 640) < 750:
					CoastView.draw(canvas, CoastView.EXTRAS, broadcast, mount - Vector2(sky, 0), -1)
		Station.OUTLET_STOP:
			_wheel(canvas, Vector2(2617, 150), Vector2(133, 136), time)
			_wheel(canvas, Vector2(last + 2018, 193), Vector2(160, 164), time, true)
			_reflections(canvas, Rect2(2770, 369, 448, 45), Color("ffcf84"), time)
		25:
			for point in [Vector2(455, 351), Vector2(646, 351), Vector2(1118, 147),
					Vector2(2435, 121), Vector2(2696, 306), Vector2(2956, 306)]:
				_lamp(canvas, point, Color("ffcd7d"), time + point.x * 0.002, 1.1)
	canvas.draw_set_transform(Vector2.ZERO)


static func _wheel(canvas: CanvasItem, center: Vector2, radii: Vector2, elapsed: float, pier := false) -> void:
	for bulb in 24:
		var angle := TAU * bulb / 24.0
		var light := center + Vector2(cos(angle), sin(angle)) * radii
		if not pier or light.y < 238:
			_lamp(canvas, light.round(), Color("fff6ac"), elapsed - bulb / 12.0, 0.5)


static func draw(canvas: Node2D, stage: int, left: float, elapsed: float, midnight := false, midnight_age := 0.0) -> void:
	var backdrop: Texture2D
	match stage:
		Route.DADU_PEAK:
			canvas.draw_texture_rect(DaduView.NIGHT, Rect2(-8, -4, 1296, 729), false)
			_breeze(canvas, Rect2(350, 170, 910, 306), Color("dce7dd"), elapsed * 2.1)
			return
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
			_music_clock(canvas, Vector2(1736 - offset, 286), elapsed, midnight, midnight_age)
		8:
			_rest_activity(canvas, offset, elapsed)


# Repeat the approved old-city panoramas at their original scale. Fade the
# leading edge over the preceding tile while keeping both fixed in world space.
const CITY_STEP := 2492.0


static func city_block(canvas: CanvasItem, art: Texture2D, left: float, source: Rect2) -> void:
	var x := left - 12.0
	var fade := 32.0
	var uv := source.position / art.get_size()
	var size := source.size / art.get_size()
	var edge := size.x * fade / (CITY_STEP + fade)
	var clear := Color(Color.WHITE, 0)
	canvas.draw_polygon(PackedVector2Array([Vector2(x, -10), Vector2(x + fade, -10),
			Vector2(x + fade, 732), Vector2(x, 732)]),
			PackedColorArray([clear, Color.WHITE, Color.WHITE, clear]),
			PackedVector2Array([uv, uv + Vector2(edge, 0), uv + Vector2(edge, size.y),
					uv + Vector2(0, size.y)]), art)
	canvas.draw_texture_rect_region(art, Rect2(x + fade, -10, CITY_STEP, 742),
			source.grow_individual(-edge * art.get_width(), 0, 0, 0))


static func draw_street(canvas: CanvasItem, stage: int, left: float, elapsed: float, sidewalk: StationSidewalk = null) -> void:
	var offset := roundf(left)
	if stage == Route.BRIDGE_STAGE:
		TunghaiView.draw_bridge(canvas, offset)
		_reflections(canvas, Rect2(805 - offset, 402, 155, 62), Color("79ffff"), elapsed)
		return
	var backdrop: Texture2D = Textures.art(PANORAMAS[stage])
	canvas.draw_set_transform(Vector2(-offset, 0))
	if stage == Station.MUSEUM_PLAZA_STOP:
		for i in MUSEUM_BLOCKS.size():
			var x := i * CITY_STEP
			if x - 12 > offset + Station.VIEW_WIDTH or x + CITY_STEP + 20 < offset:
				continue
			var art: Texture2D = Textures.art(MUSEUM_BLOCKS[i])
			var source := Rect2(0, 0, 1672, 466) if i == 0 else Rect2(Vector2.ZERO, art.get_size())
			city_block(canvas, art, x, source)
			_breeze(canvas, Rect2(x + 25, 351, 2390, 133), Color("e8f299"), elapsed)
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
	elif stage == Route.PROVIDENCE:
		canvas.draw_texture_rect_region(backdrop, Rect2(-12, -8, 3484, 736),
			Rect2(0, 134, backdrop.get_width(), 455))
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
		Route.PROVIDENCE: # Leaves crossing the campus
			_breeze(canvas, Rect2(150, 382, 3140, 77), Color("d7edaf"), elapsed)
		25: # Port checkpoints and floodlights
			for point in [Vector2(482, 369), Vector2(689, 369), Vector2(1183, 156),
				Vector2(2589, 133), Vector2(2851, 328), Vector2(3131, 328)]:
				_lamp(canvas, point, Color("ffcd7d"), elapsed + point.x * 0.002, 1.1)
	canvas.draw_set_transform(Vector2.ZERO)
	if sidewalk != null:
		sidewalk.draw(canvas, offset, 510 if stage == Station.MUSEUM_PLAZA_STOP else 467)
	else:
		for i in 4:
			var x := roundf(fposmod(428.0 + i * 870.0 + elapsed * 29.0, 3560.0) - 40 - offset)
			if stage == Station.MUSEUM_PLAZA_STOP:
				x = fposmod(x + 40, 3560) - 40
			_walker(canvas, Vector2(x, 467 + i % 2 * 6), elapsed + i, i % 2)
	if stage in [10, 13]:
		var x := roundf(3620.0 - fposmod(3000 + elapsed * 153.0, 3780.0) - offset)
		draw_taxi(canvas, Vector2(x, 514), Color("cec0cb"))
	elif stage in [19, 25]:
		var x := roundf(fposmod(216.0 + elapsed * 114.0, 3630.0) - 70 - offset)
		_scooter(canvas, Vector2(x, 506), elapsed)


static func _draw_landmark(canvas: Node2D, stage: int, left: float, elapsed: float) -> void:
	var offset := roundf(left)
	var atlas: Texture2D = Textures.art(LANDMARKS[stage / 4 - 2])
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
		_walker(canvas, Vector2(x, 514), elapsed, stage % 2)
	elif stage == 14:
		var x := roundf(fposmod(715.0 + elapsed * 121.0, 1660.0) - 145 - offset)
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


static func _music_clock(canvas: CanvasItem, center: Vector2, elapsed: float, midnight: bool, age: float) -> void:
	if center.x < -100:
		return
	var frame := 0
	if midnight:
		var mint := Color("7effed")
		var pulse := fposmod(elapsed, 1.6) / 1.6
		canvas.draw_circle(center, 54 + roundf(pulse * 40), Color(mint, 0.42 * (1.0 - pulse)), false, 3)
		_reflections(canvas, Rect2(center.x - 175, 500, 350, 104), mint, elapsed)
		_chase(canvas, center + Vector2(-161, 84), 17, 20, mint, elapsed)
		frame = 1 if age < 0.46 or age >= 2.22 else 2
	_draw_at_feet(canvas, OBJECTS, CLOCK[frame], center + Vector2(0, 75), 150, Color.WHITE)


static func _sogo_activity(canvas: Node2D, offset: float, elapsed: float) -> void:
	for i in range(4):
		var x := roundf(fposmod(180.0 + i * 680.0 + elapsed * 29.0, 2680.0) - 34 - offset)
		_walker(canvas, Vector2(x, 475 + i % 2 * 5), elapsed + i, i % 2)
	# The frontage has one traffic lane. Alternate passes once both wheels are out of view.
	var travel := fposmod(elapsed * 141.0 + 810, 5640.0)
	if travel < 2820.0:
		_scooter(canvas, Vector2(roundf(travel - 160 - offset), 518), elapsed)
	else:
		draw_taxi(canvas, Vector2(roundf(2660 - (travel - 2820) - offset), 506), Color("e8b8c4"))
	_chase(canvas, Vector2(328 - offset, 389), 18, 29, Color("ffdcad"), elapsed)
	_chase(canvas, Vector2(1560 - offset, 386), 14, 20, Color("92ffff"), elapsed + 1.2)
	var phase := int(elapsed * 2.5) % 3
	canvas.draw_rect(Rect2(2098 + phase * 92 - offset, 388, 5, 4), Color("ffd19d"))


static func _rest_activity(canvas: Node2D, offset: float, elapsed: float) -> void:
	var x := roundf(fposmod(180.0 + elapsed * 22.0, 1460.0) - 65 - offset)
	_walker(canvas, Vector2(x, 454), elapsed, 1)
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


static func _walker(canvas: CanvasItem, feet: Vector2, elapsed: float, variant: int) -> void:
	var step: int = [1, 0, 1, 2][int(elapsed * 4 * 11 / TAU) % 4]
	var height := 96 if feet.y > 500 else 84
	_draw_at_feet(canvas, STREET, WALKERS[variant][step], feet, height, Color("c7c0d4"))


static func _scooter(canvas: CanvasItem, feet: Vector2, elapsed: float) -> void:
	_draw_at_feet(canvas, STREET, SCOOTER[int(elapsed * 4) % 3], feet, 112, Color("d7c9db"))


static func draw_taxi(canvas: CanvasItem, feet: Vector2, tint: Color, westbound := true) -> void:
	canvas.draw_set_transform(feet, 0, Vector2(1, 0.05))
	canvas.draw_circle(Vector2.ZERO, 114, Color("20203866"))
	canvas.draw_set_transform(feet, 0, Vector2(-1 if westbound else 1, 1))
	_draw_at_feet(canvas, TRAFFIC, TAXI_FRAME, Vector2.ZERO, 133, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func _draw_at_feet(canvas: CanvasItem, texture: Texture2D, source: Rect2, feet: Vector2,
		height: float, tint: Color) -> void:
	var size := (source.size * (height / source.size.y)).round()
	canvas.draw_texture_rect_region(texture, Rect2(feet - Vector2(roundf(size.x / 2), height), size), source, tint)
