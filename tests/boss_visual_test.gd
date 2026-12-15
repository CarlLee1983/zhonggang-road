extends SceneTree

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
	12: Gear.SKATE, 15: Gear.WRENCH,
	21: Gear.FEATHER, 24: Gear.OAR, 27: Gear.BOOM,
}
const PREVIEW := {
	3: "roundhouse", 6: "tail", 9: "briefcase", 12: "skate_kick", 15: "wrench_slam",
	18: "straight", 21: "wind_blade", 24: "oar_sweep", 27: "arm_sweep",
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
				var fingerprint := hash(frame.get_data())
				_expect(fingerprint != last, "%s changes in %s" % [move, pose[0]])
				last = fingerprint
				_poses += 1
		if stage == 9:
			await _check_family()
		else:
			_expect(BossView.has_sheet(stage), "stage %d has a dedicated boss sheet" % stage)
			await _check_boss_sheet_motion(stage)
		if PROPS.has(stage):
			await _check_grip(stage)
		if stage in [15, 24, 27]:
			await _check_release(stage)
		if stage == 18:
			await _check_straight()
		if not preview_dir.is_empty():
			await _save_preview(preview_dir, stage, moves)
	print("Boss visuals: %d poses across 9 bosses, %d failures" % [_poses, _failures])
	quit(int(_failures > 0))


func _check_floor(move: String) -> void:
	# Isolate the lane from charged poses, falling objects and the moving arena.
	_chief.visible = false
	_canvas.visible = false
	_pose("warn", 0.21)
	var first := await _capture()
	_pose("warn", 0.73)
	var later := await _capture()
	_expect(first.get_data() == later.get_data(), move + " warning stays fixed through wind-up")
	if move == "zigzag":
		_expect(first.get_pixel(640, 625).a == 0.0 and first.get_pixel(980, 640).a == 0.0,
			"skater diagonal leaves both safe corners clear")
		_expect(first.get_pixel(814, 631).a > 0.3, "skater diagonal marks the crossing")
	var zones: Array = [_battle.zone] if _battle is Market or _battle is Museum else _battle.danger_zones()
	for zone: Rect2 in zones:
		if not zone.has_area():
			continue
		var center := Vector2i(zone.get_center())
		_expect(first.get_pixelv(center).a > 0.10, move + " retains its attack area")
		if zones.size() == 1 and zone.size.x > 32 and zone.size.y > 20:
			var inside := Rect2i(zone.grow(-7)).intersection(Rect2i(Vector2i.ZERO, VIEW))
			var reference := first.get_pixelv(center)
			var filled := true
			var different := 0
			var samples := 0
			for y in range(inside.position.y, inside.end.y, 3):
				for x in range(inside.position.x, inside.end.x, 3):
					var pixel := first.get_pixel(x, y)
					filled = filled and pixel.a >= 0.08
					if absf(pixel.a - reference.a) >= 0.03 or absf(pixel.get_luminance() * pixel.a
							- reference.get_luminance() * reference.a) >= 0.03:
						different += 1
					samples += 1
			_expect(filled, move + " warning retains shaded coverage through the strike")
			_expect(different >= samples * 0.08, move + " warning has visibly layered color")
	if move == "palms":
		_expect(first.get_used_rect() == Rect2i(_battle.zone), "market palms stop at their hit bounds")
	if move == "banknotes" or (_battle is Chapter and _battle.is_ultimate()):
		var refuge: Rect2 = _battle.safe_lane
		var danger_y := int((zones[0] as Rect2).get_center().y)
		for x in [int(refuge.position.x + refuge.size.x * 0.25), int(refuge.get_center().x)]:
			var safe := first.get_pixel(x, int(refuge.get_center().y))
			var danger := first.get_pixel(x, danger_y)
			_expect(safe.g > safe.r + 0.03 and safe.g > danger.g + 0.03,
				move + " marks the refuge separately from the danger band")
	if move == "cards":
		await _check_cards(first)
	if move == "briefcase":
		await _check_briefcase(first)
	if move == "anchor":
		_check_anchor(first)
	_chief.visible = true
	_canvas.visible = true


func _check_cards(warning: Image) -> void:
	# Both times put all three fronts on screen with disjoint positions in each lane.
	var fronts: Array[Rect2] = []
	var later_fronts: Array[Rect2] = []
	_pose("active", 0.44)
	for index in 3:
		fronts.append(_battle.card_front(index))
	var first := await _capture()
	_pose("active", 0.54)
	for index in 3:
		later_fronts.append(_battle.card_front(index))
	var later := await _capture()
	var zones: Array[Rect2] = _battle.danger_zones()
	_pose("active", 0.0)
	var clipped: Rect2 = _battle.card_front(0)
	var clipped_frame := await _capture()
	var clipped_sample := Rect2i(clipped.grow(-3.0))
	var behind := Rect2i(0, int(zones[0].position.y), int(zones[0].position.x), int(zones[0].size.y))
	_expect(clipped.size.x < fronts[0].size.x
		and _mean_opacity(clipped_frame, clipped_sample) > _mean_opacity(first, clipped_sample) + 0.06
		and clipped_frame.get_region(behind).get_used_rect().size == Vector2i.ZERO,
		"the opening card highlights its clipped hit front without spilling behind the lane")
	for index in 3:
		var front := Rect2i(fronts[index].grow(-3.0))
		var moved := Rect2i(later_fronts[index].grow(-3.0))
		_expect(_mean_opacity(first, front) > _mean_opacity(later, front) + 0.06
			and _mean_opacity(later, moved) > _mean_opacity(first, moved) + 0.06,
			"card %d highlights its current hit front above the muted lane" % (index + 1))
		var lane := Rect2i(zones[index])
		# One pixel of tolerance accounts for the rasterization of fractional hit bounds.
		var changed_from := Rect2i(fronts[index].grow(1.0))
		var changed_to := Rect2i(later_fronts[index].grow(1.0))
		var fixed := true
		for y in range(lane.position.y, lane.end.y):
			for x in range(lane.position.x, lane.end.x):
				var point := Vector2i(x, y)
				if not changed_from.has_point(point) and not changed_to.has_point(point):
					fixed = fixed and first.get_pixelv(point) == later.get_pixelv(point)
		_expect(fixed, "card %d leaves the rest of its lane stationary" % (index + 1))
	for gap in [Vector2(zones[1].end.y, zones[0].position.y), Vector2(zones[0].end.y, zones[2].position.y)]:
		var top := ceili(gap.x)
		var rows := Rect2i(0, top, VIEW.x, floori(gap.y) - top)
		for frame: Image in [warning, clipped_frame, first, later]:
			_expect(frame.get_region(rows).get_used_rect().size == Vector2i.ZERO,
				"card lanes leave the safe rows between throws clear")


func _check_briefcase(warning: Image) -> void:
	var zones: Array[Rect2] = _battle.danger_zones()
	var duration: float = Executive.ATTACKS["briefcase"].active
	_pose("active", Executive.CASE_SWING * 0.50 / duration)
	var swing := await _capture()
	_pose("active", (Executive.CASE_SWING + Executive.CASE_SLAM) * 0.50 / duration)
	var between := await _capture()
	_pose("active", (Executive.CASE_SLAM + duration) * 0.50 / duration)
	var slam := await _capture()
	_pose("recover", 0.15)
	var recovered := await _capture()
	var swipe := Rect2i(zones[0])
	var landing := Rect2i(zones[1])
	var swing_only := Rect2i(swipe.position + Vector2i(2, 10),
		Vector2i(landing.position.x - swipe.position.x - 4, swipe.size.y - 20))
	var slam_only := Rect2i(landing.position + Vector2i(10, 3),
		Vector2i(landing.size.x - 44, swipe.position.y - landing.position.y - 5))
	_expect(_mean_opacity(warning, swing_only) > 0.08 and _mean_opacity(warning, slam_only) > 0.08,
		"briefcase wind-up shows both the swing and slam footprints")
	_expect(_mean_opacity(swing, swing_only) > _mean_opacity(between, swing_only) + 0.015
		and _mean_opacity(swing, swing_only) > _mean_opacity(slam, swing_only) + 0.025,
		"briefcase swing highlights its own footprint before the pause")
	_expect(_mean_opacity(slam, slam_only) > maxf(_mean_opacity(between, slam_only),
		_mean_opacity(swing, slam_only)) + 0.05,
		"briefcase slam highlights its own footprint after the pause")
	_expect(recovered.get_used_rect().size == Vector2i.ZERO, "briefcase floor clears after the slam")


func _check_anchor(warning: Image) -> void:
	var zones: Array[Rect2] = _battle.danger_zones()
	var outbound := zones[0]
	var returning := zones[1]
	var left := int(outbound.position.x + outbound.size.x * 0.10)
	var right := int(outbound.end.x - outbound.size.x * 0.10)
	for side: int in [1, -1]:
		var outside_y := floori(outbound.position.y) if side == 1 else floori(outbound.end.y)
		var inside_y := outside_y + side
		var return_y := outside_y - side
		var return_only := Rect2i(left, return_y, right - left, 1)
		_expect(Rect2i(returning).encloses(return_only) and _mean_opacity(warning, return_only) > 0.08,
			"anchor warning shows the return-only margin")
		var contrast := 0
		for x in range(left, right):
			var inside := warning.get_pixel(x, inside_y)
			var outside := warning.get_pixel(x, outside_y)
			if inside.a - outside.a > 0.10 or inside.get_luminance() * inside.a \
					- outside.get_luminance() * outside.a > 0.10:
				contrast += 1
		_expect(contrast > (right - left) * 0.45,
			"anchor warning distinguishes the narrower outbound edge facing row %d" % outside_y)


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
	var centers_shaded := true
	var corners_clear := true
	var active_visible := [true, true]
	var visible_marks := 0
	var view_bounds := Rect2(Vector2.ZERO, Vector2(VIEW))
	for mark: Rect2 in _battle.meteor_marks():
		if not view_bounds.encloses(mark):
			continue
		visible_marks += 1
		var center := Rect2i(Vector2i(mark.get_center()) - Vector2i(8, 5), Vector2i(16, 10))
		centers_shaded = centers_shaded and _mean_opacity(warning, center) > outside + 0.08
		var inner := mark.grow(-3.0)
		for corner in [inner.position, inner.end, Vector2(inner.end.x, inner.position.y),
				Vector2(inner.position.x, inner.end.y)]:
			corners_clear = corners_clear and absf(warning.get_pixelv(Vector2i(corner)).a - outside) < 0.01
		var resting := _mean_opacity(quiet, center)
		for index in impacts.size():
			active_visible[index] = active_visible[index] and _mean_opacity(impacts[index], center) > resting + 0.12
	_expect(visible_marks > 0 and centers_shaded, "meteor warning shades its craters")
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


func _check_straight() -> void:
	_floor.visible = false
	_chief.visible = false
	for facing in [1, -1]:
		_prepare("straight", facing)
		_hero.pos.y = 540
		_battle._begin("straight", _boss, _hero)
		_pose("active", 0.16)
		_battle._strike(_boss, _hero, 0.0)
		var frame := await _capture()
		var hand := Vector2i(_boss.pos) + Vector2i(114 * facing, -100)
		var glove := frame.get_region(Rect2i(hand - Vector2i(30, 26), Vector2i(60, 52)))
		_expect(glove.get_used_rect().size.x >= 25, "diagonal straight keeps its trail on the moving hand")
	_floor.visible = true
	_chief.visible = true


func _check_release(stage: int) -> void:
	_with_effects = false
	var move: String = {15: "tire", 24: "anchor", 27: "hook"}[stage]
	var prop: int = {15: Gear.TIRE, 24: Gear.ANCHOR, 27: Gear.HOOK}[stage]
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
	for index in PROPS.values() + [Gear.TIRE, Gear.ANCHOR, Gear.HOOK]:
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
	_hero = Combat.Fighter.new(_boss.pos + Vector2(154 * facing, 0), 100, 0, -facing, "Approach")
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
		if (stage == 12 and pose[0] != "recover") or (stage == 21 and pose[0] != "warn"):
			continue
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
	var fps := 5.0 if stage == 9 else float(BossView.WALK_FPS[stage])
	for i in ([0, 1] if stage == 9 else [0, 2, 4, 6]):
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
