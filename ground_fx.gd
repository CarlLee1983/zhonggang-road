extends RefCounted

enum { SWIPE, RUSH, IMPACT, SPIN, SPRAY, REFUGE }
enum { JOIN_LEFT = 1, JOIN_RIGHT = 2 }

const INK := Color("24152f")
const CREST := Color("ffe1a4")

# Each point gives lengthwise position, brush center and half-width in the footprint.
const SWEEP := [
	Vector3(0.024, 0.55, 0.003), Vector3(0.14, 0.39, 0.053),
	Vector3(0.28, 0.26, 0.11), Vector3(0.41, 0.25, 0.13),
	Vector3(0.54, 0.32, 0.15), Vector3(0.67, 0.44, 0.145),
	Vector3(0.76, 0.56, 0.12), Vector3(0.85, 0.69, 0.083),
	Vector3(0.92, 0.79, 0.045), Vector3(0.985, 0.94, 0.004),
]
const SWEEP_TAIL := [
	Vector3(0.42, 0.55, 0.005), Vector3(0.51, 0.55, 0.032),
	Vector3(0.62, 0.65, 0.061), Vector3(0.73, 0.78, 0.042),
	Vector3(0.82, 0.91, 0.003),
]
const SKID := [
	Vector3(0.018, 0.32, 0.003), Vector3(0.11, 0.20, 0.06),
	Vector3(0.24, 0.17, 0.12), Vector3(0.35, 0.21, 0.128),
	Vector3(0.49, 0.27, 0.082), Vector3(0.56, 0.26, 0.028),
	Vector3(0.69, 0.21, 0.003),
]
const SKID_LOW := [
	Vector3(0.26, 0.83, 0.003), Vector3(0.37, 0.80, 0.031),
	Vector3(0.49, 0.76, 0.095), Vector3(0.61, 0.79, 0.139),
	Vector3(0.73, 0.82, 0.12), Vector3(0.83, 0.79, 0.066),
	Vector3(0.912, 0.72, 0.035), Vector3(0.985, 0.64, 0.004),
]


static func lane(canvas: CanvasItem, area: Rect2, tint: Color, style: int, facing: int = 1,
		live: float = -1.0, rise: float = 0.0, join: int = 0) -> void:
	if not area.has_area() or tint.a <= 0.0:
		return
	var clipped := minf(area.size.x, area.size.y)
	var accent := Color(tint.lerp(CREST, 0.38 * (1.0 - clampf(live, 0.0, 1.0))), tint.a) if live >= 0.0 else tint
	var small_front := live >= 0.0 and clipped <= 24.0
	_wash(canvas, area, accent, rise, style == REFUGE, join, small_front)
	if clipped < 5.0:
		return
	if small_front:
		_front(canvas, area, accent, facing, rise)
		return
	match style:
		SWIPE:
			_swipe(canvas, area, accent, facing, rise)
		RUSH:
			if join != 0 and area.size.x < 45.0:
				_brush(canvas, area, SKID_LOW, accent, facing, rise, 0.53)
			elif area.size.y <= 25.0:
				_skid_blades(canvas, area, accent, facing, rise)
			else:
				_rush(canvas, area, accent, facing, rise)
		IMPACT:
			_impact(canvas, area, accent, facing, rise)
		SPIN:
			_spin(canvas, area, accent, live)
		SPRAY:
			_spray(canvas, area, accent, facing, rise)
		REFUGE:
			_refuge(canvas, area, tint, rise)


