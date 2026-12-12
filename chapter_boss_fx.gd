extends RefCounted

const Battle = preload("res://chapter_boss.gd")
const SHEETS := [preload("res://assets/chiefs0.png"), preload("res://assets/chiefs1.png")]
const FIGHTERS = preload("res://assets/fighters.png")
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
		var refuge := _local(battle.safe_lane, offset)
		canvas.draw_rect(refuge, Color(MINT, 0.22))
		for x in range(ceili(refuge.position.x + 20), floori(refuge.end.x - 12), 32):
			var toward := 1.0 if refuge.get_center().y > 600.0 else -1.0
			_arrow(canvas, Vector2(x, refuge.get_center().y), Vector2(0, toward), MINT)
	for part: Dictionary in battle.strike_tells():
		var zone := _local(part.mark, offset)
		var hue := color if part.group == 0 else WHITE
		_floor_pattern(canvas, zone, part, battle, hue, live)
		var area := _local(battle.strike_area(part), offset)
		if area.has_area():
			canvas.draw_rect(area, Color(hue, 0.38 if part.damage > 0 else 0.13))
			_floor_edge(canvas, area, hue, 0.92)


static func _floor_pattern(canvas: CanvasItem, zone: Rect2, part: Dictionary, battle: Battle, color: Color, live: bool) -> void:
	canvas.draw_rect(zone, Color(INK, 0.24 if live else 0.41))
	_floor_edge(canvas, zone, color, 0.47 if live else 0.88)
	var drop: bool = part.effect in ["box", "geyser", "collapse", "slam"]
	var drift: Vector2 = (part.to - part.from).normalized()
	var direction := Vector2.DOWN if drop else (drift if drift != Vector2.ZERO else Vector2(battle.direction, 0))
	if part.effect == "vortex":
		direction = Vector2.ZERO
	var center := zone.get_center()
	var travel: Vector2 = part.to - part.from
	var slanted := absf(travel.x) > 1.0 and absf(travel.y) > 1.0
	for x in range(ceili(zone.position.x + 14), floori(zone.end.x - 12), 32):
		var alpha := (0.42 if live else 0.82) * (0.73 + 0.27 * sin(battle.time * 13 - x * 0.025))
		if direction == Vector2.ZERO:
			_arrow(canvas, Vector2(x, center.y), Vector2(signf(center.x - x), 0), Color(color, alpha))
		else:
			var y: float = center.y
			if slanted:
				var edge := inverse_lerp(zone.position.x, zone.end.x, float(x)) - 0.5
				y += edge * travel.y * signf(travel.x)
			_arrow(canvas, Vector2(x, y), direction, Color(color, alpha))
		if drop and zone.size.y > 48.0:
			_block(canvas, Vector2(x, zone.position.y + 12), Vector2(5, 4), Color(color, alpha))


static func _floor_edge(canvas: CanvasItem, zone: Rect2, color: Color, alpha: float) -> void:
	for x in range(ceili(zone.position.x), ceili(zone.end.x), 17):
		var width := minf(10.0, zone.end.x - x)
		if width <= 0:
			continue
		canvas.draw_rect(Rect2(x, zone.position.y, width, 2), Color(color, alpha))
		canvas.draw_rect(Rect2(x, zone.end.y - 2, width, 2), Color(color, alpha))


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


static func draw_effects(canvas: CanvasItem, battle: Battle, boss, hero, offset: Vector2) -> void:
	var feet: Vector2 = boss.pos - offset
	var palette: Array = PALETTES[battle.chapter]
	var color: Color = palette[0]
	var light: Color = palette[1]
	var weight := _progress(battle)
	match battle.phase:
		"warn":
			_charge(canvas, battle, feet, weight, color, light)
		"active":
			_tool(canvas, battle, feet, weight, light)
		"recover":
			var top := feet - Vector2(0, 225)
			for index in 3:
				var angle := battle.time * 6.0 + index * TAU / 3.0
				_spark(canvas, top + Vector2(cos(angle) * 35, sin(angle) * 9), 5 + 3 * sin(angle), Color(WHITE, 1.0 - weight * 0.73))
			if battle.duration() >= 1.2:
				for index in 4:
					var drift := fposmod(battle.time * 25 + index * 7, 29.0)
					_block(canvas, feet + Vector2((index - 1.5) * 15, -133 - drift), Vector2(5, 4), Color(light, 1.0 - drift / 29.0))
			_tool(canvas, battle, feet, 1.0 - weight, color)
		"enrage":
			_phase_change(canvas, battle, feet, weight, color, light)
	if battle.phase in ["warn", "active"]:
		_draw_strikes(canvas, battle, offset, color, light)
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
				_water(canvas, splash, power * (52 + (index % 2) * 22), Color(color, power), Color(light, power))
		8:
			_tool(canvas, battle, feet, power, color)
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
	_tool(canvas, battle, feet, weight, light)
	if battle.move == "counter":
		var front := feet + Vector2(facing * 54, -110)
		for index in 3:
			_arc(canvas, front, 24 + weight * 9 + index * 8, -1.45 if facing > 0 else 1.69, 2.7, 1.70,
				Color(light, 0.9 - index * 0.18), 3)
		return
	if battle.chapter in [3, 5]:
		for index in 4:
			var skid := feet + Vector2(-facing * (25 + index * 19), -index * 10)
			_block(canvas, skid, Vector2(12 + index * 4, 4), Color(color, weight * (1.0 - index * 0.16)))
	elif battle.chapter == 6:
		for index in 4:
			_arc(canvas, feet - Vector2(0, index * 25), 37 + weight * 37 + index * 11,
				weight * 5.0 + index * 0.8, 2.8, 0.28, Color(color, 0.5 + weight * 0.38), 4)
	for index in 3:
		var point := feet + Vector2(facing * (39 + index * 17), -211 - (index % 2) * 6)
		_arrow(canvas, point, Vector2(facing, 0), WHITE if index == int(weight * 8) % 3 else light)


