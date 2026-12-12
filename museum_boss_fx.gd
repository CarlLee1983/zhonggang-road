extends RefCounted
## Ground marks consume the combat geometry. Dust, fragments and arcs are decorative.

const MuseumBoss = preload("res://museum_boss.gd")
const ATLAS = preload("res://assets/chiefs0.png")
const FIGHTERS = preload("res://assets/fighters.png")
const PIVOTS := [120.0, 120.0, 106.0, 91.0]
const INK := Color("171625")
const GOLD := Color("ffc361")
const BONE := Color("fff4d9")
const EARTH := Color("ec793c")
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
	var toward := Vector2(battle.direction, 0)
	if not live or battle.move != "stomp":
		canvas.draw_rect(zone, Color(INK, 0.53 if not live else 0.31))
		for x in range(ceili(zone.position.x), ceili(zone.end.x), 22):
			var width := minf(15.0, zone.end.x - x)
			for y: float in [zone.position.y, zone.end.y - 3.0]:
				canvas.draw_rect(Rect2(x, y, width, 3), Color(GOLD, 0.8))
		for x: float in [zone.position.x, zone.end.x - 3.0]:
			canvas.draw_rect(Rect2(x, zone.position.y, 3, zone.size.y), Color(GOLD, 0.86))
	if not live:
		var pulse := 0.6 + 0.35 * sin(battle.time * 18)
		for x in range(ceili(zone.position.x + 20), floori(zone.end.x - 20), 36):
			_chevron(canvas, Vector2(x, zone.get_center().y), toward, Color(BONE, pulse))
		return

	match battle.move:
		"tail":
			canvas.draw_rect(zone, Color(GOLD, 0.20))
		"pounce":
			_live_front(canvas, battle.pounce_front(), offset, battle.direction)
			var feet := battle.pounce_position() - offset
			var lift := 78.0 * sin(battle.time / battle.duration() * PI)
			for index in range(4, 0, -1):
				var trail := minf(absf(feet.x + offset.x - battle.origin.x), index * 25.0)
				_sprite(canvas, feet - Vector2(battle.direction * trail, lift - 5.0 * index), 3,
					battle.direction, 0.14, Color(GOLD, (5 - index) * 0.09))
		"stomp":
			_live_front(canvas, battle.wave_front(), offset, battle.direction)
			_draw_cracks(canvas, battle, offset)


static func _live_front(canvas: CanvasItem, front: Rect2, offset: Vector2, direction: int) -> void:
	if not front.has_area():
		return
	var rect := Rect2(front.position - offset, front.size)
	var edge := rect.position.x if direction < 0 else rect.end.x - 4.0
	canvas.draw_rect(rect, Color(EARTH, 0.53))
	canvas.draw_rect(Rect2(edge, rect.position.y, 4, rect.size.y), BONE)


static func _draw_cracks(canvas: CanvasItem, battle: MuseumBoss, offset: Vector2) -> void:
	var ground := battle.origin - offset
	var travel := minf(battle.time * MuseumBoss.WAVE_SPEED, MuseumBoss.WAVE_REACH)
	var toward := float(battle.direction)
	var crack := PackedVector2Array([_pixel(ground)])
	for step in range(1, floori(travel / 18.0) + 1):
		var x := step * 18.0
		var point := _pixel(ground + Vector2(toward * x, sin(step * 3.8) * 16.0))
		crack.append(point)
		if step % 3 == 0:
			var fork := _pixel(point + Vector2(-toward * 34.0, 38.0 if step % 2 else -37.0))
			canvas.draw_line(point, fork, Color(INK, 0.8), 5)
			canvas.draw_line(point, fork, Color(EARTH, 0.38), 2)
	if crack.size() > 1:
		canvas.draw_polyline(crack, Color(INK, 0.94), 8)
		canvas.draw_polyline(crack, Color(EARTH, 0.69), 3)


