extends RefCounted

const Textures = preload("res://district_textures.gd")
static var PLATE: Texture2D:
	get: return Textures.art("res://assets/fengchia/plate.png")
static var SHEET: Texture2D:
	get: return Textures.art("res://assets/fengchia/sheet.png")
static var BURSTS: Texture2D:
	get: return Textures.art("res://assets/fengchia/bursts.png")
static var IDLE: Texture2D:
	get: return Textures.art("res://assets/fengchia/couple-v1.png")
static var NERVOUS: Texture2D:
	get: return Textures.art("res://assets/fengchia/nervous.png")
static var GOLDEN: Texture2D:
	get: return Textures.art("res://assets/fengchia/golden.png")
static var MISS: Texture2D:
	get: return Textures.art("res://assets/fengchia/miss.png")
static var PERFECT: Texture2D:
	get: return Textures.art("res://assets/fengchia/perfect.png")
const SCREEN := Rect2(0, 0, 1280, 720)
const BOARD := Rect2(297, 192, 690, 320)
const CREAM := Color("ffedbc")
const GOLD := Color("ffce56")
const MINT := Color("79f6e9")

var glow := GradientTexture2D.new()


func _init() -> void:
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1, 0.5)
	glow.width = 172
	glow.height = 172
	glow.gradient = Gradient.new()
	glow.gradient.colors = PackedColorArray([Color("fffbe4"), Color("ff8e0000")])
	glow.gradient.add_point(0.23, Color("ffdf56"))


