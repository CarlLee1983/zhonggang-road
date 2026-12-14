extends RefCounted

## Ground marks consume the combat geometry. Dust, fragments and arcs are decorative.

const BossMotion = preload("res://boss_motion.gd")
const Ink = preload("res://strike_ink.gd")

const Props = preload("res://boss_props.gd")
const MuseumBoss = preload("res://museum_boss.gd")
const ATLAS = preload("res://assets/chiefs0.png")
const HeroView = preload("res://hero_view.gd")
const GroundFx = preload("res://ground_fx.gd")
const PIVOTS := [120.0, 120.0, 106.0, 91.0]
const INK := Color("171625")
const GOLD := Color("ffc361")
const BONE := Color("fff4d9")
const EARTH := Color("ec793c")
const FOSSIL := Color("ae5d42")
const DUST := Color("d5ad87")
const MINT := Color("93fff0")
const PIXEL := 3.0


static func draw_floor(canvas: CanvasItem, battle: MuseumBoss, offset: Vector2) -> void:
	if battle.phase not in ["warn", "active"]:
		return
	if battle.move == "meteors":
		_draw_craters(canvas, battle, offset)
		return

	var zone := Rect2(battle.zone.position - offset, battle.zone.size)
	var live := battle.phase == "active"
	var progress := clampf(battle.time / battle.duration(), 0.0, 1.0) if live else -1.0
	match battle.move:
		"tail":
			GroundFx.lane(canvas, zone, GOLD.lerp(BONE, 0.42) if live else GOLD, GroundFx.SWIPE,
				battle.direction, progress)
		"pounce":
			GroundFx.lane(canvas, zone, Color(GOLD, 0.56) if live else GOLD, GroundFx.RUSH, battle.direction)
			if live:
				var front := battle.pounce_front()
				GroundFx.lane(canvas, Rect2(front.position - offset, front.size), BONE, GroundFx.RUSH,
					battle.direction, progress)
				var feet := battle.pounce_position() - offset
				var lift := 78.0 * sin(progress * PI)
				for index in range(4, 0, -1):
					var trail := minf(absf(feet.x + offset.x - battle.origin.x), index * 25.0)
					_sprite(canvas, feet - Vector2(battle.direction * trail, lift - 5.0 * index), 3,
						battle.direction, 0.14, Color(GOLD, (5 - index) * 0.09))
		"stomp":
			if live:
				var front := battle.wave_front()
				var local := Rect2(front.position - offset, front.size)
				GroundFx.lane(canvas, local, EARTH.lerp(BONE, 0.52), GroundFx.IMPACT, battle.direction, progress)
				_draw_cracks(canvas, battle, offset)
				if local.has_area():
					_fault_front(canvas, local, progress)
			else:
				GroundFx.lane(canvas, zone, EARTH.lerp(GOLD, 0.55), GroundFx.IMPACT, battle.direction)


static func _draw_cracks(canvas: CanvasItem, battle: MuseumBoss, offset: Vector2) -> void:
	var ground := battle.origin - offset
	var travel := minf(battle.time * MuseumBoss.WAVE_SPEED, MuseumBoss.WAVE_REACH)
	var toward := float(battle.direction)
	var distance := 0.0
	var index := 0
	var point := ground
	var depth := 5.0
	var grain := [-4.0, 1.0, 13.0, 9.0, -8.0, -11.0, 10.0, 1.0, 6.0, -12.0, 0.0, 7.0, -4.0, 12.0, -10.0, 4.0]
	while distance < travel:
		var width := 12.0 + 7.0 * (index * 11 % 5)
		var reached := minf(distance + width, travel)
		var end_y := lerpf(point.y, ground.y + float(grain[index % grain.size()]), (reached - distance) / width)
		var end := Vector2(ground.x + toward * reached, end_y)
		var heat := 1.0 - clampf((travel - reached) / 119.0, 0.0, 1.0)
		var next_depth := 1.5 + 1.1 * (index % 3) + 2.6 * heat
		_fault_lip(canvas, point, end, depth, next_depth, heat)
		if index % 3 == 1 and reached == distance + width:
			var side := 1.0 if index % 2 else -1.0
			var elbow := end + Vector2(-toward * (4.0 + index % 4 * 3.0), side * 11.0)
			var fork := elbow + Vector2(-toward * (9.0 + index % 5 * 4.0), side * (7.0 + index % 3 * 4.0))
			_fault_lip(canvas, end, elbow, next_depth * 0.69, 1.7, heat * 0.65)
			_fault_lip(canvas, elbow, fork, 1.7, 0.3, heat * 0.42)
		point = end
		depth = next_depth
		distance = reached
		index += 1


