extends SceneTree

const Main = preload("res://main.tscn")
const Session = preload("res://run_session.gd")
const Route = preload("res://route.gd")
const DT := 1.0 / 60.0

var failed := 0
var temp := DirAccess.create_temp("run-session")


func _initialize() -> void:
	_run.call_deferred()


func _open() -> Node:
	var scene := Main.instantiate()
	scene.save_directory = temp.get_current_dir()
	root.add_child(scene)
	return scene


func _run() -> void:
	var main := _open()
	_expect(main.session.start(main, 1), "start first file")
	var game = main.game
	var blocked := temp.get_current_dir().path_join("slot1.1.sav.tmp")
	_expect(DirAccess.make_dir_absolute(blocked) == OK, "block first plaza save")
	game.cash = 500
	game.hero.hp = 35
	game.state = "clear"
	game.station.cleared = game.station.waves.size()
	game.hero.pos.x = game.station.exit_x
	main.run_time = 26.0
	main._attempt_started_at = main.run_time
	game.step(0.1, Vector2.RIGHT, false, false, false)
	main.session.observe(main)
	_expect(main.session.saved_location(1) == "台中車站", "failed move keeps saved location")
	DirAccess.remove_absolute(blocked)
	main.session.retry()
	_expect(main.session.saved_location(1) == "第一廣場", "retry advances saved location")
	var waves: Array = game.station.waves.duplicate(true)
	game.step(0.1, Vector2.ZERO, false, false, false)
	game.cash += 300
	game.enemies_defeated += 5
	main.run_time += 50
	main.session.observe(main)
	main.free()
	main = _open()
	_expect(main.session.latest() == 1 and main.session.resume_run(main, 1), "resume latest")
	_expect(main.game.stage == 1 and main.game.station.waves == waves, "same plaza lineup")
	_expect(main.game.cash == 500 and main.game.enemies_defeated == 5, "entry cash and cumulative kills")
	_expect(main.run_time == 26 and main._attempt_started_at == 26, "discard partial fight time")
	game = main.game
	game.step(0.1, Vector2.ZERO, false, false, false)
	game.deaths += 1
	game.state = "lost"
	main.session.observe(main)
	game.retry_checkpoint()
	main.session.observe(main)
	main.free()
	main = _open()
	_expect(main.session.resume_run(main, 1) and main.game.hero.hp == 35, "C healing does not overwrite settled HP")
	game = main.game
	game.stage = 27
	game.station = null
	game.state = "won"
	game.has_ticket = true
	game.has_photo = true
	game.has_manifest = true
	game.rating.peak = 5
	game.rating.best = 21
	_expect(DirAccess.make_dir_absolute(blocked) == OK, "block boarding save")
	main.session.observe(main)
	_expect(main.session.slots[0].location == "台中港・等待登船", "save before boarding")
	_expect(not main.session.start(main, 1) and not main.session.erase(1), "protect pending boarding")
	DirAccess.remove_absolute(blocked)
	main.session.retry()
	var waiting: Dictionary = main.session.slots[0].duplicate(true)
	_expect("台中彩蛋" in main.session.records.get("unlocks", []) and main.session.records.get("total") == 0, "unlock only")
	main.free()
	main = _open()
	_expect(main.session.resume_run(main, 1), "waiting for boarding is playable")
	game = main.game
	_expect(game.record_flash() and game.board_ship(), "replay ship intro")
	main._deck_started_at = main.run_time
	main.session.observe(main)
	var chapters: Array = main.session.slots[0].chapters
	_expect(chapters.size() == 9 and chapters[7] == {"peak":5, "best":21}, "chapter eight results survive boarding")
	var blocker := temp.get_current_dir().path_join("records.1.sav.tmp")
	_expect(DirAccess.make_dir_absolute(blocker) == OK, "block permanent storage")
	game.ghost_room = 5
	game.state = "won"
	main.session.observe(main)
	_expect(main.session.failed and main.session.latest() == 0, "finished even with pending records")
	_expect(not main.session.erase(1) and not main.session.start(main, 1), "protect pending collection")
	main.free()
	DirAccess.remove_absolute(blocker)
	for read in 2:
		main = _open()
		_expect(main.session.records.get("total") == 1 and main.session.records.endings.has("ghost"), "settle once after interrupted records write")
		_expect(main.session.slots[0].ending == "ghost" and not main.session.resume_run(main, 1), "finished file stays closed")
		main.free()
	FileAccess.open(temp.get_current_dir().path_join("records.1.sav"), FileAccess.WRITE).store_8(0)
	main = _open()
	_expect("破關紀錄" in main.session.warning and main.session.records.total == 1, "notify on records recovery")
	_expect(main.session.start(main, 2), "start another slot")
	var slot_blocker := temp.get_current_dir().path_join("slot2.1.sav.tmp")
	_expect(DirAccess.make_dir_absolute(slot_blocker) == OK, "block autosave")
	main.game.enemies_defeated = 1
	main.session.observe(main)
	_expect(main.session.failed and "存檔失敗" in main.session.warning, "warn about unsaved progress")
	DirAccess.remove_absolute(slot_blocker)
	main.session.retry()
	_expect(not main.session.failed, "retry saves current state")
	main.free()
	main = _open()
	_expect(main.session.resume_run(main, 2) and main.game.enemies_defeated == 1, "retry persisted")
	game = main.game
	game.station = null
	game.stage = 1
	game.state = "clear"
	game.cash = 500
	game.hero.pos.x = game.EXIT_X
	game.step(0.1, Vector2.RIGHT, false, false, false)
	main.session.observe(main)
	game.buy(1)
	main.run_time = 40.0
	main.session.observe(main)
	main.free()
	main = _open()
	_expect(main.session.resume_run(main, 2) and main.game.hero.max_hp == 115 and main.run_time == 40, "persist purchases")
	game = main.game
	game.hero.pos.x = game.EXIT_X
	game.step(0.1, Vector2.RIGHT, false, false, false)
	main._attempt_started_at = main.run_time
	main.session.observe(main)
	game.state = "lost"
	game.deaths += 1
	main.session.observe(main)
	game.retry_checkpoint()
	main.session.observe(main)
	main.free()
	main = _open()
	_expect(main.session.resume_run(main, 2) and main.game.stage == 2 and main.game.cash == 500 and main.game.deaths == 1, "B saves shop return and losses")
	var final_block := temp.get_current_dir().path_join("slot2.1.sav.tmp")
	_expect(DirAccess.make_dir_absolute(final_block) == OK, "block final save")
	game = main.game
	game.stage = 25
	game.state = "clear"
	for stop in [26, 27]:
		game.hero.pos.x = game.EXIT_X
		game.step(0.1, Vector2.RIGHT, false, false, false)
		_expect(game.stage == stop, "reach final checkpoint")
	game.state = "won"
	main.session.observe(main)
	main.session.retry()
	_expect(not main.session.erase(2) and not main.session.start(main, 2), "protect pending ending")
	var other := _open()
	_expect(other.session.records.total == 1 and other.session.latest() == 2, "no permanent result until final save commits")
	other.free()
	DirAccess.remove_absolute(final_block)
	main.session.retry()
	main.free()
	main = _open()
	_expect(main.session.records.total == 2 and main.session.latest() == 0, "retry commits final slot then records")
	var damaged: Dictionary = main.session.slots[0].duplicate(true)
	var forged := damaged.duplicate(true)
	for flag in ["has_ship_shadow", "has_wuqi_warning", "has_plaza_shadow"]:
		forged.checkpoint.checkpoint[flag] = true
		forged.checkpoint.progress[flag] = true
	forged.checkpoint.progress.has_movie = true
	forged.clues = 8
	forged.ending = "true"
	damaged.chapters[0] = {}
	main.free()
	temp = DirAccess.create_temp("invalid-ending")
	waiting.ending = "true"
	var poison := preload("res://save_store.gd").new(temp.get_current_dir())
	_expect(poison.write("slot1", waiting), "false true ending fixture")
	_expect(poison.write("slot2", forged), "contradictory ship clues fixture")
	main = _open()
	_expect(main.session.statuses[1] == "corrupt" and main.session.records.is_empty(), "ship clues must match the deck")
	_expect(main.session.statuses[0] == "corrupt" and main.session.records.is_empty(), "contradictory ending must not unlock rewards")
	main.free()
	temp = DirAccess.create_temp("invalid-session")
	var store := preload("res://save_store.gd").new(temp.get_current_dir())
	_expect(store.write("slot3", damaged), "malformed chapter fixture")
	_expect(store.write("settings", {"volumes": []}), "malformed preferences fixture")
	_expect(store.write("records", {"endings": 1}), "malformed records fixture")
	main = _open()
	_expect(main.session.settings.is_empty() and main.session.records.is_empty() and main.session.statuses[2] == "corrupt" and "異常" in main.session.warning, "isolate malformed data with valid checksum")
	main.free()
	temp = DirAccess.create_temp("semantic-recovery")
	store = preload("res://save_store.gd").new(temp.get_current_dir())
	var original := {"volumes": [35, 40, 50, 60], "shake": true, "quiet": true, "fullscreen": false}
	_expect(store.write("settings", original) and store.write("settings", {"volumes": []}), "bad primary with valid backup")
	main = _open()
	_expect(main.session.settings == original and "已回復" in main.session.warning, "recover malformed primary")
	main.session.save_settings(main.default_settings())
	main.free()
	DirAccess.remove_absolute(temp.get_current_dir().path_join("settings.1.sav"))
	main = _open()
	_expect(main.session.settings == original, "writing after recovery keeps the good backup")
	main.free()
	temp = DirAccess.create_temp("segment-session")
	main = _open()
	_expect(main.session.start(main, 1), "start segment session")
	game = main.game
	game.hero.hp = 12
	game.energy = 16
	game.attack_bonus = 3
	for frame in 1200:
		if game.station.cleared == 3:
			break
		game.hero.pos.x = game.station.waves[game.station.cleared].at
		game.step(1.0 / 60, Vector2.RIGHT, false, false, false)
		if game.station.cleared == 2 and game.energy == 16 and game.can_special():
			_expect(game.use_special(0.0, Vector2.ZERO, 1), "power up before the first checkpoint")
		game.enemies.clear()
		main.run_time += 1.0 / 60
		main.session.observe(main)
	_expect(main.session.slots[0].cash == 100, "save wave three without extra kills")
	_expect(game.power_time > 0.0 and game.energy == 8, "crossing a segment keeps live power and spends one bar")
	var power_left: float = game.power_time
	for point in game.remaining_luggage():
		game.hero.pos = point
		game.step(1.0 / 60, Vector2.ZERO, false, false, false)
		main.run_time += 1.0 / 60
		main.session.observe(main)
	var saved_time: float = main.run_time
	var saved_hp: int = game.hero.hp
	_expect(main.session.saved_location(1) == "台中車站 第4波", "the save label names the next wave")
	_expect(game.power_time == power_left and not main.session.slots[0].checkpoint.progress.has("power_time"),
		"exploration stops the timer without saving temporary power")
	_reload(main)
	_expect(main.game.power_time == 0.0 and main.game.energy == 8 and main.game.attack_bonus == 3,
		"resuming in the same window clears power, keeps growth and does not refund the spent bar")
	main.free()
	main = _open()
	_expect(main.session.resume_run(main, 1) and main.game.station.cleared == 3
		and main.game.cash == 160 and main.game.hero.hp == saved_hp
		and is_equal_approx(main.run_time, saved_time), "save late exploration payout before quitting")
	game = main.game
	_expect(game.power_time == 0.0 and game.energy == 8 and game.attack_bonus == 3,
		"reopening the slot restores energy and growth without power")
	_expect(game.luggage_count() == 3 and game.remaining_luggage().is_empty(), "completed bags stay collected")
	game.step(1.0 / 60, Vector2.ZERO, false, false, false)
	game.state = "lost"
	game.retry_checkpoint()
	_expect(game.cash == 160 and game.luggage_count() == 3, "retry keeps the settled bonus once")
	for frame in 3600:
		if game.state == "clear":
			break
		game.hero.pos.x = game.station.waves[game.station.cleared].at
		game.step(1.0 / 60, Vector2.RIGHT, false, false, false)
		game.enemies.clear()
		main.run_time += 1.0 / 60
		main.session.observe(main)
	var reopened := preload("res://run_session.gd").new(temp.get_current_dir())
	_expect(reopened.saved_location(1) == "第一廣場" and reopened.resume_run(main, 1)
		and main.game.stage == 1 and main.game.cash == 450, "save passage and one bonus before walking out")
	main.free()
	await _unreadable_slot()
	_layout_recovery()
	for stage in [7, 19, 29]:
		_district_exit(stage)
	if not _bridge_exits():
		failed += 1
	if not _street_exits():
		failed += 1
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("Session failures: ", failed)
	quit(1 if failed else 0)


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		printerr(label)


