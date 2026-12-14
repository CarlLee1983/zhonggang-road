extends RefCounted

const BossView = preload("res://boss_view.gd")
const Props = preload("res://boss_props.gd")
const Battle = preload("res://chapter_boss.gd")
const HeroView = preload("res://hero_view.gd")
const GroundFx = preload("res://ground_fx.gd")
const BossVfx = preload("res://boss_vfx.gd")
# 0–3 primary attack, 4–7 secondary, 8–9 charge, 10 dizzy, 11 hit, 12–15 enrage.
const EFFECTS := {
	3: preload("res://assets/fx/skater_vfx.png"),
	4: preload("res://assets/fx/mechanic_vfx.png"),
	5: preload("res://assets/fx/boxer_vfx.png"),
	6: preload("res://assets/fx/spirit_vfx.png"),
	7: preload("res://assets/fx/captain_vfx.png"),
	8: preload("res://assets/fx/crane_vfx.png"),
}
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
	var frame := BossView.IDLE_A
	var tilt := 0.0
	var weight := _progress(battle)
	match battle.phase:
		"approach":
			frame = BossView.idle_frame(elapsed) if boss.pose == "idle" else BossView.walk_frame((battle.chapter + 1) * 3, elapsed)
		"warn":
			frame = BossView.WINDUP_A if weight < 0.55 else BossView.WINDUP_B
			tilt = -0.02 - smoothstep(0.10, 0.91, weight) * 0.055
			shift.x -= battle.direction * weight * 13.0
			if battle.move == "counter":
				shift.y += 10.0
				tilt = -0.11
			elif battle.move in ["container_drop", "twin_containers", "collapse"]:
				tilt = -0.12 * weight
		"active":
			frame = BossView.STRIKE_B if battle.move == "straight" or boss.pose == "kick" or weight >= 0.55 else BossView.STRIKE_A
			if battle.move in ["hundred_fists", "machine_combo", "flying_spin", "afterimage"]:
				frame = BossView.STRIKE_A if int(battle.time * 12.0) % 2 == 0 else BossView.STRIKE_B
			tilt = 0.23 * (1.0 - weight)
			if battle.move == "flying_spin":
				shift.y -= sin(weight * PI) * 58.0
		"recover":
			frame = BossView.RECOVER if weight < 0.72 else BossView.IDLE_B
			tilt = (0.34 if battle.is_ultimate() else 0.23) * (1.0 - weight)
		"enrage":
			frame = BossView.WINDUP_B if weight < 0.35 else BossView.STRIKE_A
			shift.x += sin(battle.time * 52.0) * (5 + 2 * battle.tier)
			shift.y -= sin(weight * PI) * 19.0
			tilt = -0.14 * sin(weight * PI)
	return Vector4(shift.x, shift.y, frame, tilt)


static func draw_chief(canvas: CanvasItem, battle: Battle, boss, offset: Vector2, elapsed: float, hit: bool) -> void:
	var pose := _pose(battle, boss, elapsed)
	var feet: Vector2 = boss.pos - offset + Vector2(pose.x, pose.y)
	var frame := BossView.HURT if hit else int(pose.z)
	var tilt := pose.w
	var weight := _progress(battle)
	var tint := Color.WHITE
	if battle.phase == "active" and battle.move in ["zigzag", "afterimage", "straight"]:
		var color: Color = PALETTES[battle.chapter][0]
		for index in range(3, 0, -1):
			BossView.draw(canvas, (battle.chapter + 1) * 3, feet - Vector2(index * boss.facing * 38.0, index * 5.0),
				frame, boss.facing, tilt, Color(color, 0.36 - index * 0.075))
	if battle.tier > 1:
		var face: Color = PALETTES[battle.chapter][1]
		tint = Color.WHITE.lerp(face, 0.20 if battle.tier == 2 else 0.36)
	if hit:
		tint = Color(1.4, 0.69, 0.61)
	BossView.draw(canvas, (battle.chapter + 1) * 3, feet, frame, boss.facing, tilt, tint)
	_draw_equipment(canvas, battle, feet, frame, boss.facing, tilt, weight, offset)


