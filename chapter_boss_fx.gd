extends RefCounted

const BossMotion = preload("res://boss_motion.gd")
const Props = preload("res://boss_props.gd")
const Battle = preload("res://chapter_boss.gd")
const SHEETS := [preload("res://assets/chiefs0.png"), preload("res://assets/chiefs1.png")]
const HeroView = preload("res://hero_view.gd")
const GroundFx = preload("res://ground_fx.gd")
const Ink = preload("res://strike_ink.gd")
const INK := Color("20182b")
const WHITE := Color("fff6d8")
const MINT := Color("a6ffe4")
const PALETTES := {
	3: [Color("f57eae"), Color("ffce64")],
	4: [Color("ffac51"), Color("8fceff")],
	5: [Color("c698ff"), Color("f6bae0")],
	6: [Color("72ddbd"), Color("c9ed78")],
	7: [Color("66d0f2"), Color("ffc070")],
	8: [Color("ef9448"), Color("72f2f6")],
}


static func draw_floor(canvas: CanvasItem, battle: Battle, offset: Vector2) -> void:
	if battle.phase not in ["warn", "active"]:
		return
	var color: Color = PALETTES[battle.chapter][0]
	var live := battle.phase == "active"
	if battle.is_ultimate():
		canvas.draw_rect(Rect2(0, 0, 1280, 720), Color(INK, 0.37))
		GroundFx.lane(canvas, _local(battle.safe_lane, offset), MINT, GroundFx.REFUGE)

	var tells := battle.strike_tells()
	var fronts: Array[Rect2] = []
	var painted := {}
	var outbound := Rect2()
	if live:
		# A stationary live strike already paints its entire tell.
		for part: Dictionary in tells:
			var area := battle.strike_area(part)
			fronts.append(area)
			if area == part.mark:
				painted[part.mark] = true

	for part: Dictionary in tells:
		var mark: Rect2 = part.mark
		if painted.has(mark):
			continue
		# The anchor returns along the same path with a wider head. Draw the
		# shared warning once, while still displaying both fronts as they travel.
		if battle.move == "anchor" and part.group == 0 and tells.size() > 1:
			var returning: Rect2 = tells[1].mark
			if returning.encloses(mark):
				outbound = _local(mark, offset)
				continue
		var zone := _local(mark, offset)
		var tint := _ground_tint(color, part)
		if live:
			tint.a *= 0.59
		if part.from.y != part.to.y and part.from.x != part.to.x:
			_diagonal_lane(canvas, part, offset, zone, tint)
		else:
			GroundFx.lane(canvas, zone, tint, _ground_style(part), battle.direction)
		painted[mark] = true

	if outbound.has_area():
		_anchor_outbound(canvas, outbound, Color(color, 0.58 if live else 0.90))

	for index in fronts.size():
		var area := fronts[index]
		if not area.has_area():
			continue
		var part := tells[index]
		var tint := _ground_tint(color, part)
		if part.damage > 0:
			tint = tint.lerp(WHITE, 0.40)
		var progress := clampf((battle.time - float(part.at)) / float(part.length), 0.0, 1.0)
		var facing := battle.direction
		if part.from.x != part.to.x:
			facing = 1 if part.to.x > part.from.x else -1
		GroundFx.lane(canvas, _local(area, offset), tint, _ground_style(part), facing, progress)


static func _anchor_outbound(canvas: CanvasItem, area: Rect2, tint: Color) -> void:
	# Only the inner track is struck on the outbound pass. Keep the return wash
	# underneath, and trace the outbound edges with slender broken brush marks.
	for side: int in [0, 1]:
		var y := area.position.y + side * area.size.y
		var inward := 1.0 - 2.0 * side
		var depth := minf(2.9, area.size.y * 0.15)
		for span: Vector2 in [Vector2(0.02, 0.36), Vector2(0.40, 0.71), Vector2(0.75, 0.99)]:
			var start := area.position.x + area.size.x * (span.x + side * 0.008)
			var width := area.size.x * (span.y - span.x)
			var points := PackedVector2Array([Vector2(start, y + inward * depth * 0.5),
				Vector2(start + width * 0.18, y + inward * 0.10),
				Vector2(start + width * 0.72, y + inward * 0.24),
				Vector2(start + width, y + inward * depth * 0.44),
				Vector2(start + width * 0.74, y + inward * depth),
				Vector2(start + width * 0.20, y + inward * depth * 0.73)])
			canvas.draw_polygon(points, PackedColorArray([Color(tint, 0.0), tint, tint, Color(tint, 0.0),
				Color(tint.lerp(WHITE, 0.58), tint.a), tint]))


static func _ground_tint(color: Color, part: Dictionary) -> Color:
	if part.damage == 0:
		return Color(color, 0.70)
	if part.effect == "counter":
		return Color("d9bfed")
	return color if part.group == 0 else color.lerp(WHITE, 0.54)


static func _ground_style(part: Dictionary) -> int:
	match part.effect:
		"box", "slam":
			return GroundFx.IMPACT
		"spin", "vortex":
			return GroundFx.SPIN
		"geyser", "wave", "collapse":
			return GroundFx.SPRAY
		"skate", "tire", "wind", "anchor", "hook", "belt":
			return GroundFx.RUSH
		"fist":
			return GroundFx.IMPACT if part.from == part.to else GroundFx.RUSH
		_:
			return GroundFx.SWIPE


