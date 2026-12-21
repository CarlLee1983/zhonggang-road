extends RefCounted

const Textures = preload("res://district_textures.gd")
const PortView = preload("res://port_view.gd")
const CoastView = preload("res://coast_view.gd")
const DaduView = preload("res://dadu_view.gd")
const TunghaiView = preload("res://tunghai_view.gd")
const ChaomaView = preload("res://chaoma_view.gd")
const SeventhView = preload("res://seventh_view.gd")
const BossView = preload("res://boss_view.gd")
const Props = preload("res://boss_props.gd")
const Battle = preload("res://chapter_boss.gd")
const HeroView = preload("res://hero_view.gd")
const BossVfx = preload("res://boss_vfx.gd")
# 0–3 primary attack, 4–7 secondary, 8–9 charge, 10 dizzy, 11 hit, 12–15 enrage.
const EFFECTS := {
	3: "res://assets/fx/spirit_vfx.png",
	4: "res://assets/fx/mechanic_vfx.png",
	5: "res://assets/fx/boxer_vfx.png",
	6: "res://assets/fx/spirit_vfx.png",
	7: "res://assets/fx/captain_vfx.png",
	8: "res://assets/fx/crane_vfx.png",
}
const INK := Color("20182b")
const WHITE := Color("fff6d8")
const MINT := Color("a6ffe4")
const PALETTES := {
	3: [Color("bf9fff"), Color("ff9569")],
	4: [Color("ffac51"), Color("8fceff")],
	5: [Color("ffcf50"), Color("ff9856")],
	6: [Color("72ddbd"), Color("c9ed78")],
	7: [Color("66d0f2"), Color("ffc070")],
	8: [Color("ef9448"), Color("72f2f6")],
}


static func draw_floor(canvas: CanvasItem, battle: Battle, _offset: Vector2) -> void:
	if battle.phase in ["warn", "active"] and battle.is_ultimate():
		canvas.draw_rect(Rect2(0, 0, 1280, 720), Color(INK, 0.37))


static func _port_frame(battle: Battle, elapsed: float) -> int:
	var progress := _progress(battle)
	var punch := battle.move in ["arm_sweep", "hook", "conveyor"]
	match battle.phase:
		"enrage":
			if battle.tier == 3 and progress < 0.20:
				return 8 # The titan kneels before the gold armour powers up.
			if progress < 0.38:
				return 0
			return 1 if progress < 0.65 else 2
		"warn": return 3 if punch else 6
		"active": return 4 if punch else 7
		"recover": return 5 if punch else 1
	return 1 + posmod(int(elapsed * 3.0), 2)


static func _pose(battle: Battle, boss, elapsed: float) -> Vector4:
	if battle.chapter == 6:
		return _wind_pose(battle, boss, elapsed)
	if battle.chapter == 8 and battle.tier > 1:
		return Vector4(0, 0, _port_frame(battle, elapsed), 0)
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
			if battle.move in ["container_drop", "twin_containers", "collapse"]:
				tilt = -0.12 * weight
		"active":
			frame = BossView.STRIKE_B if boss.pose == "kick" or weight >= 0.55 else BossView.STRIKE_A
			tilt = 0.23 * (1.0 - weight)
		"recover":
			frame = BossView.RECOVER if weight < 0.72 else BossView.IDLE_B
			tilt = (0.34 if battle.is_ultimate() else 0.23) * (1.0 - weight)
		"enrage":
			frame = BossView.WINDUP_B if weight < 0.35 else BossView.STRIKE_A
			shift.x += sin(battle.time * 52.0) * (5 + 2 * battle.tier)
			shift.y -= sin(weight * PI) * 19.0
			tilt = -0.14 * sin(weight * PI)
	return Vector4(shift.x, shift.y, frame, tilt)


static func _wind_pose(battle: Battle, boss, elapsed: float) -> Vector4:
	var progress := _progress(battle)
	var frame := 0
	var reach := 0.0
	match battle.phase:
		"approach":
			if elapsed > 0 and boss.pose == "walk":
				frame = int(elapsed * 5.0) % 2
		"warn":
			frame = 1 if battle.move == "gust" else 2
			reach = -12.0 * progress
		"active":
			match battle.move:
				"wind_blade":
					frame = 3
					reach = 18.0 * sin(progress * PI)
				"gust":
					frame = 5
					reach = 42.0 * sin(progress * PI)
				_:
					frame = 6
		"recover":
			frame = 4 if progress < 0.75 else 0
		"enrage":
			frame = 2 if progress < 0.35 else 6
	return Vector4(reach * boss.facing, 0, frame, 0)


