extends RefCounted


static func inputs(game, range_limit := 157.0, lane_limit := 47.0) -> Array:
	var battle = game.market if game.market != null else game.chapter_boss
	var feet: Vector2 = game.hero.pos
	if battle.phase in ["warn", "active"]:
		var zones: Array = [battle.zone] if game.market != null else battle.danger_zones()
		var safe := _safe_boss_position(feet, zones)
		var avoid := safe - feet
		var move := Vector2(signf(avoid.x) if absf(avoid.x) > 3.0 else 0.0,
			signf(avoid.y) if absf(avoid.y) > 3.0 else 0.0)
		return [move, false, false]

	var offset: Vector2 = game.enemies[0].pos - feet
	var turn: bool = offset.x * game.hero.facing < -8.0
	var approach := absf(offset.x) > 116.0 or turn
	var attack: bool = battle.phase == "recover" and not turn and absf(offset.x) <= range_limit and absf(offset.y) <= lane_limit
	var movement := Vector2(signf(offset.x) if approach else 0.0, signf(offset.y) if absf(offset.y) > 9.0 else 0.0)
	return [movement, attack, false]


static func _safe_boss_position(feet: Vector2, zones: Array) -> Vector2:
	var x_options: Array[float] = [feet.x, 74.0, 1276.0]
	var y_options: Array[float] = [feet.y, 532.0, 668.0]
	for zone: Rect2 in zones:
		x_options.append(clampf(zone.position.x - 7.0, 74.0, 1276.0))
		x_options.append(clampf(zone.end.x + 7.0, 74.0, 1276.0))
		y_options.append(clampf(zone.position.y - 7.0, 532.0, 668.0))
		y_options.append(clampf(zone.end.y + 7.0, 532.0, 668.0))
	var best := feet
	var best_cost := INF
	for x in x_options:
		for y in y_options:
			var point := Vector2(x, y)
			var unsafe := false
			for zone: Rect2 in zones:
				if zone.grow(3.0).has_point(point):
					unsafe = true
					break
			if unsafe:
				continue
			# The hero moves slower along depth. Prefer the closest safe point in travel time.
			var delta := point - feet
			var cost := Vector2(delta.x, delta.y / 0.55).length_squared()
			if cost < best_cost:
				best = point
				best_cost = cost
	return best
