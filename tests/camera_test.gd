extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main := preload("res://main.tscn").instantiate()
	preload("res://tests/test_game.gd").mount(root, main)
	main.set_physics_process(false)
	var failures := 0
	for hz in [30, 60, 144]:
		failures += int(not _street_walk(main, hz))
		failures += int(not _street_ultimate(main, hz, 400.0, -1))
		failures += int(not _street_ultimate(main, hz, 800.0, -1))
		failures += int(not _street_ultimate(main, hz, 800.0, 1))
		failures += int(not _mobile_camera(main, hz))
		failures += int(not _arena_walk_out(main, hz))
		for stop in [0, 1, 4, 28] + Station.DISTRICT_STOPS:
			failures += int(not _arena_camera(main, hz, stop))
			failures += int(not _flank_camera(main, hz, stop))
		failures += int(not _porter_focus(main, hz))
	for hz in [30, 60, 144]:
		main.game.reset()
		main.camera_x = 0
		var right_limit: float = main.game.station.world_right - Station.VIEW_WIDTH
		var previous: float = main.game.hero.pos.x
		var min_speed := 345.0
		var final_travel := 0.0
		var final_steps := 0
		var max_camera: float = 0.0
		var camera_at_clear: float = 0.0
		var beyond_exit := false
		main.game.hero.invuln = 240.0
		for tick in range(hz * 240):
			var already_clear: bool = main.game.state == "clear"
			_step_station(main, 1.0 / hz)
			if main.game.stage != 0 or main.game.state == "lost":
				break
			var screen: float = main.game.hero.pos.x - main.camera_x
			max_camera = maxf(max_camera, main.camera_x)
			if already_clear:
				min_speed = minf(min_speed, (screen - previous) * hz)
				final_travel = main.camera_x - camera_at_clear
				final_steps += 1
			elif main.game.state == "clear":
				camera_at_clear = main.camera_x
				beyond_exit = main.game.hero.pos.x >= main.game.station.exit_x
			previous = screen
		print(hz, "Hz min screen speed=", min_speed, " camera travel=", max_camera,
			" camera travel after final hit=", final_travel, " clear to exit=", float(final_steps + 1) / hz)
		# At the exit the final fall can finish without any remaining camera travel.
		var expected_pan := minf(right_limit - camera_at_clear, minf(24.0, 30.0 * final_steps / hz))
		var smooth_exit := min_speed >= 65 and final_travel >= expected_pan - 0.01
		if beyond_exit:
			smooth_exit = absf(float(final_steps + 1) / hz - Station.PORTER_FALL_TIME) <= 1.0 / hz
		if main.game.stage != 1 or not smooth_exit or max_camera < right_limit - 1.0 or final_steps > 2 * hz:
			failures += 1

	# Walk to the second landmark, then cross the complete empty first segment in reverse.
	main.game.reset()
	main.camera_x = 0
	for tick in 1200:
		_step_station(main, FRAME)
		if main.game.station.cleared == 1 and main.game.hero.pos.x > 1310:
			break
	for settle_frame in 30:
		main._physics_process(FRAME)
	var forward_pan: float = main.camera_x
	Input.action_press("west")
	for tick in 240:
		main._physics_process(1.0 / 60.0)
	Input.action_release("west")
	print("60Hz backtrack camera=", forward_pan, " -> ", main.camera_x)
	if forward_pan < 500 or main.camera_x > 1 or main.game.stage != 0 or main.game.station.cleared != 1 or not main.game.enemies.is_empty():
		failures += 1

	failures += int(not _street_zoom(main, [-260, 260]))
	failures += int(not _street_zoom(main, [100, 180, 260, 340, 420]))
	failures += int(not _sogo_camera(main))
	failures += int(not _port_backtrack(main))
	for hz in [30, 60, 144]:
		for stop in [Station.SOGO_STOP, 25]:
			failures += int(not _walk_out(main, hz, stop))
			failures += int(not _guardian_exit(main, hz, stop))
	failures += int(not await _segment_camera(main))

	main.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	quit(int(failures > 0))


