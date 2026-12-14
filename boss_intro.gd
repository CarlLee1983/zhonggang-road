extends RefCounted

const Route = preload("res://route.gd")
const DURATION := 2.4
const REVEAL := 0.40
const FIGHT := 1.90
const INK := Color("131228")
const PAPER := Color("fff3d9")
const ACCENTS := [
	Color("fcd04a"), Color("78cfff"), Color("ff65bc"), Color("ff9547"),
	Color("ffc352"), Color("a1e8ff"), Color("5fffd3"), Color("ff5948"),
]

var time := 0.0
var _name: String
var _location: String
var _accent: Color
var _shadow: Color


func _init(stage: int) -> void:
	var stop: Dictionary = Route.STOPS[stage]
	_name = stop.boss
	_location = stop.name
	_accent = Color("b5f16a") if stage == 6 else ACCENTS[stop.chapter - 1]
	_shadow = _accent.lerp(INK, 0.69)


func frame_portrait(chief: Node2D, feet: Vector2) -> void:
	# Only the portrait moves. The fighter and its equipment stay in arena coordinates.
	var entrance := smoothstep(0.0, REVEAL, time)
	var pullback := smoothstep(FIGHT - 0.29, FIGHT, time)
	var center := Vector2(900 + 420 * (1.0 - entrance), 610)
	var punch := maxf(0.0, 1.0 - absf(time - REVEAL) / 0.14)
	var zoom := 1.93 + 0.09 * punch + 0.08 * smoothstep(REVEAL, 1.65, time)
	chief.scale = Vector2.ONE * lerpf(zoom, 1.0, pullback)
	chief.position = center.lerp(feet, pullback) - feet * chief.scale
	chief.modulate = INK.lerp(Color.WHITE, smoothstep(REVEAL - 0.07, REVEAL + 0.06, time))


func draw_backdrop(canvas: CanvasItem) -> void:
	var wash := 1.0 - smoothstep(FIGHT - 0.04, FIGHT + 0.30, time)
	if wash <= 0.0:
		return
	canvas.draw_rect(Rect2(0, 0, 1280, 720), Color(INK, wash * 0.74))
	var slide := 1.0 - smoothstep(0.04, REVEAL, time)
	var shift := Vector2(580.0 * slide, 0)
	_quad(canvas, Vector2(756, 0) + shift, Vector2(1330, 0) + shift,
		Vector2(1330, 720) + shift, Vector2(474, 720) + shift, Color(_shadow, wash * 0.92))
	_quad(canvas, Vector2(948, 0) + shift, Vector2(1280, 0) + shift,
		Vector2(1280, 720) + shift, Vector2(640, 720) + shift, Color(_accent, wash * 0.28))

	var drift := time * 145.0
	for i in 30:
		var x := fposmod(i * 183.0 + drift, 1620.0) - 220.0
		var y := float(26 + (i * 139) % 680)
		var head := Vector2(x, y)
		var tail := head - Vector2(90 + (i * 49) % 288, -18 - (i * 7) % 35)
		var tint := _accent if i % 4 == 0 else INK
		_triangle(canvas, head, tail, tail + Vector2(19, 3.0 + i % 6), Color(tint, wash * 0.48))

	# Break up the color field at the outer edge of the portrait.
	for row in 14:
		for col in 10:
			var center := Vector2(1147 + col * 17 - row * 4, 84 + row * 17) + shift
			var size := 4.0 - row * 0.22
			canvas.draw_rect(Rect2(center, Vector2(size, size)), Color(_accent, wash * 0.31))

	var floor := smoothstep(0.22, REVEAL + 0.14, time) * wash
	_quad(canvas, Vector2(403, 602), Vector2(1280, 537), Vector2(1280, 720),
		Vector2(141, 720), Color(INK, floor * 0.86))
	canvas.draw_line(Vector2(403, 604), Vector2(1280, 539), Color(_accent, floor * 0.54), 3, true)
	canvas.draw_line(Vector2(596, 650), Vector2(1157, 607), Color(_accent, floor * 0.26), 2, true)


func draw(canvas: CanvasItem, font: Font) -> void:
	var framing := smoothstep(0.0, 0.16, time) * (1.0 - smoothstep(FIGHT, FIGHT + 0.30, time))
	var bars := roundf(35.0 * framing)
	canvas.draw_rect(Rect2(0, 0, 1280, bars), INK)
	canvas.draw_rect(Rect2(0, 720 - bars, 1280, bars), INK)
	if time >= FIGHT:
		_draw_fight(canvas, font)
	elif time >= REVEAL - 0.08:
		_draw_title(canvas, font)
		canvas.draw_string(font, Vector2(1145, 710), "E  跳過", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, PAPER)


