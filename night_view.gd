extends RefCounted
## Approved whole-body frames, in order: queen, mannequin, heir, developer.
const SHEETS := [
	"res://assets/characters/midnight_window.png",
	"res://assets/characters/city_family.png",
]
# Source crop and destination relative to the feet, in game pixels.
const FRAMES := [
	[
		[Rect2(65, 16, 194, 299), Rect2(-50, -161, 104, 160)],
		[Rect2(365, 16, 197, 298), Rect2(-47, -158, 104, 158)],
		[Rect2(645, 17, 243, 293), Rect2(-61, -159, 132, 159)],
		[Rect2(955, 17, 273, 298), Rect2(-68, -161, 147, 160)],
		[Rect2(44, 324, 262, 297), Rect2(-54, -163, 144, 163)],
		[Rect2(348, 324, 257, 297), Rect2(-69, -163, 140, 162)],
		[Rect2(658, 324, 234, 297), Rect2(-65, -158, 124, 158)],
		[Rect2(949, 405, 262, 216), Rect2(-56, -104, 127, 105)],
	],
	[
		[Rect2(66, 647, 167, 261), Rect2(-51, -154, 99, 154)],
		[Rect2(374, 647, 187, 261), Rect2(-47, -152, 109, 151)],
		[Rect2(688, 663, 189, 244), Rect2(-46, -139, 107, 138)],
		[Rect2(976, 691, 231, 217), Rect2(-59, -119, 127, 119)],
		[Rect2(45, 959, 245, 260), Rect2(-47, -140, 133, 141)],
		[Rect2(337, 971, 277, 248), Rect2(-52, -132, 147, 132)],
		[Rect2(641, 946, 229, 273), Rect2(-64, -147, 123, 147)],
		[Rect2(953, 1036, 261, 183), Rect2(-61, -98, 139, 97)],
	],
	[
		[Rect2(93, 13, 154, 285), Rect2(-43, -165, 90, 166)],
		[Rect2(384, 13, 174, 286), Rect2(-48, -166, 102, 167)],
		[Rect2(677, 57, 207, 238), Rect2(-51, -138, 121, 139)],
		[Rect2(984, 18, 223, 281), Rect2(-56, -163, 130, 164)],
		[Rect2(18, 325, 283, 257), Rect2(-60, -149, 165, 150)],
		[Rect2(357, 345, 254, 268), Rect2(-75, -155, 148, 156)],
		[Rect2(667, 354, 216, 259), Rect2(-65, -150, 126, 151)],
		[Rect2(979, 348, 238, 264), Rect2(-65, -153, 139, 154)],
	],
	[
		[Rect2(51, 633, 217, 302), Rect2(-71, -193, 140, 195)],
		[Rect2(358, 633, 225, 303), Rect2(-70, -194, 145, 195)],
		[Rect2(638, 662, 263, 272), Rect2(-79, -174, 169, 175)],
		[Rect2(984, 627, 241, 308), Rect2(-76, -197, 155, 198)],
		[Rect2(25, 968, 281, 273), Rect2(-76, -175, 181, 176)],
		[Rect2(343, 997, 249, 244), Rect2(-70, -156, 160, 157)],
		[Rect2(647, 964, 254, 277), Rect2(-84, -177, 164, 178)],
		[Rect2(965, 1002, 262, 237), Rect2(-84, -151, 169, 153)],
	],
]

const Textures = preload("res://district_textures.gd")

static func draw(canvas: CanvasItem, feet: Vector2, facing: int, actor: int, frame: int,
		tint := Color.WHITE, angle := 0.0) -> void:
	var cel: Array = FRAMES[actor][frame]
	canvas.draw_set_transform(feet.round(), angle, Vector2(facing, 1))
	canvas.draw_texture_rect_region(Textures.art(SHEETS[actor >> 1]), cel[1], cel[0], tint)
	canvas.draw_set_transform(Vector2.ZERO)
