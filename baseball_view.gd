extends RefCounted

const Textures = preload("res://district_textures.gd")
const Combat = preload("res://combat.gd")
const Ink = preload("res://strike_ink.gd")
const ROSTER = [
	"res://assets/baseball/slugger_a.png",
	"res://assets/baseball/slugger_b.png",
	"res://assets/baseball/batter_a.png",
	"res://assets/baseball/batter_b.png",
	"res://assets/baseball/batter_c.png",
	"res://assets/baseball/batter_d.png",
	"res://assets/baseball/pitcher.png",
	"res://assets/baseball/pitcher_2.png",
	"res://assets/baseball/pitcher_3.png",
]
const COLUMNS := 4
const CELL := Vector2(304, 240)
const FEET := Vector2(144, 224)
const OBJECTS := preload("res://assets/props/objects.png")
const BALL_FRAMES := [Rect2(79, 910, 283, 280), Rect2(483, 910, 281, 282), Rect2(888, 910, 285, 282)]
const PITCH_TIME := 1.12
const GOLD := Color("ffb42e")
const CREAM := Color("fff9e8")
const PITCH_COLORS := [Color("ff4536"), GOLD, Color("21dfff")]


class Player extends RefCounted:
	var base: Vector2
	var pos: Vector2
	var role: int
	var facing: int
	var frame: int
	var swing := 0.0
	var ball_height := 0.0
	var trail: Vector2


static func player_texture(role: int) -> Texture2D:
	return Textures.art(ROSTER[role])


static func update_actors(actors: Array, game: Combat, camera_x: float) -> void:
	# The camera and targets stay fixed until play resumes. Assign lanes once.
	if actors.is_empty():
		var occupied: Array[Vector2] = [game.team_origin]
		occupied.append_array(game.team_starts)
		for i in ROSTER.size():
			var target := game.team_starts[i % game.team_starts.size()]
			var player := Player.new()
			player.role = i
			player.base = _position(i, target, occupied, game.team_starts.size(), camera_x)
			occupied.append(player.base)
			actors.append(player)
	else:
		# The pitches follow the nine runners in this list.
		actors.resize(ROSTER.size())
	var t := game.team_time
	for i in ROSTER.size():
		var target := game.team_starts[i % game.team_starts.size()]
		var player: Player = actors[i]
		player.pos = player.base
		player.facing = 1 if player.base.x < target.x else -1
		_pose(player, camera_x, t)
		if i >= 6 and t >= PITCH_TIME and t < Combat.TEAM_IMPACT:
			var progress := (t - PITCH_TIME) / (Combat.TEAM_IMPACT - PITCH_TIME)
			actors.append(_ball(player, target, progress))


# Give the two heavy hitters first choice of the spaces within bat reach.
# Later arrivals fill free lanes around the opponents and the caller.
static func _position(role: int, target: Vector2, occupied: Array[Vector2],
		enemies: int, camera_x: float) -> Vector2:
	var side := -1 if role % 2 == 0 else 1
	var reach := 124 if role < 6 else 450
	var depth := [-16, 21, -74, 63, 72, -69, -36, -92, 48]
	var y := clampf(target.y + depth[role], 505, 678)
	var best := INF
	var result := Vector2.ZERO
	for x in range(65, 1220, 10):
		var point := Vector2(camera_x + x, y)
		var dx := point.x - target.x
		var cost := absf(absf(dx) - reach)
		if dx * side < 0:
			cost += 65
		for j in occupied.size():
			var gap := (point - occupied[j]).abs()
			var clearance := gap.x + gap.y * 0.21
			cost += maxf(0, 105 - clearance) * 12
			if j <= enemies and point.y >= occupied[j].y and gap.x < 95:
				cost += 2000
		if cost < best:
			best = cost
			result = point
	return result


