extends RefCounted

const BossView = preload("res://boss_view.gd")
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


static func draw_chief(canvas: CanvasItem, battle: ExecutiveBoss, boss, offset: Vector2, elapsed: float, hit: bool) -> void:
	var feet: Vector2 = boss.pos - offset
	var weight := _progress(battle)
	var frame := BossView.IDLE_A
	var tilt := 0.0
	match battle.phase:
		"approach":
			frame = BossView.idle_frame(elapsed) if boss.pose == "idle" else BossView.walk_frame(9, elapsed)
		"warn", "active":
			var attack_pose := _attack_pose(battle, feet, weight)
			var attack_feet: Vector2 = attack_pose[0]
			frame = attack_pose[1]
			tilt = attack_pose[2]
			feet = attack_feet
		"recover":
			frame = BossView.RECOVER if weight < 0.72 else BossView.IDLE_B
			tilt = 0.12 * (1.0 - weight)
		"enrage":
			frame = BossView.WINDUP_B if weight < 0.35 else BossView.STRIKE_B
			feet.x += sin(battle.time * 57.0) * 7
			tilt = -0.16 * sin(weight * PI)
	var tint := Color("ffe0c1") if battle.enraged else Color.WHITE
	if hit:
		tint = Color(1.42, 0.68, 0.6)
		frame = BossView.HURT
	BossView.draw(canvas, 9, feet, frame, boss.facing, tilt, tint)
	_draw_case(canvas, battle, feet, frame, boss.facing, tilt, tint)


static func _draw_case(canvas: CanvasItem, battle: ExecutiveBoss, feet: Vector2, frame: int,
		facing: int, tilt: float, tint: Color) -> void:
	var angle := _case_angle(battle)
	Props.briefcase(canvas, _case_grip(feet, frame, facing, tilt), (angle + tilt) * facing, facing, tint)


static func _case_grip(feet: Vector2, frame: int, facing: int, tilt: float) -> Vector2:
	return BossView.socket(9, frame, feet, facing, tilt)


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
				angle = lerpf(-0.68, 0.06, smoothstep(0.72, 1.0, _progress(battle)))
	return angle


static func _attack_pose(battle: ExecutiveBoss, feet: Vector2, weight: float) -> Array:
	var frame := BossView.IDLE_A
	var tilt := 0.0
	match battle.phase:
		"warn":
			frame = BossView.WINDUP_A if weight < 0.55 else BossView.WINDUP_B
			match battle.move:
				"shoe":
					feet.x -= battle.direction * weight * 19
					tilt = -0.22 * weight
				"briefcase":
					tilt = -0.14 * weight
				"cards":
					feet.x -= battle.direction * weight * 11
					tilt = -0.10 * weight
				"banknotes":
					tilt = -0.17
					feet.y -= sin(weight * PI) * 14
		"active":
			frame = BossView.STRIKE_B
			match battle.move:
				"shoe":
					frame = BossView.STRIKE_A
					tilt = -0.10 + weight * 0.12
				"briefcase":
					tilt = -0.13 if battle.time > ExecutiveBoss.CASE_SWING and battle.time < ExecutiveBoss.CASE_SLAM else 0.18
					if battle.time >= ExecutiveBoss.CASE_SLAM:
						var impact := smoothstep(0.0, 0.10, battle.time - ExecutiveBoss.CASE_SLAM)
						feet.y += 18.0 * (1.0 - impact)
						tilt += 0.34 * (1.0 - impact)
				"cards":
					frame = BossView.STRIKE_B if weight < 0.54 else BossView.IDLE_B
				"banknotes":
					feet.y -= absf(sin(battle.time * 7.0)) * 11
	return [feet, frame, tilt]


static func draw_effects(canvas: CanvasItem, battle: ExecutiveBoss, boss, hero, offset: Vector2) -> void:
	var feet: Vector2 = boss.pos - offset
	var facing := battle.direction
	var axis := Vector2(facing, 1)
	var weight := _progress(battle)
	if battle.phase in ["warn", "active"]:
		var pose := _attack_pose(battle, feet, weight)
		var posed_feet := _pixel(pose[0])
		var tilt: float = pose[2]
		match battle.move:
			"shoe":
				if battle.phase == "warn":
					_charge(canvas, posed_feet + Vector2(62, -44) * axis, weight, facing)
				else:
					var arc := posed_feet + Vector2(60, -84) * axis
					BossVfx.draw(canvas, FX_SHEET, arc, mini(2, int(weight * 3)), facing)
			"briefcase":
				_case_impact(canvas, battle, offset, _case_grip(posed_feet, pose[1], facing, tilt), tilt)
			"cards":
				if battle.phase == "warn":
					_charge(canvas, posed_feet + Vector2(65, -121) * axis, weight, facing)
					for index in 3:
						var fan := posed_feet + Vector2(54 + 11 * index, -113 - index * 8) * axis
						Props.item(canvas, Props.Gear.CARD, fan, Vector2(28, 16), (index - 1) * 0.32 * facing, facing)
				else:
					_flight(canvas, battle, offset)
			"banknotes":
				var hand := posed_feet + (Vector2(105, -127) * axis).rotated(tilt * facing)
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


static func _case_impact(canvas: CanvasItem, battle: ExecutiveBoss, offset: Vector2, grip: Vector2, tilt: float) -> void:
	var facing := battle.direction
	var axis := Vector2(facing, 1)
	var edge := grip + (Vector2(28, 53) * axis).rotated((_case_angle(battle) + tilt) * facing)
	if battle.phase == "warn":
		_charge(canvas, edge, _progress(battle), facing)
	elif battle.time < ExecutiveBoss.CASE_SWING:
		var early := battle.time < ExecutiveBoss.CASE_SWING * 0.5
		# The leading glint follows the free corner, clear of the case handle.
		var arc := edge + (Vector2(0, 36) if early else Vector2(-40, -26)) * axis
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
