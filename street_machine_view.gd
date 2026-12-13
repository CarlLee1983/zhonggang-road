extends RefCounted

const Station = preload("res://station.gd")
const ATLAS = preload("res://assets/street-machines.png")
# Trimmed bounds put the wheels on the same ground line in every pose.
const LOADER_FRAMES := [Rect2(37, 78, 241, 193), Rect2(340, 55, 266, 217)]
const STREET_FRAMES := {
	Station.PATROL_KIND: [Rect2(51, 362, 209, 220), Rect2(352, 354, 238, 228)],
	Station.TOW_KIND: [Rect2(657, 382, 252, 200), Rect2(950, 368, 287, 214)],
	Station.GURNEY_KIND: [Rect2(36, 675, 233, 222), Rect2(344, 668, 253, 229)],
	Station.COURIER_KIND: [Rect2(666, 678, 237, 217), Rect2(964, 668, 257, 227)],
	Station.BROADCAST_KIND: [Rect2(40, 993, 219, 219), Rect2(342, 959, 231, 253)],
	Station.CONTAINER_KIND: [Rect2(647, 1013, 259, 199), Rect2(959, 993, 274, 219)],
}
# Atlas centers of the exposed hubs. The tires and contact patches stay planted.
const LOADER_HUBS := [
	[Vector2(82, 241), Vector2(114, 242), Vector2(148, 241)],
	[Vector2(381, 244), Vector2(415, 244), Vector2(446, 244)],
]
const STREET_HUBS := {
	Station.PATROL_KIND: [[Vector2(89, 549), Vector2(151, 550)], [Vector2(395, 549), Vector2(462, 548)]],
	Station.TOW_KIND: [[Vector2(705, 550), Vector2(811, 550)], [Vector2(1010, 550), Vector2(1101, 550)]],
	Station.GURNEY_KIND: [[Vector2(74, 878), Vector2(204, 878)], [Vector2(383, 878), Vector2(529, 878)]],
	Station.COURIER_KIND: [[Vector2(732, 861), Vector2(860, 864)], [Vector2(1033, 862), Vector2(1176, 867)]],
	Station.BROADCAST_KIND: [[Vector2(109, 1183)], [Vector2(421, 1185)]],
	Station.CONTAINER_KIND: [[Vector2(700, 1181), Vector2(792, 1181)], [Vector2(1004, 1181), Vector2(1037, 1182), Vector2(1071, 1183), Vector2(1108, 1180)]],
}
const STREET_HUB_RADIUS := {
	Station.PATROL_KIND: Vector2(10, 12), Station.TOW_KIND: Vector2(9, 11),
	Station.GURNEY_KIND: Vector2(5, 7), Station.COURIER_KIND: Vector2(10, 11),
	Station.BROADCAST_KIND: Vector2(9, 11), Station.CONTAINER_KIND: Vector2(8, 10),
}
const SUSPENSION_JOINT := {
	Station.GURNEY_KIND: 823.0, Station.COURIER_KIND: 824.0,
	Station.BROADCAST_KIND: 1140.0, Station.CONTAINER_KIND: 1135.0,
}
const LAUNCH_TRAY := -57.0


static func texture(canvas: CanvasItem, kind: int, tint: Color, elite: bool) -> void:
	var loader := kind < Station.PATROL_KIND
	var frame: Rect2 = LOADER_FRAMES[int(elite)] if loader else STREET_FRAMES[kind][int(elite)]
	canvas.draw_texture_rect_region(ATLAS, _target(frame, loader), frame, tint)


static func _target(frame: Rect2, loader: bool) -> Rect2:
	var size := frame.size * (0.64 if loader else minf(174.0 / frame.size.x, 134.0 / frame.size.y))
	return Rect2(Vector2(-size.x * (0.46 if loader else 0.5), -size.y), size)


static func tray_height(elite: bool, raised: float) -> float:
	return lerpf(-22.0 if elite else -20.0, LAUNCH_TRAY, raised)


