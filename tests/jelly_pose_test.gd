extends SceneTree

const StationView = preload("res://station_view.gd")
const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const StreetEnemiesView = preload("res://street_enemies_view.gd")
var failures := 0


func _initialize() -> void:
	var king := Combat.Fighter.new(Vector2.ZERO, 100, Station.JELLY_KIND, -1)
	var mini := Combat.Fighter.new(Vector2.ZERO, 10, Station.MINI_KIND, 1)
	for foe: Combat.Fighter in [king, mini]:
		foe.street_move = "jelly_jump"
		_check(foe, "warn", 1)
		_check(foe, "charge", 2)
		_check(foe, "idle", 0)
	_check(king, "land", 5)
	_check(mini, "land", 1)
	for move in ["slap_left", "slap_right"]:
		king.street_move = move
		_check(king, "warn", 3)
		_check(king, "punch", 4)
	_check(king, "inflate", 6)
	_check(king, "split", 7)
	for pose in ["hurt", "launched", "knocked_down", "defeated"]:
		_check(king, pose, 8)
		_check(mini, pose, 1)
	king.pose = "idle"
	mini.pose = "warn"
	if StreetEnemiesView.jelly_notice([king, mini]) != "小雞腳凍　跳壓！上下閃開":
		failures += 1
		push_error("A mini's jump warning takes priority over the idle king")
	var view := StationView.new()
	for foe: Combat.Fighter in [king, mini]:
		view.defeat(foe.pos, foe.kind, 1, foe._style, foe == king)
	view.tick(0.3)
	if view.bursts.size() != 2:
		failures += 1
		push_error("The two jelly defeats must remain visible while fading")
	view.tick(0.15)
	if not view.bursts.is_empty():
		failures += 1
		push_error("Jelly defeats must end after the 440 ms recoil")
	print("Jelly pose failures: ", failures)
	quit(1 if failures else 0)


func _check(foe: Combat.Fighter, pose: String, expected: int) -> void:
	foe.pose = pose
	if StreetEnemiesView.jelly_frame(foe.kind, foe.pose, foe.street_move) != expected:
		failures += 1
		push_error("Kind %d %s %s expected frame %d" % [foe.kind, foe.street_move, pose, expected])
