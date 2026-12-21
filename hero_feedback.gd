extends RefCounted

enum Warning { NONE, HALF, CRITICAL }

const Combat = preload("res://combat.gd")
const SHEET = preload("res://assets/fighters.png")
const DURATION := 0.65
const INK := Color("151831")
const GOLD := Color("ffda52")
const MINT := Color("68ffe0")
const HEART := [
	"  ###   ###  ",
	" #rrr# #rrr# ",
	"#rwwrr#rrrrr#",
	"#rwrrrWrrrrr#",
	"#rrrrrWrrrrr#",
	" #rrrrWrrrr# ",
	"  #rrrrrrr#  ",
	"   #rrWrr#   ",
	"    #rrr#    ",
	"     #r#     ",
	"      #      ",
]


static func _warning(game: Combat) -> Warning:
	if not game.started or game.state != "fight" or game.hero.hp <= 0:
		return Warning.NONE
	if game.hero.hp * 4 <= game.hero.max_hp:
		return Warning.CRITICAL
	return Warning.HALF if game.hero.hp * 2 <= game.hero.max_hp else Warning.NONE


static func _pulse(warning: Warning, elapsed: float) -> Color:
	if warning == Warning.HALF:
		var glow := 0.5 + 0.5 * cos(elapsed * TAU * 0.65)
		return Color("ff971c").lerp(Color("ffda65"), glow)
	var beat := pow(maxf(0, cos(elapsed * TAU * 1.35)), 2)
	return Color("ef103e").lerp(Color("ff7254"), beat)