func _sogo_camera(main: Node) -> bool:
	var game = main.game
	game.reset()
	# Isolate camera feedback at the entrance; combat tests cover the full route here.
	game.stage = Station.SOGO_STOP
	game.station = Station.new(game.stage, 0)
	main.camera_x = 0.0

	for tick in 1200:
		if game.station.cleared == 1 and game.hero.pos.x > 1300:
			var peak_pan: float = main.camera_x
			for reverse_frame in 240:
				_step_inputs(main, Vector2.LEFT, false)
				peak_pan = maxf(peak_pan, main.camera_x)
			print("SOGO 60Hz backtrack from ", peak_pan, " -> ", main.camera_x)
			return peak_pan > 500.0 and main.camera_x < 1.0 and game.hero.pos.x == Station.START_X \
				and game.station.cleared == 1 and game.enemies.is_empty()
		var move := Vector2.RIGHT
		for enemy in game.enemies:
			var offset: Vector2 = enemy.pos - game.hero.pos
			move.x = signf(offset.x) if absf(offset.x) > 110.0 or offset.x * game.hero.facing < -5.0 else 0.0
			move.y = signf(offset.y) if absf(offset.y) > 18.0 else 0.0
			break
		_step_inputs(main, move, true)
	return false


# Leave room to pan even if the actual guardian falls against the right wall.
func _walk_out(main: Node, hz: int, stop: int) -> bool:
	var game = main.game
	game.reset()
	game.stage = stop
	game.station = Station.new(stop)
	for wave in game.station.waves.size():
		game.station.clear_wave()
	game.state = "clear"
	game.hero.pos.x = game.station.exit_x - 550.0
	main.camera_x = Station.camera_target(game.hero.pos.x, game.station.world_right)
	var start_pan: float = main.camera_x
	var limit: float = game.station.world_right - Station.VIEW_WIDTH
	var previous: float = game.hero.pos.x - main.camera_x
	var travel := 0.0
	var min_speed := 345.0
	for tick in 2 * hz:
		var before: float = game.hero.pos.x
		_step_inputs(main, Vector2.RIGHT, false, 1.0 / hz)
		if game.stage != stop:
			print("Walk out %d at %d Hz: travel %.2f, min speed %.2f px/s, exit %.3fs" % [
				stop, hz, travel, min_speed, float(tick + 1) / hz])
			return game.stage == Station.Route.next_stage(stop) and tick > 0 and min_speed >= 65.0 \
				and travel >= minf(24.0, 30.0 * tick / hz) and start_pan + travel >= limit - 1.0
		if game.hero.pos.x <= before:
			return false
		var screen: float = game.hero.pos.x - main.camera_x
		min_speed = minf(min_speed, (screen - previous) * hz)
		previous = screen
		travel = main.camera_x - start_pan
	return false


# A KO at the exit can leave the hero pinned to the map edge until the fall ends.
func _guardian_exit(main: Node, hz: int, stop: int) -> bool:
	var game = main.game
	game.reset()
	game.stage = stop
	game.station = Station.new(stop)
	game.station.cleared = game.station.waves.size() - 1
	game.hero.pos.x = game.station.waves.back().at - 100.0
	main.camera_x = Station.camera_target(game.hero.pos.x, game.station.world_right)
	var dt := 1.0 / hz
	for tick in hz:
		_step_inputs(main, Vector2.RIGHT, false, dt)
		if game.station.active:
			break
	if not game.station.arena_locked or game.enemies.is_empty() or game.enemies[0].district != stop:
		return false
	var guardian = game.enemies[0]
	guardian.hp = 1
	game.hero.pos.x = game.station.exit_x
	guardian.pos = game.hero.pos + Vector2(80, 0)
	_step_inputs(main, Vector2.RIGHT, true, dt)
	if guardian.pose != "defeated":
		return false
	# SOGO's reserve must arrive before settlement. Keep the original fall timer.
	for tick in hz:
		if game.state == "clear":
			break
		game.enemies.clear()
		_step_inputs(main, Vector2.ZERO, false, dt)
	if game.state != "clear" or game.hero.pos.x < game.station.exit_x or game.station.porter_fall <= 0:
		return false
	var remaining: float = game.station.porter_fall
	for tick in 2 * hz:
		_step_inputs(main, Vector2.RIGHT, false, dt)
		if game.stage != stop:
			var elapsed := (tick + 1) * dt
			print("Guardian exit %d at %d Hz: remaining %.3fs, exit %.3fs" % [stop, hz, remaining, elapsed])
			return game.stage == Station.Route.next_stage(stop) and absf(elapsed - remaining) <= dt
	return false


