extends RefCounted

const SEA = preload("res://assets/ghost-ship/sea.png")
const END = preload("res://assets/ghost-ship/end.png")
const SCREEN := Rect2(0, 0, 1280, 720)
const RIGHT := ["hero-run", "hero-actions", "museum_boss", "city_family", "black_swan",
	"tunghai_cow", "plaza_dancer", "port_extras"]
const SHEETS := {
	"city_family": preload("res://assets/characters/city_family.png"),
	"port_titan": preload("res://assets/bosses/port_titan.png"),
	"port_passenger": preload("res://assets/characters/port_passenger.png"),
	"port_extras": preload("res://assets/props/port_extras.png"),
	"black_swan": preload("res://assets/bosses/black_swan.png"),
	"traffic_beast": preload("res://assets/bosses/traffic_beast.png"),
	"tunghai_cow": preload("res://assets/bosses/tunghai_cow.png"),
	"tunghai_clues": preload("res://assets/props/tunghai_clues.png"),
	"dadu_wind": preload("res://assets/bosses/dadu_wind.png"),
	"wuqi_aunt": preload("res://assets/bosses/wuqi_aunt.png"),
	"museum_boss": preload("res://assets/bosses/museum_boss.png"),
	"plaza_dancer": preload("res://assets/characters/plaza_dancer.png"),
	"hero-run": preload("res://assets/hero-run.png"),
	"hero-actions": preload("res://assets/hero-actions.png"),
	"captain": preload("res://assets/ghost-ship/captain.png"),
	"wrath": preload("res://assets/ghost-ship/wrath.png"),
}

