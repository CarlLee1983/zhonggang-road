extends RefCounted

const Props = preload("res://boss_props.gd")
const ExecutiveBoss = preload("res://executive_boss.gd")
const ATLAS = preload("res://assets/chiefs0.png")
const FIGHTERS = preload("res://assets/fighters.png")
const INK := Color("1b1728")
const GOLD := Color("ffc66d")
const PEARL := Color("fff5d9")
const ROSE := Color("e9869d")
const MINT := Color("9af4db")


static func draw_floor(canvas: CanvasItem, battle: ExecutiveBoss, offset: Vector2) -> void:
	if battle.phase not in ["warn", "active"]:
		return
	var marks := battle.danger_zones()
	if battle.move == "banknotes":
		_banknote_floor(canvas, battle, _local(marks[0], offset), _local(battle.safe_lane, offset))
		return

	var live := battle.phase == "active"
	for index in marks.size():
		var mark := _local(marks[index], offset)
		if not mark.has_area():
			continue
		var color: Color = [GOLD, ROSE, PEARL][index]
		match battle.move:
			"briefcase":
				var strike := battle.time < ExecutiveBoss.CASE_SWING if index == 0 else battle.time >= ExecutiveBoss.CASE_SLAM
				_lane(canvas, mark, battle.direction, color, battle.time, live and strike, index == 1)
			"cards":
				_lane(canvas, mark, battle.direction, color, battle.time, false, false)
				if live:
					var front := _local(battle.card_front(index), offset)
					if front.has_area():
						canvas.draw_rect(front, Color(color, 0.73))
			_:
				_lane(canvas, mark, battle.direction, color, battle.time, live, false)


static func _lane(canvas: CanvasItem, mark: Rect2, facing: int, color: Color, time: float, lit: bool, slam: bool) -> void:
	canvas.draw_rect(mark, Color(INK, 0.55 if lit else 0.37))
	if lit:
		canvas.draw_rect(mark, Color(color, 0.29))
	for x in range(ceili(mark.position.x), ceili(mark.end.x), 18):
		var width := minf(11.0, mark.end.x - x)
		canvas.draw_rect(Rect2(x, mark.position.y, width, 2), Color(color, 0.86))
		canvas.draw_rect(Rect2(x, mark.end.y - 2, width, 2), Color(color, 0.86))
	if slam:
		var pulse := 0.34 + 0.23 * sin(time * 16.0)
		canvas.draw_rect(mark.grow(-minf(9.0, mark.size.y / 4.0)), Color(color, pulse))
	else:
		for index in range(ceili(mark.size.x / 31.0)):
			var travel := fposmod(index * 31.0 + time * 165.0 * facing, mark.size.x)
			var dash := Rect2(mark.position.x + travel, mark.get_center().y - 2, 12, 4).intersection(mark)
			canvas.draw_rect(dash, Color(color, 0.62))


static func _banknote_floor(canvas: CanvasItem, battle: ExecutiveBoss, mark: Rect2, safe: Rect2) -> void:
	canvas.draw_rect(Rect2(0, 0, 1280, 720), Color(INK, 0.33))
	var burst := false
	if battle.phase == "active":
		for start: float in ExecutiveBoss.BURSTS:
			var age := battle.time - start
			burst = burst or (age >= 0.0 and age < ExecutiveBoss.BURST_WINDOW)
	canvas.draw_rect(mark, Color(ROSE, 0.22 if burst else 0.10))
	canvas.draw_rect(safe, Color(MINT, 0.21))
	var boundary_y := safe.end.y - 3.0 if safe.get_center().y < mark.get_center().y else safe.position.y
	canvas.draw_rect(Rect2(safe.position.x, boundary_y, safe.size.x, 3), MINT)
	for y in range(ceili(mark.position.y + 12), floori(mark.end.y - 6), 21):
		for x in range(ceili(mark.position.x + 10), floori(mark.end.x - 12), 27):
			var shade := 0.24 + 0.38 * absf(sin(battle.time * 6 + x * 0.019 + y))
			canvas.draw_rect(Rect2(x + (y % 2) * 7, y, 12, 4), Color(PEARL if burst else ROSE, shade))


