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
	var future := "ZGR3".to_ascii_buffer()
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
	_test_upgrade()
	_test_generation_guards()
	_test_inspection()
	_test_version_width()
	_test_rename_retry()
	_test_post_write()
	_test_case_aliases()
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


# Encode the original envelope independently of the current writer.
func _legacy(data: Dictionary) -> PackedByteArray:
	var body := var_to_bytes(data)
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(body)
	return "ZGR1".to_ascii_buffer() + hash.finish() + body


func _test_upgrade() -> void:
	var temp := DirAccess.create_temp("save-upgrade")
	var directory := temp.get_current_dir()
	for key: String in ["slot1", "slot2", "slot3", "records", "settings"]:
		var store := Store.new(directory)
		var stale := Store.new(directory)
		var base := directory.path_join(key + ".1")
		var path := base + ".sav"
		var old := {"name": key, "cash": 30}
		var original := _legacy(old)
		FileAccess.open(path, FileAccess.WRITE).store_buffer(original)
		_expect(store.read(key) == old and stale.read(key) == old, key + " reads ZGR1")
		_expect(FileAccess.get_file_as_bytes(path) == original and not FileAccess.file_exists(base + ".bak"),
			key + " opening alone leaves ZGR1 untouched")
		DirAccess.make_dir_absolute(path + ".tmp")
		_expect(not store.write(key, old) and FileAccess.get_file_as_bytes(path) == original,
			key + " failed write keeps the old envelope")
		DirAccess.remove_absolute(path + ".tmp")
		_expect(store.write(key, old), key + " retries the same save")
		var upgraded := FileAccess.get_file_as_bytes(path)
		var magic := "ZGR1" if key == "settings" else "ZGR2"
		_expect(upgraded.slice(0, 4) == magic.to_ascii_buffer() and upgraded.slice(4) == original.slice(4),
			key + " writes the supported version with the same digest and body")
		_expect(FileAccess.get_file_as_bytes(base + ".bak") == original, key + " keeps exact ZGR1 backup")
		if key != "settings":
			_expect(not stale.write(key, {"cash": 0}), key + " identical payload upgrade invalidates old token")
		_expect(store.write(key, {"cash": 60}) and FileAccess.get_file_as_bytes(base + ".bak") == upgraded,
			key + " backup rotates on the next successful write")


func _test_generation_guards() -> void:
	for target: String in ["slot1.2.sav", "slot1.2.bak", "slot1.1.sav", "slot1.1.bak"]:
		var temp := DirAccess.create_temp("future-generation")
		var directory := temp.get_current_dir()
		var files := {}
		for name: String in ["slot1.1.sav", "slot1.1.bak", "slot1.2.sav", "slot1.2.bak"]:
			files[name] = _legacy({"source": name})
			FileAccess.open(directory.path_join(name), FileAccess.WRITE).store_buffer(files[name])
		var store := Store.new(directory)
		_expect(store.read("slot1") == {"source": "slot1.2.sav"}, "newest generation wins")
		files[target] = "ZGR3".to_ascii_buffer()
		FileAccess.open(directory.path_join(target), FileAccess.WRITE).store_buffer(files[target])
		_expect(not store.erase("slot1"), target + " protected even after stale read")
		_expect(store.status("slot1") == "future" and store.read("slot1").is_empty(), target + " needs upgrade")
		_expect(not store.write("slot1", {}) and not store.write("slot1", {}, true) and not store.erase("slot1"),
			target + " prevents overwrite, restart and erase")
		for name: String in files:
			var path := directory.path_join(name)
			_expect(FileAccess.file_exists(path) and FileAccess.get_file_as_bytes(path) == files[name],
				target + " leaves " + name + " untouched")
		_expect(store.write("slot2", {}), "future file does not block another slot")

	var temp := DirAccess.create_temp("mixed-generation")
	var directory := temp.get_current_dir()
	var store := Store.new(directory)
	var path := directory.path_join("slot1.2.bak")
	FileAccess.open(directory.path_join("slot1.1.sav"), FileAccess.WRITE).store_buffer(_legacy({"run": 1}))
	FileAccess.open(path, FileAccess.WRITE).store_buffer(_legacy({"run": 2}))
	_expect(store.status("slot1") == "recovered" and store.read("slot1") == {"run": 2},
		"missing active main recovers only its own generation")
	_expect(store.write("slot1", {"run": 2}), "recovered save upgrades")
	FileAccess.open(path, FileAccess.WRITE).store_buffer(_legacy({"run": 2, "changed": true}))
	_expect(not store.write("slot1", {}) and not store.erase("slot1"), "backup-only change invalidates token")
	_expect(store.status("slot1") == "ok" and store.erase("slot1") and store.status("slot1") == "empty",
		"deliberate deletion after reload clears every generation")
	var settings := directory.path_join("settings.1.sav")
	FileAccess.open(settings, FileAccess.WRITE).store_buffer("ZGR2".to_ascii_buffer())
	_expect(store.status("settings") == "future" and not store.write("settings", {}), "settings still reject ZGR2")


