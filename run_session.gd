extends RefCounted

const Records = preload("res://run_records.gd")
const EggRecords = preload("res://egg_records.gd")
const Store = preload("res://save_store.gd")
const Combat = preload("res://combat.gd")
const Route = preload("res://route.gd")
const DistrictGuardians = preload("res://district_guardians.gd")

var slots := [{}, {}, {}]
var statuses := []
var records: Dictionary
var settings: Dictionary
var active := 0
var warning := ""
var failed := false
var result := {}

var _store: Store
var _pending := {}
var _saved_locations := ["", "", ""]
var _previous := []
var _rating: RefCounted


func _init(directory: String) -> void:
	_store = Store.new(directory, _valid_save, _future_layout)
	var notices := PackedStringArray()
	for i in slots.size():
		var key := "slot%d" % (i + 1)
		var snapshot := _store.snapshot(key)
		statuses.append(snapshot.status)
		slots[i] = snapshot.get("data", {})
		if not slots[i].is_empty() and not slots[i].checkpoint.has("street_layout") \
				and slots[i].checkpoint.get("segment_wave", 0) > 0:
			slots[i].checkpoint.segment_wave = 0
			slots[i].checkpoint.segment_advance = 0
			slots[i].location = Route.STOPS[slots[i].checkpoint.stage].name
		_saved_locations[i] = slots[i].get("location", "")
		_notice(notices, "FILE 0%d" % (i + 1), statuses[i])
	var preferences := _store.snapshot("settings")
	var collection := _store.snapshot("records")
	_notice(notices, "設定", preferences.status)
	_notice(notices, "破關紀錄", collection.status)
	if "unreadable" in statuses or "unreadable" in [preferences.status, collection.status]:
		notices.append("請檢查存檔權限後重開遊戲")
	settings = preferences.get("data", {})
	records = collection.get("data", {})
	# An invalid optional collection must not invalidate the main endings and unlocks.
	if records.has("egg") and not EggRecords.valid(records.egg):
		records.erase("egg")
		notices.append("彩蛋紀錄異常，無法復原")
	# A crash can leave a completed slot ahead of the shared record book.
	var before := records.duplicate(true)
	var completed := slots.filter(func(run): return not run.is_empty() and (run.checkpoint.won or run.chapter == 9 or run.has("journal")))
	completed.sort_custom(func(a, b): return a.updated < b.updated)
	for run in completed:
		Records.apply(records, run)
	if records != before:
		_write("records", records)
	if not warning.is_empty():
		notices.append(warning)
	warning = "　".join(notices)


func _notice(notices: PackedStringArray, label: String, status: String) -> void:
	match status:
		"recovered": notices.append(label + "已回復至上次存檔")
		"corrupt": notices.append(label + "存檔異常，無法復原")
		"future": notices.append(label + "需要較新版本")
		"unreadable": notices.append(label + "無法讀取")


static func _future_layout(key: String, data: Dictionary) -> bool:
	if not key.begins_with("slot") or not data.get("checkpoint") is Dictionary:
		return false
	var layout: Variant = data.checkpoint.get("street_layout")
	return layout is String and not Combat.Station.known_layout(layout)


static func _valid_save(key: String, data: Dictionary) -> bool:
	match key:
		"records": return _valid_records(data)
		"settings": return _valid_settings(data)
		_: return _valid_run(data)


static func _valid_settings(data: Dictionary) -> bool:
	if not data.get("volumes") is Array or data.volumes.size() != 4:
		return false
	for volume in data.volumes:
		if not volume is int or volume < 0 or volume > 100:
			return false
	return data.get("quiet") is bool and data.get("shake") is bool and data.get("fullscreen") is bool


static func _valid_journal(data: Dictionary) -> bool:
	var entries = data.get("journal", [])
	return entries is Array and entries.all(func(item): return item is String and Records.JOURNAL.has(item))


