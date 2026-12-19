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
