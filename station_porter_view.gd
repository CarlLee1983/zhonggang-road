extends RefCounted

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
# Full V1 cels. Each column has its own distance from the front edge to the wheels.
const EDGES := [0, 440, 865, 1310, 1774]
const FRONT := [91, 72, 76, 94]
const RECOIL := 8  # First cel of the fall sheet.
const FALL := [
	Rect2(161, 82, 438, 366), Rect2(816, 80, 581, 368),
	Rect2(39, 572, 626, 345), Rect2(751, 717, 763, 235),
]
static var poses: ImageTexture
static var falls: ImageTexture


# Bake the preview's 0.45 alpha discard once, without changing other actors' ink.
static func _cutout(sheet: Texture2D) -> ImageTexture:
	var body := sheet.get_image()
	body.convert(Image.FORMAT_RGBA8)
	var pixels := body.get_data()
	for i in range(3, pixels.size(), 4):
		if pixels[i] < 115:
			pixels[i] = 0
	body.set_data(body.get_width(), body.get_height(), false, Image.FORMAT_RGBA8, pixels)
	return ImageTexture.create_from_image(body)


static func release_cutouts() -> void:
	poses = null
	falls = null


static func prepare() -> void:
	if poses == null and DisplayServer.get_name() != "headless":
		poses = _cutout(load("res://assets/characters/station_porter.png"))
		falls = _cutout(load("res://assets/characters/station_porter_fall.png"))


static func draw(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	draw_frame(canvas, feet, foe.facing, body_frame(foe, time))


static func body_frame(foe: Combat.Fighter, time: float) -> int:
	var frame := 0
	match foe.pose:
		"hurt":
			return RECOIL
		"walk":
			frame = 2 + int(time * 6.0) % 2
		"warn":
			frame = 1
			if foe.street_move == "loader":
				frame = 4 if foe._pose_time > 0.30 else (5 if foe._pose_time > 0.15 else 6)
		"throw":
			# Cel 6 already contains a flying box. Switch to empty hands at launch.
			frame = 7
			if foe._boxes_left > 0 and foe._pose_time < 0.17:
				frame = 4 if foe._pose_time > 0.11 else (5 if foe._pose_time > 0.055 else 6)
		"charge":
			frame = 2 + int((Station.CART_CHARGE_TIME - foe._pose_time) * 12.0) % 2
	return frame


static func draw_frame(canvas: CanvasItem, feet: Vector2, facing: int, frame: int) -> void:
	if poses == null:
		return
	if frame == RECOIL:
		fall(canvas, feet, -facing, 0.0)
		return
	var col := frame % 4
	var crop := Rect2(EDGES[col], 444 if frame >= 4 else 0, EDGES[col + 1] - EDGES[col], 400 if frame >= 4 else 402)
	var size := crop.size * 0.58
	canvas.draw_set_transform(feet, 0, Vector2(facing, 1))
	canvas.draw_texture_rect_region(poses, Rect2(Vector2(FRONT[col], 0) - size, size), crop)
	canvas.draw_set_transform(Vector2.ZERO)


static func fall(canvas: CanvasItem, feet: Vector2, away: int, age: float) -> void:
	if falls == null:
		return
	var frame := 0 if age < 0.12 else (1 if age < 0.29 else (2 if age < 0.54 else 3))
	var crop: Rect2 = FALL[frame]
	var size := crop.size * 0.51
	canvas.draw_set_transform(feet, 0, Vector2(-away, 1))
	canvas.draw_texture_rect_region(falls, Rect2(Vector2(-size.x * 0.69, -size.y), size), crop)
	canvas.draw_set_transform(Vector2.ZERO)