static func _valid_records(data: Dictionary) -> bool:
	if not _valid_journal(data):
		return false
	if not data.get("endings") is Dictionary or not data.get("settled") is Dictionary \
			or not data.get("total") is int or data.total != data.settled.size():
		return false
	for field in ["badges", "unlocks"]:
		if not data.get(field) is Array or not data[field].all(func(item): return item is String):
			return false
	for key in data.endings:
		var entry = data.endings[key]
		if key not in ["port", "ghost", "true"] or not entry is Dictionary \
				or not entry.get("date") is String or not entry.get("assisted") is bool \
				or not entry.get("seconds") is float or not entry.get("deaths") is int:
			return false
		for field in ["first_updated", "last_updated"]:
			if entry.has(field) and (typeof(entry[field]) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(entry[field])):
				return false
	return true


static func _valid_run(run: Dictionary) -> bool:
	if not _valid_journal(run):
		return false
	for key in ["chapter", "cash", "clues", "deaths", "kills", "score", "grade"]:
		if not run.get(key) is int or run[key] < 0:
			return false
	for key in ["seconds", "updated", "deck"]:
		if not run.get(key) is float or not is_finite(run[key]) or run[key] < 0:
			return false
	if not run.get("chapters") is Array or run.chapters.size() != run.chapter:
		return false
	for chapter in run.chapters:
		if not chapter is Dictionary or not chapter.get("peak") is int or chapter.peak not in range(8) \
				or not chapter.get("best") is int or chapter.best < 0:
			return false
	return run.chapter in range(1, 10) and run.grade < 8 and run.get("assisted") is bool \
		and run.get("run_id") is String and run.get("location") is String and run.get("date") is String \
		and run.get("ending") in ["", "port", "ghost", "true"] and run.get("checkpoint") is Dictionary \
		and Combat.valid_checkpoint(run.checkpoint) and _consistent_progress(run)


static func _clues(progress: Dictionary) -> int:
	return [progress.has_ticket, progress.has_photo, progress.has_manifest, progress.has_movie,
		progress.has_plaza_shadow, progress.has_ship_shadow, progress.has_wuqi_warning,
		progress.has_fourth_flash].count(true)


static func _consistent_progress(run: Dictionary) -> bool:
	var data: Dictionary = run.checkpoint
	var progress: Dictionary = data.progress
	var aboard: bool = data.ghost_room >= 0
	var can_board: bool = progress.has_ticket and progress.has_photo and progress.has_manifest
	if aboard:
		if not (can_board and progress.has_fourth_flash):
			return false
		# No clue can change after boarding, even on a return to the deck.
		for key: String in progress:
			if key.begins_with("has_") and data.checkpoint.get(key) != progress[key]:
				return false
	if run.chapter != (9 if aboard else Route.STOPS[data.stage].chapter) or run.clues != _clues(progress):
		return false
	if not data.won:
		return run.ending == ""
	if aboard:
		return run.ending == ("true" if run.clues == 8 else "ghost")
	return run.ending == ("" if can_board else "port")


func saved_location(slot: int) -> String:
	return _saved_locations[slot - 1]


func _can_discard(slot: int) -> bool:
	var run: Dictionary = slots[slot - 1]
	if run.is_empty() or not (run.checkpoint.won or run.chapter == 9 or run.has("journal")):
		return true
	var key := "slot%d" % slot
	if _pending.has(key):
		_write(key, run)
	if _pending.has("records"):
		_write("records", records)
	return not _pending.has(key) and not _pending.has("records")


func can_resume(slot: int) -> bool:
	var run: Dictionary = slots[slot - 1]
	return not run.is_empty() and (run.ending == "" or (run.ending == "port" and run.get("pending_port") == true))


func latest() -> int:
	var slot := 0
	for i in slots.size():
		var run: Dictionary = slots[i]
		if can_resume(i + 1) and (slot == 0 or run.updated > slots[slot - 1].updated):
			slot = i + 1
	return slot


