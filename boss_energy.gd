extends RefCounted

const ICE := Color("ebffff")
const MINT := Color("63ffdc")
const TEAL := Color("109cb9")
const ARC := Color("308aff")
const STEEL := Color("617996")
const INK := Color("111a38")
const FINAL := 1.42


static func spirit(canvas: CanvasItem, center: Vector2, time: float) -> void:
	if time < 0.40 or time >= 2.0:
		return
	if time < 1.43:
		var t := (time - 0.40) / 1.03
		var radius := lerpf(136.0, 4.0, t * t)
		var alpha := smoothstep(0.0, 0.11, t) * (1.0 - smoothstep(0.94, 1.0, t))
		# Three tapered gusts curl inward. Their separated tips leave the figure visible.
		for arm in 3:
			var head := TAU * arm / 3.0 - 7.0 * t - 5.0 * t * t
			var previous := Vector2.ZERO
			for step in 29:
				var u := step / 28.0
				var angle := head + (1.0 - u) * 1.84
				var ray := Vector2.from_angle(angle) * (1.28 - 0.7 * u)
				var point := center + ray * Vector2(radius, radius * 0.79)
				point = (point * 0.5).round() * 2.0
				if step > 0 and minf(previous.y, point.y) >= 360.0:
					var width := 2.0 + 10.0 * sin(PI * u)
					canvas.draw_line(previous, point, Color(TEAL, alpha * u * 0.8), width + 5)
					canvas.draw_line(previous, point, Color(MINT, alpha * sqrt(u)), width)
					if u > 0.3:
						canvas.draw_line(previous, point, Color(ICE, alpha), width * 0.48)
					if step % 5 == 1:
						_glint(canvas, point + ray * (14.0 + 7.0 * sin(angle * 5)), alpha * u)
				previous = point
	else:
		var t := (time - 1.43) / 0.57
		for i in 42:
			var ray := Vector2.from_angle(i * 2.39996 - 0.55 * t)
			var reach := (48 + (i * 47) % 139) * (1.0 - pow(1.0 - t, 3))
			var pos := center + ray * Vector2(1.0, 0.58) * reach + Vector2.UP * 75.0 * t
			var twinkle := 0.7 + 0.3 * sin(i * 17.0 + t * 26.0)
			_glint(canvas, pos, twinkle * (1.0 - smoothstep(0.35, 1.0, t)))


static func _glint(canvas: CanvasItem, pos: Vector2, alpha: float) -> void:
	if pos.y < 360.0:
		return
	var p := pos.round()
	var r := roundf(2.0 + 5.0 * alpha)
	canvas.draw_rect(Rect2(p - Vector2(r, 1), Vector2(r * 2, 2)), Color(MINT, alpha))
	canvas.draw_rect(Rect2(p - Vector2(1, r), Vector2(2, r * 2)), Color(MINT, alpha))
	canvas.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color(ICE, alpha))


static func machinery(canvas: CanvasItem, center: Vector2, time: float) -> void:
	if time < 0.25 or time >= 2.07:
		return
	if time >= FINAL:
		_fragments(canvas, center, time - FINAL)
		return
	var beat := (time - 0.25) / 0.18
	var alpha := 1.0 - smoothstep(0.23, 0.68, beat - floorf(beat))
	if alpha <= 0.0:
		return
	for i in 3:
		var angle := floorf(beat) * 1.92 + i * TAU / 3.0
		var ray := Vector2.from_angle(angle)
		var seed := floorf(time * 30.0) + i * 91
		var p := center + ray * 36
		for j in 7:
			var kink := sin(seed * 78.2 + j * 2.71) * 18.0
			var q := (center + ray * (55 + 17 * j) + ray.orthogonal() * kink).round()
			if minf(p.y, q.y) >= 357:
				canvas.draw_line(p, q, Color(ARC, alpha * 0.6), 9)
				canvas.draw_line(p, q, Color(ICE, alpha), 3)
				if j == 3:
					var branch := q + ray.rotated(0.98) * 33
					if branch.y >= 353:
						canvas.draw_line(q, branch, Color(MINT, alpha), 2)
			p = q


static func _fragments(canvas: CanvasItem, center: Vector2, age: float) -> void:
	var alpha := 1.0 - smoothstep(0.42, 0.65, age)
	for i in 8:
		var side := 1 if i % 2 else -1
		var velocity := Vector2(side * (175 + i * 41), -335 - (i * 79) % 260)
		var p := center + velocity * age + Vector2.DOWN * 820.0 * age * age
		if p.y < 371.0:
			continue
		var axis := Vector2.from_angle(i + age * side * (11 + i)) * (8 + i % 5)
		var cross := axis.orthogonal() * 0.44
		var plate := PackedVector2Array([(p - axis - cross).round(), (p + axis - cross).round(),
			(p + axis * 0.55 + cross).round(), (p - axis + cross).round()])
		canvas.draw_colored_polygon(plate, Color(STEEL, alpha))
		plate.append(plate[0])
		canvas.draw_polyline(plate, Color(INK, alpha), 4)
		canvas.draw_line(plate[0], plate[1], Color(ICE, alpha), 2)