func _port_backtrack(main: Node) -> bool:
	var game = main.game
	game.reset()
	game.stage = 25
	game.station = Station.new(game.stage, 0)
	game.station.clear_wave()
	game.hero.pos.x = 1280.0
	main.camera_x = Station.camera_target(game.hero.pos.x, game.station.world_right)
	Input.action_press("west")
	for tick in 240:
		main._physics_process(FRAME)
	Input.action_release("west")
	print("Port backtrack: camera %.2f, x %.0f, cleared %d" % [main.camera_x, game.hero.pos.x, game.station.cleared])
	return main.camera_x < 1.0 and game.hero.pos.x == 300.0 \
		and game.station.cleared == 1 and game.enemies.is_empty()


# Get into range before kicking so a whiff cannot carry the player past the target.
func _step_station(main: Node, dt: float) -> void:
	var move := Vector2.RIGHT
	var kick := false
	if not main.game.enemies.is_empty():
		var offset: Vector2 = main.game.enemies[0].pos - main.game.hero.pos
		var turn: bool = offset.x * main.game.hero.facing < -5
		move.x = signf(offset.x) if absf(offset.x) > 110 or turn else 0.0
		move.y = signf(offset.y) if absf(offset.y) > 18 else 0.0
		# Back off during recovery to leave room for the camera to follow after the last hit.
		if main.game.hero.pos.x > main.game.station.exit_x - 350 and offset.x > 0 and offset.x < 220 and main.game.hero._recovery > 0.25:
			move.x = -1.0
		kick = not turn and absf(offset.x) <= 155 and absf(offset.y) <= 45
	_step_inputs(main, move, kick, dt)


func _step_inputs(main: Node, move: Vector2, kick: bool, dt := FRAME) -> void:
	var actions: Array[StringName] = []
	if kick:
		actions.append(&"kick")
	if move.x != 0.0:
		actions.append(&"east" if move.x > 0.0 else &"west")
	if move.y != 0.0:
		actions.append(&"south" if move.y > 0.0 else &"north")
	for action: StringName in actions:
		Input.action_press(action)
	main._physics_process(dt)
	for action: StringName in actions:
		Input.action_release(action)


func _street_walk(main: Node, hz: int) -> bool:
	var game = main.game
	game.reset()
	main.camera_x = 0.0
	var dt := 1.0 / hz
	var steady := true
	for tick in roundi(68 * FRAME * hz):
		var before: float = game.hero.pos.x
		var previous: float = main.camera_x
		_step_inputs(main, Vector2.RIGHT, false, dt)
		var pan: float = main.camera_x - previous
		if pan < -0.001 or pan > game.hero.pos.x - before + 0.001:
			steady = false

	var stop_x: float = game.hero.pos.x
	var forward: float = main.camera_x
	var foe_x: float = game.station.waves[0].foes[0][0].x
	if stop_x < 680.0 or game.station.active or not game.enemies.is_empty():
		print(hz, "Hz expected open street before first wave, x=", stop_x, " active=", game.station.active)
		return false
	var framed := forward > 0.0 and stop_x - forward < Station.VIEW_WIDTH / 2.0 \
		and foe_x - forward < Station.VIEW_WIDTH - Station.EDGE_MARGIN

	var idle := _pan_distance(main, Vector2.ZERO, hz, dt)
	var turns := 0.0
	var steps := roundi(9 * FRAME * hz)
	for pair in 3:
		turns += _pan_distance(main, Vector2.LEFT, steps, dt)
		var west_x: float = game.hero.pos.x
		turns += _pan_distance(main, Vector2.RIGHT, steps, dt)
		if west_x > stop_x - 40.0 or absf(game.hero.pos.x - stop_x) > 0.1:
			print(hz, "Hz failed to retrace: ", stop_x, " -> ", west_x, " -> ", game.hero.pos.x)
			return false
	var settled := _pan_distance(main, Vector2.ZERO, hz, dt)
	print(hz, "Hz street forward=", forward, " steady=", steady, " framed=", framed,
		" absolute travel on stop/turns/settle=", [idle, turns, settled])
	return steady and framed and idle + turns + settled <= 1.0