static func _wash(canvas: CanvasItem, area: Rect2, tint: Color, rise: float, safe: bool,
		join: int, small_front: bool) -> void:
	var mist := Color("807486").lerp(tint, 0.16)
	var hue := INK.lerp(tint, 0.15)
	if safe:
		mist = Color("74d8bb").lerp(tint, 0.46)
		hue = Color("398a76").lerp(tint, 0.74)
	elif small_front:
		mist = INK.lerp(tint, 0.48)
		hue = INK.lerp(tint, 0.57)
	var feather := minf(4.0 / area.size.x, 0.17)
	var rim := minf(2.5 / area.size.y, 0.17)
	var columns := PackedFloat32Array([0.0, feather, 0.22, 0.41, 0.61, 0.8, 1.0 - feather, 1.0])
	var rows := PackedFloat32Array([0.0, rim, 0.22, 0.45, 0.68, 1.0 - rim, 1.0])
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var triangles := PackedInt32Array()
	# Inward shading traces a loose curve inside the exact hit bounds.
	for y in rows.size():
		for x in columns.size():
			var along := columns[x]
			var depth := rows[y]
			var shared_edge := (x <= 1 and join & JOIN_LEFT) or (x >= columns.size() - 2 and join & JOIN_RIGHT)
			var spanning := sin(PI * along)
			var curl := 0.48 - 0.22 * spanning + 0.12 * sin(TAU * along)
			var density := (1.0 - smoothstep(0.0, 0.24, absf(depth - curl))) * spanning
			var shade := 0.12 + density * 0.29
			if y == 0 or y == rows.size() - 1:
				shade = 0.025
			elif y == 1 or y == rows.size() - 2:
				shade = 0.083 if safe else 0.19
			if (x == 0 or x == columns.size() - 1) and not shared_edge:
				shade *= 0.19
			if small_front:
				var glow := 0.21 + 0.41 * sin(PI * along) * sin(PI * depth)
				shade = lerpf(shade, glow, 0.66)
			points.append(_point(area, along, depth, rise))
			colors.append(Color(mist.lerp(hue, density), shade * tint.a))
			if x > 0 and y > 0:
				_append_quad(triangles, points.size() - 1, columns.size())
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), triangles, points, colors)


static func _front(canvas: CanvasItem, area: Rect2, tint: Color, facing: int, rise: float) -> void:
	var color := _jewel(tint)
	var hot := tint.lerp(Color.WHITE, 0.75)
	_brush(canvas, area, [
		Vector3(0.018, 0.66, 0.004), Vector3(0.17, 0.60, 0.13),
		Vector3(0.36, 0.47, 0.29), Vector3(0.55, 0.43, 0.29),
		Vector3(0.75, 0.47, 0.21), Vector3(0.88, 0.54, 0.09),
		Vector3(0.98, 0.62, 0.004),
	], color, facing, rise, 1.0, INK, hot, 0.93)
	_ribbon(canvas, area, [Vector3(0.16, 0.52, 0.004), Vector3(0.32, 0.32, 0.058),
		Vector3(0.51, 0.24, 0.084), Vector3(0.62, 0.252, 0.052), Vector3(0.8, 0.4, 0.004)],
		Color(hot, tint.a * 0.97), facing, rise)


static func _skid_blades(canvas: CanvasItem, area: Rect2, tint: Color, facing: int, rise: float) -> void:
	var color := _jewel(tint)
	var hot := tint.lerp(Color.WHITE, 0.67)
	_brush(canvas, area, [
		Vector3(0.017, 0.61, 0.005), Vector3(0.10, 0.49, 0.084),
		Vector3(0.22, 0.39, 0.20), Vector3(0.39, 0.41, 0.24),
		Vector3(0.49, 0.51, 0.17), Vector3(0.67, 0.59, 0.08),
		Vector3(0.78, 0.56, 0.005),
	], color, facing, rise, 0.95, INK, hot, 0.92)
	_brush(canvas, area, [
		Vector3(0.30, 0.76, 0.004), Vector3(0.42, 0.77, 0.069),
		Vector3(0.57, 0.70, 0.139), Vector3(0.74, 0.60, 0.18),
		Vector3(0.86, 0.52, 0.119), Vector3(0.984, 0.37, 0.004),
	], color, facing, rise, 0.88, INK, hot, 0.91)
	_ribbon(canvas, area, [Vector3(0.06, 0.79, 0.004), Vector3(0.16, 0.79, 0.049),
		Vector3(0.28, 0.71, 0.046), Vector3(0.33, 0.67, 0.005)],
		Color(hot, tint.a * 0.78), facing, rise)


