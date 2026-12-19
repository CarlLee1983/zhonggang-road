extends RefCounted

const Station := preload("res://station.gd")
const SCREENS := preload("res://assets/streets/streetscape.png")
# Original architecture above each curb. The longer entrances also keep the
# eastern end of the original panoramas. The two plazas share one texture.
const ENTRANCE := {
	7: Rect2(0, 0, 1272, 254), 10: Rect2(0, 0, 1330, 243),
	13: Rect2(0, 0, 1330, 245), 16: Rect2(0, 0, 1330, 247),
	19: Rect2(0, 0, 1742, 249), 22: Rect2(0, 134, 2171, 271),
	29: Rect2(0, 471, 1672, 315), 25: Rect2(0, 0, 1742, 240),
}
# Signed 1-based cell, with negative values facing west.
const JOINS := {
	7: [[1, Color("9a9ad0")], [-2, Color("b491c2")], [-1, Color("a993c4")]],
	10: [[2, Color("edcadb")], [-1, Color("d7c0ef")], [1, Color("aeb7e3")]],
	13: [[-2, Color("fff5ea")], [1, Color("8da9ed")], [2, Color("85afff")]],
	16: [[-1, Color("fbcae0")], [2, Color("9dcfff")], [1, Color("89a9ee")]],
	19: [[1, Color("aab6df")], [-1, Color("c8c0e8")], [-3, Color("ffd5a1")]],
	22: [[-3, Color("a1c1ef")], [1, Color("9aade0")], [3, Color("c6c1e6")]],
	29: [[3, Color("ffd2b4")], [-3, Color("ffbdcb")], [1, Color("ffc1bc")]],
	25: [[-4, Color("ffbd91")], [2, Color("d0b3bf")], [4, Color("91b9ef")]],
}

# Keep only the current street's panoramas in memory. Called on stage changes
# and, for direct entrances or isolated render tests, on the first draw.
static var _stage := -1
static var _blocks: Array[Texture2D] = []


static func prepare(stage: int) -> void:
	if stage == _stage:
		return
	_stage = stage
	_blocks.clear()
	if Station.is_district(stage):
		for number in range(2, 5):
			_blocks.append(load("res://assets/streets/stage-%d-%d.png" % [stage, number]))


# The original first join is at 2496. Each additional wave adds 1100 px
# of road, or 770 px at skyline speed. Keep both edges under the 40 px
# opaque core of the tree or column, even at the very top of the frame.
static func join_x(stage: int, index: int) -> float:
	var cleared: int = Station.segment_starts(stage)[index]
	return 2496.0 + (cleared - 3) * 770.0


static func panel(stage: int, index: int) -> Rect2:
	var left := -12.0 if index == 0 else join_x(stage, index) - 16
	# All finales have three waves plus the walk to the exit and hit shake.
	var width := 2710.0 if index == 3 else join_x(stage, index + 1) + 16 - left
	var top := -64.0 if index > 0 and width > 3000 and stage != 16 else -10.0
	return Rect2(left, top, width, 451 - top)


# A moon, clock or wheel must keep its round silhouette. Register its
# bounding strip separately and spread the rest of the width across shops.
# Pairs are source and destination x, relative to the start of each image.
const STRIPS := {
	7: {
		0: [Vector2(552, 1100), Vector2(607, 1200)],
		1: [Vector2(945, 1026), Vector2(1030, 1103)],
		2: [Vector2(945, 1026), Vector2(1030, 1103)],
		3: [Vector2(930, 1175), Vector2(1047, 1281), Vector2(1420, 1810), Vector2(1720, 2078)],
	},
	16: {
		1: [Vector2(1914, 2775), Vector2(2012, 2866)],
		2: [Vector2(1280, 1857), Vector2(1372, 1944)],
		3: [Vector2(312, 407), Vector2(426, 511)],
	},
	29: {
		0: [Vector2(1158, 2034), Vector2(1410, 2374)],
		1: [Vector2(2000, 2910), Vector2(2130, 3040)],
		2: [Vector2(2000, 2910), Vector2(2130, 3040)],
		3: [Vector2(1200, 1770), Vector2(1880, 2270), Vector2(2050, 2540), Vector2(2115, 2598)],
	},
}


