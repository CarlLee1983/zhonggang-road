extends RefCounted

## Ground marks consume the combat geometry. Dust, fragments and arcs are decorative.

const BossMotion = preload("res://boss_motion.gd")
const BossVfx = preload("res://boss_vfx.gd")
const Ink = preload("res://strike_ink.gd")

const Props = preload("res://boss_props.gd")
const MuseumBoss = preload("res://museum_boss.gd")
const ATLAS = preload("res://assets/chiefs0.png")
const HeroView = preload("res://hero_view.gd")
const GroundFx = preload("res://ground_fx.gd")
const PIVOTS := [120.0, 120.0, 106.0, 91.0]
const INK := Color("171625")
const GOLD := Color("ffc361")
const BONE := Color("fff4d9")
const EARTH := Color("ec793c")
const FOSSIL := Color("ae5d42")
const DUST := Color("d5ad87")
const MINT := Color("93fff0")
const PIXEL := 3.0


static func draw_floor(canvas: CanvasItem, battle: MuseumBoss, offset: Vector2) -> void:
	if battle.phase not in ["warn", "active"]:
		return
	if battle.move == "meteors":
		_draw_craters(canvas, battle, offset)
		return

	var zone := Rect2(battle.zone.position - offset, battle.zone.size)
	var live := battle.phase == "active"
	var progress := clampf(battle.time / battle.duration(), 0.0, 1.0) if live else -1.0
	match battle.move:
		"tail":
			GroundFx.lane(canvas, zone, GOLD.lerp(BONE, 0.42) if live else GOLD, GroundFx.SWIPE,
				battle.direction, progress)
		"pounce":
			GroundFx.lane(canvas, zone, Color(GOLD, 0.56) if live else GOLD, GroundFx.RUSH, battle.direction)
			if live:
				var front := battle.pounce_front()
				GroundFx.lane(canvas, Rect2(front.position - offset, front.size), BONE, GroundFx.RUSH,
					battle.direction, progress)
				var feet := battle.pounce_position() - offset
				var lift := 78.0 * sin(progress * PI)
				for index in range(4, 0, -1):
					var trail := minf(absf(feet.x + offset.x - battle.origin.x), index * 25.0)
					_sprite(canvas, feet - Vector2(battle.direction * trail, lift - 5.0 * index), 3,
						battle.direction, 0.14, Color(GOLD, (5 - index) * 0.09))
		"stomp":
			if live:
				var front := battle.wave_front()
				var local := Rect2(front.position - offset, front.size)
				GroundFx.lane(canvas, local, EARTH.lerp(BONE, 0.52), GroundFx.IMPACT, battle.direction, progress)
				_draw_cracks(canvas, battle, offset)
				if local.has_area():
					_fault_front(canvas, local, progress)
			else:
				GroundFx.lane(canvas, zone, EARTH.lerp(GOLD, 0.55), GroundFx.IMPACT, battle.direction)


static func _draw_cracks(canvas: CanvasItem, battle: MuseumBoss, offset: Vector2) -> void:
	var ground := battle.origin - offset
	var travel := minf(battle.time * MuseumBoss.WAVE_SPEED, MuseumBoss.WAVE_REACH)
	var toward := float(battle.direction)
	var distance := 0.0
	var index := 0
	var point := ground
	var depth := 5.0
	var grain := [-4.0, 1.0, 13.0, 9.0, -8.0, -11.0, 10.0, 1.0, 6.0, -12.0, 0.0, 7.0, -4.0, 12.0, -10.0, 4.0]
	while distance < travel:
		var width := 12.0 + 7.0 * (index * 11 % 5)
		var reached := minf(distance + width, travel)
		var end_y := lerpf(point.y, ground.y + float(grain[index % grain.size()]), (reached - distance) / width)
		var end := Vector2(ground.x + toward * reached, end_y)
		var heat := 1.0 - clampf((travel - reached) / 119.0, 0.0, 1.0)
		var next_depth := 1.5 + 1.1 * (index % 3) + 2.6 * heat
		_fault_lip(canvas, point, end, depth, next_depth, heat)
		if index % 3 == 1 and reached == distance + width:
			var side := 1.0 if index % 2 else -1.0
			var elbow := end + Vector2(-toward * (4.0 + index % 4 * 3.0), side * 11.0)
			var fork := elbow + Vector2(-toward * (9.0 + index % 5 * 4.0), side * (7.0 + index % 3 * 4.0))
			_fault_lip(canvas, end, elbow, next_depth * 0.69, 1.7, heat * 0.65)
			_fault_lip(canvas, elbow, fork, 1.7, 0.3, heat * 0.42)
		point = end
		depth = next_depth
		distance = reached
		index += 1


