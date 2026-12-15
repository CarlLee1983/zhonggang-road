extends RefCounted

const STAGE := 15
const GATES := [550.0, 830.0, 1110.0]
const WARN := 1.05
const SPEED := 880.0
const HALF_LANE := 42.0


class Vehicle:
	var pos: Vector2
	var actor: int
	var moving := false
	var contacted := false
	var hit := false

	func _init(x: float, truck: bool) -> void:
		actor = 3 if truck else 2
		pos = Vector2(x, 632.0 if truck else 568.0)


var defense_rewarded := false
var passed := 0
var cars: Array[Vehicle] = []
var warning := WARN


func _init() -> void:
	for i in GATES.size():
		cars.append(Vehicle.new(GATES[i] + 170.0, i == 1))


func safe_y() -> float:
	return 545.0 if passed < cars.size() and cars[passed].actor == 3 else 655.0


func limit_x() -> float:
	return GATES[passed] if passed < GATES.size() else 1280.0


func tick(dt: float, feet: Vector2) -> int:
	for i in passed:
		cars[i].pos.x -= SPEED * dt
	if passed == cars.size():
		return 0
	var car := cars[passed]
	warning = maxf(0.0, warning - dt)
	if warning > 0.0:
		return 0
	car.moving = true
	var before := car.pos.x
	car.pos.x -= SPEED * dt
	var half_width := 150.0 if car.actor == 3 else 140.0
	var danger := absf(feet.y - car.pos.y) <= HALF_LANE
	if danger and not car.contacted and feet.x >= car.pos.x - half_width and feet.x <= before + half_width:
		car.contacted = true
		return 16 if car.actor == 3 else 12
	# The next car starts only after the hero reaches the gap and its predecessor has passed.
	if not danger and feet.x >= limit_x() and car.pos.x + half_width < feet.x:
		passed += 1
		defense_rewarded = false
		warning = WARN
	elif car.pos.x < -half_width:
		cars[passed] = Vehicle.new(limit_x() + 170.0, car.actor == 3)
		warning = WARN
	return 0
