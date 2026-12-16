extends SceneTree

const Session = preload("res://run_session.gd")
const Store = preload("res://save_store.gd")

var failed := 0
var temp := DirAccess.create_temp("egg-records")
var directory := temp.get_current_dir()


func _initialize() -> void:
	_run(Session.new(directory))
	print("Egg records failures: ", failed)
	quit(int(failed > 0))


func _run(session) -> void:
	session.egg_taught()
	_expect(session.egg_finish(480, true) == [] and session.records.is_empty(), "未破關不寫彩蛋")
	var old := {"total": 1, "settled": {"first": true}, "unlocks": ["台中彩蛋"], "badges": [],
		"endings": {"port": {"date": "2026-01-01", "assisted": false, "seconds": 60.0, "deaths": 1}}}
	_expect(Store.new(directory).write("records", old), "建立舊版紀錄")
	session = Session.new(directory)
	_expect(session.egg_book() == {"best": 0, "plays": 0, "perfect": 0, "taught": false,
		"dates": ["", "", "", "", ""], "scenes": []}, "舊版預設空收藏")
	session.egg_taught()
	session = Session.new(directory)
	_expect(session.egg_book().taught and session.egg_book().plays == 0, "練習不算正式局")

	_expect(session.egg_finish(0, false) == [], "零分不算破紀錄")
	var first = session.egg_book()
	_expect(first.dates == [Time.get_date_string_from_system(), "", "", "", ""], "零分也有糖果")
	first.dates.clear()
	_expect(session.egg_book().dates.size() == 5, "收藏副本不可改寫紀錄")
	var seeded := Store.new(directory).read("records")
	seeded.egg.dates[0] = "2025-01-01"
	_expect(Store.new(directory).write("records", seeded), "保留以前拿到的糖果")
	session = Session.new(directory)
	var stale = Session.new(directory)
	var blocker := directory.path_join("records.1.sav.tmp")
	_expect(DirAccess.make_dir_absolute(blocker) == OK, "模擬寫入失敗")
	_expect(session.egg_finish(480, true) == ["max", "collection", "perfect", "best"], "同時觸發按優先級回傳")
	_expect(session.failed and Session.new(directory).egg_book().plays == 1, "保留先前存檔")
	DirAccess.remove_absolute(blocker)
	session.retry()
	session.retry()
	_expect(not session.failed, "可重新寫入")
	session = Session.new(directory)
	var book = session.egg_book()
	_expect(book.plays == 2 and book.perfect == 1 and book.best == 480, "重試不重複計次")
	_expect(book.dates[0] == "2025-01-01" and book.dates.count("") == 0 and book.scenes == ["max", "collection", "perfect", "best"], "所有獎品和劇情都保留")
	_expect(session.egg_finish(480, true) == [], "同分不重播")
	stale.egg_finish(100, false)
	stale.retry()
	session = Session.new(directory)
	_expect(stale.failed and session.egg_book().perfect == 2, "過期重試不可覆蓋")
	session.records.erase("egg")
	_expect(session.records == old and session.active == 0 and session.slots == [{}, {}, {}], "主線資料不變")

	var store := Store.new(directory)
	var invalid := {"best": 481, "plays": -1, "perfect": 3, "taught": "yes",
		"dates": ["", "", "", "", 42], "scenes": ["best"]}
	for field in invalid:
		old.egg = book.duplicate(true)
		old.egg[field] = invalid[field]
		_expect(store.write("records", old), "寫入異常欄位")
		session = Session.new(directory)
		_expect(session.egg_book().plays == 0 and session.records.get("total") == 1 and session.warning != "",
			"隔離異常彩蛋欄位並提示 " + field)
	_expect(session.egg_finish(300, true) == ["collection", "perfect", "best"], "異常後可從空收藏開始")
	_expect(session.egg_finish(480, true) == ["max", "best"], "再破紀錄可重新觸發")
	_expect(session.egg_book().scenes.count("best") == 1, "重看清單不重複")


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)