static func _fault_front(canvas: CanvasItem, area: Rect2, progress: float) -> void:
	# The hot lip follows the current collision strip, including the short
	# clipped entry and exit. Its ends feather into uninterrupted pavement.
	var side := 0.10 * sin(progress * 8.5)
	var path := PackedVector2Array()
	for p: Vector2 in [Vector2(0.60, 0.04), Vector2(0.31, 0.24), Vector2(0.48 + side, 0.45),
		Vector2(0.28, 0.64), Vector2(0.39, 0.84), Vector2(0.73, 0.96), Vector2(0.62, 0.82),
		Vector2(0.55, 0.65), Vector2(0.79 + side, 0.45), Vector2(0.58, 0.22)]:
		path.append(area.position + p * area.size)
	var glint := EARTH.lerp(BONE, 0.70)
	canvas.draw_polygon(path, PackedColorArray([Color(EARTH, 0), Color(EARTH, 0.49),
		Color(glint, 0.84), Color(BONE, 0.85), Color(EARTH, 0.58), Color(EARTH, 0),
		Color(EARTH, 0.62), Color(EARTH, 0.75), Color(glint, 0.84), Color(EARTH, 0.50)]))


static func _fault_lip(canvas: CanvasItem, start: Vector2, end: Vector2, near: float, far: float, heat: float) -> void:
	var rim := PackedVector2Array([start - Vector2(0, near), end - Vector2(0, far),
		end + Vector2(0, far * 0.82), start + Vector2(0, near * 0.82)])
	var rock := Color(INK.lerp(EARTH, 0.10 + heat * 0.16), 0.56 + 0.33 * heat)
	canvas.draw_colored_polygon(rim, rock)
	var edge := PackedVector2Array([rim[0], rim[1], end + Vector2(0, far * 0.09), start - Vector2(0, near * 0.17)])
	var color := Color(EARTH.lerp(BONE, heat * 0.62), 0.24 + 0.59 * heat)
	canvas.draw_polygon(edge, PackedColorArray([color, color, Color(EARTH, heat * 0.20), Color(EARTH, heat * 0.20)]))


static func _draw_craters(canvas: CanvasItem, battle: MuseumBoss, offset: Vector2) -> void:
	canvas.draw_rect(Rect2(0, 0, 1280, 720), Color(INK, 0.22 if battle.phase == "warn" else 0.15))
	var fall := battle.time - battle.duration() if battle.phase == "warn" else battle.time - MuseumBoss.IMPACTS[1]
	var impact_age := battle.time
	if battle.phase == "warn":
		impact_age = -1.0
	elif impact_age + MuseumBoss.EPSILON >= MuseumBoss.IMPACTS[1]:
		impact_age = maxf(0.0, impact_age - MuseumBoss.IMPACTS[1])
	var live := -1.0
	if impact_age >= 0.0 and impact_age + MuseumBoss.EPSILON < MuseumBoss.IMPACT_WINDOW:
		live = impact_age / MuseumBoss.IMPACT_WINDOW

	var index := 0
	for mark: Rect2 in battle.meteor_marks():
		var center := mark.get_center() - offset
		var radii := mark.size * 0.5
		GroundFx.disc(canvas, center, radii, BONE if live >= 0.0 else GOLD, live)
		if fall >= -0.67 and fall < -MuseumBoss.EPSILON:
			var offset_y := -470.0 * pow(clampf(-fall / 0.67, 0, 1), 1.4)
			var meteor := _pixel(center + Vector2(0, offset_y))
			var lean := Vector2(28 * battle.direction, 0)
			Ink.sweep(canvas, meteor - Vector2(0, 147) + lean, meteor - Vector2(0, 72) + lean * 0.9,
				meteor + Vector2(0, 8), 55.0, EARTH, BONE, 0.91)
			Ink.sweep(canvas, meteor - Vector2(0, 112) - lean * 1.4, meteor - Vector2(0, 49) - lean,
				meteor - Vector2(0, 4), 29.0, FOSSIL, GOLD, 0.68)
			Props.item(canvas, Props.Gear.METEOR, meteor, Vector2(45, 43), index * 0.65 + fall)
		if impact_age >= 0.0 and impact_age < 0.40:
			var strength := 1.0 - impact_age / 0.40
			GroundFx.ripple(canvas, center, radii * (1.0 - strength * 0.48),
				Color(EARTH.lerp(BONE, 0.30), strength * 0.83), 1.0 - strength)
			_rock_chips(canvas, center, impact_age, 8, 0.9)
			var flash := 1.0 - smoothstep(0.0, MuseumBoss.IMPACT_WINDOW + 0.10, impact_age)
			Ink.burst(canvas, center, battle.direction, 55.0, EARTH, BONE, flash)
			Ink.sweep(canvas, center + Vector2(-28 * battle.direction, -94), center + Vector2(-23 * battle.direction, -48),
				center, 40.0, FOSSIL, GOLD, flash * 0.86)
		index += 1


