extends RefCounted

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const MobPixelArt = preload("res://mob_pixel_art.gd")
const FIGHTERS = preload("res://assets/fighters.png")
const StreetMachineView = preload("res://street_machine_view.gd")
const INK := Color("17172f")
const GOLD := Color("ffdc70")
const IVORY := Color("fff2d2")
const MINT := Color("79ffee")
const ELITE_PINK := Color("ff9bea")


static func boost(canvas: CanvasItem, feet: Vector2, time: float) -> void:
	_ring(canvas, feet, Vector2(69, 17), MINT, time, 26)


static func draw_enemy(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	if foe.kind < Station.CART_KIND:
		_draw_human(canvas, feet, foe, time)
		return
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 72.0, Color(INK, 0.64))
	canvas.draw_set_transform(Vector2.ZERO)
	var warn := foe.pose == "warn"
	var moving := foe.pose in ["walk", "charge", "retreat"]
	var bob := roundf(sin(time * 22.0) * 2.0) if moving else 0.0
	var jitter := roundf(sin(time * 48.0) * 2.0) if warn else 0.0
	var lift := 0.0
	var tilt := 0.0
	if foe.pose == "hurt":
		tilt = -0.13
	elif foe.pose in ["punch", "charge", "quake"]:
		tilt = 0.08
	elif warn:
		tilt = -0.06
		if foe.street_move == "riposte":
			tilt = -0.11
		elif foe.street_move == "container":
			lift = -7.0 * clampf(1.0 - foe._pose_time / 0.9, 0, 1)
		elif foe.street_move == "gurney":
			bob = -5.0
	var tint := Color.WHITE
	if warn:
		tint = tint.lerp(Color("ffbe8a"), 0.18 + 0.10 * sin(time * 33.0))
	if foe.pose == "entry":
		var progress := 1.0 - foe._pose_time / Station.ELITE_ENTRY
		lift = -roundf(9.0 * pow(1.0 - progress, 2.0))
		tint = IVORY.lerp(tint, progress)
		for i in 8:
			var side := -1.0 if i % 2 == 0 else 1.0
			var shard := feet + Vector2(side * (70.0 + 72.0 * progress + i * 3.0), -110.0 + i * 13.0)
			canvas.draw_rect(Rect2(shard.round(), Vector2(7, 18 - i)), Color(ELITE_PINK, 1.0 - progress))
	if foe.pose == "hurt":
		tint = Color("ffa487")
	if foe.pose in ["charge", "retreat"]:
		var direction := foe.facing if foe.pose == "charge" else -foe.facing
		for i in [3, 2, 1]:
			canvas.draw_set_transform(feet - Vector2(29.0 * i * direction, 0), tilt * foe.facing, Vector2(foe.facing, 1))
			StreetMachineView.texture(canvas, foe.kind, Color(MINT if foe.pose == "retreat" else GOLD, 0.27 / i), foe.elite)
	canvas.draw_set_transform(feet + Vector2(jitter, bob + lift), tilt * foe.facing, Vector2(foe.facing, 1))
	StreetMachineView.texture(canvas, foe.kind, tint, foe.elite)
	_machine_signal(canvas, foe, time, moving)
	if foe.pose == "punch":
		for i in 4:
			canvas.draw_rect(Rect2(62 + i * 15, -52 - i * 4, 15, 6), IVORY if i == 0 else GOLD)
	canvas.draw_set_transform(Vector2.ZERO)


static func _machine_signal(canvas: CanvasItem, foe: Combat.Fighter, time: float, moving: bool) -> void:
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
				canvas.draw_rect(Rect2(lamp, Vector2(12, 3)), Color(IVORY, pulse))
		Station.COURIER_KIND:
			if warn or moving:
				canvas.draw_rect(Rect2(63, -76, 4, 5), Color(GOLD, pulse))
		Station.BROADCAST_KIND:
			if warn or foe.pose == "broadcast":
				var screen := Vector2(11, -25) if foe.elite else Vector2(13, -25)
				for i in 5:
					var height := roundf(6.0 + 4.0 * sin(time * 18.0 + i))
					canvas.draw_rect(Rect2(screen + Vector2(i * 3, -height), Vector2(2, height)), MINT)
		Station.CONTAINER_KIND:
			if warn or foe.pose == "quake":
				var beacon := Vector2(39, -117) if foe.elite else Vector2(61, -103)
				canvas.draw_rect(Rect2(beacon, Vector2(6, 3)), Color(GOLD, pulse))


