extends SceneTree

const Combat = preload("res://combat.gd")
const HeroView = preload("res://hero_view.gd")
const DT := 1.0 / 60.0
const ANCHOR := Vector2i(172, 274)
const FRAME := Vector2i(344, 296)
const GROUND_TOLERANCE := 4
const STRIDE_FLIGHT := 10
const SOLE_BAND := 8
const SOLE_DRIFT := 12

var _viewport := SubViewport.new()
var _canvas := Node2D.new()
var _fighter: Combat.Fighter
var _airborne: HeroView.Silhouette
var _punch_lead := 0.0
var _charge := 0.0
var _elapsed := 0.0
var _dash_facing := 0
var _dashing := false
var _jump_ticks := 7
var _dash_path := PackedVector2Array()
var _trail := Vector2.ZERO
var _failures := 0
var _evade_age := -1.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Hero visual test needs a renderer. Run without --headless.")
		quit(1)
		return
	_viewport.size = FRAME
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_viewport.add_child(_canvas)
	_canvas.draw.connect(_draw_hero)

	for facing in [-1, 1]:
		await _check_close_combat(facing)
	await _check_charge_aura()
	await _check_jump()
	var right_jab := await _check_facing(Vector2.RIGHT)
	var left_jab := await _check_facing(Vector2.LEFT)
	var reversal := Combat.new()
	reversal.step(DT, Vector2.ZERO, true, false, false)
	# Two frozen ticks advance the drawing only. Reverse on the first free tick.
	_punch_lead = 2.0 * DT
	reversal.step(DT, Vector2.LEFT, false, false, false)
	_expect(reversal.hero.facing == -1 and _overlap(await _silhouette(reversal.hero), right_jab[3]) > 0.85,
		"reversing movement keeps the jab extended toward its original target")
	_punch_lead = 0.0
	for tick in right_jab.size():
		right_jab[tick].flip_x()
		_expect(_overlap(left_jab[tick], right_jab[tick]) > 0.94, "mirrored jab tick %d" % tick)
	print("Hero visuals: connected poses, grounded footwork, strike recovery, movement release, facing and jump, %d failures" % _failures)
	quit(int(_failures > 0))


func _check_close_combat(facing: int) -> void:
	var hero := Combat.new().hero
	hero.facing = facing
	var idle := await _silhouette(hero)
	hero.pose = "grab"
	var grip := await _silhouette(hero)
	_grounded(grip, "grab")
	_connected(grip, "grab")
	var reach := _strike_reach(grip.get_data(), facing)
	_expect(reach >= 58 and reach <= 69, "grab reaches the held opponent's collar (%d px)" % reach)

	hero.pose = "throw"
	hero.grab_facing = facing
	hero.facing = -facing
	hero._pose_time = Combat.THROW_TIME
	_expect(_overlap(await _silhouette(hero), grip) > 0.98, "back throw starts with the same grip")
	hero._pose_time = Combat.THROW_TIME - 9 * DT
	var lift := await _silhouette(hero)
	_grounded(lift, "throw")
	_expect(lift.get_pixel(ANCHOR.x + 42 * facing, ANCHOR.y - 145).r > 0.0, "throw lifts above shoulder height")
	hero._pose_time = Combat.THROW_TIME - 15 * DT
	var release := await _silhouette(hero)
	_expect(release.get_pixel(ANCHOR.x - 42 * facing, ANCHOR.y - 145).r > 0.0, "back throw turns after lifting")
	hero._pose_time = 0.0
	var recovered := await _silhouette(hero)
	_expect(_strike_reach(recovered.get_data(), -facing) < reach - 6, "throw brings the hands back")

	hero.facing = facing
	hero.pose = "guard"
	var braced := await _silhouette(hero)
	_grounded(braced, "guard")
	_expect(_top(braced) >= _top(idle) + 4, "guard lowers the stance")
	var stance := await _render(hero)
	var mint := 0
	for y in range(ANCHOR.y - 110, ANCHOR.y - 32):
		for x in range(55, 80):
			var color := stance.get_pixel(ANCHOR.x + facing * x, y)
			if color.g > 0.85 and color.b > 0.7 and color.r < 0.75 and color.a > 0.5:
				mint += 1
	_expect(mint == 0, "guard holds a bare stance without a persistent mint arc")

	hero.pose = "dodge"
	hero.facing = -facing
	hero.dodge_direction = Vector2(facing, 0)
	hero._pose_time = Combat.DODGE_TIME * 0.5
	var dash := await _silhouette(hero)
	# Compare the same dash pose, with and without the echo at the point of contact.
	var normal := await _render(hero)
	_evade_age = 0.08
	var flash := await _render(hero)
	_evade_age = 0.40
	var faded := await _render(hero)
	_evade_age = -1.0
	var changed := 0
	for y in range(ANCHOR.y - 140, ANCHOR.y):
		for dx in range(84, 156):
			var x := ANCHOR.x - facing * dx
			if flash.get_pixel(x, y).a > normal.get_pixel(x, y).a + 0.10:
				changed += 1
	_expect(changed > 450, "perfect dodge leaves a visible echo at the attack")
	_expect(normal.get_data() == faded.get_data(), "the echo fades before the response window closes")
	_expect(_top(dash) > _top(idle) + 20, "dodge leans into the dash")
	_expect(_strike_reach(dash.get_data(), facing) > 63, "dodge leans toward travel during a reversal")
	var moving := await _render(hero)
	hero._pose_time = 0.0
	var stopped := await _render(hero)
	_expect(_trail_pixels(moving, facing) > 150, "dodge leaves an afterimage behind")
	_expect(_trail_pixels(stopped, facing) == 0, "dodge trail fades before recovery")


