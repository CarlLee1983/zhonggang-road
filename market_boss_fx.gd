extends RefCounted

const MarketBoss = preload("res://market_boss.gd")
const BOSS = preload("res://assets/boss.png")
const FIGHTERS = preload("res://assets/fighters.png")
const FRAMES := [
	Rect2(70, 98, 430, 518), Rect2(560, 98, 445, 518),
	Rect2(1048, 98, 565, 518), Rect2(1640, 98, 532, 518),
]
const PIVOTS := [220.0, 223.0, 344.0, 347.0]
const PIXEL := 3.0
const COAL := Color("231a2b")
const LIT := Color("fff6c4")
const GOLD := Color("ffce58")
const EMBER := Color("e77129")
const MINT := Color("93fff0")


static func draw_floor(canvas: CanvasItem, battle: MarketBoss, offset: Vector2) -> void:
	if battle.phase not in ["warn", "active"]:
		return
	var tornado := battle.move == "tornado"
	if tornado:
		canvas.draw_rect(Rect2(0, 0, 1280, 720), Color(COAL, 0.22))
	var zone := Rect2(battle.zone.position - offset, battle.zone.size)
	var live := battle.is_live()
	var swept := live and battle.move == "sidekick"
	canvas.draw_rect(zone, Color(COAL, 0.52 if live and not swept else 0.44))
	var margin := 4.0
	var stripe := LIT if live and not swept else Color(GOLD, 0.87)
	# Broken, inset edges keep the exact lane readable through feet and particles.
	for x in range(ceili(zone.position.x), ceili(zone.end.x), 20):
		var width := minf(12.0, zone.end.x - x)
		canvas.draw_rect(Rect2(x, zone.position.y, width, margin), stripe)
		canvas.draw_rect(Rect2(x, zone.end.y - margin, width, margin), stripe)
	if not tornado:
		for x: float in [zone.position.x, zone.end.x - margin]:
			canvas.draw_rect(Rect2(x, zone.position.y, margin, zone.size.y), stripe)
	if swept:
		var sweep := Rect2(battle.live_zone().position - offset, battle.live_zone().size)
		canvas.draw_rect(sweep, Color(GOLD, 0.33))
		var front_x := sweep.end.x - margin if battle.direction > 0 else sweep.position.x
		canvas.draw_rect(Rect2(front_x, sweep.position.y, margin, sweep.size.y), LIT)
	if tornado and live:
		for index in 17:
			var wind_x := fposmod(index * 149.0 + battle.time * 970.0, zone.size.x - 68.0)
			var position := zone.position + Vector2(wind_x, 8.0 + fposmod(index * 23.0, zone.size.y - 16.0))
			canvas.draw_line(_snap(position), _snap(position + Vector2(60.0, -4.0)), Color(LIT, 0.66), 3.0)
	var pulse := 0.73 + 0.24 * sin(battle.time * 23.0)
	var sign_x: int = battle.direction
	if tornado:
		sign_x = 0
	for x in range(ceili(zone.position.x + 18), floori(zone.end.x - 18), 36):
		var center := Vector2(x, zone.get_center().y)
		var tint := Color(LIT if live else GOLD, pulse)
		if tornado:
			_guidance(canvas, center + Vector2(0, -15), Vector2.UP, tint)
			_guidance(canvas, center + Vector2(0, 15), Vector2.DOWN, tint)
		else:
			_guidance(canvas, center, Vector2(sign_x, 0), tint)


