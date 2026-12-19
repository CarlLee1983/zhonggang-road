extends SceneTree

const Fall = preload("res://boss_fall.gd")
const PortView = preload("res://port_view.gd")
const BossView = preload("res://boss_view.gd")
const Market = preload("res://market_boss.gd")
const Museum = preload("res://museum_boss.gd")
const Executive = preload("res://executive_boss.gd")
const Chapter = preload("res://chapter_boss.gd")
const MarketFx = preload("res://market_boss_fx.gd")
const MuseumFx = preload("res://museum_boss_fx.gd")
const ExecutiveFx = preload("res://executive_boss_fx.gd")
const ChapterFx = preload("res://chapter_boss_fx.gd")
const Combat = preload("res://combat.gd")
const District = preload("res://district_view.gd")
const MARKET_ARENA = preload("res://assets/market.png")
const OLD_CITY_DISTRICTS = preload("res://assets/district0.png")
const VIEW := Vector2i(1280, 720)
const MOVES := {
	3: ["palms", "roundhouse", "sidekick", "tornado"],
	6: ["tail", "stomp", "pounce", "meteors"],
	9: ["shoe", "briefcase", "cards", "banknotes"],
}
const Props = preload("res://boss_props.gd")
const Gear = Props.Gear
const PROPS := {
	27: Gear.BOOM,
}
const PREVIEW := {
	3: "roundhouse", 6: "tail", 9: "briefcase", 12: Chapter.MOVES[3][0], 15: "heavy_slam",
	18: "horn_charge", 21: "wind_blade", 24: "oar_sweep", 27: "arm_sweep",
}

var _palettes := {}
var _viewport := SubViewport.new()
var _floor := Node2D.new()
var _chief := Node2D.new()
var _canvas := Node2D.new()
var _boss: Combat.Fighter
var _hero: Combat.Fighter
var _battle
var _fx: GDScript
var _stage: int
var _with_arena := false
var _with_effects := true
var _failures := 0
var _poses := 0
var _elapsed := 0.85


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Run without --headless to capture the boss effects.")
		quit(1)
		return
	_viewport.size = VIEW
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_viewport.add_child(_floor)
	_viewport.add_child(_chief)
	_viewport.add_child(_canvas)
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://assets/ink.gdshader")
	_chief.material = ink
	_floor.draw.connect(_draw_floor)
	_chief.draw.connect(_draw_chief)
	_canvas.draw.connect(_draw_effects)
	var preview_dir := OS.get_environment("BOSS_VISUAL_PREVIEW")
	if not preview_dir.is_empty() and DirAccess.make_dir_recursive_absolute(preview_dir) != OK:
		printerr("Cannot create preview directory ", preview_dir)
		quit(1)
		return
	_load_palettes()
	await _check_boom()
	for stage: int in PREVIEW:
		_stage = stage
		var moves: Array = MOVES.get(stage, Chapter.MOVES.get(Chapter.STAGES.get(stage, 0), []))
		for move: String in moves:
			_prepare(move, 1)
			if move == "meteors":
				await _check_meteors()
			else:
				await _check_floor(move)
			var last := 0
			for pose in [["warn", 0.75], ["active", 0.34], ["recover", 0.38]]:
				_pose(pose[0], pose[1])
				var frame := await _capture()
				if stage == 3 and move == "tornado":
					await _check_market_tornado(frame, pose[0])
				var fingerprint := hash(frame.get_data())
				_expect(fingerprint != last, "%s changes in %s" % [move, pose[0]])
				last = fingerprint
				_poses += 1
		if stage == 9:
			await _check_family()
		elif stage == 12:
			await _check_swan()
		elif stage == 15:
			await _check_beast()
		elif stage == 18:
			await _check_cow()
		elif stage == 21:
			await _check_wind()
		elif stage == 24:
			await _check_aunt()
		else:
			_expect(BossView.has_sheet(stage), "stage %d has a dedicated boss sheet" % stage)
			await _check_boss_sheet_motion(stage)
		if PROPS.has(stage):
			await _check_grip(stage)
		if stage == 27:
			await _check_release()
			await _check_port(preview_dir)
		if not preview_dir.is_empty():
			await _save_preview(preview_dir, stage, moves)
	print("Boss visuals: %d poses across 9 bosses, %d failures" % [_poses, _failures])
	quit(int(_failures > 0))


