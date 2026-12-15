extends RefCounted

enum Hit { HURT, JAB, CROSS, HOOK, KICK, CHARGED, AIR_JAB, AIR_CROSS, AIR_HOOK }

const INK := Color("211329")
const PAPER := Color("fff9e8")
const CROSS_HIT := preload("res://assets/fx/hero-cross-hit.png")
const CHARGE_HIT := preload("res://assets/fx/hero-charge-hit.png")
const CHARGE_GATHER := preload("res://assets/fx/hero-charge-gather.png")
const AIR_JAB_HIT := preload("res://assets/fx/hero-air-jab-hit.png")
const KICK_HIT := preload("res://assets/fx/hero-kick-hit.png")
const HOOK_HIT := preload("res://assets/fx/hero-hook-hit.png")
const EDGE := [0.0, 0.10, -0.04, 0.10, -0.11, 0.05, -0.04, 0.13, -0.16, 0.06, -0.08, 0.06, 0.0]
const RAYS := [1.36, 0.66, 0.88, 0.55, 0.75, 1.06, 0.62, 1.13, 0.71]
const RAY_GAPS := [0.34, 0.19, 0.31, 0.26, 0.22, 0.30, 0.19, 0.35, 0.24]


static func sweep(canvas: CanvasItem, start: Vector2, control: Vector2, end: Vector2, width: float, color: Color, light: Color, power: float) -> void:
	var opacity := clampf(power, 0.0, 1.0)
	var chord := end - start
	var length := chord.length()
	if opacity == 0.0 or width <= 0.0 or length < 1.0:
		return
	var axis := chord / length
	var normal := Vector2(-axis.y, axis.x)
	var bend := (control - start).dot(normal)
	var travel := (control - start).dot(axis)
	# A chord-aligned cross section keeps both edges monotonic even on a very tight turn.
	control = start + axis * clampf(travel, 0.0, length) + normal * bend
	if bend < -0.001 or (absf(bend) <= 0.001 and axis.x < 0.0):
		normal = -normal

	var hot := light.lerp(PAPER, 0.78)
	var saturated := Color.from_hsv(color.h, minf(1.0, color.s * 1.24 + 0.09), maxf(color.v, 0.76))
	var outline := minf(width * 0.19, 3.2)
	var points := PackedVector2Array()
	var thickness := PackedFloat32Array()
	for i in EDGE.size():
		var t := float(i) / float(EDGE.size() - 1)
		var center := start.lerp(control, t).lerp(control.lerp(end, t), t)
		points.append(center)
		var head := smoothstep(0.0, 0.80, t) * (1.0 - smoothstep(0.85, 1.0, t))
		thickness.append(width * 1.16 * head)

	if width >= 24.0:
		_ribbon(canvas, points, thickness, normal, outline + 8.0, Color(saturated, opacity * 0.10), Color(light, opacity * 0.33))
	_ribbon(canvas, points, thickness, normal, outline, Color(INK.lerp(color, 0.13), opacity * 0.94), Color(INK, opacity * 0.96))
	_ribbon(canvas, points, thickness, normal, 0.0, Color(saturated.darkened(0.12), opacity * 0.92), Color(saturated.lerp(light, 0.16), opacity))
	_glaze(canvas, points, thickness, normal, Color(light, opacity * 0.74), Color(hot, opacity))
	for i: int in [2, 4, 7, 9]:
		var side := 1.0 if i % 2 == 0 else -1.0
		var tip := mini(i + 3, points.size() - 1)
		var near := points[i] + normal * side * (thickness[i] * 0.73 + outline)
		var skip := points[i + 1] + normal * side * (thickness[i + 1] * 0.82 + outline * 1.8)
		var far := points[tip] + normal * side * (thickness[tip] * 0.68 + outline * 0.55)
		canvas.draw_polyline(PackedVector2Array([near, skip, far]), Color(light.lerp(saturated, 0.26), opacity * 0.72), clampf(width * 0.073, 1.0, 2.3), true)


