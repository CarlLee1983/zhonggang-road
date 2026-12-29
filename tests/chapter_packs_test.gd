# Run outside the project directory so local files cannot mask missing PCK entries.
extends SceneTree


func _initialize() -> void:
	quit(0 if _test_packs() else 1)


func _owner(usage: Array) -> String:
	if "core" in usage:
		return "core"
	if "shared" in usage:
		return "shared"
	if usage.size() > 1:
		return "shared" if "1" in usage else "late_shared"
	if usage == ["ending"]:
		return "ending"
	return "chapter_%02d" % int(usage[0])


func _test_packs() -> bool:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		push_error("Expected pack directory and chapter manifest after --")
		return false
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	if not manifest is Dictionary or manifest.size() != 402:
		push_error("Expected 402 mapped assets")
		return false
	var overrides_path := args[1].get_base_dir().path_join("pack_overrides.json.txt")
	var overrides = JSON.parse_string(FileAccess.get_file_as_string(overrides_path))
	if not overrides is Dictionary:
		push_error("Expected asset pack overrides")
		return false
	var packs := ["core", "shared", "chapter_01", "late_shared", "city", "deferred", "egg", "records"]
	for chapter in range(2, 9):
		packs.append("chapter_%02d" % chapter)
	packs.append("ending")

	var pending := {}
	for source: String in manifest:
		pending["res://" + source] = overrides.get(source, _owner(manifest[source]))
	for pack: String in packs:
		if pack != "core" and not ProjectSettings.load_resource_pack(args[0].path_join(pack + ".pck")):
			push_error("Cannot mount " + pack)
			return false
		var before := pending.size()
		for path: String in pending.keys():
			var text := path.ends_with(".txt")
			if pending[path] != pack:
				var visible := FileAccess.file_exists(path) if text else ResourceLoader.exists(path)
				if visible:
					push_error("%s visible after %s, before %s" % [path, pack, pending[path]])
					return false
				continue
			var loaded := not FileAccess.get_file_as_string(path).is_empty() if text else load(path) != null
			if not loaded:
				push_error("Cannot read %s from %s" % [path, pack])
				return false
			pending.erase(path)
		print("%s: %d assets loaded" % [pack, before - pending.size()])
	if not pending.is_empty() or not load("res://main.tscn") is PackedScene:
		push_error("Incomplete asset coverage or missing main scene")
		return false
	print("Chapter packs: %d assets and main scene loaded" % manifest.size())
	return true