static func _swipe(canvas: CanvasItem, area: Rect2, tint: Color, facing: int, rise: float) -> void:
	_brush(canvas, area, SWEEP, tint, facing, rise, 1.0)
	_brush(canvas, area, SWEEP_TAIL, tint, facing, rise, 0.63)
	_ribbon(canvas, area, [Vector3(0.15, 0.27, 0.004), Vector3(0.26, 0.17, 0.014),
		Vector3(0.37, 0.124, 0.02), Vector3(0.48, 0.17, 0.018), Vector3(0.56, 0.23, 0.004)],
		Color(CREST, tint.a * 0.92), facing, rise)
	_ribbon(canvas, area, [Vector3(0.54, 0.212, 0.004), Vector3(0.67, 0.325, 0.023),
		Vector3(0.76, 0.444, 0.008), Vector3(0.82, 0.465, 0.004)],
		Color(CREST, tint.a * 0.86), facing, rise)
	_ribbon(canvas, area, [Vector3(0.61, 0.19, 0.003), Vector3(0.69, 0.25, 0.017),
		Vector3(0.77, 0.34, 0.014), Vector3(0.84, 0.46, 0.003)],
		Color(tint, tint.a * 0.76), facing, rise)
	_ribbon(canvas, area, [Vector3(0.78, 0.27, 0.003), Vector3(0.83, 0.31, 0.018),
		Vector3(0.88, 0.41, 0.003)], Color(CREST, tint.a * 0.62), facing, rise)
	_ribbon(canvas, area, [Vector3(0.27, 0.64, 0.004), Vector3(0.34, 0.60, 0.021),
		Vector3(0.38, 0.60, 0.003)], Color(tint, tint.a * 0.74), facing, rise)
	_ribbon(canvas, area, [Vector3(0.88, 0.88, 0.004), Vector3(0.93, 0.938, 0.026),
		Vector3(0.955, 0.986, 0.004)], Color(tint, tint.a * 0.69), facing, rise)


static func _rush(canvas: CanvasItem, area: Rect2, tint: Color, facing: int, rise: float) -> void:
	var strength := lerpf(0.85, 0.97, smoothstep(110.0, 260.0, area.size.x))
	_brush(canvas, area, SKID, tint, facing, rise, strength)
	_brush(canvas, area, SKID_LOW, tint, facing, rise, strength)
	_ribbon(canvas, area, [Vector3(0.08, 0.14, 0.003), Vector3(0.18, 0.073, 0.026),
		Vector3(0.28, 0.074, 0.02), Vector3(0.41, 0.14, 0.012), Vector3(0.48, 0.195, 0.003)],
		Color(CREST, tint.a * 0.88), facing, rise)
	_ribbon(canvas, area, [Vector3(0.59, 0.22, 0.003), Vector3(0.75, 0.12, 0.039),
		Vector3(0.86, 0.14, 0.027), Vector3(0.956, 0.23, 0.003)],
		Color(tint, tint.a * 0.75), facing, rise)
	_ribbon(canvas, area, [Vector3(0.655, 0.15, 0.003), Vector3(0.756, 0.105, 0.016),
		Vector3(0.827, 0.12, 0.003)], Color(CREST, tint.a * 0.83), facing, rise)
	_ribbon(canvas, area, [Vector3(0.038, 0.76, 0.004), Vector3(0.16, 0.68, 0.037),
		Vector3(0.26, 0.66, 0.027), Vector3(0.39, 0.72, 0.004)],
		Color(tint, tint.a * 0.69), facing, rise)
	_ribbon(canvas, area, [Vector3(0.57, 0.86, 0.004), Vector3(0.66, 0.916, 0.019),
		Vector3(0.76, 0.921, 0.024), Vector3(0.865, 0.84, 0.005)],
		Color(CREST, tint.a * 0.86), facing, rise)
	_ribbon(canvas, area, [Vector3(0.49, 0.42, 0.004), Vector3(0.57, 0.44, 0.014),
		Vector3(0.65, 0.43, 0.003)], Color(tint, tint.a * 0.71), facing, rise)


static func _point(area: Rect2, x: float, y: float, rise: float) -> Vector2:
	return area.position + Vector2(x * area.size.x, y * area.size.y + x * rise)


