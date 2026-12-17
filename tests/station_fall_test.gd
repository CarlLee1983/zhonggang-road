extends SceneTree

const View = preload("res://old_city_view.gd")
const Combat = preload("res://combat.gd")
const StationView = preload("res://station_view.gd")
const Station = preload("res://station.gd")
const HeroView = preload("res://hero_view.gd")
var failures := 0


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _initialize() -> void:
	for id in ["commuter", "tourist"]:
		_check_defeat(id)
		_check_survivor(id)
	_check_contact()
	print("Station fall failures: ", failures)
	quit(int(failures > 0))


func _check_defeat(id: String) -> void:
	var frames := []
	var previous := 0.0
	var heights := [372, 366, 336, 315, 295, 327, 255, 252, 214] if id == "commuter" else [356, 365, 324, 278, 266, 265, 231, 223, 210]
	for tick in 51:
		var age := tick / 60.0
		var right: Dictionary = View.defeat_pose(id, Vector2.ZERO, 1, age)
		var left: Dictionary = View.defeat_pose(id, Vector2.ZERO, -1, age)
		if not frames.has(right.frame):
			frames.append(right.frame)
		_expect(right.ground.x >= previous and right.ground.x <= 116.01, id + " slides away")
		previous = right.ground.x
		_expect(right.frame == left.frame and right.scale.x == -left.scale.x
				and right.origin == left.origin * Vector2(-1, 1), id + " mirrors around contact")
		var bottom: float = right.origin.y + heights[right.frame] * right.scale.y
		if tick in [0, 22, 30, 34]:
			_expect(absf(bottom) < 0.01, id + " grounded on contact and after settling")
		elif tick == 12:
			_expect(bottom < -90.0, id + " clears the lane in flight")
		elif tick == 26:
			_expect(bottom < -7.0 and bottom > -11.0, id + " small bounce after contact")
		if age <= 0.58:
			_expect(right.alpha == 1.0, id + " visible through landing")
		elif age < 0.82:
			_expect(right.frame == 8 and right.alpha > 0 and right.alpha < 1, id + " fades prone")
		else:
			_expect(right.alpha == 0, id + " gone at 0.82 s")
	_expect(frames == [0, 1, 2, 3, 4, 5, 6, 7, 8], id + " plays all nine cels in order")


func _check_survivor(id: String) -> void:
	var foe := Combat.Fighter.new(Vector2(300, 600), 20, 1, -1)
	foe.old_city = id
	foe.pose = "hurt"
	var held := View.fall_pose(id, foe.pos, 1, 0, foe)
	_expect(held.frame == 0 and held.ground == foe.pos, id + " held in hit reaction")
	foe.pose = "launched"
	foe._pose_time = 0.30
	var kick := View.fall_pose(id, foe.pos, 1, 0.5, foe)
	foe.thrown = true
	var toss := View.fall_pose(id, foe.pos, 1, 0.5, foe)
	_expect(toss.origin.y < kick.origin.y - 55 and toss.ground == foe.pos, id + " lifted throw")
	for state in ["launched", "knocked_down"]:
		foe.pose = state
		foe._pose_time = 0.13
		var down := View.fall_pose(id, foe.pos, 1, 1, foe)
		foe._pose_time = 0.02
		var rising := View.fall_pose(id, foe.pos, 1, 1, foe)
		_expect(down.frame >= 5 and down.frame < 8 and rising.frame <= 1, id + " recovers from " + state)


func _check_contact() -> void:
	for id in ["commuter", "tourist", "loader", "chef"]:
		var machine: bool = id == "loader"
		var settle := 0.41 if machine else 0.52
		for delay in [0.0, HeroView.STRAIGHT_CONTACT_TIME, HeroView.KICK_CONTACT_TIME]:
			var view := StationView.new()
			view.defeat(Vector2(250, 600), Station.LOADER_KIND if machine else 1, -1,
					"loader" if machine else "melee", false, 2 if id == "chef" else 0, 0,
					"" if machine else id, false, delay)
			_expect(view.bursts.size() == 1, id + " emits one defeat")
			var burst: Dictionary = view.bursts[0]
			var last := 0.0
			for tick in 40:
				burst.age = tick / 60.0
				var age := StationView.fall_age(burst)
				if id == "chef" or delay == 0.0 or burst.age >= settle:
					_expect(is_equal_approx(age, burst.age), id + " keeps the original timing")
				elif burst.age <= delay:
					_expect(is_zero_approx(age), id + " waits for the strike before moving")
				else:
					_expect(age > last and age < settle, id + " advances smoothly after contact")
				last = age
