extends SceneTree

const Main := preload("res://main.tscn")
const DT := 1.0 / 60.0
var temp := DirAccess.create_temp("chapter-loading")
var failed := 0


class WebPacks:
	var requests := []
	var ready := ""
	var success := true
	var reports := []

	func requestChapter(pack: String, blocking: bool) -> void:
		requests.append([pack, blocking])

	func chapterReady(pack: String) -> bool:
		return pack == "enabled" or pack == ready

	func mount(path: String, _replace: bool) -> bool:
		return success and path == "/" + ready + ".pck"

	func chapterMounted(pack: String, ok: bool) -> void:
		reports.append([pack, ok])
		ready = ""


func _initialize() -> void:
	_run.call_deferred()


func _open(web: WebPacks) -> Node:
	var main := Main.instantiate()
	main.save_directory = temp.get_current_dir()
	main.chapters.window = web
	main.chapters.mount = web.mount
	root.add_child(main)
	return main


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame


func _deliver(web: WebPacks, packs: Array) -> void:
	for pack in packs:
		web.ready = pack
		await process_frame


func _run() -> void:
	var web := WebPacks.new()
	var main := _open(web)
	await process_frame
	await _key(KEY_DOWN)
	await _key(KEY_J)
	_expect(main.menu.page == "records" and web.requests.is_empty(), "locked records need no artwork")
	await _key(KEY_ESCAPE)
	main.session.records.endings = {"port": {"date": "2026-12-29", "seconds": 60, "deaths": 0, "assisted": false}}
	main.session.records.unlocks = ["台中彩蛋"]
	await _key(KEY_J)
	_expect(main.menu.page == "title" and web.requests == [["records", true]], "wait for unlocked artwork")
	await _deliver(web, ["records"])
	_expect(main.menu.page == "records", "open records after mounting")
	await _key(KEY_ESCAPE)
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_J)
	_expect(main.menu.page == "title" and web.requests.back() == ["egg", true], "wait for the egg artwork")
	await _deliver(web, ["egg"])
	_expect(main.menu.page == "egg", "open the unlocked minigame after mounting")
	main.free()
	web = WebPacks.new()
	main = _open(web)
	await process_frame
	await _key(KEY_J)
	_expect(web.requests.is_empty(), "title and file selection need no chapter")
	await _key(KEY_J)
	await _key(KEY_RIGHT)
	await _key(KEY_J)
	_expect(web.requests == [["chapter_01", true]] and main.session.active == 0,
		"opening a slot waits for chapter one and ignores further input")
	web.success = false
	web.ready = "chapter_01"
	await process_frame
	_expect(web.reports == [["chapter_01", false]] and main.session.active == 0, "failed mount waits for retry")
	web.success = true
	web.ready = "chapter_01"
	await process_frame
	_expect(main.session.active == 1 and main.game.stage == 0 and web.reports.back() == ["chapter_01", true],
		"successful retry starts the chosen file")
	await _key(KEY_RIGHT)
	await _key(KEY_RIGHT)
	_expect(web.requests == [["chapter_01", true], ["city", false], ["records", false], ["deferred", false]]
		and main.chapters.waiting == "", "station play starts one nonblocking prefetch")
	var game = main.game
	game.station.cleared = game.station.waves.size()
	game.station.active = false
	game.enemies.clear()
	game.state = "clear"
	game.hero.pos.x = game.station.exit_x
	var held := InputEventKey.new()
	held.physical_keycode = KEY_RIGHT
	held.pressed = true
	Input.parse_input_event(held)
	Input.flush_buffered_events()
	await process_frame
	_expect(main.chapters.waiting == "deferred" and main.session.slots[0].checkpoint.stage == 1,
		"save the plaza entrance before waiting for the station download")
	# The web retry button can receive the keyup instead of the canvas.
	await _deliver(web, ["city", "records", "deferred"])
	_expect(not Input.is_action_pressed("east") and not main.wait_for_release,
		"lost keyup at retry does not block the first fresh direction")
	held.pressed = false
	Input.parse_input_event(held)
	Input.flush_buffered_events()
	main.free()
	web = WebPacks.new()
	main = _open(web)
	await process_frame
	await _key(KEY_J)
	_expect(web.requests == [["chapter_01", true], ["city", true], ["records", true], ["deferred", true]],
		"reloading the plaza fetches its dependencies without visiting the station")
	await _deliver(web, ["chapter_01", "city", "records", "deferred"])
	_expect(main.game.stage == 1 and main.chapters.waiting == "", "resume at the plaza")
	# Exit through the park and plaza so the museum checkpoint has a valid shop.
	game = main.game
	game.station = null
	for previous in [4, 28]:
		game.stage = previous
		game.state = "clear"
		game.hero.pos.x = game.EXIT_X
		game.step(DT, Vector2.RIGHT, false, false, false)
	main.session.observe(main)
	main.free()
	web = WebPacks.new()
	main = _open(web)
	await process_frame
	await _key(KEY_J)
	await _deliver(web, ["chapter_01", "city", "records", "deferred"])
	_expect(main.game.stage == 6 and web.requests == [["chapter_01", true], ["city", true], ["records", true], ["deferred", true], ["late_shared", false], ["chapter_02", false]],
		"resuming the museum preloads SOGO")
	await process_frame
	game = main.game
	game.state = "clear"
	game.hero.pos.x = game.EXIT_X
	await _key(KEY_RIGHT)
	_expect(main.session.saved_location(1) == "廣三SOGO" and web.requests.back() == ["chapter_02", true],
		"save the SOGO entrance before waiting for the incomplete download")
	var time: float = main.run_time
	await _key(KEY_P)
	_expect(not main.paused and time == main.run_time, "blocked crossing freezes input and the run clock")
	main.free()
	web = WebPacks.new()
	main = _open(web)
	await process_frame
	await _key(KEY_J)
	_expect(web.requests == [["city", true], ["late_shared", true], ["chapter_02", true]], "reload jumps straight to the saved chapter")
	await _deliver(web, ["city"])
	web.ready = "late_shared"
	await process_frame
	web.ready = "chapter_02"
	await process_frame
	_expect(main.game.stage == 7 and main.session.active == 1, "resume SOGO after interrupted download")
	await process_frame
	game = main.game
	game.station = null
	game.state = "clear"
	game.hero.pos.x = game.EXIT_X
	game.step(DT, Vector2.RIGHT, false, false, false)
	# Enter the city hall through the shop exit, then finish the download before leaving.
	game.hero.pos.x = game.EXIT_X
	await _key(KEY_RIGHT)
	_expect(game.stage == 9 and web.requests.back() == ["chapter_03", false], "city hall preloads chapter three")
	main.intro = null
	game.state = "clear"
	game.hero.pos.x = game.EXIT_X
	web.ready = "chapter_03"
	await _key(KEY_RIGHT)
	_expect(game.stage == 10 and web.reports.back() == ["chapter_03", true] and main.session.saved_location(1) == "新光三越",
		"the prepared chapter mounts on exit and saves its first street")
	game.station = null
	for previous in [25, 26]:
		game.stage = previous
		game.state = "clear"
		game.hero.pos.x = game.EXIT_X
		game.step(DT, Vector2.RIGHT, false, false, false)
	main.session.observe(main)
	main.free()
	web = WebPacks.new()
	main = _open(web)
	await process_frame
	await _key(KEY_J)
	await _deliver(web, ["city"])
	web.ready = "late_shared"
	await process_frame
	web.ready = "chapter_08"
	await process_frame
	await process_frame
	_expect(web.requests == [["city", true], ["late_shared", true], ["chapter_08", true], ["records", false], ["ending", false]], "port boss preloads the ending")
	game = main.game
	_expect(game.stage == 27, "resume at the final boss")
	if game.stage == 27:
		game.chapter_boss.tier = 3
		game.hero.pos.x = 530
		game.enemies[0].pos.x = 629
		game.enemies[0].hp = 1
		await _key(KEY_K)
		_expect(game.state == "won" and web.requests.back() == ["ending", true] and main.session.latest() == 1,
			"port victory can resume while waiting for ending assets")
		main.free()
		web = WebPacks.new()
		main = _open(web)
		await process_frame
		await _key(KEY_J)
		_expect(web.requests == [["city", true], ["late_shared", true], ["records", true], ["ending", true]], "reopen the ending without a boss rematch")
		await _deliver(web, ["city"])
		web.ready = "late_shared"
		await process_frame
		await _deliver(web, ["records"])
		web.ready = "ending"
		await process_frame
		_expect(main.game.state == "won" and main.session.latest() == 0 and main.session.records.get("total") == 1,
			"the pending ending completes exactly once")
		main.free()
		web = WebPacks.new()
		main = _open(web)
		_expect(main.session.latest() == 0 and main.session.records.get("total") == 1
			and main.session.slots[0].get("ending") == "port",
			"reopening the game keeps the ending complete without a second reward")
	main.free()
	await process_frame
	OS.delay_msec(150)
	await process_frame
	print("Chapter loading failures: ", failed)
	quit(int(failed > 0))


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)
