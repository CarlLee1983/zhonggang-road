extends RefCounted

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
	3: preload("res://assets/bosses/market_boss.png"),
	6: preload("res://assets/bosses/museum_boss.png"),
	9: preload("res://assets/bosses/executive_boss.png"),
	12: preload("res://assets/bosses/skater_boss.png"),
	15: preload("res://assets/bosses/mechanic_boss.png"),
	18: preload("res://assets/bosses/boxer_boss.png"),
	21: preload("res://assets/bosses/wind_boss.png"),
	24: preload("res://assets/bosses/captain_boss.png"),
	27: preload("res://assets/bosses/crane_boss.png"),
}
# Locomotion fps tuned to each boss's weight and approach speed.
const WALK_FPS := {
	3: 10.5,
	6: 7.5,
	9: 9.0,
	12: 12.0,
	15: 8.0,
	18: 10.5,
	21: 8.5,
	24: 8.0,
	27: 6.5,
}
# Equipment joints and strike origins relative to FEET in each right-facing frame.
const SOCKETS := {
	9: [
		Vector2(56, -99), Vector2(56, -93), Vector2(67, -72), Vector2(61, -91),
		Vector2(61, -99), Vector2(59, -93), Vector2(72, -99), Vector2(93, -120),
		Vector2(67, -107), Vector2(53, -91), Vector2(77, -109), Vector2(43, -96),
		Vector2(67, -133), Vector2(117, -123), Vector2(37, -53), Vector2(45, -109),
	],
	12: [
		Vector2(40, -24), Vector2(40, -21), Vector2(40, -19), Vector2(40, -21),
		Vector2(35, -24), Vector2(19, -21), Vector2(21, -45), Vector2(40, -21),
		Vector2(19, -29), Vector2(32, -61), Vector2(45, -37), Vector2(27, -29),
		Vector2(56, -32), Vector2(128, -109), Vector2(35, -24), Vector2(43, -27),
	],
	15: [
		Vector2(64, -107), Vector2(61, -101), Vector2(64, -80), Vector2(64, -99),
		Vector2(56, -96), Vector2(69, -99), Vector2(67, -96), Vector2(91, -109),
		Vector2(64, -107), Vector2(69, -115), Vector2(69, -96), Vector2(88, -107),
		Vector2(75, -107), Vector2(104, -120), Vector2(45, -56), Vector2(37, -115),
	],
	18: [
		Vector2(56, -101), Vector2(53, -109), Vector2(43, -72), Vector2(51, -93),
		Vector2(59, -88), Vector2(51, -77), Vector2(59, -80), Vector2(72, -104),
		Vector2(61, -99), Vector2(32, -88), Vector2(53, -88), Vector2(56, -93),
		Vector2(85, -117), Vector2(101, -112), Vector2(40, -53), Vector2(45, -131),
	],
	21: [
		Vector2(59, -101), Vector2(56, -107), Vector2(53, -61), Vector2(75, -123),
		Vector2(61, -101), Vector2(56, -93), Vector2(51, -85), Vector2(75, -99),
		Vector2(61, -99), Vector2(61, -96), Vector2(64, -91), Vector2(69, -104),
		Vector2(85, -93), Vector2(99, -107), Vector2(32, -40), Vector2(45, -125),
	],
	24: [
		Vector2(56, -115), Vector2(64, -123), Vector2(59, -77), Vector2(59, -152),
		Vector2(59, -107), Vector2(64, -99), Vector2(59, -107), Vector2(53, -104),
		Vector2(59, -115), Vector2(59, -109), Vector2(67, -107), Vector2(48, -109),
		Vector2(88, -96), Vector2(117, -125), Vector2(45, -56), Vector2(43, -133),
	],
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
	return SHEETS[stage]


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
	canvas.draw_texture_rect_region(SHEETS[stage], Rect2(-FEET, CELL), frame_region(frame), tint)
	canvas.draw_set_transform(Vector2.ZERO)
