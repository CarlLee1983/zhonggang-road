extends RefCounted

const Records = preload("res://run_records.gd")
const Rating = preload("res://battle_rating.gd")
const Ending = preload("res://ending_view.gd")
const GhostEnding = preload("res://ghost_ending.gd")
const JOURNAL_PAGES := ["舊城風雲", "街頭拾遺", "小頭目圖鑑"]
const JOURNAL_ROWS := 8
const STAMP := 2.6
const REVEAL := 3.3
const Ghost = preload("res://ghost_view.gd")
const ENDINGS := {"port": "港口結局", "ghost": "幽靈船普通結局", "true": "真結局"}

const INK := Color("101831")
const PAPER := Color("fff5db")
const GOLD := Color("ffda52")
const AQUA := Color("68ffe0")
const MUTED := Color("b7cde1")
const PANEL := Color("111b36f7")
const CORAL := Color("ff6952")


var egg := preload("res://egg_controller.gd").new()
var stamped := false
var released := {"台中彩蛋": _open_egg}
var page := "title"
var journal_open := false
var journal_page := 0
var cursor := 0
var slot := 1
var clock := 0.0
var action := ""
var return_page := ""
var return_cursor := 0


func _open_egg() -> void:
	page = "egg"
	egg.cursor = 0


func step(main, dt: float) -> bool:
	clock += dt
	if Input.is_action_just_pressed("save_retry") and main.session.failed:
		main.session.retry()
	if page == "":
		if main.session.active == 0:
			return false
		slot = main.session.active
		var t := _results_time(main)
		if t < 0:
			stamped = false
		elif main.session.result.seen and t < REVEAL and Input.is_action_just_pressed("punch"):
			main.ending_time += REVEAL - t
			t = REVEAL
		if t >= STAMP and not stamped:
			main.sound.cue("menu_stamp")
			stamped = true
		if Input.is_action_just_pressed("retry"):
			main._reset_combat_input()
			if main.game.state == "won":
				main.show_title()
			else:
				_confirm("重新開始")
			main.sound.cue("menu_accept")
			return true
		if main.paused and Input.is_action_just_pressed("return_to_shop"):
			_confirm("返回開始選單")
			main.sound.cue("menu_accept")
			return true
		return false

	if page != "egg" and Input.is_action_just_pressed("back"):
		main.sound.cue("menu_back")
		_back(main)
		return true
	if Input.is_action_just_pressed("mute"):
		var data: Dictionary = main.current_settings()
		data.quiet = not data.quiet
		main.apply_settings(data)
	if page == "egg":
		if egg.step(main, dt):
			page = "title"
		return true
	var dx := int(Input.is_action_just_pressed("east")) - int(Input.is_action_just_pressed("west"))
	var dy := int(Input.is_action_just_pressed("south")) - int(Input.is_action_just_pressed("north"))
	if page == "records" and dx:
		journal_open = not journal_open
		main.sound.cue("menu_move")
	elif page == "records" and journal_open and dy:
		journal_page = posmod(journal_page + dy, JOURNAL_PAGES.size())
		main.sound.cue("menu_move")
	elif page == "slots" and dx:
		slot = 1 + posmod(slot - 1 + dx, 3)
		main.sound.cue("menu_move")
	elif page == "settings" and dx:
		_adjust(main, dx)
		main.sound.cue("menu_move")
	elif dy and page != "records" and page != "slots":
		cursor = posmod(cursor + dy, _items(main).size())
		main.sound.cue("menu_move")
	elif Input.is_action_just_pressed("punch"):
		main.sound.cue("menu_accept")
		_accept(main)
	return true


func _items(m) -> Array:
	match page:
		"title": return _title(m)
		"settings": return _settings(m)
		"file":
			var run: Dictionary = m.session.slots[slot - 1]
			if run.is_empty():
				return ["返回", "刪除存檔"]
			var items := ["重新開始", "刪除存檔", "返回"]
			if m.session.can_resume(slot):
				items.push_front("繼續遊戲")
			return items
		"confirm": return ["取消", action]
	return []


func _confirm(value: String) -> void:
	action = value
	return_page = page
	return_cursor = cursor
	page = "confirm"
	cursor = 0


