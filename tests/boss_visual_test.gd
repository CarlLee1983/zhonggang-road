extends SceneTree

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
const PROPS := {
	9: Color("804861"),
	15: Color("516376"),
	24: Color("b77742"),
	27: Color("f7bd60"),
}
const PREVIEW := {
	3: "roundhouse", 6: "tail", 9: "briefcase", 12: "skate_kick", 15: "wrench_slam",
	18: "straight", 21: "wind_blade", 24: "oar_sweep", 27: "arm_sweep",
}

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
	for stage: int in PREVIEW:
		_stage = stage
		var moves: Array = MOVES.get(stage, Chapter.MOVES.get(Chapter.STAGES.get(stage, 0), []))
		for move: String in moves:
			_prepare(move, 1)
			var last := 0
			for pose in [["warn", 0.75], ["active", 0.34], ["recover", 0.38]]:
				_pose(pose[0], pose[1])
				var frame := await _capture()
				var fingerprint := hash(frame.get_data())
				_expect(fingerprint != last, "%s changes in %s" % [move, pose[0]])
				last = fingerprint
				_poses += 1
		if PROPS.has(stage):
			await _check_grip(stage)
		if stage == 9:
			await _check_case_recovery()
		if not preview_dir.is_empty():
			await _save_preview(preview_dir, stage)
	print("Boss visuals: %d poses across 9 bosses, %d failures" % [_poses, _failures])
	quit(int(_failures > 0))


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
			_fx = ExecutiveFx
			_battle._begin(move, _boss, _hero)
		_:
			_battle = Chapter.new(_stage)
			_fx = ChapterFx
			_battle._begin(move, _boss, _hero)


func _pose(phase: String, fraction: float) -> void:
	_battle.phase = phase
	_battle.time = _battle.duration() * fraction
	if _battle is Chapter:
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
		var grips: Array[Vector2] = []
		for facing in [1, -1]:
			_prepare(PREVIEW[stage], facing)
			_pose(pose[0], pose[1])
			var label := "stage %d %s prop reads facing %d" % [stage, pose[0], facing]
			grips.append(await _prop_center(PROPS[stage], label))
		_expect(absf(grips[0].x + grips[1].x - 1279.0) <= 4.0 and absf(grips[0].y - grips[1].y) <= 4.0,
			"stage %d %s prop follows mirrored grip" % [stage, pose[0]])
	_with_effects = true


func _check_case_recovery() -> void:
	_with_effects = false
	for facing: int in [1, -1]:
		_prepare("briefcase", facing)
		_hero.pos.x = _boss.pos.x + facing * 540.0
		_pose("recover", 0.995)
		var end_at := await _prop_center(PROPS[9], "case visible at end of recovery")
		_battle.step(_boss, _hero, 1.0 / 60.0)
		_expect(_battle.phase == "approach" and _boss.pose == "walk", "executive walks out of recovery")
		for elapsed: float in [0.85, 0.95]:
			_elapsed = elapsed
			var walking_at := await _prop_center(PROPS[9], "case visible in walking pose")
			_expect(end_at.distance_to(walking_at) < 18.0, "briefcase stays in the same hand as walking resumes")
	_elapsed = 0.85
	_with_effects = true


func _prop_center(color: Color, label: String) -> Vector2:
	var frame := await _capture()
	var center := Vector2.ZERO
	var count := 0
	for y in range(270, 620):
		for x in range(440, 840):
			var pixel := frame.get_pixel(x, y)
			if pixel.is_equal_approx(color):
				center += Vector2(x, y)
				count += 1
	_expect(count >= 10, label)
	return center / maxi(1, count)


func _save_preview(directory: String, stage: int) -> void:
	_with_arena = true
	_prepare(PREVIEW[stage], 1)
	for pose in [["warn", 0.75], ["active", 0.34]]:
		_pose(pose[0], pose[1])
		var frame := await _capture()
		_expect(frame.save_png(directory.path_join("%02d-%s.png" % [stage, pose[0]])) == OK,
			"stage %d preview saved" % stage)
	_with_arena = false


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL  ", label)