func _check_floor(move: String) -> void:
	# Allow a uniform screen tint, never a painted target, path or refuge.
	_chief.visible = false
	_canvas.visible = false
	for phase in ["warn", "active"]:
		_pose(phase, 0.34)
		var frame := await _capture()
		if phase == "active" and move in ["pounce", "stomp"]:
			var bounds := frame.get_used_rect()
			_expect(bounds.has_area() and bounds.end.x < _battle.zone.end.x,
				move + " keeps the moving strike visible and the path ahead clear")
			continue
		_expect(_uniform_tint(frame),
			move + " leaves pavement clear during " + phase)
	_canvas.visible = true
	if _stage == 21 and move == "tornado":
		var eye := Rect2i(Vector2i(_hero.pos) - Vector2i(48, 105), Vector2i(96, 100))
		_battle.time = 0.20
		var funnel := (await _capture()).get_used_rect()
		_expect(funnel.size.y >= 210 and abs(funnel.end.y - _hero.pos.y) <= 5,
			"the full wind column touches the targeted lane")
		# Compare the same pull column just inside and outside the damage window.
		for pair in [[0.42, 0.43], [1.16, 1.14]]:
			_battle.time = pair[0]
			var pull := _mean_opacity(await _capture(), eye)
			_battle.time = pair[1]
			var core := _mean_opacity(await _capture(), eye)
			_expect(core > pull + 0.04, "tornado eye visibly intensifies only while damaging at %.2f" % pair[1])
	if move == "cards":
		for time in [0.38, 0.54]:
			_battle.time = time
			var flight := await _capture()
			for index in 3:
				var front: Rect2 = _battle.card_front(index)
				var target := Vector2i(front.get_center()) - Vector2i(0, 76)
				var card := flight.get_region(Rect2i(target - Vector2i(17, 10), Vector2i(34, 20)))
				_expect(front.has_area() and card.get_used_rect().size.x >= 20,
					"card %d remains visible over its moving hit area" % (index + 1))
	_chief.visible = true


func _check_market_tornado(frame: Image, phase: String) -> void:
	# Include the chief and effects. A floor-only capture misses rings drawn over the boots.
	var feet := Vector2i(_boss.pos)
	var pavement := Rect2i(feet + Vector2i(-140, 8), Vector2i(280, 36))
	var tint := frame.get_pixel(0, 0).a
	_expect(_mean_opacity(frame, pavement) < tint + 0.01,
		"market tornado leaves pavement clear during " + phase)

	# Isolate the wind from the fighter and screen tint. A charge spark alone is too narrow.
	_floor.visible = false
	_chief.visible = false
	var effects := await _capture()
	_floor.visible = true
	_chief.visible = true
	var torso := Rect2i(feet - Vector2i(180, 145), Vector2i(360, 115))
	var width := effects.get_region(torso).get_used_rect().size.x
	if phase == "recover":
		_expect(width < 100, "market tornado wind clears on recovery")
	else:
		_expect(width > (110 if phase == "warn" else 200),
			"market tornado wind wraps the fighter during " + phase)


func _uniform_tint(frame: Image) -> bool:
	var tint := frame.get_pixel(0, 0)
	for y in range(480, 700, 4):
		for x in range(0, VIEW.x, 4):
			if frame.get_pixel(x, y) != tint:
				return false
	return true


