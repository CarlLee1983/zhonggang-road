extends RefCounted

const IMPACT := 0.78
const FINISH := 1.80
const STAGGER := 0.16
const SETTLE := 1.06
const GOLD := Color("f5bf59")
const BRIGHT := Color("fff1b0")
const INK := Color("241c2a")
const MARKET_SHEET := preload("res://assets/bosses/market_boss.png")
const CHIEFS_EARLY := preload("res://assets/chiefs0.png")
const CHIEFS_LATE := preload("res://assets/chiefs1.png")

# Tight crops of each boss's guard frame at its existing combat scale.
# The outline points track the silhouette's floor contact and screen edges as it turns.
const BODIES := {
	3: [MARKET_SHEET, Rect2(1147, 930, 194, 206), Rect2(-109.0, -206.0, 194.0, 206.0), [
		Vector2(-109, -166), Vector2(-101, -188), Vector2(-67, -206), Vector2(-50, -202), Vector2(64, -144), Vector2(84, -45), Vector2(74, -35), Vector2(56, -23), Vector2(-35, -1), Vector2(-107, -83)]],
	6: [CHIEFS_EARLY, Rect2(17, 26, 259, 267), Rect2(-124.2, -241.3, 228.2, 238.2), [
		Vector2(-124, -111), Vector2(-103, -7), Vector2(-97, -3), Vector2(-22, -224), Vector2(7, -238),
		Vector2(44, -241), Vector2(80, -12), Vector2(87, -218), Vector2(104, -197)]],
	9: [CHIEFS_EARLY, Rect2(49, 324, 193, 273), Rect2(-82.8, -215.7, 146.6, 210.7), [
		Vector2(-82, -5), Vector2(-55, -181), Vector2(-50, -196), Vector2(-32, -208), Vector2(9, -215),
		Vector2(21, -208), Vector2(40, -187), Vector2(63, -5)]],
	12: [CHIEFS_EARLY, Rect2(41, 623, 202, 296), Rect2(-84.4, -216.6, 145.7, 217.0), [
		Vector2(-84, -7), Vector2(-80, -1), Vector2(-78, -185), Vector2(-42, -216), Vector2(-15, -216),
		Vector2(23, -197), Vector2(44, -171), Vector2(58, -5), Vector2(61, -10)]],
	15: [CHIEFS_EARLY, Rect2(31, 948, 222, 284), Rect2(-91.6, -206.4, 160.2, 207.5), [
		Vector2(-91, -110), Vector2(-91, -1), Vector2(-31, -201), Vector2(-1, -205), Vector2(25, -196),
		Vector2(44, -172), Vector2(64, -1), Vector2(68, -110)]],
	18: [CHIEFS_LATE, Rect2(38, 18, 217, 273), Rect2(-86.6, -203.4, 156.6, 199.5), [
		Vector2(-86, -121), Vector2(-79, -145), Vector2(-75, -4), Vector2(-11, -203), Vector2(2, -203),
		Vector2(44, -175), Vector2(64, -116), Vector2(70, -4)]],
	21: [CHIEFS_LATE, Rect2(24, 324, 232, 280), Rect2(-96.7, -207.8, 167.4, 205.3), [
		Vector2(-96, -48), Vector2(-95, -144), Vector2(-71, -3), Vector2(-64, -191), Vector2(-16, -207),
		Vector2(31, -207), Vector2(49, -194), Vector2(70, -4)]],
	24: [CHIEFS_LATE, Rect2(33, 636, 225, 276), Rect2(-90.2, -207.1, 162.3, 202.3), [
		Vector2(-90, -123), Vector2(-83, -5), Vector2(-73, -157), Vector2(-34, -190), Vector2(7, -207),
		Vector2(20, -207), Vector2(35, -195), Vector2(67, -121), Vector2(72, -6)]],
	27: [CHIEFS_LATE, Rect2(29, 949, 243, 277), Rect2(-107.8, -238.1, 203.0, 234.4), [
		Vector2(-107, -98), Vector2(-100, -5), Vector2(-97, -226), Vector2(-77, -238), Vector2(-66, -238),
		Vector2(33, -205), Vector2(51, -192), Vector2(89, -5), Vector2(95, -112)]],
}


static func fade(time: float) -> float:
	return smoothstep(1.14, FINISH - 0.10, time)