# Count the first step after each input change as well as any motion that cancels out.
func _pan_distance(main: Node, move: Vector2, steps: int, dt: float) -> float:
	var distance := 0.0
	for tick in steps:
		var previous: float = main.camera_x
		_step_inputs(main, move, false, dt)
		distance += absf(main.camera_x - previous)
	return distance


# Backtrack in the fourth wave, then dash into the boundary or travel the full distance.
func _street_ultimate(main: Node, hz: int, distance: float, facing: int) -> bool:
	var game = main.game
	game.reset()
	game.station.resume_segment(3, 0)
	game.hero.pos.x = game.station.waves[3].at
	game.hero.invuln = 10.0
	main.camera_x = Station.camera_target(game.hero.pos.x, game.station.world_right)
	var dt := 1.0 / hz
	var edge: float = game.station.segment_left
	var min_screen := INF
	var max_screen := -INF
	var max_pan := 0.0
	var expected_x := 0.0
	var cast_tick := -1
	for tick in 6 * hz:
		var move := Vector2.ZERO
		if tick == 0:
			move = Vector2.RIGHT
		elif game.hero.pos.x > edge + distance and cast_tick < 0:
			move = Vector2.LEFT
		elif cast_tick < 0:
			cast_tick = tick + hz
		if tick == cast_tick:
			expected_x = maxf(edge, game.hero.pos.x + facing * Combat.ULTIMATE_TRAVEL)
			game.energy = Combat.MAX_ENERGY
			if not game.station.active or game.station.arena_locked or not game.use_special(Combat.ULTIMATE_HOLD, Vector2(facing, 0), facing):
				print(hz, "Hz ultimate facing=", facing, " unavailable at x=", game.hero.pos.x)
				return false
		var previous: float = main.camera_x
		_step_inputs(main, move, false, dt)
		var screen: float = game.hero.pos.x - main.camera_x
		min_screen = minf(min_screen, screen)
		max_screen = maxf(max_screen, screen)
		max_pan = maxf(max_pan, absf(main.camera_x - previous))
		if cast_tick >= 0 and tick >= cast_tick and game.super_time < 0.0:
			var elapsed := (tick - cast_tick + 1) * dt
			print(hz, "Hz ultimate facing=", facing, " x=", game.hero.pos.x, " expected=", expected_x, " duration=", elapsed,
				" screen=", [min_screen, max_screen], " max pan=", max_pan)
			var landed := is_equal_approx(game.hero.pos.x, expected_x) and absf(elapsed - game.super_duration()) <= dt \
				and min_screen >= Station.EDGE_MARGIN and max_screen <= Station.VIEW_WIDTH - Station.EDGE_MARGIN \
				and max_pan <= 620.0 * dt + 0.001

			# Resume walking while the camera may still be returning from the dash.
			if facing < 0:
				_pan_distance(main, Vector2.ZERO, roundi(28 * FRAME * hz), dt)
			var start_x: float = game.hero.pos.x
			var min_pan := INF
			var excess := 0.0
			for step in roundi(9 * FRAME * hz):
				var before: float = game.hero.pos.x
				previous = main.camera_x
				_step_inputs(main, Vector2.RIGHT, false, dt)
				var pan: float = main.camera_x - previous
				min_pan = minf(min_pan, pan)
				excess = maxf(excess, pan - (game.hero.pos.x - before))
			var walked: float = game.hero.pos.x - start_x
			var idle := _pan_distance(main, Vector2.ZERO, roundi(0.6 * hz), dt)
			print(hz, "Hz return walk dx=", walked, " min pan=", min_pan, " excess=", excess, " stop travel=", idle)
			return landed and walked > 0.0 and min_pan >= -0.001 and excess <= 0.001 and idle <= 1.0
	print(hz, "Hz ultimate facing=", facing, " timed out, x=", game.hero.pos.x, " cast tick=", cast_tick)
	return false


