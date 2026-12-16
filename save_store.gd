extends RefCounted

const KEYS := ["slot1", "slot2", "slot3", "records", "settings"]
const VERSION := 1

var _directory: String
var _validator: Callable
var _seen := {}


func _init(directory: String, validator := Callable()) -> void:
	_validator = validator
	_directory = directory


func status(key: String) -> String:
	return snapshot(key).status


func read(key: String) -> Dictionary:
	return snapshot(key).get("data", {})


func write(key: String, data: Dictionary, restart := false) -> bool:
	return _mutate(key, data, restart, false)


func erase(key: String) -> bool:
	return key in ["slot1", "slot2", "slot3"] and _mutate(key, {}, false, true)


func snapshot(key: String) -> Dictionary:
	var result := _load(key)
	_seen[key] = result.get("token")
	result.erase("token")
	result.erase("digest")
	return result


func _mutate(key: String, data: Dictionary, restart: bool, deleting: bool) -> bool:
	if key not in KEYS or DirAccess.make_dir_recursive_absolute(_directory) != OK:
		return false
	# Web tabs have isolated filesystems. The web shell holds the cross-tab lock.
	var native := not OS.has_feature("web")
	var lock := _directory.path_join(".%s.lock" % key)
	if native and DirAccess.make_dir_absolute(lock) != OK:
		return false
	var current := _load(key)
	var success := false
	if not _seen.has(key) or _seen[key] == current.token:
		_seen[key] = current.token
		success = _erase(key) if deleting else _write(key, data, restart, current.status)
		if success:
			snapshot(key)
	if native:
		DirAccess.remove_absolute(lock)
	return success


func _write(key: String, data: Dictionary, restart: bool, current: String) -> bool:
	if current not in ["ok", "empty", "recovered"]:
		return false
	var body := var_to_bytes(data)
	var bytes := ("ZGR%d" % VERSION).to_ascii_buffer() + _digest(body) + body
	var generation := _generation(key)
	var base := _base(key, generation)
	if _decode(key, base + ".bak").status == "future":
		return false
	# Commit a new generation first. A crash during cleanup cannot revive the old backup.
	if restart and current != "empty":
		if not _replace(key, _base(key, generation + 1) + ".sav", bytes):
			return false
		DirAccess.remove_absolute(base + ".bak")
		DirAccess.remove_absolute(base + ".sav")
		return true
	return _replace(key, base + ".sav", bytes, base + ".bak" if current == "ok" else "")


func _replace(key: String, path: String, bytes: PackedByteArray, backup := "") -> bool:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	var written := file.store_buffer(bytes)
	file.close()
	if written and _decode(key, temp).status == "ok":
		if backup.is_empty() or _replace(key, backup, FileAccess.get_file_as_bytes(path)):
			if DirAccess.rename_absolute(temp, path) == OK:
				return true
	DirAccess.remove_absolute(temp)
	return false


func _load(key: String) -> Dictionary:
	if key not in KEYS:
		return {"status": "corrupt"}
	var base := _base(key, _generation(key))
	var main := _decode(key, base + ".sav")
	# Tokens come from the same bytes as the read, even if another writer acts mid-read.
	main.token = [base, main.digest]
	if main.status in ["ok", "future"]:
		return main
	var backup := _decode(key, base + ".bak")
	main.token.append(backup.digest)
	backup.token = main.token
	if backup.status == "ok":
		backup.status = "recovered"
	return backup if backup.status != "empty" else main


func _decode(key: String, path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"status": "empty", "digest": ""}
	var bytes := FileAccess.get_file_as_bytes(path)
	var result := _parse(key, bytes)
	result.digest = _digest(bytes) if not bytes.is_empty() else PackedByteArray()
	return result


func _parse(key: String, bytes: PackedByteArray) -> Dictionary:
	if bytes.size() < 4 or bytes.slice(0, 3) != "ZGR".to_ascii_buffer():
		return {"status": "corrupt"}
	var version := bytes[3] - 48
	if version > VERSION and version <= 9:
		return {"status": "future"}
	if version != VERSION or bytes.size() <= 36:
		return {"status": "corrupt"}
	var body := bytes.slice(36)
	if _digest(body) != bytes.slice(4, 36):
		return {"status": "corrupt"}
	var data: Variant = bytes_to_var(body)
	if data is Dictionary and (_validator.is_null() or _validator.call(key, data)):
		return {"status": "ok", "data": data}
	return {"status": "corrupt"}


func _digest(body: PackedByteArray) -> PackedByteArray:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(body)
	return hash.finish()


func _base(key: String, generation: int) -> String:
	return _directory.path_join("%s.%d" % [key, generation])


func _files(key: String) -> Array[String]:
	var matches: Array[String] = []
	var folder := DirAccess.open(_directory)
	if folder:
		for name in folder.get_files():
			var parts := name.split(".")
			if parts.size() == 3 and parts[0] == key and parts[1].is_valid_int() and parts[2] in ["sav", "bak"]:
				matches.append(name)
	return matches


func _generation(key: String) -> int:
	var newest := 1
	for name in _files(key):
		newest = maxi(newest, name.get_slice(".", 1).to_int())
	return newest


func _erase(key: String) -> bool:
	# Delete the active main last so a failed cleanup cannot expose a stale generation.
	var active := _base(key, _generation(key)) + ".sav"
	for name in _files(key):
		var path := _directory.path_join(name)
		if path != active and DirAccess.remove_absolute(path) != OK:
			return false
	return not FileAccess.file_exists(active) or DirAccess.remove_absolute(active) == OK
