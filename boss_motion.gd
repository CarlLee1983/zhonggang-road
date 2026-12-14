extends RefCounted

const Details = preload("res://boss_details.gd")
const GRID := 10
# Cadence in radians/second, stride, weight transfer, and follow-through.
const MOVEMENT := {
	3: Vector4(16.5, 1.10, 1.00, 1.15),
	6: Vector4(7.5, 0.85, 1.40, 0.90),
	9: Vector4(12.5, 0.69, 0.65, 0.85),
	12: Vector4(17.5, 1.35, 0.85, 1.15),
	15: Vector4(9.5, 0.92, 1.15, 1.05),
	18: Vector4(13.5, 0.87, 0.79, 1.35),
	21: Vector4(11.5, 1.02, 0.75, 1.25),
	24: Vector4(8.5, 1.10, 1.28, 1.02),
	27: Vector4(6.5, 0.72, 1.52, 1.20),
}
# Fixed sockets share the sprite's local coordinates with the equipment draw.
const SOCKETS := {
	9: [Vector2(42, -112), Vector2(41, -111), Vector2(88, -122), Vector2(56, -135)],
	15: [Vector2(53, -120), Vector2(47, -132), Vector2(93, -141), Vector2(57, -154)],
	21: [Vector2(53, -117), Vector2(50, -111), Vector2(97, -124), Vector2(62, -141)],
	24: [Vector2(54, -123), Vector2(51, -116), Vector2(92, -135), Vector2(59, -153)],
	27: [Vector2(-60, -187), Vector2(-42, -184), Vector2(-48, -186), Vector2(-31, -194)],
}
static var _triangles := _grid_triangles()


static func gait(stage: int, elapsed: float) -> float:
	var style: Vector4 = MOVEMENT[stage]
	return sin(elapsed * style.x)


static func draw(canvas: CanvasItem, sheet: Texture2D, dest: Rect2, crop: Rect2, tint: Color,
		phase: String, progress: float, elapsed: float, stage: int, hit: bool, frame: int) -> void:
	if phase.is_empty():
		canvas.draw_texture_rect_region(sheet, dest, crop, tint)
		return

	var style: Vector4 = MOVEMENT[stage]
	var stride := elapsed * style.x
	var pose := _force(phase, progress)
	var walk := 1.0 if phase == "approach" else 0.0
	var direction := -1.0 if stage == 3 else 1.0
	var recoil := 0.026 if hit else 0.0
	var hip := Vector2(cos(stride - 0.45) * 0.017 * walk + pose.x * 0.26,
		sin(stride * 2.0 - 0.60) * 0.017 * walk + pose.y * 0.57)
	var shoulder := Vector2(-cos(stride - 0.08) * 0.022 * walk + pose.x - recoil,
		sin(stride * 2.0 - 0.33) * 0.013 * walk + pose.y)
	var head := Vector2(cos(stride - 0.93) * 0.016 * walk + pose.x * 0.74 - recoil * 1.3,
		sin(stride * 2.0 - 1.05) * 0.010 * walk + pose.y * 0.89 - recoil * 0.29)
	var breath := sin(elapsed * 5.6 + stage) * 0.005
	shoulder.y += breath
	head.y += breath * 0.71
	var left_step := _step(stride, walk * style.y)
	var right_step := _step(stride + PI, walk * style.y)
	var socket := Vector2.INF
	if SOCKETS.has(stage) and (stage != 21 or phase == "warn"):
		socket = SOCKETS[stage][frame]

	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var size := sheet.get_size()
	# The next cell intrudes at the bottom of the suit row and beside the mechanic.
	var first := crop.position + Vector2(0.5, 0.5)
	var last := crop.end - Vector2(0.5, 0.5)
	if stage == 9:
		last.y -= 4.5
	if stage == 15 and frame == 0:
		last.x -= 5.0
	for row in range(GRID + 1):
		var y := float(row) / GRID
		var hip_weight := smoothstep(0.57, 0.76, y)
		var head_weight := 1.0 - smoothstep(0.28, 0.48, y)
		var leg_weight := smoothstep(0.66, 0.91, y)
		for col in range(GRID + 1):
			var x := float(col) / GRID
			var uv := Vector2(x, y)
			var local := dest.position + dest.size * uv
			var across := (x - 0.50) * direction
			var torso := shoulder.lerp(hip, hip_weight).lerp(head, head_weight)
			# The leading shoulder extends further than the rear shoulder.
			torso.x += across * (pose.x * 1.3 + sin(stride) * 0.031 * walk) * (1.0 - hip_weight) * (1.0 - head_weight)
			torso.y += across * sin(stride - 0.38) * 0.026 * walk * (1.0 - leg_weight)
			var foot := left_step.lerp(right_step, smoothstep(0.41, 0.59, x))
			var motion := torso.lerp(foot, leg_weight)
			var freedom := 1.0
			if socket.is_finite():
				freedom = smoothstep(18.0, 60.0, local.distance_to(socket))
			points.append(local + motion * Vector2(direction * style.w, style.z) * dest.size.y * freedom)
			# Keep nearest-neighbor samples inside the atlas cell, including fractional cells.
			var sample := (crop.position + crop.size * uv).clamp(first, last)
			uvs.append(sample / size)

	# Follow the mesh at the sewn edge, preserving the cel's rigid pixel size.
	var origin: Vector2 = Details.ORIGINS[stage][frame]
	var front := stage in [3, 9, 15]
	var edge := Vector2(8, 0) if front or stage == 24 else Vector2(30, 12)
	var cell := ((origin + edge) / dest.size * GRID).round()
	var anchor := points[int(cell.y) * (GRID + 1) + int(cell.x)]
	origin += anchor - cell * dest.size / GRID
	if not front:
		Details.draw(canvas, origin, stage, frame, phase, progress, elapsed, tint)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _triangles, points,
		PackedColorArray([tint]), uvs, PackedInt32Array(), PackedFloat32Array(), sheet.get_rid())
	if front:
		Details.draw(canvas, origin, stage, frame, phase, progress, elapsed, tint)


static func _step(stride: float, weight: float) -> Vector2:
	# A lifted foot swings through while the other traces the ground.
	return Vector2(cos(stride) * 0.053, -maxf(sin(stride), 0.0) * 0.037) * weight


static func _force(phase: String, progress: float) -> Vector2:
	match phase:
		"warn":
			return Vector2(-0.047, 0.052) * smoothstep(0.0, 0.88, progress)
		"active":
			var extension := smoothstep(0.0, 0.18, progress)
			var settle := smoothstep(0.37, 1.0, progress)
			var release := Vector2(-0.047, 0.052).lerp(Vector2(0.092, -0.033), extension)
			return release.lerp(Vector2(0.032, 0.066), settle)
		"recover":
			return Vector2(0.032 * (1.0 - smoothstep(0.0, 0.42, progress)),
				0.066 * (1.0 - smoothstep(0.05, 1.0, progress)))
		"enrage":
			var swell := sin(progress * PI)
			return Vector2(sin(progress * TAU * 2.0) * 0.022, -0.037) * swell
	return Vector2.ZERO


static func _grid_triangles() -> PackedInt32Array:
	var indices := PackedInt32Array()
	for row in GRID:
		for col in GRID:
			var top_left := row * (GRID + 1) + col
			var bottom_left := top_left + GRID + 1
			indices.append_array(PackedInt32Array([
				top_left, top_left + 1, bottom_left, top_left + 1, bottom_left + 1, bottom_left,
			]))
	return indices
