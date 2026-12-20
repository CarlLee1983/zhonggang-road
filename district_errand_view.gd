extends RefCounted

const Textures = preload("res://district_textures.gd")
const Cels = preload("res://station_cels.gd")
const StreetEvents = preload("res://street_events.gd")
const CELL := Vector2(288, 212)
const ANCHOR := Vector2(144, 204)
# The handover point is at the customer's side of the counter.
const COUNTER := Vector2(-108, -12)


static func append_actors(actors: Array, event: StreetEvents) -> void:
	if event.pickup != Vector2.ZERO:
		actors.append({"prop": "errand", "pos": event.pickup, "frame": 0})
	if event.destination != Vector2.ZERO:
		actors.append({"prop": "errand", "pos": event.destination + COUNTER, "frame": event.recipient_frame})


static func draw(canvas: CanvasItem, stage: int, frame: int, feet: Vector2) -> void:
	feet = feet.round()
	Cels.shadow(canvas, feet, 22 if frame == 0 else 48, 0.49)
	canvas.draw_set_transform(feet, 0.0, Vector2(1 if frame == 0 else -1, 1))
	var sheet := Textures.texture(stage, Textures.ERRAND)
	canvas.draw_texture_rect_region(sheet, Rect2(-ANCHOR, CELL), Rect2(Vector2(CELL.x * frame, 0), CELL))
	canvas.draw_set_transform(Vector2.ZERO)
