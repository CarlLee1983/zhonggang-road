extends SceneTree

const Main = preload("res://main.tscn")
var temp := DirAccess.create_temp("station-journal")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _open(slot: int) -> Node:
	var main := Main.instantiate()
	main.save_directory = temp.get_current_dir()
	root.add_child(main)
	main.set_physics_process(false)
	_expect(main.session.start(main, slot), "start slot %d" % slot)
	return main


func _run() -> void:
	await _journal_pages()
	for slot in [1, 2, 3]:
		var main := _open(slot)
		var game = main.game
		if slot > 1:
			_expect(main.session.records.get("journal", []) == ["巷口炒麵"], "food shared across slots")
		game.noodle_alley = game.hero.pos
		game.step(0.016, Vector2.ZERO, false, false, false)
		main.session.observe(main)
		main.session.observe(main)
		_expect(main.session.records.get("journal", []) == ["巷口炒麵"], "food recorded once")
		_expect(main.session.slots[slot - 1].clues == 0 and main.session.records.get("unlocks", []).is_empty(),
			"journal grants neither clues nor unlocks")
		if slot == 3:
			game.station.cleared = 2
			for feet in game.LUGGAGE:
				game.hero.pos = feet
				game.step(0.016, Vector2.ZERO, false, false, false)
				main.session.observe(main)
			_expect(main.session.records.get("journal", []).size() == 3, "event and postcard recorded")
		main.free()
	if not _street_discoveries():
		failures += 1
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("Station journal failures: ", failures)
	quit(int(failures > 0))


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _street_discoveries() -> bool:
	temp = DirAccess.create_temp("street-journal")
	var titles := {1: "阿凱的最高分", 4: "最後一號", 28: "整點報時"}
	for slot in [1, 2, 3]:
		var main := _open(slot)
		var game = main.game
		if slot > 1:
			_expect(main.session.records.journal == titles.values(), "all three discoveries shared at startup")
			_expect(not game.has_plaza_shadow and not game.has_movie, "new runs do not inherit clues")
		for stage in titles:
			# Feed the discovery emitted by the street event into the save session.
			for transition in 3:
				if game.stage == stage:
					break
				game.station = null
				game.state = "clear"
				game.hero.pos.x = game.EXIT_X
				game.step(0.016, Vector2.RIGHT, false, false, false)
			_expect(game.stage == stage, "enter street %d" % stage)
			game.street_events.discovery = titles[stage]
			main.session.observe(main)
			main.session.observe(main)
			_expect(main.session.records.journal.count(titles[stage]) == 1, "record %s once" % titles[stage])
			_expect(main.session.slots[slot - 1].clues == 0, "discovery does not advance the ending")
		_expect(not main.session.failed, "all discoveries committed to disk")
		game.has_movie = true
		main.session.observe(main)
		_expect(main.session.slots[slot - 1].clues == 1, "movie remains local to the current run")
		main.free()
	return true


func _journal_pages() -> void:
	var main := Main.instantiate()
	main.save_directory = temp.get_current_dir()
	root.add_child(main)
	await process_frame
	await _keys([KEY_DOWN, KEY_J, KEY_RIGHT])
	_expect(main.menu.page == "records" and main.menu.journal_open, "right opens journal")
	_expect(main.menu.get("journal_page") == 0, "old city is first")
	await _keys([KEY_UP])
	_expect(main.menu.get("journal_page") == 2, "up wraps to guardians")
	await _keys([KEY_DOWN, KEY_DOWN])
	_expect(main.menu.get("journal_page") == 1, "down wraps to city then errands")
	await _keys([KEY_LEFT, KEY_UP])
	_expect(not main.menu.journal_open and main.menu.get("journal_page") == 1, "records ignore page keys")
	await _keys([KEY_RIGHT, KEY_ESCAPE, KEY_J, KEY_LEFT])
	_expect(main.menu.journal_open and main.menu.get("journal_page") == 0, "reopening resets the page")
	main.free()


func _keys(codes: Array) -> void:
	for code in codes:
		for down in [true, false]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			event.pressed = down
			Input.parse_input_event(event)
			Input.flush_buffered_events()
			await physics_frame
