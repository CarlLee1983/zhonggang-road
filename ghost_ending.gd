extends RefCounted

const EndingView = preload("res://ending_view.gd")
const CREDITS_LENGTH := 4.4
const View = preload("res://ghost_view.gd")
const GOLD := Color("ffe295")
const FLASH := 6.0
const DURATION := 9.44
const CUES := [0.0, 1.8, 2.44, 3.08, 3.72, FLASH, 7.68, DURATION]
const CAPTIONS := [
	"阿凱得救了。", "一。", "二。", "三。", "車票、照片、名冊。三件都在。",
	"燈塔第四閃……出貨的暗號！", "阿豪，海上那艘船……靠岸了。",
]

static var _mist := _gradient(false)
static var _light := _gradient(true)


static func _gradient(radial: bool) -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.gradient = Gradient.new()
	if radial:
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1, 0.5)
		texture.gradient.colors = PackedColorArray([Color("ffffd6"), Color("fff0ab00")])
	else:
		texture.fill_to = Vector2(580.0 / 780.0, 0)
		texture.gradient.colors = PackedColorArray([Color("06143000"), Color("09162d")])
	return texture


static func draw_intro(canvas, font: Font, time: float) -> void:
	var step := 0
	while step < 6 and time >= CUES[step + 1]:
		step += 1
	var p := clampf(inverse_lerp(CUES[step], CUES[step + 1], time), 0, 1)
	View.background(canvas, 0, 0.67 if step < 5 else 0.18)
	if step < 5:
		canvas.draw_texture_rect(_mist, Rect2(500, 0, 780, 720), false)
	if step < 4:
		var y := 338.0 - (step + p) * 37
		_label(canvas, font, "中港直直挵", y, 50, GOLD)
		_label(canvas, font, "阿豪　・　阿凱", y + 72, 23)
		_label(canvas, font, "感謝一路同行", y + 132, 23)
	elif step == 4:
		View.draw(canvas, "tunghai_clues", 2, Vector2(425, 352))
		View.draw(canvas, "tunghai_clues", 5, Vector2(640, 352))
		View.draw(canvas, "port_extras", 3, Vector2(855, 400), 1)
		for i in 3:
			_label(canvas, font, ["單程車票", "泛黃照片", "乘客名冊"][i], 468, 22, GOLD, 425 + 215 * i)
	if step in [1, 2, 3, 5]:
		var a := maxf(0, 1 - p * 1.7)
		var radius := 680 if step == 5 else 280
		var origin := Vector2(188, 90) - Vector2.ONE * radius
		canvas.draw_texture_rect(_light, Rect2(origin, Vector2.ONE * radius * 2), false, Color(1, 1, 1, a))
		if step == 5:
			canvas.draw_rect(View.SCREEN, Color(Color("a6fff2"), 0.78 * a))
	if step >= 5:
		_pair(canvas, 370)
	_label(canvas, font, CAPTIONS[step], 667)


static func _pair(canvas, x: float) -> void:
	for i in 2:
		var feet := Vector2(x + 176 * i, 595)
		canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.14))
		canvas.draw_circle(Vector2.ZERO, 51 if i == 0 else 48, Color("15112688"))
		View.draw(canvas, "hero-actions" if i == 0 else "port_extras", 8 - i, feet, 1)


static func _label(canvas, font: Font, text: String, y: float, size := 25,
		color := Color("fff3ca"), x := 640.0) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x if font else 0.0
	var pos := Vector2(x - width * 0.5, y).round()
	canvas.draw_rect(Rect2(pos - Vector2(12, size + 6), Vector2(width + 24, size + 15)), Color("0c1431e6"))
	canvas.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


static func result_time(complete: bool) -> float:
	return EndingView.CUT + (9.76 if complete else 5.12) + CREDITS_LENGTH


static func draw_ending(canvas, font: Font, time: float, complete: bool, run_time: float,
		defeated: int, deaths: int, cash: int, rating: String, show_stats := true) -> void:
	var credits_start := result_time(complete) - EndingView.CUT - CREDITS_LENGTH
	if time < credits_start:
		if complete:
			_farewell(canvas, font, time)
		else:
			View.background(canvas, 0)
			_pair(canvas, 428)
			_label(canvas, font, "阿凱：回到台中港了。還趕得上早餐吧？" if time < 2.48 else "阿凱，你還記得船上那些人嗎？", 667)
		return
	View.background(canvas, 7 if complete else 0, 0.73)
	var elapsed := time - credits_start
	if elapsed < CREDITS_LENGTH:
		var y := 287.0 - 155.0 * smoothstep(0, CREDITS_LENGTH, elapsed)
		_label(canvas, font, "中港直直挵", y, 44, GOLD)
		for line in ["有去無回", "阿豪　／　阿凱", "第 37 號車廂的乘客", "感謝遊玩"]:
			y += 83
			_label(canvas, font, line, y, 24)
		return
	if not show_stats:
		return
	_label(canvas, font, "真結局" if complete else "普通結局", 114, 28, GOLD)
	_label(canvas, font, "有去無回", 198, 58)
	var seconds := int(run_time)
	@warning_ignore("integer_division")
	var duration := "%02d:%02d:%02d" % [seconds / 3600, (seconds / 60) % 60, seconds % 60]
	var values := [duration, str(defeated), str(deaths), "$%d" % cash]
	for i in 4:
		var y := 314 + 65 * i
		_label(canvas, font, ["通關時間", "擊敗敵人", "死亡次數", "剩餘金錢"][i], y, 23, GOLD, 512)
		_label(canvas, font, values[i], y, 30, Color.WHITE, 758)
	_label(canvas, font, rating, 569, 21, GOLD)
	_label(canvas, font, "R", 628, 24, GOLD, 530)
	_label(canvas, font, "回開始選單", 628, 24, Color.WHITE, 665)


static func _farewell(canvas, font: Font, time: float) -> void:
	if time < 3.92:
		View.background(canvas, 1, 0.06)
		_pair(canvas, 320)
		var fade := smoothstep(1.84, 3.92, time)
		View.draw(canvas, "port_passenger", 2 if time < 1.84 else 8,
				Vector2(852, 595 - 38 * fade), -1, 0.95 * (1.0 - fade))
		_label(canvas, font, "名冊上，你們的名字都消失了。" if time < 1.84 else "天快亮了。回家吧！", 667)
	elif time < 6.68:
		View.background(canvas, 6, 0.06)
		_pair(canvas, 520)
		_label(canvas, font, "他們在台中舊站前醒來。", 667)
	else:
		View.background(canvas, 7, 0.06)
		_label(canvas, font, "300　臺中車站 A 月台　→　靜宜大學", 607)
		_label(canvas, font, "下一站，第二市場。　「我的菜頭粿要加蛋！」", 667)