static func _draw_craters(canvas: CanvasItem, battle: MuseumBoss, offset: Vector2) -> void:
	canvas.draw_rect(Rect2(0, 0, 1280, 720), Color(INK, 0.22 if battle.phase == "warn" else 0.15))
	var fall := battle.time - battle.duration() if battle.phase == "warn" else battle.time - MuseumBoss.IMPACTS[1]
	var impact_age := battle.time
	if battle.phase == "warn":
		impact_age = -1.0
	elif impact_age + MuseumBoss.EPSILON >= MuseumBoss.IMPACTS[1]:
		impact_age = maxf(0.0, impact_age - MuseumBoss.IMPACTS[1])
	var active := impact_age >= 0.0 and impact_age + MuseumBoss.EPSILON < MuseumBoss.IMPACT_WINDOW

	var index := 0
	for mark: Rect2 in battle.meteor_marks():
		var center := mark.get_center() - offset
		var radii := mark.size * 0.5
		var shadow := smoothstep(-0.75, 0.0, fall)
		_ellipse(canvas, center, radii, Color(INK, 0.37))
		_ellipse(canvas, center, radii * (0.25 + 0.75 * shadow), Color(INK, 0.58))
		_outline(canvas, center, radii, BONE if active else Color(GOLD, 0.87))
		if fall >= -0.67 and fall < -MuseumBoss.EPSILON:
			var offset_y := -470.0 * pow(clampf(-fall / 0.67, 0, 1), 1.4)
			var fossil := _pixel(center + Vector2(0, offset_y))
			_fossil(canvas, fossil, index)
			for streak in 4:
				var start := fossil + Vector2((streak - 1.5) * 8.0, -12 - 9 * streak)
				canvas.draw_line(_pixel(start), _pixel(start - Vector2(-9, 29)), Color(GOLD, 0.64), 4)
		if impact_age >= 0.0 and impact_age < 0.40:
			var strength := 1.0 - impact_age / 0.40
			_ellipse(canvas, center, radii * (1.0 - strength * 0.48), Color(EARTH, strength * 0.52))
			_fragments(canvas, center, impact_age, DUST, 10)
			if impact_age < 0.16:
				_glint(canvas, center, 19.0 * strength, BONE)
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
			frame = int(floorf(elapsed * 9.0)) % 2
			feet.y -= absf(sin(elapsed * 13)) * 4.0
		"warn":
			frame = 1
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
		"recover":
			frame = 2 if battle.move == "stomp" and progress < 0.42 else 0
			feet.y += (16.0 if battle.move == "meteors" else 9.0) * (1.0 - progress)
			tilt = 0.25 * (1.0 - progress)
		"enrage":
			frame = 2
			tilt = -0.21 * sin(progress * PI)
			feet.x += sin(battle.time * 53.0) * 6.0
	_sprite(canvas, feet, frame, boss.facing, tilt, tint)