func _mobile_camera(main: Node, hz: int) -> bool:
	main.game.reset()
	main.camera_x = 0.0
	main.game.hero.invuln = 10.0
	var dt := 1.0 / hz
	for tick in 4 * hz:
		_step_inputs(main, Vector2.RIGHT, false, dt)
	var forward: float = main.camera_x
	for tick in 4 * hz:
		_step_inputs(main, Vector2.LEFT, false, dt)
	print(hz, "Hz mobile fight camera=", forward, " -> ", main.camera_x)
	return forward > 1100.0 and main.camera_x < 1.0 and main.game.station.active


# Leave the right side of the locked melee and stop before the final wave.
func _arena_walk_out(main: Node, hz: int) -> bool:
	var game = main.game
	game.reset()
	var station = game.station
	station.cleared = station.waves.size() - 2
	game.hero.pos.x = station.waves[station.cleared].at
	game.hero.invuln = 10.0
	main.camera_x = Station.camera_target(game.hero.pos.x, station.world_right)
	var dt := 1.0 / hz
	var max_pan := 0.0
	# Give reinforcements room to enter before approaching the right edge.
	for tick in 7 * hz:
		var previous: float = main.camera_x
		if station.arena_locked and game.hero.pos.x - main.camera_x >= 910.0:
			game.enemies.clear()
			_step_inputs(main, Vector2.ZERO, false, dt)
		elif tick > 0 and tick < 3 * hz:
			_step_inputs(main, Vector2.ZERO, false, dt)
		else:
			_step_inputs(main, Vector2.RIGHT, false, dt)
		max_pan = maxf(max_pan, absf(main.camera_x - previous))
		if station.cleared == station.waves.size() - 1:
			break
	var start_x: float = game.hero.pos.x
	var screen: float = start_x - main.camera_x
	for tick in roundi(1.6 * hz):
		var previous: float = main.camera_x
		_step_inputs(main, Vector2.RIGHT, false, dt)
		max_pan = maxf(max_pan, absf(main.camera_x - previous))
	var walked: float = game.hero.pos.x - start_x
	var idle := _pan_distance(main, Vector2.ZERO, roundi(0.9 * hz), dt)
	print(hz, "Hz arena unlock screen=", screen, " walk=", walked, " max pan=", max_pan,
		" stop travel=", idle, " cleared=", station.cleared, " active=", station.active)
	return station.cleared == station.waves.size() - 1 and not station.active and walked > 0.0 \
		and max_pan <= 620.0 * dt + 0.001 and idle <= 1.0


func _arena_camera(main: Node, hz: int, stop: int) -> bool:
	main.game.reset()
	var game = main.game
	game.stage = stop
	game.station = Station.new(stop)
	game.station.cleared = game.station.waves.size() - 2
	game.hero.pos.x = game.station.waves[game.station.cleared].at - 350.0
	main.camera_x = Station.camera_target(game.hero.pos.x, game.station.world_right)
	var dt := 1.0 / hz
	var steady := true
	Input.action_press("east")
	for tick in 3 * hz:
		var last: float = main.camera_x
		main._physics_process(dt)
		steady = steady and absf(main.camera_x - last) <= 620.0 * dt + 0.001
		if game.station.active:
			break
	var locked: float = main.camera_x
	var held: bool = steady and locked > 0 and game.station.active and game.hero.pos.x - game.station.enemy_left >= 450.0
	game.hero.invuln = 20.0
	for direction in ["east", "west"]:
		Input.action_press(direction)
		for tick in 4 * hz:
			main._physics_process(dt)
			held = held and is_equal_approx(main.camera_x, locked) and game.station.active
		Input.action_release(direction)
		var screen: float = game.hero.pos.x - main.camera_x
		print(hz, "Hz arena ", stop, " ", direction, ": screen=", screen, " camera=", locked, " -> ", main.camera_x)
		if direction == "east":
			held = held and screen >= 1180.0 and screen <= 1230.0
		else:
			held = held and screen >= 50.0 and screen <= 100.0
	var before_clear: float = game.hero.pos.x
	for tick in 3 * hz:
		game.enemies.clear()
		main._physics_process(dt)
		if not game.station.active:
			break
	return held and not game.station.active and is_equal_approx(before_clear, game.hero.pos.x) \
		and main.camera_x < locked and locked - main.camera_x <= 620.0 * dt + 0.001