static func loader(canvas: CanvasItem, tint: Color, elite: bool, raised: float, travel: float, spin: float, load: float) -> void:
	var variant := int(elite)
	var frame: Rect2 = LOADER_FRAMES[variant]
	var target := _target(frame, true)
	var seam := 499.0 if elite else 185.0
	var rail_right := 537.0 if elite else 221.0
	var cross_member := 214.0
	var chassis := Rect2(frame.position, Vector2(seam - frame.position.x, cross_member - frame.position.y))
	piece(canvas, ATLAS, frame, target, chassis, tint, Vector2(0, load), Vector2(0, -load))
	var track := Rect2(frame.position.x, cross_member, chassis.size.x, frame.end.y - cross_member)
	piece(canvas, ATLAS, frame, target, track, tint)
	# The high reference pose exposes the lower rail that the lowered fork hides.
	var fixed_rail := Rect2(seam, frame.position.y, rail_right - seam, 205.0 - frame.position.y)
	piece(canvas, ATLAS, frame, target, fixed_rail, tint)
	var exposed_rail := Rect2(1122, 197, 39, 64) if elite else Rect2(811, 221, 39, 39)
	var behind_fork := Rect2(seam, 205, rail_right - seam, frame.end.y - 207)
	_blit(canvas, ATLAS, frame, target, exposed_rail, behind_fork, tint)
	var fork := Rect2(seam, 205, frame.end.x - seam, 59)
	var down := (tray_height(elite, raised) - tray_height(elite, 0.0)) / 0.64
	piece(canvas, ATLAS, frame, target, fork, tint, Vector2(0, down), Vector2(travel / 0.64, 0))
	if not is_zero_approx(spin):
		for hub: Vector2 in LOADER_HUBS[variant]:
			rotor(canvas, ATLAS, frame, target, hub, Vector2(10, 11), spin, tint)


static func drive(canvas: CanvasItem, kind: int, tint: Color, elite: bool, spin: float, compression: float, hinge: float) -> void:
	var frame: Rect2 = STREET_FRAMES[kind][int(elite)]
	var target := _target(frame, false)
	if kind == Station.PATROL_KIND and not is_zero_approx(hinge):
		var seam := 510.0 if elite else 183.0
		var shield := Rect2(seam, 478, frame.end.x - seam, 83)
		_front_panel(canvas, frame, target, shield, hinge, tint)
	elif kind == Station.TOW_KIND and not is_zero_approx(hinge):
		var boom := Rect2(frame.position, Vector2(134.0 if elite else 99.0, 466.0 - frame.position.y))
		var cabin := Rect2(boom.end.x, frame.position.y, frame.end.x - boom.end.x, boom.size.y)
		var base := Rect2(frame.position.x, boom.end.y, frame.size.x, frame.end.y - boom.end.y)
		piece(canvas, ATLAS, frame, target, cabin, tint)
		piece(canvas, ATLAS, frame, target, base, tint)
		shear(canvas, ATLAS, frame, target, boom, Vector2(hinge, -absf(hinge) * 0.25), Vector2.ZERO, tint)
	elif not is_zero_approx(compression):
		var joint: float = SUSPENSION_JOINT.get(kind, frame.end.y - 73.0)
		suspension(canvas, ATLAS, frame, target, joint, joint + 38, compression, tint)
	else:
		canvas.draw_texture_rect_region(ATLAS, target, frame, tint)
	if not is_zero_approx(spin):
		for hub: Vector2 in STREET_HUBS[kind][int(elite)]:
			rotor(canvas, ATLAS, frame, target, hub, STREET_HUB_RADIUS[kind], spin, tint)
	if kind == Station.BROADCAST_KIND and not is_zero_approx(hinge):
		var cones := [Vector2(99, 1067), Vector2(224, 1070)] if not elite else [Vector2(400, 1041), Vector2(542, 1039)]
		for cone: Vector2 in cones:
			var at := cone + Vector2(0, compression)
			rotor(canvas, ATLAS, frame, target, at, Vector2(12, 18), 0.0, tint, hinge, cone)


