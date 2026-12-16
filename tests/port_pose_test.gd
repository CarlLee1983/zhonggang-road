extends SceneTree

const PortView = preload("res://port_view.gd")
# Foot-relative display bounds from the approved chapter eight preview.
const BOUNDS := [
	[ # passenger
		Rect2(-34, -186, 112, 187),
		Rect2(-58, -184, 140, 185),
		Rect2(-43, -185, 128, 186),
		Rect2(-74, -126, 144, 127),
		Rect2(-104, -139, 204, 140),
		Rect2(-81, -117, 158, 118),
		Rect2(-107, -155, 169, 156),
		Rect2(-69, -169, 161, 170),
		Rect2(-50, -188, 163, 189),
	],
	[ # son
		Rect2(-55, -181, 106, 182),
		Rect2(-71, -146, 138, 147),
		Rect2(-82, -149, 166, 150),
		Rect2(-67, -136, 132, 137),
		Rect2(-113, -140, 187, 141),
		Rect2(-71, -131, 143, 132),
		Rect2(-52, -176, 130, 177),
		Rect2(-105, -157, 164, 158),
		Rect2(-82, -169, 164, 170),
	],
	[ # titan
		Rect2(-143, -231, 285, 232),
		Rect2(-135, -253, 264, 254),
		Rect2(-128, -300, 261, 301),
		Rect2(-145, -280, 287, 281),
		Rect2(-188, -279, 337, 280),
		Rect2(-175, -280, 318, 281),
		Rect2(-138, -321, 279, 322),
		Rect2(-156, -264, 306, 265),
		Rect2(-152, -235, 299, 236),
	],
	[ # gold
		Rect2(-118, -210, 237, 211),
		Rect2(-118, -238, 233, 239),
		Rect2(-113, -242, 250, 243),
		Rect2(-116, -232, 235, 233),
		Rect2(-201, -229, 311, 230),
		Rect2(-163, -223, 286, 224),
		Rect2(-115, -271, 231, 272),
		Rect2(-132, -240, 264, 241),
		Rect2(-121, -230, 253, 231),
	],
	[ # extras
		Rect2(-136, -325, 273, 326),
		Rect2(-135, -325, 271, 326),
		Rect2(-136, -325, 272, 326),
		Rect2(-64, -98, 129, 99),
		Rect2(-36, -91, 73, 92),
		Rect2(-78, -132, 156, 133),
		Rect2(-55, -153, 111, 154),
		Rect2(-51, -180, 103, 181),
		Rect2(-86, -180, 173, 181),
	],
	[ # flee
		Rect2(-89, -185, 179, 173),
		Rect2(-74, -183, 148, 184),
		Rect2(-86, -184, 172, 172),
		Rect2(-72, -185, 145, 186),
		Rect2(-81, -180, 162, 168),
		Rect2(-62, -176, 125, 177),
		Rect2(-77, -180, 155, 168),
		Rect2(-58, -177, 117, 178),
	],
]
var failures := 0


class RecordedCanvas:
	var origin := Vector2.ZERO
	var scale := Vector2.ONE
	var sources: Array[Rect2] = []
	var bounds := Rect2()

	func draw_set_transform(pos: Vector2, _angle := 0.0, zoom := Vector2.ONE) -> void:
		origin = pos
		scale = zoom

	func draw_texture_rect_region(texture: Texture2D, dest: Rect2, src: Rect2) -> void:
		if not Rect2(Vector2.ZERO, texture.get_size()).encloses(src):
			push_error("Outside atlas: %s" % src)
			return
		var rect := Rect2(origin + dest.position * scale, dest.size * scale).abs()
		bounds = rect if sources.is_empty() else bounds.merge(rect)
		sources.append(src)


func _initialize() -> void:
	for sheet in BOUNDS.size():
		for frame in BOUNDS[sheet].size():
			for facing in [-1, 1]:
				var canvas := RecordedCanvas.new()
				PortView.draw(canvas, sheet, frame, Vector2(600.2, 500.9), facing)
				var expected: Rect2 = BOUNDS[sheet][frame]
				if facing != [-1, -1, -1, -1, 1, 1][sheet]:
					expected.position.x = -expected.end.x
				expected.position += Vector2(600, 501)
				var cue := "Sheet %d frame %d facing %d" % [sheet, frame, facing]
				_check(canvas.bounds.is_equal_approx(expected), cue + " misplaced")
				_check(canvas.origin == Vector2.ZERO and canvas.scale == Vector2.ONE, cue + " leaked transform")
	var windup := RecordedCanvas.new()
	var strike := RecordedCanvas.new()
	PortView.draw(windup, PortView.GOLD, 3, Vector2.ZERO, -1)
	PortView.draw(strike, PortView.GOLD, 4, Vector2.ZERO, -1)
	_check(windup.sources == [
		Rect2(43, 435, 340, 90), Rect2(43, 525, 311, 125), Rect2(43, 650, 340, 122),
	], "Gold windup must exclude the extended fist")
	_check(strike.sources == [
		Rect2(357, 436, 450, 214), Rect2(390, 650, 417, 120),
	], "Gold strike must exclude the windup fist")
	print("Port pose failures: ", failures)
	quit(1 if failures else 0)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