func _reload(main: Node) -> void:
	main.session = Session.new(temp.get_current_dir())
	_expect(main.session.resume_run(main, 1), "resume the saved street from disk")


func _bridge_exits() -> bool:
	temp = DirAccess.create_temp("bridge-exits")
	var main := _open()
	main.set_physics_process(false)
	for path: String in ["photo", "pass", "no ticket"]:
		var ticket := path != "no ticket"
		var ask := path == "photo"
		_expect(main.session.start(main, 1), "start bridge path: " + path)
		var game = main.game
		game.stage = 16
		game.station = null
		game.state = "clear"
		game.has_ticket = ticket
		game.cash = 500
		game.hero.pos.x = game.EXIT_X
		game.step(DT, Vector2.RIGHT, false, false, false)
		game.buy(3)
		game.buy(4)
		game.hero.pos.x = game.EXIT_X
		game.step(DT, Vector2.RIGHT, false, false, false)
		main.session.observe(main)
		game.hero.pos.x = game.station.waves[0].at
		game.step(DT, Vector2.RIGHT, false, false, false)
		game.hero.hp = 23
		game.energy = 5
		game.enemies[0].pos = game.hero.pos + Vector2(60, 0)
		game.enemies[0].hp = 36
		game.step(DT, Vector2.ZERO, true, false, false)
		_expect(game.state == "dialogue" and game.rating.best == 1, "jab starts bridge dialogue")
		main.run_time = 42.5
		main.session.observe(main)
		_expect(main.session.saved_location(1) == "女鬼橋", "unanswered dialogue stays on the bridge")
		game.answer_ghost(ask)
		main.session.observe(main)
		_expect(game.stage == Route.BRIDGE_STAGE and game.state == "clear" and game.cash == 170
			and game.enemies_defeated == 0, "peaceful answer leaves the exit walk playable")
		for reopen in 2:
			_reload(main)
			var run: Dictionary = main.session.slots[0]
			_expect(main.session.saved_location(1) == "東海大學" and game.stage == 18
				and game.chapter_boss != null and game.has_ticket == ticket and game.has_photo == ask
				and run.clues == int(ticket) + int(ask), "resume the chosen answer before walking out: " + path)
			_expect(main.run_time == 42.5 and run.chapter == 5 and run.chapters[4].best == 1
				and game.rating.best == 1 and game.rating.hits == 0 and game.hero.hp == 23 and game.energy == 6
				and game.cash == 170 and game.enemies_defeated == 0 and game.supply_damage_scale == 0.8
				and game.supply_attack_scale == 1.2, "settle bridge time and resources exactly once: " + path)
	main.free()
	return true