static func _diagonal_lane(canvas: CanvasItem, part: Dictionary, offset: Vector2, zone: Rect2, tint: Color) -> void:
	# A sliding hitbox sweeps the convex hull of its two endpoints.
	var corners := PackedVector2Array()
	var clip := PackedVector2Array()
	for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
		var delta: Vector2 = (corner - Vector2(0.5, 0.5)) * part.size
		corners.append(part.from + delta - offset)
		corners.append(part.to + delta - offset)
		clip.append(zone.position + corner * zone.size)
	var hull := Geometry2D.convex_hull(corners)
	for polygon in Geometry2D.intersect_polygons(hull, clip):
		GroundFx.diagonal(canvas, polygon, tint)


static func _pose(battle: Battle, boss, elapsed: float) -> Vector4:
	var shift := Vector2.ZERO
	var frame := 0
	var tilt := 0.0
	var weight := _progress(battle)
	match battle.phase:
		"approach":
			var gait := BossMotion.gait((battle.chapter + 1) * 3, elapsed)
			frame = int(gait > 0.0)
			shift.y -= absf(gait) * (8 if battle.chapter == 6 else 2)
			tilt = -0.03 if battle.chapter == 3 else 0.025 * gait
		"warn":
			# Land on the guard drawing before loading the strike.
			frame = int(weight < 0.15)
			tilt = -0.02 - smoothstep(0.10, 0.91, weight) * 0.055
			shift.x -= battle.direction * weight * 13.0
			if battle.move == "counter":
				frame = 0
				shift.y += 10.0
				tilt = -0.11
			elif battle.move in ["container_drop", "twin_containers", "collapse"]:
				frame = 2
				tilt = -0.12 * weight
		"active":
			frame = 3 if boss.pose == "kick" else 2
			tilt = 0.23 * (1.0 - weight)
			if battle.move == "flying_spin":
				shift.y -= sin(weight * PI) * 58.0
		"recover":
			shift.y += (17 if battle.duration() >= 1.2 else 7) * (1.0 - weight)
			tilt = (0.34 if battle.is_ultimate() else 0.23) * (1.0 - weight)
		"enrage":
			frame = 2 + int(sin(battle.time * 26.0) > 0.0)
			shift.x += sin(battle.time * 52.0) * (5 + 2 * battle.tier)
			shift.y -= sin(weight * PI) * 19.0
			tilt = -0.14 * sin(weight * PI)
	return Vector4(shift.x, shift.y, frame, tilt)


static func draw_chief(canvas: CanvasItem, battle: Battle, boss, offset: Vector2, elapsed: float, hit: bool) -> void:
	var pose := _pose(battle, boss, elapsed)
	var feet: Vector2 = boss.pos - offset + Vector2(pose.x, pose.y)
	var frame := int(pose.z)
	var tilt := pose.w
	var weight := _progress(battle)
	var tint := Color.WHITE
	if battle.phase == "active" and battle.move in ["zigzag", "afterimage", "straight"]:
		var color: Color = PALETTES[battle.chapter][0]
		for index in range(3, 0, -1):
			_sprite(canvas, battle.chapter, feet - Vector2(index * boss.facing * 38.0, index * 5.0),
				frame, boss.facing, tilt, Color(color, 0.36 - index * 0.075))
	if battle.tier > 1:
		var face: Color = PALETTES[battle.chapter][1]
		tint = Color.WHITE.lerp(face, 0.20 if battle.tier == 2 else 0.36)
	if hit:
		tint = Color(1.4, 0.69, 0.61)
	_sprite(canvas, battle.chapter, feet, frame, boss.facing, tilt, tint,
		battle.phase, weight, elapsed, hit)
	_draw_equipment(canvas, battle, feet, frame, boss.facing, tilt, weight, offset)


static func draw_effects(canvas: CanvasItem, battle: Battle, boss, hero, offset: Vector2) -> void:
	var pose := _pose(battle, boss, 0.0)
	var feet: Vector2 = boss.pos - offset + Vector2(pose.x, pose.y)
	var frame := int(pose.z)
	var facing: int = boss.facing
	var palette: Array = PALETTES[battle.chapter]
	var color: Color = palette[0]
	var light: Color = palette[1]
	var weight := _progress(battle)
	match battle.phase:
		"warn":
			var point := _strike_socket(battle, feet, frame, facing, pose.w, weight)[1]
			_charge(canvas, battle, point, facing, weight, color, light)
		"recover":
			var top := feet - Vector2(0, 225)
			for index in 3:
				var angle := battle.time * 6.0 + index * TAU / 3.0
				_spark(canvas, top + Vector2(cos(angle) * 35, sin(angle) * 9), 5 + 3 * sin(angle), Color(WHITE, 1.0 - weight * 0.73))
			if battle.duration() >= 1.2:
				for index in 4:
					var drift := fposmod(battle.time * 25 + index * 7, 29.0)
					_block(canvas, feet + Vector2((index - 1.5) * 15, -133 - drift), Vector2(5, 4), Color(light, 1.0 - drift / 29.0))
		"enrage":
			_phase_change(canvas, battle, feet, weight, color, light)
	if battle.phase in ["warn", "active", "recover"]:
		_draw_strikes(canvas, battle, feet, frame, facing, pose.w, offset, color, light)
	_feedback(canvas, battle, hero, offset)


