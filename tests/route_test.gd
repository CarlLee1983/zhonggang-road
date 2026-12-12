extends SceneTree

const Station = preload("res://station.gd")
const Route = preload("res://route.gd")
const CHAPTER_STOPS := [
	["台中車站", "第一廣場", "綠川", "第二市場", "中華路夜市", "茄苳公園", "科博館"],
	["廣三SOGO", "頂何厝", "市政府"],
	["新光三越", "大遠百", "秋紅谷"],
	["朝馬轉運站", "朝馬路口", "台中交流道"],
	["澄清醫院", "台中榮總", "東海大學"],
	["東海商圈", "都會公園", "大肚山"],
	["靜宜大學", "沙鹿老街", "梧棲"],
	["台中港入口", "海港倉庫", "貨櫃碼頭"],
]

var passed := 0
var failed := 0


func _initialize() -> void:
	_expect(Route.TITLES == [
		"舊城風雲", "不夜商圈", "七期暗潮", "朝馬暴走",
		"東海夜行", "大肚山之巔", "海線狂潮", "港口決戰",
	], "eight chapter titles in order")
	_expect(Route.STOPS.size() == 28, "28 stops")
	if Route.STOPS.size() == 28:
		_test_stops()
		_test_streets()
	print("Route: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _test_stops() -> void:
	var intro_types := ["fight", "fight", "rest", "boss", "fight", "rest", "boss"]
	var chapter_types := ["fight", "rest", "boss"]
	var lines := {}
	var bosses := {}
	var stop_index := 0
	for chapter_index in range(CHAPTER_STOPS.size()):
		var names: Array = CHAPTER_STOPS[chapter_index]
		var types: Array = intro_types if chapter_index == 0 else chapter_types
		for stop_in_chapter in range(names.size()):
			var stop: Dictionary = Route.STOPS[stop_index]
			var name: String = names[stop_in_chapter]
			var type: String = types[stop_in_chapter]
			_expect(stop.get("name") == name and stop.get("chapter") == chapter_index + 1
				and stop.get("number") == stop_in_chapter + 1 and stop.get("type") == type,
				"%s has the correct route metadata" % name)

			var line: String = stop.get("line", "")
			_expect(not line.is_empty() and line.length() <= 22 and not lines.has(line),
				"%s has a unique story line of up to 22 characters" % name)
			lines[line] = true

			var boss: String = stop.get("boss", "")
			if type == "boss":
				_expect(not boss.is_empty() and not bosses.has(boss),
					"%s has a unique boss name" % name)
				bosses[boss] = true
			else:
				_expect(stop.get("boss") == "", "%s has an empty boss name" % name)
			stop_index += 1
	_expect(Route.STOPS[3].boss == "六角霸主", "第二市場 retains 六角霸主")
	_expect(Route.STOPS[6].boss == "暴龍零號", "科博館 features 暴龍零號")
	_expect("救出阿凱" in Route.STOPS[27].line, "the final story line resolves the search")


func _test_streets() -> void:
	for index in Route.STOPS.size():
		var stop: Dictionary = Route.STOPS[index]
		_expect(Station.is_street(index) == (stop.type == "fight"), "%s uses the scrolling street only for street fights" % stop.name)
		if stop.type == "fight" and stop.chapter >= 3 and Station.is_street(index):
			var station := Station.new(index, 0)
			var reroll := Station.new(index, 15)
			_expect(station.waves[0] == reroll.waves[0] and station.waves != reroll.waves,
				"%s preserves its solo introduction and rerolls reinforcement groups" % stop.name)
			var count := 4 if stop.chapter <= 5 else 5
			_expect(station.waves.size() == count, "%s has %d waves" % [stop.name, count])
			for wave in count:
				station.clear_wave()
			_expect(station.forward_limit() == 3180.0, "%s exit is 2880 px past the entrance" % stop.name)


func _expect(condition: bool, description: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error(description)
