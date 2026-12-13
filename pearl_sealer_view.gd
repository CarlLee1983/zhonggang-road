extends RefCounted

const ATLAS := preload("res://assets/pearl-sealer.png")
const FRAME_SIZE := Vector2(168, 144)
const FRAME_ORIGIN := Vector2(-68, -140)
const COLUMNS := 4
const WARN_START := 4
const WARN_FRAMES := 8
const FIRE_START := 12
const FIRE_FRAMES := 4
const FIRE_TIME := 0.22

const INK := Color("24172b")
const CREAM := Color("ffdfa9")
const MILK := Color("fff3d5")
const CARAMEL := Color("a85c46")
const BRASS := Color("d69258")
const COCOA := Color("623748")


static func draw(canvas: CanvasItem, feet: Vector2, facing: int, pose: String, remaining: float, time: float, strike: Dictionary) -> void:
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 71, Color(INK, 0.66))
	var frame := 0
	var shift := 0.0
	var tilt := 0.0
	var tint := Color.WHITE
	var release := 0.0
	match pose:
		"walk":
			frame = posmod(floori(time * 14.0), 4)
		"warn":
			var windup := clampf(1.0 - remaining / float(strike.get("warn", 0.9)), 0.0, 1.0)
			# Feed the printed stock across the rim before lowering the heated plate.
			frame = WARN_START + mini(floori(windup * WARN_FRAMES), WARN_FRAMES - 1)
			shift = roundf(sin(time * 67.0) * windup * 2.0)
		"punch":
			release = clampf(remaining / FIRE_TIME, 0.0, 1.0)
			frame = FIRE_START + mini(floori((1.0 - release) * FIRE_FRAMES), FIRE_FRAMES - 1)
			shift = -roundf(release * 6.0)
		"hurt":
			tilt = -0.12
			tint = Color("ffd2d0")
	canvas.draw_set_transform(feet.round() + Vector2(shift * facing, 0), tilt * facing, Vector2(facing, 1))
	_draw_frame(canvas, frame, tint)
	if release > 0.0:
		canvas.draw_set_transform(feet, 0, Vector2(facing, 1))
		_spray(canvas, release, float(strike["min_reach"]), float(strike["reach"]), float(strike["lane"]))
	canvas.draw_set_transform(Vector2.ZERO)


static func texture(canvas: CanvasItem, tint: Color) -> void:
	_draw_frame(canvas, 0, tint)


static func _draw_frame(canvas: CanvasItem, frame: int, tint: Color) -> void:
	var cell := Vector2(frame % COLUMNS, floori(float(frame) / COLUMNS))
	canvas.draw_texture_rect_region(ATLAS, Rect2(FRAME_ORIGIN, FRAME_SIZE), Rect2(cell * FRAME_SIZE, FRAME_SIZE), tint)


static func _spray(canvas: CanvasItem, release: float, start: float, end: float, lane: float) -> void:
	# The hit is resolved at release. Show the full spread immediately, then let it disperse.
	var fade := smoothstep(0.0, 0.35, release)
	var drift := 1.0 - release
	for i in 23:
		var coverage := i / 22.0
		var spread := ((i * 7) % 13 - 6) / 6.0
		var size := 1.3 + 0.3 * float(i % 3 == 0)
		var edge := end - ceilf(size * 5.0)
		var x := minf(edge, lerpf(start + 26.0, edge, coverage) + drift * 20.0)
		var y := -55.0 + spread * lane * lerpf(0.14, 0.9, coverage) + drift * drift * 15.0
		var point := Vector2(x, y).round()
		_bead(canvas, point, size, Color(1.0, 1.0, 1.0, fade))
		canvas.draw_rect(Rect2(point + Vector2(-10, -2), Vector2(3, 2)), Color(MILK, fade * 0.85))
	canvas.draw_rect(Rect2(start + 14, -63, 10, 13), Color(CREAM, release))
	canvas.draw_rect(Rect2(start + 19, -60, 12, 6), Color(MILK, release))


static func _bead(canvas: CanvasItem, point: Vector2, size: float, tint: Color) -> void:
	canvas.draw_rect(Rect2(point + Vector2(-5, -3) * size, Vector2(10, 6) * size), INK * tint)
	canvas.draw_rect(Rect2(point + Vector2(-3, -5) * size, Vector2(6, 10) * size), INK * tint)
	canvas.draw_rect(Rect2(point + Vector2(-3, -3) * size, Vector2(6, 6) * size), COCOA * tint)
	canvas.draw_rect(Rect2(point + Vector2(0, 2) * size, Vector2(3, 2) * size), CARAMEL * tint)
	canvas.draw_rect(Rect2(point + Vector2(-3, -3) * size, Vector2(4, 2) * size), BRASS * tint)
	canvas.draw_rect(Rect2(point + Vector2(-2, -3) * size, Vector2(2, 2) * size), MILK * tint)