static func _ribbon(canvas: CanvasItem, points: PackedVector2Array, thickness: PackedFloat32Array, normal: Vector2, contour: float, heel: Color, head: Color) -> void:
	var shape := PackedVector2Array([points[0]])
	var colors := PackedColorArray([Color(heel, heel.a * 0.14)])
	var last := points.size() - 1
	for i in range(1, last):
		var width: float = thickness[i] * (0.47 + EDGE[i]) + contour
		shape.append(points[i] + normal * width)
		colors.append(heel.lerp(head, float(i) / last))
	shape.append(points[last])
	colors.append(head)
	for i in range(last - 1, 0, -1):
		var width: float = thickness[i] * (0.30 - EDGE[i] * 0.44) + contour
		shape.append(points[i] - normal * width)
		colors.append(heel.lerp(head, float(i) / last * 0.77))
	canvas.draw_polygon(shape, colors)


static func _glaze(canvas: CanvasItem, points: PackedVector2Array, thickness: PackedFloat32Array, normal: Vector2, pale: Color, hot: Color) -> void:
	var shape := PackedVector2Array([points[2]])
	var colors := PackedColorArray([Color(pale, 0.0)])
	var last := points.size() - 1
	for i in range(3, last):
		shape.append(points[i] + normal * thickness[i] * (0.36 + EDGE[i] * 0.36))
		colors.append(pale.lerp(hot, smoothstep(3.0, 10.0, float(i))))
	shape.append(points[last])
	colors.append(hot)
	for i in range(last - 1, 2, -1):
		shape.append(points[i] + normal * thickness[i] * (0.035 + EDGE[i] * 0.32))
		colors.append(pale.lerp(hot, smoothstep(6.0, 11.0, float(i))))
	canvas.draw_polygon(shape, colors)


static func burst(canvas: CanvasItem, point: Vector2, facing: int, radius: float, color: Color, light: Color, power: float) -> void:
	var opacity := clampf(power, 0.0, 1.0)
	if opacity == 0.0 or radius < 1.0:
		return
	var mirror := Vector2(-1.0 if facing < 0 else 1.0, 1.0)
	var hot := light.lerp(PAPER, 0.84)
	var shape := PackedVector2Array()
	var flash := PackedVector2Array()
	var step := TAU / RAYS.size()
	for i in RAYS.size():
		var direction := Vector2(cos(i * step - 0.15), sin(i * step - 0.15)) * mirror
		var notch := Vector2(cos((i + 0.38) * step - 0.15), sin((i + 0.38) * step - 0.15)) * mirror
		shape.append(point + direction * radius * RAYS[i])
		shape.append(point + notch * radius * RAY_GAPS[i])
		flash.append(point + direction * radius * RAYS[i] * (0.72 if i < 3 else 0.53))
		flash.append(point + notch * radius * RAY_GAPS[i] * 0.70)
	canvas.draw_colored_polygon(shape, Color(INK, opacity * 0.94))
	for i in shape.size():
		shape[i] = point + (shape[i] - point) * 0.84
	canvas.draw_colored_polygon(shape, Color(color, opacity))
	canvas.draw_colored_polygon(flash, Color(hot, opacity * 0.98))

	for i in 8:
		var angle := (float(i) - 3.5) * 0.44 + float(i % 3 - 1) * 0.13
		var direction := Vector2(cos(angle), sin(angle))
		var reach := 0.90 + float(i * 7 % 6) * 0.12
		var tail := point + direction * mirror * radius * reach
		var tip := tail + direction * mirror * radius * (0.28 + float(i % 3) * 0.17)
		var side := Vector2(-direction.y, direction.x) * mirror * maxf(0.8, radius * 0.047)
		canvas.draw_polygon(PackedVector2Array([tail, tail.lerp(tip, 0.36) + side, tip, tail.lerp(tip, 0.25) - side * 0.68]),
			PackedColorArray([Color(color, 0.0), Color(color, opacity), Color(hot, opacity), Color(light, opacity * 0.82)]))