func _trail_pixels(frame: Image, facing: int) -> int:
	var count := 0
	for y in range(ANCHOR.y - 125, ANCHOR.y - 15):
		for x in range(90, 150):
			if frame.get_pixel(ANCHOR.x - facing * x, y).a > 0.1:
				count += 1
	return count


func _check_facing(direction: Vector2) -> Array[Image]:
	var facing := "right" if direction.x > 0 else "left"
	var standing := Combat.new()
	standing.hero.facing = int(direction.x)
	var guard := await _silhouette(standing.hero)
	_connected(guard, facing + " guard")
	var guard_support := _grounded(guard, facing + " guard")
	await _check_charged_punch(direction, facing, guard)
	await _check_charged_walk(direction, facing)
	await _check_air_charge(direction, facing, 139, true)
	for gap in [139, 315, 0]:
		await _check_air_charge(direction, facing, gap)
	var moving := Combat.new()
	# Leave room for both cycles and the moving strike and release checks.
	if direction == Vector2.LEFT:
		moving.hero.pos.x += 600.0
	var strides: Array[Image] = []
	var stride_shapes := {}
	var previous_support := PackedInt32Array()
	var flight_ticks := 0
	var highest_head := ANCHOR.y
	var lowest_head := 0
	# Observe two full running cycles, including the wrap from the last pose to the first.
	for tick in 64:
		moving.step(DT, direction, false, false, false)
		var stride := await _silhouette(moving.hero)
		var label := "%s stride %d" % [facing, tick]
		var support := _grounded(stride, label, roundi(moving.hero.pos.x), true)
		flight_ticks = flight_ticks + 1 if support.is_empty() else 0
		_expect(flight_ticks <= 4, label + " lands after a brief running flight")
		if tick >= 4 and not support.is_empty() and not previous_support.is_empty():
			var transfer := _support_distance(previous_support, support)
			_expect(transfer <= 24, "%s keeps the next planted sole near the last contact (%d px)" % [label, transfer])
			var center_shift := absf(_support_center(previous_support) - _support_center(support))
			_expect(center_shift <= 30.0, "%s keeps the grounded sole center continuous (%.1f px)" % [label, center_shift])
		previous_support = support
		if tick >= 4:
			var head := _top(stride)
			highest_head = mini(highest_head, head)
			lowest_head = maxi(lowest_head, head)
		var fingerprint := hash(stride.get_data())
		if not stride_shapes.has(fingerprint):
			_connected(stride, label)
			stride_shapes[fingerprint] = true
			strides.append(stride)
	var distinct: Array[Image] = []
	for stride in strides:
		if _overlap(stride, guard) > 0.98:
			continue
		var duplicate := false
		for other in distinct:
			if _overlap(stride, other) >= 0.98:
				duplicate = true
				break
		if not duplicate:
			distinct.append(stride)
	_expect(distinct.size() >= 14, "%s shows at least 14 running silhouettes (got %d)" % [facing, distinct.size()])
	_expect(lowest_head - highest_head <= 10, "%s strides keep the head within a 10 px bob (got %d)" %
		[facing, lowest_head - highest_head])

	var strikes: Array[Image] = []
	var jab: Array[Image] = []
	# Earn each follow-up so its facing is captured at the start of that punch.
	for step in 3:
		var game := Combat.new()
		game.hero.facing = int(direction.x)
		game.enemies.append(Combat.Fighter.new(game.hero.pos + direction * 55, 100, 1, -game.hero.facing))
		for previous in step:
			game.step(DT, Vector2.ZERO, true, false, false)
			for tick in 24:
				game.step(DT, Vector2.ZERO, false, false, false)
		game.step(DT, Vector2.ZERO, true, false, false)
		_expect(game.hero.punch_step == step, "%s starts punch %d" % [facing, step + 1])
		var label := "%s punch %d" % [facing, step + 1]
		var poses: Array[Image] = []
		var freeze := 3 if step == 2 else 0
		for tick in 11 + freeze:
			_punch_lead = mini(tick, freeze) * DT
			var pose := await _silhouette(game.hero)
			poses.append(pose)
			var pose_label := "%s tick %d" % [label, tick]
			_expect(_support_distance(_grounded(pose, pose_label), guard_support) <= SOLE_DRIFT,
				pose_label + " stays planted")
			if step == 2 and tick - freeze in [6, 10]:
				_punch_lead = 0.0
				var uninterrupted := await _silhouette(game.hero)
				var reference := poses[6] if tick - freeze == 6 else poses[-1]
				_expect(_overlap(uninterrupted, reference) > 0.99, pose_label + " matches contact or recovery without hit stop")
			if tick >= freeze:
				game.step(DT, Vector2.ZERO, false, false, false)
		_punch_lead = 0.0
		_expect(_overlap(await _silhouette(game.hero), guard) > 0.94, label + " retracts to guard")
		if step == 0:
			jab = poses
			_check_punch(jab, facing + " jab", int(direction.x), [50, 39, 81, 88, 88, 88, 63, 63, 52, 52, 52], 6)
		elif step == 1:
			_check_punch(poses, facing + " cross", int(direction.x), [47, 46, 41, 72, 79, 79, 79, 48, 47, 49, 49], 8)
		else:
			_check_punch(poses, facing + " uppercut", int(direction.x),
				[47, 45, 40, 42, 48, 56, 53, 45, 45, 51, 51, 51, 44, 45], 12)
			var heights := [157, 152, 146, 135, 144, 151, 158, 161, 161, 158, 158, 153, 150, 153]
			for tick in poses.size():
				var height := ANCHOR.y - _top(poses[tick])
				_expect(absi(height - heights[tick]) <= 2, "%s uppercut tick %d rises from crouch (%d px)" % [facing, tick, height])
		if direction == Vector2.RIGHT:
			await _check_air_punch_landing(poses, step)
		var contact := poses[[3, 4, 6][step]]
		_connected(contact, label)
		_expect(_overlap(contact, guard) < 0.96, label + " visibly extends from guard")
		for other in strikes:
			_expect(_overlap(contact, other) < 0.96, label + " has its own strike silhouette")
		strikes.append(contact)

	var kicking := Combat.new()
	kicking.hero.facing = int(direction.x)
	kicking.step(DT, Vector2.ZERO, false, true, false)
	var support := guard_support
	var kick: Image
	for tick in 7:
		if tick > 0:
			kicking.step(DT, Vector2.ZERO, false, false, false)
		var label := "%s kick tick %d" % [facing, tick]
		kick = await _silhouette(kicking.hero)
		var sole := _grounded(kick, label)
		_expect(_support_distance(sole, support) <= SOLE_DRIFT, label + " stays planted")
		support = sole
	_connected(kick, facing + " kick")
	var reach := _strike_reach(kick.get_data(), int(direction.x))
	_expect(absi(reach - 66) <= 2, "%s ground kick reaches 66 px (got %d)" % [facing, reach])
	for punch in strikes:
		_expect(_overlap(kick, punch) < 0.96, facing + " kick reads differently from each punch")
	for step in 3:
		await _check_air_punch(direction, facing, step, 0)
		await _check_air_punch(direction, facing, step, step + 1)
	await _check_air_kick(int(direction.x), facing)
	for freeze in [0, 4]:
		await _check_knee(direction, facing, guard, freeze)
		await _check_spin_kick(direction, facing, guard, freeze)

	moving.step(DT, direction, true, false, false)
	for tick in 3:
		moving.step(DT, direction, false, false, false)
	var traveling_punch := await _silhouette(moving.hero)
	_connected(traveling_punch, facing + " traveling punch")
	_grounded(traveling_punch, facing + " traveling punch")
	_expect(_overlap(traveling_punch, strikes[0]) > 0.65, facing + " traveling punch still shows the strike")
	for tick in range(3, 9):
		moving.step(DT, direction, false, false, false)
	var traveling_recovery := await _silhouette(moving.hero)
	_grounded(traveling_recovery, facing + " traveling recovery", 0, true)
	var stride_match := 0.0
	for stride in strides:
		stride_match = maxf(stride_match, _overlap(traveling_recovery, stride))
	_expect(stride_match > 0.87 and _overlap(traveling_recovery, guard) < 0.93,
		facing + " held movement resumes a stride during punch recovery")

	await _check_release(moving, guard, facing + " punch")
	for tick in 15:
		moving.step(DT, direction, false, false, false)
	var before_release_step := moving.hero.pos.x
	moving.step(DT, direction, false, false, false)
	var release_speed := (moving.hero.pos.x - before_release_step) * direction.x / DT
	_expect(moving.hero.pose == "walk" and is_equal_approx(release_speed, Combat.HERO_SPEED),
		facing + " is still running at full speed when movement is released")
	await _check_release(moving, guard, facing + " run")

	# Leave room to travel in either direction through extension.
	moving = Combat.new()
	moving.hero.pos.x += 150.0
	for tick in 10:
		moving.step(DT, direction, false, false, false)
	moving.step(DT, direction, false, true, false)
	var plant_x := moving.hero.pos.x
	for tick in 6:
		moving.step(DT, direction, false, false, false)
	# Compare in world space as the fighter advances over the planted shoe.
	_canvas.position.x = roundf(moving.hero.pos.x - plant_x)
	_expect(_canvas.position.x * direction.x > 0, facing + " kick travels forward")
	var traveling_kick := await _silhouette(moving.hero)
	_canvas.position.x = 0.0
	_connected(traveling_kick, facing + " traveling kick")
	_grounded(traveling_kick, facing + " traveling kick")
	_expect(_overlap(traveling_kick, kick) > 0.65, facing + " moving kick still shows the full kick")
	return jab