static func _fault_front(canvas: CanvasItem, area: Rect2, progress: float) -> void:
	# The hot lip follows the current collision strip, including the short
	# clipped entry and exit. Its ends feather into uninterrupted pavement.
	var side := 0.10 * sin(progress * 8.5)
	var path := PackedVector2Array()
	for p: Vector2 in [Vector2(0.60, 0.04), Vector2(0.31, 0.24), Vector2(0.48 + side, 0.45),
		Vector2(0.28, 0.64), Vector2(0.39, 0.84), Vector2(0.73, 0.96), Vector2(0.62, 0.82),
		Vector2(0.55, 0.65), Vector2(0.79 + side, 0.45), Vector2(0.58, 0.22)]:
		path.append(area.position + p * area.size)
	var glint := EARTH.lerp(BONE, 0.70)
	canvas.draw_polygon(path, PackedColorArray([Color(EARTH, 0), Color(EARTH, 0.49),
		Color(glint, 0.84), Color(BONE, 0.85), Color(EARTH, 0.58), Color(EARTH, 0),
		Color(EARTH, 0.62), Color(EARTH, 0.75), Color(glint, 0.84), Color(EARTH, 0.50)]))


static func _fault_lip(canvas: CanvasItem, start: Vector2, end: Vector2, near: float, far: float, heat: float) -> void:
	var rim := PackedVector2Array([start - Vector2(0, near), end - Vector2(0, far),
		end + Vector2(0, far * 0.82), start + Vector2(0, near * 0.82)])
	var rock := Color(INK.lerp(EARTH, 0.10 + heat * 0.16), 0.56 + 0.33 * heat)
	canvas.draw_colored_polygon(rim, rock)
	var edge := PackedVector2Array([rim[0], rim[1], end + Vector2(0, far * 0.09), start - Vector2(0, near * 0.17)])
	var color := Color(EARTH.lerp(BONE, heat * 0.62), 0.24 + 0.59 * heat)
	canvas.draw_polygon(edge, PackedColorArray([color, color, Color(EARTH, heat * 0.20), Color(EARTH, heat * 0.20)]))


static func _draw_craters(canvas: CanvasItem, battle: MuseumBoss, offset: Vector2) -> void:
	canvas.draw_rect(Rect2(0, 0, 1280, 720), Color(INK, 0.22 if battle.phase == "warn" else 0.15))
	var fall := battle.time - battle.duration() if battle.phase == "warn" else battle.time - MuseumBoss.IMPACTS[1]
	var impact_age := battle.time
	if battle.phase == "warn":
		impact_age = -1.0
	elif impact_age + MuseumBoss.EPSILON >= MuseumBoss.IMPACTS[1]:
		impact_age = maxf(0.0, impact_age - MuseumBoss.IMPACTS[1])
	var live := -1.0
	if impact_age >= 0.0 and impact_age + MuseumBoss.EPSILON < MuseumBoss.IMPACT_WINDOW:
		live = impact_age / MuseumBoss.IMPACT_WINDOW

	var index := 0
	for mark: Rect2 in battle.meteor_marks():
		var center := mark.get_center() - offset
		var radii := mark.size * 0.5
		GroundFx.disc(canvas, center, radii, BONE if live >= 0.0 else GOLD, live)
		if fall >= -0.67 and fall < -MuseumBoss.EPSILON:
			var offset_y := -470.0 * pow(clampf(-fall / 0.67, 0, 1), 1.4)
			var meteor := _pixel(center + Vector2(0, offset_y))
			var lean := Vector2(28 * battle.direction, 0)
			Ink.sweep(canvas, meteor - Vector2(0, 147) + lean, meteor - Vector2(0, 72) + lean * 0.9,
				meteor + Vector2(0, 8), 55.0, EARTH, BONE, 0.91)
			Ink.sweep(canvas, meteor - Vector2(0, 112) - lean * 1.4, meteor - Vector2(0, 49) - lean,
				meteor - Vector2(0, 4), 29.0, FOSSIL, GOLD, 0.68)
			Props.item(canvas, Props.Gear.METEOR, meteor, Vector2(45, 43), index * 0.65 + fall)
		if impact_age >= 0.0 and impact_age < 0.40:
			var strength := 1.0 - impact_age / 0.40
			GroundFx.ripple(canvas, center, radii * (1.0 - strength * 0.48),
				Color(EARTH.lerp(BONE, 0.30), strength * 0.83), 1.0 - strength)
			_rock_chips(canvas, center, impact_age, 8, 0.9)
			var flash := 1.0 - smoothstep(0.0, MuseumBoss.IMPACT_WINDOW + 0.10, impact_age)
			Ink.burst(canvas, center, battle.direction, 55.0, EARTH, BONE, flash)
			Ink.sweep(canvas, center + Vector2(-28 * battle.direction, -94), center + Vector2(-23 * battle.direction, -48),
				center, 40.0, FOSSIL, GOLD, flash * 0.86)
		index += 1