func _check_meteors() -> void:
	_chief.visible = false
	_canvas.visible = false
	_pose("warn", 0.21)
	var warning := await _capture()
	var between := (Museum.IMPACTS[0] + Museum.IMPACT_WINDOW + Museum.IMPACTS[1]) * 0.5
	_pose("active", between / _battle.duration())
	var quiet := await _capture()
	var impacts: Array[Image] = []
	for start: float in Museum.IMPACTS:
		_pose("active", (start + Museum.IMPACT_WINDOW * 0.25) / _battle.duration())
		impacts.append(await _capture())
	var outside := warning.get_pixel(640, 680).a
	var centers_clear := true
	var corners_clear := true
	var active_visible := [true, true]
	var visible_marks := 0
	var view_bounds := Rect2(Vector2.ZERO, Vector2(VIEW))
	for mark: Rect2 in _battle.meteor_marks():
		if not view_bounds.encloses(mark):
			continue
		visible_marks += 1
		var center := Rect2i(Vector2i(mark.get_center()) - Vector2i(8, 5), Vector2i(16, 10))
		centers_clear = centers_clear and _mean_opacity(warning, center) < outside + 0.01
		var inner := mark.grow(-3.0)
		for corner in [inner.position, inner.end, Vector2(inner.end.x, inner.position.y),
				Vector2(inner.position.x, inner.end.y)]:
			corners_clear = corners_clear and absf(warning.get_pixelv(Vector2i(corner)).a - outside) < 0.01
		var resting := _mean_opacity(quiet, center)
		for index in impacts.size():
			active_visible[index] = active_visible[index] and _mean_opacity(impacts[index], center) > resting + 0.12
	_expect(visible_marks > 0 and centers_clear, "meteor warning leaves impact sites clear")
	_expect(corners_clear, "meteor warnings leave the corners outside the ellipses clear")
	for index in impacts.size():
		_expect(active_visible[index], "meteor impact %d brightens its craters during the live window" % (index + 1))
	_chief.visible = true
	_canvas.visible = true


func _mean_opacity(image: Image, area: Rect2i) -> float:
	var total := 0.0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			total += image.get_pixel(x, y).a
	return total / float(area.get_area())


func _check_aunt() -> void:
	for facing: int in [1, -1]:
		_with_effects = false
		_prepare("oar_sweep", facing)
		_pose("approach", 0.0)
		_boss.pose = "walk"
		_elapsed = 0.0
		var idle := await _capture()
		var body := idle.get_used_rect()
		_expect(body.size.y >= 210 and abs(body.end.y - 600) <= 4, "the vendor stands on the dock")
		_elapsed = 0.3
		var stride := await _capture()
		_expect(hash(idle.get_data()) != hash(stride.get_data()), "the vendor steps forward")
		_pose("warn", 0.75)
		var raised := (await _capture()).get_used_rect()
		_pose("active", 0.34)
		var sweep := (await _capture()).get_used_rect()
		var reach := sweep.end.x - raised.end.x if facing > 0 else raised.position.x - sweep.position.x
		_expect(reach > 60 and sweep.size.y < raised.size.y, "tuna swings down and forward")
		_prepare("anchor", facing)
		_with_effects = true
		_chief.visible = false
		for fraction in [0.24, 0.68]:
			_pose("active", fraction)
			var basket := (await _capture()).get_used_rect()
			_expect(basket.size.x >= 65 and basket.size.y >= 60, "basket visible on both passes")
		_pose("recover", 0.45)
		var stars := (await _capture()).get_used_rect()
		_expect(stars.has_area() and stars.end.y < 430, "vendor recovery stars appear above her head")
		_chief.visible = true
	_elapsed = 0.85


