extends RefCounted

const BossMotion = preload("res://boss_motion.gd")
const Ink = preload("res://strike_ink.gd")
const MarketBoss = preload("res://market_boss.gd")
const GroundFx = preload("res://ground_fx.gd")
const BOSS = preload("res://assets/boss.png")
const HeroView = preload("res://hero_view.gd")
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
const CRIMSON := Color("df493e")
const MINT := Color("93fff0")


static func draw_floor(canvas: CanvasItem, battle: MarketBoss, offset: Vector2) -> void:
	if battle.phase not in ["warn", "active"]:
		return
	var style := GroundFx.SWIPE
	var tint := GOLD
	match battle.move:
		"palms":
			style = GroundFx.IMPACT
		"sidekick":
			style = GroundFx.RUSH
		"tornado":
			style = GroundFx.SPIN
			tint = Color("ffa34e")
			canvas.draw_rect(Rect2(0, 0, 1280, 720), Color(COAL, 0.22))

	var live := -1.0
	if battle.is_live():
		var attack: Dictionary = MarketBoss.ATTACKS[battle.move]
		var age := battle.time - float(attack.pulses[battle.next_pulse])
		live = clampf(age / float(attack.window), 0.0, 1.0)

	var zone := Rect2(battle.zone.position - offset, battle.zone.size)
	if battle.move == "sidekick" and battle.phase == "active":
		GroundFx.lane(canvas, zone, Color(tint, 0.58), style, battle.direction)
		if live >= 0.0:
			var front := battle.live_zone()
			GroundFx.lane(canvas, Rect2(front.position - offset, front.size), LIT, style, battle.direction, live)
	else:
		GroundFx.lane(canvas, zone, tint.lerp(LIT, 0.54) if live >= 0.0 else tint, style, battle.direction, live)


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
			var gait := BossMotion.gait(3, elapsed)
			column = int(gait > 0.0)
			lift = 2.0 * absf(gait)
		"warn", "active":
			var attack_pose := _attack_pose(battle, feet, progress)
			var attack_feet: Vector2 = attack_pose[0]
			column = attack_pose[1]
			tilt = attack_pose[2]
			if battle.phase == "active" and battle.move == "sidekick":
				var lift_height := feet.y - attack_feet.y
				for index in range(4, 0, -1):
					var distance := minf(absf(boss.pos.x - battle.origin.x), index * 24.0)
					var afterimage := feet - Vector2(battle.direction * distance, lift_height * (1.0 - index * 0.10))
					_sprite(canvas, afterimage, column, boss.facing, 0.16, Color(GOLD, 0.28 - 0.042 * index))
			feet = attack_feet
		"recover":
			tilt = (0.16 if battle.move == "palms" else 0.32) * (1.0 - progress)
			lift = -17.0 * (1.0 - smoothstep(0.0, 0.92, progress))
			column = 1 if progress < 0.26 else 0
			if battle.move == "tornado":
				tilt += sin(battle.time * 7.0) * 0.09 * (1.0 - progress)
		"enrage":
			tilt = sin(battle.time * 46.0) * 0.07
			lift = 16.0 * sin(progress * PI)
			tint = Color(LIT.lerp(EMBER, absf(sin(battle.time * 32.0))))
	feet.y -= lift
	_sprite(canvas, feet, column, boss.facing, tilt, tint,
		battle.phase, progress, elapsed, hit)


static func _attack_pose(battle: MarketBoss, feet: Vector2, progress: float) -> Array:
	var column := 0
	var tilt := 0.0
	var lift := 0.0
	match battle.phase:
		"warn":
			var strain := smoothstep(0.0, 0.8, progress)
			match battle.move:
				"palms":
					tilt = -0.1 - strain * 0.14
					column = 2 if progress > 0.64 else 0
				"roundhouse":
					tilt = -0.08 * strain - 0.22 * smoothstep(0.72, 1.0, progress)
					lift = -7.0 * strain
					column = int(progress > 0.72)
				"sidekick":
					tilt = 0.07 * strain + 0.16 * smoothstep(0.60, 1.0, progress)
					lift = -16.0 * strain
					column = int(progress > 0.60)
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
	feet.y -= lift
	return [feet, column, tilt]


static func draw_effects(canvas: CanvasItem, battle: MarketBoss, boss, hero, offset: Vector2, elapsed: float) -> void:
	var feet: Vector2 = boss.pos - offset
	var sign_x: int = battle.direction
	var progress := clampf(battle.time / maxf(battle.duration(), 0.001), 0.0, 1.0)
	if battle.phase in ["warn", "active"]:
		var attack_pose := _attack_pose(battle, feet, progress)
		var tilt := float(attack_pose[2]) * battle.direction
		_strike_ink(canvas, battle, (attack_pose[0] as Vector2).round(), tilt, progress)
	match battle.phase:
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
		HeroView.draw_afterimage(canvas, Color(MINT, battle.result_time * 1.9))
		canvas.draw_set_transform(Vector2.ZERO)
		for index in 4:
			var p := center - Vector2(sign_x * (20.0 + age * 160.0 + index * 12.0), 28.0 + index * 11.0)
			canvas.draw_line(_snap(p), _snap(p - Vector2(sign_x * 34.0, -4.0)), Color(MINT, battle.result_time * 4.0), 4.0)