static func draw_chief(canvas: CanvasItem, battle: MuseumBoss, boss, offset: Vector2, elapsed: float, hit: bool) -> void:
	var feet: Vector2 = boss.pos - offset
	var progress := clampf(battle.time / maxf(battle.duration(), 0.001), 0, 1)
	var tint := Color("ffddaa") if battle.enraged else Color.WHITE
	if hit:
		tint = Color(1.35, 0.66, 0.53)
	var frame := 0
	var tilt := 0.0
	match battle.phase:
		"approach":
			var gait := BossMotion.gait(6, elapsed)
			frame = int(gait > 0.0)
			feet.y -= absf(gait) * 3.0
		"warn", "active":
			var attack_pose := _attack_pose(battle, feet, progress)
			var attack_feet: Vector2 = attack_pose[0]
			frame = attack_pose[1]
			tilt = attack_pose[2]
			feet = attack_feet
		"recover":
			frame = 2 if battle.move == "stomp" and progress < 0.42 else 0
			feet.y += (16.0 if battle.move == "meteors" else 9.0) * (1.0 - progress)
			tilt = 0.25 * (1.0 - progress)
		"enrage":
			frame = 2
			tilt = -0.21 * sin(progress * PI)
			feet.x += sin(battle.time * 53.0) * 6.0
	_sprite(canvas, feet, frame, boss.facing, tilt, tint,
		battle.phase, progress, elapsed, hit)


static func _attack_pose(battle: MuseumBoss, feet: Vector2, progress: float) -> Array:
	var frame := 0
	var tilt := 0.0
	match battle.phase:
		"warn":
			frame = int(battle.move == "stomp" and progress > 0.42)
			var strain := smoothstep(0.0, 1.0, progress)
			match battle.move:
				"tail":
					feet.x -= battle.direction * 14.0 * strain
					tilt = -0.18 * strain
				"stomp":
					feet.y -= 43.0 * strain * strain
					tilt = -0.16 * strain
				"pounce":
					feet.x -= battle.direction * 20.0 * strain
					feet.y += 16.0 * strain
					tilt = 0.16 * strain
				"meteors":
					frame = 2
					feet.y -= 8.0 * sin(progress * PI)
					tilt = -0.20 * strain
		"active":
			frame = 2 if battle.move in ["stomp", "meteors"] else 3
			match battle.move:
				"stomp": tilt = 0.18 * (1.0 - progress)
				"tail": tilt = 0.14 * sin(progress * PI)
				"pounce":
					var lift := 78.0 * sin(progress * PI)
					feet.y -= lift
	return [feet, frame, tilt]


