extends RefCounted

const Combat = preload("res://combat.gd")
const FRAME := 1.0 / 60.0


# Skip travel and refill energy, but resolve reinforcements, cutscenes and
# checkpoints through combat. Stop after the requested number of cleared waves.
static func advance(game: Combat, count: int) -> bool:
	var street := game.station
	if count < street.cleared or count > street.waves.size():
		return false
	for frame in 6000:
		if street.cleared == count:
			for settle in 30:
				game.step(FRAME, Vector2.ZERO, false, false, false)
			return true
		if game.state != "fight":
			return false
		game.hero.pos = Vector2(street.waves[street.cleared].at, 600)
		game.energy = Combat.TEAM_COST
		if game.call_team():
			game.step(Combat.TEAM_DURATION, Vector2.ZERO, false, false, false)
		else:
			game.step(FRAME, Vector2.RIGHT, false, false, false)
	return false