static func draw_effects(canvas: CanvasItem, battle: Battle, boss, hero, offset: Vector2) -> void:
	var pose := _pose(battle, boss, 0.0)
	var feet: Vector2 = boss.pos - offset + Vector2(pose.x, pose.y)
	var frame := int(pose.z)
	var facing: int = boss.facing
	var sheet: Texture2D = EFFECTS[battle.chapter]
	var weight := _progress(battle)
	var tick := int(battle.time * 12.0)
	match battle.phase:
		"warn":
			var tip := _strike_socket(battle, feet, frame, facing, pose.w, weight)[1]
			var point := tip + Vector2(22 * facing, -17)
			BossVfx.draw(canvas, sheet, point, 8 + tick % 2, facing, 0.0, Vector2.ONE * (0.55 + weight * 0.45))
		"recover":
			var top := feet - Vector2(0, 246 if battle.chapter == 8 else 224)
			for index in 3:
				var angle := battle.time * 6.0 + index * TAU / 3.0
				var star := top + Vector2(cos(angle) * 35, sin(angle) * 9)
				BossVfx.draw(canvas, sheet, star, 10, facing, 0.0, Vector2.ONE * (0.78 + sin(angle) * 0.22))
		"enrage":
			BossVfx.draw(canvas, sheet, feet - Vector2(0, 76), 12 + tick % 4, facing)
	if battle.phase in ["warn", "active", "recover"]:
		var sockets := _strike_socket(battle, feet, frame, facing, pose.w, weight)
		_draw_strikes(canvas, battle, sockets, facing, offset, sheet)
	_feedback(canvas, battle, hero, offset)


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
			# The exhausted pose lowers the wrist almost to the floor.
			return lerpf(0.04, 1.03, smoothstep(0.72, 1.0, weight))
	return 1.03


static func _boom_pose(battle: Battle, weight: float) -> Vector3:
	var load := 1.0
	match battle.phase:
		"approach": load = 0.0
		"warn": load = weight
		"recover": load = 1.0 - weight
	var aim := lerpf(-1.32, -0.52, load)
	if battle.phase == "active" and battle.move == "arm_sweep":
		aim = lerpf(-0.70, 0.40, weight)
	return Vector3(aim, lerpf(81, 154, load), 8.0 + load * 14.0)


static func _strike_socket(battle: Battle, feet: Vector2, frame: int, facing: int,
		tilt: float, weight: float) -> PackedVector2Array:
	var grip := BossView.socket((battle.chapter + 1) * 3, frame, feet, facing, tilt)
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
		3:
			if recovering:
				var skate := feet + Vector2(92 * facing, -18)
				Props.item(canvas, Props.Gear.SKATE, skate, Vector2(40, 40), -0.35 * facing, facing)
		4:
			var grip := sockets[0]
			if battle.move == "tire" and (winding or striking):
				if winding or not _released(battle, "tire"):
					Props.tire(canvas, sockets[1], weight * facing, facing)
				return
			Props.wrench(canvas, grip, (tilt + _tool_angle(battle, weight)) * facing, facing, 0.95)
		6:
			if winding:
				var angle := (tilt - 0.52) * facing
				var feather := sockets[0] + Vector2(20 * facing, 0).rotated(angle)
				Props.item(canvas, Props.Gear.FEATHER, feather, Vector2(58, 23), angle, facing)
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


static func _draw_strikes(canvas: CanvasItem, battle: Battle, sockets: PackedVector2Array,
		facing: int, offset: Vector2, sheet: Texture2D) -> void:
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
		var travel := _travel_direction(part, facing)
		var forward := Vector2(travel, 0)
		var frame := mini(3, int(progress * 4))
		var loop := int(maxf(0.0, due) * 12.0) % 4
		match part.effect:
			"blade", "skate":
				BossVfx.draw(canvas, sheet, tip - forward * 56, frame, travel)
				if battle.is_ultimate():
					_lane_strikes(canvas, battle, live, offset, sheet, travel, frame)
				elif part.effect == "skate":
					BossVfx.draw(canvas, sheet, front - forward * 40, 4 + loop, travel)
			"tire":
				BossVfx.draw(canvas, sheet, front - forward * 29, 4 + loop, travel, 0.0, Vector2.ONE * 0.5)
				Props.tire(canvas, front, progress * TAU * 3.0 * travel, travel)
			"anchor", "hook":
				var head := front - Vector2(0, 24)
				BossVfx.draw(canvas, sheet, front - forward * 42, loop, travel, 0.0, Vector2.ONE * 0.66)
				Props.anchor(canvas, head, -0.5 * travel, travel, part.effect == "hook")
			"geyser", "wave":
				var scale := Vector2(0.64, 0.54 + 0.46 * sin(progress * PI))
				if part.effect == "wave":
					scale = Vector2(1.0, _lane_height(battle, live, offset))
				BossVfx.draw(canvas, sheet, center - Vector2(0, 73 * scale.y), 4 + loop, travel, 0.0, scale)
			"belt":
				BossVfx.draw(canvas, sheet, front - forward * 38, loop, travel, 0.0, Vector2.ONE * 0.55)
				Props.item(canvas, Props.Gear.CRATE, front, Vector2(69, 53), 0.0, travel)
			"wind":
				var scale := 1.0 if battle.move == "gust" else 0.64
				BossVfx.draw(canvas, sheet, center - Vector2(0, 74 * scale), loop, travel, 0.0, Vector2.ONE * scale)
			"vortex":
				if battle.is_ultimate():
					_lane_strikes(canvas, battle, live, offset, sheet, travel, frame)
				elif part.damage == 0: # The inner damaging tell shares this tornado.
					BossVfx.draw(canvas, sheet, center - Vector2(0, 72), 4 + loop, travel)
			"fist", "counter":
				BossVfx.draw(canvas, sheet, grip + forward * 18, frame, facing)
				if part.effect == "counter":
					BossVfx.draw(canvas, sheet, grip + forward * 74, 4 + frame, facing)
				if battle.is_ultimate():
					_lane_strikes(canvas, battle, live, offset, sheet, travel, frame)
			"steel":
				BossVfx.draw(canvas, sheet, tip + Vector2(14 * facing, 28), frame, facing)
			"slam", "spin", "oar":
				var angle := (tip - grip).angle()
				if facing < 0:
					angle = PI - angle
				BossVfx.draw(canvas, sheet, grip.lerp(tip, 0.55), frame, facing, angle)
				if battle.is_ultimate():
					_lane_strikes(canvas, battle, live, offset, sheet, travel, frame)
				elif part.effect == "slam":
					BossVfx.draw(canvas, sheet, center - Vector2(0, 56), 4 + frame, facing)


