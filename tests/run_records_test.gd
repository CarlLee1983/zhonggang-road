extends SceneTree

const Records = preload("res://run_records.gd")

var failed := 0


func _initialize() -> void:
	for test in [_scores, _cutoffs, _collection, _bests, _delayed_retry, _release]:
		if test.call() != true:
			failed += 1
	print("Run records: %d failed" % failed)
	quit(1 if failed else 0)


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)


func _run(id: String, ending: String, rank := 5) -> Dictionary:
	var chapters := []
	for i in range(8 if ending in ["port", ""] else 9):
		chapters.append({"best": 32, "peak": rank})
	return {
		"run_id": id, "updated": 1797379200.0, "date": "2026-12-16", "seconds": 4200.0,
		"deaths": 2, "assisted": true, "chapters": chapters, "ending": ending,
	}


func _scores() -> bool:
	var port := _run("first", "port")
	Records.apply({}, port)
	_expect(port.get("score") == 74 and port.get("grade") == 4, "SS, two deaths, 70 minutes yields S")
	var legend := _run("legend", "port", 7)
	legend.chapters[6].peak = 6
	legend.chapters[7].peak = 6
	legend.deaths = 0
	legend.seconds = 3600.0
	Records.apply({}, legend)
	_expect(legend.get("score") == 98 and legend.get("grade") == 7, "97.5 rounds up to MAX")
	return true


func _cutoffs() -> bool:
	# Each row gives the combat rank, minutes past target, score and grade.
	for row in [
		[0, 5, 29, 0], [0, 0, 30, 1], [2, 30, 44, 1], [2, 25, 45, 2],
		[3, 5, 59, 2], [3, 0, 60, 3], [4, 5, 69, 3], [4, 0, 70, 4],
		[5, 5, 79, 4], [5, 0, 80, 5], [6, 5, 89, 5], [6, 0, 90, 6],
		[7, 15, 97, 6], [7, 10, 98, 7], [7, 0, 100, 7],
	]:
		var run := _run("boundary", "port", row[0])
		run.seconds = 3600.0 + row[1] * 60
		run.deaths = 0
		Records.apply({}, run)
		_expect(run.score == row[2] and run.grade == row[3], "boundary %d" % row[2])
	var minimum := _run("minimum", "port", 0)
	minimum.seconds = 9000.0
	minimum.deaths = 23
	Records.apply({}, minimum)
	_expect(minimum.score == 0 and minimum.grade == 0, "survival and speed have floors")
	for ending in ["true", "ghost"]:
		var ship := _run(ending, ending, 0)
		ship.chapters[8].peak = 7
		ship.seconds = 5400.0 if ending == "true" else 4799.9
		Records.apply({}, ship)
		_expect(ship.score == (33 if ending == "true" else 34), "nine chapters and target for " + ending)
	return true


func _collection() -> bool:
	var records := {}
	var pending := _run("ship", "")
	var wait_result := Records.apply(records, pending)
	_expect(records.get("unlocks") == ["台中彩蛋"], "boarding unlocks eggs")
	_expect(records.get("total") == 0 and records.endings.is_empty(), "boarding is not an ending")
	_expect(not pending.has("score") and not wait_result.notices.is_empty(), "pending gives notice only")
	var ship := _run("ship", "true")
	var first := Records.apply(records, ship)
	_expect(not first.seen and records.endings.keys() == ["true"], "true ending alone")
	_expect(records.unlocks == ["台中彩蛋", "阿凱", "本機雙人模式", "專屬紀念圖"], "assistance allows every unlock")
	_expect(records.badges == ["真結局徽章"], "true ending badge")
	Records.apply(records, _run("other", "port"))
	var repeat := Records.apply(records, _run("ship", "true"))
	_expect(repeat.seen and repeat.notices.is_empty() and records.total == 2, "reloading after another slot")
	Records.apply(records, _run("last", "ghost"))
	_expect(records.badges == ["真結局徽章", "全結局制霸徽章"], "all three endings")
	return true


func _bests() -> bool:
	var records := {}
	Records.apply(records, _run("old", "ghost"))
	_expect(records.endings.ghost.assisted and records.badges.is_empty(), "ordinary ship with assistance")
	_expect(records.unlocks == ["台中彩蛋", "阿凱", "本機雙人模式"], "ordinary ship unlocks")
	var quick := _run("fast", "ghost")
	quick.date = "2026-12-17"
	quick.seconds = 3600.0
	quick.deaths = 5
	quick.assisted = false
	var faster := Records.apply(records, quick)
	_expect(faster.seen and faster.notices.size() == 1, "only faster time is new")
	var careful := _run("safe", "ghost")
	careful.date = "2026-12-18"
	careful.deaths = 0
	var safer := Records.apply(records, careful)
	_expect(safer.notices.size() == 1, "only fewer deaths is new")
	var best: Dictionary = records.endings.ghost
	_expect(best.date == "2026-12-16" and best.seconds == 3600.0 and best.deaths == 0, "independent bests")
	return true


func _release() -> bool:
	var records := {}
	Records.apply(records, _run("port", "port"))
	_expect(Records.available(records, []).is_empty(), "unreleased eggs stay hidden")
	_expect(Records.available(records, ["阿凱", "台中彩蛋"]) == ["台中彩蛋"], "release uses existing eligibility")
	_expect(Records.available({}, ["台中彩蛋"]).is_empty(), "release alone does not unlock")
	return true


func _delayed_retry() -> bool:
	var records := {}
	var early := _run("delayed", "port")
	early.seconds = 3900.0
	var latest := _run("latest", "port")
	latest.updated = early.updated + 86400.9
	latest.date = "2026-12-17"
	latest.assisted = false
	latest.deaths = 1
	Records.apply(records, latest)
	Records.apply(records, early)
	var entry: Dictionary = records.endings.port
	_expect(entry.date == early.date, "delayed first clear restores original date")
	_expect(not entry.assisted, "delayed clear preserves latest assistance")
	_expect(entry.seconds == 3900.0 and entry.deaths == 1, "delayed clear can still improve records")
	var middle := _run("middle", "port")
	middle.updated = latest.updated - 0.25
	middle.date = latest.date
	Records.apply(records, middle)
	_expect(entry.date == early.date and not entry.assisted, "same-second retry respects fractional timestamp")
	return true