func _back(m) -> void:
	match page:
		"confirm":
			page = return_page
			cursor = return_cursor
			if page == "":
				m.wait_for_release = true
		"file": page = "slots"
		"slots", "records", "settings":
			cursor = _title(m).find({"slots":"開始遊戲", "records":"破關紀錄", "settings":"設定"}[page])
			page = "title"


func _accept(m) -> void:
	if page == "slots":
		match m.session.statuses[slot - 1]:
			"future", "unreadable": return
			"empty": m.begin_slot(slot, false)
			_:
				page = "file"
				cursor = 0
		return
	if page == "records":
		_back(m)
		return
	if page == "settings":
		_adjust(m, 0)
		return
	var selected: String = _items(m)[cursor]
	if page == "title" and released.has(selected):
		if selected == "台中彩蛋" and m._wait_for_pack("egg", released[selected]):
			return
		released[selected].call()
		return
	match selected:
		"開始遊戲":
			slot = 1
			page = "slots"
		"繼續遊戲": m.begin_slot(m.session.latest() if page == "title" else slot, true)
		"破關紀錄":
			if not m.session.records.get("endings", {}).is_empty() and m._wait_for_pack("records", _accept.bind(m)):
				return
			journal_open = false
			journal_page = 0
			page = "records"
		"設定":
			page = "settings"
			cursor = 0
		"取消", "返回": _back(m)
		"重新開始", "刪除存檔", "返回開始選單":
			if page != "confirm":
				_confirm(selected)
			elif selected == "返回開始選單":
				m.show_title()
			elif selected == "重新開始":
				if not m.begin_slot(slot, false):
					cursor = 0
			elif m.session.erase(slot):
				page = "slots"
			else:
				cursor = 0


func _title(main) -> Array:
	var items := ["開始遊戲", "破關紀錄", "設定"]
	if main.session.latest() > 0:
		items.push_front("繼續遊戲")
	items.append_array(Records.available(main.session.records, released.keys()))
	return items


func _box(m, x: int, y: int, w: int, h: int, edge: Color) -> void:
	m.draw_rect(Rect2(x + 6, y + 8, w, h), Color("070e24bd"))
	m.draw_rect(Rect2(x, y, w, h), PANEL)
	m.draw_rect(Rect2(x, y, w, h), edge, false, 3)
	m.draw_rect(Rect2(x, y, w, 6), edge)


func _text(m, value: String, x: int, y: int, size := 24, color := PAPER, width := -1) -> void:
	while width > 0 and size > 12 and m.font.get_string_size(value, 0, -1, size).x > width:
		size -= 1
	m.draw_string(m.font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, width, size, color)


func _choice(m, value: String, x: int, y: int, w: int, selected: bool) -> void:
	if selected:
		m.draw_rect(Rect2(x, y, w, 46), GOLD)
		var tip := x + 12 + roundi(4 * sin(clock * 7))
		for i in 4:
			m.draw_rect(Rect2(tip + 4 * i, y + 9 + 4 * i, 4, 28 - 8 * i), INK)
	_text(m, value, x + 48, y + 32, 25, INK if selected else PAPER, w - 56)


func _duration(seconds: float) -> String:
	return "%02d:%02d:%02d" % [int(seconds / 3600), int(seconds / 60) % 60, int(seconds) % 60]


func draw(main) -> void:
	match page:
		"title": _draw_title(main)
		"egg": egg.draw(main)
		"slots": _draw_slots(main)
		"records": _draw_records(main)
		"settings":
			_draw_settings(main)
			_footer(main, "↑ ↓  選擇    ← →  調整")
		"file", "confirm": _draw_dialog(main)
		"":
			var t := _results_time(main)
			if t >= 0:
				_draw_results(main, t)
			elif main.paused and main.session.active > 0:
				main._center("B  返回開始選單", 676, 21, AQUA)
	if page in ["title", "slots", "file", "confirm"]:
		_footer(main, "← →  選擇" if page == "slots" else "↑ ↓  選擇")
	var message: String = main.session.warning
	if OS.has_feature("web") and not OS.is_userfs_persistent():
		message = "瀏覽器無法保存進度，離開本頁後存檔將消失。  " + message
	if message != "":
		if main.session.failed:
			message += "     F  重試" if OS.has_feature("web") else "     F / F5  重試"
		main.draw_rect(Rect2(0, 0, 1280, 40), INK)
		_text(main, message, 28, 28, 20, GOLD, 1224)


