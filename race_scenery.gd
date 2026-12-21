extends RefCounted

const Textures = preload("res://district_textures.gd")
const Race = preload("res://race.gd")
static var ROAD: Texture2D:
	get: return Textures.art("res://assets/props/road.png")
static var FIXTURES: Texture2D:
	get: return Textures.art("res://assets/props/fixtures.png")
static var STREET: Texture2D:
	get: return Textures.art("res://assets/race/street.png")
const STREET_SIZES := [Vector2(120, 142), Vector2(104, 130), Vector2(56, 118), Vector2(144, 43), Vector2(120, 104)]
const INK := Color("#231d36")
const CREAM := Color("#fff2cd")
const GOLD := Color("#ffc63c")

# Each prop has a fixed position along the lap, a lane coordinate and a world height.
var props: Array = []


func _init() -> void:
	for distance in range(0, int(Race.L), 12):
		var variant := floori(distance / 12.0) % 4
		var district := Race.zone_index(distance)
		for side: int in [-1, 1]:
			if district == 0:
				_add(distance + side * 3, "atlas", side * 2.22, 12.8, 0, variant)
				if distance % 24 == 0:
					_add(distance + 5, "atlas", side * 1.63, 1.9, 3, variant)
				if distance % 36 == 0:
					_add(distance + 8, "atlas", side * 1.24, 5.5, 2, variant)
			elif district == 1:
				if distance % 36 == 0:
					_add(distance + side * 8, "atlas", side * 2.02, 8.2, 1, variant)
				if distance % 24 == 0:
					_add(distance + 2, "works", side * 1.50, 2.4, variant)
			elif district == 2:
				_add(distance, "light", -1.88, 0.48, variant)
				_add(distance, "light", -3.26, 0.48, variant)
				if distance % 48 == 0:
					_add(distance + 7, "light", 1.24, 0.68, variant)
			else:
				_add(distance, "tent", side * 1.79, 5.1, variant + int(side > 0))
				if side > 0 and distance % 24 == 0:
					_add(distance + 0.01, "lanterns", 0.0, 0.70, variant)
	for arc: Array in Race.ARCS:
		var side := -signf(arc[2])
		for delta in [10.0, 36.0, 64.0]:
			_add(arc[0] + delta, "arrow", side * 1.24, 2.0, -side)
	for bridge in [300, 321, 342, 964]:
		_add(bridge, "bridge", 0.0, 1.0, bridge)
	_add(0, "gate", 0.0, 1.0)
	_add(30, "atlas", 1.42, 5.4, 4, 0)
	_add(504, "exit", 1.62, 5.1, "中清路")
	_add(602, "exit", 1.59, 5.3, "中清路")
	_add(582, "crane", -2.45, 11.8, 1.0)
	_add(771, "crane", 2.52, 10.8, -1.0)
	_add(812, "exit", 1.61, 5.4, "中清路")
	_add(1059, "exit", 1.6, 5.3, "水湳機場")
	_add(1120, "tower", 2.02, 10.8)
	_add(1162, "plane", -2.65, 5.5)
	_add(1225, "tower", 2.04, 9.8)
	_add(1242, "plane", -2.50, 5.0)
	_add(1287, "plane", -2.66, 4.8)
	_add(1360, "tower", 2.18, 9.2)
	_add(1502, "exit", 1.62, 5.3, "中華路夜市")


func _add(s: float, kind: String, lane: float, height: float, detail: Variant = null, variant: int = 0) -> void:
	props.append([fposmod(s, Race.L), kind, lane, height, detail, variant])