static func _phase_change(canvas: CanvasItem, battle: Battle, feet: Vector2, weight: float, color: Color, light: Color) -> void:
	var power := sin(weight * PI)
	match battle.chapter:
		3:
			for index in 3:
				var trail := feet + Vector2((index - 1) * 119 * power, -9)
				_sprite(canvas, battle.chapter, trail, 1, battle.direction, -0.16, Color(color, power * 0.55))
		5:
			for index in 5:
				var side := -1 if index % 2 else 1
				var heel := feet + Vector2(side * (25 + 17 * index + 48 * weight), -104 - (index % 3) * 22)
				_fist(canvas, heel, side, Color(light, power))
		7:
			for index in 5:
				var splash := feet + Vector2((index - 2) * (17 + 26 * weight), 7)
				_water(canvas, splash, 41.0 + index * 3.0, power * (52 + (index % 2) * 22),
					battle.direction, battle.time + index * 0.31, color, light, power)
		8:
			for index in range(battle.tier):
				_spark(canvas, feet + Vector2((index - 1) * 47, -154 + index * 19), power * (15 + index * 4), light)
	var rings := 5 if battle.chapter == 6 else 3
	for index in rings:
		var lift := 21 + index * (22 if battle.chapter == 6 else 33)
		_arc(canvas, feet - Vector2(0, lift), 36 + weight * (125 + index * 34),
			weight * 6.0 + index * 0.7, TAU * 0.73, 0.28, Color(color if index == 0 else light, (1.0 - weight) * 0.75), 5)
	_chips(canvas, feet - Vector2(0, 71), battle.time * 0.53, light, 22 + battle.tier * 4)


static func _charge(canvas: CanvasItem, battle: Battle, point: Vector2, facing: int,
		weight: float, color: Color, light: Color) -> void:
	if battle.move in ["wind_blade", "gust"]:
		_wind_edge(canvas, point + Vector2(21 * facing, 0), facing,
			lerpf(14, 44, weight), smoothstep(0.08, 0.95, weight))
	if battle.move == "counter":
		var arm := Vector2(facing * (16 + 15 * weight), 0)
		Ink.sweep(canvas, point + Vector2(-facing * 7, 41), point + arm * 2.4,
			point + Vector2(facing * 8, -43), 13, color, light, 0.45 + 0.45 * weight)
	# Charge gathers outside the fist or tool so the material beneath stays legible.
	var outward := Vector2(facing * 17, -11)
	if battle.chapter == 3:
		outward = Vector2(facing * 18, -27)
	Ink.charge(canvas, point + outward, smoothstep(0.17, 1.0, weight), color, light)


static func _tool_angle(battle: Battle, weight: float) -> float:
	match battle.phase:
		"warn":
			return lerpf(1.03, -1.90 if battle.chapter == 4 else -1.32, weight)
		"active":
			match battle.move:
				"wrench_spin":
					return -1.90 + TAU * weight
				"machine_combo":
					return 0.26 - 1.8 * sin(weight * TAU) * sin(weight * TAU)
				_:
					if battle.chapter == 4:
						return lerpf(-0.52, 0.72, smoothstep(0, 0.36, weight))
					return lerpf(-0.44, 0.72, weight)
		"recover":
			return lerpf(0.72, 1.03, weight)
	return 1.03


static func _boom_pose(battle: Battle, weight: float) -> Vector3:
	var load := weight if battle.phase == "warn" else (1.0 - weight if battle.phase == "recover" else 1.0)
	var aim := lerpf(-1.32, -0.52, load)
	if battle.phase == "active" and battle.move == "arm_sweep":
		aim = lerpf(-0.70, 0.40, weight)
	return Vector3(aim, lerpf(81, 154, load), 8.0 + load * 14.0)


static func _strike_socket(battle: Battle, feet: Vector2, frame: int, facing: int,
		tilt: float, weight: float) -> PackedVector2Array:
	var local := Vector2.ZERO
	match battle.chapter:
		3:
			local = [Vector2(44, -19), Vector2(42, -31), Vector2(51, -19), Vector2(105, -119)][frame]
		5:
			local = [Vector2(54, -117), Vector2(48, -114), Vector2(101, -125), Vector2(64, -139)][frame]
		_:
			local = BossMotion.SOCKETS[(battle.chapter + 1) * 3][frame]
			if battle.chapter == 6 and frame == 3:
				local = Vector2(106, -124) # The gust is kicked.
	var grip := _socket(feet, local, facing, tilt, 1.10 if battle.chapter == 8 else 0.95)
	var tip := grip
	match battle.chapter:
		4, 7:
			if battle.move == "tire":
				tip += Vector2(23 * facing, -15 * weight)
			elif battle.move == "anchor":
				tip += Vector2(0, 24).rotated((-0.15 - 0.95 * weight) * facing)
			else:
				var reach := 85.0 if battle.chapter == 4 else 111.0
				tip = grip.round() + Vector2(reach * facing, 0).rotated((tilt + _tool_angle(battle, weight)) * facing)
		8:
			var boom := _boom_pose(battle, weight)
			tip = grip.round() + Vector2(boom.y * facing, 0).rotated(boom.x * facing) + Vector2(0, boom.z)
	return PackedVector2Array([grip, tip])


