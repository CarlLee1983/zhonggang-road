extends SceneTree

const GhostEnemy = preload("res://ghost_enemy.gd")
const DT := 1.0 / 60.0

func _initialize() -> void:
	var failed := 0
	for room in 6:
		for dodge in [false, true]:
			if not _fight(room, dodge):
				failed += 1
				push_error("Ghost room %d dodge %s" % [room, dodge])
	for dodge in [false, true]:
		if not _replay(dodge):
			failed += 1
			push_error("Eight chapters dodge %s" % dodge)
	for pair in [Vector2i(80, 70), Vector2i(600, 610), Vector2i(1240, 1250),
			Vector2i(300, 140), Vector2i(970, 1130), Vector2i(210, 70), Vector2i(1060, 1200)]:
		if not _spacing(pair.x, pair.y):
			push_error("Echo spacing near %s" % pair)
			failed += 1
	print("Ghost enemy: %d failed" % failed)
	quit(int(failed > 0))


func _fight(room: int, dodge: bool) -> bool:
	var ghost := GhostEnemy.new(room)
	var enemy := {"pos": Vector2(880, 600), "hp": ghost.health(), "facing": -1, "pose": "idle"}
	var hero := {"pos": Vector2(420, 600), "height": 0.0}
	var warned := 0
	var hits := 0
	var moves: Array[String] = []
	for tick in 900:
		var damage := ghost.step(enemy, hero, DT)
		if room == 1 and tick == 0 and ghost.key != "hero-run":
			return false
		if damage > 0:
			if room == 1 and (ghost.key != "hero-actions" or ghost.frame != 10):
				return false
			if warned < 24 or ghost.hint == "":
				return false
			hits += 1
		if ghost.hint != "":
			if warned == 0:
				moves.append(ghost.hint)
			warned += 1
			if dodge:
				hero.pos.y = 530 if enemy.pos.y >= 600 else 670
		elif warned > 0:
			warned = 0
			if moves.size() == 2:
				return hits == (0 if dodge else 2) and (room < 4 or moves[0] != moves[1])
	return false


func _replay(dodge: bool) -> bool:
	var ghost := GhostEnemy.new(5)
	var enemy := {"pos": Vector2(750, 600), "hp": ghost.health(), "facing": -1, "pose": "idle"}
	var hero := {"pos": Vector2(500, 600), "height": 0.0}
	var expected := ["museum_boss", "city_family", "black_swan", "traffic_beast",
			"tunghai_cow", "dadu_wind", "wuqi_aunt", "port_titan"]
	var seen: Array[String] = []
	var hits: Array[String] = []
	var stunned := false
	var fresh := true
	enemy.hp -= ghost.damage_taken(ghost.health(), enemy.hp)
	for tick in 1200:
		if enemy.hp <= 0:
			return false
		var damage := ghost.step(enemy, hero, DT)
		if ghost.hint.contains("中港路走一遍"):
			if not ghost.key in seen:
				seen.append(ghost.key)
			if seen.size() == 3 and not stunned:
				ghost.interrupt(enemy)
				stunned = true
				if ghost.hint != "":
					return false
			elif dodge and fresh:
				hero.pos.y = 530 if hero.pos.y >= 600 else 670
			fresh = ghost.hint == ""
		else:
			fresh = true
		if damage:
			hits.append(ghost.key)
		enemy.hp -= ghost.damage_taken(240, enemy.hp)
		if enemy.hp <= 0:
			ghost.defeat()
			return seen == expected and hits == ([] if dodge else expected) and ghost.key == "wrath" and ghost.frame == 8
	return false


func _spacing(x: int, enemy_x: int) -> bool:
	var ghost := GhostEnemy.new(5)
	var enemy := {"pos": Vector2(enemy_x, 600), "hp": 310, "facing": -1, "pose": "idle"}
	var hero := {"pos": Vector2(x, 600), "height": 0.0}
	var hits := 0
	var warnings := 0
	var ticks := 0
	for tick in 900:
		var before: float = enemy.pos.x
		var damage := ghost.step(enemy, hero, DT)
		if absf(enemy.pos.x - before) > 18 or enemy.pos.x < 70 or enemy.pos.x > 1280:
			return false
		var gap: float = (hero.pos.x - enemy.pos.x) * enemy.facing
		if ghost.hint != "":
			ticks += 1
			if ticks == 24:
				if gap < 215:
					return false
				warnings += 1
		elif ticks > 0:
			ticks = 0
			if gap < 114 or gap > 152:
				return false
			if warnings == 8:
				break
		if damage > 0:
			hits += 1
	return warnings == 8 and hits == 8
