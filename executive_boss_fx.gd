extends RefCounted

const BossMotion = preload("res://boss_motion.gd")
const Ink = preload("res://strike_ink.gd")
const Props = preload("res://boss_props.gd")
const ExecutiveBoss = preload("res://executive_boss.gd")
const ATLAS = preload("res://assets/chiefs0.png")
const HeroView = preload("res://hero_view.gd")
const GroundFx = preload("res://ground_fx.gd")
const INK := Color("1b1728")
const GOLD := Color("ffc66d")
const PEARL := Color("fff5d9")
const ROSE := Color("e9869d")
const VIOLET := Color("894f9d")
const TEAL := Color("218c85")
const MINT := Color("9af4db")


static func draw_floor(canvas: CanvasItem, battle: ExecutiveBoss, offset: Vector2) -> void:
	if battle.phase not in ["warn", "active"]:
		return
	var marks := battle.danger_zones()
	var live := battle.phase == "active"
	match battle.move:
		"shoe":
			GroundFx.lane(canvas, _local(marks[0], offset), GOLD, GroundFx.SWIPE, battle.direction,
				_progress(battle) if live else -1.0)
		"briefcase":
			_briefcase_floor(canvas, battle, _local(marks[0], offset), _local(marks[1], offset))
		"cards":
			for index in marks.size():
				var color: Color = [GOLD, ROSE, PEARL][index]
				var mark := _local(marks[index], offset)
				GroundFx.lane(canvas, mark, Color(color, 0.60) if live else color, GroundFx.RUSH, battle.direction)
				if live:
					var front := _local(battle.card_front(index), offset)
					var age := battle.time - ExecutiveBoss.CARD_SPACING * index
					var progress := clampf(age * ExecutiveBoss.CARD_SPEED / maxf(mark.size.x, 1.0), 0.0, 1.0)
					GroundFx.lane(canvas, front, color.lerp(PEARL, 0.48), GroundFx.RUSH, battle.direction, progress)
		"banknotes":
			_banknote_floor(canvas, battle, _local(marks[0], offset), _local(battle.safe_lane, offset))


static func _briefcase_floor(canvas: CanvasItem, battle: ExecutiveBoss, sweep: Rect2, slam: Rect2) -> void:
	var live := battle.phase == "active"
	var facing := battle.direction
	var swing_age := battle.time / ExecutiveBoss.CASE_SWING if live and battle.time < ExecutiveBoss.CASE_SWING else -1.0
	var slam_age := -1.0
	if live and battle.time >= ExecutiveBoss.CASE_SLAM:
		slam_age = (battle.time - ExecutiveBoss.CASE_SLAM) / (battle.duration() - ExecutiveBoss.CASE_SLAM)
	# These two tells overlap. Let the current strike sit above the other mark.
	if slam_age >= 0.0:
		GroundFx.lane(canvas, sweep, Color(GOLD, 0.42), GroundFx.SWIPE, facing)
		GroundFx.lane(canvas, slam, ROSE.lerp(PEARL, 0.40), GroundFx.IMPACT, facing, slam_age)
	else:
		GroundFx.lane(canvas, slam, Color(ROSE, 0.58), GroundFx.IMPACT, facing)
		GroundFx.lane(canvas, sweep, GOLD if swing_age >= 0.0 else Color(GOLD, 0.82), GroundFx.SWIPE, facing, swing_age)


static func _banknote_floor(canvas: CanvasItem, battle: ExecutiveBoss, mark: Rect2, safe: Rect2) -> void:
	canvas.draw_rect(Rect2(0, 0, 1280, 720), Color(INK, 0.33))
	var burst := -1.0
	if battle.phase == "active":
		for start: float in ExecutiveBoss.BURSTS:
			var age := battle.time - start
			if age + ExecutiveBoss.EPSILON >= 0.0 and age + ExecutiveBoss.EPSILON < ExecutiveBoss.BURST_WINDOW:
				burst = maxf(0.0, age / ExecutiveBoss.BURST_WINDOW)
				break
	var tint := ROSE.lerp(PEARL, 0.30) if burst >= 0.0 else Color(ROSE, 0.86)
	GroundFx.lane(canvas, mark, tint, GroundFx.SPRAY, battle.direction, burst)
	GroundFx.lane(canvas, safe, MINT, GroundFx.REFUGE)


static func draw_chief(canvas: CanvasItem, battle: ExecutiveBoss, boss, offset: Vector2, elapsed: float, hit: bool) -> void:
	var feet: Vector2 = boss.pos - offset
	var weight := _progress(battle)
	var frame := 0
	var tilt := 0.0
	match battle.phase:
		"approach":
			var gait := BossMotion.gait(9, elapsed)
			frame = int(gait > 0.0)
			feet.y -= absf(gait) * 2.0
		"warn", "active":
			var attack_pose := _attack_pose(battle, feet, weight)
			var attack_feet: Vector2 = attack_pose[0]
			frame = attack_pose[1]
			tilt = attack_pose[2]
			feet = attack_feet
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
	_sprite(canvas, feet, frame, boss.facing, tilt, tint,
		battle.phase, weight, elapsed, hit)
	_draw_case(canvas, battle, feet, frame, boss.facing, tilt, tint)


