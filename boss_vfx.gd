extends RefCounted

const Textures = preload("res://district_textures.gd")
static var MARKET: Texture2D:
	get: return Textures.art("res://assets/fx/market_vfx.png")
static var MARKET_HEAVY: Texture2D:
	get: return Textures.art("res://assets/fx/market_vfx_heavy.png")
static var MUSEUM: Texture2D:
	get: return Textures.art("res://assets/fx/museum_vfx.png")
const CELL := Vector2(256, 192)
const PIVOT := Vector2(128, 96)
const COLUMNS := 4


static func draw(canvas: CanvasItem, sheet: Texture2D, pos: Vector2, frame: int,
		facing: int, angle := 0.0, scale_vec := Vector2.ONE, tint := Color.WHITE) -> void:
	var idx := clampi(frame, 0, 15)
	var source := Rect2(Vector2(idx % COLUMNS, floori(float(idx) / COLUMNS)) * CELL, CELL)
	canvas.draw_set_transform_matrix(
		Transform2D(angle * facing, Vector2(facing * scale_vec.x, scale_vec.y), 0.0, pos.round())
	)
	canvas.draw_texture_rect_region(sheet, Rect2(-PIVOT, CELL), source, tint)
	canvas.draw_set_transform(Vector2.ZERO)
