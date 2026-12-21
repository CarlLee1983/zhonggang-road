extends RefCounted

const Textures = preload("res://district_textures.gd")
const KING := 0
const WIND := 1
const EXTRAS := 2
static var NIGHT: Texture2D:
	get: return Textures.art("res://assets/dadu-night.png")
const FONT := preload("res://assets/fonts/noto-sans-tc-800-subset.ttf")
const SHEETS := [
	"res://assets/characters/jelly_king.png",
	"res://assets/bosses/dadu_wind.png",
	"res://assets/props/dadu.png",
]
const FRAMES := [
	[ # king
		[Rect2(26, 73, 360, 320), Rect2(-90, -146, 166, 147)],
		[Rect2(433, 160, 363, 235), Rect2(-88, -107, 167, 108)],
		[Rect2(828, 60, 389, 305), Rect2(-96, -139, 179, 140)],
		[Rect2(16, 487, 357, 288), Rect2(-95, -132, 164, 132)],
		[Rect2(383, 480, 427, 293), Rect2(-123, -134, 196, 135)],
		[Rect2(832, 549, 407, 226), Rect2(-98, -103, 187, 104)],
		[Rect2(10, 866, 385, 339), Rect2(-90, -155, 177, 156)],
		[Rect2(407, 873, 407, 331), Rect2(-94, -151, 187, 152)],
		[Rect2(839, 892, 401, 313), Rect2(-95, -143, 184, 144)],
	],
	[ # wind
		[Rect2(81, 5, 298, 398), Rect2(-73, -232, 174, 233)],
		[Rect2(484, 5, 304, 398), Rect2(-60, -232, 178, 233)],
		[Rect2(865, 7, 348, 396), Rect2(-102, -230, 204, 232)],
		[Rect2(4, 434, 395, 360), Rect2(-142, -209, 231, 211)],
		[Rect2(424, 457, 398, 342), Rect2(-144, -199, 233, 200)],
		[Rect2(876, 427, 348, 371), Rect2(-108, -216, 204, 217)],
		[Rect2(39, 829, 363, 411), Rect2(-97, -239, 212, 240)],
		[Rect2(418, 871, 398, 366), Rect2(-98, -213, 233, 214)],
		[Rect2(880, 896, 357, 341), Rect2(-95, -198, 209, 199)],
	],
	[ # extras
		[Rect2(11, 101, 384, 260), Rect2(-57, -38, 113, 77)],
		[Rect2(421, 178, 384, 180), Rect2(-57, -27, 113, 53)],
		[Rect2(827, 68, 409, 286), Rect2(-60, -42, 121, 84)],
		[Rect2(17, 436, 384, 368), Rect2(-113, -109, 227, 217)],
		[Rect2(434, 467, 370, 326), Rect2(-43, -37, 85, 75)],
		[Rect2(850, 467, 371, 326), Rect2(-43, -37, 85, 75)],
		[Rect2(63, 850, 300, 374), Rect2(-88, -110, 177, 221)],
		[Rect2(426, 843, 370, 381), Rect2(-109, -112, 218, 225)],
		[Rect2(812, 948, 430, 218), Rect2(-73, -37, 146, 74)],
	],
]

# The approved poses face left. Only the props use a center pivot.
static func draw(canvas: CanvasItem, sheet: int, frame: int, pos: Vector2, facing: int,
		tint := Color.WHITE, scale := 1.0) -> void:
	var cel: Array = FRAMES[sheet][frame]
	canvas.draw_set_transform(pos.round(), 0.0, Vector2(-facing * scale, scale))
	canvas.draw_texture_rect_region(Textures.art(SHEETS[sheet]), cel[1], cel[0], tint)
	canvas.draw_set_transform(Vector2.ZERO)
	if sheet == EXTRAS and frame == 3:
		canvas.draw_string(FONT, pos.round() + Vector2(9 * facing - 60, 26), "買十送一",
			HORIZONTAL_ALIGNMENT_CENTER, 120, 28, Color("ffdf76") * tint)
