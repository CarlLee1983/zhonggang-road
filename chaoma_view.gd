extends RefCounted
## Whole-body frames in order: driver, coach, taxi, truck, traffic beast.
const SHEETS := [
	preload("res://assets/characters/chaoma_driver.png"),
	preload("res://assets/characters/chaoma_traffic.png"),
	preload("res://assets/bosses/traffic_beast.png"),
]
# Source crop and destination relative to the feet, in game pixels.
const FRAMES := [
	[
		[Rect2(66, 30, 249, 339), Rect2(-86, -181, 134, 183)],
		[Rect2(483, 37, 266, 332), Rect2(-81, -177, 144, 179)],
		[Rect2(888, 37, 274, 331), Rect2(-85, -177, 148, 179)],
		[Rect2(48, 434, 290, 352), Rect2(-90, -188, 157, 190)],
		[Rect2(458, 446, 303, 337), Rect2(-90, -180, 164, 182)],
		[Rect2(840, 465, 406, 314), Rect2(-79, -167, 219, 170)],
		[Rect2(29, 899, 364, 288), Rect2(-84, -153, 197, 156)],
		[Rect2(462, 853, 309, 334), Rect2(-91, -178, 167, 180)],
		[Rect2(852, 908, 323, 284), Rect2(-89, -151, 174, 153)],
	],
	[
		[Rect2(7, 132, 395, 223), Rect2(-225, -250, 450, 254)],
		[Rect2(406, 132, 418, 223), Rect2(-256, -250, 477, 254)],
		[Rect2(845, 132, 397, 222), Rect2(-226, -249, 453, 253)],
	],
	[
		[Rect2(19, 551, 379, 194), Rect2(-138, -139, 277, 142)],
		[Rect2(430, 539, 385, 204), Rect2(-141, -146, 281, 149)],
		[Rect2(846, 554, 390, 190), Rect2(-142, -136, 285, 139)],
	],
	[
		[Rect2(21, 960, 370, 213), Rect2(-150, -169, 300, 173)],
		[Rect2(431, 936, 374, 237), Rect2(-151, -189, 303, 192)],
		[Rect2(847, 963, 388, 209), Rect2(-157, -166, 314, 169)],
	],
	[
		[Rect2(29, 120, 359, 251), Rect2(-153, -220, 320, 223)],
		[Rect2(445, 82, 370, 289), Rect2(-151, -254, 329, 257)],
		[Rect2(858, 30, 384, 340), Rect2(-147, -299, 342, 303)],
		[Rect2(28, 529, 373, 264), Rect2(-136, -231, 332, 235)],
		[Rect2(435, 426, 364, 366), Rect2(-156, -322, 324, 326)],
		[Rect2(839, 555, 399, 238), Rect2(-158, -208, 355, 212)],
		[Rect2(8, 922, 397, 271), Rect2(-149, -238, 353, 241)],
		[Rect2(418, 879, 390, 314), Rect2(-181, -276, 347, 279)],
		[Rect2(836, 959, 412, 250), Rect2(-173, -219, 367, 223)],
	],
]


static func draw(canvas: CanvasItem, feet: Vector2, facing: int, actor: int, frame: int,
		tint := Color.WHITE, scale := 1.0) -> void:
	var cel: Array = FRAMES[actor][frame]
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(facing * scale, scale))
	canvas.draw_texture_rect_region(SHEETS[[0, 1, 1, 1, 2][actor]], cel[1], cel[0], tint)
	canvas.draw_set_transform(Vector2.ZERO)
