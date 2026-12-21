extends RefCounted

const Combat = preload("res://combat.gd")
const Route = preload("res://route.gd")
const REVEAL := 0.16
const INK := Color("090d25")
const CREAM := Color("fff5ce")
const FACE := [CREAM, Color("ffe882"), Color("ffda52"), Color("ffcf40"),
	Color("ffb62e"), Color("ff9d28"), Color("ff8530"), Color("ff6532")]

# Seven columns per letter, eight rows. Each pair is the start and length of a stroke.
const LETTERS := {
	"C": ["15", "07", "0252", "02", "02", "0252", "07", "15"],
	"O": ["15", "07", "0252", "0252", "0252", "0252", "07", "15"],
	"N": ["0252", "0352", "0452", "07", "07", "0234", "0243", "0252"],
	"T": ["07", "07", "23", "23", "23", "23", "23", "23"],
	"I": ["07", "07", "23", "23", "23", "23", "07", "07"],
	"U": ["0252", "0252", "0252", "0252", "0252", "0252", "07", "15"],
	"E": ["07", "07", "02", "06", "06", "02", "07", "07"],
	"?": ["15", "07", "0252", "43", "33", "22", "", "22"],
}


static func _marquee(m, y: int, time: float) -> void:
	var title := "CONTINUE?"
	for layer in 3:
		for i in title.length():
			var rows: Array = LETTERS[title[i]]
			for row in rows.size():
				var strokes: String = rows[row]
				for j in range(0, strokes.length(), 2):
					var x := 278 + i * 80 + (7 - row) * 2 + int(strokes[j]) * 10
					var pixel := Rect2(x, y + row * 10, int(strokes[j + 1]) * 10, 10)
					match layer:
						0: m.draw_rect(pixel.grow_individual(5, 5, 5, 14), INK)
						1: m.draw_rect(pixel.grow_individual(0, 0, 0, 8), Color("b42b30"))
						2: m.draw_rect(pixel, FACE[row])
	for side: int in [-1, 1]:
		for i in 5:
			var bulb := Rect2(636 + side * (392 + i * 20), y + 38, 8, 8)
			m.draw_rect(bulb.grow(4), INK)
			m.draw_rect(bulb, CREAM if (int(time * 8) + i) % 5 < 2 else Color("dc6137"))


static func draw(m, game: Combat, time: float, rooms: Array) -> void:
	var reveal := smoothstep(REVEAL, 0.29, time)
	m.draw_rect(Rect2(0, 0, 1280, 720), Color(INK, 0.58 * reveal))
	_marquee(m, 92 - roundi(16 * (1.0 - reveal)), time)
	if time < 0.23:
		return
	m._center("R   確認後從台中車站重開本欄", 674, 21, Color("c2d3e7"))
	if not game.can_retry():
		return
	_primary(m, time)
	var target := destination(game, rooms)
	if game.is_assisted():
		target += "    /    援助中"
	m._center(target, 324, 30, CREAM)
	var back := return_label(game)
	var offer := game.can_accept_street_assistance() or game.can_accept_boss_assistance()
	if not back.is_empty() and offer:
		back += "        "
	if offer:
		back += "E   接受援助   /   滿血、減傷 15%"
	if not back.is_empty():
		m._center(back, 384, 25, m.MINT)


static func destination(game: Combat, rooms: Array) -> String:
	if game.ghost_room >= 0:
		return "幽靈船    /    " + rooms[game.ghost_room]
	var stop: String = Route.STOPS[game.stage].name
	if game.traffic != null:
		return stop + "    /    第一道車陣"
	if game.can_retry_boss():
		return stop + "    /    頭目戰"
	if game.station != null:
		return stop + "    /    第 %d 波" % (game.station.segment_wave + 1)
	return Route.STOPS[game.checkpoint_stage].name + "補給"


static func return_label(game: Combat) -> String:
	if not game.can_retry_boss():
		return ""
	if game.ghost_room >= 0:
		return "B   返回甲板"
	return "B   返回%s補給" % Route.STOPS[game.checkpoint_stage].name


static func _primary(m, time: float) -> void:
	var key := Rect2(548, 212, 62, 54)
	m.draw_rect(key.grow_individual(5, 5, 5, 12), INK)
	m.draw_rect(key.grow_individual(0, 0, 0, 7), Color("cb6821"))
	m.draw_rect(key, m.GOLD)
	m.draw_rect(Rect2(548, 212, 62, 5), CREAM)
	m.draw_string(m.font, Vector2(548, 255), "C", HORIZONTAL_ALIGNMENT_CENTER, 62, 43, INK)
	m._label("接關", Vector2(629, 260), 52, m.GOLD)
	for side: int in [-1, 1]:
		var x := 637 + side * (118 + roundi(4 * sin(time * 6)))
		for i in 4:
			m.draw_rect(Rect2(x + side * i * 5, 233 - i * 5, 12, 14 + i * 10), INK)
		for i in 4:
			m.draw_rect(Rect2(x + 3 + side * i * 5, 236 - i * 5, 6, 8 + i * 10), m.MINT)