func _test_inspection() -> void:
	var temp := DirAccess.create_temp("save-inspection")
	var directory := temp.get_current_dir().path_join("saves")
	var store := Store.new(directory)
	_expect(store.status("slot1") == "empty" and store.write("slot1", {"run": 1}),
		"a new save directory starts empty")
	var empty := directory.path_join("slot3.1.sav")
	FileAccess.open(empty, FileAccess.WRITE).close()
	_expect(store.status("slot3") == "corrupt" and store.erase("slot3"), "readable empty file is corrupt")
	if OS.get_name() not in ["macOS", "Linux", "FreeBSD"]:
		return
	# A privileged process may still read files after all read permissions are removed.
	var probe := directory.path_join("slot1.1.sav")
	var original := FileAccess.get_unix_permissions(probe)
	_expect(FileAccess.set_unix_permissions(probe, 0) == OK, "restrict access to test file")
	var privileged := FileAccess.open(probe, FileAccess.READ) != null
	_expect(FileAccess.set_unix_permissions(probe, original) == OK, "restore test permissions")
	if privileged:
		print("Skipping permission checks: process can bypass Unix permissions")
		return
	var names := ["slot1.2.sav", "slot1.2.bak", "slot1.1.sav", "slot1.1.bak"]
	for target: String in names + [""]:
		for name: String in names:
			var bytes := "ZGR3".to_ascii_buffer() if name == target else _legacy({"source": name})
			FileAccess.open(directory.path_join(name), FileAccess.WRITE).store_buffer(bytes)
		var path := directory if target.is_empty() else directory.path_join(target)
		var permissions := FileAccess.get_unix_permissions(path)
		# Keep the directory writable and searchable, denying only enumeration.
		var mode := FileAccess.UNIX_WRITE_OWNER | FileAccess.UNIX_EXECUTE_OWNER if target.is_empty() else 0
		_expect(FileAccess.set_unix_permissions(path, mode) == OK, "deny read access to " + target)
		var fresh := Store.new(directory)
		var blocked := fresh.status("slot1") == "unreadable" and fresh.read("slot1").is_empty()
		var refused := not fresh.write("slot1", {}) and not fresh.write("slot1", {}, true) and not fresh.erase("slot1")
		_expect(FileAccess.set_unix_permissions(path, permissions) == OK, "restore read access to " + target)
		_expect(blocked and refused, "unreadable " + target + " blocks recovery and all mutations")
		_expect(fresh.status("slot1") == ("ok" if target.is_empty() else "future"),
			"reload after permission repair inspects " + target)
		for name: String in names:
			_expect(FileAccess.file_exists(directory.path_join(name)), "keep " + name)
	var active := directory.path_join("slot1.2.sav")
	var permissions := FileAccess.get_unix_permissions(active)
	_expect(store.status("slot1") == "ok", "open readable generation")
	FileAccess.set_unix_permissions(active, 0)
	_expect(not store.write("slot1", {"retry": true}), "read failure blocks an ongoing autosave")
	FileAccess.set_unix_permissions(active, permissions)
	_expect(store.write("slot1", {"retry": true}), "same instance retries once readable")