static func _pose(player: Player, camera_x: float, t: float) -> void:
	var pitcher := player.role >= 6
	var left := player.pos.x < camera_x + 640
	var entrance := camera_x - 150 if left else camera_x + 1430
	var distance := absf(entrance - player.pos.x)
	# Give the inside runners a head start so the outer pair can file in behind.
	var plant := 0.70 + (player.role - 6) * 0.04 if pitcher else 1.21 - distance * 0.00035
	var depart := 1.85 + distance * 0.00016
	if t < plant or t >= depart:
		var leaving := t >= depart
		var run_time := minf(plant, distance / 785.0)
		var away := clampf((plant - t) / run_time, 0, 1)
		if leaving:
			away = clampf((t - depart) / (Combat.TEAM_DURATION - depart), 0, 1)
		player.facing = 1 if left != leaving else -1
		player.pos.x = lerpf(player.pos.x, entrance, away)
		player.pos.y = lerpf(player.pos.y, 505, 0.24 * away)
		var stride := floori(distance * away / 26.0)
		player.frame = stride % 4 if leaving else posmod(-stride, 4)
	elif pitcher:
		if t < PITCH_TIME:
			player.frame = 4 + mini(5, floori(6.0 * (t - plant) / maxf(0.01, PITCH_TIME - plant)))
		else:
			player.frame = mini(15, 10 + floori((t - PITCH_TIME) * 10.0))
	else:
		var age := t - Combat.TEAM_IMPACT
		if age < -0.12:
			player.frame = 4 + mini(3, floori(4.0 * (t - plant) / maxf(0.01, Combat.TEAM_IMPACT - 0.12 - plant)))
		elif age < 0.0:
			player.frame = 8 if age < -0.06 else 9
		else:
			player.frame = mini(15, 10 + floori(6.0 * age / maxf(0.01, depart - Combat.TEAM_IMPACT)))
		player.swing = smoothstep(-0.11, 0, age) * (1.0 - smoothstep(0, 0.12, age))


static func _ball(pitcher: Player, target: Vector2, progress: float) -> Player:
	var ball := Player.new()
	ball.role = pitcher.role
	ball.frame = spin_frame(progress * (Combat.TEAM_IMPACT - PITCH_TIME))
	var start := pitcher.pos + Vector2(65 * pitcher.facing, 0)
	var arc := 32.0 + (pitcher.role - 6) * 18.0
	ball.pos = start.lerp(target, progress)
	ball.ball_height = lerpf(120, 90, progress) + arc * sin(PI * progress)
	var tail := maxf(0, progress - 0.11)
	ball.trail = start.lerp(target, tail) - Vector2(0, lerpf(120, 90, tail) + arc * sin(PI * tail))
	return ball


static func draw_player(c: CanvasItem, player: Player, offset: Vector2) -> void:
	var feet := player.pos - offset
	if player.ball_height > 0:
		var ball := feet - Vector2(0, player.ball_height)
		var tail := player.trail - offset
		Ink.sweep(c, tail, (tail + ball) * 0.5, ball, 8, PITCH_COLORS[player.role - 6], CREAM, 1)
		draw_ball(c, ball, 20, player.frame)
		return
	var source := Rect2(CELL * Vector2(player.frame % COLUMNS, floori(player.frame / float(COLUMNS))), CELL)
	c.draw_set_transform(feet, 0, Vector2(1, 0.19))
	c.draw_circle(Vector2.ZERO, 44, Color("16143175"))
	c.draw_set_transform(feet.round(), 0, Vector2(player.facing, 1))
	c.draw_texture_rect_region(player_texture(player.role), Rect2(-FEET, CELL), source)
	if player.swing > 0:
		Ink.sweep(c, Vector2(53, -68), Vector2(93, -54), Vector2(138, -93),
			10 if player.role < 2 else 6, GOLD, CREAM, player.swing)
	c.draw_set_transform(Vector2.ZERO)


static func spin_frame(age: float) -> int:
	return floori(age * 11) % BALL_FRAMES.size()


static func draw_ball(c: CanvasItem, center: Vector2, diameter: int, frame: int) -> void:
	var size := Vector2.ONE * diameter
	c.draw_texture_rect_region(OBJECTS, Rect2(center.round() - size * 0.5, size), BALL_FRAMES[frame])
