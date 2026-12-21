extends RefCounted

const Textures = preload("res://district_textures.gd")
const Records = preload("res://egg_records.gd")
static var EMPTY: Texture2D:
	get: return Textures.art("res://assets/fengchia/empty.png")
static var KING: Texture2D:
	get: return Textures.art("res://assets/fengchia/300.png")
static var CROWN: Texture2D:
	get: return Textures.art("res://assets/fengchia/480.png")
const SCREEN := Rect2(0, 0, 1280, 720)
const SHELVES := [Rect2(170, 456, 200, 120), Rect2(405, 415, 198, 161),
	Rect2(633, 391, 200, 185), Rect2(875, 395, 224, 181), Rect2(460, 107, 360, 277)]
const SCENES := {"max": "逢甲神射手", "collection": "獎品全收集", "perfect": "十發全中", "best": "刷新紀錄"}
const NOTES := [
	"大叔說這顆最貴。阿豪算了一下，還真的。",
	"袋子明明裝得滿滿的，走到巷口只剩竹籤。",
	"吸到最後一顆珍珠，整條街都聽見了。",
	"回程搭公車，司機問熊熊有沒有悠遊卡。",
	"阿豪抱著牠逛夜市，沿路三個攤位問牠要不要加盟。",
]


var book: Dictionary
var draw_scene: Callable
var prize := 0
var scene := 0
var replay := false
var detail := false
var replay_time := 0.0


func open(m, render_scene: Callable) -> void:
	book = m.session.egg_book()
	draw_scene = render_scene
	prize = 0
	scene = 0
	replay = false
	detail = false


func step(m, dt: float) -> bool:
	if detail and replay:
		replay_time += dt
	var accept := Input.is_action_just_pressed("punch")
	if Input.is_action_just_pressed("back") or (detail and accept):
		m.sound.cue("menu_back")
		if not detail:
			return true
		detail = false
	elif not detail:
		var dx := int(Input.is_action_just_pressed("east")) - int(Input.is_action_just_pressed("west"))
		if Input.is_action_just_pressed("north") or Input.is_action_just_pressed("south"):
			if not book.scenes.is_empty():
				replay = not replay
				m.sound.cue("menu_move")
		elif dx:
			if replay:
				scene = posmod(scene + dx, book.scenes.size())
			else:
				prize = posmod(prize + dx, book.dates.size())
			m.sound.cue("menu_move")
		elif accept and (replay or book.dates[prize] != ""):
			if replay:
				replay_time = 0.0
			detail = true
			m.sound.cue("menu_accept")
	return false


func draw(m) -> void:
	if detail and replay:
		draw_scene.call(m, book.scenes[scene], replay_time)
		return
	var menu = m.menu
	if book.dates[4] == "":
		m.draw_texture_rect(EMPTY, SCREEN, false)
		menu._text(m, "逢甲獎品收藏", 505, 65, 45, Color("751908"))
		m._center("300 分拿黃金熊熊和夜市之王勳章", 212, 30, menu.GOLD)
		m._center("480 分加冕，獲得逢甲神射手徽章", 265, 25, menu.PAPER)
		# The three paintings share the same shelf layout.
		var scale := KING.get_size() / SCREEN.size
		for i in 4:
			if book.dates[i] != "":
				var shelf: Rect2 = SHELVES[i]
				m.draw_texture_rect_region(KING, shelf, Rect2(shelf.position * scale, shelf.size * scale))
	else:
		m.draw_texture_rect(CROWN if book.best == 480 else KING, SCREEN, false)
	_counter(m, 301, book.best)
	_counter(m, 645, book.plays)
	_counter(m, 991, book.perfect)
	if detail:
		_detail(m)
	elif replay:
		menu._box(m, 315, 260, 650, 155, menu.AQUA)
		m._center("對話回放    %d / %d" % [scene + 1, book.scenes.size()], 315, 25, menu.AQUA)
		m._center("←    %s    →" % SCENES[book.scenes[scene]], 378, 34, menu.GOLD)
	else:
		var shelf: Rect2 = SHELVES[prize]
		var name: String = Records.PRIZES[prize]
		if book.dates[prize] == "":
			name = "完成一局" if prize == 0 else "%d 分解鎖" % Records.RoundGame.PRIZE_SCORES[prize - 1]
		var x := roundi(shelf.get_center().x)
		m._label(name, Vector2(x - roundi(m.font.get_string_size(name, 0, -1, 24).x / 2), shelf.end.y - 6), 24, menu.GOLD)
	var hint := "← →  選擇      J  查看      Esc  返回"
	if not book.scenes.is_empty():
		hint += "      ↑ ↓  切換獎品與對話回放"
	if detail:
		hint = "J  或  Esc  回收藏櫃"
	m.draw_rect(Rect2(0, 691, 1280, 29), menu.PANEL)
	m._center(hint, 714, 20, menu.PAPER)


func _counter(m, x: int, value: int) -> void:
	var digits := "%03d" % value
	if digits.length() > 3:
		m.draw_rect(Rect2(x, 629, 120, 43), m.menu.INK)
		m.menu._text(m, digits, x + 4, 662, 32, m.menu.PAPER, 112)
		return
	for i in 3:
		var left := x + i * 41
		m.draw_rect(Rect2(left, 630, 37, 41), Color("201813"))
		m.menu._text(m, digits[i], left + 7, 666, 40, Color("ffe5bd"))


func _detail(m) -> void:
	var menu = m.menu
	m.draw_rect(SCREEN, Color("07112799"))
	menu._box(m, 182, 201, 916, 318, menu.GOLD)
	m._center(Records.PRIZES[prize], 277, 38, menu.GOLD)
	m._center("首次獲得    " + book.dates[prize], 331, 24, menu.AQUA)
	m._center(NOTES[prize], 398, 29)
	if prize == 4:
		var awards := "逢甲夜市之王勳章與匾額"
		if book.best == 480:
			awards += "    純金皇冠與逢甲神射手徽章"
		m._center(awards, 466, 24, menu.GOLD)
