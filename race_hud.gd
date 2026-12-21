extends RefCounted

const Textures = preload("res://district_textures.gd")
const Race = preload("res://race.gd")
static var START: Texture2D:
	get: return Textures.art("res://assets/race/start.png")
const INK := Color("#151428")
const CREAM := Color("#fff5d9")
const SUN := Color("#ffdc4b")
const MINT := Color("#75ffda")
const CYAN := Color("#72fbff")
const ORANGE := Color("#ff995c")
const RIDERS := [MINT, Color("#ff6954"), SUN, Color("#78c8ff")]


func draw(canvas: Node2D, font: Font, race: Race, paused: bool, album: bool) -> void:
	if album:
		_album(canvas, font)
	else:
		_rank_plate(canvas, font, 12, "名次", race.position, 4)
		_rank_plate(canvas, font, 772, "圈數", race.lap, 2)
		match race.mode:
			"ready":
				_ready(canvas, font)
			"count":
				_caption(canvas, font, str(clampi(ceili(race.count / 0.84), 1, 3)), 480, 143, 98, SUN)
				_controls(canvas, font, "彎中按住 Shift，冒火花就放開！")
			"race":
				_racing(canvas, font, race)
			"finish":
				_finish(canvas, font, race)
	if paused:
		canvas.draw_rect(Rect2(0, 0, 960, 540), Color("#130e25b0"))
		_plate(canvas, Rect2(257, 169, 446, 192), MINT)
		_caption(canvas, font, "暫停", 480, 228, 43, SUN)
		_caption(canvas, font, "P 或 Esc 繼續", 480, 277, 23)
		_caption(canvas, font, "繼續後按 B 回綠川", 480, 326, 18, MINT)


func _ready(canvas: Node2D, font: Font) -> void:
	_caption(canvas, font, "雙十路", 480, 79, 66, SUN)
	_caption(canvas, font, "輸 的 請 紅 茶", 480, 124, 26)
	_caption(canvas, font, "兩圈決勝負", 480, 157, 17, MINT)
	_controls(canvas, font, "按住 J 起跑")


func _controls(canvas: Node2D, font: Font, prompt: String) -> void:
	_plate(canvas, Rect2(251, 447, 458, 54), SUN)
	_caption(canvas, font, prompt, 480, 482, 24, SUN)
	canvas.draw_rect(Rect2(0, 507, 960, 33), INK)
	_caption(canvas, font, "← → 或 A D 轉向　 J 油門　 K 煞車　 Shift 甩尾　 空白鍵 紅茶　 P 暫停　 M 靜音　 V 減少動態　 B 回綠川", 480, 529, 14)


func _racing(canvas: Node2D, font: Font, race: Race) -> void:
	var p := race.p
	var distance := float(p.s)
	_progress(canvas, font, race)
	_navigation(canvas, font, distance)
	_caption(canvas, font, "B 回綠川", 860, 93, 16)
	if race.life > 0 and not race.notice.is_empty():
		_caption(canvas, font, race.notice, 480, 119, 23, race.notice_color)

	var speed := float(p.v)
	var boost_color := SUN if p.turbo > 0 else MINT
	_plate(canvas, Rect2(12, 457, 197, 62), boost_color)
	_caption(canvas, font, str(roundi(speed * 3.6)), 78, 501, 42, SUN if p.turbo > 0 else CREAM)
	_caption(canvas, font, "km/h", 149, 501, 20)
	for i in range(15):
		var color := (SUN if i > 10 else MINT) if speed > Race.V * 1.4 * float(i) / 15.0 else INK
		canvas.draw_rect(Rect2(26 + i * 11, 524, 9, 6), color)

	var tea := clampi(int(p.tea), 0, 2)
	_plate(canvas, Rect2(711, 469, 221, 47), SUN if tea == 2 else CREAM)
	_caption(canvas, font, ["過彎攢紅茶", "紅茶　半杯", "空白鍵　衝！"][tea], 797, 500, 18, SUN if tea == 2 else CREAM)
	_cup(canvas, tea)

	if p.drift:
		var charge := float(p.charge)
		var charged := charge >= 0.46
		var color := SUN if charge >= 1.06 else (CYAN if charged else CREAM)
		_caption(canvas, font, "放開 Shift 衝！" if charged else "甩尾蓄力", 480, 504, 22, color)
		canvas.draw_rect(Rect2(401, 520, 158, 9), INK)
		canvas.draw_rect(Rect2(404, 522, 152 * minf(charge / 1.06, 1.0), 5), color)
	elif speed < 3.0 and race.clock > 1.0:
		_caption(canvas, font, "按住 J 催油", 480, 507, 20)


