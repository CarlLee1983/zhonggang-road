extends SceneTree

const Station = preload("res://station.gd")
const Route = preload("res://route.gd")
const CHAPTER_STOPS := [
	["台中車站", "第一廣場", "綠川", "第二市場", "中華路夜市", "茄苳公園", "科博館前廣場", "科博館"],
	["廣三SOGO", "頂何厝", "市政府"],
	["新光三越", "大遠百", "秋紅谷"],
	["朝馬第零月台", "朝馬路口", "台中交流道"],
	["澄清醫院", "台中榮總", "女鬼橋", "東海大學"],
	["東海商圈", "都會公園", "大肚山"],
	["靜宜大學", "沙鹿老街", "梧棲"],
	["三井Outlet", "台中港入口", "海港倉庫", "貨櫃碼頭"],
]

const STREET_TOTALS := {0: 35, 1: 35, 4: 36, 7: 8, 10: 14, 13: 14, 16: 14, 19: 21, 22: 20, 25: 21, 28: 35, 29: 20, 30: 1}
const REAR_TOTALS := {0: 4, 1: 2, 4: 3, 7: 1, 10: 1, 13: 1, 16: 1, 19: 2, 22: 1, 25: 2, 28: 1, 29: 1}

# Total arrivals per wave include the rear fighter and any delayed support.
const DISTRICT_COUNTS := {
	7: [1, 3, 3, 3, 3, 4, 3, 4, 4, 3, 6, 2],
	10: [1, 3, 3, 3, 3, 4, 3, 4, 3, 4, 4, 6, 1],
	13: [1, 4, 4, 4, 4, 4, 5, 4, 4, 3, 4, 5, 7, 1],
	16: [1, 4, 4, 4, 4, 4, 5, 4, 4, 4, 4, 5, 7, 2],
	19: [1, 4, 4, 4, 4, 4, 4, 5, 4, 4, 5, 4, 5, 8, 1],
	22: [1, 4, 4, 4, 4, 4, 4, 5, 4, 5, 4, 5, 4, 8, 3],
	29: [1, 4, 4, 4, 4, 5, 4, 4, 4, 5, 4, 4, 5, 8, 1],
	25: [1, 4, 4, 4, 4, 5, 4, 4, 4, 5, 4, 4, 5, 8, 1],
}
# First, middle, final wave pay and guaranteed income including the elite and clear.
const DISTRICT_PAY := {
	7: [60, 20, 25, 455], 10: [70, 25, 18, 533],
	13: [65, 23, 22, 533], 16: [65, 23, 22, 533],
	19: [70, 27, 20, 611], 22: [70, 27, 20, 611],
	29: [70, 26, 18, 546], 25: [70, 27, 20, 611],
}
# Opening kind and attack, elite wave and role, guardian attack.
const DISTRICT_ROLES := {
	7: [[Station.LOADER_KIND, "loader"], 5, [Station.ELITE_KIND, "loader"], "captain"],
	10: [[Station.PATROL_KIND, "patrol"], 9, [2, "handbag"], "boutique"],
	13: [[Station.TOW_KIND, "tow"], 10, [2, "dash"], "conductor"],
	16: [[Station.GURNEY_KIND, "gurney"], 10, [Station.KIOSK_KIND, "paper"], "nurse"],
	19: [[Station.COURIER_KIND, "courier"], 15, [Station.JELLY_KIND, "jelly"], "jelly"],
	22: [[Station.BROADCAST_KIND, "broadcast"], 13, [Station.GUARDIAN_KIND, "melee"], "chief"],
	29: [[2, "shopper"], 11, [Station.PASSENGER_KIND, "dive"], "shopper_king"],
	25: [[Station.CONTAINER_KIND, "container"], 11, [Station.SON_KIND, "flying_kick"], "foreman"],
}
# One-based wave, roll mask, last front fighter with the bit clear or set.
const FRONT_CHOICES := {
	7: [2, 2, [2, "heavy"], [1, "dash"]],
	10: [2, 2, [1, "dash"], [1, "skater"]],
	13: [3, 4, [2, "heavy"], [1, "dash"]],
	16: [2, 2, [2, "heavy"], [1, "dash"]],
	19: [4, 8, [1, "dash"], [2, "heavy"]],
	22: [4, 8, [2, "heavy"], [1, "melee"]],
	29: [4, 8, [1, "melee"], [1, "skater"]],
	25: [4, 8, [1, "dash"], [2, "heavy"]],
}
# Rear arrival waves in order, then the last rear fighter for each roll.
const REAR_CHOICES := {
	7: [[3, 6, 8, 11], 4, "dash", "melee"],
	10: [[4, 6, 8, 11, 12], 8, "dash", "skater"],
	13: [[2, 5, 7, 9, 12, 13], 1, "dash", "melee"],
	16: [[3, 5, 7, 9, 12, 13], 1, "melee", "dash"],
	19: [[3, 6, 8, 10, 12, 14], 2, "dash", "melee"],
	22: [[3, 6, 8, 10, 12, 14], 2, "dash", "melee"],
	29: [[3, 6, 8, 10, 13, 14], 2, "skater", "dash"],
	25: [[2, 6, 8, 10, 13, 14], 2, "dash", "melee"],
}