static func draw_effects(canvas: CanvasItem, battle: MuseumBoss, boss, hero, offset: Vector2) -> void:
	var feet: Vector2 = boss.pos - offset
	var sign_x := float(battle.direction)
	var progress := clampf(battle.time / maxf(battle.duration(), 0.001), 0, 1)
	if battle.phase in ["warn", "active"]:
		var attack_pose := _attack_pose(battle, feet, progress)
		var tilt := float(attack_pose[2]) * battle.direction
		_strike_ink(canvas, battle, _pixel(attack_pose[0]), tilt, progress)
	match battle.phase:
		"active":
			match battle.move:
				"stomp":
					var front := battle.wave_front()
					if front.has_area():
						var point := front.get_center() - offset
						for index in range(3):
							var step := Vector2(-sign_x * (index * 5.0), (index - 1) * front.size.y * 0.30)
							_eruption(canvas, point + step, sign_x, battle.time, index)
					if battle.time < 0.24:
						_landing(canvas, feet, sign_x, battle.time)
				"pounce":
					var age := battle.time - 0.42
					if age >= 0.0:
						_landing(canvas, feet, sign_x, age)
		"recover":
			for index in 3:
				var angle := battle.time * 5.0 + index * TAU / 3.0
				_glint(canvas, feet + Vector2(43.0 * cos(angle), -243.0 + sin(angle) * 10.0), 6.0, BONE)
			if battle.move == "stomp" and progress < 0.42:
				_rock_chips(canvas, feet + Vector2(sign_x * 20.0, 0), battle.time * 0.45, 7, 0.62)
		"enrage":
			_fragments(canvas, feet - Vector2(0, 64), battle.time, GOLD, 31)
			for index in 3:
				var center := feet - Vector2(0, 20 * index)
				_arc(canvas, center, 1.0, 57.0 + 126.0 * progress, battle.time + index,
					Color(BONE, 0.82 * (1.0 - progress)))
	_draw_feedback(canvas, battle, hero, offset)


static func _strike_ink(canvas: CanvasItem, battle: MuseumBoss, feet: Vector2, tilt: float, progress: float) -> void:
	var facing := battle.direction
	var axis := Vector2(facing, 1)
	if battle.phase == "warn":
		var socket: Vector2 = {"tail": Vector2(-111, -91), "stomp": Vector2(44, -41),
			"pounce": Vector2(-52, -23), "meteors": Vector2(110, -138)}[battle.move]
		var point := feet + (socket * axis * 1.16).rotated(tilt)
		Ink.charge(canvas, point, progress, FOSSIL, BONE)
		if battle.move == "tail":
			Ink.sweep(canvas, point + Vector2(111, 23) * axis, point + Vector2(23, 30) * axis,
				point + Vector2(-16, -19) * axis, 24.0, EARTH, GOLD, 0.82 * smoothstep(0.27, 0.94, progress))
		return
	if battle.phase != "active":
		return
	match battle.move:
		"tail":
			var tail := feet + (Vector2(-78, -72) * axis * 1.16).rotated(tilt)
			var contact := feet + Vector2(149, -66 - 24 * progress) * axis
			var power := 1.0 - smoothstep(0.35, 1.0, progress)
			Ink.sweep(canvas, tail, feet + Vector2(34, -16) * axis, contact, 51.0, FOSSIL, BONE, power)
			Ink.sweep(canvas, tail + Vector2(47, 16) * axis, feet + Vector2(69, -6) * axis,
				contact + Vector2(12, 16) * axis, 19.0, EARTH, GOLD, power * 0.84)
			Ink.burst(canvas, contact, facing, 40.0, EARTH, BONE, 1.0 - smoothstep(0.0, 0.62, progress))
		"stomp":
			var plant := feet + Vector2(49, -10) * axis
			var power := 1.0 - smoothstep(0.01, 0.24, battle.time)
			Ink.sweep(canvas, plant + Vector2(-23, -118) * axis, plant + Vector2(-15, -55) * axis,
				plant, 45.0, FOSSIL, BONE, power)
			Ink.burst(canvas, plant, facing, 64.0, EARTH, BONE, power)
		"pounce":
			var claw := feet + Vector2(147, -145) * axis
			var power := (0.51 + 0.49 * sin(progress * PI)) * (1.0 - smoothstep(0.88, 1.0, progress))
			for index in 3:
				var ridge := claw + Vector2(-9 * index, 20 * index) * axis
				Ink.sweep(canvas, ridge + Vector2(-169, -18 + index * 15) * axis,
					ridge + Vector2(-77, 12) * axis, ridge + Vector2(21, -7) * axis,
					27.0 - index * 5.0, EARTH if index == 0 else FOSSIL, BONE, power)
			Ink.burst(canvas, claw + Vector2(13, 0) * axis, facing, 41.0, GOLD, BONE, power)
		"meteors":
			var cast := feet + Vector2(130, -140) * axis
			var age := battle.time if battle.time < MuseumBoss.IMPACTS[1] else battle.time - float(MuseumBoss.IMPACTS[1])
			var power := 1.0 - smoothstep(0.03, 0.22, age)
			Ink.sweep(canvas, cast + Vector2(-30, 38) * axis, cast + Vector2(57, 29) * axis,
				cast + Vector2(42, -105) * axis, 47.0, EARTH, BONE, power)
			Ink.burst(canvas, cast + Vector2(21, -18) * axis, facing, 51.0, FOSSIL, BONE, power)