static func draw(canvas: CanvasItem, stage: int, original: Texture2D, sky: float, offset: float) -> void:
	prepare(stage)
	for i in 4:
		var rect := panel(stage, i)
		rect.position.x -= sky
		if rect.end.x < 0 or rect.position.x > Station.VIEW_WIDTH:
			continue
		var art: Texture2D = original if i == 0 else _blocks[i - 1]
		var source: Rect2 = ENTRANCE[stage] if i == 0 else Rect2(0, 0, 2172, 450)
		if stage == Station.OUTLET_STOP and i == 0:
			# Reflect only the west shopfront, as on the original street.
			var extra := rect.size.x - 2870
			rect.position.x += extra
			rect.size.x = 2870
			canvas.draw_set_transform(rect.position, 0, Vector2(-1, 1))
			_block(canvas, art, Rect2(0, 0, extra, 461), Rect2(0, 471, 247, 315))
			canvas.draw_set_transform(Vector2.ZERO)
		if STRIPS.has(stage) and STRIPS[stage].has(i):
			var start := Vector2.ZERO
			for end: Vector2 in STRIPS[stage][i]:
				var width := end - start
				_block(canvas, art, Rect2(rect.position.x, rect.position.y, width.y, rect.size.y),
						Rect2(source.position.x, source.position.y, width.x, source.size.y))
				rect.position.x += width.y
				rect.size.x -= width.y
				source.position.x += width.x
				source.size.x -= width.x
				start = end
		_block(canvas, art, rect, source)
	_road(canvas, _blocks[0], offset)
	for i in range(1, 4):
		var x := join_x(stage, i) - sky
		if stage in [13, 16, 22] and x > -480 and x < Station.VIEW_WIDTH + 480:
			_dusk(canvas, x, stage, i)
		if x < -232 or x > Station.VIEW_WIDTH + 232:
			continue
		var mask: Array = JOINS[stage][i - 1]
		var cell: int = mask[0]
		canvas.draw_set_transform(Vector2(x, 450), 0, Vector2(signi(cell), 1))
		canvas.draw_texture_rect_region(SCREENS, Rect2(-232, -510, 464, 520),
				Rect2((absi(cell) - 1) * 464, 0, 464, 520), mask[1])
		canvas.draw_set_transform(Vector2.ZERO)


# Fade to the same cool twilight behind both sides of the silhouette.
# The gradient follows the panorama, so reversing never changes the light.
static func _dusk(canvas: CanvasItem, x: float, stage: int, index: int) -> void:
	var shade := Color("444988") if index == 1 else Color("2f3a78")
	if stage == 22:
		shade = Color("516692")
	var clear := Color(shade, 0)
	for side: int in [-1, 1]:
		var edge := x + side * 480
		var top := Color(shade, 0.56 if side == -1 else 0.32)
		canvas.draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(edge, 0),
				Vector2(edge, 451), Vector2(x, 451)]), PackedColorArray([top, clear, clear, Color(shade, 0.12)]))


# Keep a narrow apron below each original curb for the near road to fade over.
static func _block(canvas: CanvasItem, art: Texture2D, rect: Rect2, source: Rect2) -> void:
	source.size.y += 24 * source.size.y / rect.size.y
	rect.size.y += 24
	canvas.draw_texture_rect_region(art, rect, source)


# Only the empty asphalt is tiled. Reverse alternate strips to line up the
# reflections at their edges, and blend out the curb over the first 24 px.
static func _road(canvas: CanvasItem, art: Texture2D, offset: float) -> void:
	const WIDTH := 1971.0
	var tile := floori((offset + 33.0) / WIDTH)
	var x := tile * WIDTH - offset - 33.0
	while x < Station.VIEW_WIDTH:
		var flip := tile % 2 != 0
		canvas.draw_set_transform(Vector2(x + WIDTH if flip else x, 451), 0, Vector2(-1 if flip else 1, 1))
		var clear := Color(Color.WHITE, 0)
		var size := art.get_size()
		canvas.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(WIDTH, 0),
				Vector2(WIDTH, 24), Vector2(0, 24)]), PackedColorArray([clear, clear, Color.WHITE, Color.WHITE]),
				PackedVector2Array([Vector2(220, 450) / size, Vector2(1916, 450) / size,
						Vector2(1916, 474) / size, Vector2(220, 474) / size]), art)
		canvas.draw_texture_rect_region(art, Rect2(0, 24, WIDTH, 257), Rect2(220, 474, 1696, 250))
		canvas.draw_set_transform(Vector2.ZERO)
		x += WIDTH
		tile += 1


