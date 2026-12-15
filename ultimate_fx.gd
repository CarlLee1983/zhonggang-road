extends RefCounted

const Ink = preload("res://strike_ink.gd")
const FACE = preload("res://assets/hero-charge.png")
const BLACK := Color("120f24")
const RED := Color("ea3524")
const GOLD := Color("ffce38")
const PAPER := Color("fff5d7")
const JADE := Color("37ffdb")


# Time comes exclusively from the combat clock so pause holds every ink layer still.
static func backdrop(c: CanvasItem, time: float, facing: int, start: Vector2, feet: Vector2, hit: float) -> void:
	var age := time - hit
	var fade := smoothstep(0.0, 0.07, time) * (1.0 - smoothstep(0.14, 0.49, age))
	c.draw_rect(Rect2(0, 0, 1280, 720), Color(BLACK, fade * 0.64))
	for i in 42:
		var y := 168 + (i * 107) % 543
		var speed := 1100 + (i * 457) % 1910
		var x := fposmod(i * 311 + time * speed, 1880.0) - 300.0
		var width := 70 + (i * 31) % 238
		var edge := Vector2(x if facing > 0 else 1280 - x, y)
		var tail := edge - Vector2(width * facing, 0)
		var tint := GOLD if i % 3 else JADE
		c.draw_polygon(PackedVector2Array([tail, edge, edge + Vector2(0, 2 + i % 4)]),
			PackedColorArray([Color(tint, 0.0), Color(tint, fade * 0.73), Color(PAPER, fade * 0.35)]))

	var distance := absf(feet.x - start.x)
	if distance < 10.0 or age >= 0.26:
		return
	var decay := smoothstep(0.0, 0.26, age)
	var strength := smoothstep(10.0, 150.0, distance) * (1.0 - decay)
	var head := feet - Vector2(0, 75)
	var tail := head - Vector2(facing * distance * (1.0 - decay), 0)
	for i in 3:
		var side := i - 1
		var source := tail + Vector2(0, side * 59)
		var control := source.lerp(head, 0.5) + Vector2(0, side * 35)
		Ink.sweep(c, source, control, head, 43 if side == 0 else 19,
			RED if side == 0 else JADE, GOLD if side == 0 else PAPER, strength)


static func _letter(c: CanvasItem, font: Font, text: String, pos: Vector2, size: int, tint: Color) -> void:
	c.draw_string_outline(font, pos + Vector2(6, 7), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 18, BLACK)
	c.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 13, BLACK)
	c.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tint)


static func panel(c: CanvasItem, font: Font, time: float, hit: float) -> void:
	if time >= hit:
		return
	var t := time / hit
	var enter := 1.0 - smoothstep(0.0, 0.16, t)
	var leave := smoothstep(0.78, 1.0, t)
	# Slide the entire strip without stretching the portrait as it leaves.
	var slide := 1390.0 * (leave - enter)
	var angle := -0.052
	c.draw_set_transform(Vector2(0, 295) + Vector2(slide, 0).rotated(angle), angle)
	c.draw_rect(Rect2(-30, -115, 1350, 230), BLACK)
	c.draw_rect(Rect2(-30, -106, 1350, 212), GOLD)
	c.draw_rect(Rect2(-30, -100, 1350, 200), RED)
	for row in 12:
		for column in 17:
			var x := 505 + column * 17 + (row % 2) * 8
			c.draw_circle(Vector2(x, row * 16 - 88), 5.8 - column * 0.3, Color("a1112b"))
	for i in 22:
		var y := -96 + i * 9
		var x := fposmod(i * 193 + time * 830, 1160) - 20
		c.draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(minf(1310, x + 140 + i % 5 * 55), y),
			Vector2(x, y + 2 + i % 5)]), Color(GOLD if i % 3 else BLACK, 0.74))
	var pan := 108.0 - 66.0 * t
	var portrait := Rect2(-30, -100, 660 - pan, 200)
	c.draw_texture_rect_region(FACE, portrait, Rect2(93 + pan / 3.0, 481, 220 - pan / 3.0, 67))
	var shift := 24.0 * (1.0 - t)
	_letter(c, font, "中港路直直挵", Vector2(535 + shift, 50), 91, PAPER)
	var tag := Vector2(1117 + shift, -62)
	c.draw_colored_polygon(PackedVector2Array([tag, tag + Vector2(140, 0),
		tag + Vector2(113, 124), tag + Vector2(-27, 124)]), BLACK)
	c.draw_string(font, tag + Vector2(-4, 75), "究極版", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, GOLD)
	c.draw_set_transform(Vector2.ZERO)


static func impact(c: CanvasItem, point: Vector2, facing: int, seconds: float) -> void:
	if seconds >= 0.32:
		return
	var t := seconds / 0.32
	var travel := 1.0 - pow(1.0 - t, 3.0)
	for i in 18:
		var angle := i * 2.4
		var ray := Vector2(cos(angle) * facing, sin(angle))
		var near := point + ray * (12 + travel * (85 + i % 5 * 27))
		var tip := near + ray * (1.0 - t) * (40 + i % 4 * 21)
		var edge := ray.orthogonal() * (2 + i % 4)
		var color := JADE if i % 3 else GOLD
		c.draw_polygon(PackedVector2Array([near - edge, near + edge, tip]),
			PackedColorArray([Color(PAPER, 1 - t), Color(color, 1 - t), Color(color, 0.0)]))
	Ink.charge_hit(c, point, facing, seconds)


static func stamp(c: CanvasItem, font: Font, contact: Vector2, seconds: float) -> void:
	if seconds < 0.0 or seconds >= 0.44:
		return
	var punch := 1.0 + 0.38 * (1.0 - smoothstep(0.0, 0.095, seconds))
	var shrink := 1.0 - smoothstep(0.32, 0.44, seconds)
	var center := Vector2(clampf(contact.x, 163, 1110), contact.y - 290 - seconds * 88)
	c.draw_set_transform(center, -0.19, Vector2.ONE * punch * shrink)
	var slash := PackedVector2Array([Vector2(-158, 54), Vector2(-70, -24), Vector2(135, -47),
		Vector2(88, 6), Vector2(165, -11), Vector2(42, 53), Vector2(-109, 67), Vector2(-60, 32)])
	c.draw_colored_polygon(slash, RED)
	_letter(c, font, "挵!", Vector2(-90, 42), 121, GOLD)
	c.draw_set_transform(Vector2.ZERO)
