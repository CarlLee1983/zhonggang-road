extends SceneTree

const StationView = preload("res://station_view.gd")
const Station = preload("res://station.gd")


func _initialize() -> void:
	StationView.prepare()
	var view := StationView.new()
	for cue in [[0.0, 0], [0.09, 1], [0.20, 2], [0.28, 3], [0.37, 4], [0.42, 5], [0.78, 5]]:
		if StationView.loader_fall_frame(cue[0]) != cue[1]:
			push_error("Wrong loader fall pose at %s seconds" % cue[0])
			quit(1)
			return
	for direction in [-1, 1]:
		view.defeat(Vector2(6700, 600), Station.LOADER_KIND, direction, "loader", false, 0)
		view.defeat(Vector2.ZERO, Station.LOADER_KIND, direction, "loader", false, 1)
		view.defeat(Vector2.ZERO, Station.LOADER_KIND, direction, "loader", true, 0)
		view.defeat(Vector2.ZERO, Station.ELITE_KIND, direction, "loader", true, 0)
		view.tick(0.56)
		if view.bursts.size() != 1 or view.bursts[0].feet != Vector2(6700, 600) or view.bursts[0].direction != direction:
			push_error("Only the ordinary station loader should leave a wreck after the standard burst")
			quit(1)
			return
		if DisplayServer.get_name() == "headless":
			view.draw_effects(null, 6350.0)
		view.tick(0.44)
		if not view.bursts.is_empty():
			push_error("The loader wreck should fade away within one second")
			quit(1)
			return
	print("Station loader fall passed")
	quit()
