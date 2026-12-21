extends RefCounted

const Textures = preload("res://district_textures.gd")
# ImageGen: 16-bit Taichung container harbor at dawn, two friends at the open
# container on the right, dark water and sky on the left for the game's text.
static var HARBOR: Texture2D:
	get: return Textures.art("res://assets/harbor-dawn.png")
static var PORT: Texture2D:
	get: return Textures.art("res://assets/harbor-street.png")
const HERO = preload("res://assets/hero-actions.png")
const PortView = preload("res://port_view.gd")
const Route = preload("res://route.gd")
const CUT := 0.8
const FREE := CUT + 1.12
const ESCAPE := FREE + 1.28
const STRIDE := 0.12
const DAWN := ESCAPE + 14 * STRIDE
const SCORE_REVEAL := DAWN + 6.5
const FRAME := Rect2(0, 0, 1280, 720)
const DUSK := Color("131332")
const CREAM := Color("fff5e0")
const GOLD := Color("ffd383")
const PALE := Color("c3cade")


static func fade_out_battle(canvas: CanvasItem, time: float) -> void:
	var opacity := smoothstep(0.28, CUT, time)
	canvas.draw_rect(FRAME, Color(DUSK, opacity))


static func draw_full(canvas, font: Font, time: float, run_time: float,
		defeated: int, deaths: int, cash: int, show_stats := true) -> void:
	if time < DAWN:
		_rescue(canvas, font, time)
		return
	canvas.draw_texture_rect(HARBOR, FRAME, false)
	_label(canvas, font, "台中港  /  八章完結", Vector2(82, 125), 24, GOLD)
	_label(canvas, font, "中港直直挵", Vector2(77, 221), 90, CREAM)
	_label(canvas, font, "全線突破", Vector2(81, 279), 44, GOLD)
	_label(canvas, font, Route.STOPS[Route.FINAL_STAGE].line, Vector2(84, 332), 23, CREAM)
	_label(canvas, font, "「走啦，回第二市場！菜頭粿、米腸加蛋，我請！」", Vector2(84, 367), 23, CREAM)
	if show_stats and time >= SCORE_REVEAL:
		var opacity := smoothstep(SCORE_REVEAL, SCORE_REVEAL + 0.4, time)
		var seconds := int(run_time)
		@warning_ignore("integer_division")
		var duration := "%02d:%02d:%02d" % [seconds / 3600, (seconds / 60) % 60, seconds % 60]
		canvas.draw_rect(Rect2(84, 396, 416, 2), Color(GOLD, opacity * 0.85))
		_stat(canvas, font, Vector2(84, 434), "通關時間", duration, opacity)
		_stat(canvas, font, Vector2(308, 434), "擊敗敵人", str(defeated), opacity)
		_stat(canvas, font, Vector2(84, 524), "死亡次數", str(deaths), opacity)
		_stat(canvas, font, Vector2(308, 524), "剩餘金錢", "$%d" % cash, opacity)
		canvas.draw_rect(Rect2(84, 604, 30, 30), Color(GOLD, opacity))
		_label(canvas, font, "R", Vector2(92, 626), 19, Color(DUSK, opacity))
		_label(canvas, font, "回開始選單", Vector2(127, 626), 21, Color(CREAM, opacity))
	var fade := 1.0 - smoothstep(DAWN, DAWN + 0.65, time)
	if fade > 0.0:
		canvas.draw_rect(FRAME, Color(DUSK, fade))


static func _rescue(canvas, font: Font, time: float) -> void:
	canvas.draw_texture_rect_region(PORT, FRAME, Rect2(557, 0, 654, 368))
	canvas.draw_rect(FRAME, Color("10143135"))
	_shadow(canvas, 275)
	_shadow(canvas, 505)
	canvas.draw_texture_rect_region(HERO, Rect2(219, 435, 117, 162), Rect2(64, 651, 192, 266))
	PortView.draw(canvas, PortView.EXTRAS, 6 if time < FREE else 7, Vector2(505, 595), 1)
	var caption := "找到阿凱" if time < FREE else "阿凱脫困"
	if time >= ESCAPE:
		caption = "父子逃跑"
		var step := int((time - ESCAPE) / STRIDE)
		var progress := inverse_lerp(ESCAPE, DAWN, time)
		var son := lerpf(725, 1425, progress)
		var father := lerpf(915, 1540, progress)
		_shadow(canvas, son)
		_shadow(canvas, father, 62)
		PortView.draw(canvas, PortView.FLEE, 4 + step % 4, Vector2(son, 595), 1)
		if step == 0:
			PortView.draw(canvas, PortView.EXTRAS, 8, Vector2(father, 585), 1)
		else:
			PortView.draw(canvas, PortView.FLEE, step % 4, Vector2(father, 595), 1)
	canvas.draw_rect(Rect2(68, 48, 265, 48), Color("0c1431e6"))
	_label(canvas, font, "台中港  /  " + caption, Vector2(84, 81), 24, GOLD)
	canvas.draw_rect(FRAME, Color(DUSK, 1.0 - smoothstep(CUT, CUT + 0.35, time)))


static func _shadow(canvas, x: float, radius := 52.0) -> void:
	canvas.draw_set_transform(Vector2(roundf(x), 595), 0.0, Vector2(1, 0.14))
	canvas.draw_circle(Vector2.ZERO, radius, Color("15112688"))
	canvas.draw_set_transform(Vector2.ZERO)


static func _stat(canvas, font: Font, origin: Vector2, label: String,
		value: String, opacity: float) -> void:
	_label(canvas, font, label, origin, 19, Color(PALE, opacity))
	_label(canvas, font, value, origin + Vector2(0, 42), 36, Color(CREAM, opacity))


static func _label(canvas, font: Font, value: String, position: Vector2,
		size: int, color: Color) -> void:
	canvas.draw_string(font, position, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
