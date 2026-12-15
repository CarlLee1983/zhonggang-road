extends RefCounted
## Whole-body frames in order: madam, guard, Pomeranian, cygnet, swan.
const SHEETS := [
	preload("res://assets/characters/seventh_people.png"),
	preload("res://assets/characters/seventh_pets.png"),
	preload("res://assets/bosses/black_swan.png"),
]
# Source crop and destination relative to the feet, in game pixels.
const FRAMES := [
	[
		[Rect2(94, 7, 156, 296), Rect2(-41, -168, 89, 169)],
		[Rect2(343, 5, 216, 298), Rect2(-75, -169, 124, 170)],
		[Rect2(642, 20, 250, 283), Rect2(-88, -161, 143, 162)],
		[Rect2(1002, 5, 197, 297), Rect2(-56, -169, 113, 170)],
		[Rect2(51, 320, 256, 302), Rect2(-52, -172, 146, 173)],
		[Rect2(356, 328, 236, 293), Rect2(-75, -167, 135, 168)],
		[Rect2(686, 318, 191, 303), Rect2(-55, -172, 109, 173)],
		[Rect2(1010, 319, 161, 303), Rect2(-51, -172, 92, 173)],
	],
	[
		[Rect2(65, 638, 183, 293), Rect2(-58, -187, 117, 188)],
		[Rect2(346, 640, 230, 292), Rect2(-70, -186, 147, 187)],
		[Rect2(634, 651, 266, 280), Rect2(-83, -178, 170, 179)],
		[Rect2(974, 700, 250, 232), Rect2(-71, -148, 160, 149)],
		[Rect2(9, 971, 307, 275), Rect2(-83, -175, 197, 176)],
		[Rect2(327, 985, 246, 261), Rect2(-67, -166, 157, 167)],
		[Rect2(631, 965, 270, 281), Rect2(-84, -179, 173, 180)],
		[Rect2(951, 1017, 287, 229), Rect2(-89, -146, 184, 147)],
	],
	[
		[Rect2(25, 89, 249, 251), Rect2(-36, -74, 75, 75)],
		[Rect2(329, 89, 266, 251), Rect2(-41, -74, 80, 75)],
		[Rect2(642, 115, 293, 204), Rect2(-43, -60, 88, 61)],
		[Rect2(966, 96, 267, 244), Rect2(-37, -72, 80, 73)],
		[Rect2(16, 451, 264, 328), Rect2(-39, -97, 79, 98)],
		[Rect2(307, 504, 333, 193), Rect2(-50, -57, 100, 58)],
		[Rect2(654, 520, 281, 232), Rect2(-40, -69, 84, 70)],
		[Rect2(969, 470, 251, 286), Rect2(-36, -85, 75, 86)],
	],
	[
		[Rect2(38, 894, 236, 286), Rect2(-20, -52, 43, 52)],
		[Rect2(336, 903, 264, 274), Rect2(-23, -50, 48, 50)],
		[Rect2(654, 921, 251, 251), Rect2(-22, -45, 45, 45)],
		[Rect2(957, 980, 268, 185), Rect2(-24, -33, 48, 33)],
	],
	[
		[Rect2(79, 8, 273, 300), Rect2(-127, -282, 258, 284)],
		[Rect2(480, 10, 270, 294), Rect2(-123, -276, 255, 278)],
		[Rect2(867, 54, 336, 254), Rect2(-133, -238, 318, 240)],
		[Rect2(37, 348, 361, 273), Rect2(-154, -256, 341, 258)],
		[Rect2(436, 322, 368, 300), Rect2(-163, -282, 348, 284)],
		[Rect2(849, 362, 398, 259), Rect2(-135, -243, 376, 245)],
		[Rect2(45, 656, 268, 232), Rect2(-119, -217, 254, 219)],
		[Rect2(402, 693, 434, 199), Rect2(-119, -186, 411, 188)],
		[Rect2(849, 698, 384, 187), Rect2(-124, -175, 363, 177)],
		[Rect2(25, 901, 356, 336), Rect2(-154, -316, 337, 318)],
		[Rect2(408, 989, 420, 240), Rect2(-131, -225, 397, 227)],
		[Rect2(855, 977, 331, 253), Rect2(-145, -237, 313, 239)],
	],
]


static func draw(canvas: CanvasItem, feet: Vector2, facing: int, actor: int, frame: int,
		tint := Color.WHITE, scale := 1.0) -> void:
	var cel: Array = FRAMES[actor][frame]
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(facing * scale, scale))
	canvas.draw_texture_rect_region(SHEETS[actor >> 1], cel[1], cel[0], tint)
	canvas.draw_set_transform(Vector2.ZERO)