static func _draw_feedback(canvas: CanvasItem, battle: MuseumBoss, hero, offset: Vector2) -> void:
	if battle.result_time <= 0.0:
		return
	var strength := battle.result_time / MuseumBoss.FEEDBACK_TIME
	var age := MuseumBoss.FEEDBACK_TIME - battle.result_time
	var center := battle.result_pos - offset
	if battle.result == "hit":
		center.y -= 86.0
		_glint(canvas, center, 37.0 * strength, BONE)
		_fragments(canvas, center, age, GOLD, 15)
	elif battle.result == "dodge":
		var ghost := _pixel(center - Vector2(hero.facing * 19.0, hero.height))
		canvas.draw_set_transform(ghost, 0, Vector2(hero.facing, 1))
		HeroView.draw_afterimage(canvas, Color(MINT, strength * 0.48))
		canvas.draw_set_transform(Vector2.ZERO)
		for index in 4:
			var point := ghost + Vector2(-hero.facing * (20 + age * 150 + 10 * index), -35 - 13 * index)
			canvas.draw_line(_pixel(point), _pixel(point + Vector2(hero.facing * 39, -12)), Color(MINT, strength), 4)


static func _sprite(canvas: CanvasItem, feet: Vector2, frame: int, facing: int, tilt: float, tint: Color,
		phase := "", progress := 0.0, elapsed := 0.0, hit := false) -> void:
	var size := ATLAS.get_size() / 4.0
	var crop := Rect2(Vector2(frame * size.x, 0), size)
	canvas.draw_set_transform(_pixel(feet), tilt * facing, Vector2(facing, 1) * 1.16)
	BossMotion.draw(canvas, ATLAS, Rect2(-PIVOTS[frame], -228, 240, 240), crop, tint,
		phase, progress, elapsed, 6, hit, frame)
	canvas.draw_set_transform(Vector2.ZERO)


static func _landing(canvas: CanvasItem, feet: Vector2, direction: float, age: float) -> void:
	var strength := 1.0 - age / 0.24
	var plant := feet + Vector2(direction * 29.0, -2.0)
	_rock_chips(canvas, plant, age, 8, strength)
	var radius := 19.0 + age * 230.0
	GroundFx.ripple(canvas, plant, Vector2(radius, radius * 0.31), Color(BONE, strength), 1.0 - strength)
	for index in 7:
		var away := (index - 3) * (9.0 + age * 96.0)
		var dust := _pixel(plant + Vector2(away, -4 - 2.0 * absf(index - 3)))
		var ridge := 3.0 + 3.0 * (index % 2)
		var clod := PackedVector2Array([dust - Vector2(7, 0), dust + Vector2(-2, -ridge),
			dust + Vector2(4, -ridge * 0.72), dust + Vector2(8, 2)])
		canvas.draw_colored_polygon(clod, Color(DUST, strength * 0.68))