func _check_wind() -> void:
	_with_effects = false
	for facing: int in [1, -1]:
		_prepare("wind_blade", facing)
		_pose("approach", 0.0)
		_boss.pose = "walk"
		_elapsed = -0.05
		var guard := await _capture()
		var standing := guard.get_used_rect()
		_expect(standing.size.y >= 225 and abs(standing.end.y - 600) <= 4,
			"the wind god enters at full height with grounded feet")
		_elapsed = 0.30
		var stride := await _capture()
		_expect(hash(guard.get_data()) != hash(stride.get_data()), "the wind god lifts a leg on approach")
		_pose("warn", 0.75)
		var raised := (await _capture()).get_used_rect()
		_pose("active", 0.40)
		var sweep := (await _capture()).get_used_rect()
		var reach := sweep.end.x - raised.end.x if facing > 0 else raised.position.x - sweep.position.x
		_expect(reach >= 48, "the fan sweeps forward from its raised position")
		_prepare("gust", facing)
		_pose("active", 0.50)
		var rush := (await _capture()).get_used_rect()
		_prepare("tornado", facing)
		_pose("active", 0.50)
		var summon := (await _capture()).get_used_rect()
		_expect(summon.size.y > rush.size.y + 15, "the raised fan clearly differs from the dash")
	_elapsed = 0.85
	_with_effects = true


func _check_cow() -> void:
	_with_effects = false
	for facing: int in [1, -1]:
		_prepare("horn_charge", facing)
		_pose("approach", 0.0)
		_boss.pose = "walk"
		_elapsed = -0.05
		var guard := await _capture()
		var standing := guard.get_used_rect()
		_expect(standing.size.y >= 210 and abs(standing.end.y - 600) <= 4, "the bull stands grounded in the intro")
		var poses := {hash(guard.get_data()): true}
		for t in [0.10, 0.30]:
			_elapsed = t
			poses[hash((await _capture()).get_data())] = true
		_expect(poses.size() == 3, "the bull takes two distinct steps out of its guard")
		_pose("warn", 0.8)
		var crouch := (await _capture()).get_used_rect()
		_expect(crouch.size.y < standing.size.y - 50, "the bull visibly lowers its horns before charging")
		_pose("active", 0.45)
		var rush := (await _capture()).get_used_rect()
		var front: Rect2 = _battle.active_zones()[0]
		var contact := front.end.x if facing > 0 else front.position.x
		var tip := rush.end.x if facing > 0 else rush.position.x
		_expect(absf(tip - contact) < 8, "the charging bull meets its damage front")
		_prepare("jab", facing)
		_pose("active", 0.45)
		var punch := (await _capture()).get_used_rect()
		_expect(punch.size.x > standing.size.x + 48, "the extended punch clearly reaches past the guard")
	_elapsed = 0.85
	_with_effects = true


func _check_release() -> void:
	_with_effects = false
	var move: String = "hook"
	var prop: int = Gear.HOOK
	for facing in [1, -1]:
		_prepare(move, facing)
		_pose("warn", 0.75)
		await _prop_center(prop, move + " held during wind-up")
		_pose("active", 0.24)
		_with_effects = true
		_floor.visible = false
		_chief.visible = false
		# Small airborne sprites blend onto transparency without the chief's opaque shader.
		await _prop_center(prop, move + " after release", 32)
		_floor.visible = true
		_chief.visible = true
		_with_effects = false
	_with_effects = true


func _load_palettes() -> void:
	# Match the rendered prop to opaque colors from its own artwork.
	var gear := Props.ATLAS.get_image()
	for index in PROPS.values() + [Gear.HOOK]:
		var tile := gear.get_region(Rect2i(Props.FRAMES[index]))
		var palette := {}
		for y in tile.get_height():
			for x in tile.get_width():
				var pixel := tile.get_pixel(x, y)
				if pixel.a > 0.95 and pixel.v > 0.35:
					# The chief shader forces opacity, while the effects layer blends onto transparent black.
					palette[Color(pixel, 1.0).to_rgba32()] = true
					palette[Color(pixel * pixel.a, pixel.a).to_rgba32()] = true
					palette[pixel.to_rgba32()] = true
		_palettes[index] = palette