static func _front_panel(canvas: CanvasItem, frame: Rect2, target: Rect2, panel: Rect2, extension: float, tint: Color) -> void:
	var back := Rect2(frame.position, Vector2(panel.position.x - frame.position.x, frame.size.y))
	var roof := Rect2(panel.position.x, frame.position.y, panel.size.x, panel.position.y - frame.position.y)
	var base := Rect2(panel.position.x, panel.end.y, panel.size.x, frame.end.y - panel.end.y)
	piece(canvas, ATLAS, frame, target, back, tint)
	piece(canvas, ATLAS, frame, target, roof, tint)
	piece(canvas, ATLAS, frame, target, base, tint)
	# The attachment edge and the tire below it stay fixed while the shield thrusts.
	var corners := PackedVector2Array([
		panel.position, Vector2(panel.end.x, panel.position.y), Vector2(panel.end.x, panel.get_center().y),
		panel.end, Vector2(panel.position.x, panel.end.y),
	])
	var posed := corners.duplicate()
	posed[2].x += extension / _scale(frame, target).x
	art_polygon(canvas, ATLAS, frame, target, corners, posed, tint)


static func suspension(canvas: CanvasItem, art: Texture2D, frame: Rect2, target: Rect2, upper: float, lower: float, compression: float, tint: Color) -> void:
	var roof := Rect2(frame.position, Vector2(frame.size.x, upper - frame.position.y))
	var spring := Rect2(frame.position.x, upper, frame.size.x, lower - upper)
	var base := Rect2(frame.position.x, lower, frame.size.x, frame.end.y - lower)
	piece(canvas, art, frame, target, roof, tint, Vector2(0, compression))
	piece(canvas, art, frame, target, spring, tint, Vector2(0, compression), Vector2(0, -compression))
	piece(canvas, art, frame, target, base, tint)


static func piece(canvas: CanvasItem, art: Texture2D, frame: Rect2, target: Rect2, source: Rect2, tint: Color, shift := Vector2.ZERO, stretch := Vector2.ZERO) -> void:
	var scale := _scale(frame, target)
	var rect := Rect2(target.position + (source.position - frame.position) * scale + shift * scale, (source.size + stretch) * scale)
	canvas.draw_texture_rect_region(art, rect, source, tint)


static func _blit(canvas: CanvasItem, art: Texture2D, frame: Rect2, target: Rect2, source: Rect2, at: Rect2, tint: Color) -> void:
	var scale := _scale(frame, target)
	canvas.draw_texture_rect_region(art, Rect2(target.position + (at.position - frame.position) * scale, at.size * scale), source, tint)


static func _scale(frame: Rect2, target: Rect2) -> Vector2:
	return target.size / frame.size


static func shear(canvas: CanvasItem, art: Texture2D, frame: Rect2, target: Rect2, region: Rect2, top: Vector2, bottom: Vector2, tint: Color) -> void:
	var corners := PackedVector2Array([region.position, Vector2(region.end.x, region.position.y), region.end, Vector2(region.position.x, region.end.y)])
	var posed := PackedVector2Array([corners[0] + top, corners[1] + top, corners[2] + bottom, corners[3] + bottom])
	art_polygon(canvas, art, frame, target, corners, posed, tint)


static func rotor(canvas: CanvasItem, art: Texture2D, frame: Rect2, target: Rect2, center: Vector2, radius: Vector2, angle: float, tint: Color, pressure := 0.0, source_center := Vector2.ZERO) -> void:
	var rest := PackedVector2Array()
	var posed := PackedVector2Array()
	if source_center == Vector2.ZERO:
		source_center = center
	for i in 16:
		var direction := Vector2.RIGHT.rotated(TAU * i / 16.0)
		rest.append(source_center + direction.rotated(-angle) * radius * (1.0 - pressure))
		posed.append(center + direction * radius)
	art_polygon(canvas, art, frame, target, rest, posed, tint)


static func art_polygon(canvas: CanvasItem, art: Texture2D, frame: Rect2, target: Rect2, source: PackedVector2Array, posed: PackedVector2Array, tint: Color) -> void:
	var scale := _scale(frame, target)
	var tex_size := art.get_size()
	var corners := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in source.size():
		corners.append(target.position + (posed[i] - frame.position) * scale)
		uv.append(source[i] / tex_size)
	canvas.draw_polygon(corners, PackedColorArray([tint]), uv, art)