func start(main: Node, slot: int) -> bool:
	if statuses[slot - 1] in ["corrupt", "future", "unreadable"] or not _can_discard(slot):
		return false
	var checkpoint := Combat.new().checkpoint_data()
	var run := {
		"run_id": "%s-%s" % [Time.get_unix_time_from_system(), checkpoint.street_roll],
		"chapter": 1, "location": Route.STOPS[0].name, "seconds": 0.0, "deck": 0.0,
		"cash": 0, "clues": 0, "deaths": 0, "kills": 0, "assisted": false,
		"chapters": [{"peak": 0, "best": 0}], "ending": "", "score": 0, "grade": 0,
		"checkpoint": checkpoint,
	}
	_stamp(run)
	var key := "slot%d" % slot
	if not _store.write(key, run, true):
		warning = "無法開始新遊戲，已保留原有進度"
		return false
	_pending.erase(key)
	_update_warning()
	statuses[slot - 1] = "ok"
	slots[slot - 1] = run
	_saved_locations[slot - 1] = run.location
	return _enter(main, slot)


func _enter(main: Node, slot: int) -> bool:
	var run: Dictionary = slots[slot - 1]
	if not can_resume(slot):
		return false
	main.reset_run()
	if not main.game.resume_checkpoint(run.checkpoint):
		return false
	main.game.started = true
	main.run_time = run.seconds
	main._attempt_started_at = run.seconds
	main._deck_started_at = run.deck
	active = slot
	result = {}
	if run.erase("pending_port"):
		result = Records.apply(records.duplicate(true), run)
	_rating = main.game.rating
	_previous = _events(main.game)
	return true


func resume_run(main: Node, slot: int) -> bool:
	if not _enter(main, slot):
		return false
	_stamp(slots[active - 1])
	_write("slot%d" % active, slots[active - 1])
	return true


func erase(slot: int) -> bool:
	if statuses[slot - 1] in ["future", "unreadable"] or not _can_discard(slot):
		return false
	var key := "slot%d" % slot
	if not _store.erase(key):
		warning = "無法刪除存檔"
		return false
	_pending.erase(key)
	_update_warning()
	slots[slot - 1] = {}
	_saved_locations[slot - 1] = ""
	statuses[slot - 1] = "empty"
	if active == slot:
		active = 0
	return true


func _events(game: Combat) -> Array:
	var cleared := Combat.Station.is_street(game.stage) and game.state == "clear"
	return [game.stage, game.station.segment_wave if game.station != null else 0,
		game.luggage_count() if game.stage == 0 and game.station != null and game.station.segment_wave == 3 else 0,
		cleared, game.settled_street_hp(),
		game.ghost_room, game.traffic != null, game.state == "won", game.state == "lost",
		game.deaths, game.enemies_defeated, game.is_assisted(), game.cash if game.state == "rest" else 0,
		game.has_ticket, game.has_photo, game.has_manifest, game.has_movie, game.has_plaza_shadow,
		game.has_ship_shadow, game.has_wuqi_warning, game.has_fourth_flash, game.has_warehouse_badge]


func _discover(game: Combat, run: Dictionary) -> bool:
	if game.station == null:
		return false
	var entries: Array = run.get("journal", [])
	var count := entries.size()
	if game.stage != 0:
		var title := game.street_events.discovery
		if not title.is_empty() and title not in entries:
			entries.append(title)
		if game.state == "clear" and Combat.Station.is_district(game.stage):
			var guardian := DistrictGuardians.title(game.stage)
			if guardian not in entries:
				entries.append(guardian)
	else:
		if game.noodle_time > 0 and "巷口炒麵" not in entries:
			entries.append("巷口炒麵")
		if game.luggage_count() == Combat.LUGGAGE.size() and "遺失的行李" not in entries:
			entries.append_array(["遺失的行李", "舊車站明信片"])
		if game.station.cleared >= 9 and "白牌車阿財" not in entries:
			entries.append("白牌車阿財")
		if game.state == "clear" and "站前搬運王" not in entries:
			entries.append("站前搬運王")
	if count == entries.size():
		return false
	run.journal = entries
	return true


func finish_port_load() -> void:
	if active > 0 and slots[active - 1].erase("pending_port"):
		_write("slot%d" % active, slots[active - 1])