func _check_port(directory: String) -> void:
	for facing in [-1, 1]:
		for tier in [2, 3]:
			var sheet := PortView.TITAN if tier == 2 else PortView.GOLD
			for move in ["arm_sweep", "container_drop"]:
				_prepare(move, facing)
				_battle.tier = tier
				var punch: bool = move == "arm_sweep"
				var poses := [["warn", 0.75, 3 if punch else 6], ["active", 0.3, 4 if punch else 7],
					["recover", 0.3, 5 if punch else 1]]
				if punch:
					poses.append_array([["enrage", 0.05, 0 if tier == 2 else 8], ["enrage", 0.4, 1],
						["enrage", 0.9, 2]])
				for pose in poses:
					_pose(pose[0], pose[1])
					var label := "27-%d-%s-%s-%d" % [tier, move, pose[0], pose[2]]
					if facing == -1 and not directory.is_empty():
						_with_arena = true
						var preview := await _capture()
						_expect(preview.save_png(directory.path_join(label + ".png")) == OK, label + " saved")
						_with_arena = false
					if pose[0] == "enrage":
						_chief.visible = false
						var flash := (await _capture()).get_used_rect()
						_expect(flash.has_area() and flash.end.y < _boss.pos.y - 32, "transformation sparks clear the ground")
						_chief.visible = true
					_with_effects = false
					var actual := await _capture()
					var source := PortView.TITAN if pose[2] == 8 else sheet
					var reference := func(): PortView.draw(_chief, source, pose[2], _boss.pos, facing)
					_chief.draw.disconnect(_draw_chief)
					_chief.draw.connect(reference)
					var expected := await _capture()
					_chief.draw.disconnect(reference)
					_chief.draw.connect(_draw_chief)
					_expect(hash(actual.get_data()) == hash(expected.get_data()), label + " uses approved pose alone")
					_with_effects = true

		_with_effects = false
		var fall := func(): Fall.draw(_chief, 27, _boss.pos, facing, -facing, 1.10)
		var kneel := func(): PortView.draw(_chief, PortView.GOLD, 8, _boss.pos - Vector2(112 * facing, 0), facing)
		_chief.draw.disconnect(_draw_chief)
		_chief.draw.connect(fall)
		var landed := await _capture()
		_chief.draw.disconnect(fall)
		_chief.draw.connect(kneel)
		var defeat := await _capture()
		_chief.draw.disconnect(kneel)
		_chief.draw.connect(_draw_chief)
		_expect(hash(landed.get_data()) == hash(defeat.get_data()), "only kneeling gold armour remains after landing")
		_with_effects = true


func _check_boom() -> void:
	# A disconnected piston looks like a second floating object at full reach.
	var draw_boom := func(): Props.boom(_chief, Vector2(500, 400), 0.0, 1, 154.0, 22.0)
	_chief.draw.disconnect(_draw_chief)
	_chief.draw.connect(draw_boom)
	_with_effects = false
	var extended := await _capture()
	for x in range(500, 655):
		_expect(extended.get_pixel(x, 400).a > 0.5, "continuous boom at x=%d" % x)
	_chief.draw.disconnect(draw_boom)
	_chief.draw.connect(_draw_chief)
	_with_effects = true


func _prepare(move: String, facing: int) -> void:
	_boss = Combat.Fighter.new(Vector2(640, 600), 120, 3, facing, "Approach")
	var distance := 340 if move in ["low_rush", "traffic_charge", "horn_charge"] else 154
	_hero = Combat.Fighter.new(_boss.pos + Vector2(distance * facing, 0), 100, 0, -facing, "Approach")
	match _stage:
		3:
			_battle = Market.new()
			_fx = MarketFx
			_battle._begin(move, _boss)
		6:
			_battle = Museum.new()
			_fx = MuseumFx
			_battle._begin(move, _boss, _hero)
		9:
			_battle = Executive.new()
			_battle.father = move != "shoe"
			_fx = ExecutiveFx
			_battle._begin(move, _boss, _hero)
		_:
			_battle = Chapter.new(_stage)
			_fx = ChapterFx
			_battle._begin(move, _boss, _hero)


func _pose(phase: String, fraction: float) -> void:
	_battle.phase = phase
	_battle.time = _battle.duration() * fraction
	if _battle is Chapter and phase == "active":
		_boss.pose = Chapter.ATTACKS[_battle.move][3]
		if _battle.move in ["traffic_charge", "horn_charge"]:
			_battle._strike(_boss, _hero, 1.0 / 60.0)
		elif _battle.move == "low_rush":
			# Capture the first damaging frame after traveling to the marked lane.
			_battle.time = 0.33
			_battle._strike(_boss, _hero, 1.0 / 60.0)


