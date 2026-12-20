extends SceneTree

const Combat = preload("res://combat.gd")
const DT := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _run() -> void:
	var scene := preload("res://main.tscn").instantiate()
	preload("res://tests/test_game.gd").mount(root, scene)
	scene.set_physics_process(false)
	var game: Combat = scene.game
	for stage in [3, 6, 9, 12, 15, 18, 21, 24, 27]:
		var human: bool = stage in [3, 9, 24]
		var machine: bool = stage in [15, 27]
		for id in ["ko_stamp", "ko_blast", "ko_pop", "ko_reward"]:
			scene.sound.get_node(id).stop()
		scene.paused = false
		game.reset()
		game.started = true
		game.stage = stage
		game._load_encounter()
		scene._set_scene_music()
		game.hero.pos.x = 530
		game.hero.hp = 84
		var boss := game.enemies[0]
		boss.pos.x = 629
		if stage == 9:
			boss.hp = 445
			game.step(DT, Vector2.ZERO, false, true, false)
			_expect(game.executive.phase == "call" and game.state == "fight", "no KO for the son")
			for frame in 96:
				game.step(DT, Vector2.ZERO, false, false, false)
			_expect(game.executive.father, "finish the father only after the call")
		if stage == 27:
			game.chapter_boss.tier = 3
		boss.hp = 1
		Input.action_press("kick")
		scene._physics_process(DT)
		Input.action_release("kick")
		var strike := scene.sound.get_node("kick") as AudioStreamPlayer
		_expect(scene.sound.get_node("boss_hit").playing, "boss contact adds resonance")
		_expect(strike.playing, "last kick rings through the victory music at %d" % stage)
		_expect(game.state == ("won" if stage == 27 else "clear"), "final blow resolves at %d" % stage)
		_expect(game.cash == 300 and game.hero.hp == 100 and game.enemies_defeated == 1, "one capped reward")
		var clock: float = scene.run_time
		Input.action_press("east")
		for tick in 120:
			if tick == 5:
				var shot := await _capture()
				var colored := 0
				for y in range(80, 620, 12):
					for x in range(100, 1180, 12):
						var pixel := shot.get_pixel(x, y)
						if absf(pixel.r - pixel.b) > 0.06:
							colored += 1
				_expect((colored < 10) == human, "monochrome impact only on human bosses, stage %d" % stage)
			if tick == 14:
				_expect(scene.sound.get_node("ko_stamp").playing != human, "human K.O. waits for landing")
				_expect(not _mint_text_visible(await _capture(), 334), "K.O. precedes the reward")
			if tick == 57 and human:
				_expect(scene.sound.get_node("ko_stamp").playing, "human K.O. sounds after landing")
			if tick == (82 if human else 64):
				_expect(scene.sound.get_node("ko_reward").playing, "reward appears with a chime")
				var card := await _capture()
				_expect(card.get_pixel(640, 208).r > 0.8 and card.get_pixel(640, 208).b < 0.5,
					"gold victory ribbon appears after landing")
				_expect(_mint_text_visible(card, 334), "mint reward is visible on the card")
				_expect(scene.finish != null and scene.finish.reward == "+$300     +16 HP", "card reports the actual reward")
				if stage != 27:
					_expect(_mint_text_visible(card, 654), "the next stop's story appears after landing at %d" % stage)
				if stage == 24:
					_expect(game.has_wuqi_warning, "the warning is earned before the exit opens")
			if tick == 89:
				_expect(scene.sound.get_node("ko_blast").playing == machine, "only machinery has a final blast")
				var blast := await _capture()
				var hot := 0
				for y in range(410, 660, 3):
					for x in range(520, 912, 3):
						var pixel := blast.get_pixel(x, y)
						if pixel.r > 0.97 and pixel.g > 0.86 and pixel.b > 0.50:
							hot += 1
				_expect((hot > 350) == machine, "only machinery explodes, stage %d (%d)" % [stage, hot])
			if tick == 24:
				_expect(scene.sound.get_node("ko_pop").playing == machine, "only machinery ruptures before landing")
				_expect(scene._cleared_boss_line().is_empty(), "no victory line before landing at %d" % stage)
				scene.paused = true
				scene._physics_process(DT)
				_expect(scene._cleared_boss_line().is_empty(), "pausing does not reveal the next stop at %d" % stage)
				var before := await _capture()
				for wait in 12:
					scene._physics_process(DT)
				var after := await _capture()
				_expect(hash(before.get_data()) == hash(after.get_data()), "pause holds the scene")
				scene.paused = false
			scene._physics_process(DT)
		_expect(game.hero.pos.x == 530 and game.stage == stage and scene.run_time == clock,
			"boss finish holds the exit and clock at %d" % stage)
		_expect(scene.ending_time == 0, "credits wait for the final fall")
		for tick in 20:
			scene._physics_process(DT)
		Input.action_release("east")
		if stage in [21, 24]:
			var hud := await _capture()
			_expect(scene.finish == null and _mint_text_visible(hud, 207),
				"coast clue stays visible after control resumes at %d" % stage)
			_expect(not _mint_text_visible(hud, 164), "coast clue clears the chapter score at %d" % stage)
		_expect(game.hero.pos.x > 530 if stage < 27 else scene.ending_time > 0, "control or ending resumes")
		_expect(game.cash == 300 and game.enemies_defeated == 1, "no duplicate payout")
	# A lethal summon takes over from a charged punch already in flight.
	game.reset()
	game.started = true
	game.stage = 3
	game._load_encounter()
	game.enemies[0].hp = 150
	game.energy = 16
	game.step(DT, Vector2.ZERO, true, false, false, 0, true)
	var origin := game.hero.pos
	_expect(game.dashing and game.call_team(), "call the team during a dash")
	for tick in 230:
		scene._physics_process(DT)
	_expect(scene.finish != null and game.hero.pos == origin and game.attack_count == 0,
		"no leftover dash movement or punch during the victory sequence")
	# The first damaging hit must anchor the victory flash, even after a power-up.
	for held in [0.0, Combat.TEAM_HOLD, Combat.ULTIMATE_HOLD]:
		game.reset()
		game.started = true
		game.stage = 3
		game._load_encounter()
		scene.finish = null
		scene.spark = Vector2.ZERO
		var boss := game.enemies[0]
		var feet := game.hero.pos + Vector2(130, 0)
		boss.pos = feet
		boss.hp = 1
		game.energy = Combat.MAX_ENERGY
		_expect(game.use_special(held, Vector2.ZERO, 1), "activate a special at one boss HP")
		if held == 0.0:
			for tick in 40:
				scene._physics_process(DT)
			_expect(game.power_time > 0.0 and scene.finish == null and game.state == "fight"
				and boss.hp == 1 and scene.spark == Vector2.ZERO,
				"power alone produces no damage, hit spark or victory")
			var jab := InputEventKey.new()
			jab.physical_keycode = KEY_J
			jab.pressed = true
			scene._input(jab)
			jab.pressed = false
			scene._input(jab)
		for tick in 160 if held == Combat.TEAM_HOLD else 80:
			scene._physics_process(DT)
			if scene.finish != null:
				break
		_expect(scene.finish != null and scene.finish.feet == feet and boss.hp == 0,
			"the victory sequence starts at the defeated boss's feet")
		if held == 0.0:
			# At 130 px the jab connects at the edge of the extended glove.
			_expect(scene.spark == game.hero.pos + Vector2(90, -87),
				"the powered jab starts the victory flash at the glove")
		else:
			_expect(scene.spark.distance_to(boss.pos - Vector2(0, 90)) < 12,
				"special victory flash starts at the defeated boss")
		_expect(game.power_time == 0.0, "no power remains during the victory sequence")
	# The ultimate alone gets the vermilion cut-in. Pausing freezes its printed layers.
	for held in [0.0, Combat.ULTIMATE_HOLD]:
		game.reset()
		game.started = true
		game.stage = 3
		game._load_encounter()
		scene.finish = null
		scene.paused = false
		game.energy = Combat.MAX_ENERGY
		_expect(game.use_special(held, Vector2.RIGHT, 1), "start a special to inspect the cut-in")
		for tick in 12:
			scene._physics_process(DT)
		var shot := await _capture()
		var red := 0
		for y in range(170, 350, 4):
			for x in range(0, 1280, 4):
				var color := shot.get_pixel(x, y)
				if color.r > 0.74 and color.g < 0.32 and color.b < 0.32:
					red += 1
		_expect((red > 1250) == (held > 0.0), "only the ultimate shows the red portrait strip")
		if held > 0.0:
			scene.paused = true
			scene._physics_process(DT)
			var still := await _capture()
			for tick in 6:
				scene._physics_process(DT)
			_expect(hash(still.get_data()) == hash((await _capture()).get_data()), "pause freezes the cut-in")
			scene.paused = false
	scene.queue_free()
	await process_frame
	await process_frame
	print("Boss finishes: nine final blows, pause, exit, rewards, ending, %d failures" % failures)
	quit(int(failures > 0))


func _mint_text_visible(image: Image, baseline: int) -> bool:
	var mint_pixels := 0
	for y in range(baseline - 29, baseline + 8):
		for x in range(492, 788):
			var color := image.get_pixel(x, y)
			if color.g > 0.92 and color.b > 0.75 and color.r < 0.55:
				mint_pixels += 1
	return mint_pixels > 350


func _capture() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