# Confirmed damage sits above both actors. The core collapses as fragments fly out.
static func contact(canvas: CanvasItem, point: Vector2, facing: int, age: float, color: Color) -> void:
	var fade := 1.0 - smoothstep(0.24, 1.0, age)
	var travel := 1.0 - pow(1.0 - age, 2.0)
	var radius := 56.0 + sin(PI * travel) * 16.0 - travel * 20.0
	burst(canvas, point, facing, radius, color, PAPER, fade)
	for i in 6:
		var angle := (i - 2.5) * 0.47
		var ray := Vector2(facing * cos(angle), sin(angle))
		var near := point + ray * (18.0 + travel * 92.0)
		var far := near + ray * (1.0 - age) * (67.0 if i % 2 else 41.0)
		var edge := near + ray.orthogonal() * (5.0 - 3.0 * age)
		canvas.draw_polygon(PackedVector2Array([near, edge, far]),
			PackedColorArray([Color(PAPER, fade), Color(color, fade), Color(color, 0.0)]))


static func ground_hook(canvas: CanvasItem, point: Vector2, facing: int, seconds: float) -> void:
	# One rising trail cell before contact, then eight frames of fragments.
	var frame := floori(seconds * 60.0 + 0.0001) - 5
	if frame < 0 or frame >= 9:
		return
	var crop := Rect2((frame % 3) * 160, floori(frame / 3.0) * 128, 160, 128)
	canvas.draw_set_transform(point.round(), 0.0, Vector2(facing, 1))
	canvas.draw_texture_rect_region(HOOK_HIT, Rect2(-184, -108, 320, 256), crop)
	canvas.draw_set_transform(Vector2.ZERO)


static func ground_cross(canvas: CanvasItem, point: Vector2, facing: int, age: float) -> void:
	# The preview uses double-size pixels. The follow-through is baked into the later cells.
	var frame := clampi(floori(age * 8.0), 0, 7)
	var crop := Rect2((frame % 4) * 96, floori(frame / 4.0) * 96, 96, 96)
	canvas.draw_set_transform(point.round(), 0.0, Vector2(facing, 1))
	canvas.draw_texture_rect_region(CROSS_HIT, Rect2(-96, -92, 192, 192), crop)
	canvas.draw_set_transform(Vector2.ZERO)


static func charge_gather(canvas: CanvasItem, hand: Vector2, facing: int, frame: int) -> void:
	var crop := Rect2((frame % 8) * 160, floori(frame / 8.0) * 128, 160, 128)
	canvas.draw_set_transform(hand.round(), 0.0, Vector2(facing, 1))
	canvas.draw_texture_rect_region(CHARGE_GATHER, Rect2(-80, -64, 160, 128), crop)
	canvas.draw_set_transform(Vector2.ZERO)


static func charge_hit(canvas: CanvasItem, point: Vector2, facing: int, seconds: float) -> void:
	var frame := floori(seconds * 60.0 + 0.0001)
	if frame < 0 or frame >= 8:
		return
	var crop := Rect2((frame % 4) * 144, floori(frame / 4.0) * 144, 144, 144)
	canvas.draw_set_transform(point.round(), 0.0, Vector2(facing, 1))
	canvas.draw_texture_rect_region(CHARGE_HIT, Rect2(-144, -144, 288, 288), crop)
	canvas.draw_set_transform(Vector2.ZERO)


static func kick_hit(canvas: CanvasItem, point: Vector2, facing: int, age: float, airborne: bool) -> void:
	_shards(canvas, point, facing, age, KICK_HIT, 8 if airborne else 0)


static func _shards(canvas: CanvasItem, point: Vector2, facing: int, age: float, sheet: Texture2D, first: int) -> void:
	# Two rows per trajectory, with the contact pixel centered in each cell.
	var frame := clampi(floori(age * 8.0 + 0.0001), 0, 7) + first
	var crop := Rect2((frame % 4) * 128, floori(frame / 4.0) * 128, 128, 128)
	canvas.draw_set_transform(point.round(), 0.0, Vector2(facing, 1))
	canvas.draw_texture_rect_region(sheet, Rect2(-128, -128, 256, 256), crop)
	canvas.draw_set_transform(Vector2.ZERO)