static func _label(canvas: CanvasItem, font: Font, value: String, pos: Vector2, size: int, color: Color) -> void:
	canvas.draw_string_outline(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, INK)
	canvas.draw_string(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


static func vitals(canvas: CanvasItem, font: Font, game: Combat, elapsed: float,
		damage: Combat.HeroDamage, age: float) -> void:
	var warning := _warning(game)
	var alert := _pulse(warning, elapsed) if warning != Warning.NONE else INK
	canvas.draw_rect(Rect2(21, 20, 74, 74), alert)
	canvas.draw_rect(Rect2(25, 24, 66, 66), MINT)
	canvas.draw_texture_rect_region(SHEET, Rect2(25, 24, 66, 66), Rect2(87, 7, 181, 181))
	if warning != Warning.NONE:
		canvas.draw_rect(Rect2(104, 21, 62, 34), alert)
		if warning == Warning.HALF:
			_label(canvas, font, "留意", Vector2(115, 46), 20, Color.WHITE)
		else:
			_label(canvas, font, "小心！", Vector2(109, 46), 20, Color.WHITE)
	else:
		_label(canvas, font, "阿豪", Vector2(108, 49), 26, Color.WHITE)
	if game.attack_bonus > 0:
		_label(canvas, font, "攻擊 +%d" % game.attack_bonus, Vector2(172, 48), 17, MINT)
	_label(canvas, font, "$ %d" % game.cash, Vector2(261, 49), 24, GOLD)
	canvas.draw_rect(Rect2(106, 60, 242, 26), INK)
	var rest := game.hero.hp * 10.0 / game.hero.max_hp
	var trail := rest
	if damage != null:
		trail = lerpf(damage.hp_before * 10.0 / game.hero.max_hp, rest, smoothstep(0.12, 0.53, age))
	for i in 10:
		var x := 111 + 23 * i
		canvas.draw_rect(Rect2(x, 65, 21, 16), Color("53364c"))
		# Draw current HP last so a same-step heal always wins over the pale trail.
		if trail > rest and trail > i and rest < i + 1:
			canvas.draw_rect(Rect2(x, 65, minf(1, trail - i) * 21, 16), Color("fff6de"))
		var fill := clampf(rest - i, 0, 1)
		canvas.draw_rect(Rect2(x, 65, fill * 21, 16), Color("ff473b"))
		canvas.draw_rect(Rect2(x, 65, fill * 21, 4), Color("ffa376"))
	if warning != Warning.NONE:
		var hp := "%d / %d HP" % [game.hero.hp, game.hero.max_hp]
		var width := font.get_string_size(hp, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		_label(canvas, font, hp, Vector2(roundf(338 - width), 79), 18, Color.WHITE)


static func _heart_top(game: Combat) -> float:
	# Leave room below for the charge bar and nearby enemy windups.
	var top := game.hero.pos.y - game.hero.height - 226
	for enemy in game.enemies:
		if enemy.pose == "warn" and absf(enemy.pos.x - game.hero.pos.x) < 38:
			top = minf(top, enemy.pos.y - enemy.height - 274)
	return top


static func above_heart(game: Combat, baseline: float, clearance: float) -> float:
	return minf(baseline, _heart_top(game) - clearance) if _warning(game) != Warning.NONE else baseline


static func world(canvas: CanvasItem, font: Font, game: Combat, offset: Vector2, elapsed: float,
		damage: Combat.HeroDamage, age: float, boss_direction: int) -> void:
	var warning := _warning(game)
	if warning != Warning.NONE:
		var origin := (Vector2(game.hero.pos.x - 19, _heart_top(game)) - offset).round()
		var colors := {"#": INK, "w": Color("ffcfbf"), "W": Color.WHITE, "r": _pulse(warning, elapsed), "d": Color("734527")}
		for y in HEART.size():
			for x in HEART[y].length():
				var pixel: String = HEART[y][x]
				if warning == Warning.HALF and x >= 6 and pixel in ["W", "r"]:
					pixel = "d"
				if pixel != " ":
					canvas.draw_rect(Rect2(origin + Vector2(x, y) * 3, Vector2(3, 3)), colors[pixel])
	if damage == null:
		return
	var direction := damage.direction if damage.direction != 0 else -game.hero.facing
	var contact := (damage.contact - offset).round()
	if boss_direction != 0 and not damage.blocked:
		# Each boss already draws a contact burst in its own palette and travel direction.
		direction = boss_direction
	else:
		burst(canvas, contact, direction, damage.blocked, age)
	var amount := "-%d" % (damage.hp_before - damage.hp_after)
	var size := 25 if damage.blocked else 31
	var width := font.get_string_size(amount, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	# Leave room for the hurt pose to recoil into the space beside the contact.
	var distance := 76 if damage.blocked else 118
	var visible := canvas.get_global_transform().affine_inverse() * Rect2(0, 0, 1280, 720)
	var margin := 7 + width / 2
	var x := clampf(contact.x + direction * distance, visible.position.x + margin, visible.end.x - margin)
	var y := contact.y - 17 - 37 * ease(age / DURATION, 0.48)
	var pos := Vector2(x - width / 2, y).round()
	var alpha := 1.0 - smoothstep(0.46, DURATION, age)
	canvas.draw_string_outline(font, pos, amount, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 9, Color(INK, alpha))
	canvas.draw_string(font, pos, amount, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(Color("ff907e"), alpha))


# Each vector is one shard's reach at full force, biased down the hit direction.
const SHARDS := [
	Vector2(71, -13), Vector2(27, 39), Vector2(44, -47), Vector2(-18, 19),
	Vector2(62, 25), Vector2(10, -35), Vector2(42, 5), Vector2(-13, -19),
	Vector2(36, -16), Vector2(8, 31), Vector2(55, 46), Vector2(65, -32),
	Vector2(-23, -4), Vector2(28, -50), Vector2(78, 6), Vector2(40, 23),
]


static func burst(canvas: CanvasItem, contact: Vector2, direction: int, blocked: bool, age: float) -> void:
	if age >= 0.28:
		return
	var heat := Color("fff6de")
	var rim := Color("ff2145")
	var scale := 0.58 if blocked else 1.0
	for i in (8 if blocked else SHARDS.size()):
		var t := (age - (i / 4) * 0.012) / (0.17 + (i % 5) * 0.018)
		if t < 0 or t >= 1:
			continue
		var ray: Vector2 = SHARDS[i] * Vector2(direction, 1) * scale
		var tip := ray * (0.50 + 0.50 * ease(t, 0.55)) + Vector2(0, t * t * 11)
		var count := ceili((1 - t) * ray.length() * 0.21)
		var edge := MINT if blocked and i % 2 == 0 else rim
		var fade := 1 - smoothstep(0.57, 1, t)
		var step := ray.normalized() * 2
		for layer in 2:
			var half := Vector2(2, 2) if layer == 0 else Vector2.ONE
			var ink := Color(edge if layer == 0 else heat, fade)
			for j in count:
				var p := contact + (tip - step * j).snapped(Vector2(2, 2))
				canvas.draw_rect(Rect2(p - half, half * 2), ink)
	if age < 0.085:
		var radius := scale * (1 - age / 0.085)
		for layer in 3:
			var color: Color = [rim, Color("ff8154"), heat][layer]
			var r := ceili(radius * (6 - layer * 1.2))
			for row in range(-r, r + 1):
				var w := maxi(1, r - absi(row) + 1 + (2 if row == 0 else 0))
				canvas.draw_rect(Rect2(contact + Vector2(-2 * w, row * 2 - 1), Vector2(w * 4, 2)), color)