static func _brush(canvas: CanvasItem, area: Rect2, path: Array, tint: Color, facing: int,
		rise: float, strength: float, ink: Color = INK, hot: Color = CREST,
		center_opacity: float = 0.63) -> void:
	var cross_section := PackedFloat32Array([-1.0, -0.81, -0.61, -0.37, 0.3, 0.78, 1.0])
	var colors := PackedColorArray([
		Color(tint, 0.27), Color(tint, 0.80), Color(tint.lerp(hot, 0.67), 0.94),
		Color(tint.lerp(hot, 0.13), 0.90), Color(tint.lerp(ink, 0.44), 0.85),
		Color(ink, 0.89), Color(ink, 0.22),
	])
	var points := PackedVector2Array()
	var vertex_colors := PackedColorArray()
	var triangles := PackedInt32Array()
	for i in path.size():
		var p: Vector3 = path[i]
		var x := p.x if facing >= 0 else 1.0 - p.x
		var in_middle := absf(p.y - 0.5) <= p.z + 0.05
		var opacity := tint.a * strength * (center_opacity if in_middle else 1.0)
		for row in cross_section.size():
			points.append(_point(area, x, p.y + p.z * cross_section[row], rise))
			vertex_colors.append(Color(colors[row], colors[row].a * opacity))
			if i > 0 and row > 0:
				_append_quad(triangles, points.size() - 1, cross_section.size())
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), triangles, points, vertex_colors)


static func _append_quad(triangles: PackedInt32Array, last: int, stride: int) -> void:
	var first := last - stride - 1
	triangles.append(first)
	triangles.append(first + 1)
	triangles.append(last)
	triangles.append(first)
	triangles.append(last)
	triangles.append(last - 1)


static func _ribbon(canvas: CanvasItem, area: Rect2, path: Array, color: Color, facing: int,
		rise: float, width: float = 1.0, offset: float = 0.0) -> void:
	var points := PackedVector2Array()
	var count := path.size()
	points.resize(count * 2)
	for i in count:
		var p: Vector3 = path[i]
		var x := p.x if facing >= 0 else 1.0 - p.x
		var center := p.y + p.z * offset
		points[i] = _point(area, x, center - p.z * width, rise)
		points[count * 2 - 1 - i] = _point(area, x, center + p.z * width, rise)
	canvas.draw_colored_polygon(points, color)


static func _impact(canvas: CanvasItem, area: Rect2, tint: Color, facing: int, rise: float) -> void:
	# The outer shock breaks off in arcs and the middle splits into an irregular fissure.
	var center := area.get_center()
	var radii := area.size * Vector2(0.47, 0.43)
	if rise == 0.0:
		_crescent(canvas, center, radii, tint, 0.02, 2.67, 1.0)
		_crescent(canvas, center, radii * 0.92, tint, 3.11, 5.16, 0.78)
		_arc(canvas, center, radii, Color(tint, tint.a * 0.65), 5.53, 6.13, 0.99, 0.071)
	_brush(canvas, area, [
		Vector3(0.15, 0.63, 0.004), Vector3(0.28, 0.58, 0.036),
		Vector3(0.38, 0.64, 0.043), Vector3(0.48, 0.42, 0.078),
		Vector3(0.57, 0.54, 0.085), Vector3(0.68, 0.47, 0.053),
		Vector3(0.78, 0.59, 0.033), Vector3(0.88, 0.56, 0.004),
	], tint, facing, rise, 1.0)
	_brush(canvas, area, [
		Vector3(0.22, 0.19, 0.004), Vector3(0.32, 0.28, 0.029),
		Vector3(0.40, 0.24, 0.039), Vector3(0.49, 0.45, 0.005),
	], tint, facing, rise, 1.0)
	_brush(canvas, area, [
		Vector3(0.57, 0.54, 0.004), Vector3(0.63, 0.68, 0.033),
		Vector3(0.69, 0.72, 0.04), Vector3(0.72, 0.89, 0.004),
	], tint, facing, rise, 0.91)
	_ribbon(canvas, area, [Vector3(0.46, 0.4, 0.005), Vector3(0.5, 0.438, 0.026),
		Vector3(0.57, 0.513, 0.018), Vector3(0.625, 0.479, 0.004)],
		Color(CREST, tint.a * 0.87), facing, rise)
	_ribbon(canvas, area, [Vector3(0.66, 0.44, 0.004), Vector3(0.72, 0.32, 0.025),
		Vector3(0.82, 0.27, 0.004)], Color(tint, tint.a * 0.78), facing, rise)
	_ribbon(canvas, area, [Vector3(0.28, 0.68, 0.004), Vector3(0.31, 0.77, 0.029),
		Vector3(0.4, 0.84, 0.004)], Color(tint, tint.a * 0.74), facing, rise)


