extends RefCounted

const Ink = preload("res://strike_ink.gd")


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


# The hold clock also freezes the embers and lightning when combat pauses.
static func behind(canvas: CanvasItem, feet: Vector2, tier: int, held: float, color: Color) -> void:
	if tier == 1:
		for i in 6:
			var side := -1 if i % 2 else 1
			var age := fposmod(held * 2.4 + i * 0.39, 1.0)
			var end := feet + Vector2(side * (82 - 62 * age), -78 + (i * 47 % 143 - 68) * (1.0 - age))
			var tail := end + Vector2(side * (34 + i * 5), -39 if i % 3 == 0 else 34)
			Ink.sweep(canvas, tail, Vector2(end.x, tail.y), end, 7 + i % 3, color, Ink.PAPER, sin(age * PI))
	elif tier >= 2:
		# Tall inner plumes frame the head, shorter outer tongues flare past the elbows.
		var flame := Color("ff3918") if tier == 3 else color
		var heat := Color("ffae29") if tier == 3 else Color("fff69c")
		for i in range(-3, 4):
			var phase := held * (13.0 + i) + i * 4.7
			var height := 190 + (tier - 2) * 38 - i * i * 10 + sin(phase) * 18
			for y in range(0, int(height), 4):
				var t := y / height
				var wave := phase - y * 0.081
				var x := i * (14 + 7 * sin(t * 2.6)) + (5 + t * 9) * sin(wave) + 4 * sin(wave * 2.3)
				var center := feet + Vector2(snappedf(x, 2.0), -y - 6)
				var width := 2 * ceilf((11 + 3 * sin(wave * 1.7)) * (1 - t))
				canvas.draw_rect(Rect2(center - Vector2(width + 6, 0), Vector2(width * 2 + 12, 4)), Color(flame, 0.24 * (1 - t)))
				canvas.draw_rect(Rect2(center - Vector2(width, 0), Vector2(width * 2, 4)), Color(flame, 0.98 - 0.34 * t))
				if t < 0.74:
					canvas.draw_rect(Rect2(center - Vector2(width * 0.5, 0), Vector2(width, 4)), Color(heat, 0.91 - t))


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
	if tier == 3:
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
