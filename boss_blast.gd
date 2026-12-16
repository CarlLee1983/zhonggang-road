extends RefCounted

# Positions are sampled at ignition, so the falling body can leave sparks behind.
const TIMES := [0.32, 0.54, 0.86, 1.04, 1.20]
const OFFSETS := [Vector2(-32, -24), Vector2(41, 12), Vector2(-55, 15), Vector2(42, -18), Vector2(-16, -28)]
const FINAL := 1.42
const HOT := Color("fffbd6")
const LEMON := Color("ffe048")
const FIRE := Color("ff871c")
const EMBER := Color("e63d25")
const SMOKE := Color("4b2943")
const ICE := Color("76ffed")


static func flash(time: float) -> float:
	var light := 0.0
	for start: float in TIMES:
		if time >= start:
			light = 0.68 * (1.0 - smoothstep(0.0, 0.062, time - start))
	return light if time < FINAL else 1.0 - smoothstep(FINAL, FINAL + 0.12, time)


static func draw(canvas: CanvasItem, center: Vector2, age: float, seed: int, final := false) -> void:
	var span := 0.63 if final else 0.32
	if age < 0.0 or age >= span:
		return
	var life := age / span
	var scale := 2.35 if final else (0.88 + 0.09 * (seed % 4))
	var unit := 3.0 if final else 2.0
	var rise := Vector2.UP * (life * life * 38.0 * scale)
	var count := 13 if final else 8
	# The outer clouds open up around a short-lived incandescent core.
	for i in count:
		var angle := TAU * i / count + seed * 1.23 + sin(i * 34.0) * 0.13
		var ray := Vector2.from_angle(angle)
		var variation := float((i * 47 + seed * 13) % 23) / 23.0
		var progress := clampf(life * (1.03 + variation * 0.44), 0.0, 1.0)
		var radius := (16.0 + 10.0 * variation) * scale * (1.0 - smoothstep(0.29, 1.0, progress))
		var reach := (23.0 + 26.0 * variation) * scale * (1.0 - pow(1.0 - progress, 3))
		var pos := center + rise + ray * reach + Vector2.UP * variation * (progress * 29.0) * scale
		_cloud(canvas, pos, radius, unit, progress, angle)
	# Stagger the hot chips. Their long launch streaks shrink into falling embers.
	for i in (34 if final else 14):
		var t := life - float(i % 4) * 0.017
		if t <= 0.0:
			continue
		var angle := seed + i * 2.39996
		var velocity := Vector2.from_angle(angle) * (64 + (i * 31) % 68) * scale
		velocity.y -= 48.0 * scale
		var travel := 1.0 - pow(1.0 - t, 4)
		var tip := center + velocity * travel + Vector2.DOWN * 101.0 * scale * t * t
		var length := minf(travel, 0.04 + 0.24 * (1.0 - smoothstep(0.1, 0.48, t)))
		var tail := tip - (velocity - Vector2.DOWN * 185.0 * scale * t) * length
		var color := ICE if i % 5 == 0 else (LEMON if i % 2 else FIRE)
		var opacity := 1.0 - smoothstep(0.56, 0.98, t)
		canvas.draw_line(tail.round(), tip.round(), Color(color, opacity), unit * 1.6)
		canvas.draw_rect(Rect2(tip.round(), Vector2.ONE * unit * 1.6), Color(HOT, opacity))

	# The hot core briefly overexposes the nearest fragments, then collapses.
	var core := scale * (21.0 + 17.0 * smoothstep(0.0, 0.14, life)) * (1.0 - smoothstep(0.16, 0.54, life))
	_cloud(canvas, center + rise, core, unit, life * 0.55, float(seed))
	if life < 0.23:
		var flash_size := scale * (17.0 + 10.0 * sin(PI * life / 0.23))
		var flash := Color(HOT, 1.0 - smoothstep(0.1, 0.23, life))
		canvas.draw_circle(center, flash_size * 0.79, flash)
		for i in 8:
			var ray := Vector2.from_angle(i * TAU / 8 + seed * 0.47)
			var edge := ray.orthogonal() * flash_size * 0.34
			var tip := center + ray * flash_size * (2.8 if i % 2 == 0 else 1.5)
			canvas.draw_colored_polygon(PackedVector2Array([center - edge, tip, center + edge]), flash)


# Pixel-stepped contour with a shaded rim. The lit side rolls up as the puff cools.
static func _cloud(canvas: CanvasItem, pos: Vector2, radius: float, unit: float, t: float, angle: float) -> void:
	if radius < unit:
		return
	var cool := smoothstep(0.25, 0.74, t)
	var opacity := 1.0 - smoothstep(0.55, 1.0, t)
	var colors := [EMBER.lerp(SMOKE, cool), FIRE.lerp(EMBER, cool), LEMON.lerp(FIRE, cool), HOT.lerp(LEMON, cool)]
	var drift := Vector2(cos(angle) * 0.28, -0.72) * radius
	for layer in 4:
		var r := radius * (1.0 - layer * (0.13 + t * 0.28))
		if r < unit:
			break
		var origin := pos + drift * (layer * 0.15 + t * 0.25)
		var border := PackedVector2Array()
		for k in 24:
			var a := k * TAU / 24.0
			var offset := Vector2.from_angle(a) * r * (1.0 + 0.12 * sin(angle + a * 5.0 + t * 7.0))
			var point := ((origin + offset) / unit).round() * unit
			if border.is_empty() or point != border[-1]:
				border.append(point)
		canvas.draw_colored_polygon(border, Color(colors[layer], opacity))
