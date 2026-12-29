extends RefCounted

const PAD := Vector2(140, 540)
const PAD_RADIUS := 120.0
const RADIUS := 50.0
const PRIMARY := Vector2(1175, 602)
const SECONDARY := Vector2(1055, 602)
const ABOVE := Vector2(1175, 480)
const SPECIAL := Vector2(1055, 480)
const EXTRA := Vector2(1175, 358)
const PAUSE := Vector2(1180, 238)


static func pad_center(main) -> Vector2:
	return Vector2(166, 620) if main.menu.page == "slots" else PAD


static func pad_radius(main) -> float:
	return 76.0 if main.menu.page == "slots" else PAD_RADIUS


static func has_pad(main) -> bool:
	if main.menu.page != "":
		return main.menu.page != "egg" or not main.menu.egg.paused
	if main.race != null:
		return not main.paused and not main.race_album and main.race.mode != "finish"
	return main.paused or (not main.shopping and main.game.state in ["fight", "clear", "rest"])


static func buttons(main) -> Dictionary:
	var layout := {}
	if main.session.failed:
		layout.save_retry = [Vector2(92, 104), "重試"]
	if main.menu.page != "":
		layout.punch = [PRIMARY, "返回" if main.menu.page == "records" else "確認"]
		if main.menu.page != "title":
			layout.back = [SECONDARY, "返回"]
		if main.menu.page == "egg":
			var egg = main.menu.egg
			layout.mute = [Vector2(1180, 104), "開聲" if main.quiet else "靜音"]
			if egg.stage in ["play", "practice"]:
				layout.punch = [PRIMARY, "射擊"]
			if egg.stage not in ["list", "cabinet"] or (egg.cabinet.detail and egg.cabinet.replay):
				layout.pause_game = [PAUSE, "繼續" if egg.paused else "暫停"]
			if egg.paused:
				layout.erase("punch")
		return layout

	var game = main.game
	if main.paused or main.race != null or game.state not in ["lost", "won"]:
		var pause_pos := PAUSE
		if main.shopping:
			pause_pos = Vector2(1180, 104)
		elif main.race == null and game.state in ["rest", "clear"]:
			pause_pos = Vector2(943, 238)
		layout.pause_game = [pause_pos, "繼續" if main.paused else "暫停"]
	if main.paused:
		layout.mute = [PRIMARY, "開聲" if main.quiet else "靜音"]
		layout.retry = [ABOVE, "重玩"]
		layout.return_to_shop = [SECONDARY, "選單"]
	elif main.race != null:
		_race_buttons(main, layout)
	elif main.shopping:
		for i in game.MENU.size():
			layout["item%d" % (i + 1)] = [Vector2(1090 + i % 2 * 110, 245 + floori(i / 2.0) * 115), str(i + 1)]
		layout.interact = [PRIMARY, "離開"]
	elif game.state == "dialogue":
		if main._photo_exchange < 0:
			if game.has_ticket:
				layout.item1 = [Vector2(490, 245), "1 等人"]
			layout.item2 = [Vector2(790, 245), "2 通過"]
	elif game.state == "lost":
		layout.retry = [ABOVE, "重玩"]
		if game.can_retry():
			layout.checkpoint = [PRIMARY, "接關"]
		if game.can_retry_boss():
			layout.return_to_shop = [SECONDARY, "返回"]
		if game.can_accept_street_assistance() or game.can_accept_boss_assistance():
			layout.interact = [EXTRA, "援助"]
	elif game.state == "won":
		layout.retry = [ABOVE, "選單"]
		var time: float = main.menu._results_time(main)
		if time >= 0 and time < main.menu.REVEAL and main.session.result.seen:
			layout.punch = [PRIMARY, "略過"]
	elif main.finish == null:
		layout.punch = [PRIMARY, "拳"]
		layout.kick = [SECONDARY, "踢"]
		layout.hop = [ABOVE, "跳"]
		layout.special = [SPECIAL, "必殺"]
		layout.guard = [Vector2(935, 602), "防禦"]
		layout.grab = [Vector2(935, 480), "抓摔"]
		if main._near_stall() or main._near_river_bench():
			layout.interact = [EXTRA, "小吃" if main._near_stall() else "底片"]
		elif game.state == "clear" and game.stage in [1, 4]:
			layout.interact = [EXTRA, "回看"]
		elif (main.intro != null and main.intro.time < main.BossIntro.FIGHT) or (game.ghost_enemy != null and game.ghost_enemy.in_intro()):
			layout.interact = [EXTRA, "略過"]
	return layout