static func _draw_case(canvas: CanvasItem, battle: ExecutiveBoss, feet: Vector2, frame: int,
		facing: int, tilt: float, tint: Color) -> void:
	var angle := _case_angle(battle)
	Props.briefcase(canvas, _case_grip(feet, frame, facing, tilt), (angle + tilt) * facing, facing, tint)


static func _case_grip(feet: Vector2, frame: int, facing: int, tilt: float) -> Vector2:
	var grip: Vector2 = BossMotion.SOCKETS[9][frame]
	return _pixel(feet) + (grip * Vector2(facing, 1)).rotated(tilt * facing)


static func _case_angle(battle: ExecutiveBoss) -> float:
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
	return angle


static func _attack_pose(battle: ExecutiveBoss, feet: Vector2, weight: float) -> Array:
	var frame := 0
	var tilt := 0.0
	match battle.phase:
		"warn":
			match battle.move:
				"shoe":
					frame = int(weight > 0.70)
					feet.x -= battle.direction * weight * 19
					tilt = -0.22 * weight
				"briefcase":
					frame = int(weight < 0.16)
					tilt = -0.14 * weight
				"cards":
					feet.x -= battle.direction * weight * 11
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
	return [feet, frame, tilt]


static func draw_effects(canvas: CanvasItem, battle: ExecutiveBoss, boss, hero, offset: Vector2) -> void:
	var feet: Vector2 = boss.pos - offset
	var direction := float(battle.direction)
	var weight := _progress(battle)
	var before_strike := battle.phase == "warn"
	var striking := battle.phase == "active"
	if before_strike or striking:
		var pose := _attack_pose(battle, feet, weight)
		var posed_feet := _pixel(pose[0])
		var tilt: float = pose[2]
		var axis := Vector2(direction, 1)
		match battle.move:
			"shoe":
				if before_strike:
					Ink.charge(canvas, posed_feet + (Vector2(62, -44) * axis).rotated(tilt * direction),
						weight, VIOLET, PEARL)
				else:
					var shoe := posed_feet + (Vector2(116, -119) * axis).rotated(tilt * direction)
					var power := 1.0 - smoothstep(0.12, 1.0, weight)
					Ink.sweep(canvas, shoe + Vector2(-103, 64) * axis, shoe + Vector2(-3, 71) * axis,
						shoe + Vector2(31, -15) * axis, 41.0, VIOLET, PEARL, power)
					Ink.sweep(canvas, shoe + Vector2(-87, 75) * axis, shoe + Vector2(-5, 95) * axis,
						shoe + Vector2(43, 12) * axis, 18.0, GOLD, PEARL, power * 0.86)
					Ink.burst(canvas, shoe + Vector2(17, -7) * axis, battle.direction, 44.0, VIOLET, PEARL, power)
			"briefcase":
				_case_impact(canvas, battle, offset, _case_grip(posed_feet, pose[1], battle.direction, tilt), tilt)
			"cards":
				if before_strike:
					for index in 3:
						var fan := posed_feet + Vector2((54 + 11 * index) * direction, -113 - index * 8)
						var charge := clampf(weight - index * 0.06, 0.0, 1.0)
						Ink.charge(canvas, fan, charge, ROSE, PEARL)
						Props.item(canvas, Props.Gear.CARD, fan, Vector2(28, 16),
							(index - 1) * 0.32 * direction, battle.direction)
				else:
					_flight(canvas, battle, offset)
			"banknotes":
				var hand := posed_feet + (Vector2(105, -127) * axis).rotated(tilt * direction)
				if before_strike:
					Ink.charge(canvas, hand, weight, TEAL, MINT)
				else:
					var age := battle.time if battle.time < ExecutiveBoss.BURSTS[1] else battle.time - float(ExecutiveBoss.BURSTS[1])
					var power := 1.0 - smoothstep(0.0, ExecutiveBoss.BURST_WINDOW, age)
					Ink.sweep(canvas, hand + Vector2(-8, 5) * axis, hand + Vector2(115, -21) * axis,
						hand + Vector2(79, -126) * axis, 42.0, TEAL, MINT, power)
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


