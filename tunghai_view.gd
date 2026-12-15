extends RefCounted
## Whole-body poses use a foot pivot. Story items pivot around their center.
const KIOSK := 0
const GHOST := 1
const COW := 2
const PROPS := 3
const BRIDGE := preload("res://assets/ghost-bridge.png")
const SHEETS := [
	preload("res://assets/characters/registration_kiosk.png"),
	preload("res://assets/characters/bridge_ghost.png"),
	preload("res://assets/bosses/tunghai_cow.png"),
	preload("res://assets/props/tunghai_clues.png"),
]
const FRAMES := [
	[ # kiosk
		[Rect2(0, 0, 418, 418), Rect2(-137, -212, 242, 242)],
		[Rect2(418, 0, 418, 418), Rect2(-122, -212, 242, 242)],
		[Rect2(836, 0, 418, 418), Rect2(-97, -211, 242, 242)],
		[Rect2(0, 418, 411, 418), Rect2(-133, -199, 238, 242)],
		[Rect2(411, 418, 368, 418), Rect2(-126, -197, 213, 242)],
		[Rect2(779, 418, 475, 418), Rect2(-83, -197, 276, 242)],
		[Rect2(0, 836, 418, 418), Rect2(-115, -187, 242, 242)],
		[Rect2(418, 836, 418, 418), Rect2(-125, -188, 242, 242)],
		[Rect2(836, 836, 418, 418), Rect2(-118, -198, 242, 242)],
	],
	[ # ghost
		[Rect2(0, 0, 418, 403), Rect2(-120, -195, 213, 206)],
		[Rect2(418, 0, 372, 403), Rect2(-96, -185, 190, 206)],
		[Rect2(790, 0, 464, 403), Rect2(-127, -161, 237, 206)],
		[Rect2(0, 403, 418, 401), Rect2(-108, -192, 213, 205)],
		[Rect2(418, 403, 428, 401), Rect2(-67, -190, 218, 205)],
		[Rect2(846, 403, 408, 401), Rect2(-99, -192, 208, 205)],
		[Rect2(0, 804, 418, 450), Rect2(-104, -208, 213, 230)],
		[Rect2(418, 804, 402, 450), Rect2(-94, -191, 185, 207)],
		[Rect2(820, 804, 434, 450), Rect2(-89, -191, 200, 207)],
	],
	[ # cow
		[Rect2(0, 0, 418, 418), Rect2(-142, -243, 263, 263)],
		[Rect2(418, 0, 418, 418), Rect2(-128, -245, 263, 263)],
		[Rect2(836, 0, 418, 418), Rect2(-116, -241, 263, 263)],
		[Rect2(0, 418, 418, 418), Rect2(-124, -232, 263, 263)],
		[Rect2(418, 418, 418, 418), Rect2(-88, -229, 263, 263)],
		[Rect2(836, 418, 418, 418), Rect2(-91, -227, 263, 263)],
		[Rect2(0, 836, 418, 418), Rect2(-115, -232, 263, 263)],
		[Rect2(418, 836, 418, 418), Rect2(-145, -234, 263, 263)],
		[Rect2(836, 836, 418, 418), Rect2(-122, -234, 263, 263)],
	],
	[ # props
		[Rect2(0, 0, 418, 418), Rect2(-65, -65, 130, 130)],
		[Rect2(418, 0, 418, 418), Rect2(-65, -65, 130, 130)],
		[Rect2(836, 0, 418, 418), Rect2(-65, -65, 130, 130)],
		[Rect2(0, 418, 418, 418), Rect2(-75, -75, 150, 150)],
		[Rect2(418, 418, 418, 418), Rect2(-75, -75, 150, 150)],
		[Rect2(836, 418, 418, 418), Rect2(-75, -75, 150, 150)],
		[Rect2(0, 836, 418, 418), Rect2(-48, -48, 96, 96)],
		[Rect2(418, 836, 418, 418), Rect2(-48, -48, 96, 96)],
		[Rect2(836, 836, 418, 418), Rect2(-48, -48, 96, 96)],
	],
]


static func draw(canvas: CanvasItem, sheet: int, frame: int, pos: Vector2, facing: int,
		tint := Color.WHITE, scale := 1.0) -> void:
	var cel: Array = FRAMES[sheet][frame]
	canvas.draw_set_transform(pos.round(), 0.0, Vector2(facing * scale, scale))
	canvas.draw_texture_rect_region(SHEETS[sheet], cel[1], cel[0], tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_bridge(canvas: CanvasItem, left := 140.0) -> void:
	# Preserve the aspect ratio and keep the promenade at the fighters' feet.
	canvas.draw_texture_rect(BRIDGE, Rect2(-12 - roundf(left), 0, 1584, 720), false)
