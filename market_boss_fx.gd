extends RefCounted

const BossView = preload("res://boss_view.gd")
const BossVfx = preload("res://boss_vfx.gd")
const MarketBoss = preload("res://market_boss.gd")
const GroundFx = preload("res://ground_fx.gd")
const HeroView = preload("res://hero_view.gd")
const COAL := Color("231a2b")
const LIT := Color("fff6c4")
const GOLD := Color("ffce58")
const EMBER := Color("e77129")
const CRIMSON := Color("df493e")
const MINT := Color("93fff0")


static func draw_floor(canvas: CanvasItem, battle: MarketBoss, offset: Vector2) -> void:
	if battle.phase not in ["warn", "active"]:
		return
	var style := GroundFx.SWIPE
	var tint := GOLD
	match battle.move:
		"palms":
			style = GroundFx.IMPACT
		"sidekick":
			style = GroundFx.RUSH
		"tornado":
			style = GroundFx.SPIN
			tint = Color("ffa34e")
			canvas.draw_rect(Rect2(0, 0, 1280, 720), Color(COAL, 0.22))

	var live := -1.0
	if battle.is_live():
		var attack: Dictionary = MarketBoss.ATTACKS[battle.move]
		var age := battle.time - float(attack.pulses[battle.next_pulse])
		live = clampf(age / float(attack.window), 0.0, 1.0)

	var zone := Rect2(battle.zone.position - offset, battle.zone.size)
	if battle.move == "sidekick" and battle.phase == "active":
		GroundFx.lane(canvas, zone, Color(tint, 0.58), style, battle.direction)
		if live >= 0.0:
			var front := battle.live_zone()
			GroundFx.lane(canvas, Rect2(front.position - offset, front.size), LIT, style, battle.direction, live)
	else:
		GroundFx.lane(canvas, zone, tint.lerp(LIT, 0.54) if live >= 0.0 else tint, style, battle.direction, live)


static func draw_chief(canvas: CanvasItem, battle: MarketBoss, boss, offset: Vector2, elapsed: float, hit: bool) -> void:
	var feet: Vector2 = boss.pos - offset
	var progress := clampf(battle.time / maxf(battle.duration(), 0.001), 0.0, 1.0)
	var tint := Color("fff0c8") if battle.enraged else Color.WHITE
	if hit:
		tint = Color(1.38, 0.66, 0.53)
	var frame := BossView.IDLE_A
	var tilt := 0.0
	var lift := 0.0
	match battle.phase:
		"approach":
			if elapsed > 0.0 and boss.pose != "idle":
				frame = BossView.walk_frame(3, elapsed)
			else:
				frame = BossView.IDLE_A
		"warn", "active":
			var attack_pose := _attack_pose(battle, feet, progress)
			var attack_feet: Vector2 = attack_pose[0]
			frame = attack_pose[1]
			tilt = attack_pose[2]
			if battle.phase == "active" and battle.move == "sidekick":
				var lift_height := feet.y - attack_feet.y
				for index in range(4, 0, -1):
					var distance := minf(absf(boss.pos.x - battle.origin.x), index * 24.0)
					var afterimage := feet - Vector2(battle.direction * distance, lift_height * (1.0 - index * 0.10))
					_sprite(canvas, afterimage, frame, boss.facing, 0.10, Color(GOLD, 0.28 - 0.042 * index))
			feet = attack_feet
		"recover":
			frame = BossView.RECOVER if progress < 0.72 else BossView.IDLE_B
			if battle.move == "tornado":
				tilt = sin(battle.time * 7.0) * 0.07 * (1.0 - progress)
		"enrage":
			frame = BossView.WINDUP_A if progress < 0.35 else BossView.STRIKE_A
			tilt = sin(battle.time * 46.0) * 0.05
			lift = 10.0 * sin(progress * PI)
			tint = Color(LIT.lerp(EMBER, absf(sin(battle.time * 32.0))))
	feet.y -= lift
	_sprite(canvas, feet, frame, boss.facing, tilt, tint)