static func _tool(canvas: CanvasItem, battle: Battle, feet: Vector2, weight: float, color: Color) -> void:
	var facing := float(battle.direction)
	var winding := battle.phase == "warn"
	match battle.chapter:
		4, 7:
			var wrench := battle.chapter == 4
			var lift := weight if winding else 1.0 - weight
			var angle := facing * (-1.06 - lift * 0.88 if winding else 0.56 - lift * 1.18)
			if battle.move == "wrench_spin" and not winding:
				angle = facing * weight * TAU
			var handle := feet + Vector2((55 - 18 * lift) * facing, -97 - 40 * lift)
			canvas.draw_set_transform(_pixel(handle), angle, Vector2(facing, 1))
			canvas.draw_rect(Rect2(-15, -6, 95 if wrench else 134, 13), INK)
			canvas.draw_rect(Rect2(-12, -3, 88 if wrench else 128, 6), Color("adc4d1") if wrench else Color("c2874e"))
			if wrench:
				canvas.draw_rect(Rect2(57, -16, 19, 32), color)
				canvas.draw_rect(Rect2(74, -16, 16, 10), color)
				canvas.draw_rect(Rect2(74, 6, 16, 10), color)
			else:
				canvas.draw_rect(Rect2(82, -14, 42, 28), INK)
				canvas.draw_rect(Rect2(85, -10, 35, 19), color)
				canvas.draw_rect(Rect2(86, -10, 30, 3), WHITE)
			canvas.draw_set_transform(Vector2.ZERO)
		8:
			var shoulder := feet + Vector2(facing * 33, -151)
			var reach := shoulder + Vector2(facing * (33 + 48 * weight), -18 - 53 * weight)
			canvas.draw_line(_pixel(shoulder), _pixel(reach), INK, 17)
			canvas.draw_line(_pixel(shoulder), _pixel(reach), color, 10)
			_block(canvas, reach, Vector2(14, 14), WHITE)
			canvas.draw_line(_pixel(reach), _pixel(reach + Vector2(0, 31 + 12 * weight)), WHITE, 2)
			_arc(canvas, reach + Vector2(3, 28 + 12 * weight), 10, 0.0, PI, 1.0, color, 4)
		_:
			if battle.is_ultimate():
				_spark(canvas, feet + Vector2(facing * 63, -125), 12 + weight * 14, color)


static func _draw_strikes(canvas: CanvasItem, battle: Battle, offset: Vector2, color: Color, light: Color) -> void:
	for part: Dictionary in battle.strike_tells():
		var due: float = battle.time - part.at if battle.phase == "active" else battle.time - battle.duration() - part.at
		var live := _local(battle.strike_area(part), offset)
		if part.effect in ["box", "collapse"]:
			_falling_cargo(canvas, _local(part.mark, offset), part.effect == "collapse", due, color)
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
				_tire(canvas, front, progress * TAU * 3.0, light)
			"anchor", "hook":
				var head := front - Vector2(0, 13)
				var base := battle.origin - offset - Vector2(0, 109)
				_chain(canvas, base, head, color)
				_anchor(canvas, head, light, part.effect == "hook")
			"geyser":
				_water(canvas, center, 100.0 * sin(progress * PI), color, light)
			"wave":
				for index in 4:
					_water(canvas, center + Vector2((index - 1.5) * 28.0, 10 * index), 49.0 + 17.0 * index, color, WHITE)
			"belt":
				_crate(canvas, front, Vector2(75, 53), color)
				for index in 4:
					_block(canvas, center - Vector2(facing * index * 19, -12), Vector2(9, 4), light)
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
				var count := 11 if battle.is_ultimate() else 3
				for index in count:
					var knuckle := front + Vector2(facing * (17 - index * 12), -13 - index * 15.0)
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