static func draw(canvas: CanvasItem, stage: int, feet: Vector2, facing: int, direction: int, time: float) -> void:
	if time >= FINISH or not BODIES.has(stage):
		return
	var body: Array = BODIES[stage]
	var texture: Texture2D = body[0]
	var source: Rect2 = body[1]
	var target: Rect2 = body[2]
	var pivot := Vector2(0, target.get_center().y)
	var mirror := Vector2(facing, 1)

	var flight := clampf((time - STAGGER) / (IMPACT - STAGGER), 0.0, 1.0)
	var settle := clampf((time - IMPACT) / (SETTLE - IMPACT), 0.0, 1.0)
	var travel := 10.0 + 83.0 * (1.0 - pow(1.0 - flight, 2.0)) + 22.0 * (1.0 - pow(1.0 - settle, 2.0))
	var lift := 156.0 * flight * (1.0 - flight) + 30.0 * settle * (1.0 - settle)
	var rotation := direction * (lerpf(0.13, 1.48, flight * flight) + 0.09 * settle - 0.12 * sin(PI * settle))

	var contact := -INF
	var left := INF
	var right := -INF
	for point: Vector2 in body[3]:
		var rotated := ((point - pivot) * mirror).rotated(rotation)
		contact = maxf(contact, rotated.y)
		left = minf(left, rotated.x)
		right = maxf(right, rotated.x)
	var x := clampf(feet.x + travel * direction, 12.0 - left, 1268.0 - right)
	var ground := Vector2(x, feet.y)
	var origin := ground - Vector2(0, lift + contact + 2.0)
	var dissolve := fade(time)
	var shadow := Vector2((right - left) * (0.44 - 0.24 * dissolve), 10.0 * (1.0 - dissolve))
	if shadow.y >= 1.0:
		canvas.draw_set_transform(ground.round(), 0.0, shadow)
		canvas.draw_circle(Vector2.ZERO, 1.0, INK)
		canvas.draw_set_transform(Vector2.ZERO)
	_landing_dust(canvas, ground, direction, time - IMPACT)

	if dissolve < 1.0:
		var tint := Color.WHITE
		if time < STAGGER:
			tint = Color(1.35, 0.77, 0.56).lerp(Color.WHITE, time / STAGGER)
		elif time > 1.14:
			tint = Color.WHITE.lerp(GOLD, dissolve * 0.87)
		canvas.draw_set_transform(origin.round(), rotation, mirror)
		canvas.draw_texture_rect_region(texture, Rect2(target.position - pivot, target.size), source, tint)
		canvas.draw_set_transform(Vector2.ZERO)

	_motes(canvas, ground, left, right, time - 1.14)


static func _landing_dust(canvas: CanvasItem, ground: Vector2, direction: int, age: float) -> void:
	if age < 0.0 or age >= 0.30:
		return
	var life := age / 0.30
	for i in 14:
		var side := 1.0 if i % 2 == 0 else -1.0
		var speed := 32.0 + (i * 37 % 66)
		var rise := (12.0 + (i * 17 % 28)) * sin(life * PI)
		var x := ground.x + (30.0 + speed * life) * side + direction * 14.0
		var color := (BRIGHT if i % 3 == 0 else GOLD).lerp(INK, life * 0.68)
		var size := Vector2(5 + i % 4, 4 + i % 3) * (1.0 - life)
		if x >= 8.0 and x <= 1272.0:
			canvas.draw_rect(Rect2(Vector2(x, ground.y - rise - 2.0).round(), size), color)


static func _motes(canvas: CanvasItem, ground: Vector2, left: float, right: float, age: float) -> void:
	if age <= 0.0:
		return
	for i in 24:
		var born := (i % 8) * 0.036
		var life := (age - born) / (0.30 + (i % 5) * 0.022)
		if life <= 0.0 or life >= 1.0:
			continue
		var across := float((i * 13) % 24) / 23.0
		var x := ground.x + lerpf(left, right, across) * 0.88 + (across - 0.5) * 42.0 * life
		var y := ground.y - 12.0 - i % 4 * 10.0 - life * (19.0 + i % 6 * 8.0)
		var size := maxf(1.0, roundf((5.0 + i % 3) * (1.0 - life)))
		canvas.draw_rect(Rect2(Vector2(x, y).round(), Vector2(size, size)), BRIGHT if i % 3 == 0 else GOLD)