static func _attack_pose(battle: MarketBoss, feet: Vector2, progress: float) -> Array:
	var frame := BossView.IDLE_A
	var tilt := 0.0
	var lift := 0.0
	match battle.phase:
		"warn":
			var strain := smoothstep(0.0, 0.8, progress)
			match battle.move:
				"palms":
					frame = BossView.IDLE_B if progress < 0.25 else BossView.WINDUP_A
					tilt = -0.06 * strain
				"roundhouse":
					frame = BossView.IDLE_B if progress < 0.25 else BossView.WINDUP_B
					tilt = -0.07 * strain
				"sidekick":
					frame = BossView.IDLE_B if progress < 0.20 else BossView.WINDUP_B
					lift = -6.0 * strain
					tilt = 0.06 * strain
				"tornado":
					frame = BossView.WINDUP_A if int(battle.time * 12.0) % 2 == 0 else BossView.WINDUP_B
					tilt = sin(battle.time * 28.0) * strain * 0.06
					lift = 3.0 * sin(progress * PI)
			feet.x -= battle.direction * (5.0 * strain + roundf(sin(battle.time * 42.0) * strain * 2.0))
		"active":
			match battle.move:
				"palms":
					frame = BossView.WINDUP_A if (progress >= 0.35 and progress < 0.52) else BossView.STRIKE_A
				"roundhouse":
					frame = BossView.STRIKE_B
					lift = 4.0 * absf(sin(battle.time * 32.0))
				"sidekick":
					frame = BossView.STRIKE_B
					lift = 44.0 * sin(progress * PI)
				"tornado":
					var spin := [BossView.STRIKE_B, BossView.WINDUP_B, BossView.STRIKE_A, BossView.WINDUP_A]
					frame = spin[int(battle.time * 18.0) % 4]
					tilt = 0.06 * sin(battle.time * 44.0)
					lift = 6.0 * absf(sin(battle.time * 32.0))
	feet.y -= lift
	return [feet, frame, tilt]


static func draw_effects(canvas: CanvasItem, battle: MarketBoss, boss, hero, offset: Vector2, elapsed: float) -> void:
	var feet: Vector2 = boss.pos - offset
	var sign_x: int = battle.direction
	var progress := clampf(battle.time / maxf(battle.duration(), 0.001), 0.0, 1.0)
	if battle.phase in ["warn", "active"]:
		var attack_pose := _attack_pose(battle, feet, progress)
		var tilt := float(attack_pose[2]) * battle.direction
		_strike_ink(canvas, battle, (attack_pose[0] as Vector2).round(), tilt, progress)
		if battle.phase == "active" and battle.move == "sidekick" and battle.time < 0.24:
			var launch := battle.origin - offset
			var dust_idx := 12 + clampi(floori(battle.time / 0.24 * 3.0), 0, 2)
			BossVfx.draw(canvas, BossVfx.MARKET, launch + Vector2(0.0, -8.0), dust_idx, sign_x)
	match battle.phase:
		"recover":
			for index in 3:
				var angle := elapsed * 5.0 + index * TAU / 3.0
				var point := feet + Vector2(36.0 * cos(angle), -178.0 + 10.0 * sin(angle))
				BossVfx.draw(canvas, BossVfx.MARKET_HEAVY, point, 12, sign_x, 0.0, Vector2(0.42, 0.42))
			for drop in 2:
				var age := fposmod(elapsed * 2.2 + drop * 0.45, 1.0)
				var dpos := feet + Vector2(sign_x * 22.0 + (drop * 2 - 1) * (10.0 + age * 14.0),
					-158.0 - 18.0 * sin(age * PI) + age * 12.0)
				BossVfx.draw(canvas, BossVfx.MARKET_HEAVY, dpos, 13, sign_x, 0.0,
					Vector2(0.45, 0.45), Color(1.0, 1.0, 1.0, 1.0 - age))
		"enrage":
			var wave := clampf(battle.time / battle.duration(), 0.0, 1.0)
			var aura_frame := 8 + (int(battle.time * 14.0) % 2)
			BossVfx.draw(canvas, BossVfx.MARKET_HEAVY, feet - Vector2(0, 76.0), aura_frame, sign_x,
				0.0, Vector2(1.15, 1.15))
			BossVfx.draw(canvas, BossVfx.MARKET_HEAVY, feet - Vector2(0, 14.0), 10, sign_x,
				0.0, Vector2.ONE * (0.65 + wave * 0.85), Color(1.0, 1.0, 1.0, 1.0 - wave))
			BossVfx.draw(canvas, BossVfx.MARKET_HEAVY, feet - Vector2(0, 84.0 + wave * 64.0), 11, sign_x,
				0.0, Vector2.ONE, Color(1.0, 1.0, 1.0, 1.0 - wave * 0.65))
	if battle.result_time <= 0.0:
		return
	var center := battle.result_pos - offset
	var age := 0.23 - battle.result_time
	if battle.result == "hit":
		var hit_frame := 14 if age < 0.10 else 15
		BossVfx.draw(canvas, BossVfx.MARKET_HEAVY, center - Vector2(0, 88.0), hit_frame, sign_x,
			0.0, Vector2.ONE, Color(1.0, 1.0, 1.0, clampf(battle.result_time / 0.14, 0.0, 1.0)))
	elif battle.result == "dodge":
		var ghost := center - Vector2(sign_x * (13.0 + age * 105.0), 0.0)
		canvas.draw_set_transform(ghost.round(), 0.0, Vector2(hero.facing, 1))
		HeroView.draw_afterimage(canvas, Color(MINT, battle.result_time * 1.9))
		canvas.draw_set_transform(Vector2.ZERO)
		for index in 4:
			var p := center - Vector2(sign_x * (20.0 + age * 160.0 + index * 12.0), 28.0 + index * 11.0)
			canvas.draw_line(p.round(), (p - Vector2(sign_x * 34.0, -4.0)).round(), Color(MINT, battle.result_time * 4.0), 4.0)