static func draw_chief(canvas: CanvasItem, battle: ExecutiveBoss, boss, offset: Vector2, elapsed: float, hit: bool) -> void:
	var feet: Vector2 = boss.pos - offset
	var weight := _progress(battle)
	var frame := 0
	var tilt := 0.0
	match battle.phase:
		"approach":
			frame = int(elapsed * 12) % 2
			feet.y -= absf(sin(elapsed * 17.0)) * 3
		"warn":
			match battle.move:
				"shoe":
					frame = 1
					feet.x -= boss.facing * weight * 19
					tilt = -0.22 * weight
				"briefcase":
					frame = 1
					tilt = -0.14 * weight
				"cards":
					feet.x -= boss.facing * weight * 11
					tilt = -0.10 * weight
				"banknotes":
					frame = 2
					tilt = -0.17
					feet.y -= sin(weight * PI) * 14
		"active":
			match battle.move:
				"shoe":
					frame = 3
					tilt = -0.10 + weight * 0.12
				"briefcase":
					frame = 2
					tilt = -0.13 if battle.time > ExecutiveBoss.CASE_SWING and battle.time < ExecutiveBoss.CASE_SLAM else 0.18
					if battle.time >= ExecutiveBoss.CASE_SLAM:
						var impact := smoothstep(0.0, 0.10, battle.time - ExecutiveBoss.CASE_SLAM)
						feet.y += 18.0 * (1.0 - impact)
						tilt += 0.34 * (1.0 - impact)
				"cards":
					frame = 2 if weight < 0.54 else 0
				"banknotes":
					frame = 2
					feet.y -= absf(sin(battle.time * 7.0)) * 11
		"recover":
			tilt = 0.23 * (1.0 - weight)
			feet.y += (13 if battle.move in ["briefcase", "banknotes"] else 6) * (1.0 - weight)
		"enrage":
			frame = 2
			feet.x += sin(battle.time * 57.0) * 7
			tilt = -0.16 * sin(weight * PI)
	var tint := Color("ffe0c1") if battle.enraged else Color.WHITE
	if hit:
		tint = Color(1.42, 0.68, 0.6)
	_sprite(canvas, feet, frame, boss.facing, tilt, tint)
	_draw_case(canvas, battle, feet, frame, boss.facing, tilt, tint)


static func _draw_case(canvas: CanvasItem, battle: ExecutiveBoss, feet: Vector2, frame: int,
		facing: int, tilt: float, tint: Color) -> void:
	var hands := [Vector2(42, -112), Vector2(41, -111), Vector2(88, -122), Vector2(56, -135)]
	var grip: Vector2 = hands[frame]
	var angle := 0.06
	if battle.move == "briefcase":
		match battle.phase:
			"warn":
				angle = lerpf(0.06, -2.36, smoothstep(0.0, 1.0, _progress(battle)))
			"active":
				if battle.time < ExecutiveBoss.CASE_SWING:
					var sweep := battle.time / ExecutiveBoss.CASE_SWING
					angle = lerpf(-2.36, -0.63, sweep)
				elif battle.time < ExecutiveBoss.CASE_SLAM:
					var lift := smoothstep(ExecutiveBoss.CASE_SWING, ExecutiveBoss.CASE_SLAM, battle.time)
					angle = lerpf(-0.63, -2.72, lift)
				else:
					var slam := smoothstep(ExecutiveBoss.CASE_SLAM, ExecutiveBoss.CASE_SLAM + 0.07, battle.time)
					angle = lerpf(-2.72, -0.22, slam)
			"recover":
				angle = lerpf(-0.22, 0.06, _progress(battle))
	var attached := _pixel(feet) + (grip * Vector2(facing, 1)).rotated(tilt * facing)
	Props.briefcase(canvas, attached, (angle + tilt) * facing, facing, tint)


