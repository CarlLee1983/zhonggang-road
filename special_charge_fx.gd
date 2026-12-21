extends RefCounted

const Ink = preload("res://strike_ink.gd")
const HOLD_NOTICE := 0.10


# The release opens outward from the shoulders, behind the unchanged action cel.
static func power(canvas: CanvasItem, feet: Vector2, age: float, color: Color) -> void:
	if age >= 0.38:
		return
	for i in 10:
		var side := -1 if i % 2 else 1
		var t := clampf(age / (0.24 + (i % 5) * 0.035), 0.0, 1.0)
		var travel := 1.0 - (1.0 - t) * (1.0 - t)
		var start := feet + Vector2(side * 24, -55 - i * 7)
		var delta := Vector2(side * (40 + i * 17 % 54), -26 - i * 31 % 72)
		var tip := (start + delta * (0.58 + 0.55 * travel)).round()
		var tail := start.lerp(tip, travel)
		var fade := 1.0 - smoothstep(0.1, 1.0, t)
		Ink.sweep(canvas, tail, Vector2(tip.x, tail.y), tip, 8 + i % 4, color, Ink.PAPER, fade)
		canvas.draw_rect(Rect2(tip, Vector2(4, 6)), Color(color, fade))


# Stagger the two flanks. Each current climbs from ankle to shoulder,
# leaving a broken, darker wake behind the white leading edge.
static func aura(canvas: CanvasItem, feet: Vector2, clock: float, color: Color, age: float) -> void:
	# The sustained current rises as the initial shoulder flare opens.
	var opacity := smoothstep(0.04, 0.18, age)
	if opacity <= 0.0:
		return
	for i in 8:
		var side := -1 if i % 2 else 1
		var phase := clock * 1.65 + i * 0.375
		var t := fposmod(phase, 1.0)
		var seed_angle := floorf(phase) * 3.7 + i * 2.3
		var lift := 132 * t
		var edge := 51 + 9 * sin(t * PI) + 6 * sin(seed_angle)
		var fade := opacity * smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.68, 1.0, t))
		var height := 30 + i * 13 % 19
		for y in range(0, height, 3):
			var u := float(y) / height
			var rise := 12 + lift + y - height * 0.55
			if rise < 15 or rise > 161:
				continue
			var curl := 8 * sin(u * PI) - 13 * u + 5 * sin(7 * u + seed_angle)
			var radius := ceilf(4 * sin(PI * u) * fade)
			var x := snappedf(edge + curl + (7 if u > 0.62 else 0), 2)
			var p := feet + Vector2(side * x, -snappedf(rise, 3))
			canvas.draw_rect(Rect2(p - Vector2(radius + 2, 0), Vector2(2 * radius + 4, 3)), Color("004468", fade * 0.82))
			canvas.draw_rect(Rect2(p - Vector2(radius, 0), Vector2(2 * radius, 3)), Color(color, fade))
			if u > 0.32 and radius > 2:
				canvas.draw_rect(Rect2(p - Vector2(2, 0), Vector2(4, 3)), Color(Color.WHITE, fade))
		var spark := feet + Vector2(side * (edge + 18), -20 - lift)
		canvas.draw_rect(Rect2(spark.round(), Vector2(4, 5 + i % 6)), Color(color, fade))


static func power_seconds(remaining: float) -> int:
	return maxi(1, ceili(remaining - 1e-9))


static func countdown(canvas: CanvasItem, feet: Vector2, remaining: float, color: Color) -> void:
	var seconds := power_seconds(remaining)
	var start := feet - Vector2(36, 178)
	canvas.draw_rect(Rect2(start, Vector2(72, 12)), Ink.INK)
	for i in 6:
		var fill := color if i < seconds else Color("345067")
		if seconds == 1 and i == 0:
			fill = Color.WHITE
		canvas.draw_rect(Rect2(start + Vector2(2 + 12 * i, 3), Vector2(8, 6)), fill)
	if seconds == 1:
		canvas.draw_rect(Rect2(start, Vector2(72, 12)), Color.WHITE, false, 2)


# Leave a quick tap to the opening sparks. Longer holds wrap the hero in
# one, two or three staggered tongues of energy on either side.
static func _charge_flames(canvas: CanvasItem, feet: Vector2, tier: int, held: float, color: Color) -> void:
	var strength := smoothstep(HOLD_NOTICE, 0.18, held)
	if strength <= 0:
		return
	var edge: Color = [Color("007da6"), Color("ec6613"), Color("b51639")][tier - 1]
	var fire := Color("ff4116") if tier == 3 else color
	var core := Color("ffad30") if tier == 3 else Ink.PAPER
	for side in [-1, 1]:
		for i in range(tier - 1, -1, -1):
			var phase: float = held * (10 + tier * 2 + i) + 1.6 * side + 3.4 * i
			var height := 126 + 35 * (tier - 1) - 33 * i + 10 * sin(phase * 0.7)
			for y in range(0, int(height), 3):
				var t := y / height
				var wave := phase - t * 8.5
				var bend := 17 * sin(t * 2.65) + (3 + 6 * t) * sin(wave) + 4 * sin(2.2 * wave)
				var x := 41 + i * (10 + t * 9) + bend
				var radius := ceilf((4 + 11 * sin(PI * pow(t, 0.73)) + 2 * sin(wave * 2.4)) * (1 - t * t))
				var p := feet + Vector2(side * snappedf(x, 2), -12 - y)
				canvas.draw_rect(Rect2(p - Vector2(radius + 3, 0), Vector2(radius * 2 + 6, 3)), Color(edge, strength * 0.89))
				canvas.draw_rect(Rect2(p - Vector2(radius, 0), Vector2(radius * 2, 3)), Color(fire, strength))
				if radius > 5:
					var width := ceilf(radius * (0.57 + 0.22 * sin(wave)))
					canvas.draw_rect(Rect2(p - Vector2(width / 2 + side * 2, 0), Vector2(width, 3)), Color(core, strength))