static func draw_chief(canvas: CanvasItem, battle: MuseumBoss, boss, offset: Vector2, elapsed: float, hit: bool) -> void:
	var feet: Vector2 = boss.pos - offset
	var progress := clampf(battle.time / maxf(battle.duration(), 0.001), 0, 1)
	var tint := Color("ffddaa") if battle.enraged else Color.WHITE
	if hit:
		tint = Color(1.35, 0.66, 0.53)
	var frame := 0
	var tilt := 0.0
	match battle.phase:
		"approach":
			var gait := BossMotion.gait(6, elapsed)
			frame = int(gait > 0.0)
			feet.y -= absf(gait) * 3.0
		"warn", "active":
			var attack_pose := _attack_pose(battle, feet, progress)
			var attack_feet: Vector2 = attack_pose[0]
			frame = attack_pose[1]
			tilt = attack_pose[2]
			feet = attack_feet
		"recover":
			frame = 2 if battle.move == "stomp" and progress < 0.42 else 0
			feet.y += (16.0 if battle.move == "meteors" else 9.0) * (1.0 - progress)
			tilt = 0.25 * (1.0 - progress)
		"enrage":
			frame = 2
			tilt = -0.21 * sin(progress * PI)
			feet.x += sin(battle.time * 53.0) * 6.0
	_sprite(canvas, feet, frame, boss.facing, tilt, tint,
		battle.phase, progress, elapsed, hit)


static func _attack_pose(battle: MuseumBoss, feet: Vector2, progress: float) -> Array:
	var frame := 0
	var tilt := 0.0
	match battle.phase:
		"warn":
			frame = int(battle.move == "stomp" and progress > 0.42)
			var strain := smoothstep(0.0, 1.0, progress)
			match battle.move:
				"tail":
					feet.x -= battle.direction * 14.0 * strain
					tilt = -0.18 * strain
				"stomp":
					feet.y -= 43.0 * strain * strain
					tilt = -0.16 * strain
				"pounce":
					feet.x -= battle.direction * 20.0 * strain
					feet.y += 16.0 * strain
					tilt = 0.16 * strain
				"meteors":
					frame = 2
					feet.y -= 8.0 * sin(progress * PI)
					tilt = -0.20 * strain
		"active":
			frame = 2 if battle.move in ["stomp", "meteors"] else 3
			match battle.move:
				"stomp": tilt = 0.18 * (1.0 - progress)
				"tail": tilt = 0.14 * sin(progress * PI)
				"pounce":
					var lift := 78.0 * sin(progress * PI)
					feet.y -= lift
	return [feet, frame, tilt]