static func draw_effects(canvas: CanvasItem, battle: MuseumBoss, boss, hero, offset: Vector2) -> void:
	var feet: Vector2 = boss.pos - offset
	var sign_x := float(battle.direction)
	var progress := clampf(battle.time / maxf(battle.duration(), 0.001), 0, 1)
	match battle.phase:
		"warn":
			var arrow_direction := Vector2.DOWN if battle.move in ["stomp", "meteors"] else Vector2(sign_x, 0)
			var marker := feet + Vector2(sign_x * 83.0, -294.0)
			for index in 3:
				_chevron(canvas, marker + arrow_direction * (index * 16 + 5 * progress), arrow_direction,
					BONE if index == int(battle.time * 11) % 3 else GOLD)
			if battle.move == "stomp":
				_fragments(canvas, feet + Vector2(sign_x * 23, -2), battle.time * 0.20, DUST, 10)
			elif battle.move == "meteors":
				_fragments(canvas, feet - Vector2(0, 156), battle.time, BONE, 20)
		"active":
			match battle.move:
				"stomp":
					var front := battle.wave_front()
					if front.has_area():
						var point := front.get_center() - offset
						for index in 3:
							var step := Vector2(-sign_x * 8.0 * index, (index - 1) * 28.0)
							_eruption(canvas, point + step, sign_x, battle.time + index * 0.09)
					if battle.time < 0.24:
						_landing(canvas, feet, sign_x, battle.time)
				"tail":
					for index in 3:
						_arc(canvas, feet + Vector2(0, -38 - 9 * index), sign_x, 155.0 - index * 12.0,
							progress * 1.1 + index * 0.14, Color(BONE if index == 1 else GOLD, 1.0 - progress * 0.55))
					_fragments(canvas, feet, battle.time, GOLD, 15)
				"pounce":
					_fragments(canvas, feet, battle.time, DUST, 16)
		"recover":
			for index in 3:
				var angle := battle.time * 5.0 + index * TAU / 3.0
				_glint(canvas, feet + Vector2(43.0 * cos(angle), -243.0 + sin(angle) * 10.0), 6.0, BONE)
			if battle.move == "stomp" and progress < 0.42:
				_fragments(canvas, feet + Vector2(sign_x * 20.0, 0), battle.time * 0.45, DUST, 8)
		"enrage":
			_fragments(canvas, feet - Vector2(0, 64), battle.time, GOLD, 31)
			for index in 3:
				var center := feet - Vector2(0, 20 * index)
				_arc(canvas, center, 1.0, 57.0 + 126.0 * progress, battle.time + index,
					Color(BONE, 0.82 * (1.0 - progress)))
	_draw_feedback(canvas, battle, hero, offset)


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
		canvas.draw_texture_rect_region(FIGHTERS, Rect2(-90, -166, 180, 180),
			Rect2(362, 0, 362, 362), Color(MINT, strength * 0.48))
		canvas.draw_set_transform(Vector2.ZERO)
		for index in 4:
			var point := ghost + Vector2(-hero.facing * (20 + age * 150 + 10 * index), -35 - 13 * index)
			canvas.draw_line(_pixel(point), _pixel(point + Vector2(hero.facing * 39, -12)), Color(MINT, strength), 4)