func _street_exits() -> bool:
	temp = DirAccess.create_temp("street-exits")
	var main := _open()
	main.set_physics_process(false)
	for stage in [1, 4, 28]:
		for path in (["museum"] if stage == 28 else ["unseen", "seen", "skip"]):
			_expect(main.session.start(main, 1), "start %s path" % path)
			var game = main.game
			game.cash = 500
			game.hero.hp = 40
			game.station = null
			game.stage = {1: 0, 4: 1, 28: 4}[stage]
			for transition in 3:
				if game.stage == stage:
					break
				game.state = "clear"
				game.hero.pos.x = game.EXIT_X
				game.step(DT, Vector2.RIGHT, false, false, false)
			_expect(game.stage == stage, "reach street %d" % stage)
			# Start at the final segment with the elite advance already paid.
			var data: Dictionary = game.checkpoint_data()
			data.segment_wave = 9
			data.segment_advance = 50
			data.progress.cash = 770
			_expect(game.resume_checkpoint(data), "enter wave ten")
			main.session.observe(main)
			var title: String = Route.STOPS[stage].name
			_expect(main.session.saved_location(1) == title + " 第10波", "resume label names the next wave")
			for frame in 1200:
				if game.state == "clear":
					break
				game.hero.pos.x = game.station.waves[game.station.cleared].at
				game.step(DT, Vector2.RIGHT, false, false, false)
				game.enemies.clear()
				main.run_time += DT
				main.session.observe(main)
			_expect(game.stage == stage and game.state == "clear" and game.cash == 890, "settle before crossing")
			if path == "museum":
				_reload(main)
				_expect(main.game.stage == 6 and main.game.museum != null and main.game.cash == 890,
					"save museum boss before walking inside")
				continue
			_expect(main.session.saved_location(1) == title + " 已清場", "label the cleared exit")
			if path != "skip":
				if path == "seen":
					_expect(game.review_clue(), "review before leaving")
					main.session.observe(main)
				var saved_time: float = main.run_time
				_reload(main)
				game = main.game
				_expect(game.stage == stage and game.state == "clear" and game.enemies.is_empty()
					and game.hero.pos.x < game.station.exit_x and game.cash == 890
					and is_equal_approx(main.run_time, saved_time), "resume inside the cleared exit without paying twice")
				_expect(main.session.slots[0].clues == int(path == "seen"), "retain only reviewed clues")
				if path == "unseen":
					_expect(game.review_clue(), "review after reopening")
					main.session.observe(main)
			for frame in 120:
				game.step(DT, Vector2.RIGHT, false, false, false)
				main.session.observe(main)
				if game.stage != stage:
					break
			_expect(game.stage == stage + 1, "held right reaches the rest stop within two seconds")
			_reload(main)
			_expect(main.game.stage == stage + 1 and main.game.cash == 890
				and main.game.has_movie == (stage == 4 and path != "skip")
				and main.game.has_plaza_shadow == (stage == 1 and path != "skip"),
				"%s path saves the correct clue and rest stop at %s" % [path, title])
	main.free()
	return true