func _check_charged_walk(direction: Vector2, facing: String) -> void:
	var game := Combat.new()
	game.hero.pos.x += 300.0
	game.hero.facing = int(direction.x)
	_charge = 1.0
	var crouch := await _silhouette(game.hero)
	var steps := {}
	# Capture every tick for half a second after blending into the normal walking pace.
	for tick in 38:
		game.step(DT, direction, false, false, false, -1.0, false, true)
		if tick < 8:
			continue
		if tick == 8:
			_expect_body_aura(await _gold_pixels(game.hero), game.hero, facing + " charged walk")
		var pose := await _silhouette(game.hero)
		_expect(_top(pose) < _top(crouch) - 10, "%s charged walk rises from crouch at tick %d" % [facing, tick])
		var legs := pose.get_data().slice((ANCHOR.y - 50) * FRAME.x)
		steps[hash(legs)] = true
	_expect(steps.size() == 8, "%s charged walk shows eight leg poses (got %d)" % [facing, steps.size()])
	for tick in 8:
		game.step(DT, Vector2.ZERO, false, false, false, -1.0, false, true)
	_expect(_overlap(await _silhouette(game.hero), crouch) > 0.99, facing + " stops in the same charged crouch")
	_charge = 0.0


func _check_charged_punch(direction: Vector2, facing: String, guard: Image) -> void:
	var game := Combat.new()
	game.hero.pos.x += 300.0
	game.hero.facing = int(direction.x)
	_charge = 1.0
	var crouch := await _silhouette(game.hero)
	_grounded(crouch, facing + " full charge")
	_expect(_top(crouch) >= _top(guard) + 30, facing + " lowers into a full charge")

	_dash_facing = game.hero.facing
	var origin := game.hero.pos
	for tick in 3:
		game.step(DT, Vector2.ZERO, tick == 0, false, false, -1.0, tick == 0)
		_trail = origin - game.hero.pos
		_dashing = game.dashing
		if tick == 0:
			# The dash must take priority even with the previous frame's full meter.
			_expect(_dashing and (await _gold_pixels(game.hero, _dash_facing)).size() < 12,
				facing + " first dash frame clears the charge aura")
			_charge = 0.0
	var dash := await _silhouette(game.hero)
	# Sample ahead of the fighter to exclude the trailing afterimages.
	_expect((await _gold_pixels(game.hero, _dash_facing)).size() < 12, facing + " dash clears the charge aura")
	var reach := _strike_reach(dash.get_data(), _dash_facing)
	_expect(_dashing and absi(reach - 79) <= 2, "%s dash reaches 79 px (got %d)" % [facing, reach])

	# A point-blank strike has no trail. Only its drawing advances during hit stop.
	game = Combat.new()
	game.hero.pos.x = 450.0
	origin = game.hero.pos
	game.hero.facing = _dash_facing
	var porter := Combat.Fighter.new(origin + direction * 55, 300, Combat.Station.CART_KIND, -_dash_facing)
	porter.porter = true
	game.enemies.append(porter)
	game.step(DT, Vector2.ZERO, true, false, false, -1.0, true)
	_expect(not game.dashing and game.hero.pos == origin and porter.hp == 255,
		facing + " strikes the point-blank porter without moving")
	_trail = Vector2.ZERO
	_dashing = game.dashing
	for tick in [0, 5]:
		_punch_lead = tick * DT
		var strike := await _silhouette(game.hero)
		reach = _strike_reach(strike.get_data(), _dash_facing)
		var expected := 100 if tick == 0 else 95
		_expect(absi(reach - expected) <= 2,
			"%s charged hit tick %d reaches %d px (got %d)" % [facing, tick, expected, reach])
	game.step(DT, -direction, false, false, false)
	var reversal := await _silhouette(game.hero)
	_expect(game.hero.facing == -_dash_facing and _strike_reach(reversal.get_data(), _dash_facing) >= 93,
		facing + " charged follow-through stays on target when movement reverses")
	_punch_lead = 0.0
	_dash_facing = 0