static func draw_jam_intro(canvas: CanvasItem, feet: Vector2, facing: int, time: float) -> void:
	# Stagger the vehicles below and beside the title before they converge.
	const MERGE := 0.95
	if time < MERGE:
		var t := clampf((time - 0.32) / (MERGE - 0.32), 0.0, 1.0)
		var spread := 1.0 - t * t
		ChaomaView.draw(canvas, feet + Vector2(-facing * 17, -135) * spread, facing, 1, 1, Color.WHITE, 0.50)
		ChaomaView.draw(canvas, feet + Vector2(facing * 342, -39) * spread, facing, 2, 2, Color.WHITE, 0.62)
		ChaomaView.draw(canvas, feet + Vector2(facing * 133, 19) * spread, facing, 3, 2, Color.WHITE, 0.62)
	else:
		var frame := 0 if time < 1.17 else (1 if time < 1.42 else 2)
		var scale := lerpf(0.83, 1.0, smoothstep(MERGE, 1.58, time))
		ChaomaView.draw(canvas, feet, facing, 4, frame, Color.WHITE, scale)
	var flash := 1.0 - absf(time - MERGE) / 0.15
	if flash > 0.0:
		BossVfx.draw(canvas, Textures.art(EFFECTS[4]), feet - Vector2(0, 81), 11, facing, 0.0,
			Vector2.ONE * (2.0 + flash), Color(WHITE, flash))


static func _beast_frame(battle: Battle, boss, elapsed: float) -> int:
	match battle.phase:
		"approach":
			return 3 if boss.pose == "walk" and int(elapsed * 5.0) % 2 == 1 else 1
		"enrage":
			return 2
		"warn":
			return 3 if battle.move == "traffic_charge" else 4
		"active":
			if battle.move == "traffic_charge":
				return 6
			for part in battle.strike_tells():
				if battle.time < part.at:
					return 4
				if battle.time < part.at + part.length + 0.08:
					return 5
			return 5
		"recover":
			return 0 if _progress(battle) < 0.78 else 1
	return 1


static func swan_scale(time: float) -> float:
	return lerpf(0.48, 1.0, smoothstep(0.74, 1.89, time))


static func draw_swan_intro(canvas: CanvasItem, feet: Vector2, facing: int, time: float) -> void:
	var frame := 0
	if time >= 0.74:
		frame = 3
	elif time >= 0.55:
		frame = 2
	elif time >= 0.35:
		frame = 1
	SeventhView.draw(canvas, feet, facing, 4, frame, Color.WHITE, swan_scale(time))
	var distance := lerpf(195, 164, smoothstep(0.25, 0.72, time))
	var chick := 0 if time < 0.25 else (1 if time < 0.72 else 2)
	SeventhView.draw(canvas, feet + Vector2(-facing * distance, 11), facing, 3, chick)


static func _swan_frame(battle: Battle, boss, elapsed: float) -> int:
	match battle.phase:
		"approach":
			return int(maxf(0.0, elapsed) * 5.0) % 2 if boss.pose == "walk" else 0
		"warn":
			match battle.move:
				"wing_guard": return 3 if _progress(battle) < 0.5 else 4
				"rampage": return 9
				"low_rush": return 2
				_: return 6
		"active":
			match battle.move:
				"peck": return 7 if _progress(battle) < 0.65 else 8
				"wing_guard": return 5 if int(battle.time * 6) % 2 == 0 else 4
				"rampage": return 9 if battle.time > 0.35 and battle.time < 0.82 else 10
				_: return 10 if battle.time < 0.33 else 8
		"enrage":
			return 9
		"recover":
			return 11 if _progress(battle) < 0.8 else 0
	return 0


static func draw_brood(canvas: CanvasItem, battle: Battle, offset: Vector2, resting := false) -> void:
	var feet := battle.brood_pos if battle.brood_pos != Vector2.ZERO else Vector2(1199, 611)
	feet -= offset
	feet.x = clampf(feet.x, 28, 1252)
	var frame := 0
	if resting or battle.phase == "recover":
		frame = 3
	elif battle.phase == "enrage" or (battle.phase == "warn" and battle.move == "wing_guard"):
		frame = 2
	canvas.draw_set_transform(feet, 0, Vector2(1, 0.18))
	canvas.draw_circle(Vector2.ZERO, 26, Color("15112688"))
	canvas.draw_set_transform(Vector2.ZERO)
	SeventhView.draw(canvas, feet, battle.direction, 3, frame)


