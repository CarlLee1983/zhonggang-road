extends RefCounted

const BAG_HEIGHT := [80, 46, 55, 52]
const SHADOW := [25.0, 28.0, 32.0]
const SIDEWALK := 108.0 / 159.0
const TAG := [0.5, 0.5, 0.5, 0.5, 0.56, 0.54, 0.54, 0.5, 0.62, 0.56, 0.57, 0.5]
const SOLES := [64, 100, 100, 136, 64, 64, 107, 117, 65, 85, 148, 107]
const HIPS := [78, 54, 54, 57, 79, 58, 55, 51, 54, 58, 64, 77, 107, 72, 116, 51]

# Tight bounds measured on the approved sheets after discarding alpha below 115.
const LUGGAGE := [
	Rect2i(76, 20, 204, 334), Rect2i(370, 72, 331, 268), Rect2i(755, 84, 298, 254), Rect2i(1113, 114, 303, 207),
	Rect2i(44, 375, 250, 338), Rect2i(355, 427, 345, 281), Rect2i(744, 443, 326, 262), Rect2i(1101, 462, 331, 232),
	Rect2i(18, 737, 273, 329), Rect2i(348, 780, 352, 277), Rect2i(714, 793, 345, 257), Rect2i(1101, 814, 327, 227),
]
const TRAVELER := [
	Rect2i(133, 11, 151, 333), Rect2i(447, 11, 180, 333), Rect2i(800, 11, 183, 333), Rect2i(1127, 22, 215, 322),
	Rect2i(133, 365, 177, 339), Rect2i(483, 367, 147, 337), Rect2i(802, 383, 184, 321), Rect2i(1152, 405, 190, 299),
	Rect2i(133, 737, 168, 338), Rect2i(459, 734, 167, 341), Rect2i(757, 734, 230, 341), Rect2i(1145, 733, 206, 342),
]
const WALKER := [
	Rect2i(96, 28, 156, 264), Rect2i(419, 28, 107, 264), Rect2i(727, 28, 100, 264), Rect2i(1029, 28, 113, 264),
	Rect2i(93, 341, 162, 261), Rect2i(420, 343, 106, 259), Rect2i(727, 341, 101, 261), Rect2i(1033, 342, 106, 260),
	Rect2i(110, 652, 117, 258), Rect2i(413, 653, 112, 257), Rect2i(707, 656, 131, 254), Rect2i(1011, 674, 145, 235),
	Rect2i(58, 969, 209, 224), Rect2i(409, 966, 137, 256), Rect2i(667, 973, 223, 220), Rect2i(1031, 969, 119, 253),
]
static var _bags: Array[ImageTexture] = []
static var _traveler: Array[ImageTexture] = []
static var _walker: Array[ImageTexture] = []


static func release_cutouts() -> void:
	_bags.clear()
	_traveler.clear()
	_walker.clear()


static func prepare() -> void:
	if not _bags.is_empty() or DisplayServer.get_name() == "headless":
		return
	_bags = _cutout(load("res://assets/props/station_luggage.png"), LUGGAGE)
	_traveler = _cutout(load("res://assets/characters/station_traveler.png"), TRAVELER)
	_walker = _cutout(load("res://assets/characters/station_walker.png"), WALKER)


# Separate textures preserve the preview's nearest-neighbor sampling at half pixels.
static func _cutout(sheet: Texture2D, frames: Array) -> Array[ImageTexture]:
	var image := sheet.get_image()
	image.convert(Image.FORMAT_RGBA8)
	var pixels := image.get_data()
	for i in range(3, pixels.size(), 4):
		if pixels[i] < 115:
			pixels[i] = 0
	image.set_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, pixels)
	var textures: Array[ImageTexture] = []
	for frame: Rect2i in frames:
		textures.append(ImageTexture.create_from_image(image.get_region(frame)))
	return textures


static func shadow(canvas: CanvasItem, at: Vector2, radius: float, alpha: float) -> void:
	canvas.draw_set_transform(at.round(), 0, Vector2(1, 0.20))
	canvas.draw_circle(Vector2.ZERO, radius, Color(0.07, 0.06, 0.13, alpha))
	canvas.draw_set_transform(Vector2.ZERO)


static func bag(canvas: CanvasItem, feet: Vector2, id: int, pose := 0, scale := 1.0, alpha := 1.0) -> void:
	if _bags.is_empty():
		return
	var index := id + pose * 4
	var texture := _bags[index]
	var size := (texture.get_size() * (float(BAG_HEIGHT[id]) / _bags[id].get_height()) * scale).round()
	var pivot := Vector2(roundf(size.x * TAG[index]), size.y)
	canvas.draw_texture_rect(texture, Rect2(feet.round() - pivot, size), false, Color(Color.WHITE, alpha))


static func traveler(canvas: CanvasItem, feet: Vector2, frame: int) -> void:
	if _traveler.is_empty():
		return
	var texture := _traveler[frame]
	var ratio := 108.0 / 333.0
	var size := (texture.get_size() * ratio).round()
	var pivot := Vector2(roundf(SOLES[frame] * ratio), size.y)
	canvas.draw_texture_rect(texture, Rect2(feet.round() - pivot, size), false)


static func walker(canvas: CanvasItem, feet: Vector2, frame: int, direction: int) -> void:
	if _walker.is_empty():
		return
	var texture := _walker[frame]
	var ratio := 100.0 / 264.0
	var size := (texture.get_size() * ratio).round()
	var airborne := frame == 12 or frame == 14
	var lift := 10.0 if airborne else 0.0
	if frame == 3 or frame == 7:
		lift = 1.0
	shadow(canvas, feet, 14.0 if airborne else 19.0, 0.22)
	canvas.draw_set_transform(feet.round(), 0, Vector2(direction, 1))
	var pivot := Vector2(roundf(HIPS[frame] * ratio), size.y + lift)
	canvas.draw_texture_rect(texture, Rect2(-pivot, size), false)
	canvas.draw_set_transform(Vector2.ZERO)


static func pet(canvas: CanvasItem, feet: Vector2, frame: int, direction: int) -> void:
	var source := Rect2((frame % 4) * 64, (frame / 4) * 48, 64, 48)
	shadow(canvas, feet, 16, 0.22)
	canvas.draw_set_transform(feet.round(), 0, Vector2(direction, 1))
	canvas.draw_texture_rect_region(preload("res://assets/characters/sidewalk.png"), Rect2(-32, -46, 64, 48), source)
	canvas.draw_set_transform(Vector2.ZERO)
