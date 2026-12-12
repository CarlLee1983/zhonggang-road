extends SceneTree

const Combat = preload("res://combat.gd")
const HeroView = preload("res://hero_view.gd")
const DT := 1.0 / 60.0
const ANCHOR := Vector2(84, 166)
const FEET := Rect2i(12, 144, 144, 28)
const SHOE_REDS := [Color("d83a42"), Color("b33037")]

var _viewport := SubViewport.new()
var _canvas := Node2D.new()
var _fighter: Combat.Fighter
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Hero visual test needs a renderer. Run without --headless.")
		quit(1)
		return
	_viewport.size = Vector2i(240, 180)
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_viewport.add_child(_canvas)
	_canvas.draw.connect(_draw_hero)

	var moving := Combat.new()
	var standing := Combat.new()
	for frame in 7:
		moving.step(DT, Vector2.RIGHT, false, false, false, 0.0)
	standing.step(DT, Vector2.ZERO, true, false, false, 0.0)
	moving.step(DT, Vector2.RIGHT, true, false, false, 0.0)
	standing.hero.walk_phase = moving.hero.walk_phase
	_expect(moving.hero.pose == "punch" and standing.hero.pose == "punch", "both heroes begin the punch")
	var moving_feet := await _feet(moving.hero)
	var standing_feet := await _feet(standing.hero)
	_expect(moving_feet != standing_feet, "a traveling punch uses a different stance from a standing punch")
	_expect(moving_feet == await _walk_feet(moving.hero), "the walking feet continue through punch contact")
	standing.hero.walk_phase += PI
	_expect(standing_feet == await _feet(standing.hero), "a standing punch keeps its feet planted")

	var initial_phase := moving.hero.walk_phase
	for frame in ceili(Combat.PUNCH_POSE_TIME / DT):
		if moving.hero._pose_time <= DT:
			break
		moving.step(DT, Vector2.RIGHT, false, false, false, 0.0)
	_expect(moving.hero.pose == "punch" and moving.hero.walk_phase != initial_phase, "the gait advances before recovery ends")
	var recovery_feet := await _feet(moving.hero)
	_expect(recovery_feet != moving_feet, "the feet progress to a later stride during the punch")
	_expect(recovery_feet == await _walk_feet(moving.hero), "recovery already shows the walking stance at the same phase")
	moving.step(DT, Vector2.RIGHT, false, false, false, 0.0)
	_expect(moving.hero.pose == "walk", "held movement returns to the walk pose after the punch")

	await _check_release(true)
	await _check_release(false)

	var moving_kick := Combat.new()
	var standing_kick := Combat.new()
	moving_kick.step(DT, Vector2.RIGHT, false, true, false, 0.0)
	standing_kick.step(DT, Vector2.ZERO, false, true, false, 0.0)
	_expect((await _image(moving_kick.hero)).get_data() == (await _image(standing_kick.hero)).get_data(),
			"moving kicks still use the full kick pose")
	print("Hero visuals: moving punch, planted punch, walk recovery, movement release, kick, %d failures" % _failures)
	quit(int(_failures > 0))


func _check_release(punch: bool) -> void:
	var game := Combat.new()
	var standing := Combat.new()
	var action := "punch" if punch else "walk"
	for frame in 20:
		game.step(DT, Vector2.RIGHT, false, false, false, 0.0)
	game.step(DT, Vector2.RIGHT, punch, false, false, 0.0)
	standing.step(DT, Vector2.ZERO, punch, false, false, 0.0)
	var previous := await _shoe_centers(game.hero)
	_expect(previous.x >= 0.0 and previous.y >= 0.0, "%s release starts with both shoes visible" % action)
	var last_seen := Vector2i(-1, -1)
	var phase := game.hero.walk_phase
	for frame in 7:
		game.step(DT, Vector2.ZERO, false, false, false, 0.0)
		standing.step(DT, Vector2.ZERO, false, false, false, 0.0)
		var feet := await _shoe_centers(game.hero)
		for shoe in 2:
			# The far shoe can disappear behind the near one as they cross.
			if feet[shoe] < 0.0:
				continue
			var tolerance := 15.0 if frame - last_seen[shoe] == 1 else 20.0 * (frame - last_seen[shoe])
			_expect(absf(feet[shoe] - previous[shoe]) <= tolerance,
					"%s release tick %d keeps shoe %d near its previous position" % [action, frame, shoe])
			previous[shoe] = feet[shoe]
			last_seen[shoe] = frame
	_expect(game.hero.walk_phase == phase, "%s release stops the gait phase" % action)
	_expect(await _feet(game.hero) == await _feet(standing.hero), "%s release settles into the planted stance" % action)


func _shoe_centers(fighter: Combat.Fighter) -> Vector2:
	var frame := await _image(fighter)
	# The two shoes use separate reds even when they cross over each other.
	var sums := Vector2.ZERO
	var counts := Vector2.ZERO
	for y in range(122, FEET.end.y):
		for x in range(FEET.position.x, FEET.end.x):
			var pixel := frame.get_pixel(x, y)
			for shoe in SHOE_REDS.size():
				if pixel.is_equal_approx(SHOE_REDS[shoe]):
					sums[shoe] += x
					counts[shoe] += 1
	return Vector2(sums.x / counts.x if counts.x > 0 else -1.0,
			sums.y / counts.y if counts.y > 0 else -1.0)


func _draw_hero() -> void:
	HeroView.draw_hero(_canvas, ANCHOR, _fighter, 0.0)


func _image(fighter: Combat.Fighter) -> Image:
	_fighter = fighter
	_canvas.queue_redraw()
	await RenderingServer.frame_post_draw
	return _viewport.get_texture().get_image()


func _feet(fighter: Combat.Fighter) -> PackedByteArray:
	return (await _image(fighter)).get_region(FEET).get_data()


func _walk_feet(fighter: Combat.Fighter) -> PackedByteArray:
	var pose := fighter.pose
	fighter.pose = "walk"
	var feet := await _feet(fighter)
	fighter.pose = pose
	return feet


func _expect(result: bool, description: String) -> void:
	if not result:
		_failures += 1
		printerr("FAIL: " + description)