static func _draw_human(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	var stride := sin(time * 19.0 + foe.kind)
	var frame := 0
	var bob := roundf(sin(time * 5.0 + foe.kind) * 2.0)
	var tilt := 0.0
	var tint := Color.WHITE
	match foe.pose:
		"walk":
			frame = int(stride > -0.45)
			bob = roundf(absf(stride) * 5.0)
		"warn":
			tilt = -0.16
		"punch", "charge":
			frame = 2
			tilt = 0.10
		"hurt":
			tilt = -0.32
			tint = Color(1.5, 0.62, 0.62, 0.8)
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 62, Color("15112699"))
	canvas.draw_set_transform(feet - Vector2(0, bob), tilt * foe.facing, Vector2(foe.facing, 1))
	human_texture(canvas, foe.kind, foe._style, frame, time, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func human_texture(canvas: CanvasItem, kind: int, style: String, frame: int, time: float, tint: Color) -> void:
	var source := Rect2(frame * 362, kind * 362, 362, 362)
	var anchor := 79 if frame == 2 else 90
	var sprite_origin := Vector2(-anchor, -166)
	var head := sprite_origin + Vector2([88, 102, 80][frame], 36)
	if style == "dash" and kind == 1:
		var flutter := roundi(sin(time * 23.0) * 2.0)
		MobPixelArt.runner_scarf(canvas, head + Vector2(-13, 22), flutter, tint)
	canvas.draw_texture_rect_region(FIGHTERS, Rect2(sprite_origin, Vector2(180, 180)), source, tint)
	if style == "dash":
		MobPixelArt.runner_helmet(canvas, head, kind, tint)
	elif style == "heavy":
		var hand: Vector2 = sprite_origin + [Vector2(125, 85), Vector2(128, 85), Vector2(149, 76)][frame]
		MobPixelArt.bruiser_gear(canvas, head, hand, tint)


static func draw_floor(canvas: CanvasItem, foe: Combat.Fighter, left: float, station: Station, time: float) -> void:
	var feet := (foe.pos - Vector2(left, 0)).round()
	if foe.pose == "entry":
		var progress := 1.0 - foe._pose_time / Station.ELITE_ENTRY
		_ring(canvas, feet, Vector2(57, 16).lerp(Vector2(155, 37), progress),
			Color(ELITE_PINK, 1.0 - progress), time, 38)
		return
	if foe.pose == "broadcast":
		var progress := 1.0 - foe._pose_time / 0.42
		for i in 3:
			var expansion := clampf(progress * 1.4 - i * 0.20, 0.02, 1.0)
			_ring(canvas, feet, Station.BROADCAST_RADII * expansion, Color(MINT, 1.0 - progress), time, 40)
		return
	if foe.pose != "warn":
		return
	if foe.street_move == "broadcast":
		canvas.draw_set_transform(feet, 0, Vector2(1, Station.BROADCAST_RADII.y / Station.BROADCAST_RADII.x))
		canvas.draw_circle(Vector2.ZERO, Station.BROADCAST_RADII.x, Color(INK, 0.44))
		canvas.draw_set_transform(Vector2.ZERO)
		_ring(canvas, feet, Station.BROADCAST_RADII, IVORY, time, 48)
		return
	var strike := Combat.street_attack(foe.street_move)
	var travel := Combat.charge_speed(foe) * Combat.charge_time(foe)
	var reach := float(strike.get("reach", 0.0))
	var lane := float(strike.get("lane", Station.MELEE_LANE))
	var back := 20.0
	if strike.has("rush"):
		travel = Station.charge_distance(foe.pos.x, foe.facing, foe.kind, station.enemy_right, station.enemy_left, travel)
		back = Station.CART_HALF_WIDTH
		reach = travel + back
		lane = Station.CART_LANE
	elif foe.street_move == "container":
		back = Station.QUAKE_HALF_WIDTH
		reach = Station.QUAKE_REACH + back
		lane = Station.QUAKE_LANE
	if foe.rush_return and travel > 0.0:
		var shift := foe._rush_lane - foe.pos.y
		_lane(canvas, feet, foe.facing, -back, 0, lane, 0.0)
		var turn := minf(travel, absf(shift) * Combat.charge_speed(foe) / Station.TOW_TURN_SPEED)
		var rise := signf(shift) * turn / Combat.charge_speed(foe) * Station.TOW_TURN_SPEED
		if turn > 0.0:
			_lane(canvas, feet, foe.facing, 0.0, turn, lane, rise)
		_lane(canvas, feet + Vector2(turn * foe.facing, rise), foe.facing, 0, reach - turn, lane, 0.0)
	else:
		_lane(canvas, feet, foe.facing, -back, reach, lane, 0.0)
	if foe.street_move == "container":
		for i in 8:
			var x := fposmod(i * 35.0 + time * 89.0, reach) * foe.facing
			var y := sin(i * 2.3) * (lane - 7.0)
			canvas.draw_rect(Rect2((feet + Vector2(x, y - 7.0)).round(), Vector2(5, 5)), GOLD)


static func quake(canvas: CanvasItem, feet: Vector2, direction: int, time: float) -> void:
	for i in 12:
		var y := lerpf(-Station.QUAKE_LANE, Station.QUAKE_LANE, float(i) / 11.0)
		var wave := feet + Vector2((-sin(float(i) * 2.6 + time * 68.0) * 17.0) * direction, y)
		canvas.draw_rect(Rect2(wave.round() - Vector2(7, 5), Vector2(14, 10)), Color(INK, 0.85))
		canvas.draw_rect(Rect2(wave.round() - Vector2(5, 3), Vector2(11, 6)), IVORY if i % 3 == 0 else GOLD)
		canvas.draw_rect(Rect2((wave + Vector2(-direction * (14 + i % 3 * 8), 4)).round(), Vector2(6, 3)), Color(GOLD, 0.55))


static func _ring(canvas: CanvasItem, feet: Vector2, radii: Vector2, color: Color, time: float, count: int) -> void:
	for i in count:
		var at := (feet + Vector2.RIGHT.rotated(TAU * i / count) * radii).round()
		var tint := Color(color, color.a * (1.0 if (i + int(time * 18)) % 4 == 0 else 0.68))
		canvas.draw_rect(Rect2(at - Vector2(4, 2), Vector2(8, 4)), tint)


static func _lane(canvas: CanvasItem, feet: Vector2, direction: int, start: float, end: float, lane: float, rise: float) -> void:
	canvas.draw_set_transform(feet, 0, Vector2(direction, 1))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(start, -lane), Vector2(end, rise - lane), Vector2(end, rise + lane), Vector2(start, lane),
	]), Color(INK, 0.40))
	for x in range(ceili(start), floori(end) - 4, 14):
		var y := roundf(rise * (x - start) / maxf(1.0, end - start))
		canvas.draw_rect(Rect2(x, y - lane, 8, 3), IVORY)
		canvas.draw_rect(Rect2(x, y + lane - 3, 8, 3), IVORY)
	canvas.draw_set_transform(Vector2.ZERO)