static func _spin(canvas: CanvasItem, area: Rect2, tint: Color, live: float) -> void:
	var turn := maxf(live, 0.0) * 1.45
	var radii := area.size * Vector2(0.49, 0.46)
	var center := area.get_center()
	_vortex_arc(canvas, center, radii, tint, 0.04 + turn, 2.99 + turn, 0.41)
	_vortex_arc(canvas, center, radii * 0.92, tint, 3.15 + turn, 6.02 + turn, 0.38)
	_vortex_arc(canvas, center, radii * Vector2(0.67, 0.73), Color(tint, tint.a * 0.79),
		1.84 + turn, 5.05 + turn, 0.48)
	_arc(canvas, center, radii, Color(tint.lerp(Color.WHITE, 0.52), tint.a * 0.73),
		0.75 + turn, 1.71 + turn, 0.99, 0.061)


static func _vortex_arc(canvas: CanvasItem, center: Vector2, radii: Vector2, tint: Color,
		from: float, to: float, depth: float) -> void:
	var ink := INK.lerp(tint, 0.14)
	var color := _jewel(tint)
	var colors := PackedColorArray([
		Color(color, 0.0), Color(color, 0.82), Color(tint.lerp(Color.WHITE, 0.67), 0.94),
		Color(color, 0.94), Color(ink, 0.87), Color(ink, 0.0),
	])
	var stops := PackedFloat32Array([0.0, 0.12, 0.23, 0.37, 0.64, 1.0])
	var points := PackedVector2Array()
	var vertex_colors := PackedColorArray()
	var triangles := PackedInt32Array()
	for i in 19:
		var t := i / 18.0
		var angle := lerpf(from, to, t)
		var taper := pow(sin(PI * t), 0.67)
		var edge := Vector2.from_angle(angle) * radii
		for j in stops.size():
			points.append(center + edge * (0.998 - stops[j] * depth * (0.018 + taper)))
			vertex_colors.append(Color(colors[j], colors[j].a * tint.a * taper))
			if i > 0 and j > 0:
				_append_quad(triangles, points.size() - 1, stops.size())
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), triangles, points, vertex_colors)


static func _spray(canvas: CanvasItem, area: Rect2, tint: Color, facing: int, rise: float) -> void:
	var color := _jewel(tint)
	var hot := tint.lerp(Color.WHITE, 0.68)
	var ink := INK.lerp(color, 0.12)
	var rim := tint.lerp(Color.WHITE, 0.16)
	_brush(canvas, area, [
		Vector3(0.035, 0.39, 0.004), Vector3(0.16, 0.29, 0.061),
		Vector3(0.29, 0.28, 0.098), Vector3(0.45, 0.34, 0.07),
		Vector3(0.61, 0.28, 0.039), Vector3(0.73, 0.19, 0.004),
	], color, facing, rise, 0.90, ink, rim)
	_brush(canvas, area, [
		Vector3(0.19, 0.78, 0.004), Vector3(0.33, 0.71, 0.054),
		Vector3(0.47, 0.67, 0.099), Vector3(0.61, 0.73, 0.105),
		Vector3(0.75, 0.81, 0.059), Vector3(0.93, 0.86, 0.004),
	], color, facing, rise, 0.96, ink, rim)
	_ribbon(canvas, area, [Vector3(0.7, 0.34, 0.004), Vector3(0.81, 0.265, 0.019),
		Vector3(0.94, 0.277, 0.004)], Color(hot, tint.a * 0.80), facing, rise)
	_ribbon(canvas, area, [Vector3(0.22, 0.211, 0.003), Vector3(0.29, 0.223, 0.015),
		Vector3(0.38, 0.267, 0.011), Vector3(0.44, 0.273, 0.003)],
		Color(hot, tint.a * 0.91), facing, rise)
	_ribbon(canvas, area, [Vector3(0.41, 0.62, 0.003), Vector3(0.48, 0.605, 0.019),
		Vector3(0.53, 0.626, 0.019), Vector3(0.58, 0.654, 0.003)],
		Color(hot, tint.a * 0.94), facing, rise)
	_ribbon(canvas, area, [Vector3(0.62, 0.676, 0.004), Vector3(0.67, 0.72, 0.011),
		Vector3(0.72, 0.766, 0.003)], Color(hot, tint.a * 0.69), facing, rise)
	# Droplets keep their size in wide arenas instead of spanning the whole warning.
	var scale := minf(1.0, 300.0 / area.size.x)
	for bead: Vector3 in [
		Vector3(0.105, 0.52, 0.042), Vector3(0.32, 0.135, 0.032),
		Vector3(0.54, 0.48, 0.051), Vector3(0.715, 0.585, 0.05),
		Vector3(0.86, 0.46, 0.043), Vector3(0.916, 0.487, 0.021),
	]:
		var x := bead.x if facing >= 0 else 1.0 - bead.x
		var span := Vector2(bead.z * scale, 1.17 * bead.z)
		_droplet(canvas, area, Vector2(x, bead.y), span, color, rise, facing)


