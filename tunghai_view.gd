extends RefCounted
## Whole-body poses use a foot pivot. Story items pivot around their center.
const KIOSK := 0
const GHOST := 1
const COW := 2
const PROPS := 3
static var BRIDGE: Texture2D:
	get: return Textures.art("res://assets/ghost-bridge.png")
const SHEETS := [
	"res://assets/characters/registration_kiosk.png",
	"res://assets/characters/bridge_ghost.png",
	"res://assets/bosses/tunghai_cow.png",
	"res://assets/props/tunghai_clues.png",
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
		[Rect2(73, 42, 231, 357), Rect2(-69, -162, 105, 162)],
		[Rect2(438, 35, 301, 355), Rect2(-74, -159, 135, 159)],
		[Rect2(792, 58, 442, 301), Rect2(-103, -129, 200, 136)],
		[Rect2(51, 450, 288, 346), Rect2(-75, -161, 134, 161)],
		[Rect2(391, 443, 436, 353), Rect2(-61, -156, 193, 156)],
		[Rect2(864, 450, 350, 346), Rect2(-85, -162, 164, 162)],
		[Rect2(49, 871, 321, 338), Rect2(-76, -152, 144, 151)],
		[Rect2(451, 835, 267, 387), Rect2(-70, -164, 113, 164)],
		[Rect2(821, 835, 373, 388), Rect2(-70, -164, 157, 164)],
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

const Textures = preload("res://district_textures.gd")

static func draw(canvas: CanvasItem, sheet: int, frame: int, pos: Vector2, facing: int,
		tint := Color.WHITE, scale := 1.0) -> void:
	var cel: Array = FRAMES[sheet][frame]
	canvas.draw_set_transform(pos.round(), 0.0, Vector2(facing * scale, scale))
	canvas.draw_texture_rect_region(Textures.art(SHEETS[sheet]), cel[1], cel[0], tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_bridge(canvas: CanvasItem, left := 140.0) -> void:
	# Preserve the aspect ratio and keep the promenade at the fighters' feet.
	canvas.draw_texture_rect(BRIDGE, Rect2(-12 - roundf(left), 0, 1584, 720), false)