static func _sprite(canvas: CanvasItem, feet: Vector2, frame: int, facing: int, tilt: float, tint: Color) -> void:
	var size := ATLAS.get_size() / 4.0
	var crop := Rect2(Vector2(frame * size.x, 0), size)
	canvas.draw_set_transform(_pixel(feet), tilt * facing, Vector2(facing, 1) * 1.16)
	canvas.draw_texture_rect_region(ATLAS, Rect2(-PIVOTS[frame], -228, 240, 240), crop, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func _landing(canvas: CanvasItem, feet: Vector2, direction: float, age: float) -> void:
	var strength := 1.0 - age / 0.24
	var plant := feet + Vector2(direction * 29.0, -2.0)
	for index in 4:
		_eruption(canvas, plant + Vector2(direction * (12 * index - 18), 5.0 - 3.0 * index),
			direction, age + index * 0.045)
	var radius := 19.0 + age * 230.0
	_ellipse(canvas, plant, Vector2(radius, radius * 0.31), Color(GOLD, strength * 0.41))
	_outline(canvas, plant, Vector2(radius, radius * 0.31), Color(BONE, strength))
	for index in 7:
		var away := (index - 3) * (9.0 + age * 96.0)
		var dust := _pixel(plant + Vector2(away, -4 - 2.0 * absf(index - 3)))
		canvas.draw_rect(Rect2(dust, Vector2(11, 6 + 3 * (index % 2))), Color(DUST, strength * 0.68))


static func _eruption(canvas: CanvasItem, point: Vector2, direction: float, age: float) -> void:
	var amount := 0.68 + 0.32 * sin(age * 56.0)
	var spike := PackedVector2Array([
		_pixel(point + Vector2(-direction * 20, 0)),
		_pixel(point + Vector2(-direction * 6, -17.0 * amount)),
		_pixel(point + Vector2(direction * 5, -47.0 * amount)),
		_pixel(point + Vector2(direction * 13, -10.0 * amount)),
		_pixel(point + Vector2(direction * 28, 2)),
	])
	canvas.draw_polyline(spike, Color(INK, 0.83), 13)
	canvas.draw_polyline(spike, EARTH, 9)
	canvas.draw_polyline(spike, BONE, 3)
	_fragments(canvas, point, age, DUST, 10)


static func _fragments(canvas: CanvasItem, point: Vector2, age: float, tint: Color, count: int) -> void:
	for index in count:
		var t := fposmod(age * (1.65 + index % 3 * 0.22) + index * 0.137, 1.0)
		var ray := Vector2.from_angle(index * 2.39996)
		var pixel := 3.0 + float(index % 3) * 2.0
		var center := point + ray * (9.0 + t * (27.0 + index % 4 * 8.0))
		center.y -= sin(t * PI) * (20.0 + index % 4 * 9.0)
		canvas.draw_rect(Rect2(_pixel(center), Vector2(pixel, pixel)), Color(tint, 1.0 - t))


static func _fossil(canvas: CanvasItem, point: Vector2, index: int) -> void:
	var tint := BONE if index % 2 else DUST
	for part: Rect2 in [Rect2(-15, -12, 24, 24), Rect2(-9, -18, 24, 33), Rect2(9, -9, 12, 15)]:
		canvas.draw_rect(Rect2(point + part.position, part.size).grow(3), INK)
		canvas.draw_rect(Rect2(point + part.position, part.size), tint)
	for rib in 3:
		canvas.draw_rect(Rect2(point + Vector2(-6 + 6 * rib, -9 + 3 * rib), Vector2(3, 15)), EARTH)
	canvas.draw_rect(Rect2(point + Vector2(12, -6), Vector2(6, 3)), INK)


static func _ellipse(canvas: CanvasItem, center: Vector2, radii: Vector2, tint: Color) -> void:
	canvas.draw_set_transform(center, 0.0, radii)
	canvas.draw_circle(Vector2.ZERO, 1.0, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func _outline(canvas: CanvasItem, center: Vector2, radii: Vector2, tint: Color) -> void:
	var points := PackedVector2Array()
	for index in 33:
		points.append(center + Vector2.from_angle(index * TAU / 32.0) * radii)
	canvas.draw_polyline(points, Color(INK, 0.89), 8.0)
	canvas.draw_polyline(points, tint, 3.0)


static func _arc(canvas: CanvasItem, center: Vector2, facing: float, radius: float, angle: float, tint: Color) -> void:
	var points := PackedVector2Array()
	for index in 16:
		var theta := -1.4 + angle + index * 2.2 / 15.0
		points.append(_pixel(center + Vector2(facing * radius * cos(theta), radius * 0.36 * sin(theta))))
	canvas.draw_polyline(points, Color(EARTH, tint.a), 9)
	canvas.draw_polyline(points, tint, 4)


static func _chevron(canvas: CanvasItem, point: Vector2, direction: Vector2, tint: Color) -> void:
	var side := direction.orthogonal() * 10.0
	var points := PackedVector2Array([
		_pixel(point - direction * 7.0 + side),
		_pixel(point + direction * 7.0),
		_pixel(point - direction * 7.0 - side),
	])
	canvas.draw_polyline(points, INK, 10)
	canvas.draw_polyline(points, tint, 4)


static func _glint(canvas: CanvasItem, point: Vector2, radius: float, tint: Color) -> void:
	var center := _pixel(point)
	canvas.draw_line(center - Vector2(radius, 0), center + Vector2(radius, 0), tint, 4)
	canvas.draw_line(center - Vector2(0, radius), center + Vector2(0, radius), tint, 4)


static func _pixel(point: Vector2) -> Vector2:
	return (point / PIXEL).round() * PIXEL
