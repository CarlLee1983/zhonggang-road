extends SceneTree

const Station = preload("res://station.gd")
const Route = preload("res://route.gd")
const CHAPTER_STOPS := [
	["台中車站", "第一廣場", "綠川", "第二市場", "中華路夜市", "茄苳公園", "科博館前廣場", "科博館"],
	["廣三SOGO", "頂何厝", "市政府"],
	["新光三越", "大遠百", "秋紅谷"],
	["朝馬轉運站", "朝馬路口", "台中交流道"],
	["澄清醫院", "台中榮總", "東海大學"],
	["東海商圈", "都會公園", "大肚山"],
	["靜宜大學", "沙鹿老街", "梧棲"],
	["三井Outlet", "台中港入口", "海港倉庫", "貨櫃碼頭"],
]

var passed := 0
var failed := 0


func _initialize() -> void:
	_expect(Route.TITLES == [
		"舊城風雲", "不夜商圈", "七期暗潮", "朝馬暴走",
		"東海夜行", "大肚山之巔", "海線狂潮", "港口決戰",
	], "eight chapter titles in order")
	_expect(Route.STOPS.size() == 30, "30 stops")
	if Route.STOPS.size() == 30:
		_test_stops()
		_test_streets()
	print("Route: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _test_stops() -> void:
	var intro_types := ["fight", "fight", "rest", "boss", "fight", "rest", "fight", "boss"]
	var regular_types := ["fight", "rest", "boss"]
	var port_types := ["fight", "fight", "rest", "boss"]
	var lines := {}
	var bosses := {}
	var visited: Array[int] = []
	var stage := 0
	for chapter_index in range(CHAPTER_STOPS.size()):
		var names: Array = CHAPTER_STOPS[chapter_index]
		var types := regular_types
		if chapter_index == 0:
			types = intro_types
		elif chapter_index == CHAPTER_STOPS.size() - 1:
			types = port_types
		for stop_in_chapter in range(names.size()):
			if stage < 0 or stage >= Route.STOPS.size() or stage in visited:
				_expect(false, "every route stage is visited exactly once")
				return
			visited.append(stage)
			var stop: Dictionary = Route.STOPS[stage]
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
			stage = Route.next_stage(stage)
	_expect(visited == Route.ORDER, "the visited route follows the advertised order")
	_expect(stage == -1 and visited.back() == Route.FINAL_STAGE and Route.FINAL_STAGE == 27,
		"貨櫃碼頭 is the terminal stage")
	_expect(Route.next_stage(-1) == -1 and Route.next_stage(30) == -1, "unknown stages have no successor")
	_expect(Route.STOPS[28].name == "科博館前廣場" and Route.STOPS[28].music == "museum_plaza",
		"科博館前廣場 has a stable stage and dedicated score")
	_expect(Route.STOPS[29].name == "三井Outlet" and Route.STOPS[29].music == "outlet",
		"三井Outlet has a stable stage and dedicated score")
	_expect(Route.STOPS[3].boss == "六角霸主", "第二市場 retains 六角霸主")
	_expect(Route.STOPS[6].boss == "暴龍零號", "科博館 features 暴龍零號")
	_expect("救出阿凱" in Route.STOPS[Route.FINAL_STAGE].line, "the final story line resolves the search")


func _test_streets() -> void:
	var plaza := Station.new(28, 0)
	_expect(plaza.waves.size() == 3, "科博館前廣場 has three waves")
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