static func draw_effects(canvas: CanvasItem, battle: ExecutiveBoss, boss, hero, offset: Vector2) -> void:
	var feet: Vector2 = boss.pos - offset
	var direction := float(battle.direction)
	var weight := _progress(battle)
	var before_strike := battle.phase == "warn"
	var striking := battle.phase == "active"
	if before_strike or striking:
		match battle.move:
			"shoe":
				if before_strike:
					_spark(canvas, feet + Vector2(-32 * direction, -21), 6 + weight * 10, PEARL)
					_chips(canvas, feet, battle.time, GOLD, 8)
				else:
					_slash(canvas, feet + Vector2(0, -38), direction, 125.0, weight, GOLD)
					_chips(canvas, feet + Vector2(52 * direction, -31), battle.time, GOLD, 12)
			"briefcase":
				_case_impact(canvas, battle, offset, direction)
			"cards":
				if before_strike:
					for index in 3:
						var fan := feet + Vector2((54 + 11 * index) * direction, -113 - index * 8)
						_card(canvas, fan, (index - 1) * 0.32, PEARL, 1.0)
				else:
					_flight(canvas, battle, offset)
			"banknotes":
				_rain(canvas, battle, offset)
	elif battle.phase == "recover":
		for index in 3:
			var angle := battle.time * 5.1 + index * TAU / 3.0
			_spark(canvas, feet + Vector2(cos(angle) * 36, -223 + sin(angle) * 10), 7 + 3 * sin(angle), PEARL)
		if battle.move in ["briefcase", "banknotes"]:
			for index in 3:
				var rise := fmod(battle.time * 31 + index * 8, 29.0)
				_block(canvas, feet + Vector2((22 + index * 10) * direction, -150 - rise), Vector2(6, 4), Color(PEARL, 1.0 - rise / 29.0))
	elif battle.phase == "enrage":
		_chips(canvas, feet + Vector2(0, -96), battle.time, ROSE, 30)
		for index in 3:
			var radius := 47 + weight * (116 + index * 13)
			_slash(canvas, feet + Vector2(0, -35 - index * 26), -1.0 if index % 2 else 1.0, radius, weight, GOLD)
		_spark(canvas, feet + Vector2(30 * direction, -174), 13 + sin(weight * PI) * 23, PEARL)
	_feedback(canvas, battle, hero, offset)


static func _case_impact(canvas: CanvasItem, battle: ExecutiveBoss, offset: Vector2, direction: float) -> void:
	if battle.phase != "active":
		return
	if battle.time < ExecutiveBoss.CASE_SWING:
		var sweep := battle.time / ExecutiveBoss.CASE_SWING
		_slash(canvas, battle.origin - offset + Vector2(0, -72), direction, 211, sweep, GOLD)
	elif battle.time >= ExecutiveBoss.CASE_SLAM:
		var age := battle.time - ExecutiveBoss.CASE_SLAM
		var mark := battle.danger_zones()[1]
		var center := _local(mark, offset).get_center() + Vector2(31 * direction, 0)
		_spark(canvas, center, 43 * maxf(0.0, 1.0 - age / 0.24), PEARL)
		_chips(canvas, center, age, ROSE, 22)


static func _flight(canvas: CanvasItem, battle: ExecutiveBoss, offset: Vector2) -> void:
	for index in battle.danger_zones().size():
		var front := battle.card_front(index)
		if not front.has_area():
			continue
		var center := front.get_center() - offset - Vector2(0, 76)
		var direction := float(battle.direction)
		for index_trail in range(3, 0, -1):
			var trail := center - Vector2(direction * index_trail * 17.0, -index_trail * 2)
			_block(canvas, trail, Vector2(22, 3), Color(GOLD, 0.68 - index_trail * 0.15))
		_card(canvas, center, direction * (-0.12 + sin(battle.time * 21.0) * 0.33), PEARL, 1.0)


static func _rain(canvas: CanvasItem, battle: ExecutiveBoss, offset: Vector2) -> void:
	var zone := _local(battle.danger_zones()[0], offset)
	var due := battle.time - battle.duration()
	if battle.phase == "active":
		due = battle.time - (ExecutiveBoss.BURSTS[1] if battle.time > 0.32 else ExecutiveBoss.BURSTS[0])
	for index in 27:
		var x := zone.position.x + 15 + fposmod(index * 141.71, zone.size.x - 30)
		var y := zone.position.y + 8 + fposmod(index * 39.31, zone.size.y - 16)
		var shadow := Vector2(x, y)
		var fall_time := 0.46 + (index % 4) * 0.023
		var fall := due
		if fall > -fall_time and fall < 0.0:
			var lift := 690.0 * pow(-fall / fall_time, 1.27)
			var center := shadow - Vector2(lift * 0.10, lift)
			_block(canvas, shadow, Vector2(13 + 11 * (1.0 + fall), 5), Color(INK, 0.60))
			_card(canvas, center, sin(index + fall * 13) * 0.67, MINT, 0.91)
			_block(canvas, center - Vector2(3, 19), Vector2(3, 15), Color(PEARL, 0.38))
		elif fall >= 0.0 and fall < 0.20:
			_spark(canvas, shadow, 15.0 * (1.0 - fall / 0.20), PEARL)
			_chips(canvas, shadow, fall, MINT, 4)


