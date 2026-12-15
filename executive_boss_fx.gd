extends RefCounted

const NightView = preload("res://night_view.gd")
const BossVfx = preload("res://boss_vfx.gd")
const FX_SHEET = preload("res://assets/fx/executive_vfx.png")
const Props = preload("res://boss_props.gd")
const ExecutiveBoss = preload("res://executive_boss.gd")
const HeroView = preload("res://hero_view.gd")
const GroundFx = preload("res://ground_fx.gd")
const INK := Color("1b1728")
const GOLD := Color("ffc66d")
const PEARL := Color("fff5d9")
const ROSE := Color("e9869d")
const VIOLET := Color("894f9d")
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


static func draw_son_at_sideline(canvas: CanvasItem, offset: Vector2) -> void:
	var feet := Vector2(1120, 500) - offset
	canvas.draw_set_transform(feet, 0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 55, Color("15112688"))
	canvas.draw_set_transform(Vector2.ZERO)
	NightView.draw(canvas, feet, -1, 2, 7)


static func draw_chief(canvas: CanvasItem, battle: ExecutiveBoss, boss, offset: Vector2, elapsed: float, hit: bool) -> void:
	var feet: Vector2 = boss.pos - offset
	var frame := 0
	var tint := Color("ffe0c1") if battle.enraged else Color.WHITE
	if hit:
		tint = Color(1.42, 0.68, 0.6)
		frame = 6 if battle.father else 5
	elif battle.phase == "approach":
		if boss.pose == "walk" and elapsed > 0.0:
			frame = int(elapsed * 5.0) % 2
	elif battle.father:
		frame = _father_frame(battle)
	elif battle.phase == "call":
		frame = 6 if battle.time < 0.39 else 7
	elif battle.phase == "recover":
		frame = 5 if battle.time < 0.23 else 0
	else:
		frame = 4 if battle.phase == "active" else (3 if battle.time >= 0.26 else 2)
		feet += _kick_offset(battle)
	NightView.draw(canvas, feet, boss.facing, 3 if battle.father else 2, frame, tint)


static func _kick_offset(battle: ExecutiveBoss) -> Vector2:
	# The locked kick reaches 128 px. The outstretched shoe already covers 105.
	if battle.phase == "active":
		return Vector2(23 * battle.direction, -38)
	if battle.time >= 0.26:
		return Vector2(10 * battle.direction, -24)
	return Vector2.ZERO


static func _father_frame(battle: ExecutiveBoss) -> int:
	match battle.phase:
		"warn", "enrage":
			if battle.move == "cards" and battle.phase == "warn":
				return 2
			return 2 if _progress(battle) < 0.38 else 3
		"active":
			if battle.move == "briefcase":
				if battle.time < ExecutiveBoss.CASE_SWING:
					return 4
				return 3 if battle.time < ExecutiveBoss.CASE_SLAM else 4
			if battle.move == "banknotes":
				return 3
		"recover":
			if battle.move == "briefcase" and battle.time < 0.37:
				return 5
			if _progress(battle) < 0.72:
				return 2
	return 0


static func draw_effects(canvas: CanvasItem, battle: ExecutiveBoss, boss, hero, offset: Vector2) -> void:
	var feet: Vector2 = boss.pos - offset
	var facing := battle.direction
	var axis := Vector2(facing, 1)
	var weight := _progress(battle)
	if battle.phase in ["warn", "active"]:
		match battle.move:
			"shoe":
				var lifted := feet + _kick_offset(battle)
				if battle.phase == "warn":
					_charge(canvas, lifted + Vector2(54, -58) * axis, weight, facing)
				else:
					var arc := lifted + Vector2(78, -89) * axis
					BossVfx.draw(canvas, FX_SHEET, arc, mini(2, int(weight * 3)), facing)
			"briefcase":
				_blueprint_effect(canvas, battle, offset, feet)
			"cards":
				if battle.phase == "warn":
					_charge(canvas, feet + Vector2(72, -70) * axis, weight, facing)
					for index in 3:
						var fan := feet + Vector2(62 + 11 * index, -62 - index * 8) * axis
						Props.item(canvas, Props.Gear.CARD, fan, Vector2(28, 16), (index - 1) * 0.32 * facing, facing)
				else:
					_flight(canvas, battle, offset)
			"banknotes":
				var hand := feet + (Vector2(-59, -50) if _father_frame(battle) == 2 else Vector2(54, -180)) * axis
				if battle.phase == "warn":
					_charge(canvas, hand, weight, facing)
				elif battle.time < ExecutiveBoss.BURST_WINDOW or battle.time >= ExecutiveBoss.BURSTS[1]:
					BossVfx.draw(canvas, FX_SHEET, hand, 15, facing)
				else:
					_charge(canvas, hand, battle.time / ExecutiveBoss.BURSTS[1], facing)
				_rain(canvas, battle, offset)
	elif battle.phase == "recover":
		for index in 3:
			var angle := battle.time * 5.1 + index * TAU / 3.0
			var star := feet + Vector2(cos(angle) * 36, -223 + sin(angle) * 10)
			BossVfx.draw(canvas, FX_SHEET, star, 14, facing)
	elif battle.phase == "enrage":
		BossVfx.draw(canvas, FX_SHEET, feet - Vector2(0, 84), 12 + int(battle.time * 10) % 2, facing)
		_charge(canvas, feet + Vector2(30, -174) * axis, weight, facing)
	_feedback(canvas, battle, hero, offset)