func _check_air_charge(direction: Vector2, facing: String, gap: int, porter := false) -> void:
	var game := Combat.new()
	# Keep both the 315 px target and the whole dash between the start and first encounter.
	game.hero.pos.x = 630.0 if direction.x < 0 else 430.0
	game.hero.facing = int(direction.x)
	var label := "%s air charge (gap %d)" % [facing, gap]
	if porter:
		label += " against porter"
	_charge = 1.0
	var hands := [Vector2(-15, -75), Vector2(-37, -66), Vector2(-40, -74), Vector2(-35, -79)]
	# Release late on the long hit so the recovery crosses the landing.
	for tick in (27 if gap == 315 else 14):
		game.step(DT, Vector2.ZERO, false, false, tick == 0, -1.0, false, true)
		if gap != 139 or tick > 6:
			continue
		_jump_ticks = tick + 1
		var hand := HeroView.charge_hand(game.hero, _charge, _jump_ticks)
		var expected: Vector2 = hands[tick >> 1] - Vector2(0, game.hero.height)
		_expect(hand.distance_to(expected) < 1.0, label + " tracks the gathering fist on tick %d" % tick)
		_airborne = HeroView.Silhouette.new()
		var pose := await _silhouette(game.hero)
		var point := ANCHOR + Vector2i((expected * Vector2(direction.x, 1)).round())
		_expect(pose.get_data()[point.y * FRAME.x + point.x] != 0 and _airborne.covers(Vector2(point)),
			label + " draws and masks the gathering fist on tick %d" % tick)
	_jump_ticks = 7
	_charge = 0.0
	_dash_facing = game.hero.facing
	var origin := game.hero.pos
	_dash_path.append(origin - Vector2(0, game.hero.height))
	var target: Combat.Fighter
	if gap > 0:
		target = Combat.Fighter.new(origin + direction * gap, 100, Combat.Station.CART_KIND if porter else 1, -_dash_facing)
		target.porter = porter
		target._pose_time = 1.0
		game.enemies.append(target)
	for tick in range(1, 11):
		game.step(DT, Vector2.ZERO, tick == 1, false, false, -1.0, tick == 1)
		if gap == 139 and not porter and tick == 3:
			_expect(game.dashing and target.hp == 55 and game.attack_count == 0,
				label + " hits once mid-dash before the finishing punch")
		_dash_path.append(game.hero.pos - Vector2(0, game.hero.height))
		_trail = _dash_path[0] - _dash_path[-1]
		_dashing = game.dashing
		if not _dashing:
			break
		if tick in [1, 3, 7]:
			var dash := await _silhouette(game.hero)
			var feet := ANCHOR.y - roundi(game.hero.height)
			var reach := _strike_reach(dash.get_data(), _dash_facing, feet)
			_expect(absi(reach - (65 if tick == 1 else 80)) <= 2, label + " airborne dash at tick %d" % tick)
	_expect(not _dashing and is_equal_approx(-_trail.x * _dash_facing, 54.0 if porter else 210.0),
		label + " ends the dash at the expected distance")
	if target != null:
		_expect(target.hp == 55, label + " deals exactly 45 damage through the finishing punch")
	var freeze := 5 if porter or gap == 315 else 0
	for tick in 11 + freeze:
		_punch_lead = mini(tick, freeze) * DT
		if tick > freeze:
			game.step(DT, -direction, false, false, false)
		_airborne = HeroView.Silhouette.new()
		var strike := await _silhouette(game.hero)
		if game.hero.height == 0:
			_grounded(strike, label + " lands during recovery")
			break
		var point := ANCHOR + Vector2i(94 * _dash_facing, -59 - roundi(game.hero.height))
		var extended := tick < (7 if freeze > 0 else 4)
		_expect((strike.get_data()[point.y * FRAME.x + point.x] != 0) == extended and
			_airborne.covers(Vector2(point)) == extended, label + " fist and mask agree at tick %d" % tick)
	_expect(game.hero.facing == -_dash_facing, label + " reverses movement during recovery")
	_expect((game.hero.height == 0.0) == (gap == 315), label + " lands only on the late release")
	_airborne = null
	_punch_lead = 0.0
	_dash_facing = 0
	_trail = Vector2.ZERO
	_dash_path.clear()


