extends RefCounted

const Textures = preload("res://district_textures.gd")
const GUARDIAN := 0
const AUNT := 1
const EXTRAS := 2
const NIGHT := "res://assets/providence-night.png"
const SHEETS := [
	"res://assets/characters/library_guardian.png",
	"res://assets/bosses/wuqi_aunt.png",
	"res://assets/props/coast.png",
]
const FRAMES := [
	[ # guardian
		[Rect2(93, 16, 263, 390), Rect2(-56, -172, 116, 172)],
		[Rect2(450, 18, 303, 388), Rect2(-72, -170, 133, 170)],
		[Rect2(858, 18, 315, 388), Rect2(-65, -167, 136, 167)],
		[Rect2(92, 433, 249, 369), Rect2(-55, -169, 115, 170)],
		[Rect2(394, 470, 384, 339), Rect2(-70, -138, 155, 137)],
		[Rect2(803, 445, 445, 362), Rect2(-78, -162, 200, 163)],
		[Rect2(29, 823, 346, 404), Rect2(-76, -170, 145, 169)],
		[Rect2(423, 868, 362, 352), Rect2(-78, -142, 145, 141)],
		[Rect2(860, 829, 300, 398), Rect2(-69, -176, 133, 176)],
	],
	[ # aunt
		[Rect2(77, 48, 284, 344), Rect2(-88, -218, 182, 220)],
		[Rect2(470, 48, 287, 342), Rect2(-112, -217, 184, 219)],
		[Rect2(878, 26, 334, 366), Rect2(-81, -232, 214, 234)],
		[Rect2(6, 500, 402, 293), Rect2(-160, -186, 257, 188)],
		[Rect2(437, 461, 340, 332), Rect2(-115, -211, 218, 212)],
		[Rect2(846, 475, 401, 317), Rect2(-125, -201, 257, 203)],
		[Rect2(12, 856, 378, 370), Rect2(-142, -235, 242, 237)],
		[Rect2(459, 888, 342, 339), Rect2(-103, -215, 219, 217)],
		[Rect2(868, 876, 352, 351), Rect2(-97, -223, 225, 225)],
	],
	[ # props
		[Rect2(94, 96, 275, 255), Rect2(-54, -48, 107, 99)],
		[Rect2(496, 90, 268, 261), Rect2(-52, -51, 105, 102)],
		[Rect2(834, 90, 340, 261), Rect2(-81, -51, 133, 102)],
		[Rect2(44, 524, 313, 215), Rect2(-50, -34, 100, 69)],
		[Rect2(436, 476, 326, 268), Rect2(-52, -43, 104, 86)],
		[Rect2(843, 454, 368, 290), Rect2(-59, -46, 118, 93)],
		[Rect2(39, 923, 339, 237), Rect2(-75, -52, 149, 104)],
		[Rect2(435, 853, 341, 319), Rect2(-75, -70, 150, 140)],
		[Rect2(842, 795, 395, 419), Rect2(-87, -92, 174, 184)],
	],
]

# The approved poses face left. Only the props use a center pivot.
static func draw(canvas: CanvasItem, sheet: int, frame: int, pos: Vector2, facing: int,
		tint := Color.WHITE, scale := 1.0) -> void:
	var cel: Array = FRAMES[sheet][frame]
	if (sheet == GUARDIAN and frame == 5) or (sheet == EXTRAS and frame in [3, 4, 5]):
		facing = -facing
	canvas.draw_set_transform(pos.round(), 0.0, Vector2(-facing * scale, scale))
	canvas.draw_texture_rect_region(Textures.art(SHEETS[sheet]), cel[1], cel[0], tint)
	canvas.draw_set_transform(Vector2.ZERO)