static func _cow_frame(battle: Battle, boss, elapsed: float) -> int:
	match battle.phase:
		"approach":
			return 1 + int(elapsed * 5.0) % 2 if elapsed > 0 and boss.pose == "walk" else 0
		"warn":
			match battle.move:
				"counter": return 0
				"horn_charge": return 5
				_: return 3
		"active":
			if battle.move == "horn_charge":
				return 6
			if battle.move == "counter" and battle.active_zones().is_empty():
				return 0
			if battle.is_ultimate() and battle.active_zones().is_empty():
				return 3
			return 4
		"enrage":
			return 5 if _progress(battle) < 0.4 else 3
		"recover":
			return 8 if _progress(battle) < 0.78 else 0
	return 0


static func _aunt_frame(battle: Battle, boss, elapsed: float) -> int:
	match battle.phase:
		"approach":
			return int(elapsed * 5.0) % 2 if boss.pose == "walk" and elapsed > 0 else 0
		"warn":
			match battle.move:
				"oar_sweep": return 2
				"anchor": return 5
				"geyser": return 4
				"tidal_wave": return 4 if battle.time < 0.91 else 5
		"active":
			match battle.move:
				"oar_sweep": return 3
				"geyser": return 4
				_: return 6
		"enrage":
			return 5 if _progress(battle) < 0.6 else 6
	return 0


static func draw_chief(canvas: CanvasItem, battle: Battle, boss, offset: Vector2, elapsed: float, hit: bool) -> void:
	if battle.chapter == 3:
		var swan_tint := Color(1.4, 0.69, 0.61) if hit else Color.WHITE
		SeventhView.draw(canvas, boss.pos - offset, boss.facing, 4, _swan_frame(battle, boss, elapsed), swan_tint)
		return
	if battle.chapter == 4:
		var beast_frame := 7 if hit else _beast_frame(battle, boss, elapsed)
		ChaomaView.draw(canvas, boss.pos - offset, boss.facing, 4, beast_frame, Color(1.4, 0.69, 0.61) if hit else Color.WHITE)
		return
	if battle.chapter == 5:
		var cow_frame := 7 if hit else _cow_frame(battle, boss, elapsed)
		TunghaiView.draw(canvas, TunghaiView.COW, cow_frame, boss.pos - offset, boss.facing)
		return
	if battle.chapter == 7:
		var aunt_frame := 7 if hit else _aunt_frame(battle, boss, elapsed)
		CoastView.draw(canvas, CoastView.AUNT, aunt_frame, boss.pos - offset, boss.facing)
		return
	if battle.chapter == 8 and battle.tier > 1:
		var cel := _port_frame(battle, elapsed)
		var sheet := PortView.TITAN if battle.tier == 2 or cel == 8 else PortView.GOLD
		if hit and battle.phase != "enrage":
			cel = 0
		PortView.draw(canvas, sheet, cel, boss.pos - offset, boss.facing)
		return
	var pose := _pose(battle, boss, elapsed)
	var feet: Vector2 = boss.pos - offset + Vector2(pose.x, pose.y)
	var frame := BossView.HURT if hit else int(pose.z)
	var tilt := pose.w
	var weight := _progress(battle)
	var tint := Color.WHITE
	if battle.tier > 1:
		var face: Color = PALETTES[battle.chapter][1]
		tint = Color.WHITE.lerp(face, 0.20 if battle.tier == 2 else 0.36)
	if hit:
		tint = Color(1.4, 0.69, 0.61)
	if battle.chapter == 6:
		DaduView.draw(canvas, DaduView.WIND, 7 if hit else frame, feet, boss.facing, tint)
		return
	BossView.draw(canvas, (battle.chapter + 1) * 3, feet, frame, boss.facing, tilt, tint)
	_draw_equipment(canvas, battle, feet, frame, boss.facing, tilt, weight, offset)


