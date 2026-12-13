extends RefCounted

const Race = preload("res://race.gd")
const STREET := preload("res://assets/race/street.png")
const STREET_SIZES := [Vector2(120, 142), Vector2(104, 130), Vector2(56, 118), Vector2(144, 43), Vector2(120, 104)]
const INK := Color("#231d36")
const CREAM := Color("#fff2cd")
const GOLD := Color("#ffc63c")
const CONE := Color("#ff6b32")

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
				_add(distance + side * 2, "tent", side * 1.79, 5.1, variant + int(side > 0))
				if side > 0 and distance % 24 == 0:
					_add(distance + 5, "lanterns", 0.0, 0.70, variant)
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
			_direction(c, feet, h, prop[4])
		"bridge":
			_bridge(c, font, feet, h, prop[4])
		"gate":
			_gate(c, font, feet, h, lap)
		"exit":
			_exit(c, font, feet, h, prop[4])
		"works":
			_works(c, feet, h, prop[4])
		"crane":
			_crane(c, feet, h, prop[4])
		"light":
			_light(c, feet, h, prop[4])
		"tower":
			_tower(c, feet, h)
		"plane":
			_plane(c, feet, h)
		"tent":
			_tent(c, font, feet, h, prop[4])
		"lanterns":
			_lanterns(c, feet, h)


func _atlas(c: Node2D, feet: Vector2, h: float, row: int, variant: int, right: bool) -> void:
	var size: Vector2 = STREET_SIZES[row]
	var col := variant + 4 * int(right)
	var source := Rect2(Vector2(col * 144.0 + (144.0 - size.x) * 0.5, row * 144.0 + 144.0 - size.y), size)
	var w := h * size.x / size.y
	c.draw_texture_rect_region(STREET, Rect2(feet - Vector2(w * 0.5, h), Vector2(w, h)), source)


func _box(c: Node2D, p: Vector2, h: float, x: float, y: float, w: float, height: float, color: Color) -> void:
	c.draw_rect(Rect2(p + Vector2(x, y) * h, Vector2(w, height) * h), color)


func _shape(c: Node2D, p: Vector2, h: float, color: Color, points: PackedVector2Array) -> void:
	for i in points.size():
		points[i] = p + points[i] * h
	c.draw_colored_polygon(points, color)


func _label(c: Node2D, font: Font, p: Vector2, width: float, size: float, title: String, tint: Color = CREAM) -> void:
	if size >= 8.0:
		c.draw_string(font, p - Vector2(width * 0.5, 0), title, HORIZONTAL_ALIGNMENT_CENTER, width, int(size), tint)


func _direction(c: Node2D, p: Vector2, h: float, dir: float) -> void:
	_box(c, p, h, -0.04, -0.9, 0.08, 0.9, INK)
	_box(c, p, h, -0.52, -1.0, 1.04, 0.61, INK)
	_box(c, p, h, -0.48, -0.96, 0.96, 0.53, GOLD)
	for n: float in [-0.17, 0.19]:
		var center := p + Vector2(n * dir, -0.70) * h
		_shape(c, center, h, INK, PackedVector2Array([Vector2(-0.20 * dir, -0.20), Vector2(0.0, -0.20), Vector2(0.19 * dir, 0.0), Vector2(0, 0.20), Vector2(-0.20 * dir, 0.20), Vector2(-0.02 * dir, 0.0)]))