func _footer(m, hint: String) -> void:
	m.draw_rect(Rect2(0, 650, 1280, 70), INK)
	var action_hint := "      J / Esc  返回" if page == "records" else "      J  確認"
	if page not in ["title", "records"]:
		action_hint += "      Esc  返回"
	_text(m, hint + action_hint, 65, 694, 22, AQUA)
	if OS.has_feature("web"):
		_text(m, "清除瀏覽器資料可能遺失存檔", 888, 694, 20, MUTED)


func _draw_title(m) -> void:
	m.draw_rect(Ending.FRAME, Color("060f2c22"))
	var origin := Vector2(625, 207)
	var name := "中港直直挵"
	m.draw_string_outline(m.font, origin + Vector2(6, 12), name, 0, -1, 108, 22, INK)
	m.draw_string_outline(m.font, origin + Vector2(0, 6), name, 0, -1, 108, 12, CORAL)
	m.draw_string_outline(m.font, origin, name, 0, -1, 108, 9, INK)
	m.draw_string(m.font, origin, name, 0, -1, 108, GOLD)
	var items := _title(m)
	var height := 92 + 54 * items.size()
	var top := 602 - height
	_box(m, 705, top, 411, height, AQUA)
	_text(m, "TAICHUNG   /   台中車站", 745, top + 49, 21, AQUA)
	for i in items.size():
		_choice(m, items[i], 727, top + 72 + 54 * i, 367, cursor == i)


func _draw_slots(m) -> void:
	m.draw_rect(Ending.FRAME, Color("071127b2"))
	m._center("選擇存檔", 93, 44, GOLD)
	for i in 3:
		var x := 58 + 396 * i
		var y := 148 if slot != i + 1 else 132 + roundi(sin(clock * 4) * 3)
		var edge := GOLD if slot == i + 1 else MUTED
		_box(m, x, y, 372, 451, edge)
		_text(m, "FILE  0%d" % (i + 1), x + 25, y + 55, 32, edge)
		var run: Dictionary = m.session.slots[i]
		var status: String = m.session.statuses[i]
		if run.is_empty():
			var label: String = {"empty": "開始新遊戲", "future": "需要較新版本", "unreadable": "無法讀取"}.get(status, "存檔異常")
			_text(m, label, x + 102, y + 240, 28, edge if status == "empty" else CORAL)
			continue
		m.draw_texture_rect_region(m.SHEET, Rect2(x + 25, y + 85, 82, 82), Rect2(87, 7, 181, 181))
		_text(m, "第 %d 章" % run.chapter, x + 127, y + 115, 22, AQUA)
		_text(m, run.location, x + 127, y + 154, 26, PAPER, 222)
		var done: bool = not m.session.can_resume(i + 1)
		_text(m, ENDINGS[run.ending] if done else "進行中", x + 26, y + 212, 25, GOLD)
		_text(m, ("通關時間" if done else "遊玩時間") + "    " + _duration(run.seconds), x + 26, y + 258)
		_text(m, "$%d       線索  %d" % [run.cash, run.clues], x + 26, y + 299)
		if done:
			_text(m, "死亡  %d     評價  %s" % [run.deaths, Rating.GRADES[run.grade]], x + 26, y + 341)
		if run.assisted:
			_text(m, "曾使用援助", x + 215, y + 54, 20, AQUA)
		if status == "recovered":
			_text(m, "已回復至上次存檔", x + 26, y + 380, 19, GOLD)
		_text(m, run.date, x + 26, y + 419, 21, MUTED)


func _draw_dialog(m) -> void:
	if m.session.active == 0:
		_draw_slots(m)
	m.draw_rect(Ending.FRAME, Color("040923ac"))
	_box(m, 330, 158, 620, 404, GOLD)
	m._center("FILE  0%d" % slot, 227, 32, GOLD)
	var top := 270
	if page == "confirm":
		var hint := "將刪除本欄進度與備份，確定嗎？"
		if action == "返回開始選單":
			hint = "最近自動存檔  /  " + m.session.saved_location(slot)
		elif action == "重新開始":
			hint = "將取代本欄進度，從台中車站重新開始。"
		m._center(hint, 302, 23)
		top = 362
	var items := _items(m)
	for i in items.size():
		_choice(m, items[i], 433, top + 64 * i, 414, cursor == i)


