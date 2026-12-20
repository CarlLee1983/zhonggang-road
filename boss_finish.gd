extends RefCounted

const Energy = preload("res://boss_energy.gd")
const Blast = preload("res://boss_blast.gd")
const Fall = preload("res://boss_fall.gd")
const Combat = preload("res://combat.gd")
const Route = preload("res://route.gd")
const HOLD := Fall.STAGGER
enum Kind { HUMAN, CREATURE, MACHINE, SPIRIT }
const LAND := Fall.IMPACT
var kind: Kind
var stamp := 0.22
var reward_time := 0.95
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
	match stage:
		3, 9, Route.WUQI:
			kind = Kind.HUMAN
			stamp = LAND + 0.13
			reward_time = 1.29
		15, Route.FINAL_STAGE:
			kind = Kind.MACHINE
		Route.DADU_PEAK:
			kind = Kind.SPIRIT
		_:
			kind = Kind.CREATURE
	feet = boss.pos
	facing = boss.facing
	direction = away
	reward = "+$%d" % cash
	if hp > 0:
		reward += "     +%d HP" % hp


func shake() -> float:
	var age := time if time < LAND else time - LAND
	var force := 6.0 if time < LAND else 4.0
	if time >= LAND and kind == Kind.CREATURE:
		force = 9.0
	if time >= LAND and kind == Kind.SPIRIT:
		return 0.0
	if kind == Kind.MACHINE and time >= Blast.FINAL:
		age = time - Blast.FINAL
		force = 8.0
	return roundf(force * sin(age * 104.0) * (1.0 - smoothstep(0.0, 0.21, age)))


func play_cues(sound: Node, before: float) -> void:
	if before < stamp and time >= stamp:
		sound.cue("ko_stamp")
	if before < LAND and time >= LAND:
		sound.cue("station_whoosh" if kind == Kind.SPIRIT else "boss_land")
	if before < reward_time and time >= reward_time:
		sound.cue("ko_reward")
	if kind == Kind.SPIRIT and before < 1.43 and time >= 1.43:
		sound.cue("punch_ready")
	if kind != Kind.MACHINE:
		return
	for start: float in Blast.TIMES:
		if before < start and time >= start:
			sound.cue("ko_pop")
	if before < Blast.FINAL and time >= Blast.FINAL:
		sound.cue("ko_blast")


func draw_body(canvas: CanvasItem, left: float) -> void:
	Fall.draw(canvas, stage, feet - Vector2(left, 0), facing, direction, time)


func draw_backdrop(canvas: CanvasItem) -> void:
	var strength := 1.0 - smoothstep(1.76, DURATION, time)
	canvas.draw_rect(Rect2(0, 0, 1280, 720), Color(INK, strength * 0.43))


func draw(canvas: CanvasItem, font: Font, hit: Vector2, left: float, cleared_line: String) -> void:
	var screen_feet := feet - Vector2(left, 0)
	if kind == Kind.MACHINE:
		_draw_machine(canvas, screen_feet)
	elif kind == Kind.SPIRIT:
		Energy.spirit(canvas, Fall.center_at(stage, screen_feet, facing, direction, time), time)
	if kind == Kind.HUMAN and time < 0.47:
		_pressure(canvas, hit)
	_draw_card(canvas, font, hit, cleared_line)


func _pressure(canvas: CanvasItem, hit: Vector2) -> void:
	var t := clampf((time - 0.09) / 0.38, 0.0, 1.0)
	var radius := 26.0 + 206.0 * (1.0 - pow(1.0 - t, 2))
	for i in 7:
		var angle := -1.46 + 0.45 * i
		var trail := PackedVector2Array()
		for j in 9:
			var ray := Vector2.from_angle(angle + j * 0.045)
			ray.x *= direction
			trail.append(hit + ray * Vector2(1.22, 0.70) * (radius + 14.0 * (i % 3)))
		canvas.draw_polyline(trail, Color(CREAM, (1.0 - t) * 0.88), 1.0 + 7.0 * (1.0 - t))


