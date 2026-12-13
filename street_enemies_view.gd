extends RefCounted

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const GroundFx = preload("res://ground_fx.gd")
const LocalHumansView = preload("res://local_humans_view.gd")
const StreetMachineView = preload("res://street_machine_view.gd")
const PearlSealerView = preload("res://pearl_sealer_view.gd")
const INK := Color("17172f")
const GOLD := Color("ffdc70")
const IVORY := Color("fff2d2")
const MINT := Color("79ffee")
const ELITE_PINK := Color("ff9bea")
const EMBER := Color("ff9f73")
const AMBER := Color("ffc47a")
const QUAKE_KNOTS := [
	Vector2(-1.0, -0.30), Vector2(-0.81, -0.38), Vector2(-0.57, 0.23),
	Vector2(-0.42, 0.08), Vector2(-0.23, 0.62), Vector2(-0.06, 0.40),
	Vector2(0.17, 0.78), Vector2(0.32, 0.31), Vector2(0.58, 0.43),
	Vector2(0.78, -0.09), Vector2(1.0, -0.32),
]


static func boost(canvas: CanvasItem, feet: Vector2, time: float) -> void:
	var phase := 0.5 + 0.5 * sin(time * 3.0)
	GroundFx.ripple(canvas, feet.round(), Vector2(69, 17), Color(MINT, 0.74), phase)


static func draw_enemy(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	if foe.kind == Station.PEARL_KIND:
		PearlSealerView.draw(canvas, feet, foe.facing, foe.pose, foe._pose_time, time, Combat.street_attack("pearl"))
		return
	if foe.kind < Station.CART_KIND:
		_draw_human(canvas, feet, foe, time)
		return
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 72.0, Color(INK, 0.64))
	canvas.draw_set_transform(Vector2.ZERO)
	var warn := foe.pose == "warn"
	var moving := foe.pose in ["walk", "charge", "retreat"]
	var progress := 0.0
	if warn:
		var duration := float(Combat.street_attack(foe.street_move).get("warn", Station.MELEE_WARN))
		progress = clampf(1.0 - foe._pose_time / duration, 0.0, 1.0)
	var load := 0.0
	var hinge := 0.0
	var lift := 0.0
	if moving:
		load = 2.0 + 2.0 * sin(time * 24.0)
	if foe.pose == "hurt":
		load = 12.0 * smoothstep(0.0, 0.21, foe._pose_time)
	if foe.pose == "punch":
		load = 11.0 * smoothstep(0.0, 0.22, foe._pose_time)
	if warn:
		load = 7.0 * progress
	match foe.kind:
		Station.PATROL_KIND:
			if warn and foe.street_move in ["riposte", "forks"]:
				hinge = -9.0 * smoothstep(0.0, 1.0, progress)
			elif foe.pose == "punch":
				hinge = 22.0 * smoothstep(0.0, 0.22, foe._pose_time)
			elif foe.block_time > 0.0:
				hinge = -9.0 * smoothstep(0.0, 0.25, foe.block_time)
		Station.TOW_KIND:
			if warn:
				hinge = (-22.0 if foe.rush_return else 19.0) * smoothstep(0.0, 1.0, progress)
			elif foe.pose == "charge":
				hinge = (-22.0 if foe.rush_return else 19.0) * smoothstep(0.0, Combat.charge_time(foe), foe._pose_time)
			elif foe.pose == "punch":
				hinge = 23.0 * smoothstep(0.0, 0.22, foe._pose_time)
		Station.GURNEY_KIND:
			if warn:
				load = 22.0 * smoothstep(0.0, 1.0, progress)
			elif foe.pose == "charge":
				load = 22.0 * smoothstep(0.0, Combat.charge_time(foe), foe._pose_time)
		Station.COURIER_KIND:
			if warn:
				load = -9.0 * smoothstep(0.0, 1.0, progress)
			elif foe.pose in ["charge", "retreat"]:
				load = (14.0 if foe.pose == "charge" else -7.0) + 4.0 * sin(time * 38.0)
		Station.BROADCAST_KIND:
			if warn or foe.pose == "broadcast":
				var gain := progress * 0.6 if warn else smoothstep(0.0, 0.42, foe._pose_time)
				hinge = 0.27 * gain * sin(time * 48.0)
				load = 4.0 * gain
		Station.CONTAINER_KIND:
			if warn:
				load = -13.0 * smoothstep(0.0, 1.0, progress)
			elif foe.pose == "quake":
				load = 23.0 * smoothstep(0.0, 0.45, foe._pose_time)
	var tint := Color.WHITE
	if warn:
		tint = tint.lerp(Color("ffbe8a"), 0.18 + 0.10 * sin(time * 33.0))
	if foe.pose == "entry":
		var entry := 1.0 - foe._pose_time / Station.ELITE_ENTRY
		lift = -roundf(9.0 * pow(1.0 - entry, 2.0))
		tint = IVORY.lerp(tint, entry)
		for i in 8:
			var side := -1.0 if i % 2 == 0 else 1.0
			var shard := feet + Vector2(side * (70.0 + 72.0 * entry + i * 3.0), -110.0 + i * 13.0)
			canvas.draw_rect(Rect2(shard.round(), Vector2(7, 18 - i)), Color(ELITE_PINK, 1.0 - entry))
	if foe.pose == "hurt":
		tint = Color("ffa487")
	var reverse := foe.pose == "retreat"
	if foe.pose == "charge" or reverse:
		var direction := -foe.facing if reverse else foe.facing
		for i in [3, 2, 1]:
			canvas.draw_set_transform(feet - Vector2(29.0 * i * direction, 0), 0.08 * foe.facing, Vector2(foe.facing, 1))
			StreetMachineView.texture(canvas, foe.kind, Color(MINT if reverse else GOLD, 0.27 / i), foe.elite)
	var spin := time * (29.0 if foe.pose in ["charge", "retreat"] else 16.0) if moving else 0.0
	canvas.draw_set_transform(feet.round() + Vector2(0, lift), 0.0, Vector2(foe.facing, 1))
	StreetMachineView.drive(canvas, foe.kind, tint, foe.elite, -spin if reverse else spin, load, hinge)
	_machine_signal(canvas, foe, time, moving, load)
	if foe.pose == "punch":
		for i in 4:
			canvas.draw_rect(Rect2(62 + i * 15, -52 - i * 4, 15, 6), IVORY if i == 0 else GOLD)
	canvas.draw_set_transform(Vector2.ZERO)