const BRANCHES := preload("res://assets/props/station_branches.png")
const STEMS := [Rect2(43, 22, 687, 326), Rect2(806, 22, 688, 322),
		Rect2(33, 416, 695, 328), Rect2(794, 416, 707, 297)]
const LEAVES := [Rect2(166, 859, 100, 101), Rect2(526, 863, 117, 88),
		Rect2(916, 859, 96, 95), Rect2(1271, 868, 117, 86)]
const LEAF_TINT := {
	7: Color("9676b7"), 10: Color("ac81b5"), 13: Color("8c9fc4"), 16: Color("90adc6"),
	19: Color("e0bb85"), 22: Color("86b6cb"), 29: Color("ffb89d"), 25: Color("948fb7"),
}


static func weather(canvas: CanvasItem, stage: int, sky: float, road: float, time: float) -> void:
	var near := roundf(road * 1.25)
	var center := sky + Station.VIEW_WIDTH / 2
	var last := join_x(stage, 3)
	match stage:
		10, 22, 25:
			var storm := stage == 25
			var arrival := join_x(stage, 1 if stage == 10 else 2)
			var rain := smoothstep(arrival - 780, arrival + 440, center)
			if not storm:
				rain *= 1.0 - smoothstep(last - 390, last + 820, center)
			if rain > 0.0:
				_rain(canvas, near, time, rain, storm)
		16:
			var mist := 0.045 + 0.14 * smoothstep(join_x(stage, 1), last, center)
			var tint := Color("b7d6ec")
			var clear := Color(tint, 0)
			var white := Color(tint, mist * (0.89 + 0.11 * cos(time * 0.8)))
			canvas.draw_polygon(PackedVector2Array([Vector2(0, 96), Vector2(1280, 96),
					Vector2(1280, 458), Vector2(0, 458)]), PackedColorArray([clear, clear, white, white]))
	_foliage(canvas, stage, near, time)


static func _rain(canvas: CanvasItem, near: float, time: float, strength: float, storm: bool) -> void:
	var drift := -199.0 if storm else -104.0
	var count := 126 if storm else 82
	for i in count:
		var t := time * (0.82 + 0.085 * (i % 5))
		var point := Vector2(fposmod(i * 397.0 + t * drift - near, 1320) - 20,
				fposmod(i * 137.0 + t * 449.0, 760) - 20).round()
		var streak := Vector2(drift / 449.0, 1.0) * (10 + i % 9)
		canvas.draw_line(point, point + streak.round(), Color("c4e4ff", strength * (0.14 + 0.055 * (i % 4))), 1.2)


static func _foliage(canvas: CanvasItem, stage: int, near: float, time: float) -> void:
	var tint: Color = LEAF_TINT[stage]
	var speed := 2.1 if stage == 19 else (1.55 if stage in [22, 25, 29] else 0.7)
	var wind := -1 if stage in [10, 25, 29] else 1
	# Irregular spacing and alternating silhouettes leave the skyline visible.
	var first := floori(near / 1510.0)
	for i in range(first - 1, first + 2):
		var x := i * 1510 + 350 + posmod(stage * 47 + i * 337, 720) - near
		var phase := time * speed + i * 2.3
		var cell := posmod(i + stage, 4)
		if x > -200 and x < 1480 and not (stage == 25 and i > 7):
			var scale := 0.38 + 0.035 * cos(i * 1.7)
			canvas.draw_set_transform(Vector2(x, -28), 0.018 * sin(phase * 2),
					Vector2(scale * (-1 if i % 2 == 0 else 1), scale))
			canvas.draw_texture_rect_region(BRANCHES, Rect2(-340, 0, STEMS[cell].size.x, STEMS[cell].size.y),
					STEMS[cell], tint)
			canvas.draw_set_transform(Vector2.ZERO)
	for i in (13 if stage == 19 else 5):
		var phase := time * speed + i * 1.73
		var y := fposmod(phase * (27 + i % 4), 370)
		var x := fposmod(phase * wind * (75 + i % 3 * 14) - near + i * 763, 1330) - 25
		var point := Vector2(x, y + 36.0 + 19 * sin(phase * 1.7))
		var alpha := smoothstep(0, 50, y) * (1.0 - smoothstep(285, 370, y))
		canvas.draw_set_transform(point.round(), phase * 1.8)
		canvas.draw_texture_rect_region(BRANCHES, Rect2(-7, -6, 14, 12), LEAVES[i % 4], Color(tint, alpha))
	canvas.draw_set_transform(Vector2.ZERO)
