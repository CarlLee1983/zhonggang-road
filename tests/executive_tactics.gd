extends RefCounted
## Keyboard-equivalent input for players who step out of tells and punish recovery.


static func inputs(game) -> Array:
	var battle = game.executive
	var boss = game.enemies[0]
	var feet: Vector2 = game.hero.pos
	var offset: Vector2 = boss.pos - feet
	var steer := Vector2.ZERO
	var turning: bool = offset.x * game.hero.facing < -8.0
	if absf(offset.x) > 122.0 or turning:
		steer.x = signf(offset.x)
	if absf(offset.y) > 12.0:
		steer.y = signf(offset.y)

	if battle.phase in ["warn", "active"]:
		match battle.move:
			"shoe", "briefcase":
				var safe_y := 662.0 if battle.origin.y < 600.0 else 538.0
				steer.y = signf(safe_y - feet.y) if absf(safe_y - feet.y) > 4.0 else 0.0
			"cards":
				var lane_y: float = battle.danger_zones()[0].get_center().y
				var safe_y := lane_y + (-20.0 if lane_y > 600.0 else 20.0)
				steer.y = signf(safe_y - feet.y) if absf(safe_y - feet.y) > 4.0 else 0.0
			"banknotes":
				var safe_y: float = battle.safe_lane.get_center().y
				steer.y = signf(safe_y - feet.y) if absf(safe_y - feet.y) > 4.0 else 0.0
		return [steer, false, false]

	var attack: bool = battle.phase == "recover" and not turning 		and absf(offset.x) <= 145.0 and absf(offset.y) <= 40.0
	return [steer, attack, false]