static func _case_impact(canvas: CanvasItem, battle: ExecutiveBoss, offset: Vector2, grip: Vector2, tilt: float) -> void:
	var facing := battle.direction
	var axis := Vector2(facing, 1)
	var angle := _case_angle(battle)
	# Trace the free corner of the case, leaving the handle and painted face readable.
	var edge := grip + (Vector2(28, 53) * axis).rotated((angle + tilt) * facing)
	if battle.phase == "warn":
		Ink.charge(canvas, edge, _progress(battle), ROSE, PEARL)
	elif battle.time < ExecutiveBoss.CASE_SWING:
		var sweep := battle.time / ExecutiveBoss.CASE_SWING
		var power := 1.0 - smoothstep(0.65, 1.0, sweep)
		Ink.sweep(canvas, grip + Vector2(-2, -87) * axis, edge + Vector2(79, -93) * axis,
			edge + Vector2(38, 19) * axis, 48.0, GOLD, PEARL, power)
		Ink.burst(canvas, edge + Vector2(31, 8) * axis, facing, 39.0, GOLD, PEARL, power * 0.88)
	elif battle.time < ExecutiveBoss.CASE_SLAM:
		var lift := smoothstep(ExecutiveBoss.CASE_SWING, ExecutiveBoss.CASE_SLAM, battle.time)
		Ink.charge(canvas, edge, lift, VIOLET, PEARL)
	else:
		var age := battle.time - ExecutiveBoss.CASE_SLAM
		var point := _local(battle.danger_zones()[1], offset).get_center() + Vector2(39 * facing, -10)
		var power := 1.0 - smoothstep(0.035, 0.23, age)
		Ink.sweep(canvas, edge + Vector2(37, -39) * axis, edge + Vector2(27, 63) * axis,
			point, 54.0, ROSE, PEARL, power)
		Ink.burst(canvas, point, facing, 64.0, VIOLET, PEARL, power)
		_chips(canvas, point, age, ROSE, 22)


static func _flight(canvas: CanvasItem, battle: ExecutiveBoss, offset: Vector2) -> void:
	for index in battle.danger_zones().size():
		var front := battle.card_front(index)
		if not front.has_area():
			continue
		var center := front.get_center() - offset - Vector2(0, 76)
		var facing := battle.direction
		var axis := Vector2(facing, 1)
		var hue: Color = [GOLD, ROSE, VIOLET][index]
		var age := battle.time - ExecutiveBoss.CARD_SPACING * index
		var length := minf(106.0, 28.0 + age * ExecutiveBoss.CARD_SPEED)
		Ink.sweep(canvas, center + Vector2(-length, 13) * axis, center + Vector2(-length * 0.48, -14) * axis,
			center + Vector2(12, 0) * axis, 17.0, hue, PEARL, 0.96)
		Ink.sweep(canvas, center + Vector2(-length * 0.78, 9) * axis, center + Vector2(-length * 0.38, 21) * axis,
			center + Vector2(4, 8) * axis, 8.0, hue, PEARL, 0.76)
		var angle := facing * (-0.12 + sin(battle.time * 21.0) * 0.33)
		Props.item(canvas, Props.Gear.CARD, center, Vector2(34, 20), angle, facing)


static func _rain(canvas: CanvasItem, battle: ExecutiveBoss, offset: Vector2) -> void:
	var zone := _local(battle.danger_zones()[0], offset)
	var safe := _local(battle.safe_lane, offset)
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
			canvas.draw_set_transform(_pixel(shadow), 0.0, Vector2(6.5 + 5.5 * (1.0 + fall), 2.5))
			canvas.draw_circle(Vector2.ZERO, 1.0, Color(INK, 0.60))
			canvas.draw_set_transform(Vector2.ZERO)
			# Fade the long streak before the note crosses the mint refuge.
			var trail := 0.86 * (1.0 - smoothstep(safe.position.y - 49, safe.position.y - 10, center.y))
			Ink.sweep(canvas, center - Vector2(15, 72 + (index % 3) * 14), center - Vector2(2, 30),
				center + Vector2(3, 6), 15.0, TEAL if index % 2 else VIOLET, MINT, trail)
			Props.item(canvas, Props.Gear.BANKNOTE, center, Vector2(29, 17),
				sin(index + fall * 13) * 0.67, 1, Color(Color.WHITE, 0.91))
		elif fall >= 0.0 and fall < 0.20:
			var width := minf(24.0, minf(y - zone.position.y, zone.end.y - y) * 0.78)
			Ink.burst(canvas, shadow, battle.direction, width, TEAL, MINT, 1.0 - fall / 0.20)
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
		HeroView.draw_afterimage(canvas, Color(MINT, power * 0.57))
		canvas.draw_set_transform(Vector2.ZERO)
		for index in 4:
			var point := ghost + Vector2(-facing * (47 - 19 * power), -35 - index * 17)
			canvas.draw_line(_pixel(point), _pixel(point + Vector2(-35 * facing, 8)), Color(MINT, power), 4)


static func _sprite(canvas: CanvasItem, feet: Vector2, frame: int, facing: int, tilt: float, tint: Color,
		phase := "", progress := 0.0, elapsed := 0.0, hit := false) -> void:
	var size := ATLAS.get_size() / 4.0
	var pivot: float = [120.0, 120.0, 106.0, 91.0][frame]
	canvas.draw_set_transform(_pixel(feet), tilt * facing, Vector2(facing, 1))
	var crop := Rect2(Vector2(frame, 1) * size, size)
	BossMotion.draw(canvas, ATLAS, Rect2(-pivot, -225, 240, 240), crop, tint,
		phase, progress, elapsed, 9, hit, frame)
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