func _bridge(c: Node2D, font: Font, p: Vector2, scale: float, spot: int) -> void:
	var deck := p - Vector2(0, scale * 5.4)
	for side: float in [-1.0, 1.0]:
		var column := p + Vector2(side * scale * 7.75, 0)
		_box(c, column, scale, -0.62, -5.4, 1.24, 5.4, Color("#4e4556"))
		_box(c, column, scale, -0.43, -5.4, 0.82, 5.4, Color("#89737e"))
		_box(c, column, scale, -0.48, -1.05, 0.96, 1.05, GOLD)
		for band in range(3):
			_box(c, column, scale, -0.48, -1.02 + band * 0.35, 0.96, 0.14, INK)
		_box(c, deck, scale, side * 4.0 - 0.70, -0.12, 1.40, 0.16, CREAM)
	c.draw_rect(Rect2(-200, deck.y - scale * 2.48, 1360, scale * 2.42), Color("#342a42"))
	c.draw_rect(Rect2(-200, deck.y - scale * 2.36, 1360, scale * 1.47), Color("#776175"))
	c.draw_rect(Rect2(-200, deck.y - scale * 2.32, 1360, scale * 0.13), Color("#e69974"))
	if spot == 300 or spot == 964:
		var sign_pos := deck - Vector2(0, scale * 0.69)
		_box(c, sign_pos, scale, -3.15, -1.54, 6.3, 1.54, CREAM)
		_box(c, sign_pos, scale, -3.07, -1.46, 6.14, 1.38, Color("#1b6e60"))
		_label(c, font, sign_pos - Vector2(0, scale * 0.33), 5.96 * scale, 1.01 * scale, "雙十路" if spot == 300 else "中清路")


func _gate(c: Node2D, font: Font, p: Vector2, scale: float, lap: int) -> void:
	var width := 6.73
	for side: float in [-1.0, 1.0]:
		_box(c, p, scale, side * width - 0.14, -6.2, 0.28, 6.2, INK)
		_box(c, p, scale, side * width - 0.07, -6.2, 0.14, 6.2, CONE)
	_box(c, p, scale, -width, -6.3, width * 2.0, 1.26, INK)
	for col in range(24):
		for row in range(3):
			if (col + row) % 2 == 0:
				_box(c, p, scale, -width + col * width / 12.0, -6.3 + row * 0.42, width / 12.0, 0.42, CREAM)
	_box(c, p, scale, -2.85, -6.45, 5.7, 1.55, INK)
	_label(c, font, p - Vector2(0, scale * 5.32), 5.5 * scale, scale * 0.93, "終點" if lap == 2 else "雙十路", GOLD)


func _exit(c: Node2D, font: Font, p: Vector2, h: float, title: String) -> void:
	_box(c, p, h, -0.058, -0.81, 0.116, 0.81, Color("#777f83"))
	_box(c, p, h, -0.75, -1.0, 1.5, 0.42, INK)
	_box(c, p, h, -0.72, -0.97, 1.44, 0.36, CREAM)
	_box(c, p, h, -0.70, -0.95, 1.40, 0.32, Color("#206d51"))
	_label(c, font, p - Vector2(0.09, 0.727) * h, h * 1.11, h * 0.20, title)
	_shape(c, p + Vector2(0.53, -0.79) * h, h, CREAM, PackedVector2Array([Vector2(-0.07, 0.07), Vector2(-0.07, -0.01), Vector2(0.01, -0.01), Vector2(0.01, -0.08), Vector2(0.09, 0), Vector2(0, 0.08)]))


func _works(c: Node2D, p: Vector2, h: float, variant: int) -> void:
	_box(c, p, h, -0.84, -0.58, 1.68, 0.49, INK)
	_box(c, p, h, -0.82, -0.56, 1.64, 0.30, Color("#c4934e"))
	for i in range(5):
		_box(c, p, h, -0.79 + i * 0.33, -0.55, 0.13, 0.28, Color("#f7ad48"))
	if variant < 2:
		_box(c, p, h, -0.63, -0.86, 0.09, 0.32, INK)
		_box(c, p, h, -0.70, -1.0, 0.21, 0.16, GOLD)
		_box(c, p, h, 0.48, -0.86, 0.09, 0.32, INK)
		_box(c, p, h, 0.42, -1.0, 0.21, 0.16, GOLD)


func _crane(c: Node2D, p: Vector2, h: float, dir: float) -> void:
	var steel := Color("#bc8347")
	_box(c, p, h, -0.135, -0.88, 0.27, 0.88, INK)
	_box(c, p, h, -0.105, -0.87, 0.21, 0.87, steel)
	for rung in range(7):
		var start := p + h * Vector2(-0.10, -0.10 - rung * 0.11)
		c.draw_line(start, start + h * Vector2(0.20, -0.096), INK, maxf(1.0, h * 0.019))
	_box(c, p, h, -0.24, -0.89, 0.48, 0.13, Color("#a69985"))
	_box(c, p, h, -0.23, -0.91, 0.46, 0.06, GOLD)
	var boom := p + Vector2(dir * 0.80, -0.92) * h
	var pivot := p - Vector2(0, h)
	c.draw_line(pivot + Vector2(-0.25 * dir, 0.11) * h, boom, steel, maxf(1.0, h * 0.052))
	c.draw_line(pivot, boom, Color("#6b5c66"), maxf(0.7, h * 0.018))
	c.draw_line(boom, boom + Vector2(0, 0.31) * h, INK, maxf(0.7, h * 0.016))
	_box(c, boom, h, -0.105, 0.28, 0.21, 0.09, Color("#a68565"))