static func _draw_equipment(canvas: CanvasItem, battle: Battle, feet: Vector2, frame: int, facing: int,
		tilt: float, weight: float, offset: Vector2) -> void:
	var winding := battle.phase == "warn"
	var striking := battle.phase == "active"
	var recovering := battle.phase == "recover"
	var sockets := _strike_socket(battle, feet, frame, facing, tilt, weight)
	match battle.chapter:
		4:
			var grip := sockets[0]
			if battle.move == "tire" and (winding or striking):
				if winding or not _released(battle, "tire"):
					Props.tire(canvas, sockets[1], weight * facing, facing)
				return
			Props.wrench(canvas, grip, (tilt + _tool_angle(battle, weight)) * facing, facing, 0.95)
		7:
			var grip := sockets[0]
			if battle.move == "anchor" and (winding or striking):
				if not striking or not _released(battle, "anchor"):
					Props.anchor(canvas, grip, (-0.15 - 0.95 * weight if winding else 0.0) * facing, facing, false)
				else:
					_draw_tether(canvas, battle, grip, offset, "anchor")
				return
			Props.oar(canvas, grip, (tilt + _tool_angle(battle, weight)) * facing, facing, 0.95)
		8:
			if not (winding or striking or recovering or battle.phase == "enrage"):
				return
			var boom := _boom_pose(battle, weight)
			var eye := Props.boom(canvas, sockets[0], boom.x * facing, facing, boom.y, boom.z)
			if battle.move != "hook" or not striking or not _released(battle, "hook"):
				Props.anchor(canvas, eye, sin(weight * PI) * -0.28 * facing, facing, true)
			else:
				_draw_tether(canvas, battle, eye, offset, "hook")


static func _released(battle: Battle, effect: String) -> bool:
	var release := INF
	var end := 0.0
	for part: Dictionary in battle.strike_tells():
		if part.effect == effect:
			release = minf(release, part.at)
			end = maxf(end, part.at + part.length)
	return battle.time >= release and battle.time < end


static func _draw_tether(canvas: CanvasItem, battle: Battle, socket: Vector2, offset: Vector2, effect: String) -> void:
	var rest := socket
	var color: Color = PALETTES[battle.chapter][0]
	for part: Dictionary in battle.strike_tells():
		if part.effect != effect:
			continue
		var head := _local(battle.strike_area(part), offset)
		if head.has_area():
			_chain(canvas, socket, head.get_center() - Vector2(0, 52), color)
			return
		if battle.time >= part.at + part.length:
			rest = part.to - offset - Vector2(0, 52)
	if rest != socket:
		_chain(canvas, socket, rest, color)
		Props.anchor(canvas, rest, -0.5 * battle.direction, battle.direction, effect == "hook")


static func _socket(feet: Vector2, local: Vector2, facing: int, tilt: float, factor: float) -> Vector2:
	return _pixel(feet) + (local * Vector2(facing, 1) * factor).rotated(tilt * facing)


static func _wind_edge(canvas: CanvasItem, center: Vector2, facing: int, radius: float, power: float) -> void:
	var front := Vector2(facing * radius, 0)
	var tail := center + Vector2(-1.06 * front.x, radius * 0.52)
	var crown := center + Vector2(0.04 * front.x, -radius * 1.35)
	Ink.sweep(canvas, tail, center + Vector2(front.x * 2.08, radius * 0.59),
		crown, radius * 0.83, Color("44d9b5"), Color("daffe0"), power)
	Ink.sweep(canvas, tail + Vector2(-0.12 * front.x, -radius * 0.14),
		center + Vector2(front.x * 1.37, -radius * 0.11),
		center + Vector2(-0.17 * front.x, -radius * 1.04), radius * 0.32,
		Color("a0ed86"), WHITE, power * 0.94)


static func _travel_direction(part: Dictionary, fallback: int) -> int:
	if is_equal_approx(part.to.x, part.from.x):
		return fallback
	return 1 if part.to.x > part.from.x else -1


static func contact_direction(battle: Battle, facing: int) -> int:
	# A returning anchor and the skater's second pass travel against the initial tell.
	for part: Dictionary in battle.strike_tells():
		if part.damage > 0 and battle.strike_area(part).has_point(battle.result_pos):
			return _travel_direction(part, facing)
	return facing


