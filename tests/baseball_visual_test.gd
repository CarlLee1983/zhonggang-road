extends SceneTree

const Combat = preload("res://combat.gd")
const BaseballView = preload("res://baseball_view.gd")
const HeroView = preload("res://hero_view.gd")
const LocalHumansView = preload("res://local_humans_view.gd")
const TeamFx = preload("res://team_fx.gd")
const STATION := preload("res://assets/station.png")
const VIEWPORT_SIZE := Vector2i(1280, 720)
const BALL_FRAMES := [
	Rect2i(79, 910, 283, 280), Rect2i(483, 910, 281, 282), Rect2i(888, 910, 285, 282),
]
const DT := 1.0 / 60.0

var _viewport := SubViewport.new()
var _canvas := Node2D.new()
var _game: Combat
var _teammates: Array = []
var _elapsed := 0.0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Baseball visual test needs a renderer. Run without --headless.")
		quit(1)
		return

	_validate_sheets()

	_viewport.size = VIEWPORT_SIZE
	_viewport.transparent_bg = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_viewport.add_child(_canvas)
	_canvas.draw.connect(_draw_scene)

	var save_dir := _parse_save_dir(OS.get_cmdline_user_args())
	if not save_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(save_dir)

	_game = Combat.new()
	_game.started = true
	_game.state = "fight"
	_game.energy = 16
	_game.hero.pos = Vector2(360, 585)
	_game.enemies = [
		Combat.Fighter.new(Vector2(690, 565), 350, 1, -1, "melee"),
		Combat.Fighter.new(Vector2(860, 620), 350, 2, -1, "heavy"),
	]
	_game.enemies[0].elite = true
	_game.enemies[1].elite = true
	_expect(_game.call_team() and _game.energy == 0, "two bars start the baseball sequence")

	var checkpoints := [
		[0.55, "team_01_run_in.png"],
		[1.12, "team_02_pitch.png", 0],
		[1.23, "team_02_pitch_mid.png", 1],
		[1.33, "team_02_pitch_late.png", 2],
		[1.65, "team_03_impact.png"],
		[2.05, "team_04_follow_through.png"],
	]
	var shots := {}
	for entry: Array in checkpoints:
		var target_t: float = entry[0]
		var filename: String = entry[1]
		while _game.team_time >= 0.0 and _game.team_time + 0.0001 < target_t:
			_game.step(DT, Vector2.ZERO, false, false, false)
			_elapsed += DT
		_expect(_game.team_time >= 0.0, "team active at t=%.2f" % target_t)
		BaseballView.update_actors(_teammates, _game, 0.0)
		_expect(_teammates.size() >= 9, "all 9 teammates active at t=%.2f" % target_t)
		if target_t >= BaseballView.PITCH_TIME and target_t < Combat.TEAM_IMPACT:
			_expect(_teammates.size() == 12, "3 baseballs in flight at PITCH_TIME")
		_canvas.queue_redraw()
		await RenderingServer.frame_post_draw
		var shot := _viewport.get_texture().get_image()
		if _teammates.size() == 12:
			# The left pitches overlap on the third frame. Sample the unobstructed right pitch.
			var pitch: BaseballView.Player = _teammates[11 if entry[2] == 2 else 9]
			var center := pitch.pos - Vector2(0, pitch.ball_height)
			var area := Rect2i(Vector2i(center.round()) - Vector2i(10, 10), Vector2i(20, 20))
			_check_prop(shot, BALL_FRAMES[entry[2]], area, filename)
		var fp := hash(shot.get_data())
		_expect(not shots.has(fp), "%s renders distinct frame" % filename)
		shots[fp] = true
		if not save_dir.is_empty():
			var out_path := save_dir.path_join(filename)
			var err := shot.save_png(out_path)
			_expect(err == OK, "saved %s" % out_path)

	_canvas.hide()
	var scene := preload("res://main.tscn").instantiate()
	preload("res://tests/test_game.gd").mount(_viewport, scene)
	scene.set_physics_process(false)
	scene.game = _game
	_game.station = null
	_game.stage = 3
	_game.team_targets[0].hp = 0
	for frame in 3:
		var age: float = [0.30, 0.18, 0.21][frame]
		_game.team_time = Combat.TEAM_IMPACT + age
		BaseballView.update_actors(scene._teammates, _game, 0.0)
		var center := _game.team_starts[0] - Vector2(0, 90) + Vector2(-930, -670) * (age / 0.65)
		var shot := await _capture(scene, save_dir, "slam_%d.png" % frame)
		var area := Rect2i(Vector2i(center.round()) - Vector2i(19, 19), Vector2i(38, 38))
		_check_prop(shot, BALL_FRAMES[frame], area, "slam %d" % frame)
	scene._teammates.clear()
	scene.game = Combat.new()
	scene.game.started = true
	scene.game.noodle_alley = Vector2(760, 530)
	var stalls := [Rect2i(62, 71, 326, 317), Rect2i(464, 71, 327, 317), Rect2i(868, 71, 326, 317)]
	for step in 4:
		scene.elapsed = step / 3.0 + 0.05
		var shot := await _capture(scene, save_dir, "noodle_%d.png" % step)
		_check_prop(shot, stalls[[0, 1, 2, 1][step]], Rect2i(688, 377, 144, 153), "noodle %d" % step)
	print("Baseball visuals: 9 2D sheets (1216x960, 4x4), 6 team shots, 3 grand slam frames, 4 noodle stall frames, %d failures" % _failures)
	quit(int(_failures > 0))