static func draw_effects(canvas: CanvasItem, battle: MuseumBoss, boss, hero, offset: Vector2) -> void:
	var feet: Vector2 = boss.pos - offset
	var sign_x := float(battle.direction)
	var progress := clampf(battle.time / maxf(battle.duration(), 0.001), 0, 1)
	if battle.phase in ["warn", "active"]:
		var attack_pose := _attack_pose(battle, feet, progress)
		var tilt := float(attack_pose[2]) * battle.direction
		_strike_ink(canvas, battle, _pixel(attack_pose[0]), tilt, progress)
	match battle.phase:
		"warn":
			if battle.move == "meteors":
				_meteor_plumes(canvas, battle, offset)
		"active":
			match battle.move:
				"stomp":
					var front := battle.wave_front()
					if front.has_area():
						var point := front.get_center() - offset
						for index in range(3):
							var step := Vector2(-sign_x * (index * 16.0), (index - 1) * front.size.y * 0.32)
							var spike_frame := 5 if index != 1 else 6
							BossVfx.draw(canvas, BossVfx.MUSEUM, point + step + Vector2(0, -34.0),
								spike_frame, int(sign_x), 0.0, Vector2(0.75, 0.75))
						BossVfx.draw(canvas, BossVfx.MUSEUM, point + Vector2(0, -28.0), 7, int(sign_x),
							0.0, Vector2(0.85, 0.85))
					if battle.time < 0.30:
						var blast_fade := 1.0 - battle.time / 0.30
						BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(49.0 * sign_x, -68.0), 4,
							int(sign_x), 0.0, Vector2.ONE, Color(1.0, 1.0, 1.0, blast_fade))
						BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(36.0 * sign_x, -12.0), 14,
							int(sign_x), 0.0, Vector2.ONE, Color(1.0, 1.0, 1.0, blast_fade))
						BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(132.0 * sign_x, -166.0),
							8 if battle.time < 0.14 else 9, int(sign_x), -0.18,
							Vector2.ONE, Color(1.0, 1.0, 1.0, blast_fade))
				"pounce":
					if battle.time < 0.22:
						var origin_pt := battle.origin - offset
						BossVfx.draw(canvas, BossVfx.MUSEUM, origin_pt + Vector2(0, -8.0), 14,
							int(sign_x), 0.0, Vector2(0.85, 0.85), Color(1.0, 1.0, 1.0, 1.0 - battle.time / 0.22))
					var age := battle.time - 0.42
					if age >= 0.0:
						var land_fade := clampf(1.0 - age / 0.24, 0.0, 1.0)
						BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(29.0 * sign_x, -46.0), 4,
							int(sign_x), 0.0, Vector2(0.75, 0.75), Color(1.0, 1.0, 1.0, land_fade))
						BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(29.0 * sign_x, -10.0), 14,
							int(sign_x), 0.0, Vector2(1.1, 1.0), Color(1.0, 1.0, 1.0, land_fade))
						BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(29.0 * sign_x, -26.0), 7,
							int(sign_x), 0.0, Vector2.ONE, Color(1.0, 1.0, 1.0, land_fade))
				"meteors":
					_meteor_plumes(canvas, battle, offset)
		"recover":
			for index in 3:
				var angle := battle.time * 5.0 + index * TAU / 3.0
				BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(43.0 * cos(angle), -238.0 + sin(angle) * 10.0),
					15, int(sign_x), 0.0, Vector2(0.34, 0.34))
			var steam_frame := 12 if int(battle.time * 6.0) % 2 == 0 else 13
			var steam_age := fposmod(battle.time * 1.8, 1.0)
			BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(-14.0 * sign_x, -172.0 - steam_age * 24.0),
				steam_frame, int(sign_x), 0.0, Vector2(0.75, 0.75), Color(1.0, 1.0, 1.0, 1.0 - steam_age * 0.75))
			if battle.move == "stomp" and progress < 0.42:
				BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(sign_x * 20.0, -24.0), 7,
					int(sign_x), 0.0, Vector2(0.7, 0.7), Color(1.0, 1.0, 1.0, 1.0 - progress / 0.42))
		"enrage":
			var pulse := 0.85 + 0.30 * sin(progress * PI)
			BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(-24.0 * sign_x, -76.0), 10,
				int(sign_x), 0.0, Vector2(pulse, pulse))
			BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(96.0 * sign_x, -162.0),
				8 if progress < 0.45 else 9, int(sign_x), -0.22, Vector2(1.05, 1.05))
			BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(0.0, -10.0), 14,
				int(sign_x), 0.0, Vector2(1.1, 1.0), Color(1.0, 1.0, 1.0, 1.0 - progress * 0.7))
			BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(0.0, -64.0 - progress * 42.0), 7,
				int(sign_x), 0.0, Vector2(1.1, 1.1), Color(1.0, 1.0, 1.0, 1.0 - progress * 0.5))
	_draw_feedback(canvas, battle, hero, offset)


