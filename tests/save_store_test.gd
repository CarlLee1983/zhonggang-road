extends SceneTree

const Store = preload("res://save_store.gd")

var failed := 0
var passed := 0


func _initialize() -> void:
	var temp := DirAccess.create_temp("save-store")
	var directory := temp.get_current_dir()
	var store := Store.new(directory)
	for key in ["slot1", "slot2", "slot3", "records", "settings"]:
		_expect(store.status(key) == "empty" and store.read(key).is_empty(), key + " starts empty")
		_expect(store.write(key, {"name": key, "data": [Vector2.ONE, 42]}), key + " saved")
	for key in ["slot1", "slot2", "slot3", "records", "settings"]:
		var reopened := Store.new(directory)
		_expect(reopened.status(key) == "ok" and reopened.read(key) == {
			"name": key, "data": [Vector2.ONE, 42]
		}, key + " survives reopening")
	var path := directory.path_join("slot1.1.sav")
	var bytes := FileAccess.get_file_as_bytes(path)
	bytes[-1] ^= 1
	FileAccess.open(path, FileAccess.WRITE).store_buffer(bytes)
	_expect(store.status("slot1") == "corrupt" and store.read("slot1").is_empty(), "bit flip detected")
	_expect(not store.write("slot1", {}, true), "corrupt data needs explicit deletion")
	_expect(store.status("slot2") == "ok", "other slots unaffected")
	var future := "ZGR2".to_ascii_buffer()
	FileAccess.open(path, FileAccess.WRITE).store_buffer(future)
	_expect(store.status("slot1") == "future", "unknown newer version")
	_expect(not store.write("slot1", {}), "future save protected")
	for key in ["slot2", "records"]:
		_expect(store.write(key, {"name": "previous"}) and store.write(key, {"name": "latest"}), key + " advances")
		var main := directory.path_join(key + ".1.sav")
		FileAccess.open(main, FileAccess.WRITE).store_buffer(future)
		_expect(store.status(key) == "future" and not store.write(key, {}), key + " future beats backup")
		FileAccess.open(main, FileAccess.WRITE).store_8(0)
		_expect(store.status(key) == "recovered" and store.read(key) == {"name": "previous"}, key + " recovers last good save")
		_expect(store.write(key, {"name": "retry"}), key + " saves after recovery")
		DirAccess.remove_absolute(main)
		_expect(store.read(key) == {"name": "previous"}, key + " retains backup after recovery")
	_expect(store.write("slot3", {"run": 1}), "old run advances")
	var obstacle := directory.path_join("slot3.2.sav.tmp")
	DirAccess.make_dir_absolute(obstacle)
	_expect(not store.write("slot3", {"run": 2}, true), "restart fails when storage blocked")
	_expect(store.read("slot3") == {"run": 1}, "failed restart preserves current run")
	DirAccess.remove_absolute(obstacle)
	FileAccess.open(directory.path_join("slot3.1.sav"), FileAccess.WRITE).store_8(1)
	_expect(store.read("slot3").get("name") == "slot3", "failed restart preserves backup")
	_expect(store.write("slot3", {"run": 2}, true) and store.read("slot3") == {"run": 2}, "restart retry succeeds")
	FileAccess.open(directory.path_join("slot3.2.sav"), FileAccess.WRITE).store_8(0)
	_expect(store.status("slot3") == "corrupt" and store.read("slot3").is_empty(), "no old run recovery")
	_expect(store.write("slot2", {"again": true}), "repopulate recovered slot")
	_expect(store.erase("slot2") and Store.new(directory).status("slot2") == "empty", "erase removes backup too")
	_expect(store.erase("slot3") and store.status("slot3") == "empty", "explicitly erase corrupt slot")
	_expect(not store.erase("records") and store.status("records") == "recovered", "records retained")
	_expect(store.status("settings") == "ok" and store.status("slot1") == "future", "other data retained")
	obstacle = directory.path_join("slot2.1.sav.tmp")
	DirAccess.make_dir_absolute(obstacle)
	_expect(not store.write("slot2", {"attempt": 1}), "failed write reported")
	DirAccess.remove_absolute(obstacle)
	_expect(store.write("slot2", {"attempt": 2}) and store.read("slot2") == {"attempt": 2}, "write retry succeeds")
	_expect(store.write("slot2", {"attempt": 3}), "make newer checkpoint")
	DirAccess.make_dir_absolute(obstacle)
	_expect(not store.write("slot2", {"attempt": 4}) and store.read("slot2") == {"attempt": 3}, "failed autosave preserves main")
	DirAccess.remove_absolute(obstacle)
	DirAccess.remove_absolute(directory.path_join("slot2.1.sav"))
	_expect(store.read("slot2") == {"attempt": 2}, "failed autosave preserves prior backup")
	FileAccess.open(directory.path_join("settings.1.bak"), FileAccess.WRITE).store_buffer(future)
	_expect(not store.write("settings", {"volume": 1}), "future backup cannot be overwritten")
	_test_stale_instances()
	print("Save store: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func _expect(condition: bool, message: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		printerr(message)


func _test_stale_instances() -> void:
	var temp := DirAccess.create_temp("stale-saves")
	var directory := temp.get_current_dir()
	var a := Store.new(directory)
	var b := Store.new(directory)
	_expect(a.status("slot1") == "empty", "A sees an empty slot")
	_expect(b.write("slot1", {"run": 1}, true), "B starts first")
	_expect(not a.write("slot1", {"run": 2}, true), "stale empty slot cannot restart B")
	_expect(not a.erase("slot1"), "stale delete refused too")
	_expect(a.read("slot1") == {"run": 1}, "explicit reload sees B")
	_expect(b.write("slot1", {"run": 1, "stop": 2}), "B advances")
	_expect(not a.write("slot1", {"run": 1, "stop": 3}), "stale autosave refused")
	_expect(not a.write("slot1", {"run": 1, "stop": 3}), "retry still stale")
	_expect(a.write("slot2", {"run": 3}), "independent slot still writable")
	_expect(a.read("records").is_empty(), "A has no records")
	_expect(b.write("records", {"clears": 1}), "B gets a clear")
	_expect(not a.write("records", {"clears": 0}), "stale collection refused")
	_expect(a.read("records") == {"clears": 1}, "B's clear persists")
	_expect(b.erase("slot1") and not a.write("slot1", {"run": 1}), "stale save cannot resurrect deleted slot")
	var lock := directory.path_join(".slot2.lock")
	_expect(DirAccess.make_dir_absolute(lock) == OK, "successful write released lock")
	_expect(not a.write("slot2", {"run": 4}, true), "concurrent restart blocked")
	_expect(not a.erase("slot2"), "concurrent delete blocked")
	_expect(b.read("slot2") == {"run": 3}, "lock owner keeps its data")
	_expect(DirAccess.remove_absolute(lock) == OK, "contender did not release owner's lock")
	_expect(a.write("slot2", {"run": 4}, true), "retry after lock released")
	_expect(b.snapshot("slot2") == {"status": "ok", "data": {"run": 4}}, "atomic status and data")
	_expect(a.write("slot2", {"run": 4}, true), "restart with identical data")
	_expect(not b.erase("slot2"), "generation protects identical new run")