func _light(c: Node2D, p: Vector2, h: float, variant: int) -> void:
	_box(c, p, h, -0.22, -0.70, 0.44, 0.70, Color("#515658"))
	var beam := Color("#f2e6b4") if variant != 1 else Color("#89d4f0")
	c.draw_circle(p - Vector2(0, h * 0.72), h * 0.88, Color(beam, 0.19))
	_box(c, p, h, -0.34, -0.95, 0.68, 0.37, beam)


func _tower(c: Node2D, p: Vector2, h: float) -> void:
	_box(c, p, h, -0.21, -0.72, 0.42, 0.72, Color("#7f8b95"))
	_box(c, p, h, -0.19, -0.72, 0.28, 0.72, Color("#c4bdb2"))
	for row in range(3):
		_box(c, p, h, -0.10, -0.53 + row * 0.14, 0.09, 0.048, Color("#79748a"))
	_shape(c, p, h, Color("#333a54"), PackedVector2Array([Vector2(-0.23, -0.64), Vector2(-0.36, -0.85), Vector2(0.36, -0.85), Vector2(0.23, -0.64)]))
	for i in range(4):
		_box(c, p, h, -0.27 + i * 0.14, -0.83, 0.105, 0.097, Color("#aedbdd"))
	_box(c, p, h, -0.38, -0.88, 0.76, 0.045, Color("#f5ddd0"))
	_box(c, p, h, -0.017, -0.996, 0.034, 0.12, Color("#485875"))
	_box(c, p, h, -0.045, -1.00, 0.09, 0.035, Color("#ffb25d"))


func _plane(c: Node2D, p: Vector2, h: float) -> void:
	_shape(c, p, h, Color("#bac1ca"), PackedVector2Array([Vector2(-0.7, -0.36), Vector2(-1.18, -0.63), Vector2(-0.91, -0.66), Vector2(-0.25, -0.46), Vector2(0.42, -0.46), Vector2(0.94, -0.57), Vector2(1.32, -0.56), Vector2(0.83, -0.34)]))
	_shape(c, p, h, Color("#eee5db"), PackedVector2Array([Vector2(-1.11, -0.46), Vector2(-0.83, -0.52), Vector2(-0.74, -0.96), Vector2(-0.54, -0.96), Vector2(-0.39, -0.54), Vector2(0.74, -0.52), Vector2(1.06, -0.44), Vector2(1.18, -0.34), Vector2(0.88, -0.25), Vector2(-0.75, -0.31)]))
	_box(c, p, h, -0.66, -0.45, 1.59, 0.047, Color("#a95376"))
	for i in range(7):
		_box(c, p, h, -0.45 + i * 0.16, -0.49, 0.06, 0.045, Color("#5c6c86"))
	for x in [-0.45, 0.57]:
		c.draw_circle(p + Vector2(x, -0.17) * h, h * 0.081, INK)