static func _eruption(canvas: CanvasItem, point: Vector2, direction: float, age: float, variant: int) -> void:
	var rise := 0.75 + 0.25 * sin(age * 23.0 + variant * 2.1)
	var heights := [24.0, 43.0, 31.0]
	var lift := float(heights[variant]) * rise
	var shard := PackedVector2Array([
		point - Vector2(direction * 12.0, 0),
		point - Vector2(direction * 5.0, lift * 0.66),
		point + Vector2(direction * (1.0 + variant * 3.0), -lift),
		point + Vector2(direction * (11.0 - variant), -lift * 0.61),
		point + Vector2(direction * 9.0, -lift * 0.25),
		point + Vector2(direction * 16.0, 0.0),
		point + Vector2(direction * 3.0, 4.0),
	])
	canvas.draw_colored_polygon(shard, Color(INK.lerp(EARTH, 0.11), 0.92))
	var face := PackedVector2Array([shard[1], shard[2], shard[3], point + Vector2(direction * 3.0, -lift * 0.34), shard[0]])
	canvas.draw_polygon(face, PackedColorArray([Color(EARTH, 0.84), BONE, GOLD, EARTH, Color(EARTH, 0.17)]))
	_rock_chips(canvas, point, age + variant * 0.081, 4, 0.77)


static func _rock_chips(canvas: CanvasItem, point: Vector2, age: float, count: int, strength: float) -> void:
	for index in count:
		var life := fposmod(age * (1.85 + index % 4 * 0.23) + index * 0.141, 1.0)
		var ray := Vector2.from_angle(index * 2.39996 + 0.41)
		var center := point + ray * (5.0 + life * (15.0 + index % 4 * 7.0)) * Vector2(1.0, 0.61)
		center.y -= sin(life * PI) * (7.0 + index % 5 * 5.0)
		var size := (2.4 + index % 4 * 1.05) * (1.0 - life * 0.35)
		var angle := index * 1.69 + age * (2.3 - index % 3 * 1.8)
		var chip := PackedVector2Array()
		for vertex: Vector2 in [Vector2(-1.0, 0.2), Vector2(-0.17, -0.91), Vector2(0.93, -0.41),
			Vector2(0.48, 0.52), Vector2(-0.23, 0.69)]:
			chip.append(center + vertex.rotated(angle) * size)
		var alpha := strength * (1.0 - life)
		canvas.draw_polygon(chip, PackedColorArray([Color(INK, alpha), Color(BONE, alpha), Color(GOLD, alpha),
			Color(DUST, alpha), Color(EARTH, alpha)]))


static func _fragments(canvas: CanvasItem, point: Vector2, age: float, tint: Color, count: int) -> void:
	for index in count:
		var t := fposmod(age * (1.65 + index % 3 * 0.22) + index * 0.137, 1.0)
		var ray := Vector2.from_angle(index * 2.39996)
		var pixel := 3.0 + float(index % 3) * 2.0
		var center := point + ray * (9.0 + t * (27.0 + index % 4 * 8.0))
		center.y -= sin(t * PI) * (20.0 + index % 4 * 9.0)
		canvas.draw_rect(Rect2(_pixel(center), Vector2(pixel, pixel)), Color(tint, 1.0 - t))


static func _arc(canvas: CanvasItem, center: Vector2, facing: float, radius: float, angle: float, tint: Color) -> void:
	var points := PackedVector2Array()
	for index in 16:
		var theta := -1.4 + angle + index * 2.2 / 15.0
		points.append(_pixel(center + Vector2(facing * radius * cos(theta), radius * 0.36 * sin(theta))))
	canvas.draw_polyline(points, Color(EARTH, tint.a), 9)
	canvas.draw_polyline(points, tint, 4)


static func _glint(canvas: CanvasItem, point: Vector2, radius: float, tint: Color) -> void:
	var center := _pixel(point)
	canvas.draw_line(center - Vector2(radius, 0), center + Vector2(radius, 0), tint, 4)
	canvas.draw_line(center - Vector2(0, radius), center + Vector2(0, radius), tint, 4)


static func _pixel(point: Vector2) -> Vector2:
	return (point / PIXEL).round() * PIXEL
