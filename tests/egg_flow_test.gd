extends SceneTree

var main
var failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	main = preload("res://main.tscn").instantiate()
	preload("res://tests/test_game.gd").mount(root, main, true)
	await process_frame
	await _keys([KEY_UP, KEY_J])
	_expect(main.menu.page == "settings", "未破關時不列出台中彩蛋")
	await _keys([KEY_ESCAPE])
	main.menu.Records.apply(main.session.records, {"run_id": "test", "ending": ""})
	await _keys([KEY_DOWN, KEY_J])
	_expect(main.menu.page == "egg", "既有破關紀錄可開啟彩蛋")
	if main.menu.page == "egg":
		_expect(await _visit() == true, "完整走完彩蛋流程")
	main.queue_free()
	await process_frame
	OS.delay_msec(150)
	await process_frame
	print("Egg flow failures: ", failed)
	quit(int(failed > 0))


func _visit() -> bool:
	await _keys([KEY_J])
	var egg = main.menu.egg
	_expect(Rect2(Vector2.ZERO, egg.NOTICE.get_size()).encloses(egg.NOTICE_REGION)
		and egg.NOTICE_REGION == Rect2(504, 4, 666, 116), "Notice uses the ornate cabinet header")
	_expect(egg.stage == "tutorial", "首次挑戰應先介紹攤位")
	await _keys([KEY_J])
	_expect(egg.stage == "practice" and egg.round_game.remaining == 3, "先練三發")
	await _keys([KEY_P, KEY_J, KEY_M])
	_expect(main.quiet and egg.paused and egg.round_game.remaining == 3, "暫停可靜音，不能消耗練習次數")
	await _keys([KEY_ESCAPE])
	_expect(egg.stage == "list" and not main.session.egg_book().taught, "中止練習不算學會")

	await _keys([KEY_J, KEY_J])
	for shot in 3:
		await _keys([KEY_J])
		await _frames(23)
	_expect(egg.stage == "countdown" and main.session.egg_book().taught, "練習完畢自動倒數")
	await _frames(160)
	_expect(egg.stage == "countdown", "倒數足三秒")
	await _frames(20)
	_expect(egg.stage == "play" and egg.round_game.remaining == 10, "正式開始有十發")
	await _keys([KEY_D, KEY_J])
	_expect(egg.round_game.aim.x > 642 and egg.round_game.remaining == 9, "D 移動準星，J 射擊")
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var frozen: float = egg.round_game.last_age
	await _frames(30)
	_expect(egg.paused and egg.round_game.last_age == frozen, "失焦凍結時間")
	await _keys([KEY_ESCAPE])
	_expect(egg.stage == "list" and main.session.egg_book().plays == 0, "中途離開不結算")
	await _keys([KEY_J])
	_expect(egg.stage == "countdown", "再次挑戰略過教學")
	await _frames(181)
	for shot in 10:
		await _keys([KEY_J])
		await _frames(23)
	_expect(egg.stage == "result" and main.session.egg_book().plays == 1, "十發後只結算一次")
	var book: Dictionary = main.session.egg_book()
	_expect(book.best > 0 and "best" in book.scenes, "結算")
	for scenes in [book.scenes, []]:
		egg.scenes = scenes
		egg.elapsed = egg.result_at() - 0.005
		await _keys([KEY_J])
		_expect(egg.stage == "result" and main.session.egg_book() == book, "J at reveal boundary only skips")
	await _keys([KEY_J])
	_expect(egg.stage == "countdown" and str(book.best) in egg.greeting, "跳過結算再玩一局")
	await _keys([KEY_ESCAPE, KEY_S, KEY_J])
	_expect(egg.stage == "tutorial", "可重看教學")
	await _keys([KEY_ESCAPE])
	main.session.egg_finish(480, true)
	await _keys([KEY_J])
	_expect("神射手" in egg.greeting, "神射手")
	await _keys([KEY_ESCAPE, KEY_UP, KEY_J])
	_expect(egg.stage == "cabinet", "可以看收藏")
	await _keys([KEY_DOWN, KEY_RIGHT, KEY_J])
	await _keys([KEY_P])
	var replay_time: float = egg.cabinet.replay_time
	await _frames(10)
	_expect(egg.paused and egg.cabinet.replay_time == replay_time, "P freezes replay")
	await _keys([KEY_P])
	await _frames(145)
	_expect(egg.cabinet.detail and egg.cabinet.replay_time > 2.0, "重看對話")
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	replay_time = egg.cabinet.replay_time
	await _frames(10)
	_expect(egg.paused and egg.cabinet.replay_time == replay_time, "Focus loss freezes replay")
	await _keys([KEY_ESCAPE])
	_expect(not egg.paused and not egg.cabinet.detail and egg.stage == "cabinet", "Esc exits paused replay")
	await _keys([KEY_ESCAPE, KEY_ESCAPE])
	_expect(main.menu.page == "title" and not main.game.started and main.session.active == 0, "彩蛋與主線獨立")
	return true


func _frames(count: int) -> void:
	for frame in count:
		await process_frame


func _keys(codes: Array) -> void:
	for code in codes:
		for down in [true, false]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			event.pressed = down
			Input.parse_input_event(event)
			Input.flush_buffered_events()
			await process_frame


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)
