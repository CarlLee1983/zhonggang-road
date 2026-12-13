extends RefCounted

const Props = preload("res://boss_props.gd")
const Battle = preload("res://chapter_boss.gd")
const SHEETS := [preload("res://assets/chiefs0.png"), preload("res://assets/chiefs1.png")]
const HeroView = preload("res://hero_view.gd")
const GroundFx = preload("res://ground_fx.gd")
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


static func draw_chief(canvas: CanvasItem, battle: Battle, boss, offset: Vector2, elapsed: float, hit: bool) -> void:
	var feet: Vector2 = boss.pos - offset
	var frame := 0
	var tilt := 0.0
	var weight := _progress(battle)
	var tint := Color.WHITE
	var gait := sin(elapsed * (23.0 if battle.chapter == 3 else 15.0))
	match battle.phase:
		"approach":
			frame = int(gait > -0.3)
			feet.y -= absf(gait) * (8 if battle.chapter == 6 else 3)
			tilt = -0.09 if battle.chapter == 3 else 0.04 * gait
		"warn":
			frame = 1
			tilt = -0.16 - weight * 0.16
			feet.x -= battle.direction * weight * 13.0
			if battle.move == "counter":
				frame = 0
				feet.y += 10.0
				tilt = -0.11
			elif battle.move in ["container_drop", "twin_containers", "collapse"]:
				frame = 2
				tilt = -0.12 * weight
		"active":
			frame = 3 if boss.pose == "kick" else 2
			tilt = 0.23 * (1.0 - weight)
			if battle.move == "flying_spin":
				feet.y -= sin(weight * PI) * 58.0
			if battle.move in ["zigzag", "afterimage", "straight"]:
				var color: Color = PALETTES[battle.chapter][0]
				for index in range(3, 0, -1):
					_sprite(canvas, battle.chapter, feet - Vector2(index * boss.facing * 38.0, index * 5.0),
						frame, boss.facing, tilt, Color(color, 0.36 - index * 0.075))
		"recover":
			feet.y += (17 if battle.duration() >= 1.2 else 7) * (1.0 - weight)
			tilt = (0.34 if battle.is_ultimate() else 0.23) * (1.0 - weight)
		"enrage":
			frame = 2 + int(sin(battle.time * 26.0) > 0.0)
			feet.x += sin(battle.time * 52.0) * (5 + 2 * battle.tier)
			feet.y -= sin(weight * PI) * 19.0
			tilt = -0.14 * sin(weight * PI)
	if battle.tier > 1:
		var face: Color = PALETTES[battle.chapter][1]
		tint = Color.WHITE.lerp(face, 0.20 if battle.tier == 2 else 0.36)
	if hit:
		tint = Color(1.4, 0.69, 0.61)
	_sprite(canvas, battle.chapter, feet, frame, boss.facing, tilt, tint)
	_draw_equipment(canvas, battle, feet, frame, boss.facing, tilt, weight, offset)


static func draw_effects(canvas: CanvasItem, battle: Battle, boss, hero, offset: Vector2) -> void:
	var feet: Vector2 = boss.pos - offset
	var palette: Array = PALETTES[battle.chapter]
	var color: Color = palette[0]
	var light: Color = palette[1]
	var weight := _progress(battle)
	match battle.phase:
		"warn":
			_charge(canvas, battle, feet, weight, color, light)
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
	if battle.phase in ["warn", "active"]:
		_draw_strikes(canvas, battle, feet, offset, color, light)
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


static func _charge(canvas: CanvasItem, battle: Battle, feet: Vector2, weight: float, color: Color, light: Color) -> void:
	var facing := battle.direction
	if battle.move == "counter":
		var front := feet + Vector2(facing * 54, -110)
		for index in 3:
			_arc(canvas, front, 24 + weight * 9 + index * 8, -1.45 if facing > 0 else 1.69, 2.7, 1.70,
				Color(light, 0.9 - index * 0.18), 3)
		return
	if battle.chapter == 6:
		for index in 4:
			_arc(canvas, feet - Vector2(0, index * 25), 37 + weight * 37 + index * 11,
				weight * 5.0 + index * 0.8, 2.8, 0.28, Color(color, 0.5 + weight * 0.38), 4)