func _capture() -> Image:
	_floor.queue_redraw()
	_chief.queue_redraw()
	_canvas.queue_redraw()
	await RenderingServer.frame_post_draw
	return _viewport.get_texture().get_image()


func _draw_floor() -> void:
	if _with_arena:
		match _stage:
			3:
				_floor.draw_texture_rect(MARKET_ARENA, Rect2(-6, -12, 1318, 742), false)
			6:
				var quadrant := OLD_CITY_DISTRICTS.get_size() / 2
				var source := Rect2(Vector2(0, 1) * quadrant, quadrant).grow(-3)
				_floor.draw_texture_rect_region(OLD_CITY_DISTRICTS, Rect2(-6, -32, 1364, 768), source)
			_:
				District.draw(_floor, _stage, 0.0, 0.85)
	if _with_effects:
		_fx.draw_floor(_floor, _battle, Vector2.ZERO)


func _draw_chief() -> void:
	_fx.draw_chief(_chief, _battle, _boss, Vector2.ZERO, _elapsed, false)


func _draw_effects() -> void:
	if _with_effects:
		if _stage == 3:
			MarketFx.draw_effects(_canvas, _battle, _boss, _hero, Vector2.ZERO, 0.85)
		else:
			_fx.draw_effects(_canvas, _battle, _boss, _hero, Vector2.ZERO)


func _check_grip(stage: int) -> void:
	_with_effects = false
	for pose in [["warn", 0.72], ["active", 0.32], ["recover", 0.43]]:
		var grips: Array[Vector2] = []
		for facing in [1, -1]:
			_prepare(PREVIEW[stage], facing)
			_pose(pose[0], pose[1])
			var label := "stage %d %s prop reads facing %d" % [stage, pose[0], facing]
			grips.append(await _prop_center(PROPS[stage], label))
			if stage == 27:
				await _prop_center(Gear.HOOK, label + " hanging hook")
		_expect(absf(grips[0].x + grips[1].x - 1279.0) <= 4.0 and absf(grips[0].y - grips[1].y) <= 4.0,
			"stage %d %s prop follows mirrored grip" % [stage, pose[0]])
	_with_effects = true


func _check_beast() -> void:
	_with_effects = false
	for facing: int in [1, -1]:
		_prepare("heavy_slam", facing)
		_pose("warn", 0.8)
		var raised := (await _capture()).get_used_rect()
		_pose("active", 0.3)
		var slam := (await _capture()).get_used_rect()
		_expect(raised.size.y >= 310 and slam.size.y < 220 and slam.size.x > 340
			and abs(slam.end.y - 600) <= 4, "the beast brings both fists down from overhead")
		_prepare("traffic_charge", facing)
		_pose("active", 0.5)
		var rush := (await _capture()).get_used_rect()
		var tip := rush.end.x if facing > 0 else rush.position.x
		var front: Rect2 = _battle.active_zones()[0]
		var contact := front.end.x if facing > 0 else front.position.x
		_expect(absf(tip - contact) < 6, "the beast's shoulder meets the moving charge front")
	_with_effects = true