func _test_version_width() -> void:
	var temp := DirAccess.create_temp("wide-header")
	var directory := temp.get_current_dir()
	var path := directory.path_join("slot1.1.sav")
	var store := Store.new(directory)
	var payload := {"count": 77}
	var suffix := _legacy(payload).slice(4)
	_expect(suffix[0] >= 48 and suffix[0] <= 57, "fixture digest starts with an ASCII digit")
	for header: String in ["ZGR1", "ZGR2"]:
		var bytes := header.to_ascii_buffer() + suffix
		FileAccess.open(path, FileAccess.WRITE).store_buffer(bytes)
		_expect(store.read("slot1") == payload, header + " digest digit is not part of the version")
		bytes[-1] ^= 1
		FileAccess.open(path, FileAccess.WRITE).store_buffer(bytes)
		_expect(store.status("slot1") == "corrupt", header + " damaged body is not a newer save")
	for header: String in ["ZGR10", "ZGR21", "ZGR100"]:
		for bytes in [header.to_ascii_buffer(), header.to_ascii_buffer() + suffix]:
			FileAccess.open(path, FileAccess.WRITE).store_buffer(bytes)
			_expect(store.status("slot1") == "future" and not store.erase("slot1"),
				header + " cannot be deleted")


func _test_rename_retry() -> void:
	var temp := DirAccess.create_temp("rename-retry")
	var directory := temp.get_current_dir()
	var main := directory.path_join("slot1.1.sav")
	var backup := directory.path_join("slot1.1.bak")
	var old := _legacy({"cash": 100})
	FileAccess.open(main, FileAccess.WRITE).store_buffer(old)
	# During the first backup verification, remove the pending main before its rename.
	var interrupt := func(_key: String, _data: Dictionary) -> bool:
		if FileAccess.file_exists(backup + ".tmp") and not FileAccess.file_exists(backup):
			DirAccess.remove_absolute(main + ".tmp")
		return true
	var store := Store.new(directory, interrupt)
	_expect(store.read("slot1") == {"cash": 100} and not store.write("slot1", {"cash": 200}),
		"failed main rename reported")
	_expect(FileAccess.get_file_as_bytes(main) == old and FileAccess.get_file_as_bytes(backup) == old,
		"backup rotated before the failed rename, original main intact")
	_expect(store.write("slot1", {"cash": 200}) and Store.new(directory).read("slot1") == {"cash": 200},
		"retry recognizes its own backup rotation without reloading")


func _test_case_aliases() -> void:
	for name: String in ["slot1.1.SAV", "SLOT1.1.bak", "Slot1.2.BaK"]:
		var temp := DirAccess.create_temp("case-alias")
		var directory := temp.get_current_dir()
		var path := directory.path_join(name)
		var future := "ZGR3".to_ascii_buffer()
		var store := Store.new(directory)
		FileAccess.open(path, FileAccess.WRITE).store_buffer(future)
		_expect(store.status("slot1") == "unreadable", name + " never looks empty")
		_expect(not store.write("slot1", {}, true), name + " blocks a restart")
		_expect(not store.erase("slot1"), name + " blocks an erase")
		_expect(FileAccess.file_exists(path) and FileAccess.get_file_as_bytes(path) == future,
			name + " remains untouched")
		_expect(store.write("slot2", {}), "case conflict affects only the matching slot")


func _test_post_write() -> void:
	for key: String in ["slot1", "records", "settings"]:
		for changed in [false, true]:
			var temp := DirAccess.create_temp("post-write")
			var directory := temp.get_current_dir()
			var main := directory.path_join(key + ".1.sav")
			var obstacle := directory.path_join(key + ".2.bak")
			# Block inspection just after the temp file is validated, without blocking rename.
			var interrupt := func(_key: String, _data: Dictionary) -> bool:
				if not FileAccess.file_exists(main) and FileAccess.file_exists(main + ".tmp"):
					DirAccess.make_dir_absolute(obstacle)
				return true
			var store := Store.new(directory, interrupt)
			_expect(store.status(key) == "empty" and store.write(key, {"revision": 1}), key + " committed")
			_expect(Store.new(directory).status(key) == "unreadable", "post-write inspection unavailable")
			_expect(not store.write(key, {"revision": 2}), "no writes during inspection failure")
			_expect(DirAccess.remove_absolute(obstacle) == OK, "restore inspection")
			var other := Store.new(directory)
			if changed:
				_expect(other.write(key, {"revision": 3}), "another writer advances during recovery")
				_expect(not store.write(key, {"revision": 2}) and other.read(key) == {"revision": 3},
					key + " retry cannot overwrite another writer")
			else:
				_expect(store.write(key, {"revision": 2}) and other.read(key) == {"revision": 2},
					key + " same writer can retry after inspection recovers")