func observe(main: Node, waiting_for_ending := false) -> void:
	if active == 0 or not main.game.started or slots[active - 1].ending != "":
		return
	var game: Combat = main.game
	var events := _events(game)
	if not _discover(game, slots[active - 1]) and events == _previous:
		return
	_previous = events
	var run: Dictionary = slots[active - 1]
	var data := game.checkpoint_data()
	if data.stage != game.stage or (data.street_cleared and not run.checkpoint.get("street_cleared", false)) \
			or data.segment_wave > run.checkpoint.get("segment_wave", 0) \
			or data.luggage != run.checkpoint.get("luggage", 0):
		main._attempt_started_at = main.run_time
	run.checkpoint = data
	run.location = Route.STOPS[data.stage].name
	if data.street_cleared:
		run.location += " 已清場"
	elif data.segment_wave > 0:
		run.location += " 第%d波" % (data.segment_wave + 1)
	var chapter: int = Route.STOPS[game.stage].chapter
	if game.ghost_room >= 0:
		run.location = main.SHIP_ROOMS[game.ghost_room]
		chapter = 9
	elif game.state == "won" and game.can_board():
		run.location = "台中港・等待登船"
	# Combat replaces the rating object on chapter exit. Keep its final values.
	if chapter != run.chapter:
		run.chapters[run.chapter - 1] = {"peak": _rating.peak, "best": _rating.best}
		while run.chapters.size() < chapter:
			run.chapters.append({"peak": 0, "best": 0})
		run.chapter = chapter
	_rating = game.rating
	var rating: Dictionary = data.progress.rating
	run.chapters[chapter - 1] = {"peak": rating.peak, "best": rating.best}
	run.clues = _clues(data.progress)
	run.assisted = game.used_assistance
	run.seconds = main.run_time if game.state in ["rest", "won"] else main._attempt_started_at
	run.deck = main._deck_started_at
	run.cash = data.progress.cash
	run.kills = game.enemies_defeated
	run.deaths = game.deaths
	_stamp(run)
	if game.state == "won":
		if game.ghost_room >= 0:
			run.ending = "true" if game.all_clues() else "ghost"
		elif not game.can_board():
			run.ending = "port"
			# Keep the completed save readable by older builds while allowing replay after a reload.
			if waiting_for_ending:
				run.pending_port = true
		# Compute the presentation now, but publish only after this slot commits.
		result = Records.apply(records.duplicate(true), run)
	_write("slot%d" % active, run)


func _stamp(run: Dictionary) -> void:
	run.updated = Time.get_unix_time_from_system()
	run.date = Time.get_datetime_string_from_system(false, true)


func save_settings(data: Dictionary) -> void:
	settings = data.duplicate(true)
	_write("settings", settings)


func _write(key: String, data: Dictionary) -> void:
	if _store.write(key, data):
		_pending.erase(key)
		if key.begins_with("slot"):
			var index := key.right(1).to_int() - 1
			statuses[index] = "ok"
			_saved_locations[index] = data.location
			if data.checkpoint.won or data.has("journal") or (data.chapter == 9 and "台中彩蛋" not in records.get("unlocks", [])):
				var before := records.duplicate(true)
				Records.apply(records, data)
				if records != before:
					_write("records", records)
	else:
		_pending[key] = data
	_update_warning()


func _update_warning() -> void:
	failed = not _pending.is_empty()
	warning = "存檔失敗，離開後可能遺失進度" if failed else ""


func retry() -> void:
	for key in _pending.keys():
		if _pending.has(key):
			_write(key, _pending[key])


func egg_book() -> Dictionary:
	return records.egg.duplicate(true) if records.has("egg") else EggRecords.empty()


func egg_taught() -> void:
	if "台中彩蛋" not in records.get("unlocks", []):
		return
	var book := egg_book()
	if not book.taught:
		book.taught = true
		records.egg = book
		_write("records", records)


func egg_finish(score: int, perfect: bool) -> Array:
	if "台中彩蛋" not in records.get("unlocks", []) or score < 0 or score > 480:
		return []
	var book := egg_book()
	var triggered := EggRecords.finish(book, score, perfect)
	records.egg = book
	_write("records", records)
	return triggered
