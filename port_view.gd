extends RefCounted

const Textures = preload("res://district_textures.gd")
const PASSENGER := 0
const SON := 1
const TITAN := 2
const GOLD := 3
const EXTRAS := 4
const FLEE := 5
const SHEETS := [
	"res://assets/characters/port_passenger.png",
	"res://assets/characters/port_son.png",
	"res://assets/bosses/port_titan.png",
	"res://assets/bosses/port_gold.png",
	"res://assets/props/port_extras.png",
	"res://assets/characters/port_flee.png",
]
const FRAMES := [
	[ # passenger
		[Rect2(107, 23, 273, 391), Rect2(-37, -161, 112, 161)],
		[Rect2(491, 23, 308, 388), Rect2(-53, -160, 127, 160)],
		[Rect2(908, 21, 298, 393), Rect2(-42, -160, 121, 160)],
		[Rect2(30, 492, 344, 300), Rect2(-65, -112, 127, 111)],
		[Rect2(389, 437, 440, 333), Rect2(-83, -124, 163, 123)],
		[Rect2(855, 489, 370, 303), Rect2(-70, -113, 137, 112)],
		[Rect2(29, 877, 378, 352), Rect2(-92, -134, 144, 134)],
		[Rect2(456, 859, 324, 367), Rect2(-55, -146, 129, 147)],
		[Rect2(884, 839, 341, 392), Rect2(-44, -164, 142, 163)],
	],
	[ # son
		[Rect2(88, 27, 257, 390), Rect2(-53, -157, 103, 157)],
		[Rect2(457, 65, 304, 352), Rect2(-57, -128, 110, 128)],
		[Rect2(863, 68, 346, 339), Rect2(-65, -130, 132, 129)],
		[Rect2(57, 483, 306, 317), Rect2(-58, -118, 113, 117)],
		[Rect2(396, 442, 415, 314), Rect2(-97, -122, 160, 121)],
		[Rect2(860, 494, 343, 306), Rect2(-63, -114, 127, 113)],
		[Rect2(60, 837, 300, 385), Rect2(-48, -153, 119, 153)],
		[Rect2(401, 866, 370, 360), Rect2(-90, -137, 140, 136)],
		[Rect2(851, 844, 359, 378), Rect2(-70, -147, 139, 147)],
	],
	[ # titan
		[Rect2(56, 109, 335, 273), Rect2(-143, -231, 285, 232)],
		[Rect2(479, 77, 311, 299), Rect2(-135, -253, 264, 254)],
		[Rect2(889, 25, 307, 354), Rect2(-128, -300, 261, 301)],
		[Rect2(44, 453, 338, 330), Rect2(-145, -280, 287, 281)],
		[Rect2(420, 454, 396, 329), Rect2(-188, -279, 337, 280)],
		[Rect2(862, 453, 374, 330), Rect2(-175, -280, 318, 281)],
		[Rect2(43, 834, 328, 379), Rect2(-138, -321, 279, 322)],
		[Rect2(451, 906, 360, 312), Rect2(-156, -264, 306, 265)],
		[Rect2(863, 937, 352, 278), Rect2(-152, -235, 299, 236)],
	],
	[ # gold
		[Rect2(47, 68, 343, 306), Rect2(-118, -210, 237, 211)],
		[Rect2(454, 26, 337, 347), Rect2(-118, -238, 233, 239)],
		[Rect2(863, 21, 363, 352), Rect2(-113, -242, 250, 243)],
		[Rect2(43, 435, 340, 337), Rect2(-116, -232, 235, 233)],
		[Rect2(357, 436, 450, 334), Rect2(-201, -229, 311, 230)],
		[Rect2(834, 447, 415, 325), Rect2(-163, -223, 286, 224)],
		[Rect2(30, 822, 335, 394), Rect2(-115, -271, 231, 272)],
		[Rect2(430, 870, 382, 350), Rect2(-132, -240, 264, 241)],
		[Rect2(874, 888, 367, 335), Rect2(-121, -230, 253, 231)],
	],
	[ # extras
		[Rect2(62, 11, 317, 379), Rect2(-136, -325, 273, 326)],
		[Rect2(469, 11, 315, 379), Rect2(-135, -325, 271, 326)],
		[Rect2(874, 11, 316, 379), Rect2(-136, -325, 272, 326)],
		[Rect2(26, 493, 392, 299), Rect2(-64, -98, 129, 99)],
		[Rect2(474, 430, 282, 352), Rect2(-36, -91, 73, 92)],
		[Rect2(834, 452, 410, 351), Rect2(-78, -132, 156, 133)],
		[Rect2(87, 891, 253, 350), Rect2(-55, -153, 111, 154)],
		[Rect2(492, 833, 235, 412), Rect2(-51, -180, 103, 181)],
		[Rect2(853, 851, 375, 393), Rect2(-86, -180, 173, 181)],
	],
	[ # flee
		[Rect2(54, 34, 365, 354), Rect2(-89, -185, 179, 173)],
		[Rect2(536, 28, 302, 376), Rect2(-74, -183, 148, 184)],
		[Rect2(949, 34, 352, 351), Rect2(-86, -184, 172, 172)],
		[Rect2(1430, 28, 295, 379), Rect2(-72, -185, 145, 186)],
		[Rect2(48, 466, 360, 374), Rect2(-81, -180, 162, 168)],
		[Rect2(544, 461, 277, 393), Rect2(-62, -176, 125, 177)],
		[Rect2(942, 467, 344, 373), Rect2(-77, -180, 155, 168)],
		[Rect2(1456, 459, 260, 395), Rect2(-58, -177, 117, 178)],
	],
]


# The adjacent fists cross the cell boundary. Clip at the preview's atlas
# coordinates, keeping every strip on the same scale as the full pose.
const GOLD_STRIPS := {
	3: [Rect2(43, 435, 340, 90), Rect2(43, 525, 311, 125), Rect2(43, 650, 340, 122)],
	4: [Rect2(357, 436, 450, 214), Rect2(390, 650, 417, 120)],
}


# Only the rescue and escape artwork faces right in the original sheets.
static func draw(canvas, sheet: int, frame: int, feet: Vector2, facing: int) -> void:
	var cel: Array = FRAMES[sheet][frame]
	var direction := facing if sheet in [EXTRAS, FLEE] else -facing
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(direction, 1))
	if sheet == GOLD and GOLD_STRIPS.has(frame):
		var src: Rect2 = cel[0]
		var dest: Rect2 = cel[1]
		var scale := dest.size / src.size
		for strip: Rect2 in GOLD_STRIPS[frame]:
			var start := dest.position + (strip.position - src.position) * scale
			canvas.draw_texture_rect_region(Textures.art(SHEETS[sheet]), Rect2(start, strip.size * scale), strip)
	else:
		canvas.draw_texture_rect_region(Textures.art(SHEETS[sheet]), cel[1], cel[0])
	canvas.draw_set_transform(Vector2.ZERO)