static func _draw_strikes(canvas: CanvasItem, battle: Battle, feet: Vector2, frame: int, facing: int,
		tilt: float, offset: Vector2, color: Color, light: Color) -> void:
	var sockets := _strike_socket(battle, feet, frame, facing, tilt, _progress(battle))
	var grip := sockets[0]
	var tip := sockets[1]
	var strike_time := battle.time
	if battle.phase == "warn":
		strike_time -= battle.duration()
	elif battle.phase == "recover":
		strike_time += float(Battle.ATTACKS[battle.move][1])
	for part: Dictionary in battle.strike_tells():
		var due: float = strike_time - part.at
		if part.effect in ["box", "collapse"]:
			_falling_cargo(canvas, _local(part.mark, offset), part.effect == "collapse", due)
			continue
		var live := _local(battle.strike_area(part), offset)
		if not live.has_area():
			continue
		var center := live.get_center()
		var front := center - Vector2(0, 28)
		var progress := clampf(due / part.length, 0.0, 1.0)
		var power := 1.0 - 0.72 * smoothstep(0.38, 1.0, progress)
		var impact := 1.0 - smoothstep(0.0, 0.52, progress)
		var travel := _travel_direction(part, facing)
		var forward := Vector2(travel, 0)
		match part.effect:
			"blade", "skate":
				var spin: bool = battle.move == "flying_spin"
				var edge := tip + forward * (18 + 29 * progress)
				var heel := tip - forward * (142 if part.effect == "skate" else 101)
				var lift := 1.0 - smoothstep(0.0, 0.85, progress)
				Ink.sweep(canvas, heel + Vector2(0, 32 + 48 * lift), tip + Vector2(21 * travel, 98 if spin else 76),
					edge + Vector2(0, -18), 55 if spin else 44, color, WHITE, power)
				Ink.sweep(canvas, heel - forward * 48, tip + Vector2(-54 * travel, 83),
					edge + Vector2(2 * travel, 20), 17, light, WHITE, power * 0.82)
				Ink.burst(canvas, edge, travel, 36, color, WHITE, impact)
				if battle.is_ultimate():
					for index in 7:
						var x := live.position.x + live.size.x * (index + 0.5) / 7
						var flash := Vector2(x, center.y - 16)
						Ink.sweep(canvas, flash - Vector2(48 * travel, 4), flash + Vector2(0, 12),
							flash + Vector2(49 * travel, -11), 18, color, light, power * 0.78)
			"tire":
				Ink.sweep(canvas, front - forward * 78, front - forward * 30 + Vector2(0, 20),
					front + forward * 11, 27, Color("ac6647"), light, power)
				Props.tire(canvas, front, progress * TAU * 3.0 * travel, travel)
				Ink.burst(canvas, front + Vector2(17 * travel, 19), travel, 25, color, light, power * 0.78)
			"anchor", "hook":
				var head := front - Vector2(0, 24)
				var tail := head + Vector2(-92 * travel, 24 if part.effect == "anchor" else -17)
				Ink.sweep(canvas, tail, head - Vector2(26 * travel, -17),
					head + Vector2(21 * travel, 26), 25, color, WHITE, power)
				Props.anchor(canvas, head, -0.5 * travel, travel, part.effect == "hook")
				Ink.burst(canvas, head + Vector2(20 * travel, 21), travel, 28, color, light, impact)
			"geyser":
				var force := pow(sin(progress * PI), 0.50)
				_water(canvas, center, minf(83.0, live.size.x * 0.87), lerpf(28.0, 137.0, force),
					travel, due, color, light, lerpf(0.62, 1.0, force))
				if part.group == 0 and part.at < 0.1:
					Ink.sweep(canvas, grip + Vector2(0, 14), tip + Vector2(-25 * facing, 37),
						tip + Vector2(20 * facing, 18), 24, color, WHITE, impact)
			"wave":
				var heave := sin(progress * TAU + 0.8)
				var height := 114.0 + 25.0 * heave
				# When the refuge is behind the wave, give the flat floor marker a clear edge.
				if battle.safe_lane.end.y <= live.position.y + offset.y + 0.02:
					height = minf(height, center.y + offset.y - battle.safe_lane.end.y - 2.0)
				_water(canvas, center - forward * live.size.x * 0.16,
					live.size.x * 0.65, height * 0.68, travel, due + 0.31, color, WHITE, 0.66)
				_water(canvas, center + forward * live.size.x * 0.06,
					live.size.x * 0.87, height, travel, due, color, WHITE, 0.97)
			"belt":
				Ink.sweep(canvas, front + Vector2(-47 * travel, 22), front + Vector2(-12 * travel, 36),
					front + Vector2(35 * travel, 15), 20, color, light, power)
				Props.item(canvas, Props.Gear.CRATE, front, Vector2(69, 53), 0.0, travel)
				_belt_sparks(canvas, live, travel, due, light)
			"wind":
				var release := grip + Vector2(22 * facing, 5)
				Ink.sweep(canvas, grip + Vector2(-27 * facing, 25), release + Vector2(27 * facing, 44),
					release + Vector2(61 * facing, -5), 36, color, WHITE, impact)
				# The release stays at the hand. The blade is live at the front immediately.
				_wind_edge(canvas, front, travel, clampf(live.size.x * 0.63, 32.0, 83.0),
					lerpf(1.0, 0.68, smoothstep(0.35, 1.0, progress)))
			"vortex":
				if part.damage > 0 and not battle.is_ultimate():
					continue # The outer tell already paints this same tornado.
				_vortex(canvas, battle, live, due, offset, color, light, power)
				Ink.sweep(canvas, grip + Vector2(-18 * facing, 25), tip + Vector2(38 * facing, 33),
					tip + Vector2(37 * facing, -18), 26, color, WHITE, impact)
			"fist", "counter":
				var fist := grip + Vector2(17 * facing, 2)
				Ink.sweep(canvas, grip - Vector2(24 * facing, -21), fist + Vector2(47 * facing, 16),
					fist + Vector2(62 * facing, -7), 38, color, light, power)
				Ink.sweep(canvas, grip + Vector2(-14 * facing, 23), fist + Vector2(27 * facing, 38),
					fist + Vector2(54 * facing, 17), 13, light, WHITE, power)
				Ink.burst(canvas, fist + Vector2(31 * facing, 1), facing, 52 if part.effect == "counter" else 43,
					color, WHITE, impact)
				if battle.is_ultimate():
					for index in 9:
						var x := live.position.x + live.size.x * (index + 0.5) / 9
						var knuckle := Vector2(x + travel * progress * 24, center.y - 10 - index % 3 * 5)
						Ink.sweep(canvas, knuckle - forward * 43, knuckle + Vector2(-15 * travel, 11),
							knuckle + forward * 15, 21, color, light, power * 0.84)
						_fist(canvas, knuckle, travel, Color(light, power))
			"steel":
				var fist := _socket(feet, Vector2(109, -127), facing, tilt, 1.10)
				_crane_strike(canvas, tip, fist, facing, progress, power, impact, color, light)
			"slam", "spin", "oar":
				_tool_strike(canvas, part.effect, grip, tip, facing, progress, power, impact, color, light)
				if part.effect == "slam":
					_cracks(canvas, live, due, light)


