extends RefCounted

const Textures = preload("res://district_textures.gd")
static var ATLAS: Texture2D:
	get: return Textures.art("res://assets/pearl-sealer.png")
const FRAME_SIZE := Vector2(168, 144)
const FRAME_ORIGIN := Vector2(-68, -140)
const COLUMNS := 4
const WARN_START := 4
const WARN_FRAMES := 8
const FIRE_START := 12
const FIRE_FRAMES := 4
const FIRE_TIME := 0.22

const INK := Color("24172b")
const BossVfx = preload("res://boss_vfx.gd")
const CONTACT := preload("res://assets/fx/mob_contact_vfx.png")


static func draw(canvas: CanvasItem, feet: Vector2, facing: int, pose: String, remaining: float, time: float, strike: Dictionary) -> void:
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 71, Color(INK, 0.66))
	var frame := 0
	var shift := 0.0
	var tilt := 0.0
	var tint := Color.WHITE
	var release := 0.0
	match pose:
		"walk":
			frame = posmod(floori(time * 14.0), 4)
		"warn":
			var windup := clampf(1.0 - remaining / float(strike.get("warn", 0.9)), 0.0, 1.0)
			# Feed the printed stock across the rim before lowering the heated plate.
			frame = WARN_START + mini(floori(windup * WARN_FRAMES), WARN_FRAMES - 1)
			shift = roundf(sin(time * 67.0) * windup * 2.0)
		"punch":
			release = clampf(remaining / FIRE_TIME, 0.0, 1.0)
			frame = FIRE_START + mini(floori((1.0 - release) * FIRE_FRAMES), FIRE_FRAMES - 1)
			shift = -roundf(release * 6.0)
		"hurt":
			tilt = -0.12
			tint = Color("ffd2d0")
	canvas.draw_set_transform(feet.round() + Vector2(shift * facing, 0), tilt * facing, Vector2(facing, 1))
	_draw_frame(canvas, frame, tint)
	canvas.draw_set_transform(Vector2.ZERO)
	if release > 0.0:
		# The full lane is struck immediately. Later cells only disperse the pearls.
		var start := float(strike.min_reach)
		var end := float(strike.reach)
		var center := feet + Vector2((start + end) * 0.5 * facing, -55)
		var scale := Vector2((end - start) / 176.0, float(strike.lane) / 34.0)
		BossVfx.draw(canvas, CONTACT, center, 12 + frame - FIRE_START, facing, 0.0, scale)


static func texture(canvas: CanvasItem, tint: Color) -> void:
	_draw_frame(canvas, 0, tint)


static func _draw_frame(canvas: CanvasItem, frame: int, tint: Color) -> void:
	var cell := Vector2(frame % COLUMNS, floori(float(frame) / COLUMNS))
	canvas.draw_texture_rect_region(ATLAS, Rect2(FRAME_ORIGIN, FRAME_SIZE), Rect2(cell * FRAME_SIZE, FRAME_SIZE), tint)