static func _droplet(canvas: CanvasItem, area: Rect2, center: Vector2, span: Vector2, tint: Color,
		rise: float, facing: int) -> void:
	var reflected := center - Vector2(0.19 * span.x * facing, span.y * 0.24)
	var points := PackedVector2Array([_point(area, reflected.x, reflected.y, rise)])
	var colors := PackedColorArray([Color(tint.lerp(Color.WHITE, 0.72), tint.a * 0.90)])
	var order := PackedInt32Array()
	for i in range(9):
		var turn := TAU * (i % 8) / 8.0
		var edge := Vector2.from_angle(turn)
		var p := center + (edge + Vector2(0.13 * edge.y * facing, 0)) * span
		points.append(_point(area, p.x, p.y, rise))
		colors.append(Color(tint.lerp(INK, 0.36 + 0.29 * edge.y), 0.72 * tint.a))
		if i < 8:
			order.append(0)
			order.append(i + 1)
			order.append(i + 2)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), order, points, colors)


static func _refuge(canvas: CanvasItem, area: Rect2, tint: Color, rise: float) -> void:
	var cool_ink := Color("3e9d81")
	var jade := Color("64eaba").lerp(tint, 0.22)
	var glow := tint.lerp(Color.WHITE, 0.58)
	for i in 2:
		var path: Array[Vector3] = []
		for sample in 21:
			var t := sample / 20.0
			var light := pow(sin(PI * t), 0.85)
			var x := lerpf(0.044 + i * 0.094, 0.984 - i * 0.18, t)
			var y := 0.35 + 0.31 * i + sin(TAU * t * (0.81 + i * 0.37) + i * 1.36) * 0.113
			var half_width := 0.005 + (0.123 - i * 0.017) * light
			path.append(Vector3(x, y, half_width))
		_brush(canvas, area, path, Color(jade, tint.a), 1, rise, 0.93, cool_ink, glow, 0.89)
	_ribbon(canvas, area, [Vector3(0.65, 0.69, 0.004), Vector3(0.73, 0.67, 0.027),
		Vector3(0.84, 0.59, 0.033), Vector3(0.94, 0.58, 0.003)], Color(glow, tint.a * 0.69), 1, rise)


static func _jewel(tint: Color) -> Color:
	return Color.from_hsv(tint.h, maxf(tint.s, 0.68), maxf(tint.v, 0.92), tint.a)


static func diagonal(canvas: CanvasItem, hull: PackedVector2Array, tint: Color) -> void:
	if hull.size() < 3:
		return
	var center := Vector2.ZERO
	var left := hull[0].x
	var right := left
	for point in hull:
		center += point
		left = minf(point.x, left)
		right = maxf(point.x, right)
	center /= hull.size()
	var shadow := Color(INK.lerp(tint, 0.22), tint.a * 0.40)
	var lip := Color(INK.lerp(tint, 0.43), tint.a * 0.24)
	for i in hull.size():
		var next := hull[(i + 1) % hull.size()]
		if next != hull[i]:
			canvas.draw_polygon(PackedVector2Array([center, hull[i], next]),
				PackedColorArray([shadow, lip, lip]))
	if right - left < 5.0:
		return
	_diagonal_ribbon(canvas, hull, left, right, SKID, Color(INK, tint.a * 0.64))
	_diagonal_ribbon(canvas, hull, left, right, SKID, Color(tint, tint.a * 0.72), 0.41, -0.49)
	_diagonal_ribbon(canvas, hull, left, right, SKID_LOW, Color(INK, tint.a * 0.61))
	_diagonal_ribbon(canvas, hull, left, right, SKID_LOW, Color(tint, tint.a * 0.77), 0.47, -0.48)