# A forward camera lead carried over from an earlier wave must not cause a snap.
func _flank_camera(main: Node, hz: int, stop: int) -> bool:
	var game = main.game
	game.reset()
	game.stage = stop
	game.station = Station.new(stop)
	game.station.cleared = game.station.waves.size() - 2
	var start: float = game.station.waves[game.station.cleared].at
	game.hero.pos.x = start
	game.hero.invuln = 5.0
	game.started = true
	main.camera_x = Station.camera_target(start, game.station.world_right) + 120.0
	var arena := -1.0
	var dt := 1.0 / hz
	for tick in hz:
		var previous: float = main.camera_x
		main._physics_process(dt)
		if tick == 0:
			arena = game.station.arena_left
		if not game.station.arena_locked or not is_equal_approx(game.station.arena_left, arena) \
				or absf(main.camera_x - previous) > 620.0 * dt + 0.001 or game.hero.pos.x != start:
			return false
		if tick >= hz / 2.0 and not is_equal_approx(main.camera_x, arena):
			return false
	return start - game.station.enemy_left >= 450.0


func _porter_focus(main: Node, hz: int) -> bool:
	var game = main.game
	game.reset()
	game.station.cleared = 11
	game.hero.pos.x = game.station.waves[11].at - 400.0
	main.camera_x = Station.camera_target(game.hero.pos.x, game.station.world_right)
	var dt := 1.0 / hz
	for tick in 2 * hz:
		_step_inputs(main, Vector2.RIGHT, false, dt)
		if game.station.active:
			break
	if game.enemies.is_empty():
		return false
	var locked: float = main.camera_x
	var initial: float = main.scale.x
	var peak := initial
	for tick in 2 * hz:
		var previous: float = main.scale.x
		main._physics_process(dt)
		if not is_equal_approx(locked, main.camera_x) or absf(main.scale.x - previous) > 0.13 * dt:
			return false
		peak = maxf(peak, main.scale.x)
	print(hz, "Hz porter focus=", initial, " -> ", peak, " -> ", main.scale.x)
	return peak > 1.06 and is_equal_approx(main.scale.x, 1.03)


func _street_zoom(main: Node, offsets: Array) -> bool:
	var game = main.game
	game.reset()
	main.camera_x = 0.0
	for tick in 90:
		_step_inputs(main, Vector2.RIGHT, false)
	var normal: float = main.scale.x
	game.enemies.clear()
	for dx: int in offsets:
		var feet: Vector2 = game.hero.pos + Vector2(dx, 0)
		game.enemies.append(preload("res://combat.gd").Fighter.new(feet, 100, 1, -1))
	main._physics_process(FRAME)
	var first: float = main.scale.x
	for tick in 40:
		main._physics_process(FRAME)
	var wide: float = main.scale.x
	game.enemies.clear()
	main._physics_process(FRAME)
	var released: float = main.scale.x
	for tick in 90:
		main._physics_process(FRAME)
	print("Street zoom ", offsets.size(), " enemies: ", normal, " -> ", first, " -> ", wide, " -> ", main.scale.x)
	return wide >= 1.0 and wide < first and first < normal and normal < 1.08 \
		and released < normal and is_equal_approx(main.scale.x, normal)


func _segment_camera(main: Node) -> bool:
	if not main.begin_slot(1, false):
		return false
	var game = main.game
	for tick in 1200:
		if game.station.cleared == 3:
			break
		game.hero.pos.x = game.station.waves[game.station.cleared].at
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		game.enemies.clear()
		main.session.observe(main)
	main.show_title()
	if not main.begin_slot(1, true) or game.station.cleared != 3:
		return false
	var resumed: float = game.hero.pos.x - main.camera_x
	main._physics_process(FRAME)
	game.hero.pos.x += 80
	game.state = "lost"
	Input.action_press("checkpoint")
	await physics_frame
	main._physics_process(FRAME)
	Input.action_release("checkpoint")
	var retried: float = game.hero.pos.x - main.camera_x
	print("Segment screen x on resume=", resumed, " retry=", retried, " state=", game.state)
	for tick in 60:
		_step_inputs(main, Vector2.LEFT, false)
	return game.state == "fight" and resumed > 70 and resumed < 1210 and is_equal_approx(resumed, retried) \
		and game.hero.pos.x == game.station.segment_left and is_equal_approx(game.hero.pos.x - main.camera_x, resumed)