func _check_swan() -> void:
	_with_effects = false
	for facing: int in [1, -1]:
		_prepare(PREVIEW[12], facing)
		_pose("approach", 0.0)
		var standing := (await _capture()).get_used_rect()
		_expect(standing.size.y >= 276 and abs(standing.end.y - 600) <= 4, "giant swan stands at full height")
		_pose("active", 0.30)
		var peck := (await _capture()).get_used_rect()
		_expect(peck.size.x >= 400 and peck.size.y < 192 and (peck.get_center().x - 640) * facing > 60,
			"swan extends its neck in the attack direction")
		_prepare("low_rush", facing)
		var landing: float = _battle.danger_zones()[0].get_center().x
		_pose("active", 0.34)
		var rush := (await _capture()).get_used_rect()
		var tip := rush.end.x if facing > 0 else rush.position.x
		_expect(absf(tip - landing) <= 4.0, "low rush beak %d meets landing %d" % [tip, landing])
		_prepare(Chapter.MOVES[3][1], facing)
		_pose("warn", 0.8)
		var spread := (await _capture()).get_used_rect()
		_expect(spread.size.x >= 340 and spread.size.y >= 276, "swan spreads wings to guard its brood")
		_pose("enrage", 0.45)
		var rage := (await _capture()).get_used_rect()
		_expect(rage.size.y > 308, "enraged swan raises its beak")
	_with_effects = true


func _check_family() -> void:
	_with_effects = false
	for facing: int in [1, -1]:
		_prepare("shoe", facing)
		_pose("warn", 0.85)
		var knee := (await _capture()).get_used_rect()
		_pose("active", 0.50)
		var kick := (await _capture()).get_used_rect()
		_expect(abs(knee.end.y - 576) <= 4 and abs(kick.end.y - 562) <= 4,
			"son lifts knee then kicks in the air")
		_expect(kick.size.x > knee.size.x and (kick.get_center().x - knee.get_center().x) * facing > 0,
			"flying kick extends in the warned direction")
		_pose("call", 0.17)
		var phone := await _capture()
		_pose("call", 0.75)
		var crying := await _capture()
		_expect(phone.get_data() != crying.get_data() and crying.get_used_rect().size.y <= 154,
			"son kneels and raises phone to his ear")
		_prepare("briefcase", facing)
		_pose("warn", 0.85)
		var overhead := (await _capture()).get_used_rect()
		_pose("active", 0.85)
		var slam := (await _capture()).get_used_rect()
		_pose("recover", 0.05)
		var grounded := (await _capture()).get_used_rect()
		_expect(overhead.size.y >= 190 and slam.size.y < 180 and grounded.size.y < 160,
			"father raises the blueprint then drives it into the ground")
		_expect(slam.size.x > overhead.size.x and abs(grounded.end.y - 600) <= 4,
			"blueprint extends during impact and settles at the feet")
		_hero.pos.x = _boss.pos.x + facing * 540.0
		_pose("recover", 0.995)
		var standing := await _capture()
		_battle.step(_boss, _hero, 1.0 / 60.0)
		_expect(_battle.phase == "approach" and _boss.pose == "walk", "father walks out of recovery")
		_elapsed = 0.25
		var stride := await _capture()
		_expect(stride.get_used_rect().size.y >= 190 and stride.get_data() != standing.get_data(),
			"father resumes walking at full height")
	_elapsed = 0.85
	_with_effects = true


func _prop_center(index: int, label: String, min_shades := 80) -> Vector2:
	var frame := await _capture()
	var center := Vector2.ZERO
	var count := 0
	var palette: Dictionary = _palettes[index]
	var shades := {}
	for y in range(208, 620):
		for x in range(388, 892):
			var pixel := frame.get_pixel(x, y)
			if pixel.to_rgba32() in palette:
				center += Vector2(x, y)
				shades[pixel.to_rgba32()] = true
				count += 1
	_expect(shades.size() >= min_shades, "%s (%d artwork shades)" % [label, shades.size()])
	return center / maxi(1, count)