static func _strike_ink(canvas: CanvasItem, battle: MuseumBoss, feet: Vector2, tilt: float, progress: float) -> void:
	var facing := battle.direction
	var axis := Vector2(facing, 1)
	if battle.phase == "warn":
		var core := feet + (Vector2(-24, -76) * axis).rotated(tilt)
		match battle.move:
			"tail":
				BossVfx.draw(canvas, BossVfx.MUSEUM, core, 10, facing, 0.0, Vector2.ONE * (0.45 + 0.50 * progress))
				BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(-64.0 * facing, -72.0), 0, facing,
					0.0, Vector2.ONE, Color(1.0, 1.0, 1.0, smoothstep(0.15, 0.9, progress)))
				BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(-26.0 * facing, -16.0), 7, facing,
					0.0, Vector2(0.55, 0.55), Color(1.0, 1.0, 1.0, 0.75 * progress))
			"stomp":
				BossVfx.draw(canvas, BossVfx.MUSEUM, core, 10, facing, 0.0, Vector2.ONE * (0.45 + 0.55 * progress))
				BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(44.0 * facing, -46.0), 15, facing,
					0.0, Vector2.ONE * (0.35 + 0.40 * progress))
				BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(0.0, -14.0), 7, facing,
					0.0, Vector2(0.55, 0.55), Color(1.0, 1.0, 1.0, 0.75 * progress))
			"pounce":
				var steam_f := 12 if int(battle.time * 8.0) % 2 == 0 else 13
				BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(-34.0 * facing, -82.0), steam_f, facing,
					0.0, Vector2(0.8, 0.8))
				BossVfx.draw(canvas, BossVfx.MUSEUM, core, 10, facing, 0.0, Vector2(0.75, 0.75))
				BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(-18.0 * facing, -8.0), 14, facing,
					0.0, Vector2(0.65, 0.65), Color(1.0, 1.0, 1.0, 0.8 * progress))
			"meteors":
				BossVfx.draw(canvas, BossVfx.MUSEUM, core, 10, facing, 0.0, Vector2.ONE * (0.55 + 0.50 * progress))
				BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(132.0 * facing, -166.0),
					8 if progress < 0.55 else 9, facing, -0.78, Vector2(0.95, 0.95))
		return
	if battle.phase != "active":
		return
	match battle.move:
		"tail":
			var fade := 1.0 - smoothstep(0.60, 1.0, progress)
			BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(54.0 * facing, -58.0),
				1 if progress < 0.58 else 3, facing, 0.0, Vector2(1.05, 1.05), Color(1.0, 1.0, 1.0, fade))
			if progress < 0.35:
				BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(146.0 * facing, -64.0), 15, facing,
					0.0, Vector2(0.85, 0.85))
			BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(118.0 * facing, -8.0), 14, facing,
				0.0, Vector2(0.75, 0.75), Color(1.0, 1.0, 1.0, fade))
		"stomp":
			pass
		"pounce":
			var power := (0.55 + 0.45 * sin(progress * PI)) * (1.0 - smoothstep(0.88, 1.0, progress))
			BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(76.0 * facing, -118.0),
				2 if progress < 0.68 else 3, facing, 0.0, Vector2(1.08, 1.08), Color(1.0, 1.0, 1.0, power))
			if progress < 0.45:
				BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(142.0 * facing, -138.0), 15, facing,
					0.0, Vector2(0.80, 0.80))
		"meteors":
			var age := battle.time if battle.time < MuseumBoss.IMPACTS[1] else battle.time - float(MuseumBoss.IMPACTS[1])
			if age < 0.25:
				BossVfx.draw(canvas, BossVfx.MUSEUM, feet + Vector2(132.0 * facing, -166.0),
					8 if age < 0.12 else 9, facing, -0.72, Vector2(1.0, 1.0), Color(1.0, 1.0, 1.0, 1.0 - age / 0.25))


static func _meteor_plumes(canvas: CanvasItem, battle: MuseumBoss, offset: Vector2) -> void:
	var fall := battle.time - battle.duration() if battle.phase == "warn" else battle.time - MuseumBoss.IMPACTS[1]
	var impact_age := battle.time
	if battle.phase == "warn":
		impact_age = -1.0
	elif impact_age + MuseumBoss.EPSILON >= MuseumBoss.IMPACTS[1]:
		impact_age = maxf(0.0, impact_age - MuseumBoss.IMPACTS[1])
	for mark: Rect2 in battle.meteor_marks():
		var center := mark.get_center() - offset
		if fall >= -0.67 and fall < -MuseumBoss.EPSILON:
			var offset_y := -470.0 * pow(clampf(-fall / 0.67, 0.0, 1.0), 1.4)
			var meteor := _pixel(center + Vector2(0, offset_y))
			BossVfx.draw(canvas, BossVfx.MUSEUM, meteor + Vector2(0, -42.0), 11, battle.direction)
		if impact_age >= 0.0 and impact_age < 0.42:
			var strength := 1.0 - impact_age / 0.42
			BossVfx.draw(canvas, BossVfx.MUSEUM, center + Vector2(0, -64.0), 4, battle.direction,
				0.0, Vector2(0.95, 1.0), Color(1.0, 1.0, 1.0, strength))
			BossVfx.draw(canvas, BossVfx.MUSEUM, center + Vector2(0, -40.0), 6, battle.direction,
				0.0, Vector2(0.85, 0.85), Color(1.0, 1.0, 1.0, strength))
			BossVfx.draw(canvas, BossVfx.MUSEUM, center + Vector2(0, -34.0), 7, battle.direction,
				0.0, Vector2.ONE, Color(1.0, 1.0, 1.0, strength))