# Keep the preview's crops and foot offsets where they differ from earlier chapters.
const FRAMES := {
	"city_family": [
		[Rect2(93, 13, 154, 285), Rect2(-43, -165, 90, 166)],
		[Rect2(384, 13, 174, 286), Rect2(-48, -166, 102, 167)],
		[Rect2(677, 57, 207, 238), Rect2(-51, -138, 121, 139)],
		[Rect2(984, 18, 223, 281), Rect2(-56, -163, 130, 164)],
		[Rect2(18, 325, 283, 257), Rect2(-60, -149, 165, 150)],
		[Rect2(357, 345, 254, 268), Rect2(-75, -155, 148, 156)],
		[Rect2(667, 354, 216, 259), Rect2(-65, -150, 126, 151)],
		[Rect2(979, 348, 238, 264), Rect2(-65, -153, 139, 154)],
		[Rect2(51, 633, 217, 302), Rect2(-71, -193, 140, 195)],
		[Rect2(358, 633, 225, 303), Rect2(-70, -194, 145, 195)],
		[Rect2(638, 662, 263, 272), Rect2(-79, -174, 169, 175)],
		[Rect2(984, 627, 241, 308), Rect2(-76, -197, 155, 198)],
		[Rect2(25, 968, 281, 273), Rect2(-76, -175, 181, 176)],
		[Rect2(343, 997, 249, 244), Rect2(-70, -156, 160, 157)],
		[Rect2(647, 964, 254, 277), Rect2(-84, -177, 164, 178)],
		[Rect2(965, 1002, 262, 237), Rect2(-84, -151, 169, 153)],
	],
	"port_titan": [
		[Rect2(56, 109, 335, 273), Rect2(-144, -231, 285, 232)],
		[Rect2(479, 77, 311, 299), Rect2(-135, -253, 264, 254)],
		[Rect2(889, 25, 307, 354), Rect2(-128, -300, 261, 301)],
		[Rect2(44, 453, 338, 330), Rect2(-146, -280, 287, 281)],
		[Rect2(420, 454, 396, 329), Rect2(-188, -279, 337, 280)],
		[Rect2(862, 453, 374, 330), Rect2(-175, -280, 318, 281)],
		[Rect2(43, 834, 328, 379), Rect2(-138, -321, 279, 322)],
		[Rect2(451, 906, 360, 312), Rect2(-156, -264, 306, 265)],
		[Rect2(863, 937, 352, 278), Rect2(-152, -235, 299, 236)],
	],
	"port_passenger": [
		[Rect2(123, 8, 238, 398), Rect2(-34, -186, 112, 187)],
		[Rect2(487, 11, 298, 394), Rect2(-58, -184, 140, 185)],
		[Rect2(921, 10, 272, 396), Rect2(-43, -185, 128, 186)],
		[Rect2(53, 524, 306, 271), Rect2(-74, -126, 144, 127)],
		[Rect2(377, 464, 434, 298), Rect2(-104, -139, 204, 140)],
		[Rect2(889, 543, 336, 252), Rect2(-81, -117, 158, 118)],
		[Rect2(23, 899, 359, 332), Rect2(-108, -155, 169, 156)],
		[Rect2(456, 866, 342, 361), Rect2(-70, -169, 161, 170)],
		[Rect2(893, 834, 347, 402), Rect2(-50, -188, 163, 189)],
	],
	"port_extras": [
		[Rect2(62, 11, 317, 379), Rect2(-136, -325, 273, 326)],
		[Rect2(469, 11, 315, 379), Rect2(-136, -325, 271, 326)],
		[Rect2(874, 11, 316, 379), Rect2(-136, -325, 272, 326)],
		[Rect2(26, 493, 392, 299), Rect2(-64, -98, 129, 99)],
		[Rect2(474, 430, 282, 352), Rect2(-36, -91, 73, 92)],
		[Rect2(834, 452, 410, 351), Rect2(-78, -132, 156, 133)],
		[Rect2(87, 891, 253, 350), Rect2(-56, -153, 111, 154)],
		[Rect2(492, 833, 235, 412), Rect2(-52, -180, 103, 181)],
		[Rect2(853, 851, 375, 393), Rect2(-86, -180, 173, 181)],
	],
	"black_swan": preload("res://seventh_view.gd").FRAMES[4],
	"traffic_beast": preload("res://chaoma_view.gd").FRAMES[4],
	"tunghai_cow": preload("res://tunghai_view.gd").FRAMES[2],
	"tunghai_clues": preload("res://tunghai_view.gd").FRAMES[3],
	"dadu_wind": preload("res://dadu_view.gd").FRAMES[1],
	"wuqi_aunt": preload("res://coast_view.gd").FRAMES[1],
	"captain": [
		[Rect2(9, 2, 376, 410), Rect2(-125, -245, 233, 254)],
		[Rect2(433, 2, 379, 410), Rect2(-118, -245, 235, 254)],
		[Rect2(850, 57, 404, 355), Rect2(-125, -209, 250, 220)],
		[Rect2(16, 434, 372, 355), Rect2(-116, -218, 231, 220)],
		[Rect2(388, 422, 475, 376), Rect2(-171, -226, 294, 233)],
		[Rect2(871, 430, 383, 376), Rect2(-119, -224, 237, 233)],
		[Rect2(10, 789, 370, 461), Rect2(-115, -276, 229, 286)],
		[Rect2(380, 908, 460, 346), Rect2(-155, -193, 285, 215)],
		[Rect2(870, 917, 384, 337), Rect2(-119, -193, 238, 209)],
	],
	"wrath": [
		[Rect2(1, 22, 410, 374), Rect2(-164, -284, 328, 299)],
		[Rect2(424, 5, 412, 375), Rect2(-165, -292, 330, 300)],
		[Rect2(840, 0, 414, 384), Rect2(-166, -298, 331, 307)],
		[Rect2(22, 405, 371, 381), Rect2(-149, -295, 297, 305)],
		[Rect2(393, 410, 444, 376), Rect2(-205, -291, 355, 301)],
		[Rect2(859, 410, 395, 376), Rect2(-158, -291, 316, 301)],
		[Rect2(12, 811, 397, 419), Rect2(-159, -318, 318, 335)],
		[Rect2(409, 846, 423, 394), Rect2(-169, -290, 338, 315)],
		[Rect2(832, 854, 422, 380), Rect2(-169, -285, 338, 304)],
	],
}


static func draw(canvas, key: String, frame: int, feet: Vector2, facing: int = -1,
		opacity: float = 1.0) -> void:
	var src: Rect2
	var dest: Rect2
	if key in FRAMES:
		var pose: Array = FRAMES[key][frame]
		src = pose[0]
		dest = pose[1]
	else:
		var size := Vector2(192, 192)
		if key == "museum_boss" or key == "plaza_dancer":
			size = Vector2(360, 288) if key == "museum_boss" else Vector2(256, 192)
			src = Rect2(Vector2(frame % 4, frame >> 2) * size, size)
		else:
			const OFFSETS := [0, 314, 627, 940]
			src = Rect2(OFFSETS[frame % 4], OFFSETS[frame >> 2], 313, 313)
		dest = Rect2(Vector2(-size.x / 2, 16 - size.y), size)
	var zoom := 1.17 if key == "plaza_dancer" else 1.0
	var direction := facing if key in RIGHT else -facing
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(direction, 1) * zoom)
	canvas.draw_texture_rect_region(SHEETS[key], dest, src, Color(1, 1, 1, opacity))
	canvas.draw_set_transform(Vector2.ZERO)


static func background(canvas, index: int, shade := 0.18) -> void:
	var crop := Rect2(index % 2 * 836 + 3, ((index % 4) >> 1) * 471 + 3, 830, 464)
	canvas.draw_texture_rect_region(SEA if index < 4 else END, SCREEN, crop)
	canvas.draw_rect(SCREEN, Color(Color("03081b"), shade))