static func badge(canvas: CanvasItem, font: Font, center: Vector2, tier: int, color: Color,
		windups: Array[Vector2]) -> void:
	# Keep the 76 px badge on screen. Search outwards on both sides of the
	# actual ! glyphs so ducking, jumping and shorter enemies need no special cases.
	var visible := canvas.get_global_transform().affine_inverse() * Rect2(0, 0, 1280, 720)
	var min_x := visible.position.x + 41
	var max_x := visible.end.x - 41
	center.x = clampf(center.x, min_x, max_x)
	var left := center.x
	var right := center.x
	windups.sort()
	for i in windups.size():
		var a := windups[i]
		var b := windups[-1 - i]
		if absf(a.y - center.y) < 36 and absf(a.x - right) < 54:
			right = a.x + 54
		if absf(b.y - center.y) < 36 and absf(b.x - left) < 54:
			left = b.x - 54
	if left >= min_x and (right > max_x or center.x - left <= right - center.x):
		center.x = left
	elif right <= max_x:
		center.x = right
	var p := center.round() - Vector2(38, 14)
	canvas.draw_rect(Rect2(p + Vector2(0, 3), Vector2(76, 22)), Ink.INK)
	canvas.draw_rect(Rect2(p + Vector2(3, 0), Vector2(70, 28)), Ink.INK)
	canvas.draw_rect(Rect2(p + Vector2(3, 3), Vector2(24, 22)), color)
	canvas.draw_string(font, p + Vector2(3, 22), str(tier), HORIZONTAL_ALIGNMENT_CENTER, 24, 23, Ink.INK)
	canvas.draw_string(font, p + Vector2(28, 21), "段", HORIZONTAL_ALIGNMENT_CENTER, 20, 20, Color.WHITE)
	for i in 3:
		var height := 10 + i * 5
		var bar := p + Vector2(48 + i * 8, 24 - height)
		canvas.draw_rect(Rect2(bar, Vector2(6, height)), color if i < tier else Color("4d5267"))


# The hold clock also freezes the embers and lightning when combat pauses.
static func behind(canvas: CanvasItem, feet: Vector2, tier: int, held: float, color: Color) -> void:
	if tier == 1:
		for i in 6:
			var side := -1 if i % 2 else 1
			var age := fposmod(held * 2.4 + i * 0.39, 1.0)
			var end := feet + Vector2(side * (82 - 62 * age), -78 + (i * 47 % 143 - 68) * (1.0 - age))
			var tail := end + Vector2(side * (34 + i * 5), -39 if i % 3 == 0 else 34)
			Ink.sweep(canvas, tail, Vector2(end.x, tail.y), end, 7 + i % 3, color, Ink.PAPER, sin(age * PI))
	_charge_flames(canvas, feet, tier, held, color)
	if tier == 3:
		_lightning(canvas, feet, held)


static func _lightning(canvas: CanvasItem, feet: Vector2, held: float) -> void:
	for side in [-1, 1]:
		var pulse: float = held * 4.3 + side * 0.25
		var age := fposmod(pulse, 1.0)
		if age > 0.65:
			continue
		var points := PackedVector2Array()
		for j in 9:
			var x := 58 + 17 * sin(floorf(pulse) * 6.8 + j * 2.6) + (j % 2) * 14
			points.append(feet + Vector2(side * x, -16 - j * 19 + (j % 2) * 10))
		canvas.draw_polyline(points, Color("ff481c", 0.99 - age), 7)
		canvas.draw_polyline(points, Color(Ink.PAPER, 1 - smoothstep(0.18, 0.65, age)), 3)


static func front(canvas: CanvasItem, feet: Vector2, tier: int, held: float, color: Color) -> void:
	if tier <= 0:
		return
	if tier >= 2:
		for i in 8:
			var side := -1 if i % 2 else 1
			var age := fposmod(held * 2.8 + i * 0.37, 1.0)
			var tip := feet + Vector2(side * (35 + age * (74 + i * 4)), 10 - i * 2 - age * age * (i % 3) * 12)
			var tail := tip - Vector2(side * (22 + i * 4), 1)
			Ink.sweep(canvas, tail, tail.lerp(tip, 0.5) + Vector2(0, 6), tip, 6 + i % 4, color, Ink.PAPER, sin(age * PI))
	for i in 10 + tier * 6:
		var age := fposmod(held * (1.6 + i % 5 * 0.19) + i * 0.618, 1.0)
		var side := -1 if i % 2 else 1
		var x := 34 + i * 23 % 51
		var y := -8 - age * (92 + i * 31 % 133)
		if tier == 1:
			x = int(16 + x * (1.0 - age) * 1.35)
			y = lerpf(-i * 57 % 181, -78, age)
		else:
			x += int(age * 28 + 7 * sin(age * 8 + i))
		var point := (feet + Vector2(side * x, y)).round()
		var fade := sin(age * PI)
		var size := Vector2(2 + i % 3, 3 + i * 7 % 6)
		canvas.draw_rect(Rect2(point, size).grow(2), Color(color, fade * 0.82))
		canvas.draw_rect(Rect2(point, size), Color(Ink.PAPER, fade * fade))