func _progress(canvas: Node2D, font: Font, race: Race) -> void:
	canvas.draw_rect(Rect2(261, 9, 438, 5), INK)
	canvas.draw_rect(Rect2(263, 10, 434, 2), Color("#b09fba"))
	canvas.draw_rect(Rect2(479, 7, 2, 9), CREAM)
	for bot in race.bots:
		if bot.s < Race.L * 2.0:
			var marker := Vector2(_progress_x(float(bot.s)), 11)
			canvas.draw_circle(marker, 4.5, INK)
			canvas.draw_circle(marker, 2.5, RIDERS[int(bot.id)])
	var x := _progress_x(float(race.p.s))
	_poly(canvas, [x - 8, 4, x + 8, 4, x, 19], INK)
	_poly(canvas, [x - 5, 6, x + 5, 6, x, 16], MINT)
	_caption(canvas, font, Race.zone(race.p.s), 350, 38, 21, MINT)
	_caption(canvas, font, _time_str(race.clock), 609, 38, 24)


func _navigation(canvas: Node2D, font: Font, distance: float) -> void:
	var arc := Race.next_arc(distance)
	var entry := maxf(0.0, float(arc[0]))
	var remaining := Race.L * 2.0 - distance
	var show_turn := entry < minf(100.0, remaining)
	var turning := entry < 1.0
	var direction := 1 if float(arc[2]) > 0.0 else -1
	var turn := "右彎" if direction > 0 else "左彎"
	var turn_label := "直路"
	if show_turn:
		turn_label = turn if turning else "%s　%d 公尺" % [turn, ceili(entry)]
	elif remaining <= 100.0:
		turn_label = "終點　%d 公尺" % ceili(remaining)
	_plate(canvas, Rect2(259, 51, 208, 38), SUN if show_turn else MINT)
	if show_turn:
		_chevrons(canvas, 286, 70, direction, SUN)
	_caption(canvas, font, turn_label, 376 if show_turn else 363, 77, 17)

	var nearest: Array = []
	var gap := 110.0
	for hazard in Race.HAZARDS:
		var ahead := fposmod(float(hazard[0]) - distance, Race.L)
		if ahead < gap and distance + ahead < Race.L * 2.0:
			nearest = hazard
			gap = ahead
	if nearest.is_empty():
		return
	var lane := float(nearest[1])
	var side := "左側" if lane < -0.24 else ("右側" if lane > 0.24 else "中央")
	var names := {"cone": "施工錐", "cart": "行李車", "stall": "攤車"}
	var color := ORANGE if gap <= 36.0 else SUN
	_plate(canvas, Rect2(470, 51, 231, 38), color)
	_caption(canvas, font, "▲", 490, 77, 15, color)
	_caption(canvas, font, "%s%s　%d 公尺" % [side, names[nearest[2]], ceili(gap)], 588, 77, 17, color)


func _finish(canvas: Node2D, font: Font, race: Race) -> void:
	canvas.draw_rect(Rect2(0, 0, 960, 540), Color("#130e2585"))
	_plate(canvas, Rect2(211, 104, 538, 254), MINT)
	var won := race.position == 1
	_caption(canvas, font, "第一名！紅茶他請！" if won else "第 %d 名" % race.position, 480, 162, 37, SUN)
	var result := _time_str(race.clock)
	if not won:
		result += "　落後冠軍 %s 秒" % _gap_label(race.finish_gap)
	_caption(canvas, font, result, 480, 207, 25)
	_caption(canvas, font, "甩尾加速 %d 次　紅茶衝刺 %d 次" % [race.stats.turbo, race.stats.tea], 480, 246, 18, MINT)
	_finish_comparison(canvas, font, race)
	var options := "E 看紀念底片　 C 重賽　 B 回綠川" if won else "C 重賽　 B 回綠川"
	_caption(canvas, font, options, 480, 335, 19)


func _finish_comparison(canvas: Node2D, font: Font, race: Race) -> void:
	var player := float(race.p.s)
	var closest: Dictionary = {}
	var gap := 8.0
	for bot in race.bots:
		var distance := absf(float(bot.s) - player)
		if distance < gap:
			gap = distance
			closest = bot
	if closest.is_empty():
		return

	# Right is the racing direction. The checkered stripe is the finish plane.
	var line_x := 395.0
	var front_x := line_x + (float(closest.s) - player) * 7.0
	for row in range(4):
		for col in range(2):
			canvas.draw_rect(Rect2(line_x - 3 + col * 3, 264 + row * 7, 3, 7), CREAM if (col + row) % 2 == 0 else Color("#52516a"))
	_poly(canvas, [line_x - 16, 267, line_x - 5, 267, line_x, 271, line_x - 5, 275, line_x - 16, 275], MINT)
	_poly(canvas, [front_x - 16, 283, front_x - 5, 283, front_x, 287, front_x - 5, 291, front_x - 16, 291], RIDERS[int(closest.id)])
	_caption(canvas, font, "前輪相差 %s 公尺" % _gap_label(gap), 552, 286, 16)