func _unreadable_slot() -> void:
	temp = DirAccess.create_temp("unreadable-slot")
	var path := temp.get_current_dir().path_join("slot1.1.sav")
	_expect(DirAccess.make_dir_absolute(path) == OK, "unreadable save path")
	var main := _open()
	await process_frame
	_expect(main.session.statuses[0] == "unreadable" and "無法讀取" in main.session.warning,
		"report inaccessible file instead of recovering or offering deletion")
	for press in 2:
		for down in [true, false]:
			var event := InputEventKey.new()
			event.physical_keycode = KEY_J
			event.pressed = down
			Input.parse_input_event(event)
			Input.flush_buffered_events()
			await process_frame
	_expect(main.menu.page == "slots" and main.session.active == 0,
		"unreadable slot does not open the restart or delete menu")
	_expect(not main.session.start(main, 1) and not main.session.erase(1),
		"unreadable slot cannot restart or erase")
	DirAccess.remove_absolute(path)
	main.session = Session.new(temp.get_current_dir())
	_expect(main.session.start(main, 1), "slot usable after repair and reload")
	main.free()


func _layout_recovery() -> void:
	temp = DirAccess.create_temp("layout-recovery")
	var directory := temp.get_current_dir()
	var main := _open()
	_expect(main.session.start(main, 1), "layout fixture")
	var original: Dictionary = main.session.slots[0].duplicate(true)
	var later := original.duplicate(true)
	later.checkpoint.street_layout = "district-7-99"
	var store := preload("res://save_store.gd").new(directory)
	_expect(store.write("slot1", later) and store.write("slot2", later) and store.write("slot2", original),
		"unknown layout in main and in backup")
	var mismatch := original.duplicate(true)
	mismatch.checkpoint.merge({"street_layout": "taichung-12", "stage": 1, "segment_wave": 3}, true)
	_expect(store.write("slot3", mismatch), "known layout attached to the wrong street")
	var session := Session.new(directory)
	_expect(session.statuses == ["future", "future", "corrupt"] and "需要較新版本" in session.warning,
		"unknown layouts take precedence over recovery, mismatched known segments are corrupt")
	_expect(session.latest() == 0 and not session.start(main, 2) and not session.erase(1),
		"future main and backup cannot be resumed, restarted or erased")
	_expect(session.erase(3), "explicit deletion allowed for a known malformed checkpoint")
	var path := directory.path_join("slot1.1.sav")
	_expect(FileAccess.file_exists(path), "future main preserved")
	if FileAccess.file_exists(path):
		var bytes := FileAccess.get_file_as_bytes(path)
		bytes[4] ^= 1
		FileAccess.open(path, FileAccess.WRITE).store_buffer(bytes)
		session = Session.new(directory)
		_expect(session.statuses[0] == "recovered" and session.slots[0] == original,
			"a bad digest makes even an unknown layout recoverable")
	main.free()


