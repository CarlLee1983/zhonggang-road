extends RefCounted

const HALF := Vector2(76, 25)
const DROP_TIME := 0.32
const SPRAY_TIME := 0.14
const SIGN_FALL := 0.44
const BIKE_FALL := 0.18

var kind: String
var pos: Vector2
var direction := 1
var age := 0.0
var used := false
var pickup := Vector2.ZERO
var moving := false
var tossed := false
var height := 0.0
var start_x := 0.0
var end_x := 0.0
var _soaked: Array = []
var spraying: bool:
	get:
		return kind == "hydrant" and age >= SPRAY_TIME and age < 1.65
var blocking: bool:
	get:
		return kind == "scooter" and age >= BIKE_FALL


func _init(fixture: String, feet: Vector2) -> void:
	kind = fixture
	pos = feet


func in_reach(feet: Vector2, facing: int, reach: float, lane: float) -> bool:
	if used or kind in ["cone", "bin"]:
		return false
	var forward := (pos.x - feet.x) * facing
	return forward >= -20.0 and forward <= reach and absf(pos.y - feet.y) <= lane


func strike(facing: int, delay: float) -> void:
	used = true
	direction = facing
	age = -delay


func has_drop() -> bool:
	return used and kind in ["vending", "cardboard", "crate"]


func tick(dt: float, cues: Array[String]) -> void:
	if not used:
		return
	var previous := age
	age += dt
	if previous < 0.0 and age >= 0.0 and has_drop():
		cues.append("station_crate" if kind == "crate" else "fixture_" + kind)
	if previous < DROP_TIME and age >= DROP_TIME and has_drop():
		pickup = pos + Vector2(direction * 85, 14)
	if kind == "hydrant" and previous < SPRAY_TIME and age >= SPRAY_TIME:
		cues.append("fixture_hydrant")
	if kind == "sign" and previous < SIGN_FALL and age >= SIGN_FALL:
		cues.append("fixture_sign")
	if kind == "scooter" and previous < BIKE_FALL and blocking:
		cues.append("fixture_scooter")


func launch(facing: int, down: bool, left: float, right: float) -> void:
	used = true
	direction = facing
	moving = true
	tossed = down or kind == "cone"
	start_x = pos.x
	end_x = clampf(start_x + direction * (440.0 if tossed else 340.0), left, right)


func next_x(dt: float) -> float:
	return move_toward(pos.x, end_x, (800.0 if tossed else 680.0) * dt)


func advance(x: float) -> void:
	pos.x = x
	if tossed:
		var progress := absf(x - start_x) / maxf(1.0, absf(end_x - start_x))
		height = 256.0 * progress * (1.0 - progress)


func land(cues: Array[String]) -> void:
	moving = false
	height = 0.0
	cues.append("fixture_" + kind)


func spray_hits(enemy, lane: float) -> bool:
	if enemy in _soaked:
		return false
	var distance: float = (enemy.pos.x - pos.x) * direction
	if distance < 0.0 or distance > 115.0 or absf(enemy.pos.y - pos.y) > lane:
		return false
	_soaked.append(enemy)
	return true


# Only the feet occupy a lane. Slide along the first edge crossed by the full step.
func constrain(feet: Vector2, destination: Vector2) -> Vector2:
	if not blocking:
		return destination
	var start := feet - pos
	var delta := destination - feet
	if absf(start.x) < HALF.x and absf(start.y) < HALF.y:
		# Someone was on top of the bike as it fell. Leave by the nearer lane.
		return Vector2(feet.x, pos.y + (HALF.y if start.y >= 0 else -HALF.y))
	for axis in 2:
		var side := signf(start[axis])
		if absf(start[axis]) < HALF[axis] or delta[axis] * side >= 0:
			continue
		var crossing := (HALF[axis] * side - start[axis]) / delta[axis]
		var along := start[1 - axis] + crossing * delta[1 - axis]
		var corner := absf(along) == HALF[1 - axis] and along * delta[1 - axis] < 0.0
		if crossing < 1.0 and (corner or absf(along) < HALF[1 - axis]):
			destination[axis] = pos[axis] + HALF[axis] * side
			break
	return destination


func detour(feet: Vector2, goal: Vector2, hero: Vector2) -> Vector2:
	if not blocking:
		return goal
	# Drop the preferred attack distance if it would strand the fighter on the other side.
	if constrain(feet, hero) == hero:
		return goal if constrain(feet, goal) == goal else hero
	var offset := feet - pos
	var target := hero - pos
	if absf(offset.x) < HALF.x and absf(offset.y) < HALF.y:
		return constrain(feet, feet)
	# Approach a corner and follow the open lane until the hero is in sight.
	if absf(offset.x) < HALF.x:
		var side := 1.0 if target.x >= 0 else -1.0
		return pos + Vector2(HALF.x * side, HALF.y * signf(offset.y))
	var lane := 1.0 if target.y >= 0 else -1.0
	if absf(offset.y) < HALF.y or absf(target.x) < HALF.x:
		return pos + Vector2(HALF.x * signf(offset.x), HALF.y * lane)
	return pos + Vector2(HALF.x * signf(target.x), HALF.y * signf(offset.y))
