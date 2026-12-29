extends RefCounted

const Textures = preload("res://district_textures.gd")
const Station = preload("res://station.gd")
static var SHEET: Texture2D:
	get: return Textures.art("res://assets/characters/station_cart.png")
const DEFEAT_TIME := 1.12
const DECK := Vector2(0, -40)
const WHEELS := [Vector2(-60, -23), Vector2(13, -19)]
# Atlas order. Cargo positions are relative to the wheels' ground contact.
const CARGO := [
	Vector2(-29, -77), Vector2(36, -72), Vector2(-38, -111),
	Vector2(-3, -138), Vector2(52, -114), Vector2(12, -106),
]
const LAYERS := [1, 2, 3, 6, 5, 4]


static func applies(stop: int, kind: int) -> bool:
	return stop == 0 and kind == Station.CART_KIND


static func _part(canvas: CanvasItem, frame: int, center: Vector2, facing: int, angle: float, tint: Color, squash := 1.0, spin := 0.0) -> void:
	var cell := Vector2(192, 192)
	var source := Rect2(Vector2(frame % 4, floori(frame / 4.0)) * cell, cell)
	var scale := Vector2(facing, squash)
	if frame == 4:
		scale.x = 1.0 # Keep the cake box lettering readable in both directions.
	if frame == 7:
		# Spin in the wheel plane before projecting the tire into an ellipse.
		var axle := Transform2D(angle * facing, Vector2(facing * 0.74, 1.12), 0.0, center.round())
		canvas.draw_set_transform_matrix(axle * Transform2D(spin, Vector2.ZERO))
	else:
		canvas.draw_set_transform(center.round(), angle * facing, scale)
	canvas.draw_texture_rect_region(SHEET, Rect2(-cell * 0.5, cell), source, tint)


static func _chassis(canvas: CanvasItem, center: Vector2, facing: int, angle: float, spin: float, tint: Color) -> void:
	_part(canvas, 0, center, facing, angle, tint)
	for wheel: Vector2 in WHEELS:
		var offset := (wheel - DECK).rotated(angle) * Vector2(facing, 1)
		_part(canvas, 7, center + offset, facing, angle, tint, 1.0, spin)


static func draw(canvas: CanvasItem, feet: Vector2, facing: int, pose: String, remaining: float, time: float, tilt := 0.0) -> void:
	var mirror := Vector2(facing, 1)
	var lean := 0.0
	var bounce := 0.0
	var squash := 1.0
	var spin := 0.0
	var tint := Color.WHITE
	match pose:
		"walk":
			spin = time * 7.0
			bounce = -2.0 * absf(sin(time * 13.0))
			lean = 0.035 * sin(time * 13.0)
		"warn":
			var windup := smoothstep(0.0, Station.CART_WARN, Station.CART_WARN - remaining)
			lean = -windup * (0.18 + 0.035 * sin(time * 47.0))
			squash = 1.0 - 0.14 * windup
		"charge":
			spin = time * Station.CART_CHARGE_SPEED / 17.0
			bounce = -4.0 * absf(sin(time * 24.0))
			lean = 0.14 + 0.035 * sin(time * 24.0)
		"hurt":
			var recoil := smoothstep(0.0, 0.18, remaining)
			lean = -0.23 * recoil
			squash = 1.0 - 0.15 * recoil
			tint = Color("ffc0aa")
		"knocked_down":
			lean = tilt * facing
	if pose != "knocked_down":
		canvas.draw_set_transform(feet, 0, Vector2(1, 0.17))
		canvas.draw_circle(Vector2.ZERO, 68, Color("151126aa"))
	var pivot := Vector2.ZERO if pose == "knocked_down" else DECK
	var center := feet + (pivot + (DECK - pivot).rotated(lean)) * mirror
	if pose == "charge":
		for i in [3, 2, 1]:
			_part(canvas, 0, center - Vector2(facing * 37 * i, 0), facing, 0, Color("68ffe0", 0.27 / i))
	_chassis(canvas, center, facing, lean if pose == "knocked_down" else lean * 0.22, spin, tint)
	for frame: int in LAYERS:
		var offset: Vector2 = CARGO[frame - 1] - pivot
		offset.y = offset.y * squash + bounce * (-offset.y / 66.0)
		var pos := feet + (pivot + offset.rotated(lean)) * mirror
		_part(canvas, frame, pos, facing, lean, tint, squash)
	canvas.draw_set_transform(Vector2.ZERO)


# Landing x, resting center y, flight time and arc height. The cake lands last.
const LANDINGS := [
	Vector4(62, -22, 0.47, 84), Vector4(-77, -17, 0.53, 74),
	Vector4(137, -16, 0.59, 112), Vector4(-5, -14, 0.79, 148),
	Vector4(-142, -16, 0.63, 94), Vector4(203, -19, 0.42, 48),
]


static func defeat(canvas: CanvasItem, feet: Vector2, away: int, age: float) -> void:
	var roll := minf(1.0, age / 0.66)
	var center := feet + DECK + Vector2(away * 240.0 * roll, -360.0 * roll * (1.0 - roll))
	_chassis(canvas, center, -away, -TAU * roll, -age * 26.0, Color(Color.WHITE, 1.0 - smoothstep(0.38, 0.69, age)))
	for frame: int in LAYERS:
		var start: Vector2 = CARGO[frame - 1] * Vector2(-away, 1)
		var landing: Vector4 = LANDINGS[frame - 1]
		var flight := minf(1.0, age / landing.z)
		var bounce := clampf((age - landing.z) / 0.18, 0.0, 1.0)
		var pos := start.lerp(Vector2(landing.x * away, landing.y), flight)
		pos.y -= 4.0 * (landing.w * flight * (1.0 - flight) + 13.0 * bounce * (1.0 - bounce))
		var spin := TAU if frame % 2 else -TAU
		var angle := spin * flight + 0.22 * sin(PI * bounce)
		if frame == 5:
			angle += PI * 0.5 * flight
		var fade := smoothstep(landing.z + 0.21, landing.z + 0.33, age)
		_part(canvas, frame, feet + pos, -away, angle, Color(Color.WHITE, 1.0 - fade))
	canvas.draw_set_transform(Vector2.ZERO)