func _district_exit(stage: int) -> void:
	temp = DirAccess.create_temp("district-exit")
	var main := _open()
	main.set_physics_process(false)
	_expect(main.session.start(main, 1), "start district %d" % stage)
	var game = main.game
	game.station = null
	game.cash = 500
	# Take the previous shop snapshot, then cross the chapter boss exit.
	for previous in {7: [4, 6], 19: [16, 18], 29: [22, 24]}[stage]:
		game.stage = previous
		game.state = "clear"
		game.hero.pos.x = game.EXIT_X
		game.step(DT, Vector2.RIGHT, false, false, false)
	_expect(game.stage == stage, "enter district %d" % stage)
	game.hero.hp = 61 if stage == 19 else 22
	game.cash = 735
	game.has_manifest = stage == 29
	if stage == 7:
		game.street_events.discovery = "寄物牌的主人"
	main.session.observe(main)
	var title: String = {7: "百貨保全隊長", 19: "雞腳凍大王", 29: "失控購物狂"}[stage]
	_expect(title not in main.session.records.get("journal", []), "no guardian entry before clear")
	game.station.resume_segment(9 if stage == 7 else 12, 50 if stage == 29 else 0)
	game.station.cleared = game.station.waves.size()
	game.state = "clear"
	main.run_time = 64.0
	main.session.observe(main)
	main.session.observe(main)
	if stage == 19:
		_expect(main.session.slots[0].checkpoint.progress.hp == 70, "initial projected rest floor")
		var before_pickup := _open()
		before_pickup.set_physics_process(false)
		_expect(before_pickup.session.saved_location(1) == Route.STOPS[20].name
			and before_pickup.session.slots[0].checkpoint.progress.hp == 70,
			"the rest floor is on disk before the pickup")
		before_pickup.free()
		game.hero.pos = Vector2(game.station.exit_x - 90.0, 600)
		game.station.jelly_box = game.hero.pos
		for frame in 60:
			game.step(DT, Vector2.ZERO, false, false, false)
			if game.station.jelly_box == Vector2.ZERO:
				break
		_expect(game.hero.hp == 81, "collect jelly after clear")
		main.session.observe(main)
		var lock := temp.get_current_dir().path_join(".slot1.lock")
		_expect(DirAccess.make_dir_absolute(lock) == OK, "block redundant writes")
		for frame in 3:
			main.session.observe(main)
		_expect(not main.session.failed, "lingering at the exit does not autosave every frame")
		DirAccess.remove_absolute(lock)
	var next: int = {7: 8, 19: 20, 29: 25}[stage]
	var reopened := _open()
	reopened.set_physics_process(false)
	_expect(not main.session.failed and reopened.session.saved_location(1) == Route.STOPS[next].name
		and reopened.session.resume_run(reopened, 1) and reopened.game.stage == next and reopened.run_time == 64.0,
		"reopen before walking to exit %d" % stage)
	var journal: Array = reopened.session.records.get("journal", [])
	_expect(journal.count(title) == 1 and (stage != 7 or journal.count("寄物牌的主人") == 1)
		and reopened.session.records.get("total") == 0 and reopened.session.slots[0].clues == int(stage == 29),
		"guardian, discovery, settlement and clues stay independent at %d" % stage)
	var data: Dictionary = reopened.game.checkpoint_data()
	if stage in [7, 19]:
		_expect(data.progress.hp == (81 if stage == 19 else 70) and data.checkpoint_stage == next and data.checkpoint == data.progress,
			"rest arrival refreshes the pre-purchase fallback and heals")
	else:
		_expect(data.progress.hp == 22 and data.checkpoint_stage == 23 and data.checkpoint.get("cash") == 500
			and data.progress.has_manifest and data.street_attempt == 1 and data.segment_wave == 0,
			"port arrival keeps the manifest and earlier shop, resets street state")
	game.hero.pos.x = game.station.exit_x
	game.step(DT, Vector2.RIGHT, false, false, false)
	_expect(game.stage == next and game.checkpoint_data() == data, "live crossing matches reopened save %d" % stage)
	_expect(reopened.session.start(reopened, 2) and title in reopened.session.records.get("journal", [])
		and not reopened.game.has_manifest, "another slot shares the guardian only")
	reopened.free()
	main.free()
