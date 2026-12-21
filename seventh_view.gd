extends RefCounted
## Whole-body frames in order: madam, guard, Pomeranian, cygnet, swan.
const SHEETS := [
	"res://assets/characters/seventh_people.png",
	"res://assets/characters/seventh_pets.png",
	"res://assets/bosses/black_swan.png",
]
# Source crop and destination relative to the feet, in game pixels.
const FRAMES := [
	[
		[Rect2(49, 10, 203, 299), Rect2(-50, -157, 107, 157)],
		[Rect2(334, 14, 231, 295), Rect2(-74, -158, 123, 157)],
		[Rect2(645, 24, 259, 285), Rect2(-84, -151, 137, 150)],
		[Rect2(981, 11, 234, 298), Rect2(-62, -158, 124, 158)],
		[Rect2(32, 324, 256, 295), Rect2(-50, -161, 139, 160)],
		[Rect2(331, 327, 268, 292), Rect2(-78, -156, 143, 156)],
		[Rect2(672, 325, 211, 294), Rect2(-58, -160, 115, 160)],
		[Rect2(997, 329, 186, 292), Rect2(-56, -161, 102, 161)],
	],
	[
		[Rect2(53, 640, 199, 272), Rect2(-62, -171, 125, 171)],
		[Rect2(334, 641, 238, 272), Rect2(-71, -170, 149, 170)],
		[Rect2(645, 646, 253, 265), Rect2(-76, -163, 155, 163)],
		[Rect2(968, 679, 255, 234), Rect2(-64, -135, 146, 134)],
		[Rect2(18, 950, 287, 268), Rect2(-71, -160, 171, 160)],
		[Rect2(314, 961, 271, 257), Rect2(-70, -152, 160, 152)],
		[Rect2(628, 950, 277, 268), Rect2(-82, -164, 169, 164)],
		[Rect2(945, 989, 291, 235), Rect2(-79, -133, 165, 133)],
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

const Textures = preload("res://district_textures.gd")

static func draw(canvas: CanvasItem, feet: Vector2, facing: int, actor: int, frame: int,
		tint := Color.WHITE, scale := 1.0) -> void:
	var cel: Array = FRAMES[actor][frame]
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(facing * scale, scale))
	canvas.draw_texture_rect_region(Textures.art(SHEETS[actor >> 1]), cel[1], cel[0], tint)
	canvas.draw_set_transform(Vector2.ZERO)
