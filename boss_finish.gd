extends RefCounted

const Fall = preload("res://boss_fall.gd")
const Combat = preload("res://combat.gd")
const Route = preload("res://route.gd")
const HOLD := Fall.STAGGER
const LAND := Fall.IMPACT
const DURATION := 2.15
const INK := Color("12142c")
const GOLD := Color("ffcc39")
const CREAM := Color("fff7cf")
const RED := Color("df3c27")
const MINT := Color("68ffe0")

var time := 0.0
var stage: int
var feet: Vector2
var facing: int
var direction: int
var reward: String


func _init(stop: int, boss: Combat.Fighter, away: int, cash: int, hp: int) -> void:
	stage = stop
	feet = boss.pos
	facing = boss.facing
	direction = away
	reward = "+$%d" % cash
	if hp > 0:
		reward += "     +%d HP" % hp


func shake() -> float:
	var age := time if time < LAND else time - LAND
	var force := 6.0 if time < LAND else 4.0
	return roundf(force * sin(age * 104.0) * (1.0 - smoothstep(0.0, 0.21, age)))


func draw_body(canvas: CanvasItem, left: float) -> void:
	Fall.draw(canvas, stage, feet - Vector2(left, 0), facing, direction, time)


func draw_backdrop(canvas: CanvasItem) -> void:
	var strength := 1.0 - smoothstep(1.76, DURATION, time)
	canvas.draw_rect(Rect2(0, 0, 1280, 720), Color(INK, strength * 0.43))


func draw(canvas: CanvasItem, font: Font, hit: Vector2) -> void:
	var fade := 1.0 - smoothstep(1.92, DURATION, time)
	var bars := roundf(40 * smoothstep(0.0, 0.14, time) * fade)
	for y in [0.0, 720.0 - bars]:
		canvas.draw_rect(Rect2(0, y, 1280, bars), INK)
	if stage == Route.WUQI and time >= LAND:
		_center(canvas, font, Route.WUQI_WARNING, 654, 26, MINT)
	if time < 0.36:
		var burst := time / 0.36
		for i in 18:
			var ray := Vector2.RIGHT.rotated(i * TAU / 18.0)
			var reach := 105 + (i * 37) % 110
			var tip := hit + ray * reach * (0.45 + burst)
			var base := hit + ray * reach * (0.1 + 1.35 * burst)
			var side := ray.orthogonal() * (1.0 - burst) * 8
			canvas.draw_colored_polygon(PackedVector2Array([base - side, tip, base + side]), GOLD if i % 3 else CREAM)
		canvas.draw_rect(Rect2(0, 0, 1280, 720), Color(CREAM, 0.40 * (1.0 - smoothstep(0.0, 0.12, time))))
	if time < 0.08:
		return
	var slam := smoothstep(0.08, 0.23, time)
	var settle := smoothstep(0.68, 0.88, time)
	var scale := (1.46 - 0.46 * slam - 0.38 * settle) * fade
	if scale < 0.02:
		return
	var origin := Vector2(640, 198 - 59 * settle)
	var slant := Transform2D(Vector2(scale, -0.045 * scale), Vector2(-0.17 * scale, scale), origin)
	canvas.draw_set_transform_matrix(slant)
	for side: int in [-1, 1]:
		for i in 3:
			var x := (180 + i * 16) * side
			canvas.draw_rect(Rect2(x, -16 + 13 * i, side * (128 - i * 32) * slam, 7).abs(), RED if i == 1 else GOLD)
	var text := "K.O."
	var size := 146
	var x := -font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2
	for y in [65, 52]:
		canvas.draw_string_outline(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 18, INK)
		canvas.draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, RED if y == 65 else GOLD)
	canvas.draw_string(font, Vector2(x, 46), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, CREAM)
	canvas.draw_set_transform(Vector2.ZERO)
	if time < 0.81:
		return
	var reveal := smoothstep(0.81, 1.0, time)
	var width := 334.0 * reveal * fade
	if width < 2:
		return
	var ribbon := PackedVector2Array([Vector2(656 - width, 208), Vector2(656 + width, 208),
		Vector2(624 + width, 286), Vector2(624 - width, 286)])
	canvas.draw_colored_polygon(ribbon, INK)
	canvas.draw_line(ribbon[0], ribbon[1], GOLD, 5)
	canvas.draw_line(ribbon[2], ribbon[3], RED, 5)
	if width > 254:
		var stop: Dictionary = Route.STOPS[stage]
		var name: String = Route.FATHER_NAME if stage == 9 else stop.boss
		if stage == Route.FINAL_STAGE:
			name = Route.PORT_BOSSES[2]
		_center(canvas, font, "擊敗  " + name, 261, 44, CREAM)
		_center(canvas, font, reward, 334, 34, MINT)


static func _center(canvas: CanvasItem, font: Font, text: String, y: int, size: int, color: Color) -> void:
	var x := roundf(640 - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2)
	canvas.draw_string_outline(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, INK)
	canvas.draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
