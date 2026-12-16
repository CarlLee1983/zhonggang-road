extends SceneTree

const DistrictView = preload("res://district_view.gd")
const CoastView = preload("res://coast_view.gd")
const StationView = preload("res://station_view.gd")
const Station = preload("res://station.gd")
const StreetEnemiesView = preload("res://street_enemies_view.gd")
var failures := 0


func _initialize() -> void:
	_check(DistrictView.PANORAMAS[22] == CoastView.NIGHT, "Providence stays at midnight across the street")
	for cue in [
		["idle", "", 0, 0, 0], ["idle", "", 0, 0.9, 1], ["idle", "", 0, 1.6, 8],
		["warn", "hush", 0.75, 0, 2], ["warn", "hush", 0.45, 0, 3],
		["warn", "hush", 0.1, 0, 4], ["throw", "hush", 0.2, 0, 5],
		["warn", "melee", 0.4, 0, 4], ["punch", "melee", 0.1, 0, 5],
		["hurt", "", 0, 0, 6], ["launched", "", 0, 0, 6], ["knocked_down", "", 0, 0, 7],
	]:
		var frame := StreetEnemiesView.guardian_frame(cue[0], cue[1], cue[2], cue[3])
		_check(frame == cue[4], "Guardian cue %s showed frame %d" % [cue, frame])
	for cue in [[0.1, 0], [0.8, 1], [1.2, 2], [1.7, 1], [2.3, 2], [2.5, 0]]:
		_check(StationView.broadcast_frame(cue[0]) == cue[1], "Midnight broadcast cue %s" % [cue])
	for cue in [[0.0, 3], [0.5, 4], [0.9, 5], [1.0, 5]]:
		_check(StationView.book_frame(cue[0]) == cue[1], "Book flight cue %s" % [cue])
	var view := StationView.new()
	view.defeat(Vector2.ZERO, Station.GUARDIAN_KIND, 1, "melee", false, 22)
	view.tick(1.0)
	_check(view.bursts.size() == 1, "Guardian still kneels after one second")
	view.tick(0.45)
	_check(view.bursts.is_empty(), "Guardian fades after recoil and kneeling")
	print("Coast pose failures: ", failures)
	quit(1 if failures else 0)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
