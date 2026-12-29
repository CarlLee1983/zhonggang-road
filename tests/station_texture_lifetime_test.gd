extends SceneTree

const StationView = preload("res://station_view.gd")
const Cels = preload("res://station_cels.gd")
const ThrowFx = preload("res://throw_fx.gd")
var saves := DirAccess.create_temp("station-texture-test")


func _initialize() -> void:
	await process_frame
	if DisplayServer.get_name() == "headless":
		push_error("Station textures need a renderer")
		quit(1)
		return
	var main = preload("res://main.tscn").instantiate()
	main.save_directory = saves.get_current_dir()
	root.add_child(main)
	var passed := await _test(main)
	main.queue_free()
	await process_frame
	OS.delay_msec(150)
	await process_frame
	quit(0 if passed else 1)


# Cutouts are runtime ImageTextures without paths. Observe their lifetimes without retaining them.
func _textures() -> Array:
	return [
		StationView.StationPorterView.poses, StationView.StationPorterView.falls,
		StationView._loader_fall[0], StationView._foliage[0], StationView.StationHumansView._shield[0],
		StationView.OldCityView._falls.commuter[0], StationView.OldCityView._falls.tourist[0],
		Cels._bags[0], Cels._traveler[0], Cels._walker[0], ThrowFx.supply[0], ThrowFx.crates[0],
	]


# Drop all temporary strong references before the next frame.
func _watch() -> Array:
	return _textures().map(func(t): return weakref(t))


func _same(refs: Array) -> bool:
	return refs.size() == 12 and refs.map(func(r): return r.get_ref()) == _textures()


func _test(main) -> bool:
	await RenderingServer.frame_post_draw
	for visit in 2:
		if not main.begin_slot(visit + 1, false):
			return false
		await RenderingServer.frame_post_draw
		var refs := _watch()
		await RenderingServer.frame_post_draw
		if not _same(refs):
			push_error("Station cutouts changed between frames")
			return false
		if visit == 0:
			main.game.stage = 7
			main.game.station = main.Station.new(7)
		else:
			main.show_title()
		await RenderingServer.frame_post_draw
		if refs.any(func(r): return r.get_ref() != null):
			push_error("Station cutouts retained on exit %d" % visit)
			return false
	print("Station cutouts reused, released and rebuilt")
	return true
