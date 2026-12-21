extends RefCounted
## Whole-body frames in order: driver, coach, taxi, truck, traffic beast.
const SHEETS := [
	"res://assets/characters/chaoma_driver.png",
	"res://assets/characters/chaoma_traffic.png",
	"res://assets/bosses/traffic_beast.png",
]
# Source crop and destination relative to the feet, in game pixels.
const FRAMES := [
	[
		[Rect2(64, 36, 272, 349), Rect2(-80, -162, 126, 162)],
		[Rect2(474, 39, 282, 346), Rect2(-73, -159, 129, 158)],
		[Rect2(881, 41, 292, 343), Rect2(-77, -159, 135, 158)],
		[Rect2(61, 445, 283, 334), Rect2(-82, -168, 143, 168)],
		[Rect2(436, 448, 332, 331), Rect2(-88, -161, 161, 161)],
		[Rect2(839, 462, 397, 316), Rect2(-66, -149, 189, 150)],
		[Rect2(40, 883, 355, 291), Rect2(-70, -136, 167, 137)],
		[Rect2(453, 842, 321, 331), Rect2(-84, -159, 154, 158)],
		[Rect2(849, 880, 343, 299), Rect2(-79, -134, 154, 134)],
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

const Textures = preload("res://district_textures.gd")

static func draw(canvas: CanvasItem, feet: Vector2, facing: int, actor: int, frame: int,
		tint := Color.WHITE, scale := 1.0) -> void:
	var cel: Array = FRAMES[actor][frame]
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(facing * scale, scale))
	canvas.draw_texture_rect_region(Textures.art(SHEETS[[0, 1, 1, 1, 2][actor]]), cel[1], cel[0], tint)
	canvas.draw_set_transform(Vector2.ZERO)
