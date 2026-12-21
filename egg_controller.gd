extends RefCounted

const Textures = preload("res://district_textures.gd")
const OPTIONS := ["逢甲射氣球", "重看教學", "獎品收藏"]
static var NOTICE: Texture2D:
	get: return Textures.art("res://assets/fengchia/empty.png")
const NOTICE_REGION := Rect2(504, 4, 666, 116)
const REVEAL := 2.65
const SCENE_END := REVEAL + 4.0

var view := preload("res://egg_view.gd").new()
var cabinet := preload("res://egg_cabinet.gd").new()
var previous_book := {}
var greeting := ""
var scenes := []
var round_game := preload("res://egg_round.gd").new()
var stage := "list"
var cursor := 0
var elapsed := 0.0
var paused := false


func _enter(next: String) -> void:
	stage = next
	elapsed = 0.0
	cursor = 0
	paused = false


func pause_on_focus_loss(m) -> void:
	if stage not in ["list", "cabinet"] or (stage == "cabinet" and cabinet.detail and cabinet.replay):
		paused = true
		m.sound.set_paused(true)


func step(m, dt: float) -> bool:
	if stage == "cabinet":
		if cabinet.detail and cabinet.replay:
			if Input.is_action_just_pressed("back"):
				paused = false
				m.sound.set_paused(false)
			elif Input.is_action_just_pressed("pause_game"):
				paused = not paused
				m.sound.set_paused(paused)
			if paused:
				return false
		if cabinet.step(m, dt):
			_enter("list")
		return false
	if Input.is_action_just_pressed("back"):
		if stage != "list":
			_leave(m)
			return false
		m.sound.cue("menu_back")
		return true
	if stage != "list":
		if Input.is_action_just_pressed("pause_game"):
			paused = not paused
		m.sound.egg_music(round_game.streak, paused)
	if paused:
		return false
	var before := elapsed
	elapsed += dt
	var accept := Input.is_action_just_pressed("punch")
	match stage:
		"list":
			if _select(m, OPTIONS.size()) or not accept:
				return false
			m.sound.cue("menu_accept")
			if cursor == 2:
				cabinet.open(m, draw_scene)
				_enter("cabinet")
			elif cursor == 1 or not m.session.egg_book().taught:
				round_game.reset(true)
				_enter("tutorial")
			else:
				_countdown(m)
		"tutorial":
			if accept:
				_enter("practice")
		"countdown":
			if elapsed >= 3.0 - 0.000001:
				_enter("play")
			elif int(before) != int(elapsed):
				m.sound.cue("egg_tick")
		"practice", "play":
			_aim(m, dt, accept)
		"result":
			if before < result_at():
				if accept:
					elapsed = result_at()
			elif not _select(m, 2) and accept:
				if cursor == 0:
					_countdown(m)
				else:
					_leave(m)
	return false


func _leave(m) -> void:
	m.sound.egg_stop()
	m.sound.cue("menu_back")
	_enter("list")


func _select(m, size: int) -> bool:
	var move := int(Input.is_action_just_pressed("south")) - int(Input.is_action_just_pressed("north"))
	if stage == "result" and not move:
		move = int(Input.is_action_just_pressed("east")) - int(Input.is_action_just_pressed("west"))
	if move:
		cursor = posmod(cursor + move, size)
		m.sound.cue("menu_move")
	return move != 0


func _countdown(m) -> void:
	previous_book = m.session.egg_book()
	var previous_best: int = previous_book.best
	greeting = "大叔　準備好就來囉！"
	if previous_best == 480:
		greeting = "阿姨　神射手！你沒看到門口的牌子嗎？"
	elif previous_book.plays:
		greeting = "大叔　又來啦！這次能破 %d 分嗎？" % previous_best
	scenes = []
	round_game.reset()
	_enter("countdown")
	m.sound.egg_music(0)
	m.sound.cue("egg_tick")


func _aim(m, dt: float, fire: bool) -> void:
	var left := round_game.remaining
	var warning := round_game.warning
	var time := ceili(round_game.time_left)
	round_game.step(dt, Input.get_vector("west", "east", "north", "south"), fire)
	if round_game.remaining < left:
		m.sound.cue("egg_miss" if round_game.last_kind < 0 else "egg_%d" % round_game.last_kind)
		if round_game.done and not round_game.practice:
			scenes = m.session.egg_finish(round_game.score, round_game.streak == 10)
			_enter("result")
			if round_game.streak == 10:
				m.sound.cue("egg_perfect")
			elif round_game.score >= 180:
				m.sound.cue("egg_bear")
	elif warning == 0 and round_game.warning != 0:
		m.sound.cue("egg_warn")
	elif time <= 4 and ceili(round_game.time_left) < time:
		m.sound.cue("egg_tick")
	if round_game.practice and round_game.done and round_game.last_age >= round_game.FEEDBACK:
		m.session.egg_taught()
		_countdown(m)