func _capture(scene: Node, save_dir: String, filename: String) -> Image:
	scene.paused = false
	scene.scenery.queue_redraw()
	scene.queue_redraw()
	await RenderingServer.frame_post_draw
	if scene.paused:  # A focus change during rendering can cover the scene with the pause menu.
		scene.paused = false
		scene.queue_redraw()
		await RenderingServer.frame_post_draw
	var image := _viewport.get_texture().get_image()
	if not save_dir.is_empty():
		_expect(image.save_png(save_dir.path_join(filename)) == OK, "saved " + filename)
	return image


func _check_prop(shot: Image, source: Rect2i, area: Rect2i, label: String) -> void:
	var expected := preload("res://assets/props/objects.png").get_image().get_region(source)
	expected.resize(area.size.x, area.size.y, Image.INTERPOLATE_NEAREST)
	var matches := 0
	var samples := 0
	for y in area.size.y:
		for x in area.size.x:
			var color := expected.get_pixel(x, y)
			if color.a8 < 250:
				continue
			var seen := shot.get_pixel(area.position.x + x, area.position.y + y)
			samples += 1
			if absf(color.r - seen.r) + absf(color.g - seen.g) + absf(color.b - seen.b) < 0.14:
				matches += 1
	_expect(matches > samples * 0.8, "%s matches approved art (%d/%d)" % [label, matches, samples])


func _validate_sheets() -> void:
	var expected_size := Vector2i(int(BaseballView.CELL.x) * BaseballView.COLUMNS, int(BaseballView.CELL.y) * 4)
	for i in BaseballView.ROSTER.size():
		var tex: Texture2D = BaseballView.player_texture(i)
		var img := tex.get_image()
		_expect(img.get_size() == expected_size, "roster %d size is %s" % [i, expected_size])
		var opaque_colors := {}
		var partial_alpha := 0
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a8 > 0 and c.a8 < 255:
					partial_alpha += 1
				elif c.a8 == 255:
					opaque_colors[(c.r8 << 16) | (c.g8 << 8) | c.b8] = true
		_expect(partial_alpha == 0, "roster %d has hard binary alpha" % i)
		_expect(opaque_colors.size() <= 128, "roster %d uses <= 128 colors (%d)" % [i, opaque_colors.size()])

		var key_hashes := {}
		for frame_idx in 16:
			var cx := (frame_idx % BaseballView.COLUMNS) * int(BaseballView.CELL.x)
			var cy := floori(float(frame_idx) / BaseballView.COLUMNS) * int(BaseballView.CELL.y)
			var cell := img.get_region(Rect2i(cx, cy, int(BaseballView.CELL.x), int(BaseballView.CELL.y)))
			var used := cell.get_used_rect()
			_expect(used.has_area(), "roster %d frame %d non-empty" % [i, frame_idx])
			_expect(used.end.y >= int(BaseballView.FEET.y) - 6 and used.end.y <= int(BaseballView.FEET.y) + 2,
				"roster %d frame %d grounded near y=%.0f (got %d)" % [i, frame_idx, BaseballView.FEET.y, used.end.y])
			if frame_idx in [0, 6, 10]:
				key_hashes[hash(cell.get_data())] = true
		_expect(key_hashes.size() == 3, "roster %d has distinct run, windup, and contact frames" % i)


func _draw_scene() -> void:
	_canvas.draw_texture_rect(STATION, Rect2(Vector2.ZERO, Vector2(VIEWPORT_SIZE)), false)
	if _game == null:
		return
	var actors: Array = []
	actors.append(_game.hero)
	actors.append_array(_game.enemies)
	actors.append_array(_teammates)
	actors.sort_custom(func(a, b):
		if a.pos.y != b.pos.y:
			return a.pos.y < b.pos.y
		return a is BaseballView.Player and not (b is BaseballView.Player)
	)
	for actor in actors:
		if actor is BaseballView.Player:
			BaseballView.draw_player(_canvas, actor, Vector2.ZERO)
		elif actor == _game.hero:
			HeroView.draw_hero(_canvas, actor.pos.round(), actor, _elapsed)
		else:
			var f: Combat.Fighter = actor
			_canvas.draw_set_transform(f.pos.round(), 0.0, Vector2(f.facing, 0.17))
			_canvas.draw_circle(Vector2.ZERO, 44.0, Color("15112699"))
			_canvas.draw_set_transform(f.pos.round(), 0.0, Vector2(f.facing, 1.0))
			LocalHumansView.draw(_canvas, f.kind, f._style, LocalHumansView.pose_frame(f, _elapsed), Color.WHITE)
			_canvas.draw_set_transform(Vector2.ZERO)


func _parse_save_dir(args: PackedStringArray) -> String:
	for i in args.size() - 1:
		if args[i] == "--save-dir":
			return args[i + 1]
	return ""


func _expect(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: " + msg)