func _settings(m) -> Array:
	var options: Array = m.VOLUME_LABELS.duplicate()
	options.append_array(["靜音", "畫面震動"])
	if DisplayServer.get_name() != "headless":
		options.append("全螢幕")
	options.append("恢復預設設定")
	return options


func _adjust(m, dx: int) -> void:
	var data: Dictionary = m.current_settings()
	if cursor < data.volumes.size():
		if dx == 0:
			return
		data.volumes[cursor] = clampi(data.volumes[cursor] + dx * 10, 0, 100)
	elif cursor == _settings(m).size() - 1:
		if dx != 0:
			return
		data = m.default_settings()
	else:
		var key: String = ["quiet", "shake", "fullscreen"][cursor - data.volumes.size()]
		data[key] = not data[key] if dx == 0 else dx > 0
	m.apply_settings(data)


func _draw_settings(m) -> void:
	m.draw_rect(Ending.FRAME, Color("0711279e"))
	_box(m, 291, 53, 698, 559, AQUA)
	m._center("設定", 123, 40, GOLD)
	var options := _settings(m)
	var data: Dictionary = m.current_settings()
	var values := [data.quiet, data.shake, data.fullscreen]
	for i in options.size():
		var y := 157 + 54 * i
		var ink := INK if cursor == i else AQUA
		_choice(m, options[i], 326, y, 628, i == cursor)
		if i < data.volumes.size():
			for step_index in 10:
				m.draw_rect(Rect2(589 + 24 * step_index, y + 15, 20, 18),
						ink if step_index * 10 < data.volumes[i] else Color(ink, 0.21))
			_text(m, "%d%%" % data.volumes[i], 852, y + 32, 23, ink)
		elif i < options.size() - 1:
			_text(m, "開" if values[i - 4] else "關", 876, y + 32, 24, ink)


func _draw_records(m) -> void:
	var book: Dictionary = m.session.records
	m.draw_rect(Ending.FRAME, Color("071127cc"))
	if journal_open:
		var found: Array = book.get("journal", [])
		_text(m, "中港路見聞錄", 68, 79, 42, GOLD)
		_text(m, "%s　%d / %d 頁" % [JOURNAL_PAGES[journal_page], journal_page + 1, JOURNAL_PAGES.size()],
			507, 75, 26, PAPER)
		_text(m, "已收錄　%d / %d" % [found.size(), Records.JOURNAL.size()], 960, 75, 26, AQUA)
		var y := 111
		var first := journal_page * JOURNAL_ROWS
		for entry: String in Records.JOURNAL.keys().slice(first, first + JOURNAL_ROWS):
			var info: Array = Records.JOURNAL[entry]
			var known := entry in found
			_box(m, 64, y, 1152, 58, AQUA if known else MUTED)
			_text(m, info[0], 88, y + 36, 20, AQUA if known else MUTED)
			_text(m, entry if known else "尚未收錄", 271, y + 38, 24, GOLD if known else MUTED)
			if known:
				_text(m, info[1], 489, y + 36, 20, PAPER, 704)
			y += 65
		_footer(m, "← →  破關紀錄      ↑ ↓  換頁")
		return
	_text(m, "破關紀錄", 68, 79, 42, GOLD)
	_text(m, "累計通關  %d  次" % book.get("total", 0), 962, 75, 26, AQUA)
	for i in 3:
		var key: String = ENDINGS.keys()[i]
		var x := 57 + i * 396
		var entry: Dictionary = book.get("endings", {}).get(key, {})
		_box(m, x, 108, 374, 358, MUTED if entry.is_empty() else GOLD)
		var frame := Rect2(x + 12, 121, 350, 166)
		if entry.is_empty():
			m.draw_rect(frame, Color("263752"))
			m.draw_texture_rect_region(m.SHEET, Rect2(x + 104, 121, 166, 166), Rect2(87, 7, 181, 181), INK)
			_text(m, "？？？", x + 134, 382, 36, MUTED)
			continue
		match key:
			"port": m.draw_texture_rect(Ending.HARBOR, frame, false)
			"ghost": m.draw_texture_rect_region(Ghost.SEA, frame, Rect2(3, 3, 830, 464))
			"true": m.draw_texture_rect_region(Ghost.END, frame, Rect2(839, 474, 830, 464))
		_text(m, ENDINGS[key], x + 22, 325, 26, GOLD)
		_text(m, "首次達成   " + entry.date.left(10), x + 22, 357, 20)
		_text(m, "最快通關   " + _duration(entry.seconds), x + 22, 387, 20)
		_text(m, "最低死亡   %d  次" % entry.deaths, x + 22, 417, 20)
		_text(m, "最近一次  /  " + ("曾使用援助" if entry.assisted else "未使用援助"), x + 22, 445, 18, AQUA)
	var available := Records.available(book, released.keys())
	var pending := []
	for reward in book.get("unlocks", []):
		if reward not in available:
			pending.append(reward)
	_text(m, "永久解鎖", 68, 517, 24, GOLD)
	_text(m, "  /  ".join(available) if available else "－", 222, 517, 22)
	if pending:
		_text(m, "已取得解鎖資格・敬請期待     " + "  /  ".join(pending), 68, 561, 22, AQUA)
	_text(m, "徽章", 68, 609, 24, GOLD)
	_text(m, "  /  ".join(book.get("badges", [])) if book.get("badges", []) else "－", 222, 609, 22)
	_footer(m, "← →  中港路見聞錄")


