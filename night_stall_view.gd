extends RefCounted

const Textures = preload("res://district_textures.gd")
const Station = preload("res://station.gd")
const Machine = preload("res://street_machine_view.gd")
static var ART: Texture2D:
	get: return Textures.art("res://assets/characters/night_stall.png")
const DEFEAT_TIME := 1.24
# Coordinates in the original painting. The wheel contact line is y=1240.
const FRAME := Rect2(0, 0, 1254, 1254)
const BODY := Rect2(-79, -155, 156.75, 156.75)
const TICKET_CENTER := Vector2(41, -101)
const PAPER := [Vector2(821, 365), Vector2(919, 322), Vector2(981, 318),
		Vector2(1004, 386), Vector2(1034, 423), Vector2(1089, 453),
		Vector2(1096, 500), Vector2(1066, 537), Vector2(978, 546),
		Vector2(1005, 486), Vector2(928, 521), Vector2(855, 442)]


static func applies(stop: int, kind: int) -> bool:
	return stop == 4 and kind == Station.STALL_KIND


static func _ticket(canvas: CanvasItem, center: Vector2, angle: float, tint: Color) -> void:
	# Keep 001 readable when the cart changes direction.
	canvas.draw_set_transform(center, angle)
	Machine.art_polygon(canvas, ART, FRAME, Rect2(BODY.position - TICKET_CENTER, BODY.size), PAPER,
		PAPER, tint)


static func _cart(canvas: CanvasItem, placement: Transform2D, spin: float, extension: float,
		tint: Color, flutter: float, attached := true) -> void:
	canvas.draw_set_transform_matrix(placement)
	if extension > 0.0:
		# Slide the striped valance down its runners to the existing strike edge.
		var edge := BODY.position.x + 1108.0 / 8.0
		var travel := (Station.STALL_REACH - edge) * 8.0
		Machine.piece(canvas, ART, FRAME, BODY, Rect2(400, 82, 708, 196), tint,
			Vector2(travel, 182) * extension)
	# Leave the ticket free to swing and fly off, restoring the two support posts behind it.
	for section: Rect2 in [Rect2(0, 0, 1254, 317), Rect2(0, 317, 820, 229),
			Rect2(0, 546, 1254, 708)]:
		Machine.piece(canvas, ART, FRAME, BODY, section, tint)
	Machine.piece(canvas, ART, FRAME, BODY, Rect2(1000, 546, 48, 100), tint,
		Vector2(0, -229), Vector2(0, 129))
	Machine.shear(canvas, ART, FRAME, BODY, Rect2(855, 510, 37, 36),
		Vector2(25, -193), Vector2.ZERO, tint)
	if spin != 0.0:
		Machine.rotor(canvas, ART, FRAME, BODY, Vector2(346, 1060), Vector2(97, 135), spin, tint)
	if attached:
		_ticket(canvas, placement * TICKET_CENTER, placement.y.angle() - PI * 0.5 + flutter, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw(canvas: CanvasItem, feet: Vector2, facing: int, pose: String,
		remaining: float, time: float, tilt := 0.0) -> void:
	var extension := 0.0
	var spin := 0.0
	var tint := Color.WHITE
	var flutter := 0.05 * sin(time * 6.0)
	if pose != "knocked_down":
		canvas.draw_set_transform(feet, 0, Vector2(1, 0.16))
		canvas.draw_circle(Vector2.ZERO, 67, Color("151126aa"))
	match pose:
		"walk":
			spin = time * 8.0
			flutter = 0.17 * sin(time * 13.0)
		"warn":
			extension = 0.54 * (1.0 - smoothstep(0.0, 0.9, remaining))
			flutter = sin(time * 39.0) * extension * 0.4
			if int(time * 12.0) % 2 == 0:
				tint = Color(1.35, 1.18, 0.92)
		"canopy":
			extension = smoothstep(0.0, 0.58, remaining)
		"hurt":
			tilt = -facing * 0.14 * smoothstep(0.0, 0.18, remaining)
			tint = Color("ffc0aa")
	var placement := Transform2D(tilt, Vector2(facing, 1), 0, feet.round())
	_cart(canvas, placement, spin, extension, tint, flutter)


static func defeat(canvas: CanvasItem, feet: Vector2, away: int, age: float) -> void:
	var flight := minf(age / 0.58, 1.0)
	var bounce := clampf((age - 0.58) / 0.2, 0.0, 1.0)
	var angle := away * (PI * 0.5 * flight - 0.13 * sin(PI * bounce))
	var center := feet + Vector2(away * 121.0 * flight, -77 + 11 * flight
		- 280 * flight * (1.0 - flight) - 10 * sin(PI * bounce))
	var origin := center + Vector2(0, 77).rotated(angle)
	var tint := Color(Color.WHITE, 1.0 - smoothstep(0.82, DEFEAT_TIME, age))
	_cart(canvas, Transform2D(angle, Vector2(-away, 1), 0, origin), age * 14, 0, tint, 0, false)
	var drift := minf(age / 1.0, 1.0)
	var paper := (TICKET_CENTER * Vector2(-away, 1)).lerp(Vector2(-away * 76, -12), drift)
	paper += Vector2(24 * sin(TAU * drift), -345 * drift * (1.0 - drift))
	_ticket(canvas, feet + paper, away * (TAU * drift + 0.6 * sin(3 * PI * drift)), tint)
	canvas.draw_set_transform(Vector2.ZERO)