static func _tool_strike(canvas: CanvasItem, effect: String, grip: Vector2, tip: Vector2, facing: int,
		progress: float, power: float, impact: float, color: Color, light: Color) -> void:
	var radial := (tip - grip).normalized()
	var tangent := radial.orthogonal() * facing
	var edge := tip + radial * 22
	var is_oar := effect == "oar"
	var spread := lerpf(58.0, 84.0, progress)
	# The wide inside edge starts at the wielder and flares around the head of the tool.
	var root := grip - radial * 16 - tangent * 17
	var belly := grip.lerp(tip, 0.66) - tangent * spread
	var hook := edge + tangent * 22
	Ink.sweep(canvas, root, belly + radial * 28, hook, 49 if is_oar else 44, color, WHITE, power)
	Ink.sweep(canvas, root - tangent * 28, belly + radial * 58, edge + tangent * 41,
		27 if is_oar else 20, color.lerp(light, 0.44), WHITE, power * 0.89)
	Ink.burst(canvas, edge + tangent * 8, facing, 35, color, light, impact * 0.88)
	if is_oar:
		for index in 4:
			var t := progress + index * 0.14
			var bead := edge + radial * (16.0 + index * 6.0 + 17.0 * progress) + tangent * (20.0 + 11.0 * sin(t * TAU))
			_spark(canvas, bead, 6.0 + index * 1.2, Color(light, power * 0.82))


static func _crane_strike(canvas: CanvasItem, boom_tip: Vector2, fist: Vector2, facing: int,
		progress: float, power: float, impact: float, amber: Color, cyan: Color) -> void:
	var drop := smoothstep(0.0, 0.68, progress)
	var lip := fist + Vector2((29.0 + 17.0 * drop) * facing, lerpf(12, 35, drop))
	# Follow the falling boom into the mechanical punch, leaving its orange housing in view.
	var upper := boom_tip + Vector2(9 * facing, 3)
	var shoulder := fist + Vector2((126.0 - 27.0 * drop) * facing, -65 + 44 * drop)
	Ink.sweep(canvas, upper, shoulder, lip, 55, Color("16b5c7"), cyan, power)
	Ink.sweep(canvas, upper + Vector2(17 * facing, -16), shoulder + Vector2(24 * facing, 23),
		lip + Vector2(2 * facing, 19), 25, amber, Color("ffe3a0"), power * 0.91)
	Ink.burst(canvas, fist + Vector2(21 * facing, 20), facing, 39, cyan, WHITE, impact * 0.86)


static func _vortex(canvas: CanvasItem, battle: Battle, live: Rect2, age: float,
		offset: Vector2, color: Color, light: Color, power: float) -> void:
	var count := 7 if battle.is_ultimate() else 1
	for column in count:
		var eye := Vector2(live.position.x + live.size.x * (column + 0.5) / count, live.get_center().y)
		var height := 111.0
		if battle.is_ultimate() and battle.safe_lane.end.y <= live.position.y + offset.y + 0.02:
			height = minf(height, eye.y + offset.y - battle.safe_lane.end.y - 20.0)
		for index in 4:
			var spiral := age * 12.0 + index * 1.23 + column * 0.77
			var direction := 1.0 if cos(spiral) >= 0.0 else -1.0
			var radius := (24.0 + index * 12.0) * (0.83 + 0.17 * sin(spiral))
			var coil := eye - Vector2(0, 9.0 + index * height * 0.25)
			Ink.sweep(canvas, coil - Vector2(radius * direction, 5), coil + Vector2(0, 23 - index * 5.0),
				coil + Vector2(radius * direction, -10), 11.0 + index * 3.0, color, light, power * 0.9)


static func _falling_cargo(canvas: CanvasItem, mark: Rect2, many: bool, due: float) -> void:
	if due < -0.70 or due >= 0.42:
		return
	var count := 7 if many else 1
	for index in count:
		var point := mark.get_center()
		if many:
			point.x = mark.position.x + mark.size.x * (index + 0.5) / count
			point.y += (index % 3 - 1) * 18
		var size := Vector2(minf(mark.size.x * 0.84, 146.0), 68)
		if due < 0.0:
			var fall := maxf(1.0 + due / 0.70, 0.0)
			var height := (1.0 - pow(fall, 2.5)) * 595
			var shadow := Vector2(size.x * (0.23 + 0.67 * fall), 7 + 6 * fall)
			canvas.draw_set_transform(_pixel(point), 0.0, shadow * 0.5)
			canvas.draw_circle(Vector2.ZERO, 1.0, Color(INK, 0.7))
			canvas.draw_set_transform(Vector2.ZERO)
			Props.item(canvas, Props.Gear.CONTAINER, point - Vector2(0, height + 31), size)
		else:
			var power := 1.0 - due / 0.42
			var thud := point - Vector2(0, 28)
			if many:
				# Keep each impact low and within its own column along the danger band.
				var run := minf(size.x * 0.49, 61.0)
				var dust := point - Vector2(0, 8)
				Ink.sweep(canvas, dust - Vector2(run, 0), dust + Vector2(0, -8),
					dust + Vector2(run, 0), 13, Color("ed9765"), WHITE, power)
			else:
				Ink.burst(canvas, thud, 1, minf(size.x * 0.53, 63.0), Color("ed9765"), WHITE,
					1.0 - smoothstep(0.0, 0.22, due))
			Props.item(canvas, Props.Gear.CONTAINER, point - Vector2(0, 31), size,
				0.0, 1, Color(Color.WHITE, power))
			_chips(canvas, point, due, WHITE, 8)


