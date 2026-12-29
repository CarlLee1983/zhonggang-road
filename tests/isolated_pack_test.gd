extends SceneTree

# Run once per pack from an empty directory with core.pck as --main-pack.
var saves := DirAccess.create_temp("isolated-pack")


# Only replace the browser transport. Let the runtime resolve all dependencies.
func requestChapter(_pack: String, _blocking: bool) -> void:
	pass


func chapterReady(_pack: String) -> bool:
	return true


func chapterMounted(pack: String, ok: bool) -> void:
	if not ok:
		push_error("Cannot mount " + pack)


func _mount(path: String, replace: bool) -> bool:
	return ProjectSettings.load_resource_pack(OS.get_cmdline_user_args()[0].path_join(path.get_file()), replace)


func _initialize() -> void:
	await process_frame
	quit(0 if await _test() else 1)


func _test() -> bool:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not ProjectSettings.load_resource_pack(args[0].path_join("shared.pck"), false):
		push_error("Expected pack directory after --")
		return false
	var main = load("res://main.tscn").instantiate()
	main.chapters.window = self
	main.chapters.mount = _mount
	main.save_directory = saves.get_current_dir()
	root.add_child(main)
	await process_frame
	if main.menu.page != "title" or not main.sound.get_node("Music").playing:
		push_error("Expected the title and station music without chapter packs")
		return false
	print("Title loaded without chapters")
	var passed := false
	if args.size() == 1:
		var entry := {"date": "2026-12-29", "seconds": 60, "deaths": 0, "assisted": false}
		main.session.records.endings = {"port": entry, "ghost": entry, "true": entry}
		if not main.chapters.require("records"):
			return false
		main.menu.page = "records"
		await process_frame
		main.menu.journal_open = true
		await process_frame
		if not main.chapters.require("egg"):
			return false
		main.menu.page = "egg"
		await process_frame
		passed = main.menu.egg.NOTICE != null
	else:
		var pack := args[1]
		if main.chapters.require(pack):
			passed = await _visit(main, pack)
	main.queue_free()
	await process_frame
	OS.delay_msec(150)
	await process_frame
	return passed


func _visit(main, pack: String) -> bool:
	if pack == "chapter_07" and not (load("res://boss_vfx.gd").MUSEUM is Texture2D):
		push_error("Chapter 7 geyser and oar effects need the museum texture")
		return false
	if not main.session.start(main, 1):
		return false
	var route = load("res://route.gd")
	var visited := 0
	for stage: int in route.ORDER:
		var game = main.game
		if stage != 0:
			game.station = null
			game.traffic = null
			game.state = "clear"
			game.hero.pos.x = game.EXIT_X
			game.step(1.0 / 60, Vector2.RIGHT, false, false, false)
			main.session.observe(main)
		if game.stage != stage:
			push_error("Failed to set up stage %d" % stage)
			return false
		if pack == "chapter_%02d" % route.STOPS[stage].chapter:
			if not main.begin_slot(1, true) or main.chapters.waiting != "" or main.game.stage != stage:
				push_error("Cannot resume at stage %d" % stage)
				return false
			await process_frame
			await process_frame
			visited += 1
	if pack == "ending":
		var game = main.game
		game.state = "won"
		game.has_ticket = true
		game.has_photo = true
		game.has_manifest = true
		main.session.observe(main)
		if not main.begin_slot(1, true):
			push_error("Cannot resume the port save")
			return false
		# The first frames still show the dock before the ending takes over.
		await process_frame
		await process_frame
		if main.game.state != "won" or main.ending_time >= main.EndingView.CUT:
			push_error("Expected the port before the ending cut")
			return false
		if not main.game.record_flash() or not main.game.board_ship():
			push_error("Cannot board from the port save")
			return false
		for room in 6:
			game = main.game
			if room > 0:
				game.enemies.clear()
				game.state = "clear"
				game.hero.pos.x = game.EXIT_X
				game.step(1.0 / 60, Vector2.RIGHT, false, false, false)
			main.session.observe(main)
			if not main.begin_slot(1, true) or main.game.ghost_room != room:
				push_error("Cannot resume room %d" % room)
				return false
			await process_frame
			await process_frame
			visited += 1
	print("%s: %d locations resumed" % [pack, visited])
	return visited > 0
