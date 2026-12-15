extends RefCounted
## Approved whole-body frames, in order: queen, mannequin, heir, developer.
const SHEETS := [
	preload("res://assets/characters/midnight_window.png"),
	preload("res://assets/characters/city_family.png"),
]
# Source crop and destination relative to the feet, in game pixels.
const FRAMES := [
	[
		[Rect2(87, 14, 155, 293), Rect2(-43, -171, 91, 172)],
		[Rect2(371, 16, 183, 288), Rect2(-49, -168, 108, 169)],
		[Rect2(659, 16, 228, 289), Rect2(-62, -169, 134, 170)],
		[Rect2(989, 15, 240, 292), Rect2(-65, -171, 141, 172)],
		[Rect2(58, 321, 239, 298), Rect2(-52, -174, 141, 175)],
		[Rect2(356, 322, 241, 296), Rect2(-70, -173, 142, 174)],
		[Rect2(683, 331, 201, 287), Rect2(-62, -168, 118, 169)],
		[Rect2(965, 424, 240, 193), Rect2(-62, -112, 141, 114)],
	],
	[
		[Rect2(77, 646, 147, 282), Rect2(-44, -159, 84, 160)],
		[Rect2(372, 646, 176, 278), Rect2(-43, -157, 100, 158)],
		[Rect2(688, 672, 178, 253), Rect2(-43, -143, 101, 144)],
		[Rect2(979, 706, 210, 219), Rect2(-55, -123, 119, 124)],
		[Rect2(39, 979, 253, 258), Rect2(-52, -145, 144, 147)],
		[Rect2(346, 994, 275, 243), Rect2(-56, -137, 156, 138)],
		[Rect2(674, 963, 206, 270), Rect2(-61, -152, 117, 153)],
		[Rect2(957, 1054, 257, 180), Rect2(-65, -101, 146, 102)],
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


static func draw(canvas: CanvasItem, feet: Vector2, facing: int, actor: int, frame: int,
		tint := Color.WHITE, angle := 0.0) -> void:
	var cel: Array = FRAMES[actor][frame]
	canvas.draw_set_transform(feet.round(), angle, Vector2(facing, 1))
	canvas.draw_texture_rect_region(SHEETS[actor >> 1], cel[1], cel[0], tint)
	canvas.draw_set_transform(Vector2.ZERO)