static func _machine_signal(canvas: CanvasItem, foe: Combat.Fighter, time: float, moving: bool, load: float) -> void:
	var warn := foe.pose == "warn"
	var pulse := 0.4 + 0.4 * sin(time * 29.0)
	match foe.kind:
		Station.PATROL_KIND:
			if foe._style == "patrol" and foe.pose in ["idle", "walk"] and foe._recovery == 0.0:
				var rim := Vector2(61, -62) if foe.elite else Vector2(55, -64)
				canvas.draw_polyline(PackedVector2Array([
					rim + Vector2(-6, 0), rim + Vector2(2, 0), rim + Vector2(5, 5),
					rim + Vector2(4, 15), rim + Vector2(1, 23),
				]), Color(MINT, 0.65 + pulse * 0.33), 3.0)
				canvas.draw_rect(Rect2(rim + Vector2(-6, -1), Vector2(6, 2)), IVORY)
			if warn or foe.block_time > 0.0:
				var beacon := Vector2(-34, -126) if foe.elite else Vector2(-16, -126)
				canvas.draw_rect(Rect2(beacon, Vector2(8, 3)), Color(MINT, pulse))
			if foe.block_time > 0.0:
				for i in 6:
					var spark := Vector2(56, -50) + Vector2.RIGHT.rotated(TAU * i / 6.0) * (22.0 + 104.0 * (0.25 - foe.block_time))
					canvas.draw_rect(Rect2(spark.round(), Vector2(8, 5)), GOLD if i % 2 == 0 else IVORY)
		Station.TOW_KIND:
			if warn or foe.pose == "charge":
				var beacon := Vector2(30, -117) if foe.elite else Vector2(30, -119)
				canvas.draw_rect(Rect2(beacon, Vector2(8, 3)), Color(GOLD, pulse))
		Station.GURNEY_KIND:
			if warn or moving:
				var lamp := Vector2(28, -121) if foe.elite else Vector2(31, -109)
				canvas.draw_rect(Rect2(lamp + Vector2(0, load * 0.6), Vector2(12, 3)), Color(IVORY, pulse))
		Station.COURIER_KIND:
			if warn or moving:
				canvas.draw_rect(Rect2(63, -76 + load * 0.6, 4, 5), Color(GOLD, pulse))
		Station.BROADCAST_KIND:
			if warn or foe.pose == "broadcast":
				var screen := Vector2(11, -25) if foe.elite else Vector2(13, -25)
				for i in 5:
					var height := roundf(6.0 + 4.0 * sin(time * 18.0 + i))
					canvas.draw_rect(Rect2(screen + Vector2(i * 3, -height), Vector2(2, height)), MINT)
		Station.CONTAINER_KIND:
			if warn or foe.pose == "quake":
				var beacon := Vector2(39, -117) if foe.elite else Vector2(61, -103)
				canvas.draw_rect(Rect2(beacon + Vector2(0, load * 0.6), Vector2(6, 3)), Color(GOLD, pulse))