func _text(m, value: String, x: float, y: float, size: int, color := CREAM, outline := false) -> void:
	var width: float = m.font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pos := Vector2(x - width / 2, y + size * 0.36).round()
	if outline:
		m._label(value, pos, size, color)
	else:
		m.draw_string(m.font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _panel(m, rect: Rect2) -> void:
	m.draw_rect(rect, Color("130e19"))
	m.draw_rect(rect.grow(-3), Color("e6a84d"), false, 3)


func _digits(m, value: int, center: int, count: int) -> void:
	var digits := str(value).pad_zeros(count)
	for i in count:
		var x := center + (2 * i - count + 1) * 25
		m.draw_rect(Rect2(x - 23, 602, 46, 60), Color("322825"))
		_text(m, digits[i], x, 635, 49)
		m.draw_rect(Rect2(x - 23, 631, 46, 2), Color("0d080c99"))


# Clip the source as well as the destination when a target enters or leaves the booth.
func _sprite(m, texture: Texture2D, pos: Vector2, size: float, src: Rect2) -> void:
	var dest := Rect2(pos - Vector2.ONE * size / 2, Vector2.ONE * size)
	var visible := dest.intersection(BOARD)
	if visible.has_area():
		src.position += (visible.position - dest.position) * src.size / size
		src.size *= visible.size / size
		m.draw_texture_rect_region(texture, visible, src)


func _target(m, pos: Vector2, kind: int, color: int, frame: int) -> void:
	if kind == 0:
		_sprite(m, BURSTS, pos + Vector2.DOWN, 114, Rect2(frame * 312, color * 312, 312, 312))
		return
	if kind == 3 and frame < 2:
		_sprite(m, glow, pos, 172, Rect2(Vector2.ZERO, glow.get_size()))
	_sprite(m, SHEET, pos, 124, Rect2(frame * 312, kind * 312, 312, 312))


func _confetti(m, age: float) -> void:
	const PALETTE := [Color("ffc431"), Color("fa4942"), Color("4cfdf4"), Color("fffbc7")]
	for i in 94:
		var pos := Vector2(i * 149 % 1280 + 25 * sin(i + 4 * age), age * (325 + i % 8 * 22) - i * 73 % 580)
		m.draw_set_transform(pos, i + 6 * age)
		m.draw_rect(Rect2(-4, -2, 9, 5), PALETTE[i % 4])
	m.draw_set_transform(Vector2.ZERO)


func _board(m, game, age: float, elapsed: float) -> void:
	var perfect: bool = game.streak == 10
	var burst_time: float = 0.62 if perfect else game.FEEDBACK
	for target in game.targets:
		if (game.done or age < game.FEEDBACK) and game.last_kind >= 0 and target.pos == game.last_pos:
			if age < burst_time:
				var frame := 1 if age < burst_time * 0.21 else (2 if age < burst_time * 0.58 else 3)
				_target(m, target.pos, target.kind, target.color, frame)
		else:
			_target(m, target.pos, target.kind, target.get("color", 0), 0)
	if not game.done and age >= game.FEEDBACK:
		m.draw_arc(game.aim, 17, 0, TAU, 48, Color("140b14"), 7, true)
		m.draw_arc(game.aim, 17, 0, TAU, 48, Color.WHITE, 3, true)
		m.draw_rect(Rect2(game.aim - Vector2(2, 2), Vector2(4, 4)), Color.WHITE)
	for side in 2:
		var warning: bool = game.warning == 2 * side - 1
		for i in 6:
			var lit := warning and int(elapsed * 10) % 2 == 0
			if not game.warning and game.streak >= 5:
				lit = (int(elapsed * 8) + i + side) % 3 == 0
			if lit:
				var radius := 44 if warning else 26
				var pos := Vector2(1008 if side else 277, 220 + i * 59.5)
				m.draw_texture_rect(glow, Rect2(pos - Vector2.ONE * radius, Vector2.ONE * radius * 2), false)


func _couple(m, game, age: float, elapsed: float) -> void:
	for side in 2:
		var sheet: Texture2D = IDLE
		var frame := int(elapsed * 3) % 4
		if game.streak >= 5:
			sheet = NERVOUS
			frame = (2 if game.streak >= 8 else 0) + int(elapsed * 1.5) % 2
		var reaction := age - 0.1 * side
		if reaction >= 0 and (reaction < 1.45 or game.streak == 10):
			if game.streak == 10:
				sheet = PERFECT
				frame = 0 if reaction < 0.22 else (1 if reaction < 0.44 else (2 if reaction < 1.06 else 3))
			elif game.last_kind == -1 or game.last_kind == 3:
				sheet = MISS if game.last_kind == -1 else GOLDEN
				frame = mini(3, int(reaction * 4))
		m.draw_texture_rect_region(sheet, Rect2(1006 if side else -4, 286, 278, 371),
			Rect2(frame * 384, side * 512, 384, 512))
	m.draw_texture_rect_region(PLATE, Rect2(0, 645, 1280, 75), Rect2(0, 843, PLATE.get_width(), PLATE.get_height() - 843))


func _counter(m, game, age: float) -> void:
	var score: int = game.score
	if game.streak == 10:
		if age < 0.65:
			score -= game.last_bonus
		if age < 1.55:
			score -= 100
	_digits(m, game.remaining, 517, 2)
	_digits(m, score, 728, 3)
	_panel(m, Rect2(293, 565, 122, 64))
	_panel(m, Rect2(865, 565, 121, 64))
	var clock := "%.1f 秒" % game.time_left
	if game.practice:
		clock = "練習"
	elif game.done:
		clock = "全中" if game.streak == 10 else "結算"
	_text(m, clock, 354, 598, 26, MINT)
	_text(m, "%d 連擊" % game.streak, 925, 598, 25, GOLD)


func _slash(m, x: float, y: float, w: float, h: float, color: Color) -> void:
	var slant := Vector2(-h * 0.34, h)
	var a := Vector2(x, y) - slant * 0.5
	var b := a + Vector2(w, 0)
	m.draw_colored_polygon(PackedVector2Array([a, b, b + slant, a + slant]), color)


func _hit_sign(m, game, age: float) -> void:
	var perfect: bool = game.streak == 10
	if age >= (2.65 if perfect else 0.82):
		return
	var points: int = [10, 20, 30, 50][game.last_kind]
	var ink := Color("100f28")
	var pink := Color("ff3276")
	var acid := Color("d6ff38")
	var ice := Color("49fff0")
	var accent := acid if game.last_kind == 3 else ice
	if age < game.FEEDBACK:
		var t: float = age / game.FEEDBACK
		var pos: Vector2 = game.last_pos
		var rise := 1.0 - pow(1.0 - t, 3)
		var size := roundi((58 if game.last_kind == 3 else 48) * (0.7 + 0.3 * rise + 0.34 * sin(PI * minf(t * 1.6, 1.0))))
		var value := "命中！" if game.practice else "+%d" % points
		for i in 9:
			var v := Vector2.RIGHT.rotated(i * TAU / 9 + 0.24)
			var tip := pos + v * (34 + rise * (51 + i % 3 * 14))
			m.draw_line(tip, tip - v * (1 - t) * 26, accent if i % 2 else Color.WHITE, 4)
		m.draw_set_transform(pos + Vector2(0, 13 - 46 * rise), -0.12)
		_text(m, value, 2, 5, size, pink, true)
		_text(m, value, 0, 0, size, accent, true)
		m.draw_set_transform(Vector2.ZERO)
	var time := age - 0.055
	var end := 0.82
	var title: String = ["氣球", "珍奶", "大腸包小腸", "黃金雞排"][game.last_kind]
	var prize := "+%d" % points
	var combo: bool = not perfect and game.last_bonus > 0
	if game.practice:
		title = "命中！"
		prize = ""
	elif perfect and age >= 1.55:
		title = "十發全中"
		prize = "+100"
		time = age - 1.55
		end = 2.65
	elif perfect and age >= 0.65:
		title = "十連擊"
		prize = "+20"
		time = age - 0.65
		end = 1.55
	elif perfect:
		end = 0.65
	if time < 0:
		return
	var pop := minf(time / 0.135, 1.0)
	var out := 1.0 - clampf((end - age) / 0.105, 0, 1)
	var slide := -78 * pow(1 - pop, 3) + 74 * out * out
	var scale := (0.82 + 0.18 * pop + 0.15 * sin(PI * pop)) * (1 - out * out)
	var big := perfect and age >= 1.55
	var size := 40 if big else 30
	var tw: float = m.font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var width := tw + (140 if big else (42 if game.practice else 112))
	var left := -(width + (185 if combo else 0)) * 0.5
	var right := left + width
	m.draw_set_transform(Vector2(640 + slide, 531), -0.035, Vector2.ONE * scale)
	_slash(m, left - 5, 5, width, 52, pink)
	_slash(m, left, 0, width, 54, ink)
	_slash(m, left - 14, -2, 7, 48, accent)
	_slash(m, left - 24, 5, 4, 34, Color.WHITE)
	_text(m, title, left + 20 + tw * 0.5, -2, size, Color.WHITE)
	if not game.practice:
		_text(m, prize, right - (61 if big else 47), -2, 44 if big else 38, accent)
	if combo and time >= 0.065:
		var snap := minf((time - 0.065) / 0.105, 1.0)
		var x := right + 5 + 28 * pow(1 - snap, 3)
		var y := -3 - 6 * sin(PI * snap)
		_slash(m, x + 3, y + 5, 180, 56, ink)
		_slash(m, x, y, 180, 56, acid if game.streak >= 5 else ice)
		_text(m, "%d 連擊" % game.streak, x + 55, y - 2, 27, ink)
		_text(m, "+%d" % game.last_bonus, x + 136, y - 3, 36, ink)
	m.draw_set_transform(Vector2.ZERO)


func _feedback(m, game, age: float) -> void:
	var perfect: bool = game.streak == 10
	var lines := []
	var side: int = game.speaker
	var last_shot: bool = not game.practice and game.remaining == 1 and age >= game.FEEDBACK
	if perfect and age < 2.65:
		side = int(age > 1.2)
		lines = [["老婆，收攤啦！", "十發全中，哪有可能！"], ["明天你自己去批貨！", "快把熊熊抱下來！"]]
	elif last_shot and game.warning:
		lines = [["最後一發囉！", "剩一發，穩住喔！"], ["最後一發，看燈喔！", "最後一發，別急！"]]
	elif last_shot and age < game.FEEDBACK + game.WARNING_TIME + 1.0:
		side = 1 - side
		lines = [["雞排來囉！", "金色的飛出來啦！"], ["雞排趁熱喔！", "金雞排，手腳快！"]]
	elif age < 1.45:
		if game.last_kind == -1:
			lines = [["少年仔，目睭有張開無？", "差一點就中了啦！"], ["你麥擱笑人家啦！", "慢慢來，別急啦！"]]
		elif game.last_kind == 3:
			lines = [["夭壽喔！", "我的雞排啊！"], ["你不是說他打不到？", "這麼快也打得到！"]]
		elif game.streak == 5:
			lines = [["這個有練過喔！", "連五發，真厲害！"], ["熊熊先收起來！", "五發都中，水喔！"]]
	if lines:
		# Keep the choice fixed through redraws, including pause and slow motion.
		var variant := hash([game.last_pos, game.remaining, game.speaker]) % 2
		_text(m, lines[side][variant], 1117 if side else 150, 249, 23, CREAM, true)
	if game.last_kind >= 0:
		_hit_sign(m, game, age)
	elif age < game.FEEDBACK:
		var timeout: bool = not game.practice and game.time_left <= 0.000001
		_text(m, "超時！" if timeout else "沒中！", 640, 536 - 18 * age, 26, GOLD, true)


func _result(m, e, game) -> void:
	var tier: int = game.tier(game.score)
	var prize: String = preload("res://egg_records.gd").PRIZES[tier]
	var title := "逢甲夜市之王" if tier == 4 else prize
	if game.score == 480:
		title = "逢甲神射手"
	var record := "新紀錄" if game.score > e.previous_book.best else "本局成績"
	if game.score == 480:
		record = "滿分紀錄"
	var bonus := 100 if game.streak == 10 else 0
	_panel(m, Rect2(307, 196, 666, 320))
	_text(m, "十 發 全 中" if bonus else "挑 戰 結 果", 640, 242, 38, GOLD)
	_text(m, "氣球  %d     ＋     連擊  %d     ＋     全中  %d" % [game.base_score, game.combo_score, bonus], 640, 303, 25)
	_text(m, str(game.score), 640, 380, 93, Color("ffe270"))
	_text(m, record + "　★　" + title, 640, 466, 31, MINT)
	var unlocked := PackedStringArray()
	for i in tier + 1:
		if e.previous_book.dates[i].is_empty():
			unlocked.append(preload("res://egg_records.gd").PRIZES[i])
	var reward := "獲得　" + prize if unlocked.is_empty() else "新收藏　" + "、".join(unlocked)
	_text(m, reward, 640, 538, 21, GOLD, true)
	_text(m, "← → 選擇  J 確認", 640, 696, 20, MINT, true)
	for i in 2:
		var value := "再玩一次" if i == 0 else "回彩蛋列表"
		_text(m, (">  " if e.cursor == i else "") + value, 398 + i * 464, 696, 23, GOLD if e.cursor == i else CREAM, true)


func draw(m, e) -> void:
	var game = e.round_game
	var result: bool = e.stage == "result"
	var age: float = e.elapsed if result else game.last_age
	var flash: bool = game.last_kind == 3 and age < 0.15
	if flash and m.shake_enabled:
		m.draw_set_transform(Vector2(roundf(sin(age * 140) * 4), roundf(cos(age * 100) * 2)))
	m.draw_texture_rect(PLATE, SCREEN, false)
	_board(m, game, age, e.elapsed)
	_couple(m, game, age, e.elapsed)
	m.draw_set_transform(Vector2.ZERO)
	if e.stage == "tutorial":
		return
	if flash:
		m.draw_rect(SCREEN, Color(1, 0.9, 0.5, 0.35 * (1 - age / 0.15)))
	_counter(m, game, age)
	_feedback(m, game, age)
	if result:
		if game.streak == 10 and age >= 0.4 and age < 4.2:
			_confetti(m, age - 0.4)
		if age >= e.result_at():
			_result(m, e, game)
		return
	if e.stage == "countdown":
		_text(m, e.greeting, 640, 268, 32, CREAM, true)
		_text(m, str(3 - int(e.elapsed)), 640, 367, 96, GOLD, true)
	m._center("方向鍵 / WASD  移動     J  射擊     M  靜音     P  暫停     Esc  離開", 704, 20, CREAM)