static func hero_hit(canvas: CanvasItem, point: Vector2, facing: int, hit: Hit, age: float) -> void:
	var fade := 1.0 - smoothstep(0.18, 1.0, age)
	var travel := 1.0 - (1.0 - age) * (1.0 - age)
	var gold := Color("ffbe31")
	var orange := Color("ff6825")
	match hit:
		Hit.AIR_CROSS:
			ground_cross(canvas, point, facing, age)
		Hit.AIR_JAB:
			_shards(canvas, point, facing, age, AIR_JAB_HIT, 0)
		Hit.JAB:
			burst(canvas, point, facing, 23.0 - 10.0 * travel, Color.WHITE, PAPER, fade)
		Hit.CROSS:
			burst(canvas, point, facing, 34.0 - 14.0 * travel, gold, PAPER, fade)
			for i in 3:
				var axis := Vector2.RIGHT.rotated(i * TAU / 3.0 + facing * travel)
				var side := axis.orthogonal() * facing
				var tip := point + axis * (37.0 + 32.0 * travel)
				sweep(canvas, point + axis * 12.0, tip - side * 32.0, tip, 7.0, gold, PAPER, fade)
		Hit.HOOK:
			var rise := point + Vector2(facing * 10.0, -37.0) * travel
			sweep(canvas, point + Vector2(-44 * facing, 58), point + Vector2(42 * facing, 0),
				rise + Vector2(8 * facing, -56), 20.0, orange, gold, fade)
			burst(canvas, rise, facing, 52.0 - 23.0 * travel, orange, PAPER, fade)
		Hit.CHARGED:
			contact(canvas, point, facing, age, orange)
			for side in [-1, 1]:
				var start := point + Vector2(-165 * facing, side * 34)
				sweep(canvas, start, point + Vector2(-60 * facing, side * 14),
					point + Vector2(12 * facing, 0), 14.0, orange, gold, fade)


static func charge(canvas: CanvasItem, point: Vector2, progress: float, color: Color, light: Color) -> void:
	var weight := clampf(progress, 0.0, 1.0)
	var opacity := smoothstep(0.12, 0.91, weight)
	if opacity <= 0.0:
		return
	var hot := light.lerp(PAPER, smoothstep(0.45, 1.0, weight) * 0.86)
	var pull := lerpf(32.0, 7.0, weight * weight)
	for i in 6:
		var angle := i * TAU / 6.0 + 0.30
		var direction := Vector2(cos(angle), sin(angle))
		var distance := pull * (0.83 + float(i * 3 % 5) * 0.12)
		var tip := point + direction * distance
		var tail := tip + direction * (6.0 + float(i % 3) * 4.0 + weight * 3.0)
		var side := Vector2(-direction.y, direction.x) * (0.8 + weight * 1.4)
		var middle := tip.lerp(tail, 0.30)
		canvas.draw_polygon(PackedVector2Array([tip, middle + side, tail, middle - side]),
			PackedColorArray([Color(hot, opacity), Color(light, opacity * 0.86), Color(color, 0.0), Color(color, opacity * 0.94)]))

	var core := 2.0 + weight * weight * 8.0
	var glint := PackedVector2Array([point + Vector2(0, -core * 1.50), point + Vector2(core * 0.22, -core * 0.28),
		point + Vector2(core * 0.86, 0), point + Vector2(core * 0.20, core * 0.23),
		point + Vector2(0, core * 0.91), point + Vector2(-core * 0.32, core * 0.18),
		point + Vector2(-core * 1.12, 0), point + Vector2(-core * 0.25, -core * 0.25)])
	canvas.draw_colored_polygon(glint, Color(hot, opacity))
