extends RefCounted

const Textures = preload("res://district_textures.gd")
const CELL := Vector2(360, 288)
const FEET := Vector2(176, 272)
const COLUMNS := 4

const IDLE_A := 0
const IDLE_B := 1
const WINDUP_A := 2
const WINDUP_B := 3
const WALK_START := 4
const WALK_COUNT := 8
const STRIKE_A := 12
const STRIKE_B := 13
const RECOVER := 14
const HURT := 15

const SHEETS := {
	3: "res://assets/bosses/market_boss.png",
	6: "res://assets/bosses/museum_boss.png",
	27: "res://assets/bosses/crane_boss.png",
}
# Locomotion fps tuned to each boss's weight and approach speed.
const WALK_FPS := {
	3: 10.5,
	6: 7.5,
	27: 6.5,
}
# Equipment joints and strike origins relative to FEET in each right-facing frame.
const SOCKETS := {
	27: [
		Vector2(-40, -173), Vector2(-40, -176), Vector2(-37, -139), Vector2(-48, -141),
		Vector2(-37, -157), Vector2(-27, -165), Vector2(-32, -163), Vector2(-5, -168),
		Vector2(-21, -173), Vector2(-29, -168), Vector2(-24, -173), Vector2(-40, -171),
		Vector2(32, -171), Vector2(-3, -163), Vector2(-24, -152), Vector2(-91, -149),
	],
}


static func has_sheet(stage: int) -> bool:
	return SHEETS.has(stage)


static func sheet_for(stage: int) -> Texture2D:
	return Textures.art(SHEETS[stage])


static func frame_region(frame: int) -> Rect2:
	return Rect2(Vector2(frame % COLUMNS, floori(float(frame) / COLUMNS)) * CELL, CELL)


static func walk_frame(stage: int, elapsed: float) -> int:
	# BossIntro passes non-positive pose_time during the close-up; hold guard there.
	if elapsed <= 0.0:
		return IDLE_A
	return WALK_START + posmod(floori(elapsed * float(WALK_FPS.get(stage, 9.0))), WALK_COUNT)


static func idle_frame(elapsed: float) -> int:
	if elapsed <= 0.0:
		return IDLE_A
	return IDLE_B if fposmod(elapsed, 1.1) > 0.72 else IDLE_A


static func socket(stage: int, frame: int, feet: Vector2, facing: int, tilt: float) -> Vector2:
	var sockets: Array = SOCKETS.get(stage, [])
	if sockets.is_empty():
		return feet.round()
	var local: Vector2 = sockets[clampi(frame, 0, sockets.size() - 1)]
	return feet.round() + (local * Vector2(facing, 1.0)).rotated(tilt * facing)


static func draw(canvas: CanvasItem, stage: int, feet: Vector2, frame: int,
		facing: int, tilt: float, tint: Color) -> void:
	canvas.draw_set_transform_matrix(Transform2D(tilt * facing, Vector2(facing, 1.0), 0.0, feet.round()))
	canvas.draw_texture_rect_region(Textures.art(SHEETS[stage]), Rect2(-FEET, CELL), frame_region(frame), tint)
	canvas.draw_set_transform(Vector2.ZERO)