static func _draw_equipment(canvas: CanvasItem, battle: Battle, feet: Vector2, frame: int, facing: int,
		tilt: float, weight: float, offset: Vector2) -> void:
	var winding := battle.phase == "warn"
	var striking := battle.phase == "active"
	var recovering := battle.phase == "recover"
	var angle := 1.03
	match battle.chapter:
		4:
			var hands := [Vector2(53, -120), Vector2(47, -132), Vector2(93, -141), Vector2(57, -154)]
			var grip := _socket(feet, hands[frame], facing, tilt, 0.95)
			if battle.move == "tire" and (winding or striking):
				if winding or not _released(battle, "tire"):
					Props.tire(canvas, grip + Vector2(23 * facing, -15 * weight), weight * facing, facing)
				return
			if winding:
				angle = lerpf(1.03, -1.90, weight)
			elif striking:
				match battle.move:
					"wrench_spin":
						angle = -1.90 + TAU * weight
					"machine_combo":
						angle = 0.26 - 1.8 * sin(weight * TAU) * sin(weight * TAU)
					_:
						angle = lerpf(-0.52, 0.72, smoothstep(0, 0.36, weight))
			elif recovering:
				angle = lerpf(0.72, 1.03, weight)
			Props.wrench(canvas, grip, (tilt + angle) * facing, facing, 0.95)
		6:
			if winding and battle.move in ["wind_blade", "gust"]:
				var hands := [Vector2(53, -117), Vector2(50, -111), Vector2(97, -124), Vector2(62, -141)]
				var grip := _socket(feet, hands[frame], facing, tilt, 0.95)
				_wind_edge(canvas, grip + Vector2(16 * facing, 0), facing, 22.0 + 30.0 * weight, 0.72 + 0.28 * weight)
		7:
			var hands := [Vector2(54, -123), Vector2(51, -116), Vector2(92, -135), Vector2(59, -153)]
			var grip := _socket(feet, hands[frame], facing, tilt, 0.95)
			if battle.move == "anchor" and (winding or striking):
				if not striking or not _released(battle, "anchor"):
					Props.anchor(canvas, grip, (-0.15 - 0.95 * weight if winding else 0.0) * facing, facing, false)
				else:
					_draw_tether(canvas, battle, grip, offset, "anchor")
				return
			if winding:
				angle = lerpf(1.03, -1.32, weight)
			elif striking:
				angle = lerpf(-0.44, 0.72, weight)
			elif recovering:
				angle = lerpf(0.72, 1.03, weight)
			Props.oar(canvas, grip, (tilt + angle) * facing, facing, 0.95)
		8:
			if not (winding or striking or recovering or battle.phase == "enrage"):
				return
			var boom_joints := [Vector2(-60, -187), Vector2(-42, -184), Vector2(-48, -186), Vector2(-31, -194)]
			var joint := _socket(feet, boom_joints[frame], facing, tilt, 1.10)
			var load := weight if winding else (1.0 - weight if recovering else 1.0)
			var reach := lerpf(81, 154, load)
			var aim := lerpf(-1.32, -0.52, load)
			if striking and battle.move == "arm_sweep":
				aim = lerpf(-0.70, 0.40, weight)
			var eye := Props.boom(canvas, joint, aim * facing, facing, reach, 8.0 + load * 14.0)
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
	var angle := -1.28 if facing > 0 else 1.86
	_arc(canvas, center, radius, angle, 2.65, 1.57, Color("24666b", power), 12)
	_arc(canvas, center, radius, angle, 2.65, 1.57, Color("81e4c3", power), 6)
	_arc(canvas, center, radius - 6, angle + 0.13, 1.95, 1.57, Color("eaffd0", power), 3)


