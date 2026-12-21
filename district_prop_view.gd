extends RefCounted

const Textures = preload("res://district_textures.gd")
const Combat = preload("res://combat.gd")
const Prop = preload("res://district_prop.gd")
const ThrowFx = preload("res://throw_fx.gd")
static var SHEET: Texture2D:
	get: return Textures.art("res://assets/props/district_fixtures.png")
static var ROAD: Texture2D:
	get: return Textures.art("res://assets/props/road.png")
static var BASKET: Texture2D:
	get: return Textures.art("res://assets/props/port_extras.png")
const WOOD = preload("res://assets/props/station_crates.png")
const ROW := {"vending": 0, "scooter": 1, "hydrant": 2, "sign": 3, "bin": 4}
const SHADOW := {"vending": 55, "scooter": 63, "hydrant": 25, "sign": 30, "bin": 47,
	"cone": 26, "crate": 44, "cardboard": 45}
const LABEL := {"vending": "飲料", "scooter": "機車", "hydrant": "噴水", "sign": "招牌",
	"crate": "補給", "cardboard": "補給"}


static func append_actors(actors: Array, prop: Prop) -> void:
	if prop == null:
		return
	actors.append({"pos": prop.pos, "prop": "fixture", "spraying": prop.spraying})
	if prop.pickup != Vector2.ZERO:
		actors.append({"pos": prop.pickup, "prop": "supply"})


static func _column(prop: Prop) -> int:
	if not prop.used or prop.age < 0.0:
		return 0
	match prop.kind:
		"vending": return 1 if prop.age < 0.14 else (2 if prop.age < Prop.DROP_TIME else 0)
		"scooter": return 1 if not prop.blocking else (3 if prop.age >= 0.36 and prop.age < 1.6 else 2)
		"hydrant":
			if prop.age < Prop.SPRAY_TIME:
				return 1
			return 2 + floori(prop.age * 12) % 2 if prop.spraying else 0
		"sign": return 1 if prop.age < 0.20 else (2 if prop.age < Prop.SIGN_FALL else 3)
		"bin":
			if not prop.moving:
				return 3
			return 2 if prop.tossed else 1
	return 0


static func draw(canvas: CanvasItem, prop: Prop, actor: Dictionary, offset: Vector2, hero: Vector2) -> void:
	var feet: Vector2 = (actor.pos - offset).round()
	var supply: bool = actor.prop in ["supply", "healing_basket"]
	var radius: float = 21.0 if supply else SHADOW[prop.kind]
	var covers: bool = actor.pos.y > hero.y and absf(actor.pos.x - hero.x) < radius + 28
	var tint := Color(1, 1, 1, 0.58) if covers else Color.WHITE
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.2))
	canvas.draw_circle(Vector2.ZERO, radius, Color("15112688"))
	canvas.draw_set_transform(feet)
	if supply:
		if actor.prop == "supply" and prop.kind == "vending":
			canvas.draw_texture_rect_region(SHEET, Rect2(-112, -216, 224, 224), Rect2(672, 0, 224, 224), tint)
		else:
			var area := Rect2(-25, -43 - actor.get("height", 0.0), 50, 43)
			canvas.draw_texture_rect_region(BASKET, area, Rect2(834, 452, 410, 351), tint)
	elif prop.kind == "cone":
		var angle := 0.0
		var center := feet - Vector2(0, 32 + prop.height)
		if prop.moving:
			angle = prop.age * TAU * 1.8 * prop.direction
		elif prop.used:
			angle = PI * 0.5 * prop.direction
			center.y += 5
		canvas.draw_set_transform(center, angle)
		canvas.draw_texture_rect_region(ROAD, Rect2(-27, -32, 54, 64), Rect2(116, 97, 231, 274), tint)
	elif prop.kind == "cardboard":
		var broken := prop.used and prop.age >= 0.0
		var area := Rect2(-46, -63, 92, 63) if broken else Rect2(-43, -78, 87, 78)
		canvas.draw_texture_rect_region(ThrowFx.FIXTURES, area, ThrowFx.BROKEN if broken else ThrowFx.STACK, tint)
	elif prop.kind == "crate":
		var frame := 1
		if prop.used and prop.age >= 0.0:
			frame = 3 if prop.age < 0.067 else (4 if prop.age < 0.15 else 2)
		var source := Rect2(ThrowFx.CRATES[frame])
		var size := (source.size * 0.225).round()
		canvas.draw_texture_rect_region(WOOD, Rect2(Vector2(-floorf(size.x / 2), -size.y), size), source, tint)
	else:
		var column := _column(prop)
		var point := feet - Vector2(0, roundf(prop.height))
		# Frame 3 has the fallen sign's base at the left of the debris.
		if prop.kind == "sign" and column == 3:
			point.x += 80 * prop.direction
		canvas.draw_set_transform(point, 0.0, Vector2(prop.direction, 1))
		var source := Rect2(column * 224, ROW[prop.kind] * 224, 224, 224)
		canvas.draw_texture_rect_region(SHEET, Rect2(-112, -216, 224, 224), source, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func prompt(canvas: CanvasItem, font: Font, game: Combat, offset: Vector2) -> void:
	var prop := game.district_prop
	if prop == null or game.state != "fight" or not game.can_attack() or game.hero.height > 0.0 or game.dashing:
		return
	var anchor := prop.pos
	var text := ""
	if game.can_use_fixture():
		text = "L　投擲" if prop.kind == "cone" else "L　推　↓ L　投擲"
	elif prop.in_reach(game.hero.pos, game.hero.facing, 145.0, 42.0):
		text = "J / K　" + LABEL[prop.kind]
	elif prop.pickup != Vector2.ZERO and game.hero.pos.distance_to(prop.pickup) < 260:
		text = "撿取　+10 HP"
		anchor = prop.pickup
	elif prop.blocking and game.hero.pos.distance_to(prop.pos) < 148:
		text = "上下繞過"
	if text.is_empty():
		return
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 18
	var corner := prompt_corner(game, anchor, offset, width)
	canvas.draw_rect(Rect2(corner, Vector2(width, 32)), ThrowFx.INK)
	canvas.draw_string(font, corner + Vector2(9, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ThrowFx.GOLD)


static func prompt_corner(game: Combat, anchor: Vector2, offset: Vector2, width: float) -> Vector2:
	var corner := Vector2(clampf(anchor.x - offset.x - width / 2, 8, 1272 - width), anchor.y + 17).round()
	if game.healing_basket != Vector2.ZERO:
		var feet := (game.healing_basket - offset).round()
		var hint := Rect2(corner, Vector2(width, 32))
		# Reserve the full 42 px arc in flight and the outlined HP label once landed.
		var landed := game.basket_age >= Combat.BASKET_DROP_TIME
		var height := 43 if landed else 85
		var basket := Rect2(feet - Vector2(25, height), Vector2(50, height))
		var label := Rect2(feet - Vector2(36, 75), Vector2(72, 29))
		if hint.intersects(basket) or (landed and hint.intersects(label)):
			var left := feet.x - 40 - width
			var right := feet.x + 40
			var prefer_right := anchor.x >= game.healing_basket.x
			corner.x = right if left < 8 or (prefer_right and right + width <= 1272) else left
	return corner
