extends RefCounted

const Cels = preload("res://station_cels.gd")
const Station = preload("res://station.gd")
const StreetEvents = preload("res://street_events.gd")
const CELL := Vector2(288, 212)
const ANCHOR := Vector2(144, 204)
# The handover point is at the customer's side of the counter.
const COUNTER := Vector2(-108, -12)
static var _stage := -1
static var _sheet: Texture2D


static func prepare(stage: int) -> void:
	if stage == _stage:
		return
	_stage = stage
	_sheet = load("res://assets/props/errand_%d.png" % stage) if Station.is_district(stage) else null


static func append_actors(actors: Array, event: StreetEvents) -> void:
	if event.pickup != Vector2.ZERO:
		actors.append({"prop": "errand", "pos": event.pickup, "frame": 0})
	if event.destination != Vector2.ZERO:
		actors.append({"prop": "errand", "pos": event.destination + COUNTER, "frame": event.recipient_frame})


static func draw(canvas: CanvasItem, stage: int, frame: int, feet: Vector2) -> void:
	prepare(stage)
	feet = feet.round()
	Cels.shadow(canvas, feet, 22 if frame == 0 else 48, 0.49)
	canvas.draw_set_transform(feet, 0.0, Vector2(1 if frame == 0 else -1, 1))
	canvas.draw_texture_rect_region(_sheet, Rect2(-ANCHOR, CELL), Rect2(Vector2(CELL.x * frame, 0), CELL))
	canvas.draw_set_transform(Vector2.ZERO)