func _check_knee(direction: Vector2, facing: String, guard: Image, freeze: int) -> void:
	var game := Combat.new()
	game.hero.pos.x = 450.0
	game.hero.facing = int(direction.x)
	var label := "%s JK (freeze %d)" % [facing, freeze]
	game.enemies.append(Combat.Fighter.new(game.hero.pos + direction * 75, 15, 1, -game.hero.facing))
	game.step(DT, Vector2.ZERO, true, false, false)
	for tick in 20:
		game.step(DT, Vector2.ZERO, false, false, false)
	if freeze > 0:
		game.enemies.append(Combat.Fighter.new(game.hero.pos + direction * 75, 100, 1, -game.hero.facing))
	game.step(DT, Vector2.ZERO, false, true, false)
	_expect(game.hero.knee_kick and game.kick_connected == (freeze > 0), label + " follows the jab")
	for tick in 14 + freeze:
		_punch_lead = mini(tick, freeze) * DT
		if tick > freeze:
			game.step(DT, Vector2.ZERO, false, false, false)
		var pose := await _silhouette(game.hero)
		var frame := label + " tick %d" % tick
		var support := _grounded(pose, frame)
		_expect(support.has(ANCHOR.x - 36 * int(direction.x)), frame + " plants the rear shoe")
		var reach := _strike_reach(pose.get_data(), int(direction.x))
		if tick == 5 or tick == 8 + freeze:
			_expect(reach < 43, frame + " tucks the knee")
		if tick == 6:
			_connected(pose, frame)
			var spark := HeroView.kick_contact(game.hero) - game.hero.pos
			_expect(spark == Vector2(50 * direction.x, -74), frame + " aims at the leading knee")
			_expect(absi(reach - 50) <= 2 and pose.get_pixelv(ANCHOR + Vector2i(spark - direction * 2)).r > 0,
				frame + " drives the bent knee to the spark")
	_punch_lead = 0.0
	game.step(DT, Vector2.ZERO, false, false, false)
	_expect(_overlap(await _silhouette(game.hero), guard) > 0.94, label + " returns to guard")


func _check_spin_kick(direction: Vector2, facing: String, guard: Image, freeze: int) -> void:
	var game := Combat.new()
	game.hero.pos.x = 450.0
	game.hero.facing = int(direction.x)
	var label := "%s JJK (freeze %d)" % [facing, freeze]
	# Earn both punches on targets that leave the lane clear for a missed finisher.
	for step in 2:
		game.enemies.append(Combat.Fighter.new(game.hero.pos + direction * 75, 15, 1, -game.hero.facing))
		game.step(DT, Vector2.ZERO, true, false, false)
		for tick in 24:
			game.step(DT, Vector2.ZERO, false, false, false)
	if freeze > 0:
		game.enemies.append(Combat.Fighter.new(game.hero.pos + direction * 110, 100, 1, -game.hero.facing))
	game.step(DT, Vector2.ZERO, false, true, false)
	_expect(game.hero.spin_kick and game.kick_connected == (freeze > 0), label + " starts the spinning finisher")
	# The sweep fades over held drawings. Sample each drawing on its first tick.
	var first_ticks := [0, 1, 2, 3, 4, 5, 6, 8, 9, 10, 12, 13] if freeze == 0 else [0, 1, 2, 3, 4, 5, 6, 10, 12, 13, 15, 16]
	var shapes := {}
	for tick in 14 + freeze:
		_punch_lead = mini(tick, freeze) * DT
		if tick > freeze:
			# Change movement on contact while the boot stays aimed at the original target.
			var move := -direction if tick == 6 and freeze > 0 else Vector2.ZERO
			game.step(DT, move, false, false, false)
		var pose := await _silhouette(game.hero)
		var frame := label + " tick %d" % tick
		_grounded(pose, frame)
		var pixels := pose.get_data()
		if tick in first_ticks:
			_connected(pose, frame)
			shapes[hash(pixels)] = true
		if tick == 6:
			var reach := _strike_reach(pixels, int(direction.x))
			_expect(absi(reach - 97) <= 3, "%s extends the boot 97 px (got %d)" % [frame, reach])
			if freeze > 0:
				_expect(game.hero.facing == -int(direction.x), frame + " reverses movement")
	_punch_lead = 0.0
	_expect(shapes.size() == 12, "%s shows all twelve drawings (got %d)" % [label, shapes.size()])
	game.step(DT, Vector2.ZERO, false, false, false)
	var recovery := await _silhouette(game.hero)
	if freeze > 0:
		recovery.flip_x()
	_expect(_overlap(recovery, guard) > 0.94, label + " returns to guard")