static func _draw_strikes(canvas: CanvasItem, battle: Battle, feet: Vector2, offset: Vector2, color: Color, light: Color) -> void:
	for part: Dictionary in battle.strike_tells():
		var due: float = battle.time - part.at if battle.phase == "active" else battle.time - battle.duration() - part.at
		var live := _local(battle.strike_area(part), offset)
		if part.effect in ["box", "collapse"]:
			_falling_cargo(canvas, _local(part.mark, offset), part.effect == "collapse", due)
		if not live.has_area():
			continue
		var center := live.get_center()
		var front := center - Vector2(0, 28)
		var progress := clampf(due / part.length, 0.0, 1.0)
		var facing := battle.direction
		if not is_equal_approx(part.to.x, part.from.x):
			facing = 1 if part.to.x > part.from.x else -1
		match part.effect:
			"box", "collapse":
				_chips(canvas, center, due, color, 18)
			"tire":
				Props.tire(canvas, front, progress * TAU * 3.0 * facing, facing)
			"anchor", "hook":
				var head := front - Vector2(0, 24)
				Props.anchor(canvas, head, -0.5 * facing, facing, part.effect == "hook")
			"geyser":
				var force := pow(sin(progress * PI), 0.65)
				_water(canvas, center, minf(76.0, live.size.x * 0.82), lerpf(13.0, 105.0, force),
					facing, due, color, light, lerpf(0.56, 1.0, force))
			"wave":
				var heave := sin(progress * TAU + 0.8)
				_water(canvas, center - Vector2(facing * live.size.x * 0.18, minf(10.0, live.size.y * 0.14)),
					live.size.x * 0.67, 51.0 - 12.0 * heave, facing, due + 0.31, color, WHITE, 0.62)
				_water(canvas, center + Vector2(facing * live.size.x * 0.06, minf(7.0, live.size.y * 0.12)),
					live.size.x * 0.87, 74.0 + 19.0 * heave, facing, due, color, WHITE, 0.95)
			"belt":
				Props.item(canvas, Props.Gear.CRATE, front, Vector2(69, 53), 0.0, facing)
				_belt_sparks(canvas, live, facing, due, light)
			"wind":
				_wind_edge(canvas, front, facing, minf(live.size.x * 0.44, 58.0), 1.0 - progress * 0.36)
				_chips(canvas, center, due, light, 7)
			"vortex":
				var count := 7 if battle.is_ultimate() else 1
				for column in count:
					var eye := center
					if count > 1:
						eye.x = live.position.x + live.size.x * (column + 0.5) / count
						eye.y += (column % 3 - 1) * 13
					for index in 5:
						var radius := 15.0 + index * minf(14.0, live.size.x / 14.0)
						_arc(canvas, eye - Vector2(0, index * 15), radius, due * 11 - index * 0.81 + column,
							4.4, 0.27, color if index % 2 else light, 4)
					_chips(canvas, eye, due * 0.27, light, 8)
			"slam":
				_cracks(canvas, live, due, light)
			"fist", "counter":
				# The straight travels between lanes. Follow frame 2, not the target lane.
				var tilt := 0.23 * (1.0 - _progress(battle))
				var hand := _socket(feet, Vector2(101, -125), facing, tilt, 0.95)
				var count := 11 if battle.is_ultimate() else 3
				for index in count:
					var knuckle := hand + Vector2(facing * (14 - index * 12), 10 - index * 10.0)
					if battle.is_ultimate():
						knuckle = Vector2(live.position.x + fposmod(index * 109.0 + progress * 57 * facing, live.size.x),
							front.y - 14 - (index % 3) * 22)
					_fist(canvas, knuckle, facing, Color(color if index % 2 else light, 1.0 - progress * 0.52))
				_chips(canvas, center, due, light, 10)
			"skate":
				var origin := front
				for index in (7 if battle.is_ultimate() else 3):
					if battle.is_ultimate():
						origin = Vector2(live.position.x + fposmod(index * 189.0 + progress * 95 * facing, live.size.x), front.y)
					var trail := origin + Vector2(facing * index * -9.0, -index * 12.0)
					_arc(canvas, trail, 21 + index * 5, (-0.87 if facing > 0 else 2.26) + 0.27 * progress, 1.75, 0.42, color if index % 2 else light, 5)
				_chips(canvas, center, due, light, 10)
			_:
				var radius := minf(live.size.x * 0.46, 136.0)
				var spread := 4.8 if part.effect == "spin" else 2.14
				for index in 3:
					_arc(canvas, front + Vector2(0, -index * 8), maxf(9.0, radius - index * 9),
						(-1.07 if facing > 0 else 2.07) + (progress * 1.2 if spread > 3.0 else 0.0),
						spread, 0.43, color if index % 2 else light, 8 - index * 2)
				_chips(canvas, center, due, light, 10)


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
			Props.item(canvas, Props.Gear.CONTAINER, point - Vector2(0, 31), size,
				0.0, 1, Color(Color.WHITE, 1.0 - due / 0.42))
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
		var hue := deep.lerp(color, 0.55 + 0.33 * clarity)
		tones.append(Color(hue.lerp(crisp, 0.23 * clarity), opacity * (0.50 + 0.38 * clarity)))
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


static func _sprite(canvas: CanvasItem, chapter: int, feet: Vector2, frame: int, facing: int, tilt: float, tint: Color) -> void:
	var row := chapter - 1
	var sheet: Texture2D = SHEETS[row / 4]
	var size := sheet.get_size() / 4.0
	var crop := Rect2(Vector2(frame, row % 4) * size, size)
	var pivot: float = [120, 120, 106, 91][frame]
	var factor := 1.10 if chapter == 8 else 0.95
	canvas.draw_set_transform(_pixel(feet), tilt * facing, Vector2(facing, 1) * factor)
	canvas.draw_texture_rect_region(sheet, Rect2(-pivot, -228, 240, 240), crop, tint)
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