func draw_prop(c: Node2D, font: Font, feet: Vector2, h: float, prop: Array, lap: int) -> void:
	if h < 0.8:
		return
	match prop[1]:
		"atlas":
			_atlas(c, feet, h, prop[4], prop[5], prop[2] > 0.0)
		"arrow":
			_sprite(c, FIXTURES, Rect2(133, 511, 175, 247), feet, Vector2(0.69, 1) * h, prop[4] < 0)
		"bridge":
			# The opening between the piers must span both shoulders.
			_sprite(c, FIXTURES, Rect2(417, 127, 420, 243), feet, Vector2(32, 12) * h)
			if prop[4] == 300 or prop[4] == 964:
				_label(c, font, feet - Vector2(0, h * 6.45), h * 6, h * 1.1, "雙十路" if prop[4] == 300 else "中清路")
		"gate":
			_sprite(c, FIXTURES, Rect2(29, 107, 367, 266), feet, Vector2(25, 10) * h)
			_label(c, font, feet - Vector2(0, h * 6.9), h * 9, h * 1.4, "終點" if lap == 2 else "雙十路", GOLD)
		"exit":
			_sprite(c, FIXTURES, Rect2(936, 64, 279, 335), feet, Vector2(0.85, 1) * h)
			var title: String = prop[4]
			var size := minf(0.108, 0.46 / title.length())
			_label(c, font, feet + Vector2(0.062, -0.81) * h, h * 0.48, h * size, title)
		"works":
			_sprite(c, ROAD, Rect2(90, 511, 299, 286), feet, Vector2(1.22, 1) * h)
		"crane":
			_sprite(c, ROAD, Rect2(452, 440, 353, 372), feet + Vector2(prop[4] * 0.14 * h, 0), Vector2(0.975, 1) * h, prop[4] < 0)
		"light":
			_sprite(c, FIXTURES, Rect2(564, 591, 126, 102), feet, Vector2(1.21, 1) * h)
		"tower":
			_sprite(c, ROAD, Rect2(920, 440, 196, 371), feet, Vector2(0.52, 1) * h)
		"plane":
			_sprite(c, ROAD, Rect2(34, 937, 376, 186), feet, Vector2(2.04, 1) * h)
		"tent":
			_sprite(c, ROAD, Rect2(463, 871, 314, 319), feet, Vector2(1.18, 1) * h)
			_label(c, font, feet - Vector2(0, 0.12 * h), h * 0.45, h * 0.119, "雞排" if prop[4] % 2 == 0 else "刨冰")
		"lanterns":
			# Mount the lanterns above the tent eaves, clear of the rider and camera.
			_sprite(c, ROAD, Rect2(841, 928, 374, 224), feet - Vector2(0, h * 5.9), Vector2(38, 15.8) * h)


func _atlas(c: Node2D, feet: Vector2, h: float, row: int, variant: int, right: bool) -> void:
	var size: Vector2 = STREET_SIZES[row]
	var col := variant + 4 * int(right)
	var source := Rect2(Vector2(col * 144.0 + (144.0 - size.x) * 0.5, row * 144.0 + 144.0 - size.y), size)
	var w := h * size.x / size.y
	c.draw_texture_rect_region(STREET, Rect2(feet - Vector2(w * 0.5, h), Vector2(w, h)), source)


func _label(c: Node2D, font: Font, p: Vector2, width: float, size: float, title: String, tint: Color = CREAM) -> void:
	if size >= 8.0:
		var left := p - Vector2(width * 0.5, 0)
		c.draw_string_outline(font, left, title, HORIZONTAL_ALIGNMENT_CENTER, width, int(size), maxi(2, int(size * 0.16)), INK)
		c.draw_string(font, left, title, HORIZONTAL_ALIGNMENT_CENTER, width, int(size), tint)


func _sprite(c: Node2D, sheet: Texture2D, frame: Rect2, feet: Vector2, size: Vector2, flip := false) -> void:
	var dest := Rect2(feet - Vector2(size.x * 0.5, size.y), size)
	if flip:
		dest.size.x *= -1
	c.draw_texture_rect_region(sheet, dest, frame)


func draw_hazard(c: Node2D, p: Vector2, w: float, kind: String) -> void:
	c.draw_rect(Rect2(p - Vector2(w, 0.13 * w), Vector2(2.0, 0.25) * w), Color("#211829b3"))
	# Size each sprite relative to its projected collision half-width.
	match kind:
		"cone":
			_sprite(c, ROAD, Rect2(116, 97, 231, 274), p, Vector2(1.30, 1.45) * w)
		"cart":
			_sprite(c, FIXTURES, Rect2(830, 520, 405, 244), p, Vector2(1.83, 1.11) * w)
		"stall":
			_sprite(c, ROAD, Rect2(890, 77, 280, 305), p, Vector2(1.74, 1.79) * w)