func _check_air_kick(direction: int, facing: String) -> void:
	var game := Combat.new()
	game.hero.facing = direction
	game.step(DT, Vector2.ZERO, false, false, true)
	for tick in 9:
		game.step(DT, Vector2.ZERO, false, false, false)
	game.step(DT, Vector2.ZERO, false, true, false)
	for tick in 6:
		game.step(DT, Vector2.ZERO, false, false, false)
	_airborne = HeroView.Silhouette.new()
	var kick := await _silhouette(game.hero)
	_connected(kick, facing + " air kick")
	var feet := ANCHOR.y - roundi(game.hero.height)
	var shoe := Vector2(ANCHOR.x + 86 * direction, feet - 88)
	_expect(_airborne.covers(shoe) and not _airborne.covers(shoe + Vector2(0, 30)),
		facing + " air kick masks projectiles at the shoe and leaves space below it")
	_airborne = null
	var bottom := floori(kick.get_data().rfind(255) / float(FRAME.x))
	_expect(game.hero.height > 0.0 and feet - bottom >= 30, facing + " air kick tucks the trailing leg")
	var reach := _strike_reach(kick.get_data(), direction, feet)
	_expect(absi(reach - 93) <= 2, "%s air kick reaches 93 px (got %d)" % [facing, reach])


func _strike_reach(pixels: PackedByteArray, direction: int, feet := ANCHOR.y) -> int:
	# Leading edge above the waist in the approved previews, relative to the feet.
	var reach := 0
	for pixel in range((feet - 130) * FRAME.x, (feet - 66) * FRAME.x):
		if pixels[pixel]:
			reach = maxi(reach, (pixel % FRAME.x - ANCHOR.x) * direction)
	return reach


func _check_punch(poses: Array[Image], punch: String, direction: int, reach_by_tick: Array, count: int) -> void:
	var shapes := {}
	for tick in poses.size():
		var label := "%s tick %d" % [punch, tick]
		var pixels := poses[tick].get_data()
		shapes[hash(pixels)] = true
		var reach := _strike_reach(pixels, direction)
		_expect(absi(reach - reach_by_tick[tick]) <= 2, "%s reaches %d px (got %d)" % [label, reach_by_tick[tick], reach])
		if tick == 0 or reach_by_tick[tick] != reach_by_tick[tick - 1]:
			_connected(poses[tick], label)
	_expect(shapes.size() == count, "%s shows %d distinct poses (got %d)" % [punch, count, shapes.size()])


func _check_jump() -> void:
	var game := Combat.new()
	var guard := await _silhouette(game.hero)
	var guard_top := _top(guard)

	game.step(DT, Vector2.ZERO, false, false, true)
	var takeoff := await _silhouette(game.hero)
	_expect(_top(takeoff) <= guard_top - 4, "the hero rises as soon as he leaves the ground")
	for tick in 18:
		game.step(DT, Vector2.ZERO, false, false, false)
	var airborne := await _silhouette(game.hero)
	_connected(airborne, "airborne hero")
	var apex_top := _top(airborne)
	_expect(apex_top > 0, "the jumping hero fits inside the rendered frame")
	_expect(apex_top <= _top(takeoff) - 30, "the hero continues rising toward the apex")
	for tick in 15:
		game.step(DT, Vector2.ZERO, false, false, false)
	var descending_top := _top(await _silhouette(game.hero))
	_expect(descending_top >= apex_top + 15 and descending_top < guard_top,
		"the hero descends toward the grounded head height")
	for tick in 12:
		game.step(DT, Vector2.ZERO, false, false, false)
	var landing := await _silhouette(game.hero)
	_grounded(landing, "jump landing")
	_expect(_overlap(landing, guard) > 0.94, "landing returns the hero to guard")


func _start_air_punch(game: Combat, direction: Vector2, step: int, jump_ticks: int) -> void:
	game.hero.facing = int(direction.x)
	# A ground opener leaves enough airtime to see the entire hook recovery.
	if step == 2 and jump_ticks < 32:
		game.enemies.append(Combat.Fighter.new(game.hero.pos + direction * 55, 15, 1, -game.hero.facing))
		game.step(DT, Vector2.ZERO, true, false, false)
		for tick in 20:
			game.step(DT, Vector2.ZERO, false, false, false)
	game.step(DT, Vector2.ZERO, false, false, true)
	for tick in jump_ticks:
		var remaining := jump_ticks - tick
		var opener := (step >= 1 and remaining == 16) or (step == 2 and remaining == 32)
		if opener:
			# Defeated targets earn the follow-up without hitting again on a whiff.
			game.enemies.append(Combat.Fighter.new(game.hero.pos + direction * 55, 15, 1, -game.hero.facing))
		game.step(DT, Vector2.ZERO, opener, false, false)
	game.step(DT, Vector2.ZERO, true, false, false)
	_expect(game.hero.pose == "punch" and game.hero.punch_step == step, "starts air punch %d" % (step + 1))