var passed := 0
var failed := 0


func _initialize() -> void:
	_expect(Route.TITLES == [
		"舊城風雲", "不夜商圈", "七期暗潮", "朝馬暴走",
		"東海夜行", "大肚山之巔", "海線狂潮", "港口決戰",
	], "eight chapter titles in order")
	_expect(Route.STOPS.size() == 31, "31 stops")
	if Route.STOPS.size() == 31:
		_test_stops()
		_test_streets()
		_test_landmark_encounters()
	print("Route: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _test_stops() -> void:
	_expect("37" in Route.STOPS[29].line and "名冊" in Route.STOPS[29].get("clear_line", ""), "the extra cabin reveals the manifest")
	_expect(Route.STOPS[21].boss == "大肚山風神" and "船影" in Route.STOPS[21].line, "Dadu wind god reveals the ship")
	var ticket: String = Route.STOPS[13].get("clear_line", "")
	_expect("幽靈末班車司機" in ticket and "朝馬單程車票" in ticket, "the ghost driver hands over the one-way ticket")
	_expect(Route.STOPS[15].boss == "中港路大塞獸", "the interchange traffic forms the chapter boss")
	_expect(Route.STOPS[12].boss == "黑天鵝王", "Maple Garden introduces the black swan")
	_expect(Route.STOPS[9].boss == "七期超跑少爺", "City Hall opens with the heir")
	_expect(Route.next_stage(17) == 30 and Route.next_stage(30) == 18 and Route.next_stage(18) == 19,
		"女鬼橋 sits between the veterans hospital and the university without renumbering later stops")
	_expect("零號診間" in Route.STOPS[16].line and "午夜" in Route.STOPS[16].line, "midnight summons to room zero")
	_expect(Route.STOPS[18].boss == "東海乳牛學長" and "東海商圈" in Route.STOPS[18].line, "the senior points toward the shopping district")
	_expect(Route.STOPS[30].get("music") == "bridge", "女鬼橋 has its own night score")
	_expect("女鬼橋" in Route.STOPS[16].get("clear_line", "") and "東海大學" in Route.STOPS[30].get("clear_line", ""),
		"the hospital and bridge lead to the next encounter")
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
		elif chapter_index == 4:
			types = ["fight", "rest", "fight", "boss"]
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
	_expect(visited == [0, 1, 2, 3, 4, 5, 28, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15,
		16, 17, 30, 18, 19, 20, 21, 22, 23, 24, 29, 25, 26, 27], "stable route IDs in travel order")
	_expect(visited == Route.ORDER, "the visited route follows the advertised order")
	_expect(stage == -1 and visited.back() == Route.FINAL_STAGE and Route.FINAL_STAGE == 27,
		"貨櫃碼頭 is the terminal stage")
	_expect(Route.next_stage(-1) == -1 and Route.next_stage(31) == -1, "unknown stages have no successor")
	_expect(Route.STOPS[28].name == "科博館前廣場" and Route.STOPS[28].music == "museum_plaza",
		"科博館前廣場 has a stable stage and dedicated score")
	_expect(Route.STOPS[29].name == "三井Outlet" and Route.STOPS[29].music == "outlet",
		"三井Outlet has a stable stage and dedicated score")
	_expect(Route.STOPS[3].boss == "六角霸主", "第二市場 retains 六角霸主")
	_expect(Route.STOPS[6].boss == "暴龍零號", "科博館 features 暴龍零號")
	_expect("救出阿凱" in Route.STOPS[Route.FINAL_STAGE].line, "the final story line resolves the search")


func _test_streets() -> void:
	for index in Route.STOPS.size():
		var stop: Dictionary = Route.STOPS[index]
		_expect(Station.is_street(index) == (stop.type == "fight"), "%s uses the scrolling street only for street fights" % stop.name)
		if stop.type != "fight" or not Station.is_street(index):
			continue
		var station := Station.new(index, 0)
		var count := 5 if stop.chapter <= 2 else (6 if stop.chapter <= 5 else 8)
		var limit := 5 if stop.chapter == 1 else 2
		if Station.is_district(index):
			count = DISTRICT_COUNTS[index].size()
			limit = DISTRICT_COUNTS[index][-2]
		elif stop.chapter == 1:
			count = 12
		elif index == Route.BRIDGE_STAGE:
			count = 1
		_expect(station.waves.size() == count, "%s has %d waves" % [stop.name, count])
		_expect(station.attack_limit == 1 and station.enemy_limit == limit, "%s limits simultaneous pressure" % stop.name)
		var reroll := Station.new(index, 15)
		_expect(station.waves[0].foes.size() == 1 and station.waves[0] == reroll.waves[0],
			"%s preserves its solo introduction on every run" % stop.name)
		if index == Route.BRIDGE_STAGE:
			_expect(station.waves[0].foes[0][2] == Station.GHOST_KIND, "女鬼學姊 waits alone on the bridge")
		elif index != 0:
			_expect(station.waves != reroll.waves, "%s rerolls its reinforcements between runs" % stop.name)
		if Station.is_district(index):
			for roll in 16:
				_test_district(Station.new(index, roll), roll)
		else:
			for lineup in [station, reroll]:
				_test_street_roster(lineup, stop.name)
		var exit := 2220.0 if stop.chapter <= 2 else 3180.0
		if Station.is_district(index):
			exit = {12: 13100.0, 13: 14200.0, 14: 15300.0, 15: 16400.0}[count]
		elif stop.chapter == 1:
			exit = 13100.0
		_test_street_boundaries(station, stop.name, 1440.0 if index == Route.BRIDGE_STAGE else exit)


func _test_street_roster(station: Station, name: String) -> void:
	var total := 0
	var rears := 0
	var elites := 0
	for wave: Dictionary in station.waves:
		var rear := int(wave.has("rear"))
		var count: int = wave.foes.size() + rear
		_expect(not wave.foes.is_empty() and count <= (5 if Route.STOPS[station.stage].chapter == 1 else 3), "%s keeps encounters small at %s" % [name, wave.landmark])
		total += count
		rears += rear
		for foe: Array in wave.foes:
			if foe.size() > 4 and foe[4]:
				elites += 1
	if Route.STOPS[station.stage].chapter == 1:
		_expect(elites == 1, "%s includes one elite with a share of the clear reward" % name)
	_expect(total == STREET_TOTALS[station.stage], "%s has the expanded street roster" % name)
	_expect(rears == REAR_TOTALS.get(station.stage, 0), "%s retains its rear arrivals" % name)


func _test_district(station: Station, roll: int) -> void:
	var stop := station.stage
	var waves := station.waves
	var label := "%d roll %d" % [stop, roll]
	var roles: Array = DISTRICT_ROLES[stop]
	var pay: Array = DISTRICT_PAY[stop]
	var rear: Array = REAR_CHOICES[stop]
	var front: Array = FRONT_CHOICES[stop]
	var counts := []
	var rear_waves := []
	var elites := []
	var guardians := []
	var cash := 0
	for i in waves.size():
		var wave: Dictionary = waves[i]
		_expect(not wave.foes.is_empty(), "%s wave %d has a front fighter" % [label, i + 1])
		var arrivals: Array = wave.foes.duplicate()
		if wave.has("rear"):
			rear_waves.append(i + 1)
			arrivals.append(wave.rear)
		counts.append(arrivals.size())
		for spawn: Array in arrivals:
			if spawn.size() > 4 and spawn[4]:
				elites.append([i + 1, _role(spawn)])
				cash += 50
			if spawn.size() > 6 and spawn[6]:
				guardians.append([i + 1, _role(spawn)])
		var amount := Station.wave_cash(stop, i + 1)
		_expect(amount == pay[0 if i == 0 else (2 if i == waves.size() - 1 else 1)],
			"%s wave %d base pay" % [label, i + 1])
		cash += amount
	_expect(counts == DISTRICT_COUNTS[stop], "%s includes each scheduled arrival" % label)
	_expect(rear_waves == rear[0], "%s has rear support at the expected landmarks" % label)
	if counts != DISTRICT_COUNTS[stop] or rear_waves != rear[0]:
		return
	_expect(waves.back().get("delays", []) == {7: [6.0], 16: [6.0], 22: [6.0, 0.6]}.get(stop, []),
		"%s queues only its scheduled guardian support" % label)
	_expect(_role(waves[0].foes[0]) == roles[0], "%s opens with its local fighter" % label)
	_expect(_role(waves[front[0] - 1].foes.back()) == front[2 if roll & front[1] == 0 else 3],
		"%s varies the early front fighter" % label)
	_expect(_role(waves[-2].rear) == [1, rear[2 if roll & rear[1] == 0 else 3]],
		"%s varies the last rear fighter" % label)
	_expect(elites == [[roles[1], roles[2]]], "%s retains one story elite" % label)
	var guardian := [Station.JELLY_KIND if stop == 19 else 2, roles[3]]
	_expect(guardians == [[waves.size(), guardian]] and waves.back().get("guardian", false)
		and _role(waves.back().foes[0]) == guardian, "%s ends with its guardian in front" % label)
	_expect(cash + 120 - Station.segment_advance_at(stop, waves.size()) == pay[3],
		"%s pays the guaranteed total after the advance" % label)
	match stop:
		7:
			_expect(_role(waves[3].foes[0]) == [Station.SPEAKER_KIND, "pulse"]
				and _role(waves[8].foes.back()) == ([Station.LOADER_KIND, "loader"] if roll & 1 == 0 else [1, "melee"]),
				"%s record shop and underground exit" % label)
			_expect(waves[9].get("midnight", false) and waves[9].foes[0][5] == "queen"
				and waves[9].foes[1][5] == "mannequin", "%s midnight duo" % label)
		10:
			_expect(_role(waves[4].foes[0]) == [1, "pounce"] and _role(waves[8].foes[1]) == [2, "shoulder"]
				and _role(waves[8].foes.back()) == ([2, "heavy"] if roll & 1 == 0 else [Station.LOADER_KIND, "loader"]),
				"%s boutique reinforcements" % label)
			_expect(waves[4].foes[0][5] == "pom" and waves[8].foes[0][5] == "madam"
				and waves[8].foes[1][5] == "guard", "%s boutique escort" % label)
		13:
			_expect(waves[9].get("coach", false) and waves[9].foes[2][5] == "ghost_driver"
				and waves.back().landmark == "第零月台", "%s driver precedes platform zero" % label)
		16:
			_expect(_role(waves[9].foes.back()) == ([Station.LOADER_KIND, "loader"] if roll & 2 == 0 else [1, "melee"]),
				"%s registration escort" % label)
			_expect(waves[9].landmark == "零號診間" and waves[9].foes[0][2] == Station.KIOSK_KIND,
				"%s registration kiosk opens room zero" % label)
		19:
			_expect(waves[1].landmark == "餐館街" and _role(waves[1].foes[0]) == [Station.PEARL_KIND, "pearl"],
				"%s pearl machine at the restaurants" % label)
		22:
			_expect(_role(waves[12].foes.back()) == ([Station.TOW_KIND, "tow"] if roll & 1 == 0 else [Station.COURIER_KIND, "courier"]),
				"%s library escort" % label)
			_expect(waves[12].landmark == "蓋夏圖書館" and waves[12].foes[0][2] == Station.GUARDIAN_KIND,
				"%s library guard" % label)
		29:
			_expect(_role(waves[10].foes.back()) == ([1, "skater"] if roll & 4 == 0 else [Station.PATROL_KIND, "patrol"]),
				"%s carriage escort" % label)
			_expect(waves[10].landmark == "第37號車廂" and waves[10].get("cargo") == "cart"
				and waves[10].foes[0][2] == Station.PASSENGER_KIND, "%s passenger with luggage" % label)
		25:
			_expect(_role(waves[1].foes[0]) == [Station.CART_KIND, "melee"]
				and _role(waves[10].foes.back()) == ([Station.STALL_KIND, "stall"] if roll & 4 == 0 else [Station.TOW_KIND, "tow"]),
				"%s cart and port escort" % label)
			_expect(waves[10].landmark == "港區車道" and waves[10].foes[0][2] == Station.SON_KIND,
				"%s flying kick at the port" % label)


func _role(spawn: Array) -> Array:
	return [spawn[2], spawn[3]]


func _test_street_boundaries(station: Station, name: String, exit: float) -> void:
	var previous_landmark := Station.START_X
	var lineup: Array = station.waves.duplicate(true)
	_expect(station.waves[0].at == 760.0, "%s starts its first encounter at 760 px" % name)
	for wave: Dictionary in station.waves:
		_expect(wave.at - previous_landmark >= 110.0 and wave.at < exit - 70.0,
			"%s keeps separate landmarks at %s" % [name, wave.landmark])
		_expect(not station.arrive(wave.at - 1.0) and station.arrive(wave.at),
			"%s starts its encounter on reaching %s" % [name, wave.landmark])
		var left := Station.camera_target(wave.at, station.world_right)
		if Station.has_segments(station.stage) and station.cleared == station.waves.size() - 2 and wave.has("rear"):
			left = wave.at - 450.0 - Station.EDGE_MARGIN
		if Station.is_district(station.stage) and wave.has("rear"):
			_expect(station.rear_pending and station.rear_from_left(wave.at)
				and wave.at - station.hero_left() >= 450.0, "%s leaves room behind at %s" % [name, wave.landmark])
		var segmented: bool = Route.STOPS[station.stage].chapter == 1 or Station.is_district(station.stage)
		if segmented and station.cleared < station.waves.size() - 2:
			_expect(not station.arena_locked and station.hero_left() == Station.START_X and station.forward_limit() > wave.at,
				"the station allows free movement before the finale")
		else:
			_expect(station.arena_locked and station.hero_left() == left + 70 and station.forward_limit() == left + 1210,
				"%s uses the visible street at %s" % [name, wave.landmark])
		for spawn: Array in wave.foes:
			if Station.is_district(station.stage):
				var gap := 600.0 if spawn[3] in ["loader", "pearl"] else 350.0
				_expect(spawn[0].x - wave.at >= gap, "%s keeps front clearance at %s" % [name, wave.landmark])
			_expect(spawn[0].x > wave.at and spawn[0].x <= left + Station.VIEW_WIDTH - 60.0,
				"%s front arrivals start within the visible street at %s" % [name, wave.landmark])
		station.clear_wave()
		_expect(not station.arrive(exit), "%s shows GO before another encounter" % name)
		station.tick(0.5, wave.at, wave.at)
		previous_landmark = wave.at
	_expect(station.forward_limit() == exit, "%s opens its exit after the last wave" % name)
	station.restart()
	_expect(station.cleared == 0 and station.waves == lineup, "%s repeats the same encounters on retry" % name)


func _test_landmark_encounters() -> void:
	var entrance := Station.new(0, 0).waves
	_expect(entrance[0].foes[0][2] == 1, "台中車站 opens with a solo goon")
	_expect(entrance[1].foes.size() == 3 and entrance[1].foes[0][2] == Station.CART_KIND
		and entrance[8].foes[0][5] == "driver" and entrance[8].foes[1][2] == Station.CART_KIND
		and entrance.back().porter, "the cart returns with the driver before the porter finale")
	for stop in [1, 4, 28]:
		# Waves two and four vary the roster. Later rear reinforcements also vary independently.
		for roll in 16:
			var street := Station.new(stop, roll)
			var counts := []
			for wave: Dictionary in street.waves:
				counts.append(wave.foes.size() + int(wave.has("rear")))
			_expect(counts == [1, 3, 3, 3, 3, 3, 3, 4, 4 if stop == 4 else 3, 3, 5, 1],
				"street %d roll %d keeps all twelve encounters" % [stop, roll])
			_expect(street.waves.size() == 12 and street.waves[4].foes[1][4]
				and street.waves.back().get("guardian", false), "wave five elite and separate guardian at %d" % stop)
	for roll in [0, 2, 4, 6]:
		var plaza := Station.new(1, roll).waves
		_expect(plaza.size() == 12 and plaza[10].foes[1][3] == "kingpin", "the kingpin guards the footbridge before the finale")
		_expect(plaza[1].foes.back()[3] == ("heavy" if roll & 2 == 0 else "dash")
			and plaza[3].foes.back()[3] == ("melee" if roll & 4 == 0 else "dash"),
			"plaza roll %d varies the arcade and side entrance" % roll)
		var museum := Station.new(28, roll).waves
		_expect(museum[1].foes.back()[3] == ("melee" if roll & 2 == 0 else "dash")
			and museum[3].foes.back()[2] == (1 if roll & 4 == 0 else 2),
			"museum roll %d varies the path and corridor" % roll)
		var roles := {}
		for wave: Dictionary in plaza:
			for spawn: Array in wave.foes:
				roles[[spawn[2], spawn[3]]] = true
		for role in [[1, "dash"], [1, "melee"], [2, "heavy"], [2, "dash"]]:
			_expect(roles.has(role), "plaza roll %d includes night roster slot %s" % [roll, role])
	_expect(Station.new(4, 0).waves[1].has("rear"), "中華路夜市 introduces rear arrivals in the second wave")
	for roll in [0, 2, 4, 6]:
		var night := Station.new(4, roll).waves
		_expect(night[1].rear[3] == ("dash" if roll & 2 == 0 else "melee"),
			"market roll %d varies the rear attacker" % roll)
		var legacy := {}
		for wave: Dictionary in night:
			var arrivals: Array = wave.foes.duplicate()
			if wave.has("rear"):
				arrivals.append(wave.rear)
			for spawn: Array in arrivals:
				if spawn.size() < 6:
					legacy[[spawn[2], spawn[3]]] = true
		for role in [[Station.STALL_KIND, "stall"], [1, "dash"], [2, "heavy"], [1, "melee"], [2, "melee"]]:
			_expect(legacy.has(role), "night market roll %d preserves %s" % [roll, role])
	if not Station.is_district(7):
		_expect(Station.new(7, 0).waves[1].foes[0][2] == Station.ELITE_KIND, "廣三SOGO opens its second wave with an elite loader")
	if not Station.is_district(16):
		for roll in range(8):
			var finale: Dictionary = Station.new(16, roll).waves.back()
			_expect(finale.landmark == "零號診間" and finale.foes[0][2] == Station.KIOSK_KIND,
				"the registration kiosk opens room zero for hospital roll %d" % roll)
	if not Station.is_district(19):
		var food_lane: Dictionary = Station.new(19, 0).waves[1]
		_expect(food_lane.landmark == "餐館街" and food_lane.foes[0][2] == Station.PEARL_KIND,
			"東海商圈 introduces the pearl machine at 餐館街")
	if not Station.is_district(13):
		var platform: Dictionary = Station.new(13, 0).waves.back()
		var driver: Array = platform.foes.back()
		_expect(platform.landmark == "第零月台" and driver.size() >= 6 and driver[4] and driver[5] == "ghost_driver",
			"the elite ghost driver closes the final wave at platform zero")
	for stage in [10, 16, 19, 22, 25]:
		if Station.is_district(stage):
			continue
		var waves := Station.new(stage, 0).waves
		_expect(waves.back().foes[0][4], "%s leads with an elite in the final wave" % Route.STOPS[stage].name)


func _expect(condition: bool, description: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error(description)
