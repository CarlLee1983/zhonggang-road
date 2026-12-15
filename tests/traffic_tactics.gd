extends RefCounted

const Combat = preload("res://combat.gd")


static func direction(game: Combat) -> Vector2:
	var gap := game.traffic.safe_y() - game.hero.pos.y
	return Vector2(1, signf(gap) if absf(gap) > 6.0 else 0.0)


static func cross(game: Combat) -> void:
	for frame in 600:
		if game.traffic == null or game.state != "fight":
			return
		game.step(1.0 / 60.0, direction(game), false, false, false)