static func _falling_cargo(canvas: CanvasItem, mark: Rect2, many: bool, due: float, color: Color) -> void:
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
			_block(canvas, point, shadow, Color(INK, 0.7))
			_crate(canvas, point - Vector2(0, height + 31), size, color)
		else:
			_crate(canvas, point - Vector2(0, 31), size, Color(color, 1.0 - due / 0.42))
			_chips(canvas, point, due, WHITE, 8)


static func _fist(canvas: CanvasItem, point: Vector2, facing: int, color: Color) -> void:
	for index in 3:
		var trail := point - Vector2(facing * (13 + index * 11), index * 5)
		_block(canvas, trail, Vector2(27 + index * 8, 4), Color(color, color.a * (0.82 - index * 0.22)))
	_block(canvas, point, Vector2(30, 22), Color(INK, color.a))
	_block(canvas, point + Vector2(-4 * facing, 0), Vector2(19, 16), color)
	for index in 3:
		_block(canvas, point + Vector2(10 * facing, -6 + index * 6), Vector2(7, 4), Color(WHITE, color.a))


static func _tire(canvas: CanvasItem, pos: Vector2, angle: float, light: Color) -> void:
	canvas.draw_set_transform(_pixel(pos), angle)
	var outline := PackedVector2Array([Vector2(-21, -11), Vector2(-11, -21), Vector2(11, -21), Vector2(21, -11),
		Vector2(21, 11), Vector2(11, 21), Vector2(-11, 21), Vector2(-21, 11), Vector2(-21, -11)])
	canvas.draw_polyline(outline, INK, 13)
	canvas.draw_polyline(outline, Color("757889"), 5)
	canvas.draw_line(Vector2(-16, 0), Vector2(16, 0), light, 4)
	canvas.draw_line(Vector2(0, -16), Vector2(0, 16), light, 4)
	canvas.draw_set_transform(Vector2.ZERO)


static func _chain(canvas: CanvasItem, from: Vector2, to: Vector2, color: Color) -> void:
	for index in 14:
		var point := from.lerp(to, index / 14.0)
		point.y += sin(PI * index / 14.0) * 18
		_block(canvas, point, Vector2(8 if index % 2 else 5, 5), color)


static func _anchor(canvas: CanvasItem, pos: Vector2, color: Color, hook: bool) -> void:
	_block(canvas, pos, Vector2(10, 43), INK)
	_block(canvas, pos, Vector2(5, 39), WHITE)
	_block(canvas, pos + Vector2(0, -12), Vector2(24, 5), color)
	_arc(canvas, pos + Vector2(0, 12), 21, 0.0, PI if not hook else 2.45, 0.53, color, 6)
	for side in ([-1] if hook else [-1, 1]):
		_arrow(canvas, pos + Vector2(side * 21, 4), Vector2.UP, WHITE)


static func _water(canvas: CanvasItem, point: Vector2, height: float, color: Color, light: Color) -> void:
	for index in 5:
		var rise := height * (1.0 - absf(index - 2.0) * 0.23)
		var base := point + Vector2((index - 2.0) * 10, 0)
		canvas.draw_line(_pixel(base), _pixel(base - Vector2(0, rise)), Color(color, 0.77), 10)
		_block(canvas, base - Vector2(0, rise), Vector2(9, 6), light)
		if rise > 19.0:
			_block(canvas, base + Vector2(5, -rise - 13), Vector2(4, 5), Color(WHITE, 0.76))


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


static func _crate(canvas: CanvasItem, pos: Vector2, size: Vector2, color: Color) -> void:
	_block(canvas, pos, size, Color(INK, color.a))
	_block(canvas, pos, size - Vector2(8, 8), color)
	var ribs := int(size.x / 13)
	for index in ribs:
		var x := pos.x - size.x * 0.5 + 10 + index * 12
		_block(canvas, Vector2(x, pos.y), Vector2(3, size.y - 13), Color(INK, color.a * 0.46))
	for x in [-1, 1]:
		for y in [-1, 1]:
			_block(canvas, pos + (size * 0.5 - Vector2(8, 8)) * Vector2(x, y), Vector2(7, 6), Color(WHITE, color.a))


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
		canvas.draw_texture_rect_region(FIGHTERS, Rect2(-90, -166, 180, 180), Rect2(362, 0, 362, 362), Color(MINT, power * 0.54))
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


static func _arrow(canvas: CanvasItem, point: Vector2, aim: Vector2, color: Color) -> void:
	var cross := aim.orthogonal() * 5
	var back := point - aim * 4
	var tip := _pixel(point + aim * 5)
	canvas.draw_line(_pixel(back + cross), tip, color, 3)
	canvas.draw_line(tip, _pixel(back - cross), color, 3)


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