func _draw_title(canvas: CanvasItem, font: Font) -> void:
	var enter := smoothstep(REVEAL - 0.08, REVEAL + 0.17, time)
	var exit := smoothstep(FIGHT - 0.17, FIGHT, time)
	var opacity := enter * (1.0 - exit)
	var slide := -250.0 * (1.0 - enter) - 210.0 * exit
	var settle := 1.0 - smoothstep(REVEAL + 0.1, REVEAL + 0.31, time)
	canvas.draw_set_transform_matrix(Transform2D(
		Vector2(1.0 + 0.12 * settle, -0.084), Vector2(-0.19, 1.0), Vector2(75 + slide, 369)
	))
	_quad(canvas, Vector2(-180, -120), Vector2(590, -120), Vector2(544, 37),
		Vector2(-180, 44), Color(INK, opacity * 0.94))
	_triangle(canvas, Vector2(-175, 47), Vector2(555, 40), Vector2(489, 56), Color(_accent, opacity))
	_triangle(canvas, Vector2(-129, 63), Vector2(410, 60), Vector2(337, 73), Color(_accent, opacity * 0.52))
	_triangle(canvas, Vector2(445, -129), Vector2(604, -136), Vector2(556, -128), Color(_accent, opacity))

	var width := font.get_string_size(_location, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	_quad(canvas, Vector2(-8, -167), Vector2(width + 40, -167), Vector2(width + 20, -117),
		Vector2(-17, -117), Color(_accent, opacity))
	canvas.draw_string(font, Vector2(9, -130), _location, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(INK, opacity))

	canvas.draw_string_outline(font, Vector2(5, 13), _name, HORIZONTAL_ALIGNMENT_LEFT, -1, 103, 12, Color(INK, opacity))
	canvas.draw_string(font, Vector2(5, 13), _name, HORIZONTAL_ALIGNMENT_LEFT, -1, 103, Color(_accent, opacity))
	canvas.draw_string(font, Vector2.ZERO, _name, HORIZONTAL_ALIGNMENT_LEFT, -1, 103, Color(PAPER, opacity))
	canvas.draw_set_transform(Vector2.ZERO)


func _draw_fight(canvas: CanvasItem, font: Font) -> void:
	var age := time - FIGHT
	var fade := 1.0 - smoothstep(0.23, DURATION - FIGHT, age)
	var snap := 1.0 - smoothstep(0.0, 0.13, age)
	var center := Vector2(640, 343)
	for i in 18:
		var ray := Vector2.RIGHT.rotated((i + 0.25) * TAU / 18.0)
		var tip := center + ray * (195 + (i * 59) % 185 + age * 340.0)
		var base := center + ray * (113 + age * 435.0)
		var side := ray.orthogonal() * (5 + (i * 7) % 12)
		var tint := _accent if i % 3 else PAPER
		_triangle(canvas, base - side, tip, base + side, Color(tint, fade * (0.48 + 0.52 * snap)))
	var scale := 1.0 + 0.48 * snap
	canvas.draw_set_transform_matrix(Transform2D(
		Vector2(scale, -0.10 * scale), Vector2(-0.23 * scale, scale), center
	))
	_quad(canvas, Vector2(-283, -57), Vector2(276, -44), Vector2(257, 55),
		Vector2(-267, 59), Color(INK, fade * 0.94))
	_triangle(canvas, Vector2(-300, 61), Vector2(267, 59), Vector2(194, 70), Color(_accent, fade))
	var size := 131
	var x := -font.get_string_size("FIGHT!", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5
	canvas.draw_string_outline(font, Vector2(x + 5, 56), "FIGHT!", HORIZONTAL_ALIGNMENT_LEFT, -1, size, 16, Color(INK, fade))
	canvas.draw_string(font, Vector2(x + 5, 56), "FIGHT!", HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(_accent, fade))
	canvas.draw_string(font, Vector2(x, 43), "FIGHT!", HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(PAPER, fade))
	canvas.draw_set_transform(Vector2.ZERO)


static func _triangle(canvas: CanvasItem, a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([a, b, c]), color)


static func _quad(canvas: CanvasItem, a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([a, b, c, d]), color)
