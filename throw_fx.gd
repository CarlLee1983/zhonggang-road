extends RefCounted

const FIXTURES = preload("res://assets/props/fixtures.png")
const StrikeInk = preload("res://strike_ink.gd")
const CARGO = preload("res://assets/props/cargo.png")
const STACK := Rect2(36, 878, 346, 311)
const STACK_LOW := Rect2(447, 987, 348, 202)
const BROKEN := Rect2(854, 966, 368, 250)
const PARCEL := Rect2(930, 991, 180, 144)
# Rest, rolling and bump, with or without the removable parcel.
const CART_FULL := [Rect2(57, 86, 330, 328), Rect2(455, 76, 326, 338), Rect2(843, 77, 343, 340)]
const CART_LOW := [Rect2(57, 489, 330, 320), Rect2(455, 493, 329, 316), Rect2(847, 493, 332, 316)]
const INK := Color("151831")
const GOLD := Color("ffda52")
const DURATION := 0.52
# Horizontal travel and arc height of the torn carton pieces.
const SHARDS := [Vector2(-58, 45), Vector2(-27, 72), Vector2(16, 53),
	Vector2(49, 88), Vector2(81, 40), Vector2(110, 64), Vector2(136, 22)]

var impacts: Array[Dictionary] = []


func add(event: Dictionary) -> void:
	var text := "撞擊！"
	var baseline: float = event.pos.y - 181
	var fall := 42.0
	if event.cargo:
		text = "撞破貨箱！"
		baseline = event.pos.y - 280
		if event.get("parcel", false):
			fall = event.height + 18.0
			baseline = event.pos.y + fall - 265
			if event.target != null:
				text = "撞飛！" if event.target.pose == "launched" else "撞擊！"
	elif event.has("cart_hit"):
		if event.cart_hit > 1:
			text = "%d 連撞！" % event.cart_hit
	elif event.target.pose == "launched":
		text = "撞飛！"
	# Leave room for the earlier label to rise, regardless of which contact came first.
	for hit in impacts:
		if event.has("cart_hit") and absf(hit.pos.x - event.pos.x) < 130:
			baseline = minf(baseline, hit.baseline - 48)
		elif event.cargo:
			baseline = minf(baseline, hit.baseline - 60)
		elif hit.cargo:
			baseline = maxf(baseline, hit.baseline + 36)
	impacts.append({"pos": event.pos, "direction": event.direction, "cargo": event.cargo,
		"cart_hit": event.has("cart_hit"), "parcel": event.get("parcel", false),
		"age": 0.0, "fall": fall, "text": text, "baseline": baseline})


func tick(dt: float) -> void:
	for i in range(impacts.size() - 1, -1, -1):
		impacts[i].age += dt
		if impacts[i].age >= DURATION:
			impacts.remove_at(i)


func cart_bumped() -> bool:
	for hit in impacts:
		if hit.cart_hit and hit.age < 0.16:
			return true
	return false


static func pile(canvas: CanvasItem, feet: Vector2, has_top: bool, cart: bool, direction: int,
		bumped := false) -> void:
	canvas.draw_set_transform(feet.round(), 0, Vector2(1, 0.21))
	canvas.draw_circle(Vector2.ZERO, 49, Color("15112699"))
	canvas.draw_set_transform(feet.round(), 0, Vector2(-1 if direction < 0 else 1, 1))
	if cart:
		var frame := 2 if bumped else int(direction != 0)
		var dest := Rect2(-55, -94, 111, 94) if has_top else Rect2(-55, -84, 111, 84)
		canvas.draw_texture_rect_region(CARGO, dest, CART_FULL[frame] if has_top else CART_LOW[frame])
	else:
		var dest := Rect2(-40, -71, 81, 71) if has_top else Rect2(-40, -42, 81, 42)
		canvas.draw_texture_rect_region(FIXTURES, dest, STACK if has_top else STACK_LOW)
	canvas.draw_set_transform(Vector2.ZERO)


static func held_parcel(canvas: CanvasItem, center: Vector2) -> void:
	canvas.draw_texture_rect_region(CARGO, Rect2(center - Vector2(19, 17), Vector2(38, 34)), PARCEL)


static func parcel(canvas: CanvasItem, feet: Vector2, height := 0.0, direction := 0) -> void:
	canvas.draw_set_transform(feet.round(), 0, Vector2(1, 0.22))
	canvas.draw_circle(Vector2.ZERO, 23, Color("15112699"))
	var center := (feet - Vector2(0, 17 + height)).round()
	canvas.draw_set_transform(center, direction * height * 0.006)
	held_parcel(canvas, Vector2.ZERO)
	canvas.draw_set_transform(Vector2.ZERO)


func draw(canvas: CanvasItem, font: Font, offset: Vector2) -> void:
	for hit in impacts:
		var point: Vector2 = (hit.pos - offset).round()
		var age: float = hit.age
		if hit.cargo:
			if not hit.parcel and age < 0.36:
				var opacity := 1.0 - smoothstep(0.2, 0.36, age)
				canvas.draw_set_transform(point + Vector2(0, hit.fall), 0, Vector2(hit.direction, 1))
				canvas.draw_texture_rect_region(FIXTURES, Rect2(-49, -55, 98, 55), BROKEN, Color(Color.WHITE, opacity))
				canvas.draw_set_transform(Vector2.ZERO)
			if age < 0.36:
				_debris(canvas, point, hit.direction, age / 0.36, hit.fall)
			StrikeInk.charge_hit(canvas, point, hit.direction, age * 0.75)
		elif age < 0.16:
			StrikeInk.ground_cross(canvas, point - Vector2(0, 40), hit.direction, age / 0.16)
		var text: String = hit.text
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var x := clampf(point.x + hit.direction * 36 - width / 2, 12, 1268 - width)
		var y: float = hit.baseline - 24 * ease(age / DURATION, 0.45)
		var at := Vector2(x, y).round()
		var fade := 1.0 - smoothstep(0.36, DURATION, age)
		canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, Color(INK, fade))
		canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(GOLD if hit.cargo else Color("68ffe0"), fade))


static func _debris(canvas: CanvasItem, point: Vector2, direction: int, t: float, fall: float) -> void:
	for i in SHARDS.size():
		var arc: Vector2 = SHARDS[i]
		var pos := point + Vector2(direction * arc.x * t, fall * t - 4 * arc.y * t * (1 - t))
		var spin := (i + 1) * (1.0 if i % 2 else -1.0)
		canvas.draw_set_transform(pos.round(), spin * direction * t)
		var crop := Rect2(PARCEL.position + Vector2(30 + i * 41 % 82, 26 + i * 31 % 60), Vector2(40, 32))
		var piece := Rect2(-7, -5, 14, 10)
		var fade := 1.0 - smoothstep(0.62, 1.0, t)
		canvas.draw_rect(piece.grow(1), Color(INK, fade))
		canvas.draw_texture_rect_region(CARGO, piece, crop, Color(Color.WHITE, fade))
	canvas.draw_set_transform(Vector2.ZERO)