static func _draw_human(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	var local_style := foe._style in ["mummy", "shopper", "skater"]
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 49.0 if local_style else 62.0, Color("15112699"))
	var tint := Color.WHITE
	if foe.pose == "hurt":
		tint = Color("ffb9a2") if local_style else Color(1.5, 0.62, 0.62, 0.8)
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(foe.facing, 1))
	LocalHumansView.draw(canvas, foe.kind, foe._style, LocalHumansView.pose_frame(foe, time), tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func human_texture(canvas: CanvasItem, kind: int, style: String, age: float, tint: Color) -> void:
	LocalHumansView.draw(canvas, kind, style, LocalHumansView.defeat_frame(age), tint)


static func draw_floor(canvas: CanvasItem, foe: Combat.Fighter, left: float, station: Station, _time: float) -> void:
	var feet := (foe.pos - Vector2(left, 0)).round()
	if foe.pose == "entry":
		var progress := 1.0 - foe._pose_time / Station.ELITE_ENTRY
		GroundFx.ripple(canvas, feet, Vector2(57, 16).lerp(Vector2(155, 37), progress),
			Color(ELITE_PINK, 1.0 - progress), progress)
		return
	if foe.pose == "broadcast":
		var progress := 1.0 - foe._pose_time / 0.42
		for i in 3:
			var expansion := clampf(progress * 1.4 - i * 0.20, 0.02, 1.0)
			GroundFx.ripple(canvas, feet, Station.BROADCAST_RADII * expansion,
				Color(MINT, 1.0 - progress), expansion)
		return
	if foe.pose != "warn":
		return
	if foe.street_move == "broadcast":
		GroundFx.disc(canvas, feet, Station.BROADCAST_RADII, AMBER)
		return
	var strike := Combat.street_attack(foe.street_move)
	if foe.street_move == "pearl":
		_lane(canvas, feet, foe.facing, strike.min_reach, strike.reach, strike.lane, AMBER, GroundFx.SPRAY)
	elif strike.has("rush"):
		_rush_warning(canvas, feet, foe, station)
	elif foe.street_move == "container":
		_lane(canvas, feet, foe.facing, -Station.QUAKE_HALF_WIDTH,
			Station.QUAKE_REACH + Station.QUAKE_HALF_WIDTH, Station.QUAKE_LANE, EMBER, GroundFx.IMPACT)
	else:
		var lane := float(strike.get("lane", Station.MELEE_LANE))
		var reach := float(strike.get("reach", 0.0))
		_lane(canvas, feet, foe.facing, -20.0, reach, lane, EMBER, GroundFx.SWIPE)


static func draw_contact(canvas: CanvasItem, foe: Combat.Fighter, left: float) -> void:
	var charging := foe.pose == "charge"
	if charging:
		if foe.kind == Station.CART_KIND:
			return
	elif foe.pose != "punch" and foe.pose != "canopy":
		return
	var machine := foe.kind >= Station.CART_KIND
	var weighted := machine or foe._style == "heavy"
	var duration := 0.84 if foe.pose == "canopy" else 0.22
	if charging:
		duration = Combat.charge_time(foe)
	var age := maxf(0.0, duration - foe._pose_time)
	var strength := 0.88 if weighted else 0.67
	if not charging:
		strength *= 1.0 - smoothstep(0.01, 0.19 if weighted else 0.16, age)
		if strength <= 0.0:
			return
	var direction := Vector2(foe.facing, 1)
	var feet := (foe.pos - Vector2(left, 0)).round()
	var ground := feet + Vector2(-46.0 if machine else -26.0, 9.0) * direction
	var reach := 50.0 if machine else 42.0
	if charging:
		reach += 17.0 + 8.0 * sin(age * 22.0)
	_contact_sweep(canvas, ground, direction, reach, 1.0 if charging else 3.5, strength)
	if charging and (machine or foe._style == "skater"):
		var second := ground + Vector2(-12.0, -7.0) * direction
		_contact_sweep(canvas, second, direction, reach * 0.71, -2.0, strength * 0.65)
	for i in (4 if weighted else 3):
		var footfall := fposmod(age * 9.0 + i * 0.23, 1.0) if charging else minf(age * 4.8 + i * 0.16, 1.0)
		var chip := ground + Vector2(-reach * (0.24 + 0.60 * footfall), (i % 3 - 1) * 5.0 + footfall * 4.0) * direction
		var radius := 2.0 + 0.65 * (i % 3)
		var tint := Color(AMBER, strength * sin(PI * footfall) * 0.55)
		canvas.draw_colored_polygon(PackedVector2Array([chip + Vector2(-radius * 1.8, 0.5) * direction,
			chip + Vector2(-radius * 0.25, -radius * 0.64) * direction,
			chip + Vector2(radius, 0.0) * direction, chip + Vector2(0.0, radius * 0.49)]), tint)


static func _contact_sweep(canvas: CanvasItem, start: Vector2, direction: Vector2, reach: float,
		bend: float, strength: float) -> void:
	var shade := Color(INK, 0.48 * strength)
	var spark := Color(AMBER, 0.63 * strength)
	var dust := Color(AMBER, 0.25 * strength)
	canvas.draw_polygon(PackedVector2Array([
		start + Vector2(-reach, bend) * direction,
		start + Vector2(-reach * 0.66, bend - 1.5) * direction,
		start + Vector2(-reach * 0.31, -2.6) * direction, start,
		start + Vector2(-reach * 0.27, 4.3) * direction,
		start + Vector2(-reach * 0.62, bend + 3.1) * direction,
	]), PackedColorArray([Color(dust, 0.0), dust, spark, shade, shade, dust]))


static func _rush_warning(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, station: Station) -> void:
	var speed := Combat.charge_speed(foe)
	var travel := Station.charge_distance(foe.pos.x, foe.facing, foe.kind, station.enemy_right,
		station.enemy_left, speed * Combat.charge_time(foe))
	var back := Station.CART_HALF_WIDTH
	var lane := Station.CART_LANE
	var shift := foe._rush_lane - foe.pos.y
	if foe.rush_return and travel > 0.0 and not is_zero_approx(shift):
		# The rear stays level, the body of the pass bends, then the nose levels out.
		var turn := minf(travel, absf(shift) * speed / Station.TOW_TURN_SPEED)
		var rise := signf(shift) * turn / speed * Station.TOW_TURN_SPEED
		var rear_seam := GroundFx.JOIN_RIGHT if foe.facing == 1 else GroundFx.JOIN_LEFT
		var nose_seam := GroundFx.JOIN_LEFT if foe.facing == 1 else GroundFx.JOIN_RIGHT
		_lane(canvas, feet, foe.facing, -back, 0.0, lane, AMBER, GroundFx.RUSH, 0.0, rear_seam)
		_lane(canvas, feet, foe.facing, 0.0, turn, lane, AMBER, GroundFx.RUSH, rise, rear_seam | nose_seam)
		var end_of_turn := feet + Vector2(turn * foe.facing, rise)
		_lane(canvas, end_of_turn, foe.facing, 0.0, travel + back - turn, lane, AMBER, GroundFx.RUSH, 0.0, nose_seam)
	else:
		_lane(canvas, feet, foe.facing, -back, travel + back, lane, AMBER, GroundFx.RUSH)


static func quake(canvas: CanvasItem, feet: Vector2, direction: int, time: float) -> void:
	var half_width := Station.QUAKE_HALF_WIDTH
	var lane := Station.QUAKE_LANE
	_quake_glow(canvas, feet, Vector2(half_width, lane), direction, time)
	var crest := PackedVector2Array()
	var glow := PackedVector2Array()
	var ash := PackedVector2Array()
	var trailing := PackedVector2Array()
	for knot: Vector2 in QUAKE_KNOTS:
		var y := knot.x * lane
		var taper := 1.0 - absf(knot.x)
		var tremor := 3.8 * sin(time * 9.0 + knot.x * 12.0) * taper
		var x := knot.y * half_width + tremor
		crest.append(feet + Vector2(x * direction, y))
		ash.append(feet + Vector2(lerpf(x, -half_width, 0.035 + 0.66 * taper) * direction, y))
		trailing.append(feet + Vector2((x - 0.35 - 6.0 * taper) * direction, y))
		glow.append(feet + Vector2(lerpf(x, half_width, 0.08 + 0.32 * taper) * direction, y))
	for i in range(crest.size() - 1):
		# Each strip has a soft trailing edge and an incandescent lip along the crack.
		canvas.draw_polygon(PackedVector2Array([ash[i], ash[i + 1], crest[i + 1], crest[i]]),
			PackedColorArray([Color(INK, 0.03), Color(INK, 0.03), Color(INK, 0.88), Color(INK, 0.88)]))
		canvas.draw_polygon(PackedVector2Array([glow[i], glow[i + 1], crest[i + 1], crest[i]]),
			PackedColorArray([Color(EMBER, 0.03), Color(EMBER, 0.03), Color(EMBER, 0.73), Color(EMBER, 0.73)]))
		canvas.draw_polygon(PackedVector2Array([trailing[i], trailing[i + 1], crest[i + 1], crest[i]]),
			PackedColorArray([Color(EMBER, 0.25), Color(EMBER, 0.25), IVORY, IVORY]))
	for i in range(1, crest.size() - 1):
		var drift := 0.52 + 0.33 * sin(time * 11.0 + i * 2.7)
		var x := lerpf(crest[i].x, feet.x - half_width * direction, drift * 0.65)
		var chip := Vector2(x, crest[i].y + 5.0 * sin(i * 2.7 + time * 7.0))
		var scale := 1.7 + float(i % 3) * 0.55
		var shard := PackedVector2Array([
			chip + Vector2(-scale * 1.4 * direction, 0.0),
			chip + Vector2(scale * 0.4 * direction, -scale * 0.85),
			chip + Vector2(scale * direction, scale * 0.3),
			chip + Vector2(-scale * 0.25 * direction, scale * 0.72),
		])
		canvas.draw_colored_polygon(shard, Color(AMBER if i % 3 == 0 else EMBER, 0.32 + drift * 0.48))


static func _quake_glow(canvas: CanvasItem, feet: Vector2, half_size: Vector2, direction: int, time: float) -> void:
	var rows := PackedFloat32Array([-1.0, -0.93, -0.60, -0.21, 0.12, 0.54, 0.93, 1.0])
	var dust := Color("8b7184")
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var triangles := PackedInt32Array()
	# The rift is narrower than the strike. Feather this glow inside the full hit area.
	for i in rows.size():
		var y := rows[i]
		var swell := sin(y * 11.0 + time * 8.0)
		var feather := 4.2 + 1.7 * swell
		var tail := -half_size.x + feather
		var lead := half_size.x - (8.4 - feather)
		var taper := i == 0 or i == rows.size() - 1
		var trail_strength := 0.04 if taper else 0.24 + 0.05 * swell
		var lead_strength := 0.04 if taper else 0.24 - 0.05 * swell
		for x in [-half_size.x, tail, lead, half_size.x]:
			points.append(feet + Vector2(x * direction, y * half_size.y))
		var warmth := 1.0 - smoothstep(0.20, 1.0, absf(y))
		var tail_tint := dust.lerp(EMBER, warmth * (0.35 + 0.16 * swell))
		var lead_tint := dust.lerp(EMBER, warmth * (0.72 - 0.19 * swell))
		colors.append_array(PackedColorArray([Color(dust, 0.025), Color(tail_tint, trail_strength),
			Color(lead_tint, lead_strength), Color(dust, 0.025)]))
		if i > 0:
			for j in 3:
				var at := (i - 1) * 4 + j
				triangles.append_array(PackedInt32Array([at, at + 1, at + 4, at + 1, at + 5, at + 4]))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), triangles, points, colors)


static func _lane(canvas: CanvasItem, feet: Vector2, direction: int, start: float, end: float,
		lane: float, tint: Color, style: int, rise: float = 0.0, join: int = 0) -> void:
	var x := feet.x + (start if direction == 1 else -end)
	var y := feet.y - lane + (rise if direction == -1 else 0.0)
	GroundFx.lane(canvas, Rect2(x, y, end - start, lane * 2.0), tint, style, direction,
		-1.0, direction * rise, join)