static func draw_chief(canvas: CanvasItem, battle: MarketBoss, boss, offset: Vector2, elapsed: float, hit: bool) -> void:
	var feet: Vector2 = boss.pos - offset
	var progress := clampf(battle.time / maxf(battle.duration(), 0.001), 0.0, 1.0)
	var tint := Color("fff0c8") if battle.enraged else Color.WHITE
	if hit:
		tint = Color(1.38, 0.66, 0.53)
	var column := 0
	var tilt := 0.0
	var lift := 0.0
	match battle.phase:
		"approach":
			column = 1 if sin(elapsed * 16.0) > -0.4 else 0
			lift = 2.0 * sin(elapsed * 16.0)
		"warn":
			var strain := smoothstep(0.0, 0.8, progress)
			match battle.move:
				"palms":
					tilt = -0.1 - strain * 0.14
					column = 2 if progress > 0.64 else 0
				"roundhouse":
					tilt = -0.05 - strain * 0.27
					lift = -7.0 * strain
					column = 1
				"sidekick":
					tilt = 0.23 * strain
					lift = -16.0 * strain
					column = 1
				"tornado":
					tilt = sin(battle.time * 28.0) * strain * 0.1
					lift = 5.0 * sin(progress * PI)
			feet.x -= battle.direction * (7.0 * strain + roundf(sin(battle.time * 42.0) * strain * 3.0))
		"active":
			column = 2 if battle.move == "palms" else 3
			if battle.move == "roundhouse" or battle.move == "tornado":
				tilt = 0.1 * sin(battle.time * 44.0)
				lift = 8.0 * absf(sin(battle.time * 32.0))
			elif battle.move == "sidekick":
				lift = 48.0 * sin(progress * PI)
				for index in range(4, 0, -1):
					var distance := minf(absf(boss.pos.x - battle.origin.x), index * 24.0)
					_sprite(canvas, feet - Vector2(battle.direction * distance, lift * (1.0 - index * 0.10)),
						column, boss.facing, 0.16, Color(GOLD, 0.28 - 0.042 * index))
		"recover":
			tilt = (0.16 if battle.move == "palms" else 0.32) * (1.0 - 0.47 * progress)
			lift = -17.0 + sin(battle.time * 14.0) * 3.0
			column = 1 if progress < 0.26 else 0
			if battle.move == "tornado":
				tilt += sin(battle.time * 7.0) * 0.09
		"enrage":
			tilt = sin(battle.time * 46.0) * 0.07
			lift = 16.0 * sin(progress * PI)
			tint = Color(LIT.lerp(EMBER, absf(sin(battle.time * 32.0))))
	_sprite(canvas, feet - Vector2(0.0, lift), column, boss.facing, tilt, tint)


static func draw_effects(canvas: CanvasItem, battle: MarketBoss, boss, hero, offset: Vector2, elapsed: float) -> void:
	var feet: Vector2 = boss.pos - offset
	var sign_x: int = battle.direction
	match battle.phase:
		"warn":
			var pulse := 0.78 + sin(battle.time * 20.0) * 0.20
			var aim := feet + Vector2(sign_x * 42.0, -225)
			match battle.move:
				"palms":
					for index in 2:
						_guidance(canvas, aim + Vector2(sign_x * index * 17.0, index * 7.0), Vector2(sign_x, 0), Color(LIT, pulse))
				"roundhouse":
					_arc(canvas, feet + Vector2(0, -75), sign_x, 96, battle.time * 3.0, Color(GOLD, pulse), 4.0)
					for index in 3:
						_guidance(canvas, aim + Vector2(sign_x * index * 18.0, 0), Vector2(sign_x, 0), Color(LIT, pulse))
				"sidekick":
					_particles(canvas, feet - Vector2(sign_x * 28.0, 8), battle.time, EMBER, 9)
					_guidance(canvas, aim, Vector2(sign_x, 0), LIT)
					_guidance(canvas, aim + Vector2(sign_x * 24, 0), Vector2(sign_x, 0), GOLD)
				"tornado":
					_spiral(canvas, feet, battle.time, pulse)
		"active":
			var glitter := 0.34 + 0.66 * float(battle.is_live())
			match battle.move:
				"palms":
					_particles(canvas, feet + Vector2(sign_x * 84, -112), battle.time, LIT, 11)
				"roundhouse":
					var sweep := fposmod(battle.time * 10.0, 1.0)
					var pivot := feet + Vector2(sign_x * 34, -91)
					for index in range(3, -1, -1):
						_arc(canvas, pivot - Vector2(index * sign_x * 5, index * 4), sign_x,
							149.0 - index * 7.0, sweep * 1.6 - 0.1 + index * 0.13,
							Color([LIT, GOLD, EMBER, EMBER][index], glitter), 4.0 + index * 2.0, 2.58)
					_particles(canvas, feet + Vector2(sign_x * 136.0, -36.0), sweep * 0.40, GOLD, 10)
					_particles(canvas, feet, sweep * 0.26, Color("d9b689"), 7)
				"sidekick":
					var flight := sin(clampf(battle.time / battle.duration(), 0.0, 1.0) * PI)
					for index in 7:
						var point := feet - Vector2(sign_x * (25.0 + index * 12.0), 70.0 + flight * 48.0 + index * 5.0)
						canvas.draw_line(_snap(point), _snap(point - Vector2(sign_x * 37.0, 0)), Color(GOLD, glitter * 0.7), 3)
					_particles(canvas, feet, battle.time, LIT, 12)
				"tornado":
					_spiral(canvas, feet, battle.time + 0.20, glitter)
					_particles(canvas, feet, battle.time, EMBER, 25)
		"recover":
			for index in 3:
				var angle := elapsed * 5.0 + index * TAU / 3.0
				var point := feet + Vector2(41.0 * cos(angle), -212.0 + 11.0 * sin(angle))
				_star(canvas, point, 6.0, LIT)
		"enrage":
			var wave := clampf(battle.time / battle.duration(), 0.0, 1.0)
			_particles(canvas, feet - Vector2(0, 35), battle.time, GOLD, 29)
			for index in 3:
				_arc(canvas, feet - Vector2(0, 18 + index * 31), 1, 46 + wave * 146 + index * 16,
					battle.time * 2.0, Color(GOLD, 1.0 - wave), 6)
	if battle.result_time <= 0.0:
		return
	var center := battle.result_pos - offset
	var age := 0.23 - battle.result_time
	if battle.result == "hit":
		_star(canvas, center - Vector2(0, 88), 31.0 * battle.result_time / 0.23, LIT)
		_particles(canvas, center - Vector2(0, 88), age, GOLD, 14)
	elif battle.result == "dodge":
		var ghost := center - Vector2(sign_x * (13.0 + age * 105.0), 0.0)
		canvas.draw_set_transform(_snap(ghost), 0.0, Vector2(hero.facing, 1))
		canvas.draw_texture_rect_region(FIGHTERS, Rect2(-90, -166, 180, 180),
			Rect2(362, 0, 362, 362), Color(MINT, battle.result_time * 1.9))
		canvas.draw_set_transform(Vector2.ZERO)
		for index in 4:
			var p := center - Vector2(sign_x * (20.0 + age * 160.0 + index * 12.0), 28.0 + index * 11.0)
			canvas.draw_line(_snap(p), _snap(p - Vector2(sign_x * 34.0, -4.0)), Color(MINT, battle.result_time * 4.0), 4.0)


