extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const Moves = preload("res://district_guardians.gd")
const StationView = preload("res://station_view.gd")
const View = StationView.DistrictGuardianView
const FEET := Vector2(510, 500)
var canvas := Node2D.new()
var effects := StationView.new()
var foe: Combat.Fighter
var failures := 0
var jelly_reference := -1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("District guardian visuals require a renderer.")
		quit(1)
		return
	if Station.DISTRICT_STOPS.size() != 8 or Moves.ROTATIONS.size() != 8 or not Moves.ROTATIONS.has_all(Station.DISTRICT_STOPS):
		printerr("District guardian visual tests require all eight stops.")
		quit(1)
		return
	root.add_child(canvas)
	canvas.draw.connect(_draw)
	for stop: int in Moves.ROTATIONS:
		foe = Combat.Fighter.new(FEET, 300, Station.JELLY_KIND if stop == 19 else 2, 1)
		foe.guardian = true
		foe.district = stop
		foe.pose = "entry"
		foe._pose_time = Station.ELITE_ENTRY
		await _check(0)
		foe.pose = "hurt"
		await _check(15)
		for i in 2:
			foe.street_move = Moves.ROTATIONS[stop][i]
			foe.facing = 1 if i == 0 else -1
			foe.pose = "warn"
			foe._pose_time = 0.12
			await _check(9 if i == 0 else 13)
			foe.pose = "charge" if Moves.attack(foe.street_move).has("rush") else "punch"
			await _check(10 if i == 0 else 14)
			if foe.street_move == "boutique_kicks":
				foe.chain = 1
				await _check(11)
				foe.chain = 0
		if stop == 10:
			await _check_mirror()
		if stop == 19:
			await _check_jelly()
		foe.pose = "idle"
		await _check(2)
		foe.pose = "knocked_down"
		await _check(1, true, FEET if stop == 29 else FEET - Vector2(0, 96))
		foe.street_move = Moves.ROTATIONS[stop][1]
		foe.pose = "warn"
		var before := StationView.guardian_frame(foe, 0.0)
		effects.defeat(FEET, foe.kind, -1, "", false, stop, 0, "", false, 0.06, true, -1, before)
		await _check(13)
		foe.pose = "knocked_down"
		effects.bursts[0].before_contact = StationView.guardian_frame(foe, 0.0)
		await _check(2, true)
		effects.bursts[0].age = 0.55
		await _check(3, true, FEET - Vector2(80, 0))
		effects.bursts.clear()
	print("District guardian visuals: %d failures" % failures)
	quit(int(failures > 0))


func _capture(area: Rect2i) -> PackedByteArray:
	canvas.queue_redraw()
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_region(area).get_data()


func _check_mirror() -> void:
	var area := Rect2i(800, 270, 320, 210)
	var empty := await _capture(area)
	foe.mirror_pos = FEET + Vector2(450, 0)
	foe.pose = "warn"
	var locked := await _capture(area)
	foe.pos.x += 40
	var moved := await _capture(Rect2i(760, 270, 320, 210))
	foe.pos.x -= 40
	foe.pose = "hurt"
	var interrupted := await _capture(area)
	if empty == locked or locked != moved or interrupted != empty:
		failures += 1
		printerr("Mirror must stay at its world position and vanish on interruption")


func _check_jelly() -> void:
	for sample: Array in [["charge", "jelly_jump", 2], ["punch", "slap_left", 4], ["inflate", "jelly_slide", 6], ["split", "jelly_frost", 7]]:
		foe.pose = sample[0]
		foe.street_move = sample[1]
		jelly_reference = sample[2]
		canvas.queue_redraw()
		await RenderingServer.frame_post_draw
		var screen := root.get_texture().get_image()
		if screen.get_region(Rect2i(350, 180, 320, 330)).get_data() != screen.get_region(Rect2i(800, 180, 320, 330)).get_data():
			failures += 1
			printerr("Missing original jelly cel for ", foe.pose)
	jelly_reference = -1


func _draw() -> void:
	if jelly_reference >= 0:
		StationView.StreetEnemiesView.draw_jelly(canvas, FEET + Vector2(450, 0), foe.kind, foe.facing, jelly_reference, foe.height)
	if not effects.bursts.is_empty():
		var actors := []
		effects.draw_effects(canvas, 0, false, actors)
		for actor: Dictionary in actors:
			StationView.draw_before_contact(canvas, actor.pos, actor.held_guardian)
	elif foe.pose == "knocked_down":
		effects.knockdown(canvas, foe, FEET, 0.5, 1)
	else:
		View.draw(canvas, FEET, foe, 0.0)


func _check(frame: int, fall := false, feet := FEET) -> void:
	canvas.queue_redraw()
	await RenderingServer.frame_post_draw
	var screen := root.get_texture().get_image()
	var path := "res://assets/characters/guardian_%d%s.png" % [foe.district, "_fall" if fall else ""]
	var sheet: Texture2D = load(path)
	var cols := 2 if fall else 4
	var expected := sheet.get_image().get_region(Rect2i(frame % cols * 352, floori(frame / float(cols)) * 240, 352, 240))
	if foe.facing < 0:
		expected.flip_x()
	var hits := 0
	var samples := 0
	for y in range(0, 240, 4):
		for x in range(0, 352, 4):
			var pixel := expected.get_pixel(x, y)
			if pixel.a < 0.98:
				continue
			if frame == 15:
				pixel *= Color("ffb9a2")
			samples += 1
			var actual := screen.get_pixel(int(feet.x) + x - 176, int(feet.y) + y - 232)
			if abs(pixel.r8 - actual.r8) + abs(pixel.g8 - actual.g8) + abs(pixel.b8 - actual.b8) <= 15:
				hits += 1
	if samples < 200 or hits < samples * 0.96:
		failures += 1
		printerr("%s frame %d: %d/%d matching pixels" % [path, frame, hits, samples])