func _check_air_punch(direction: Vector2, facing: String, step: int, freeze: int) -> void:
	var game := Combat.new()
	_start_air_punch(game, direction, step, 16)
	var name: String = ["jab", "cross", "hook"][step]
	var shapes := {}
	for tick in 11 + freeze:
		_punch_lead = mini(tick, freeze) * DT
		if tick > freeze:
			game.step(DT, -direction, false, false, false)
		_airborne = HeroView.Silhouette.new()
		var pose := await _silhouette(game.hero)
		var pixels := pose.get_data()
		var feet := ANCHOR.y - roundi(game.hero.height)
		var bottom := floori(pixels.rfind(255) / float(FRAME.x))
		var label := "%s air %s tick %d (freeze %d)" % [facing, name, tick, freeze]
		_expect(feet - bottom >= (14 if step == 2 else 15), label + " keeps knees tucked")
		var shape := hash(pixels.slice((feet - 170) * FRAME.x, feet * FRAME.x))
		if not shapes.has(shape):
			_connected(pose, label)
		shapes[shape] = true
		var fist := Vector2i(ANCHOR.x + 73 * int(direction.x), feet - (53 if step == 0 else 88))
		var extended := tick >= 3 and tick <= (6 if step == 1 else 5 + freeze)
		if step == 2:
			# The fist rises between the contact and follow-through drawings.
			var sample := Vector2i(51, -117) if tick == 6 else Vector2i(45, -126)
			fist = Vector2i(ANCHOR.x + sample.x * int(direction.x), feet + sample.y)
			extended = tick >= 6 and tick <= (10 if freeze else 8)
		_expect((pixels[fist.y * FRAME.x + fist.x] != 0) == extended, label + " draws the forward fist on contact")
		_expect(_airborne.covers(Vector2(fist)) == extended, label + " masks projectiles at the fist on contact")
		_airborne = null
	_punch_lead = 0.0
	var expected := (12 if freeze else 11) if step == 2 else 8
	_expect(shapes.size() == expected, "%s air %s shows %d poses (got %d)" % [facing, name, expected, shapes.size()])
	_expect(game.hero.facing == -int(direction.x), facing + " movement reverses during the air " + name)


func _check_air_punch_landing(ground: Array[Image], step: int) -> void:
	var game := Combat.new()
	var guard := await _silhouette(game.hero)
	_start_air_punch(game, Vector2.RIGHT, step, 36)
	var name: String = ["jab", "cross", "hook"][step]
	for tick in 3:
		_expect(game.hero.height > 0.0 and game.hero.pose == "punch", name + " winds up before landing")
		game.step(DT, Vector2.ZERO, false, false, false)
	# Match the three frozen ticks of the ground hook reference at contact.
	if step == 2:
		_punch_lead = 3 * DT
	var landing := await _silhouette(game.hero)
	_punch_lead = 0.0
	_grounded(landing, "air " + name + " landing")
	_expect(game.hero.height == 0.0 and _overlap(landing, ground[6 if step == 2 else 3]) > 0.94,
		"landing at contact continues the grounded " + name)
	for tick in range(4, 12):
		game.step(DT, Vector2.ZERO, false, false, false)
	_expect(_overlap(await _silhouette(game.hero), guard) > 0.94, "landed " + name + " returns to guard on time")


func _top(mask: Image) -> int:
	return floori(mask.get_data().find(255) / float(FRAME.x))


func _check_release(game: Combat, guard: Image, label: String) -> void:
	var previous := _grounded(await _silhouette(game.hero), label + " before release", 0, true)
	var frame: Image
	for tick in 8:
		game.step(DT, Vector2.ZERO, false, false, false)
		frame = await _silhouette(game.hero)
		var support := _grounded(frame, "%s release tick %d" % [label, tick], 0, true)
		if not support.is_empty() and not previous.is_empty():
			var distance := _support_distance(support, previous)
			_expect(distance <= SOLE_DRIFT, "%s release leaves a sole near the last step (%d px)" % [label, distance])
		previous = support
	_grounded(frame, label + " settled guard")
	_expect(_overlap(frame, guard) > 0.94, label + " settles into the same guard after release")


func _check_charge_aura() -> void:
	var game := Combat.new()
	for label in ["ground", "air"]:
		if label == "air":
			for tick in _jump_ticks:
				game.step(DT, Vector2.ZERO, false, false, tick == 0)
		_charge = 0.99
		_expect((await _gold_pixels(game.hero)).size() < 12, label + " has no gold aura before full charge")
		_charge = 1.0
		var full := await _gold_pixels(game.hero)
		_expect_body_aura(full, game.hero, label + " full charge")
		_elapsed = 0.15
		var later := await _gold_pixels(game.hero)
		_expect(later.size() >= 40 and later != full, label + " animates the held charge aura")
		_charge = 0.0
		_expect((await _gold_pixels(game.hero)).size() < 12, label + " clears the gold aura on release")
		_elapsed = 0.0


