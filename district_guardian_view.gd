extends RefCounted

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const Moves = preload("res://district_guardians.gd")
const StreetEnemiesView = preload("res://street_enemies_view.gd")
const CARGO = preload("res://assets/props/district_cargo.png")
const CELL := Vector2(352, 240)
const ANCHOR := Vector2(176, 232)
# Keep the original jump, slap and split cels addressable in a lethal contact snapshot.
const JELLY_START := 16

static var _stop := -1
static var _body: Texture2D
static var _fall: Texture2D


static func prepare(stage: int) -> void:
	if stage == _stop:
		return
	_stop = stage
	_body = null
	_fall = null
	if Moves.ROTATIONS.has(stage):
		_body = load("res://assets/characters/guardian_%d.png" % stage)
		_fall = load("res://assets/characters/guardian_%d_fall.png" % stage)


static func body_frame(foe: Combat.Fighter, time: float) -> int:
	if foe.district == 19 and (foe.pose in ["inflate", "split"] or (
			foe.street_move in ["jelly_jump", "slap_left", "slap_right"] and foe.pose in ["warn", "charge", "land", "punch"])):
		return JELLY_START + StreetEnemiesView.jelly_frame(foe.kind, foe.pose, foe.street_move)
	match foe.pose:
		"entry":
			return 0 if foe._pose_time > 0.45 else 1
		"walk":
			return 4 + floori(time * 8.0) % 4
		"warn":
			var start := 12 if Moves.second(foe.street_move) else 8
			return start if foe._pose_time > 0.22 else start + 1
		"punch", "charge":
			if Moves.second(foe.street_move):
				return 14
			if foe.street_move == "boutique_kicks":
				return 10 + foe.chain
			return 10 if foe._pose_time > 0.09 else 11
		"hurt":
			return 15
	return 2 + floori(time * 4.0) % 2


static func draw(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	var frame := body_frame(foe, time)
	if foe.street_move == "boutique_mirror" and foe.pose in ["warn", "punch"] and foe.mirror_pos != Vector2.ZERO:
		var mirror := feet + foe.mirror_pos - foe.pos
		_cel(canvas, mirror, foe.district, foe.mirror_facing, frame, false, 0, Color(0.7, 0.9, 1.0, 0.62))
	draw_frame(canvas, feet, foe.district, foe.facing, frame, foe.height)


static func draw_frame(canvas: CanvasItem, feet: Vector2, stop: int, facing: int, frame: int, height: float) -> void:
	if frame >= JELLY_START:
		StreetEnemiesView.draw_jelly(canvas, feet, Station.JELLY_KIND, facing, frame - JELLY_START, height)
		return
	var tint := Color("ffb9a2") if frame == 15 else Color.WHITE
	_cel(canvas, feet, stop, facing, frame, false, 0.0, tint)


static func knockdown(canvas: CanvasItem, feet: Vector2, stop: int, facing: int, flight: float) -> void:
	var frame := 0 if flight < 0.15 else (1 if flight < 0.9 else 2)
	_cel(canvas, feet, stop, facing, frame, true, 96.0 * sin(PI * flight), Color.WHITE)


static func fall(canvas: CanvasItem, feet: Vector2, stop: int, facing: int, away: int, age: float) -> void:
	var frame := 0 if age < 0.11 else (1 if age < 0.34 else (2 if age < 0.52 else 3))
	var target := clampf(feet.x + 80.0 * away, ANCHOR.x, Station.VIEW_WIDTH - ANCHOR.x)
	feet.x = lerpf(feet.x, target, smoothstep(0.0, 0.52, age))
	var lift := 12.0 * sin(PI * clampf((age - 0.11) / 0.23, 0.0, 1.0))
	var alpha := 1.0 - smoothstep(0.65, Station.GUARDIAN_FALL_TIME, age)
	_cel(canvas, feet, stop, facing, frame, true, lift, Color(Color.WHITE, alpha))


static func _cel(canvas: CanvasItem, feet: Vector2, stop: int, facing: int, frame: int,
		falling: bool, lift: float, tint: Color) -> void:
	prepare(stop)
	canvas.draw_set_transform(feet.round(), 0, Vector2(1, 0.14))
	canvas.draw_circle(Vector2.ZERO, 85 if stop == 29 else 55, Color(Color("151126"), 0.55 * tint.a))
	# The shopper is airborne inside the painted cel. Keep the wheels on the street.
	if stop != 29:
		feet.y -= lift
	canvas.draw_set_transform(feet.round(), 0, Vector2(facing, 1))
	var cols := 2 if falling else 4
	var source := Rect2(Vector2(frame % cols, floori(frame / float(cols))) * CELL, CELL)
	canvas.draw_texture_rect_region(_fall if falling else _body, Rect2(-ANCHOR, CELL), source, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func projectile(canvas: CanvasItem, center: Vector2, stop: int, direction: int) -> void:
	var source := Rect2(0 if stop == 19 else 288, 144, 144, 144)
	canvas.draw_set_transform(center.round(), 0, Vector2(direction, 1))
	canvas.draw_texture_rect_region(CARGO, Rect2(-72, -72, 144, 144), source)
	canvas.draw_set_transform(Vector2.ZERO)