func _draw_machine(canvas: CanvasItem, screen_feet: Vector2) -> void:
	Energy.machinery(canvas, Fall.center_at(stage, screen_feet, facing, direction, time), time)
	for i in Blast.TIMES.size():
		var start: float = Blast.TIMES[i]
		if time >= start and time < start + 0.32:
			var center := Fall.center_at(stage, screen_feet, facing, direction, start)
			Blast.draw(canvas, center + Blast.OFFSETS[i] * Vector2(direction, 1), time - start, i)
	if time >= Blast.FINAL:
		var center := Fall.center_at(stage, screen_feet, facing, direction, Blast.FINAL)
		Blast.draw(canvas, center, time - Blast.FINAL, stage, true)


func _draw_card(canvas: CanvasItem, font: Font, hit: Vector2, cleared_line: String) -> void:
	var fade := 1.0 - smoothstep(1.92, DURATION, time)
	var bars := roundf(40 * smoothstep(0.0, 0.14, time) * fade)
	for y in [0.0, 720.0 - bars]:
		canvas.draw_rect(Rect2(0, y, 1280, bars), INK)
	if not cleared_line.is_empty():
		_center(canvas, font, cleared_line, 654, 26, MINT)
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
	var start := LAND if kind == Kind.HUMAN else 0.08
	if time < start:
		return
	var slam := smoothstep(start, stamp, time)
	var squash := slam * (1.0 - smoothstep(stamp, stamp + 0.14, time))
	var settle := smoothstep(reward_time - 0.27, reward_time - 0.07, time)
	var scale := (1.46 - 0.46 * slam - 0.38 * settle) * fade
	if scale < 0.02:
		return
	if time >= LAND:
		_confetti(canvas, time - LAND)
	var origin := Vector2(640, 198 - 59 * settle + 12 * squash)
	var slant := Transform2D(Vector2(scale, -0.045 * scale), Vector2(-0.17 * scale, scale), origin)
	slant.x *= 1.0 + 0.14 * squash
	slant.y *= 1.0 - 0.21 * squash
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
	if time < reward_time - 0.14:
		return
	var reveal := smoothstep(reward_time - 0.14, reward_time + 0.05, time)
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
		var label := "擊敗  " + name
		var half_text := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x * 0.5
		for side in [-1, 1]:
			for i in 3:
				if width - 44 - i * 22 < half_text + 25:
					break
				var pos := Vector2(640 + side * (width - 44 - i * 22), 246)
				canvas.draw_line(pos + Vector2(-6, 15), pos + Vector2(6, -15), GOLD if i == 0 else RED, 10)
		_center(canvas, font, label, 261, 44, CREAM)
		_center(canvas, font, reward, 334, 34, MINT)


# Sample the same arcs on every redraw, including while paused.
static func _confetti(canvas: CanvasItem, age: float) -> void:
	for i in 48:
		var t := age - (i * 17 % 11) * 0.012
		if t <= 0.0:
			continue
		var side := 1 if i % 2 else -1
		var x := 640 + side * (256 + t * (86 + i * 97 % 335))
		var y := 247 + t * (520 * t - 194 - i * 61 % 387)
		if y < 50 or y > 580:
			continue
		var color: Color = [GOLD, MINT, CREAM, GOLD, RED][i % 5]
		color.a = 1.0 - smoothstep(0.82, 1.24, t)
		var tip := Vector2.RIGHT.rotated(i + side * t * 9) * (4 + i % 5)
		canvas.draw_line(Vector2(x, y) - tip, Vector2(x, y) + tip, color, 2 + 5 * absf(sin(i + t * 12)))


static func _center(canvas: CanvasItem, font: Font, text: String, y: int, size: int, color: Color) -> void:
	var x := roundf(640 - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2)
	canvas.draw_string_outline(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, INK)
	canvas.draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