func _results_time(m) -> float:
	if m.session.active == 0 or m.game.state != "won":
		return -1.0
	var ending: String = m.session.slots[m.session.active - 1].ending
	if ending == "":
		return -1.0
	var start := Ending.SCORE_REVEAL if ending == "port" else GhostEnding.result_time(ending == "true")
	return m.ending_time - start


func _draw_results(m, t: float) -> void:
	var run: Dictionary = m.session.slots[m.session.active - 1]
	var result: Dictionary = m.session.result
	m.draw_rect(Ending.FRAME, Color("060d25ac"))
	_box(m, 68, 58, 1144, 546, AQUA)
	_text(m, ENDINGS[run.ending], 116, 133, 41, GOLD)
	_text(m, "曾使用援助" if run.assisted else "未使用援助", 432, 130, 21, MUTED)
	var values := [_duration(run.seconds), str(run.kills), str(run.deaths), "$%d" % run.cash]
	for i in 4:
		var p := smoothstep(i * 0.28, i * 0.28 + 0.18, t)
		if p == 0:
			break
		var y := 199 + 55 * i
		_text(m, ["通關時間", "擊敗敵人", "死亡次數", "剩餘金錢"][i], 121, y, 23, Color(MUTED, p))
		_text(m, values[i], 339 - roundi(30 * p), y, 30, Color(PAPER, p))
	_text(m, "章節", 683, 129, 24, AQUA)
	_text(m, "最高連擊", 844, 129, 24, AQUA)
	_text(m, "評級", 1039, 129, 24, AQUA)
	m.draw_rect(Rect2(662, 149, 461, 2), MUTED)
	for i in run.chapters.size():
		if t < 1.2 + i * 0.14:
			break
		var y: int = 187 + i * 41
		var chapter: Dictionary = run.chapters[i]
		_text(m, "第 %d 章" % (i + 1), 681, y, 23)
		_text(m, str(chapter.best), 874, y, 23)
		_text(m, Rating.GRADES[chapter.peak], 1042, y, 23, GOLD)
	if t >= STAMP:
		var scale := 1.0 + 0.36 * (1.0 - smoothstep(STAMP, STAMP + 0.2, t))
		m.draw_set_transform(Vector2(350, 475), -0.06, Vector2.ONE * scale)
		m.draw_rect(Rect2(-221, -60, 442, 120), CORAL, false, 6)
		_text(m, Rating.GRADES[run.grade], -196, 28, 72, GOLD)
		_text(m, "%d  分" % run.score, -5, -6, 28, GOLD)
		_text(m, Rating.TITLES[run.grade], -5, 36, 31)
		m.draw_set_transform(Vector2.ZERO)
	if t >= REVEAL and not result.notices.is_empty():
		_text(m, "新紀錄與解鎖    " + "  /  ".join(result.notices), 85, 655, 23, GOLD, 1120)
	var hint := "R  返回開始選單"
	if result.seen and t < REVEAL:
		hint = "J  顯示全部結果       " + hint
	m._center(hint, 699, 21, AQUA)