func result_at() -> float:
	return REVEAL if scenes.is_empty() else SCENE_END


static func scene_lines(id: String) -> Array:
	match id:
		"max": return ["大叔　四百八十！阿姨，把牌子拿出來！", "阿姨　寫好啦！就掛這裡！"]
		"collection": return ["阿姨　連黃金熊熊都帶走啦！", "大叔　整攤獎品你都有了，還缺個袋子吧？"]
		"perfect": return ["大叔　十發全中！你有沒有眨眼啊？", "阿姨　我有眨一下，就少了三顆。"]
		"best": return ["阿姨　新紀錄！快把黑板擦一擦！", "大叔　粉筆先別收，他還想再玩啦！"]
	return []


static func draw_scene(m, id: String, time: float) -> void:
	const Art = preload("res://egg_view.gd")
	var menu = m.menu
	var second := time >= 2.0
	var screen := Rect2(0, 0, 1280, 720)
	m.draw_texture_rect(Art.PLATE, screen, false)
	m.draw_rect(screen, Color("120d2177"))
	for side in 2:
		var speaking := side == int(second) if id in ["max", "perfect"] else side != int(second)
		var sheet := Art.IDLE
		var frame := int(time * 3) % 4
		match id:
			"max", "perfect":
				sheet = Art.PERFECT if id == "max" else Art.NERVOUS
				frame = clampi(int((time - side * 0.32) * 3), 0, 3)
			"collection":
				sheet = Art.GOLDEN
				frame = mini(3, int(time * 2))
		var tint := Color.WHITE if speaking else Color("c8bbc4")
		m.draw_texture_rect_region(sheet, Rect2(936 if side else 2, 201, 342, 456),
			Rect2(frame * 384, side * 512, 384, 512), tint)
	var lines := scene_lines(id)
	menu._box(m, 326, 369, 628, 117, menu.GOLD if second else menu.AQUA)
	m._center(lines[int(second)], 440, 26, menu.PAPER)
	if id == "max" and second:
		var y := roundi(lerpf(-156.0, 201.0, smoothstep(2.0, 2.38, time)))
		m.draw_texture_rect_region(NOTICE, Rect2(307, y, 666, 116), NOTICE_REGION)
		m._center("禁止此人再來", y + 78, 54, Color("751908"))
	m.draw_rect(Rect2(0, 659, 1280, 61), menu.INK)
	m._center("J  或  Esc  回收藏櫃" if m.menu.egg.stage == "cabinet" else "J  跳過", 699, 22, menu.AQUA)


func draw(m) -> void:
	var menu = m.menu
	match stage:
		"list":
			m.draw_rect(Rect2(0, 0, 1280, 720), Color("07112799"))
			menu._box(m, 610, 124, 536, 440, menu.AQUA)
			menu._text(m, "台中彩蛋", 660, 210, 46, menu.GOLD)
			menu._text(m, "逢甲夜市    /    最佳成績  %d 分" % m.session.egg_book().best, 660, 268, 25, menu.AQUA)
			for i in OPTIONS.size():
				menu._choice(m, OPTIONS[i], 656, 320 + 64 * i, 444, i == cursor)
			menu._footer(m, "↑ ↓  選擇")
		"tutorial":
			view.draw(m, self)
			menu._box(m, 275, 130, 730, 492, menu.AQUA)
			m._center("逢甲射氣球", 193, 39, menu.GOLD)
			m._center("大叔　來喔！先練三發，不限時間。正式來十發！", 254, 25)
			m._center("阿姨　看兩邊的提示，特別的氣球只會飄過一次喔！", 296, 25)
			m._center("一般 10    珍奶 20    大腸包小腸 30    黃金雞排 50", 364, 25, menu.GOLD)
			m._center("連中 3、5、8 發起，每發多拿 5、10、20 分。", 413, 23)
			m._center("每發限時 8、6、5 秒，超時算沒中。全中再加 100 分！", 455, 23)
			m._center("方向鍵或 WASD 移動     J 射擊     P 暫停     M 靜音", 524, 23, menu.AQUA)
			m._center("J  開始練習          Esc  返回", 580, 26, menu.GOLD)
		"cabinet":
			cabinet.draw(m)
		_:
			view.draw(m, self)
			if stage == "result" and elapsed < REVEAL:
				m._center("J  跳過", 704, 22, menu.AQUA)
			elif stage == "result" and elapsed < result_at():
				draw_scene(m, scenes[0], elapsed - REVEAL)
	if paused:
		m.draw_rect(Rect2(0, 0, 1280, 720), Color("071127de"))
		m._center("暫停", 348, 48, menu.GOLD)
		var back := "回收藏櫃" if stage == "cabinet" else "回彩蛋列表"
		m._center("P  繼續      M  靜音      Esc  " + back, 409, 25)