func _tent(c: Node2D, font: Font, p: Vector2, h: float, variant: int) -> void:
	var fabric: Color = [Color("#ad435b"), Color("#bd6948"), Color("#6e5382")][variant % 3]
	_box(c, p, h, -0.56, -0.72, 1.12, 0.69, Color("#302338"))
	_box(c, p, h, -0.47, -0.68, 0.94, 0.48, Color("#a3635d"))
	_box(c, p, h, -0.40, -0.58, 0.8, 0.24, Color("#f5bf6a"))
	_box(c, p, h, -0.49, -0.33, 0.98, 0.07, CREAM)
	_shape(c, p, h, fabric, PackedVector2Array([Vector2(-0.67, -0.69), Vector2(-0.38, -0.96), Vector2(0.39, -0.96), Vector2(0.67, -0.69)]))
	_box(c, p, h, -0.67, -0.70, 1.34, 0.08, fabric.lightened(0.20))
	if h < 16.0:
		return
	_box(c, p, h, -0.33, -0.57, 0.48, 0.17, Color("#824b47"))
	_label(c, font, p - Vector2(0.09, 0.434) * h, h * 0.44, h * 0.119, "雞排" if variant % 2 == 0 else "刨冰")
	_box(c, p, h, 0.21, -0.55, 0.14, 0.23, CREAM)
	for row in range(3):
		_box(c, p, h, 0.23, -0.51 + row * 0.055, 0.10, 0.020, Color("#ac645e"))
	for side: float in [-1.0, 1.0]:
		var lantern := p + Vector2(side * 0.48, -0.54) * h
		c.draw_line(lantern - Vector2(0, 0.11) * h, lantern, INK, maxf(0.7, h * 0.018))
		c.draw_circle(lantern, h * 0.081, Color("#ee6d4f"))
		c.draw_circle(lantern, h * 0.038, GOLD)


func _lanterns(c: Node2D, p: Vector2, h: float) -> void:
	var top := p - Vector2(0, h * 8.1)
	var last := top - Vector2(h * 13.0, 0)
	for i in range(11):
		var bulb := top + Vector2((i - 5) * 2.6, sin(i * PI / 10.0) * 1.5) * h
		c.draw_line(last, bulb, Color("#412639"), maxf(0.65, h * 0.055))
		var beam := Color("#ffa66b") if i % 2 else Color("#ffe088")
		c.draw_circle(bulb, h * 0.32, Color(beam, 0.16))
		c.draw_circle(bulb, h * 0.139, beam)
		last = bulb


func draw_hazard(c: Node2D, p: Vector2, w: float, kind: String) -> void:
	_box(c, p, w, -1.0, -0.13, 2.0, 0.25, Color("#211829b3"))
	match kind:
		"cone":
			_box(c, p, w, -0.74, -0.15, 1.48, 0.15, INK)
			_shape(c, p, w, CONE, PackedVector2Array([Vector2(-0.58, -0.15), Vector2(-0.12, -1.25), Vector2(0.12, -1.25), Vector2(0.58, -0.15)]))
			_shape(c, p, w, CREAM, PackedVector2Array([Vector2(-0.38, -0.63), Vector2(-0.28, -0.88), Vector2(0.28, -0.88), Vector2(0.38, -0.63)]))
		"cart":
			_wheels(c, p, w)
			_box(c, p, w, -0.91, -0.39, 1.82, 0.22, Color("#489991"))
			_box(c, p, w, -0.69, -0.88, 0.65, 0.53, Color("#d88a3c"))
			_box(c, p, w, -0.01, -0.71, 0.68, 0.36, Color("#cc6362"))
			_box(c, p, w, 0.74, -1.01, 0.10, 0.70, CREAM)
			_box(c, p, w, 0.57, -1.03, 0.32, 0.10, CREAM)
			_box(c, p, w, -0.93, -0.38, 1.84, 0.07, CREAM)
		"stall":
			_wheels(c, p, w)
			_box(c, p, w, -0.88, -0.84, 1.76, 0.68, Color("#9e3a55"))
			_box(c, p, w, -0.69, -1.33, 1.38, 0.51, Color("#62374e"))
			_box(c, p, w, -0.63, -1.30, 1.26, 0.41, Color("#f9bd6a"))
			_shape(c, p, w, Color("#dc5d4b"), PackedVector2Array([Vector2(-0.97, -1.35), Vector2(-0.61, -1.72), Vector2(0.61, -1.72), Vector2(0.97, -1.35)]))
			_box(c, p, w, -0.96, -1.37, 1.92, 0.13, CREAM)
			_box(c, p, w, -0.77, -0.71, 1.54, 0.075, GOLD)


func _wheels(c: Node2D, p: Vector2, w: float) -> void:
	for side: float in [-1.0, 1.0]:
		var wheel := p + Vector2(side * 0.63, -0.19) * w
		c.draw_circle(wheel, 0.21 * w, INK)
		c.draw_circle(wheel, 0.085 * w, CREAM)