func _check_boss_sheet_motion(stage: int) -> void:
	_floor.visible = false
	_canvas.visible = false
	_with_effects = false
	_prepare(PREVIEW[stage], 1)
	_boss.pose = "walk"
	_pose("approach", 0.0)
	var fps := float(BossView.WALK_FPS[stage])
	var walk_hashes := {}
	var sample_walk_hash := 0
	for i in BossView.WALK_COUNT:
		_elapsed = (float(i) + 0.5) / fps
		var frame := await _capture()
		var h := hash(frame.get_data())
		walk_hashes[h] = true
		if i == 2:
			sample_walk_hash = h
	_expect(walk_hashes.size() >= 6, "stage %d multi-frame walk produces %d distinct frames" % [stage, walk_hashes.size()])

	_elapsed = -0.05
	var intro_frame := await _capture()
	var intro_rect := intro_frame.get_used_rect()
	_elapsed = 0.0
	var first_frame := await _capture()
	_expect(first_frame.get_data() == intro_frame.get_data(), "stage %d guard holds through intro" % stage)
	_expect(intro_rect.size.y >= 150, "stage %d intro guard pose is visible" % stage)
	_expect(hash(intro_frame.get_data()) != sample_walk_hash, "stage %d intro guard holds IDLE_A instead of walk stride" % stage)

	_prepare(PREVIEW[stage], -1)
	_boss.pose = "walk"
	_pose("approach", 0.0)
	_elapsed = -0.05
	var left_frame := await _capture()
	var left_rect := left_frame.get_used_rect()
	_expect(absf(float(intro_rect.end.y) - 600.0) <= 4.0 and absf(float(left_rect.end.y) - 600.0) <= 4.0,
		"stage %d feet stay grounded at y=600 in both directions" % stage)
	var right_cx := float(intro_rect.position.x + intro_rect.end.x) * 0.5
	var left_cx := float(left_rect.position.x + left_rect.end.x) * 0.5
	_expect(absf(right_cx + left_cx - 1280.0) <= 8.0,
		"stage %d sprite mirrors symmetrically around x=640" % stage)

	_elapsed = 0.85
	_floor.visible = true
	_canvas.visible = true
	_with_effects = true


func _save_preview(directory: String, stage: int, moves: Array) -> void:
	_with_arena = true
	_prepare(PREVIEW[stage], 1)
	for pose in [["warn", 0.75], ["active", 0.34]]:
		_pose(pose[0], pose[1])
		var frame := await _capture()
		_expect(frame.save_png(directory.path_join("%02d-%s.png" % [stage, pose[0]])) == OK,
			"stage %d preview saved" % stage)
	for move: String in moves:
		_prepare(move, 1)
		_pose("warn", 0.80)
		var warn_frame := await _capture()
		_expect(warn_frame.save_png(directory.path_join("%02d-%s-warn.png" % [stage, move])) == OK,
			"stage %d %s warn saved" % [stage, move])
		var active_frac: float = {
			"stomp": 0.08, "meteors": 0.08, "palms": 0.62, "briefcase": 0.11, "banknotes": 0.06,
		}.get(move, 0.34)
		_pose("active", active_frac)
		if move == "sidekick":
			_boss.pos.x += 90.0
		var active_frame := await _capture()
		_expect(active_frame.save_png(directory.path_join("%02d-%s-active.png" % [stage, move])) == OK,
			"stage %d %s active saved" % [stage, move])
	_prepare(PREVIEW[stage], 1)
	for state in [["enrage", 0.45], ["recover", 0.35]]:
		_pose(state[0], state[1])
		var state_frame := await _capture()
		_expect(state_frame.save_png(directory.path_join("%02d-%s.png" % [stage, state[0]])) == OK,
			"stage %d %s preview saved" % [stage, state[0]])
	_boss.pose = "walk"
	_pose("approach", 0.0)
	_elapsed = -0.05
	var idle_frame := await _capture()
	_expect(idle_frame.save_png(directory.path_join("%02d-idle.png" % stage)) == OK,
		"stage %d idle preview saved" % stage)
	var fps := 5.0 if stage in [9, 12, 15, 18, 21, 24] else float(BossView.WALK_FPS[stage])
	for i in ([0, 1] if stage in [9, 12, 15, 18, 21, 24] else [0, 2, 4, 6]):
		_elapsed = (float(i) + 0.5) / fps
		var walk_frame := await _capture()
		_expect(walk_frame.save_png(directory.path_join("%02d-walk-%d.png" % [stage, i])) == OK,
			"stage %d walk-%d preview saved" % [stage, i])
	_elapsed = 0.85
	_with_arena = false


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL  ", label)