static func _race_buttons(main, layout: Dictionary) -> void:
	layout.mute = [Vector2(100, 238), "開聲" if main.quiet else "靜音"]
	layout.race_reduced = [Vector2(220, 238), "動態" if main.race_reduced else "減動"]
	layout.return_to_shop = [EXTRA, "綠川"]
	if main.race_album or main.race.mode == "finish":
		layout.checkpoint = [PRIMARY, "重賽"]
		if main.race_album or main.race.position == 1:
			layout.interact = [SECONDARY, "返回" if main.race_album else "底片"]
	else:
		layout.punch = [PRIMARY, "開始" if main.race.mode == "ready" else "油門"]
		layout.kick = [SECONDARY, "煞車"]
		layout.race_drift = [SPECIAL, "甩尾"]
		layout.hop = [ABOVE, "紅茶"]


static func paint(canvas: Node2D, main, buttons: Dictionary, pressed: Array, afterglow: Dictionary) -> void:
	if has_pad(main):
		_draw_pad(canvas, main, pressed)
	for action: String in buttons:
		var center: Vector2 = buttons[action][0]
		var label: String = buttons[action][1]
		var active := action in pressed
		var accent: Color = main.GOLD if action in ["punch", "checkpoint", "interact", "special"] else main.MINT
		var ink: Color = main.INK
		var glow: float = 1.0 if active else afterglow.get(action, 0.0)
		var radius := RADIUS + 3.0 * glow
		if glow > 0.0:
			var charge := _charge(main, action) if active else 0.0
			canvas.draw_arc(center, 61, 0, TAU, 64, Color(accent, glow * (0.18 + 0.22 * charge)), 18, true)
			canvas.draw_arc(center, 60, 0, TAU, 64, Color(accent, glow * (0.42 + 0.32 * charge)), 4 + 4 * charge, true)
		canvas.draw_circle(center, radius, accent if active else Color(ink, 0.60))
		canvas.draw_arc(center, radius - 2, 0, TAU, 48, ink, 6, true)
		canvas.draw_arc(center, radius - 2, 0, TAU, 48, accent, 3, true)
		var key := "Esc" if action == "back" else OS.get_keycode_string(main.KEYS[action][0])
		var show_key := not action.begins_with("item")
		var pos := center + Vector2(-50, 4 if show_key else 11)
		var size := 23 if label.length() > 2 else 30
		if not active:
			canvas.draw_string_outline(main.font, pos, label, HORIZONTAL_ALIGNMENT_CENTER, 100, size, 5, ink)
		canvas.draw_string(main.font, pos, label, HORIZONTAL_ALIGNMENT_CENTER, 100, size, ink if active else Color.WHITE)
		if show_key:
			canvas.draw_string(main.font, center + Vector2(-50, 29), key, HORIZONTAL_ALIGNMENT_CENTER, 100, 18, ink if active else accent)


static func _charge(main, action: String) -> float:
	match action:
		"punch":
			return clampf(main._punch_hold / main.CHARGE_TIME, 0, 1)
		"special":
			return clampf(main._special_hold / main.Combat.ULTIMATE_HOLD, 0, 1)
		"race_drift":
			return clampf(main.race.p.charge / 1.4, 0, 1)
	return 0.0


static func _draw_pad(canvas: Node2D, main, pressed: Array) -> void:
	var compact: bool = main.menu.page in ["slots", "records"]
	if not compact:
		canvas.draw_circle(PAD, PAD_RADIUS - 6, Color(main.INK, 0.38))
		canvas.draw_arc(PAD, PAD_RADIUS - 6, 0, TAU, 80, Color(main.MINT, 0.65), 3, true)
	var move := Vector2.ZERO
	for action: String in ["east", "south", "west", "north"]:
		var direction: Vector2 = {"west": Vector2.LEFT, "east": Vector2.RIGHT,
			"north": Vector2.UP, "south": Vector2.DOWN}[action]
		if main.menu.page == "slots" and direction.y != 0:
			continue
		var tip := pad_center(main) + direction * (pad_radius(main) - 11 if main.menu.page == "slots" else 92.0)
		var side := direction.orthogonal() * 19
		var base := tip - direction * 21
		var arrow := PackedVector2Array([base + side, tip, base - side])
		if action in pressed:
			canvas.draw_polyline(arrow, Color(main.GOLD, 0.36), 28, true)
		canvas.draw_polyline(arrow, main.INK, 16, true)
		canvas.draw_polyline(arrow, main.GOLD if action in pressed else main.MINT, 9, true)
		if action in pressed:
			move += direction
	if not compact:
		var knob := PAD + move.normalized() * 49
		canvas.draw_circle(knob, 36, Color(main.INK, 0.70))
		canvas.draw_arc(knob, 33, 0, TAU, 48, main.MINT if move == Vector2.ZERO else main.GOLD, 4, true)
