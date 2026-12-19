extends RefCounted

const PortView = preload("res://port_view.gd")
const CoastView = preload("res://coast_view.gd")
const DaduView = preload("res://dadu_view.gd")
const TunghaiView = preload("res://tunghai_view.gd")
const Combat = preload("res://combat.gd")
const NightHumansView = preload("res://night_humans_view.gd")
const PlazaKingpinView = preload("res://plaza_kingpin_view.gd")
const PlazaBouncerView = preload("res://plaza_bouncer_view.gd")
const PlazaDancerView = preload("res://plaza_dancer_view.gd")
const StationHumansView = preload("res://station_humans_view.gd")
const Station = preload("res://station.gd")
const LocalHumansView = preload("res://local_humans_view.gd")
const StreetMachineView = preload("res://street_machine_view.gd")
const PearlSealerView = preload("res://pearl_sealer_view.gd")
const INK := Color("17172f")
const GOLD := Color("ffdc70")
const IVORY := Color("fff2d2")
const MINT := Color("79ffee")
const ELITE_PINK := Color("ff9bea")
const EMBER := Color("ff9f73")
const HumanFx = preload("res://mob_human_fx.gd")
const MachineFx = preload("res://mob_machine_fx.gd")
const BossVfx = preload("res://boss_vfx.gd")
const CONTACT := preload("res://assets/fx/mob_contact_vfx.png")


static func armor_sparks(canvas: CanvasItem, feet: Vector2, facing: int, time: float) -> void:
	var center := feet + Vector2(-22 * facing, -80)
	var frame := 8 + posmod(floori(time * 16.0), 2)
	BossVfx.draw(canvas, MachineFx.SHEET, center, frame, facing, 0.0, Vector2.ONE, Color("8cdfff"))


static func jelly_notice(enemies: Array[Combat.Fighter], show_title := true) -> String:
	var title := ""
	for foe in enemies:
		if foe.kind == Station.MINI_KIND:
			if foe.pose == "warn":
				return "小雞腳凍　跳壓！上下閃開"
			if title.is_empty():
				title = "小雞腳凍"
		elif foe.kind == Station.JELLY_KIND:
			title = "雞腳凍王"
			if foe.pose in ["inflate", "split"]:
				return "買十送一！"
			if foe.pose == "warn":
				match foe.street_move:
					"slap_left": return "雞腳凍王　左掌橫掃！退後"
					"slap_right": return "雞腳凍王　右掌橫掃！退後"
					_: return "雞腳凍王　跳壓！上下閃開"
	return title if show_title else ""


static func guardian_frame(pose: String, move: String, remaining: float, time: float) -> int:
	match pose:
		"walk": return 1
		"warn":
			if move != "hush" or remaining <= 0.2:
				return 4
			return 2 if remaining > 0.6 else 3
		"throw", "punch": return 5
		"hurt", "launched": return 6
		"knocked_down": return 7
		"idle":
			var phase := fposmod(time, 2.0)
			if phase >= 1.36:
				return 8
			if phase >= 0.72:
				return 1
	return 0


static func jelly_frame(kind: int, pose: String, move := "") -> int:
	var mini := kind == Station.MINI_KIND
	match pose:
		"warn": return 1 if mini or move == "jelly_jump" else 3
		"charge": return 2
		"land": return 1 if mini else 5
		"punch": return 4
		"inflate": return 6
		"split": return 7
		"hurt", "launched", "knocked_down", "defeated": return 1 if mini else 8
	return 0


static func draw_jelly(canvas: CanvasItem, feet: Vector2, kind: int, facing: int,
		frame: int, height: float, tint := Color.WHITE) -> void:
	var mini := kind == Station.MINI_KIND
	canvas.draw_set_transform(feet, 0, Vector2(1, 0.14))
	canvas.draw_circle(Vector2.ZERO, (37 if mini else 74) - height * 0.12, Color(INK, 0.55 * tint.a))
	canvas.draw_set_transform(Vector2.ZERO)
	feet.y -= height
	if mini:
		feet.y -= 28 if frame == 1 else 38
		DaduView.draw(canvas, DaduView.EXTRAS, frame, feet, facing, tint)
	else:
		if frame in [6, 7]:
			DaduView.draw(canvas, DaduView.EXTRAS, 3, feet - Vector2(0, 281), -1)
		DaduView.draw(canvas, DaduView.KING, frame, feet, facing, tint)