static func draw_effects(canvas: CanvasItem, battle: Battle, boss, hero, offset: Vector2) -> void:
	if battle.chapter == 3:
		_swan_effects(canvas, battle, boss, offset)
		_feedback(canvas, battle, hero, offset)
		draw_brood(canvas, battle, offset)
		return
	if battle.chapter == 4:
		_beast_effects(canvas, battle, boss, offset)
		_feedback(canvas, battle, hero, offset)
		return
	if battle.chapter == 5:
		_cow_effects(canvas, battle, boss, offset)
		_feedback(canvas, battle, hero, offset)
		return
	if battle.chapter == 7:
		_coast_effects(canvas, battle, boss, offset)
		_feedback(canvas, battle, hero, offset)
		return
	var pose := _pose(battle, boss, 0.0)
	var feet: Vector2 = boss.pos - offset + Vector2(pose.x, pose.y)
	var frame := int(pose.z)
	var facing: int = boss.facing
	var sheet: Texture2D = Textures.art(EFFECTS[battle.chapter])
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
			var height := 145 if battle.chapter == 8 and battle.tier > 1 else 76
			BossVfx.draw(canvas, sheet, feet - Vector2(0, height), 12 + tick % 4, facing)
	if battle.phase in ["warn", "active", "recover"]:
		var sockets := _strike_socket(battle, feet, frame, facing, pose.w, weight)
		_draw_strikes(canvas, battle, sockets, facing, offset, sheet)
	_feedback(canvas, battle, hero, offset)


static func _cow_effects(canvas: CanvasItem, battle: Battle, boss, offset: Vector2) -> void:
	var feet: Vector2 = boss.pos - offset
	var facing: int = boss.facing
	var sheet: Texture2D = Textures.art(EFFECTS[5])
	var tick := int(battle.time * 12)
	match battle.phase:
		"warn":
			# The bell moves with the chest in guard, crouch and punch windup.
			var bell := Vector2(-3, -115)
			if battle.move == "counter":
				bell = Vector2(29, -113)
			elif battle.move == "horn_charge":
				bell = Vector2(58, -47)
			var center := feet + bell * Vector2(facing, 1)
			var scale := 0.50 + 0.25 * _progress(battle)
			BossVfx.draw(canvas, sheet, center, 8 + tick % 2, facing, 0, Vector2.ONE * scale, Color("ffcf50"))
		"active":
			if battle.move == "horn_charge":
				var rear := feet - Vector2(70 * facing, 100)
				BossVfx.draw(canvas, sheet, rear, tick % 4, facing, 0, Vector2.ONE * 0.75, Color("ffcf50"))
			else:
				var fist := feet + Vector2(136 * facing, -142)
				_draw_strikes(canvas, battle, PackedVector2Array([fist, fist]), facing, offset, sheet)
		"recover":
			for i in 3:
				var angle := battle.time * 6.0 + i * TAU / 3.0
				var star := feet + Vector2(facing * 42 + cos(angle) * 35, -225 + sin(angle) * 9)
				BossVfx.draw(canvas, sheet, star, 10, facing)
		"enrage":
			BossVfx.draw(canvas, sheet, feet - Vector2(0, 96), 12 + tick % 4, facing)


static func _beast_effects(canvas: CanvasItem, battle: Battle, boss, offset: Vector2) -> void:
	var feet: Vector2 = boss.pos - offset
	var facing: int = boss.facing
	var tick := int(battle.time * 12)
	var sheet: Texture2D = Textures.art(EFFECTS[4])
	match battle.phase:
		"warn":
			var point := Vector2(130, -94) if battle.move == "traffic_charge" else Vector2(102, -274)
			BossVfx.draw(canvas, sheet, feet + point * Vector2(facing, 1), 8 + tick % 2, facing)
		"active":
			for part in battle.strike_tells():
				var area := _local(battle.strike_area(part), offset)
				if not area.has_area():
					continue
				var frame := mini(3, int(4.0 * (battle.time - part.at) / part.length))
				if battle.is_ultimate():
					_lane_strikes(canvas, battle, area, offset, sheet, facing, frame)
				elif part.effect == "charge":
					BossVfx.draw(canvas, sheet, feet - Vector2(facing * 113, 45), 4 + tick % 4, facing, 0, Vector2.ONE * 0.75)
				else:
					BossVfx.draw(canvas, sheet, area.get_center() - Vector2(0, 60), 4 + frame, facing)
		"recover":
			for index in 3:
				var angle := battle.time * 6.0 + index * TAU / 3.0
				BossVfx.draw(canvas, sheet, feet + Vector2(cos(angle) * 47, -266 + sin(angle) * 10), 10, facing)
		"enrage":
			BossVfx.draw(canvas, sheet, feet - Vector2(0, 132), 12 + tick % 4, facing, 0.0, Vector2.ONE * 1.5)


