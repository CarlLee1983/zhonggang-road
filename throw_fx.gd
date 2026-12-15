extends RefCounted

const StationView = preload("res://station_view.gd")
const StrikeInk = preload("res://strike_ink.gd")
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
		"age": 0.0, "fall": fall, "text": text, "baseline": baseline})


func tick(dt: float) -> void:
	for i in range(impacts.size() - 1, -1, -1):
		impacts[i].age += dt
		if impacts[i].age >= DURATION:
			impacts.remove_at(i)


static func pile(canvas: CanvasItem, feet: Vector2, has_top: bool, cart: bool, direction: int) -> void:
	canvas.draw_set_transform(feet.round(), 0, Vector2(1, 0.21))
	canvas.draw_circle(Vector2.ZERO, 49, Color("15112699"))
	if cart:
		_cart(canvas, feet, direction)
		feet.y -= 20
	canvas.draw_set_transform(feet.round())
	canvas.draw_texture(StationView.PARCEL, Vector2(-38, -34))
	canvas.draw_texture(StationView.PARCEL, Vector2(0, -34))
	if has_top:
		canvas.draw_texture(StationView.PARCEL, Vector2(-21, -66))
	# A striped strap ties the bottom row together, unlike a loader projectile.
	canvas.draw_rect(Rect2(-38, -19, 76, 11), INK)
	for x in range(-36, 33, 12):
		canvas.draw_line(Vector2(x, -10), Vector2(x + 5, -17), GOLD, 5)
	canvas.draw_set_transform(Vector2.ZERO)


static func _cart(canvas: CanvasItem, feet: Vector2, direction: int) -> void:
	var teal := Color("32cabe")
	canvas.draw_set_transform(feet.round())
	# Bent handle, steel deck and two rubber wheels. Tie spoke rotation to travel.
	var rail := PackedVector2Array([Vector2(-45, -20), Vector2(-51, -69), Vector2(-65, -69)])
	canvas.draw_polyline(rail, INK, 9)
	canvas.draw_polyline(rail, teal, 4)
	canvas.draw_rect(Rect2(-67, -73, 14, 8), INK)
	canvas.draw_rect(Rect2(-50, -22, 100, 12), INK)
	canvas.draw_rect(Rect2(-48, -20, 96, 7), teal)
	canvas.draw_rect(Rect2(-47, -20, 94, 2), Color("bbfff0"))
	for x in [-31, 31]:
		var hub := Vector2(x, -8)
		canvas.draw_circle(hub, 10, INK)
		canvas.draw_circle(hub, 6, Color("637089"))
		canvas.draw_circle(hub, 3, GOLD)
		canvas.draw_circle(hub + Vector2.from_angle(feet.x / 10.0) * 5, 1.5, Color.WHITE)
	if direction != 0:
		canvas.draw_set_transform(feet.round(), 0, Vector2(direction, 1))
		for i in 3:
			canvas.draw_rect(Rect2(-78 - i * 14, -12 - i * 12, 24 + i * 9, 3), Color(teal, 0.75))


static func parcel(canvas: CanvasItem, feet: Vector2, height := 0.0, direction := 0) -> void:
	canvas.draw_set_transform(feet.round(), 0, Vector2(1, 0.22))
	canvas.draw_circle(Vector2.ZERO, 23, Color("15112699"))
	var center := (feet - Vector2(0, 17 + height)).round()
	canvas.draw_set_transform(center, direction * height * 0.006)
	canvas.draw_texture(StationView.PARCEL, -StationView.PARCEL_HALF)
	canvas.draw_set_transform(Vector2.ZERO)


func draw(canvas: CanvasItem, font: Font, offset: Vector2) -> void:
	for hit in impacts:
		var point: Vector2 = (hit.pos - offset).round()
		var age: float = hit.age
		if hit.cargo:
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
		var crop := Rect2(2 + i * 9 % 24, 2 + i * 13 % 21, 11, 9)
		var piece := Rect2(-7, -5, 14, 10)
		var fade := 1.0 - smoothstep(0.62, 1.0, t)
		canvas.draw_rect(piece.grow(1), Color(INK, fade))
		canvas.draw_texture_rect_region(StationView.PARCEL, piece, crop, Color(Color.WHITE, fade))
	canvas.draw_set_transform(Vector2.ZERO)