func _expect_body_aura(gold: PackedInt32Array, fighter: Combat.Fighter, label: String) -> void:
	var feet := ANCHOR.y - roundi(fighter.height)
	var upper := 0
	var lower := 0
	for pixel in gold:
		if pixel < (feet - 95) * FRAME.x:
			upper += 1
		elif pixel >= (feet - 65) * FRAME.x:
			lower += 1
	_expect(upper >= 20 and lower >= 20, "%s lights the upper and lower body (%d, %d px)" % [label, upper, lower])


func _gold_pixels(fighter: Combat.Fighter, side := 0) -> PackedInt32Array:
	var rendered := await _render(fighter)
	var feet := ANCHOR.y - roundi(fighter.height)
	var gold := PackedInt32Array()
	for y in range(feet - 155, feet - 30):
		for x in range(ANCHOR.x - 95, ANCHOR.x + 95):
			if absi(x - ANCHOR.x) < 30 or (x - ANCHOR.x) * side < 0:
				continue
			var color := rendered.get_pixel(x, y)
			if color.a8 >= 40 and color.a8 < 180 and color.r8 > color.g8 and color.g8 > color.b8 + 20:
				gold.append(y * FRAME.x + x)
	return gold


func _draw_hero() -> void:
	if _evade_age >= 0.0:
		var side := int(_fighter.dodge_direction.x)
		HeroView.draw_dodge_echo(_canvas, Vector2(ANCHOR) - Vector2(99 * side, 0), side, _evade_age)
	HeroView.draw_hero(_canvas, Vector2(ANCHOR), _fighter, _elapsed, _airborne, _charge, _trail,
		_punch_lead, _dash_facing, _dashing, _dash_path, _jump_ticks)


func _render(fighter: Combat.Fighter) -> Image:
	_fighter = fighter
	_canvas.queue_redraw()
	await RenderingServer.frame_post_draw
	var rendered := _viewport.get_texture().get_image()
	rendered.convert(Image.FORMAT_RGBA8)
	return rendered


func _silhouette(fighter: Combat.Fighter) -> Image:
	var rendered := await _render(fighter)
	var pixels := rendered.get_data()
	var mask := PackedByteArray()
	mask.resize(FRAME.x * FRAME.y)
	# Keep the body and exclude the translucent ground shadow and impact trails.
	for pixel in mask.size():
		if pixels[pixel * 4 + 3] >= 180:
			mask[pixel] = 255
	return Image.create_from_data(FRAME.x, FRAME.y, false, Image.FORMAT_L8, mask)


func _grounded(mask: Image, label: String, world_x := 0, allow_flight := false) -> PackedInt32Array:
	var pixels := mask.get_data()
	var top := floori(pixels.find(255) / float(FRAME.x))
	var bottom := floori(pixels.rfind(255) / float(FRAME.x))
	var lift := ANCHOR.y - bottom
	if allow_flight and bottom - top >= 70 and lift > GROUND_TOLERANCE and lift <= STRIDE_FLIGHT:
		return PackedInt32Array()
	_expect(bottom - top >= 70 and absi(lift) <= GROUND_TOLERANCE,
		"%s reaches the ground at the draw anchor (bottom %d)" % [label, bottom])
	var columns := PackedByteArray()
	columns.resize(FRAME.x)
	for pixel in range(maxi(0, bottom - SOLE_BAND + 1) * FRAME.x, (bottom + 1) * FRAME.x):
		if pixels[pixel] != 0:
			columns[pixel % FRAME.x] = 1
	var support := PackedInt32Array()
	for x in columns.size():
		if columns[x] != 0:
			support.append(x + world_x)
	return support


func _support_center(support: PackedInt32Array) -> float:
	return (support[0] + support[-1]) * 0.5


func _support_distance(first: PackedInt32Array, second: PackedInt32Array) -> int:
	# A step can change which shoe supports the body or bring both to the ground.
	var nearest := FRAME.x
	for a in first:
		for b in second:
			nearest = mini(nearest, absi(a - b))
	return nearest


func _connected(mask: Image, label: String) -> void:
	var pixels := mask.get_data()
	var islands := 0
	for start in pixels.size():
		if pixels[start] == 0:
			continue
		var pending: Array[int] = [start]
		pixels[start] = 0
		var area := 0
		while not pending.is_empty():
			var pixel: int = pending.pop_back()
			area += 1
			for offset in [-FRAME.x - 1, -FRAME.x, -FRAME.x + 1, -1, 1, FRAME.x - 1, FRAME.x, FRAME.x + 1]:
				var neighbor: int = pixel + offset
				if neighbor >= 0 and neighbor < pixels.size() and pixels[neighbor] != 0:
					pending.append(neighbor)
					pixels[neighbor] = 0
		# Tiny disconnected raster flecks do not read as detached anatomy.
		if area >= 12:
			islands += 1
	_expect(islands == 1, "%s draws one connected body (%d visible pieces)" % [label, islands])


func _overlap(first: Image, second: Image) -> float:
	var first_pixels := first.get_data()
	var second_pixels := second.get_data()
	var shared := 0
	var either := 0
	for pixel in first_pixels.size():
		var first_ink := first_pixels[pixel] != 0
		var second_ink := second_pixels[pixel] != 0
		if first_ink or second_ink:
			either += 1
			if first_ink and second_ink:
				shared += 1
	return float(shared) / maxi(either, 1)


func _expect(result: bool, description: String) -> void:
	if not result:
		_failures += 1
		printerr("FAIL: " + description)