static func _draw_feedback(canvas: CanvasItem, battle: MuseumBoss, hero, offset: Vector2) -> void:
	if battle.result_time <= 0.0:
		return
	var strength := battle.result_time / MuseumBoss.FEEDBACK_TIME
	var age := MuseumBoss.FEEDBACK_TIME - battle.result_time
	var center := battle.result_pos - offset
	if battle.result == "hit":
		center.y -= 86.0
		BossVfx.draw(canvas, BossVfx.MUSEUM, center, 15, battle.direction, 0.0,
			Vector2.ONE * (0.75 + 0.35 * strength), Color(1.0, 1.0, 1.0, strength))
		BossVfx.draw(canvas, BossVfx.MUSEUM, center, 7, battle.direction, 0.0,
			Vector2.ONE, Color(1.0, 1.0, 1.0, strength))
	elif battle.result == "dodge":
		var ghost := _pixel(center - Vector2(hero.facing * 19.0, hero.height))
		canvas.draw_set_transform(ghost, 0, Vector2(hero.facing, 1))
		HeroView.draw_afterimage(canvas, Color(MINT, strength * 0.48))
		canvas.draw_set_transform(Vector2.ZERO)
		for index in 4:
			var point := ghost + Vector2(-hero.facing * (20 + age * 150 + 10 * index), -35 - 13 * index)
			canvas.draw_line(_pixel(point), _pixel(point + Vector2(hero.facing * 39, -12)), Color(MINT, strength), 4)


static func _sprite(canvas: CanvasItem, feet: Vector2, frame: int, facing: int, tilt: float, tint: Color,
		phase := "", progress := 0.0, elapsed := 0.0, hit := false) -> void:
	var size := ATLAS.get_size() / 4.0
	var crop := Rect2(Vector2(frame * size.x, 0), size)
	canvas.draw_set_transform(_pixel(feet), tilt * facing, Vector2(facing, 1) * 1.16)
	BossMotion.draw(canvas, ATLAS, Rect2(-PIVOTS[frame], -228, 240, 240), crop, tint,
		phase, progress, elapsed, 6, hit, frame)
	canvas.draw_set_transform(Vector2.ZERO)


static func _rock_chips(canvas: CanvasItem, point: Vector2, age: float, count: int, strength: float) -> void:
	for index in count:
		var life := fposmod(age * (1.85 + index % 4 * 0.23) + index * 0.141, 1.0)
		var ray := Vector2.from_angle(index * 2.39996 + 0.41)
		var center := point + ray * (5.0 + life * (15.0 + index % 4 * 7.0)) * Vector2(1.0, 0.61)
		center.y -= sin(life * PI) * (7.0 + index % 5 * 5.0)
		var size := (2.4 + index % 4 * 1.05) * (1.0 - life * 0.35)
		var angle := index * 1.69 + age * (2.3 - index % 3 * 1.8)
		var chip := PackedVector2Array()
		for vertex: Vector2 in [Vector2(-1.0, 0.2), Vector2(-0.17, -0.91), Vector2(0.93, -0.41),
			Vector2(0.48, 0.52), Vector2(-0.23, 0.69)]:
			chip.append(center + vertex.rotated(angle) * size)
		var alpha := strength * (1.0 - life)
		canvas.draw_polygon(chip, PackedColorArray([Color(INK, alpha), Color(BONE, alpha), Color(GOLD, alpha),
			Color(DUST, alpha), Color(EARTH, alpha)]))


static func _pixel(point: Vector2) -> Vector2:
	return (point / PIXEL).round() * PIXEL