static func _diagonal_ribbon(canvas: CanvasItem, hull: PackedVector2Array, left: float, right: float,
		path: Array, color: Color, width: float = 1.0, offset: float = 0.0) -> void:
	var count := path.size()
	var points := PackedVector2Array()
	points.resize(count * 2)
	# Interpolating between the two hull edges keeps each stroke inside the clipped zone.
	for i in count:
		var p: Vector3 = path[i]
		var x := lerpf(left, right, p.x)
		var top := INF
		var bottom := -INF
		for edge in hull.size():
			var a := hull[edge]
			var b := hull[(edge + 1) % hull.size()]
			if a.x != b.x and x >= minf(a.x, b.x) and x <= maxf(a.x, b.x):
				var y := lerpf(a.y, b.y, inverse_lerp(a.x, b.x, x))
				top = minf(top, y)
				bottom = maxf(bottom, y)
		if top >= bottom:
			return
		var center := p.y + p.z * offset
		points[i] = Vector2(x, lerpf(top, bottom, center - p.z * width))
		points[count * 2 - 1 - i] = Vector2(x, lerpf(top, bottom, center + p.z * width))
	canvas.draw_colored_polygon(points, color)


static func disc(canvas: CanvasItem, center: Vector2, radii: Vector2, tint: Color,
		live: float = -1.0) -> void:
	if radii.x <= 0.0 or radii.y <= 0.0 or tint.a <= 0.0:
		return
	var shadow := Color(INK, 0.40 * tint.a)
	var lip := Color(INK.lerp(tint, 0.43), 0.24 * tint.a)
	var points := PackedVector2Array([center])
	var colors := PackedColorArray([shadow])
	var order := PackedInt32Array()
	const SEGMENTS := 48
	for i in range(SEGMENTS + 1):
		var angle := TAU * i / float(SEGMENTS)
		points.append(center + Vector2.from_angle(angle) * radii)
		colors.append(lip)
		if i < SEGMENTS:
			order.append(0)
			order.append(i + 1)
			order.append(i + 2)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), order, points, colors)
	ripple(canvas, center, radii, tint, live)


static func ripple(canvas: CanvasItem, center: Vector2, radii: Vector2, tint: Color, phase: float) -> void:
	if radii.x < 1.0 or radii.y < 1.0 or tint.a <= 0.0:
		return
	var turn := maxf(phase, 0.0) * 0.46
	_crescent(canvas, center, radii, tint, 0.13 + turn, 2.74 + turn, 1.0)
	_crescent(canvas, center, radii * 0.97, tint, 2.99 + turn, 5.92 + turn, 0.88)
	_arc(canvas, center, radii, Color(tint, tint.a * 0.66), 0.62 + turn, 1.64 + turn, 0.75, 0.039)
	_arc(canvas, center, radii, Color(tint, tint.a * 0.46), 3.5 + turn, 4.79 + turn, 0.82, 0.041)


static func _crescent(canvas: CanvasItem, center: Vector2, radii: Vector2, tint: Color,
		from: float, to: float, strength: float) -> void:
	var opacity := strength * tint.a
	_arc(canvas, center, radii, Color(INK, opacity * 0.74), from, to, 0.993, 0.18)
	_arc(canvas, center, radii, Color(tint, opacity * 0.82), from, to, 0.988, 0.069)
	var gleam := Color(tint.lerp(CREST, 0.67), opacity * 0.83)
	_arc(canvas, center, radii, gleam, lerpf(from, to, 0.23), lerpf(from, to, 0.68), 0.979, 0.027)


static func _arc(canvas: CanvasItem, center: Vector2, radii: Vector2, tint: Color,
		from: float, to: float, outer: float, depth: float) -> void:
	const SAMPLES := 17
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var triangles := PackedInt32Array()
	points.resize(SAMPLES * 2)
	colors.resize(SAMPLES * 2)
	colors.fill(tint)
	for i in SAMPLES:
		var t := i / float(SAMPLES - 1)
		var edge := Vector2.from_angle(lerpf(from, to, t)) * radii
		var thickness := depth * (0.015 + sin(PI * t) * (0.86 + 0.13 * sin(19.0 * t)))
		var last := i * 2 + 1
		points[last - 1] = center + edge * outer
		points[last] = center + edge * (outer - thickness)
		if i > 0:
			_append_quad(triangles, last, 2)
	# Near-zero tapers can round to coincident points. An indexed strip still draws its visible sections.
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), triangles, points, colors)