static func _sprite(canvas: CanvasItem, feet: Vector2, frame: int, sign_x: int, tilt: float, tint: Color) -> void:
	BossView.draw(canvas, 3, feet, frame, sign_x, tilt, tint)


static func _strike_ink(canvas: CanvasItem, battle: MarketBoss, feet: Vector2, tilt: float, progress: float) -> void:
	var facing := battle.direction
	var axis := Vector2(facing, 1)
	if battle.phase == "warn":
		var socket: Vector2 = {"palms": Vector2(70, -104), "roundhouse": Vector2(56, -78),
			"sidekick": Vector2(58, -38), "tornado": Vector2(24, -92)}[battle.move]
		var point := feet + (socket * axis).rotated(tilt)
		var charge_frame := 8 + clampi(floori(progress * 4.0), 0, 3)
		BossVfx.draw(canvas, BossVfx.MARKET, point, charge_frame, facing)
		match battle.move:
			"palms", "roundhouse":
				var dust_frame := 12 + mini(2, floori(progress * 3.0))
				var dust_offset := Vector2(-facing * 24.0, -8.0) if battle.move == "palms" else Vector2(-facing * 12.0, -6.0)
				BossVfx.draw(canvas, BossVfx.MARKET, feet + dust_offset, dust_frame, facing)
			"sidekick":
				var dust_frame := 12 + mini(1, floori(progress * 2.0))
				BossVfx.draw(canvas, BossVfx.MARKET, feet + Vector2(-facing * 20.0, -8.0), dust_frame, facing)
			"tornado":
				var ring_dir := facing if int(battle.time * 8.0) % 2 == 0 else -facing
				BossVfx.draw(canvas, BossVfx.MARKET_HEAVY, feet - Vector2(0, 8.0), 6, ring_dir,
					0.0, Vector2.ONE, Color(1.0, 1.0, 1.0, 0.35 + 0.55 * progress))
				BossVfx.draw(canvas, BossVfx.MARKET_HEAVY, feet - Vector2(0, 64.0), 7, -ring_dir,
					0.0, Vector2(0.9, 0.9), Color(1.0, 1.0, 1.0, 0.30 + 0.55 * progress))
		return
	if battle.phase != "active":
		return

	# Reconstruct the latest contact from authored timing, even after combat consumes it.
	var attack: Dictionary = MarketBoss.ATTACKS[battle.move]
	var age := battle.time
	for pulse: float in attack.pulses:
		if pulse <= battle.time + MarketBoss.ACTIVE_EPSILON:
			age = maxf(0.0, battle.time - pulse)
	var shoe := feet + (Vector2(127, -125) * axis).rotated(tilt)
	match battle.move:
		"palms":
			var hand := feet + (Vector2(127, -134) * axis).rotated(tilt)
			var second := battle.time >= float(attack.pulses[1])
			var blast_frame := 0 if age < 0.018 else (1 if age < 0.065 else (2 if age < 0.11 else 3))
			var blast_pos := hand + Vector2((18.0 + age * 220.0) * facing, -4.0 if second else 4.0)
			var blast_scale := Vector2(1.15, 1.15) if second else Vector2(1.0, 1.0)
			var blast_tint := Color(1.0, 0.88, 0.82) if second else Color.WHITE
			BossVfx.draw(canvas, BossVfx.MARKET, feet + Vector2(-facing * 32.0, -8.0),
				12 + clampi(floori(age * 18.0), 0, 2), facing)
			BossVfx.draw(canvas, BossVfx.MARKET, blast_pos, blast_frame, facing, 0.0, blast_scale, blast_tint)
			if age < 0.025:
				BossVfx.draw(canvas, BossVfx.MARKET, hand + Vector2(8.0 * facing, 0.0), 15, facing, 0.0, Vector2(0.75, 0.75))
		"roundhouse":
			var slash_frame := 4 if age < 0.018 else (5 if age < 0.055 else (6 if age < 0.08 else 7))
			BossVfx.draw(canvas, BossVfx.MARKET, feet + Vector2(-facing * 16.0, -6.0),
				12 + clampi(floori(age * 20.0), 0, 2), facing)
			BossVfx.draw(canvas, BossVfx.MARKET, feet + Vector2(38.0 * facing, -104.0),
				slash_frame, facing, -0.05)
			if age < 0.032:
				BossVfx.draw(canvas, BossVfx.MARKET, feet + Vector2(124.0 * facing, -124.0), 15, facing, 0.0, Vector2(0.72, 0.72))
		"sidekick":
			var cone_frame := 0 if battle.time < 0.04 else (1 if battle.time < 0.28 else (2 if battle.time < 0.35 else 3))
			BossVfx.draw(canvas, BossVfx.MARKET_HEAVY, feet + Vector2(-facing * 52.0, -96.0), cone_frame if cone_frame >= 2 else 2, facing)
			BossVfx.draw(canvas, BossVfx.MARKET_HEAVY, shoe + Vector2(6.0 * facing, -4.0), cone_frame, facing)
		"tornado":
			var spin_phase := int(battle.time * 14.0)
			var ground_dir := facing if spin_phase % 2 == 0 else -facing
			var fade := 1.0 - smoothstep(0.88, 1.0, progress)
			BossVfx.draw(canvas, BossVfx.MARKET_HEAVY, feet - Vector2(0, 6.0), 6, ground_dir,
				0.0, Vector2(1.18 + 0.14 * sin(battle.time * 18.0), 1.05), Color(1.0, 1.0, 1.0, fade))
			var frames := [7, 4, 5, 4]
			for layer in 4:
				var layer_dir := facing if (layer + spin_phase) % 2 == 0 else -facing
				var rise := sin(battle.time * 20.0 + layer * 1.4) * 6.0
				var scale_x := 0.85 + layer * 0.20
				BossVfx.draw(canvas, BossVfx.MARKET_HEAVY, feet + Vector2(0, -52.0 - layer * 38.0 + rise),
					frames[layer], layer_dir, 0.0, Vector2(scale_x, 1.0), Color(1.0, 1.0, 1.0, fade))
			if age < 0.06:
				BossVfx.draw(canvas, BossVfx.MARKET, feet + Vector2(facing * 58.0, -106.0), 15, facing,
					0.0, Vector2(0.95, 0.95))