static func _swan_effects(canvas: CanvasItem, battle: Battle, boss, offset: Vector2) -> void:
	var feet: Vector2 = boss.pos - offset
	var sheet: Texture2D = Textures.art(EFFECTS[3])
	var tick := int(battle.time * 12)
	match battle.phase:
		"warn":
			var point := feet + Vector2(108 * battle.direction, -131)
			BossVfx.draw(canvas, sheet, point, 8 + tick % 2, battle.direction, 0, Vector2.ONE * 0.68)
		"active":
			for part in battle.strike_tells():
				var area := _local(battle.strike_area(part), offset)
				if not area.has_area():
					continue
				var travel := _travel_direction(part, battle.direction)
				if battle.is_ultimate():
					_lane_strikes(canvas, battle, area, offset, sheet, travel, tick)
				else:
					var center := area.get_center() - Vector2(0, 40)
					BossVfx.draw(canvas, sheet, center, 4 + tick % 4, travel, 0, Vector2.ONE * 0.52)
		"recover":
			for i in 3:
				var angle := battle.time * 6.0 + i * TAU / 3.0
				var star := feet + Vector2(60 * boss.facing + cos(angle) * 35, -251 + sin(angle) * 9)
				BossVfx.draw(canvas, sheet, star, 10, boss.facing)
		"enrage":
			BossVfx.draw(canvas, sheet, feet - Vector2(0, 80), 12 + tick % 4, boss.facing)


static func _coast_effects(canvas: CanvasItem, battle: Battle, boss, offset: Vector2) -> void:
	var feet: Vector2 = boss.pos - offset
	var facing: int = boss.facing
	if battle.phase == "recover":
		for index in 3:
			var angle := battle.time * 6.0 + index * TAU / 3.0
			var star := feet + Vector2(cos(angle) * 35, -239 + sin(angle) * 9)
			BossVfx.draw(canvas, Textures.art(EFFECTS[7]), star, 10, facing)
	if battle.phase == "warn" and battle.move == "anchor":
		CoastView.draw(canvas, CoastView.EXTRAS, 6, feet + Vector2(67 * facing, -95), facing, Color.WHITE, 0.5)
	if battle.phase != "active":
		return
	var parts := battle.strike_tells()
	for part in parts:
		var live := battle.strike_area(part)
		var age: float = battle.time - part.at
		if not live.has_area():
			# Keep the basket at the turnaround point between the two passes.
			if part.effect == "anchor" and part.group == 0 and age >= part.length and battle.time < parts.back().at:
				CoastView.draw(canvas, CoastView.EXTRAS, 8, part.to - offset - Vector2(0, 42), facing, Color.WHITE, 0.46)
			continue
		var center := live.get_center() - offset
		var progress: float = age / part.length
		match part.effect:
			"anchor":
				var lift := 43.0 + 52.0 * sin(progress * PI)
				CoastView.draw(canvas, CoastView.EXTRAS, 7, center - Vector2(0, lift),
					_travel_direction(part, facing), Color.WHITE, 0.5)
			"wave":
				# Both passes stay inside the dangerous band, leaving the refuge visible.
				var frame := 7 if progress < 0.75 else 8
				var bounds: Rect2 = CoastView.FRAMES[CoastView.EXTRAS][frame][1]
				var scale := (live.size.y - 4.0) / bounds.size.y
				var shift := maxf(0, live.size.x - bounds.size.x * scale) * 0.5
				CoastView.draw(canvas, CoastView.EXTRAS, frame, center + Vector2(shift, 0), facing, Color.WHITE, scale)
				if shift > 10.0:
					CoastView.draw(canvas, CoastView.EXTRAS, frame, center - Vector2(shift, 0), facing, Color.WHITE, scale)
			"geyser":
				var scale := 0.65 + progress * 0.4
				BossVfx.draw(canvas, BossVfx.MUSEUM, center - Vector2(0, 92),
					8 if progress < 0.45 else 9, facing, 0, Vector2.ONE * scale)
			"oar":
				BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(114 * facing, -62),
					int(progress * 4), facing, 0, Vector2.ONE * 0.54)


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
	if battle.chapter == 6:
		var fan := feet + Vector2(facing * (50 if frame == 1 else 86), -146)
		return PackedVector2Array([fan, fan])
	if battle.chapter == 8 and battle.tier > 1:
		var hand := Vector2(110 * facing, -140)
		if frame == 6:
			hand = Vector2(78 * facing, -258 if battle.tier == 2 else -212)
		elif frame == 4:
			hand = Vector2(170 * facing, -135 if battle.tier == 2 else -112)
		return PackedVector2Array([feet + hand, feet + hand])
	var grip := BossView.socket((battle.chapter + 1) * 3, frame, feet, facing, tilt)
	var boom := _boom_pose(battle, weight)
	var tip := grip.round() + Vector2(boom.y * facing, 0).rotated(boom.x * facing) + Vector2(0, boom.z)
	return PackedVector2Array([grip, tip])