static func _draw_port_enemy(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	var passenger := foe.kind == Station.PASSENGER_KIND
	var frame := 0
	match foe.pose:
		"entry":
			if passenger:
				frame = 0 if foe._pose_time > 0.35 else 1
		"walk": frame = 1 if passenger else 1 + floori(time * 7) % 2
		"warn": frame = 2 if passenger and foe._pose_time > 0.44 else 3
		"charge": frame = 4
		"land": frame = 5
		"hurt", "knocked_down": frame = 5 if passenger else 6
	canvas.draw_set_transform(feet, 0, Vector2(1, 0.14))
	canvas.draw_circle(Vector2.ZERO, 50, Color(INK, 0.55))
	canvas.draw_set_transform(Vector2.ZERO)
	PortView.draw(canvas, PortView.PASSENGER if passenger else PortView.SON, frame,
		feet - Vector2(0, foe.height), foe.facing)


static func draw_enemy(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float, stop := -1) -> void:
	if foe.kind in [Station.PASSENGER_KIND, Station.SON_KIND]:
		_draw_port_enemy(canvas, feet, foe, time)
		return
	if foe.kind == Station.GUARDIAN_KIND:
		canvas.draw_set_transform(feet, 0, Vector2(1, 0.14))
		canvas.draw_circle(Vector2.ZERO, 60, Color(INK, 0.55))
		canvas.draw_set_transform(Vector2.ZERO)
		var frame := guardian_frame(foe.pose, foe.street_move, foe._pose_time, time)
		CoastView.draw(canvas, CoastView.GUARDIAN, frame, feet, foe.facing)
		return
	if foe.kind in [Station.JELLY_KIND, Station.MINI_KIND]:
		var frame := jelly_frame(foe.kind, foe.pose, foe.street_move)
		draw_jelly(canvas, feet, foe.kind, foe.facing, frame, foe.height)
		return
	if foe.kind in [Station.KIOSK_KIND, Station.GHOST_KIND]:
		_draw_tunghai(canvas, feet, foe, time)
		return
	var night_human := NightHumansView.variant(stop, foe.kind, foe._style)
	if night_human:
		NightHumansView.draw(canvas, feet, foe, time, night_human)
		return
	if PlazaKingpinView.applies(stop, foe.kind, foe._style):
		PlazaKingpinView.draw(canvas, feet, foe, time)
		return
	if PlazaBouncerView.applies(stop, foe.kind, foe._style):
		PlazaBouncerView.draw(canvas, feet, foe, time)
		return
	if PlazaDancerView.applies(stop, foe.kind, foe._style):
		PlazaDancerView.draw(canvas, feet, foe, time)
		return
	if StationHumansView.applies(stop, foe.kind):
		StationHumansView.draw(canvas, feet, foe, time)
		return
	if foe.kind == Station.PEARL_KIND:
		PearlSealerView.draw(canvas, feet, foe.facing, foe.pose, foe._pose_time, time, Combat.street_attack("pearl"))
		MachineFx.draw(canvas, feet, foe.kind, foe.facing, foe.pose, foe._pose_time, time, foe.street_move, foe.elite)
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
	canvas.draw_set_transform(Vector2.ZERO)
	MachineFx.draw(canvas, feet, foe.kind, foe.facing, foe.pose, foe._pose_time, time, foe.street_move, foe.elite)


static func _draw_tunghai(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	var ghost := foe.kind == Station.GHOST_KIND
	canvas.draw_set_transform(feet, 0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 51 if ghost else 62, Color(INK, 0.6))
	canvas.draw_set_transform(Vector2.ZERO)
	var frame := 0
	match foe.pose:
		"entry": frame = 0 if ghost or foe._pose_time > Station.ELITE_ENTRY * 0.6 else 1
		"walk": frame = 1 if ghost else 2
		"warn": frame = 3 if ghost or foe.street_move == "ram" else 4
		"charge": frame = 2 if ghost else 6
		"punch": frame = 4 if ghost else 5
		"hurt", "launched", "knocked_down": frame = 5 if ghost else 7
		"wait": frame = 6
	if ghost and frame < 6:
		feet.y -= roundf(13 + 7 * sin(time * 4))
	TunghaiView.draw(canvas, TunghaiView.GHOST if ghost else TunghaiView.KIOSK, frame, feet, foe.facing)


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
	var frame := LocalHumansView.pose_frame(foe, time)
	LocalHumansView.draw(canvas, foe.kind, foe._style, frame, tint)
	canvas.draw_set_transform(Vector2.ZERO)
	HumanFx.draw(canvas, feet, foe, frame)


static func human_texture(canvas: CanvasItem, kind: int, style: String, age: float, tint: Color) -> void:
	LocalHumansView.draw(canvas, kind, style, LocalHumansView.defeat_frame(age), tint)


static func draw_contact(canvas: CanvasItem, foe: Combat.Fighter, left: float) -> void:
	if foe.kind in [Station.GHOST_KIND, Station.JELLY_KIND, Station.MINI_KIND, Station.GUARDIAN_KIND, Station.PASSENGER_KIND, Station.SON_KIND]:
		return
	var feet := (foe.pos - Vector2(left, 0)).round()
	var frame: int
	match foe.pose:
		"charge":
			frame = posmod(floori((Combat.charge_time(foe) - foe._pose_time) * 18.0), 4)
		"punch", "canopy":
			var age := (0.84 if foe.pose == "canopy" else 0.22) - foe._pose_time
			var heavy := foe._style == "heavy" or foe.street_move == "forks"
			var duration := 0.19 if heavy else 0.16
			if age >= duration:
				return
			frame = clampi(floori(age / duration * 4), 0, 3)
			if heavy:
				BossVfx.draw(canvas, CONTACT, feet, 4 + frame, foe.facing)
				return
		_:
			return
	var heel := 46 if foe.kind >= Station.CART_KIND else 26
	BossVfx.draw(canvas, CONTACT, feet + Vector2(-heel * foe.facing, 3), frame, foe.facing)


static func quake(canvas: CanvasItem, feet: Vector2, direction: int, time: float) -> void:
	# The moving hit area stays legible behind the narrower pixel fissure.
	_quake_glow(canvas, feet, Vector2(Station.QUAKE_HALF_WIDTH, Station.QUAKE_LANE), direction, time)
	BossVfx.draw(canvas, CONTACT, feet, 8 + posmod(floori(time * 16.0), 4), direction)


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