static func _fist(canvas: CanvasItem, point: Vector2, facing: int, color: Color) -> void:
	for index in 3:
		var trail := point - Vector2(facing * (13 + index * 11), index * 5)
		_block(canvas, trail, Vector2(27 + index * 8, 4), Color(color, color.a * (0.82 - index * 0.22)))
	Props.item(canvas, Props.Gear.GLOVE, point, Vector2(34, 25), 0.0, facing, Color(Color.WHITE, color.a))


static func _chain(canvas: CanvasItem, from: Vector2, to: Vector2, color: Color) -> void:
	var links := maxi(1, ceili(from.distance_to(to) / 10.0))
	var previous := from.round()
	for index in range(1, links + 1):
		var fraction := float(index) / links
		var point := (from.lerp(to, fraction) + Vector2(0, 15.0 * sin(fraction * PI))).round()
		var width := 5.0 if index % 2 else 8.0
		canvas.draw_line(previous, point, INK, width)
		canvas.draw_line(previous, point, color, width - 3.0)
		if index % 2 == 0:
			canvas.draw_line(previous.lerp(point, 0.2), previous.lerp(point, 0.8), INK, 2.0)
		previous = point


static func _water(canvas: CanvasItem, point: Vector2, width: float, height: float,
		facing: int, age: float, color: Color, light: Color, opacity: float) -> void:
	if width < 1.0 or height < 5.0 or opacity <= 0.0:
		return
	var curl := sin(age * 11.0) * 0.10
	var crisp := Color("e0fff9")
	var deep := Color("19536a")
	var scale := Vector2(width * facing, height)
	GroundFx.ripple(canvas, point + Vector2(0, 2.0), Vector2(width * 0.47, minf(12.0, width * 0.16)),
		Color(color, opacity * 0.75), fposmod(age * 0.65, 1.0))

	# The top rolls over into a hollow crest. Heave moves the curl without
	# changing where the water touches the ground.
	var shape := PackedVector2Array([
		Vector2(-0.49, 0), Vector2(-0.34, -0.15), Vector2(-0.26, -0.39),
		Vector2(-0.19, -0.67), Vector2(-0.07, -0.87), Vector2(0.11 + curl, -0.99),
		Vector2(0.30 + curl, -0.96), Vector2(0.43 + curl, -0.83), Vector2(0.44 + curl, -0.70),
		Vector2(0.35 + curl, -0.64), Vector2(0.29 + curl, -0.73), Vector2(0.21 + curl, -0.76),
		Vector2(0.13 + curl, -0.64), Vector2(0.11, -0.44), Vector2(0.16, -0.24),
		Vector2(0.33, -0.10), Vector2(0.48, -0.05), Vector2(0.36, 0.02),
		Vector2(0.10, 0.05), Vector2(-0.18, 0.04),
	])
	var silhouette := PackedVector2Array()
	var tones := PackedColorArray()
	for i in shape.size():
		var p := shape[i]
		var clarity := smoothstep(0.06, 0.89, -p.y)
		silhouette.append(point + p * scale)
		var hue := deep.lerp(color, 0.47 + 0.40 * clarity)
		tones.append(Color(hue.lerp(crisp, 0.28 * clarity), opacity * (0.62 + 0.36 * clarity)))
	canvas.draw_polygon(silhouette, tones)
	canvas.draw_polyline(silhouette.slice(2, 10), Color(INK, opacity * 0.64), clampf(width * 0.036, 1.3, 4.3), true)

	var lip := PackedVector2Array()
	for i in [3, 4, 5, 6, 7, 8, 9, 10, 11]:
		lip.append(silhouette[i])
	lip.append(point + Vector2(0.18 + curl, -0.70) * scale)
	lip.append(point + Vector2(0.09 + curl, -0.77) * scale)
	lip.append(point + Vector2(-0.04, -0.78) * scale)
	canvas.draw_colored_polygon(lip, Color(crisp.lerp(light, 0.27), opacity * 0.91))

	var current := PackedVector2Array([
		point + Vector2(-0.29, -0.04) * scale, point + Vector2(-0.19, -0.28) * scale,
		point + Vector2(-0.13, -0.59) * scale, point + Vector2(0.025 + curl * 0.55, -0.78) * scale,
		point + Vector2(-0.062, -0.59) * scale, point + Vector2(-0.11, -0.28) * scale,
	])
	canvas.draw_polygon(current, PackedColorArray([Color(color, 0.0), Color(color, opacity * 0.58),
		Color(crisp, opacity * 0.83), Color(crisp, 0.0), Color(crisp, opacity * 0.72), Color(color, opacity * 0.52)]))
	for i in 6:
		var t := fposmod(age * (0.88 + i * 0.13) + i * 0.173, 1.0)
		var crest := Vector2((0.02 + i * 0.061 + t * 0.20) * facing, -0.60 - 0.19 * sin(t * PI) + t * t * 0.71)
		var drop := point + crest * Vector2(width, height)
		var length := (2.5 + i % 3 * 1.8) * (1.0 - 0.4 * t)
		var ray := Vector2(facing * length, length * (t - 0.45))
		var foam := PackedVector2Array([drop - ray, drop + Vector2(0, -1.8), drop + ray, drop + Vector2(0, 1.8)])
		canvas.draw_colored_polygon(foam, Color(crisp, opacity * sin(t * PI) * 0.90))


