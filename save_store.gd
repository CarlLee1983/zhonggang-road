extends RefCounted

const KEYS := ["slot1", "slot2", "slot3", "records", "settings"]

var _directory: String
var _validator: Callable
var _future: Callable
var _seen := {}


func _init(directory: String, validator := Callable(), future := Callable()) -> void:
	_validator = validator
	_future = future
	_directory = directory


func _version(key: String) -> int:
	return 1 if key == "settings" else 2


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
	if current.status not in ["future", "unreadable"] and (not _seen.has(key) or _seen[key] == current.token):
		success = _erase(key, current.token) if deleting else _write(key, data, restart, current)
		# Track only our own successful renames/removals, even on partial failure.
		# A second directory read could fail or adopt an unrelated writer's change.
		_seen[key] = current.token
	if native:
		DirAccess.remove_absolute(lock)
	return success


func _write(key: String, data: Dictionary, restart: bool, current: Dictionary) -> bool:
	if current.status not in ["ok", "empty", "recovered"]:
		return false
	var body := var_to_bytes(data)
	var bytes := ("ZGR%d" % _version(key)).to_ascii_buffer() + _digest(body) + body
	var token: Dictionary = current.token
	var generation := _generation(token.keys())
	var base := _base(key, generation)
	# Commit a new generation first. A crash during cleanup cannot revive the old backup.
	if restart and current.status != "empty":
		if not _replace(key, _base(key, generation + 1) + ".sav", bytes, token):
			return false
		_remove(base + ".bak", token)
		_remove(base + ".sav", token)
		return true
	return _replace(key, base + ".sav", bytes, token, base + ".bak" if current.status == "ok" else "")


func _replace(key: String, path: String, bytes: PackedByteArray, token: Dictionary, backup := "") -> bool:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	var written := file.store_buffer(bytes)
	file.close()
	if written:
		var staged := _decode(key, temp)
		if staged.status == "ok" and (backup.is_empty() or _replace(key, backup, FileAccess.get_file_as_bytes(path), token)):
			if DirAccess.rename_absolute(temp, path) == OK:
				token[path.get_file()] = staged.digest
				return true
	DirAccess.remove_absolute(temp)
	return false


func _load(key: String) -> Dictionary:
	if key not in KEYS:
		return {"status": "corrupt"}
	var files: Array[String] = []
	if not _list_files(key, files):
		return {"status": "unreadable"}
	var base := _base(key, _generation(files))
	var main := {"status": "empty"}
	var backup := {"status": "empty"}
	var token := {}
	# Recovery only considers the newest run. Erase can touch every generation.
	for name in files:
		var path := _directory.path_join(name)
		var save := _decode(key, path)
		if save.status in ["future", "unreadable"]:
			return {"status": save.status}
		token[name] = save.digest
		if path == base + ".sav":
			main = save
		elif path == base + ".bak":
			backup = save
	if main.status != "ok" and backup.status != "empty":
		main = backup
		if main.status == "ok":
			main.status = "recovered"
	main.token = token
	return main


func _decode(key: String, path: String) -> Dictionary:
	# The path was enumerated. A failed or short read cannot authorize recovery.
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"status": "unreadable"}
	var length := file.get_length()
	if length < 0 or file.get_error() != OK:
		return {"status": "unreadable"}
	var bytes := file.get_buffer(length) if length > 0 else PackedByteArray()
	if bytes.size() != length or file.get_error() != OK:
		return {"status": "unreadable"}
	var result := _parse(key, bytes)
	result.digest = _digest(bytes) if not bytes.is_empty() else PackedByteArray()
	return result


func _parse(key: String, bytes: PackedByteArray) -> Dictionary:
	if bytes.size() < 4 or bytes.slice(0, 3) != "ZGR".to_ascii_buffer():
		return {"status": "corrupt"}
	var version := bytes[3] - 48
	if version < 1 or version > 9:
		return {"status": "corrupt"}
	if version > _version(key):
		return {"status": "future"}
	# Existing headers have no separator. A valid one-digit digest always wins.
	var body := bytes.slice(36)
	if body.is_empty() or _digest(body) != bytes.slice(4, 36):
		return {"status": "future" if _wider_version(bytes) else "corrupt"}
	var data: Variant = bytes_to_var(body)
	if not data is Dictionary:
		return {"status": "corrupt"}
	if not _future.is_null() and _future.call(key, data):
		return {"status": "future"}
	if _validator.is_null() or _validator.call(key, data):
		return {"status": "ok", "data": data}
	return {"status": "corrupt"}


func _wider_version(bytes: PackedByteArray) -> bool:
	var end := 4
	while end < bytes.size() and bytes[end] >= 48 and bytes[end] <= 57:
		end += 1
	if end == 4:
		return false
	if end == bytes.size():
		return true
	# Up to 32 leading digits can belong to the digest before the encoded Dictionary.
	for start in range(maxi(5, end - 32), mini(end + 1, bytes.size() - 32)):
		if _digest(bytes.slice(start + 32)) == bytes.slice(start, start + 32):
			return true
	return false


func _digest(body: PackedByteArray) -> PackedByteArray:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(body)
	return hash.finish()


func _base(key: String, generation: int) -> String:
	return _directory.path_join("%s.%d" % [key, generation])


func _list_files(key: String, matches: Array[String]) -> bool:
	var folder := DirAccess.open(_directory)
	if folder == null and DirAccess.make_dir_recursive_absolute(_directory) == OK:
		folder = DirAccess.open(_directory)
	if folder == null or folder.list_dir_begin() != OK:
		return false
	var name := folder.get_next()
	while not name.is_empty():
		# A differently cased filename may alias a canonical path on another filesystem.
		var lower := name.to_lower()
		var parts := lower.split(".")
		if parts.size() == 3 and parts[0] == key and parts[1].is_valid_int() and parts[2] in ["sav", "bak"]:
			if lower != name or folder.current_is_dir():
				return false
			matches.append(name)
		name = folder.get_next()
	folder.list_dir_end()
	return true


func _generation(files: Array) -> int:
	var newest := 1
	for name: String in files:
		newest = maxi(newest, name.get_slice(".", 1).to_int())
	return newest


func _remove(path: String, token: Dictionary) -> bool:
	var name := path.get_file()
	if not token.has(name):
		return true
	if DirAccess.remove_absolute(path) != OK:
		return false
	token.erase(name)
	return true


func _erase(key: String, token: Dictionary) -> bool:
	# Only erase files checked under the lock. Remove older runs before the active pair.
	var files: Array = token.keys()
	var active := _base(key, _generation(files))
	for name: String in files:
		var path := _directory.path_join(name)
		if path != active + ".sav" and path != active + ".bak" and not _remove(path, token):
			return false
	return _remove(active + ".bak", token) and _remove(active + ".sav", token)