static func _lane_height(battle: Battle, live: Rect2, offset: Vector2) -> float:
	# Keep the top edge of a tall attack below a refuge on the far side.
	if battle.safe_lane.end.y <= live.position.y + offset.y + 0.02:
		return (live.get_center().y + offset.y - battle.safe_lane.end.y - 2.0) / 168.0
	return 1.0


static func _lane_strikes(canvas: CanvasItem, battle: Battle, live: Rect2, offset: Vector2,
		sheet: Texture2D, facing: int, frame: int) -> void:
	var count := 9 if battle.chapter == 5 else 7
	for index in count:
		var x := live.position.x + live.size.x * (index + 0.5) / count
		var point := Vector2(x, live.get_center().y)
		var beat := (frame + index) % 4
		match battle.chapter:
			3:
				BossVfx.draw(canvas, sheet, point - Vector2(0, 19), 4 + beat, facing, 0.0, Vector2.ONE * 0.68)
			4:
				BossVfx.draw(canvas, sheet, point - Vector2(0, 36), 4 + beat, facing, 0.0, Vector2.ONE * 0.64)
			5:
				point.y -= 16 + index % 3 * 5
				BossVfx.draw(canvas, sheet, point, beat, facing, 0.0, Vector2.ONE * 0.46)
				Props.item(canvas, Props.Gear.GLOVE, point + Vector2(25 * facing, 0), Vector2(34, 25), 0.0, facing)
			6:
				var height := _lane_height(battle, live, offset)
				BossVfx.draw(canvas, sheet, point - Vector2(0, 72 * height), 4 + beat, facing, 0.0, Vector2(0.7, height))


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
			var frame := mini(3, int(due / 0.105))
			var scale := 0.65 if many else 1.0
			BossVfx.draw(canvas, EFFECTS[8], point - Vector2(0, 55 * scale), 4 + frame, 1, 0.0, Vector2.ONE * scale)
			Props.item(canvas, Props.Gear.CONTAINER, point - Vector2(0, 31), size,
				0.0, 1, Color(Color.WHITE, power))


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


static func _feedback(canvas: CanvasItem, battle: Battle, hero, offset: Vector2) -> void:
	if battle.result_time <= 0.0:
		return
	var center := battle.result_pos - offset
	if battle.result == "hit":
		var power := battle.result_time / 0.27
		var point := center - Vector2(0, 81)
		BossVfx.draw(canvas, EFFECTS[battle.chapter], point, 11, hero.facing, 0.0, Vector2.ONE * power)
	else:
		var power := battle.result_time / 0.39
		var facing: int = hero.facing
		var ghost := center - Vector2(facing * 17, hero.height)
		canvas.draw_set_transform(_pixel(ghost), 0.0, Vector2(facing, 1))
		HeroView.draw_afterimage(canvas, Color(MINT, power * 0.54))
		canvas.draw_set_transform(Vector2.ZERO)


static func _pixel(point: Vector2) -> Vector2:
	return (point * 0.5).round() * 2.0


static func _local(area: Rect2, offset: Vector2) -> Rect2:
	return Rect2(area.position - offset, area.size)


static func _progress(battle: Battle) -> float:
	return clampf(battle.time / maxf(battle.duration(), 0.01), 0.0, 1.0)