static func _feedback(canvas: CanvasItem, battle: ExecutiveBoss, hero, offset: Vector2) -> void:
	if battle.result_time <= 0.0:
		return
	var center := battle.result_pos - offset
	if battle.result == "hit":
		var power := battle.result_time / ExecutiveBoss.FEEDBACK_TIME
		var point := center - Vector2(0, 87)
		_spark(canvas, point, 41 * power, PEARL)
		_chips(canvas, point, ExecutiveBoss.FEEDBACK_TIME - battle.result_time, GOLD, 15)
	else:
		var power := battle.result_time / ExecutiveBoss.DODGE_FEEDBACK_TIME
		var facing: int = hero.facing
		var ghost := center - Vector2(facing * 17, hero.height)
		canvas.draw_set_transform(_pixel(ghost), 0.0, Vector2(facing, 1))
		canvas.draw_texture_rect_region(FIGHTERS, Rect2(-90, -166, 180, 180), Rect2(362, 0, 362, 362), Color(MINT, power * 0.57))
		canvas.draw_set_transform(Vector2.ZERO)
		for index in 4:
			var point := ghost + Vector2(-facing * (47 - 19 * power), -35 - index * 17)
			canvas.draw_line(_pixel(point), _pixel(point + Vector2(-35 * facing, 8)), Color(MINT, power), 4)


static func _sprite(canvas: CanvasItem, feet: Vector2, frame: int, facing: int, tilt: float, tint: Color) -> void:
	var size := ATLAS.get_size() / 4.0
	var pivot: float = [120.0, 120.0, 106.0, 91.0][frame]
	canvas.draw_set_transform(_pixel(feet), tilt * facing, Vector2(facing, 1))
	canvas.draw_texture_rect_region(ATLAS, Rect2(-pivot, -225, 240, 240), Rect2(Vector2(frame, 1) * size, size), tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func _card(canvas: CanvasItem, center: Vector2, angle: float, color: Color, opacity: float) -> void:
	canvas.draw_set_transform(_pixel(center), angle)
	canvas.draw_rect(Rect2(-14, -8, 28, 16), Color(INK, opacity))
	canvas.draw_rect(Rect2(-12, -6, 24, 12), Color(color, opacity))
	canvas.draw_rect(Rect2(-9, -3, 6, 6), Color(INK, opacity * 0.78))
	canvas.draw_rect(Rect2(1, -3, 8, 2), Color(INK, opacity * 0.52))
	canvas.draw_rect(Rect2(1, 1, 6, 2), Color(INK, opacity * 0.52))
	canvas.draw_set_transform(Vector2.ZERO)


static func _slash(canvas: CanvasItem, center: Vector2, direction: float, radius: float, weight: float, color: Color) -> void:
	for layer in 3:
		var arc := PackedVector2Array()
		for index in 9:
			var angle := -0.9 + index * 0.17 + weight * 0.5
			var r := radius - layer * 8.0
			arc.append(_pixel(center + Vector2(direction * cos(angle) * r, sin(angle) * r * 0.46)))
		var tint := PEARL if layer == 1 else color
		canvas.draw_polyline(arc, Color(tint, (1.0 - weight * 0.78) * (1.0 - layer * 0.16)), 9.0 - layer * 2.0)


static func _spark(canvas: CanvasItem, point: Vector2, radius: float, color: Color) -> void:
	var center := _pixel(point)
	canvas.draw_rect(Rect2(center - Vector2(radius, 2), Vector2(2 * radius, 4)), color)
	canvas.draw_rect(Rect2(center - Vector2(2, radius), Vector2(4, 2 * radius)), color)
	_block(canvas, center, Vector2(10, 10), color)


static func _chips(canvas: CanvasItem, center: Vector2, age: float, color: Color, count: int) -> void:
	var life := 1.0 - clampf(age * 1.5, 0.0, 1.0)
	for index in count:
		var angle := index * 2.39996
		var radius := (22.0 + index % 5 * 13.0) * (0.45 + age)
		var point := center + Vector2(cos(angle) * radius, sin(angle) * radius * 0.64 - age * 28.0)
		var size := 3.0 + index % 3 * 2.0
		_block(canvas, point, Vector2(size, size * 0.66), Color(color, life * (0.49 + index % 3 * 0.19)))


static func _block(canvas: CanvasItem, center: Vector2, size: Vector2, color: Color) -> void:
	canvas.draw_rect(Rect2(_pixel(center - size * 0.5), size), color)


static func _pixel(point: Vector2) -> Vector2:
	return point.snapped(Vector2(2, 2))


static func _local(rect: Rect2, offset: Vector2) -> Rect2:
	return Rect2(rect.position - offset, rect.size)


static func _progress(battle: ExecutiveBoss) -> float:
	return clampf(battle.time / maxf(battle.duration(), 0.001), 0.0, 1.0)
