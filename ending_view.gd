extends RefCounted

# ImageGen: 16-bit Taichung container harbor at dawn, two friends at the open
# container on the right, dark water and sky on the left for the game's text.
const HARBOR = preload("res://assets/harbor-dawn.png")
const Route = preload("res://route.gd")
const CUT := 0.8
const SCORE_REVEAL := 3.0
const FRAME := Rect2(0, 0, 1280, 720)
const DUSK := Color("131332")
const CREAM := Color("fff5e0")
const GOLD := Color("ffd383")
const PALE := Color("c3cade")


static func fade_out_battle(canvas: CanvasItem, time: float) -> void:
	var opacity := smoothstep(0.28, CUT, time)
	canvas.draw_rect(FRAME, Color(DUSK, opacity))


static func draw_full(canvas: CanvasItem, font: Font, time: float, run_time: float,
		defeated: int, deaths: int, cash: int) -> void:
	canvas.draw_texture_rect(HARBOR, FRAME, false)
	_label(canvas, font, "台中港  /  八章完結", Vector2(82, 125), 24, GOLD)
	_label(canvas, font, "中港直直挵", Vector2(77, 221), 90, CREAM)
	_label(canvas, font, "全線突破", Vector2(81, 279), 44, GOLD)
	_label(canvas, font, Route.STOPS[Route.FINAL_STAGE].line, Vector2(84, 332), 23, CREAM)
	_label(canvas, font, "「走啦，回第二市場吃早餐。我請客！」", Vector2(84, 367), 23, CREAM)
	if time >= SCORE_REVEAL:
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
		_label(canvas, font, "從車站再出發", Vector2(127, 626), 21, Color(CREAM, opacity))
	var fade := 1.0 - smoothstep(CUT, CUT + 0.65, time)
	if fade > 0.0:
		canvas.draw_rect(FRAME, Color(DUSK, fade))


static func _stat(canvas: CanvasItem, font: Font, origin: Vector2, label: String,
		value: String, opacity: float) -> void:
	_label(canvas, font, label, origin, 19, Color(PALE, opacity))
	_label(canvas, font, value, origin + Vector2(0, 42), 36, Color(CREAM, opacity))


static func _label(canvas: CanvasItem, font: Font, value: String, position: Vector2,
		size: int, color: Color) -> void:
	canvas.draw_string(font, position, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