static func _sprite(canvas: CanvasItem, feet: Vector2, column: int, sign_x: int, tilt: float, tint: Color,
		phase := "", progress := 0.0, elapsed := 0.0, hit := false) -> void:
	canvas.draw_set_transform(feet.round(), tilt * sign_x, Vector2(-sign_x, 1))
	var frame: Rect2 = FRAMES[column]
	var dest := Rect2(Vector2(-PIVOTS[column], -510) * 0.43, frame.size * 0.43)
	BossMotion.draw(canvas, BOSS, dest, frame, tint,
		phase, progress, elapsed, 3, hit, column)
	canvas.draw_set_transform(Vector2.ZERO)


static func _arc(canvas: CanvasItem, center: Vector2, sign_x: int, radius: float, angle: float, color: Color, width: float, span := 1.92) -> void:
	var points := PackedVector2Array()
	for index in 13:
		var theta := -0.72 + index * span / 12.0 + angle
		points.append(_snap(center + Vector2(sign_x * cos(theta) * radius, sin(theta) * radius * 0.40)))
	canvas.draw_polyline(points, color, width)


static func _strike_ink(canvas: CanvasItem, battle: MarketBoss, feet: Vector2, tilt: float, progress: float) -> void:
	var facing := battle.direction
	var axis := Vector2(facing, 1)
	if battle.phase == "warn":
		var socket: Vector2 = {"palms": Vector2(63, -125), "roundhouse": Vector2(27, -54),
			"sidekick": Vector2(58, -38), "tornado": Vector2(24, -92)}[battle.move]
		var point := feet + (socket * axis).rotated(tilt)
		Ink.charge(canvas, point, progress, EMBER, LIT)
		if battle.move == "tornado":
			_whirl(canvas, feet, facing, battle.time, 0.68 * smoothstep(0.1, 1.0, progress))
		return
	if battle.phase != "active":
		return

	# Reconstruct the latest contact from authored timing, even after combat consumes it.
	var attack: Dictionary = MarketBoss.ATTACKS[battle.move]
	var age := battle.time
	for pulse: float in attack.pulses:
		if pulse <= battle.time + MarketBoss.ACTIVE_EPSILON:
			age = maxf(0.0, battle.time - pulse)
	var impact := 1.0 - smoothstep(0.015, float(attack.window) + 0.045, age)
	var shoe := feet + (Vector2(127, -125) * axis).rotated(tilt)
	match battle.move:
		"palms":
			var hand := feet + (Vector2(127, -134) * axis).rotated(tilt)
			var second := battle.time >= float(attack.pulses[1])
			var slant := -1.0 if second else 1.0
			Ink.sweep(canvas, hand + Vector2(-65, 22 * slant) * axis,
				hand + Vector2(-23, -7 * slant) * axis, hand + Vector2(28, -6 * slant) * axis,
				33.0, CRIMSON if second else EMBER, LIT, impact)
			Ink.burst(canvas, hand + Vector2(22, -6 * slant) * axis, facing, 41.0, GOLD, LIT, impact)
			Ink.sweep(canvas, hand + Vector2(-49, -27 * slant) * axis, hand + Vector2(-6, -36 * slant) * axis,
				hand + Vector2(19, -25 * slant) * axis, 12.0, EMBER, LIT, impact * 0.76)
		"roundhouse":
			var rise := 48.0 + 110.0 * age
			Ink.sweep(canvas, shoe + Vector2(-131, rise * 0.86) * axis, shoe + Vector2(-22, rise) * axis,
				shoe + Vector2(31, -8) * axis, 47.0, EMBER, LIT, 0.30 + impact * 0.70)
			Ink.sweep(canvas, shoe + Vector2(-86, rise + 14) * axis, shoe + Vector2(9, rise + 15) * axis,
				shoe + Vector2(43, 14) * axis, 16.0, CRIMSON, GOLD, impact * 0.86)
			Ink.burst(canvas, shoe + Vector2(16, -3) * axis, facing, 42.0, EMBER, LIT, impact)
		"sidekick":
			var force := 0.95 * (1.0 - smoothstep(0.29, 0.42, battle.time))
			Ink.sweep(canvas, shoe + Vector2(-240, 42) * axis, shoe + Vector2(-103, 21) * axis,
				shoe + Vector2(32, 0) * axis, 41.0, CRIMSON, LIT, force)
			Ink.sweep(canvas, shoe + Vector2(-188, 61) * axis, shoe + Vector2(-57, 49) * axis,
				shoe + Vector2(21, 16) * axis, 16.0, EMBER, GOLD, force)
			Ink.burst(canvas, shoe + Vector2(19, 0) * axis, facing, 38.0, CRIMSON, LIT,
				force * (0.40 + impact * 0.60))
		"tornado":
			_whirl(canvas, feet, facing, battle.time, (0.67 + impact * 0.33) * (1.0 - smoothstep(0.9, 1.0, progress)))
			Ink.burst(canvas, shoe + Vector2(9, 1) * axis, facing, 58.0, CRIMSON, LIT, impact)


static func _whirl(canvas: CanvasItem, feet: Vector2, facing: int, age: float, power: float) -> void:
	for layer in 3:
		var pivot := feet + Vector2(0, -80 - layer * 37)
		var radius := 176.0 - layer * 18.0
		var rise := sin(age * 22.0 + layer * 1.9) * 13.0
		var sign_x := facing if layer % 2 == 0 else -facing
		var axis := Vector2(sign_x, 1)
		Ink.sweep(canvas, pivot + Vector2(-radius, -24 + rise) * axis,
			pivot + Vector2(-12, 65 - rise) * axis, pivot + Vector2(radius, -5 + rise) * axis,
			36.0 - layer * 5.0, CRIMSON if layer == 1 else EMBER, GOLD if layer == 1 else LIT, power)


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