static func _sprite(canvas: CanvasItem, feet: Vector2, column: int, sign_x: int, tilt: float, tint: Color) -> void:
	canvas.draw_set_transform(feet.round(), tilt * sign_x, Vector2(-sign_x, 1))
	var frame: Rect2 = FRAMES[column]
	canvas.draw_texture_rect_region(BOSS, Rect2(Vector2(-PIVOTS[column], -510) * 0.43, frame.size * 0.43), frame, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func _guidance(canvas: CanvasItem, center: Vector2, toward: Vector2, color: Color) -> void:
	var side := toward.orthogonal()
	var points := PackedVector2Array([
		_snap(center - toward * 5.0 + side * 7.0), _snap(center + toward * 5.0),
		_snap(center - toward * 5.0 - side * 7.0),
	])
	canvas.draw_polyline(points, COAL, 7.0)
	canvas.draw_polyline(points, color, 3.0)


static func _arc(canvas: CanvasItem, center: Vector2, sign_x: int, radius: float, angle: float, color: Color, width: float, span := 1.92) -> void:
	var points := PackedVector2Array()
	for index in 13:
		var theta := -0.72 + index * span / 12.0 + angle
		points.append(_snap(center + Vector2(sign_x * cos(theta) * radius, sin(theta) * radius * 0.40)))
	canvas.draw_polyline(points, color, width)


static func _spiral(canvas: CanvasItem, feet: Vector2, time: float, strength: float) -> void:
	for index in 7:
		var height := 13.0 + index * 20.0
		var angle := time * 11.0 + index * 0.8
		var pivot := feet - Vector2(0, height)
		var radius := 162.0 - height * 0.57
		_arc(canvas, pivot, 1, radius + 8.0, angle, Color(EMBER, strength), 9)
		_arc(canvas, pivot, 1, radius, angle + 0.13, Color(GOLD, strength), 5)
		_arc(canvas, pivot, 1, radius - 4.0, angle + 0.27, Color(LIT, strength), 3)


static func _particles(canvas: CanvasItem, center: Vector2, time: float, tint: Color, count: int) -> void:
	for index in count:
		var progress := fposmod(time * (1.25 + index % 3 * 0.25) + index * 0.37, 1.0)
		var ray := Vector2.from_angle(index * 2.39996)
		var point := center + ray * (13.0 + progress * (35.0 + index % 5 * 11.0))
		point.y += progress * progress * 24.0
		var pixel := 3.0 + float(index % 3) * 2.0
		canvas.draw_rect(Rect2(_snap(point), Vector2(pixel, pixel)), Color(tint, 1.0 - progress))


static func _star(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	var point := _snap(center)
	canvas.draw_line(point - Vector2(radius, 0), point + Vector2(radius, 0), color, 4)
	canvas.draw_line(point - Vector2(0, radius), point + Vector2(0, radius), color, 4)
	canvas.draw_rect(Rect2(point - Vector2(4, 4), Vector2(8, 8)), color)


static func _snap(point: Vector2) -> Vector2:
	return (point / PIXEL).round() * PIXEL