static func _belt_sparks(canvas: CanvasItem, area: Rect2, facing: int, age: float, light: Color) -> void:
	for i in 3:
		var travel := 0.14 * sin(age * (11.0 + i * 3.0) + i * 2.7)
		var leading := 0.84 - i * 0.15 + travel
		var reach := 0.42 - i * 0.08
		var y := 0.61 + i * 0.11
		var points := PackedVector2Array()
		for p: Vector2 in [Vector2(leading - reach, y + 0.072), Vector2(leading - reach * 0.38, y),
			Vector2(leading, y - 0.095), Vector2(leading - reach * 0.21, y + 0.064)]:
			points.append(area.position + area.size * Vector2(p.x if facing > 0 else 1.0 - p.x, p.y))
		canvas.draw_polygon(points, PackedColorArray([Color(light, 0.0), Color(light, 0.63),
			Color(WHITE, 0.97 - i * 0.15), Color(INK, 0.71)]))


static func _cracks(canvas: CanvasItem, area: Rect2, age: float, light: Color) -> void:
	var count := maxi(1, roundi(area.size.x / 150))
	for index in count:
		var center := Vector2(area.position.x + area.size.x * (index + 0.5) / count, area.get_center().y)
		for fork in 4:
			var ray := Vector2(cos(fork * 2.28), sin(fork * 2.28) * 0.3) * 45
			var mid := center + ray * 0.54 + Vector2(4, -7)
			canvas.draw_polyline(PackedVector2Array([_pixel(center), _pixel(mid), _pixel(center + ray)]), INK, 5)
		_spark(canvas, center, 23 * (1.0 - age), light)
		_chips(canvas, center, age, light, 10)


static func _feedback(canvas: CanvasItem, battle: Battle, hero, offset: Vector2) -> void:
	if battle.result_time <= 0.0:
		return
	var center := battle.result_pos - offset
	if battle.result == "hit":
		var power := battle.result_time / 0.27
		var point := center - Vector2(0, 81)
		_spark(canvas, point, 40 * power, WHITE)
		_chips(canvas, point, 0.27 - battle.result_time, Color("ffc66d"), 14)
	else:
		var power := battle.result_time / 0.39
		var facing: int = hero.facing
		var ghost := center - Vector2(facing * 17, hero.height)
		canvas.draw_set_transform(_pixel(ghost), 0.0, Vector2(facing, 1))
		HeroView.draw_afterimage(canvas, Color(MINT, power * 0.54))
		canvas.draw_set_transform(Vector2.ZERO)
		for index in 4:
			var point := ghost + Vector2(-facing * (42 - 17 * power), -31 - index * 15)
			canvas.draw_line(_pixel(point), _pixel(point + Vector2(-31 * facing, 8)), Color(MINT, power), 4)


static func _sprite(canvas: CanvasItem, chapter: int, feet: Vector2, frame: int, facing: int, tilt: float, tint: Color,
		phase := "", progress := 0.0, elapsed := 0.0, hit := false) -> void:
	var row := chapter - 1
	var sheet: Texture2D = SHEETS[row / 4]
	var size := sheet.get_size() / 4.0
	var crop := Rect2(Vector2(frame, row % 4) * size, size)
	var pivot: float = [120, 120, 106, 91][frame]
	var factor := 1.10 if chapter == 8 else 0.95
	canvas.draw_set_transform(_pixel(feet), tilt * facing, Vector2(facing, 1) * factor)
	BossMotion.draw(canvas, sheet, Rect2(-pivot, -228, 240, 240), crop, tint,
		phase, progress, elapsed, (chapter + 1) * 3, hit, frame)
	canvas.draw_set_transform(Vector2.ZERO)


static func _arc(canvas: CanvasItem, point: Vector2, radius: float, angle: float, spread: float, depth: float, color: Color, width: float) -> void:
	var arc := PackedVector2Array()
	for index in 13:
		var sweep := angle + index * spread / 12.0
		arc.append(_pixel(point + Vector2(cos(sweep), sin(sweep) * depth) * radius))
	canvas.draw_polyline(arc, color, width)


static func _chips(canvas: CanvasItem, point: Vector2, age: float, color: Color, count: int) -> void:
	var fade := clampf(1.0 - age * 2.35, 0.0, 1.0)
	if fade <= 0.0:
		return
	for index in count:
		var heading := index * 2.399
		var speed := 61.0 + fmod(index * 67.0, 169.0)
		var drift := Vector2(cos(heading), sin(heading) * 0.5) * speed * age
		drift.y -= age * (36 + index % 4 * 19) - age * age * 133
		_block(canvas, point + drift, Vector2(4 + index % 3, 3 + index % 2), Color(color, fade))


static func _spark(canvas: CanvasItem, point: Vector2, radius: float, color: Color) -> void:
	for index in 8:
		var ray := Vector2.RIGHT.rotated(index * TAU / 8.0)
		canvas.draw_line(_pixel(point + ray * radius * 0.23), _pixel(point + ray * radius), color, 3)
	_block(canvas, point, Vector2(5, 5), color)


static func _block(canvas: CanvasItem, point: Vector2, size: Vector2, color: Color) -> void:
	canvas.draw_rect(Rect2(_pixel(point - size * 0.5), size), color)


static func _pixel(point: Vector2) -> Vector2:
	return (point * 0.5).round() * 2.0


static func _local(area: Rect2, offset: Vector2) -> Rect2:
	return Rect2(area.position - offset, area.size)


static func _progress(battle: Battle) -> float:
	return clampf(battle.time / maxf(battle.duration(), 0.01), 0.0, 1.0)