func _album(canvas: Node2D, font: Font) -> void:
	canvas.draw_rect(Rect2(0, 0, 960, 540), INK)
	canvas.draw_rect(Rect2(119, 24, 722, 469), CREAM)
	canvas.draw_rect(Rect2(132, 36, 696, 403), Color("#231c2b"))
	var aspect := float(START.get_width()) / float(START.get_height())
	var height := minf(392.0, 684.0 / aspect)
	var size := Vector2(height * aspect, height)
	canvas.draw_texture_rect(START, Rect2(Vector2(480, 237) - size * 0.5, size), false)
	_caption(canvas, font, "一九九五　雙十路起跑紀念", 480, 462, 18, INK, 0)
	_caption(canvas, font, "阿豪：阿凱的吊飾，怎麼掛在他車上？", 480, 484, 16, INK, 0)
	_caption(canvas, font, "E 或 B 回綠川　 C 重賽", 480, 524, 19, MINT)


func _rank_plate(canvas: Node2D, font: Font, x: float, title: String, value: int, total: int) -> void:
	_plate(canvas, Rect2(x, 11, 176, 61), MINT)
	_caption(canvas, font, title, x + 48, 50, 22)
	_caption(canvas, font, str(value), x + 102, 56, 43, SUN)
	_caption(canvas, font, "/ %d" % total, x + 139, 53, 20)


func _cup(canvas: Node2D, tea: int) -> void:
	var origin := Vector2(902, 474)
	_poly(canvas, [-9, -30, 6, -63, 16, -61, 0, -28], INK, origin)
	_poly(canvas, [-4, -30, 9, -60, 13, -59, 0, -28], Color("#f95538"), origin)
	_poly(canvas, [-29, -32, 29, -32, 20, 36, -20, 36], INK, origin)
	_poly(canvas, [-25, -29, 25, -29, 17, 32, -17, 32], CREAM, origin)
	if tea > 0:
		var fill_y := 27.0 - tea * 26.0
		var fill_width := 14.0 + tea * 3.0
		_poly(canvas, [-fill_width, fill_y, fill_width, fill_y, 14, 28, -14, 28], Color("#e36519"), origin)
		canvas.draw_rect(Rect2(origin + Vector2(-fill_width, fill_y), Vector2(fill_width * 2, 4)), Color("#ffbe42"))
		for i in range(tea * 4):
			canvas.draw_rect(Rect2(origin + Vector2(-12 + i * 13 % 23, 20 - 6 * i), Vector2(5, 4)), Color("#ffe387"))
	canvas.draw_rect(Rect2(origin + Vector2(-30, -34), Vector2(60, 9)), INK)
	canvas.draw_rect(Rect2(origin + Vector2(-27, -32), Vector2(54, 5)), SUN if tea == 2 else CREAM)


func _chevrons(canvas: Node2D, x: float, y: float, dir: int, color: Color) -> void:
	for i in [-1, 1]:
		_poly(canvas, [-8 * dir, -8, 0, -8, 8 * dir, 0, 0, 8, -8 * dir, 8, 0, 0], color, Vector2(x + i * 6, y))


func _plate(canvas: Node2D, rect: Rect2, color: Color) -> void:
	var w := rect.size.x
	var h := rect.size.y
	_poly(canvas, [13, 0, w, 0, w - 13, h, 0, h], INK, rect.position)
	_poly(canvas, [14, 3, w - 5, 3, w - 6, 6, 13, 6], color, rect.position)
	_poly(canvas, [5, h - 6, w - 16, h - 6, w - 17, h - 3, 4, h - 3], color, rect.position)


func _poly(canvas: Node2D, coords: Array, color: Color, origin := Vector2.ZERO) -> void:
	var corners := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		corners.append(origin + Vector2(coords[i], coords[i + 1]))
	canvas.draw_colored_polygon(corners, color)


func _caption(canvas: Node2D, font: Font, value: String, x: float, y: float, size: int, color := CREAM, outline := 4) -> void:
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pos := Vector2(roundf(x - width * 0.5), y)
	if outline > 0:
		canvas.draw_string_outline(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, INK)
	canvas.draw_string(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _progress_x(distance: float) -> float:
	return 263.0 + 434.0 * clampf(distance / (Race.L * 2.0), 0.0, 1.0)


func _gap_label(gap: float) -> String:
	return "不到 0.01" if gap > 0.0 and gap < 0.01 else "%.2f" % gap


func _time_str(seconds: float) -> String:
	var centiseconds := roundi(seconds * 100)
	@warning_ignore("integer_division")
	return "%d:%02d.%02d" % [centiseconds / 6000, (centiseconds / 100) % 60, centiseconds % 100]
