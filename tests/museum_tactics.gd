extends RefCounted
## Inputs for campaign tests that react to the same tells shown to the player.


static func inputs(game) -> Array:
	var battle = game.museum
	var boss = game.enemies[0]
	var feet: Vector2 = game.hero.pos
	var offset: Vector2 = boss.pos - feet
	var move := Vector2.ZERO
	var hop := false
	var hit := false
	var turn: bool = offset.x * game.hero.facing < -8.0
	if absf(offset.x) > 128.0 or turn:
		move.x = signf(offset.x)
	if absf(offset.y) > 14.0:
		move.y = signf(offset.y)

	if battle.phase in ["warn", "active"]:
		match battle.move:
			"tail", "pounce":
				var safe_y := 664.0 if battle.origin.y < 600.0 else 536.0
				move.y = signf(safe_y - feet.y) if absf(safe_y - feet.y) > 4.0 else 0.0
			"stomp":
				var along: float = (feet.x - battle.origin.x) * battle.direction
				var arrival: float = along / battle.WAVE_SPEED
				var to_landing: float = maxf(0.0, battle.duration() - battle.time) if battle.phase == "warn" else -battle.time
				if battle.zone.has_point(feet):
					move.x = 0.0
					hop = arrival + to_landing <= 0.19 and arrival + to_landing >= -0.06
			"meteors":
				var safe_y := 664.0 if feet.y > 600.0 else 536.0
				move.y = signf(safe_y - feet.y) if absf(safe_y - feet.y) > 4.0 else 0.0
	else:
		hit = battle.phase == "recover" and not turn and absf(offset.x) <= 160.0 and absf(offset.y) <= 45.0
	return [move, hit, hop]