static func _draw_equipment(canvas: CanvasItem, battle: Battle, feet: Vector2, frame: int, facing: int,
		tilt: float, weight: float, offset: Vector2) -> void:
	var grip := BossView.socket(27, frame, feet, facing, tilt)
	var boom := _boom_pose(battle, weight)
	var eye := Props.boom(canvas, grip, boom.x * facing, facing, boom.y, boom.z)
	if battle.move != "hook" or battle.phase != "active" or not _released(battle, "hook"):
		Props.hook(canvas, eye, sin(weight * PI) * -0.28 * facing, facing)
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
		Props.hook(canvas, rest, -0.5 * battle.direction, battle.direction)


static func _travel_direction(part: Dictionary, fallback: int) -> int:
	if is_equal_approx(part.to.x, part.from.x):
		return fallback
	return 1 if part.to.x > part.from.x else -1


static func contact_direction(battle: Battle, facing: int) -> int:
	# A returning basket and the swan's second pass travel against the initial tell.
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
			"hook":
				var head := front - Vector2(0, 24)
				BossVfx.draw(canvas, sheet, front - forward * 42, loop, travel, 0.0, Vector2.ONE * 0.66)
				Props.hook(canvas, head, -0.5 * travel, travel)
			"belt":
				BossVfx.draw(canvas, sheet, front - forward * 38, loop, travel, 0.0, Vector2.ONE * 0.55)
				Props.item(canvas, Props.Gear.CRATE, front, Vector2(69, 53), 0.0, travel)
			"wind":
				var scale := 1.0 if battle.move == "gust" else 0.64
				BossVfx.draw(canvas, sheet, center - Vector2(0, 74 * scale), loop, travel, 0.0, Vector2.ONE * scale)
			"vortex":
				if battle.is_ultimate():
					_lane_strikes(canvas, battle, live, offset, sheet, travel, frame)
				elif part.damage == 0:
					DaduView.draw(canvas, DaduView.EXTRAS, 6, center - Vector2(0, 110), travel, Color(Color.WHITE, 0.58))
				else:
					# Only the live damage part adds the bright, narrower eye.
					var scale := live.size.x / 218.0
					DaduView.draw(canvas, DaduView.EXTRAS, 7, center - Vector2(0, 112 * scale),
						travel, Color.WHITE, scale)
			"fist", "counter":
				BossVfx.draw(canvas, sheet, grip + forward * 18, frame, facing)
				if part.effect == "counter":
					BossVfx.draw(canvas, sheet, grip + forward * 74, 4 + frame, facing)
				if battle.is_ultimate():
					_lane_strikes(canvas, battle, live, offset, sheet, travel, frame)
			"steel":
				BossVfx.draw(canvas, sheet, tip + Vector2(14 * facing, 28), frame, facing)


static func _lane_strikes(canvas: CanvasItem, battle: Battle, live: Rect2, offset: Vector2,
		sheet: Texture2D, facing: int, frame: int) -> void:
	var count := 9 if battle.chapter == 5 else 7
	if battle.chapter == 6:
		count = 12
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
			6:
				# Keep both funnel silhouettes inside the live band, clear of either refuge.
				var scale := (live.size.y - 4.0) / 225.0
				DaduView.draw(canvas, DaduView.EXTRAS, 6 + beat % 2, point, facing, Color.WHITE, scale)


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
			BossVfx.draw(canvas, Textures.art(EFFECTS[8]), point - Vector2(0, 55 * scale), 4 + frame, 1, 0.0, Vector2.ONE * scale)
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
		BossVfx.draw(canvas, Textures.art(EFFECTS[battle.chapter]), point, 11, hero.facing, 0.0, Vector2.ONE * power)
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
