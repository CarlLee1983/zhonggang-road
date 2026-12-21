extends RefCounted

const Textures = preload("res://district_textures.gd")
const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
static var MUMMY: Texture2D:
	get: return Textures.art("res://assets/mob-mummy.png")
static var SHOPPER: Texture2D:
	get: return Textures.art("res://assets/mob-shopper.png")
static var SKATER: Texture2D:
	get: return Textures.art("res://assets/mob-skater.png")
static var JADE: Texture2D:
	get: return Textures.art("res://assets/mob-jade.png")
static var VIOLET: Texture2D:
	get: return Textures.art("res://assets/mob-violet.png")
static var BRUISER: Texture2D:
	get: return Textures.art("res://assets/mob-bruiser.png")
static var SUN: Texture2D:
	get: return Textures.art("res://assets/mob-sun.png")
static var PLUM: Texture2D:
	get: return Textures.art("res://assets/mob-plum.png")
const CELL := Vector2(288, 180)
const SOLE := Vector2(102, 174)
const COLUMNS := 4
const RUN_START := 4
const RUN_COUNT := 8
const STRIKE := 12
const RECOIL := 13
const HURT := 14
const DEFEAT := 15
const CHARGE_FRAMES := [STRIKE, 16, 17, 18, 19, RECOIL]


static func draw(canvas: CanvasItem, kind: int, style: String, frame: int, tint: Color) -> void:
	var source := Rect2(CELL * Vector2(frame % COLUMNS, floori(float(frame) / COLUMNS)), CELL)
	var scale := sprite_scale(kind, style)
	canvas.draw_texture_rect_region(_atlas(kind, style), Rect2(-SOLE * scale, CELL * scale), source, tint)


static func sprite_scale(kind: int, style: String) -> float:
	# Approved standing height / original frame-zero height. Sun and Plum are already sized.
	match style:
		"heavy":
			return 169.0 / 165.0
		"shopper":
			return 153.0 / 158.0
		"dash":
			return 152.0 / 157.0 if kind == 1 else 151.0 / 155.0
		"skater":
			return 150.0 / 153.0
		"mummy":
			return 151.0 / 156.0
	return 1.0


static func pose_frame(foe: Combat.Fighter, time: float) -> int:
	match foe.pose:
		"walk":
			return RUN_START + posmod(floori(time * _walk_fps(foe)), RUN_COUNT)
		"warn":
			var duration := float(Combat.street_attack(foe.street_move).get("warn", Station.MELEE_WARN))
			# Hold the fully wound pose through the end of the locked warning.
			return 2 if foe._pose_time > duration * 0.45 else 3
		"punch":
			# The simulation resolves contact when this pose starts.
			return STRIKE if foe._pose_time > 0.11 else RECOIL
		"charge":
			var progress := 1.0 - foe._pose_time / Combat.charge_time(foe)
			# Close targets can be hit on the first movement tick.
			return CHARGE_FRAMES[clampi(floori(progress * CHARGE_FRAMES.size()), 0, CHARGE_FRAMES.size() - 1)]
		"hurt":
			return HURT
	return int(fposmod(time + foe.kind * 0.18, 2.4) >= 2.24)


static func defeat_frame(age: float) -> int:
	return HURT if age < 0.10 else DEFEAT


static func _atlas(kind: int, style: String) -> Texture2D:
	match style:
		"mummy":
			return MUMMY
		"shopper":
			return SHOPPER
		"skater":
			return SKATER
		"dash":
			return JADE if kind == 1 else VIOLET
		"heavy":
			return BRUISER
		"", "melee":
			return SUN if kind == 1 else PLUM
	assert(false, "No human atlas for kind %d, style %s" % [kind, style])
	return null


static func _walk_fps(foe: Combat.Fighter) -> float:
	# Match the normal approach speed to each illustrated stride. The skater
	# covers more ground in one push, while the bruiser holds each planted step.
	match foe._style:
		"mummy":
			return 8.8
		"shopper":
			return 9.6
		"skater":
			return 8.5
		"dash":
			return 12.0 if foe.kind == 1 else 11.0
		"heavy":
			return 8.3
	return 9.5 if foe.kind == 1 else 10.25