static func _charge(canvas: CanvasItem, center: Vector2, weight: float, facing: int) -> void:
	BossVfx.draw(canvas, FX_SHEET, center, 10 if weight < 0.62 else 11, facing)


static func _blueprint_effect(canvas: CanvasItem, battle: ExecutiveBoss, offset: Vector2, feet: Vector2) -> void:
	var facing := battle.direction
	var axis := Vector2(facing, 1)
	var edge := feet + (Vector2(-59, -50) if _father_frame(battle) == 2 else Vector2(54, -180)) * axis
	if battle.phase == "warn":
		_charge(canvas, edge, _progress(battle), facing)
	elif battle.time < ExecutiveBoss.CASE_SWING:
		var early := battle.time < ExecutiveBoss.CASE_SWING * 0.5
		var arc := feet + (Vector2(94, -94) if early else Vector2(104, -43)) * axis
		BossVfx.draw(canvas, FX_SHEET, arc, 3 if early else 4, facing)
	elif battle.time < ExecutiveBoss.CASE_SLAM:
		_charge(canvas, edge, smoothstep(ExecutiveBoss.CASE_SWING, ExecutiveBoss.CASE_SLAM, battle.time), facing)
	else:
		var point := _local(battle.danger_zones()[1], offset).get_center()
		var early := battle.time < (ExecutiveBoss.CASE_SLAM + battle.duration()) * 0.5
		BossVfx.draw(canvas, FX_SHEET, point - Vector2(0, 58), 5 if early else 6, facing)


static func _flight(canvas: CanvasItem, battle: ExecutiveBoss, offset: Vector2) -> void:
	for index in battle.danger_zones().size():
		var front := battle.card_front(index)
		if not front.has_area():
			continue
		var center := front.get_center() - offset - Vector2(0, 76)
		var facing := battle.direction
		var age := battle.time - ExecutiveBoss.CARD_SPACING * index
		var length := clampf((28.0 + age * ExecutiveBoss.CARD_SPEED) / 120.0, 0.25, 1.0)
		var hue: Color = [Color.WHITE, ROSE, Color("d5a0ff")][index]
		BossVfx.draw(canvas, FX_SHEET, center, 7, facing, 0.0, Vector2(length, 1), hue)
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
			var shade := Vector2(0.75 + fall * 0.66, 0.18)
			BossVfx.draw(canvas, FX_SHEET, shadow, 14, 1, 0.0, shade, INK)
			# Keep the falling streak clear of the mint refuge.
			if not safe.intersects(Rect2(center - Vector2(30, 86), Vector2(50, 90))):
				BossVfx.draw(canvas, FX_SHEET, center, 8, 1)
			Props.item(canvas, Props.Gear.BANKNOTE, center, Vector2(29, 17),
				sin(index + fall * 13) * 0.67, 1, Color(Color.WHITE, 0.91))
		elif fall >= 0.0 and fall < 0.20:
			var height := minf(1.0, minf(y - zone.position.y, zone.end.y - y) / 26.0)
			BossVfx.draw(canvas, FX_SHEET, shadow, 9, battle.direction, 0.0, Vector2(1, height))


static func _feedback(canvas: CanvasItem, battle: ExecutiveBoss, hero, offset: Vector2) -> void:
	if battle.result_time <= 0.0:
		return
	var center := battle.result_pos - offset
	if battle.result == "hit":
		var power := battle.result_time / ExecutiveBoss.FEEDBACK_TIME
		var point := center - Vector2(0, 87)
		BossVfx.draw(canvas, FX_SHEET, point, 15 if power > 0.4 else 14, battle.direction)
	else:
		var power := battle.result_time / ExecutiveBoss.DODGE_FEEDBACK_TIME
		var facing: int = hero.facing
		var ghost := center - Vector2(facing * 17, hero.height)
		canvas.draw_set_transform(_pixel(ghost), 0.0, Vector2(facing, 1))
		HeroView.draw_afterimage(canvas, Color(MINT, power * 0.57))
		canvas.draw_set_transform(Vector2.ZERO)
		BossVfx.draw(canvas, FX_SHEET, ghost - Vector2(0, 57), 7, facing, -0.16, Vector2.ONE, MINT)


static func _pixel(point: Vector2) -> Vector2:
	return point.snapped(Vector2(2, 2))


static func _local(rect: Rect2, offset: Vector2) -> Rect2:
	return Rect2(rect.position - offset, rect.size)


static func _progress(battle: ExecutiveBoss) -> float:
	return clampf(battle.time / maxf(battle.duration(), 0.001), 0.0, 1.0)
