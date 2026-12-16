extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main := preload("res://main.tscn").instantiate()
	preload("res://tests/test_game.gd").mount(root, main)
	var font := main.font as FontFile
	if font == null or font.allow_system_fallback:
		push_error("The game must use a bundled font with system fallback disabled.")
		main.queue_free()
		await process_frame
		quit(1)
		return
	var codepoints := {}
	for codepoint in range(32, 127):
		codepoints[codepoint] = true
	for directory in ["res://", "res://tests/"]:
		for file in DirAccess.get_files_at(directory):
			if file.get_extension() != "gd":
				continue
			var source := FileAccess.get_file_as_string(directory + file)
			for index in source.length():
				var codepoint := source.unicode_at(index)
				if codepoint >= 127:
					codepoints[codepoint] = true
	var missing := ""
	for codepoint: int in codepoints:
		if not font.has_char(codepoint):
			missing += String.chr(codepoint)
	if missing.is_empty():
		print("Bundled font covers ", codepoints.size(), " script and ASCII characters.")
	else:
		push_error("Bundled font is missing glyphs for %s" % missing)
	main.queue_free()
	await process_frame
	quit(int(not missing.is_empty()))
