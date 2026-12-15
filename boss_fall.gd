extends RefCounted

const IMPACT := 0.78
const FINISH := 1.80
const STAGGER := 0.16
const SETTLE := 1.06
const GOLD := Color("f5bf59")
const BRIGHT := Color("fff1b0")
const INK := Color("241c2a")
const NightView = preload("res://night_view.gd")
const ChaomaView = preload("res://chaoma_view.gd")
const SeventhView = preload("res://seventh_view.gd")
const BossView = preload("res://boss_view.gd")

# Frame 15 crops and feet-relative silhouettes for rotating floor contact and edge clamping.
const BODIES := {
	3: [BossView.SHEETS[3], Rect2(1147, 930, 194, 206), Rect2(-109.0, -206.0, 194.0, 206.0), [
		Vector2(-109, -166), Vector2(-101, -188), Vector2(-67, -206), Vector2(-50, -202), Vector2(64, -144), Vector2(84, -45), Vector2(74, -35), Vector2(56, -23), Vector2(-35, -1), Vector2(-107, -83)]],
	6: [BossView.SHEETS[6], Rect2(1134, 884, 236, 252), Rect2(-122.0, -252.0, 236.0, 252.0), [
		Vector2(-122, -148), Vector2(-76, -230), Vector2(-28, -252), Vector2(-7, -250), Vector2(69, -176), Vector2(113, -18), Vector2(111, -7), Vector2(-50, -1), Vector2(-78, -5), Vector2(-118, -49)]],
	9: [NightView.SHEETS[1], NightView.FRAMES[3][7][0], NightView.FRAMES[3][7][1], [
		Vector2(-82, -18), Vector2(-61, -104), Vector2(-15, -145), Vector2(28, -151), Vector2(65, -127), Vector2(63, -58), Vector2(83, -10), Vector2(76, -2), Vector2(-65, -1)]],
	18: [BossView.SHEETS[18], Rect2(1134, 940, 200, 196), Rect2(-122.0, -196.0, 200.0, 196.0), [
		Vector2(-122, -112), Vector2(-82, -170), Vector2(-62, -186), Vector2(-48, -192), Vector2(-32, -196), Vector2(55, -142), Vector2(61, -134), Vector2(77, -14), Vector2(75, -1), Vector2(-78, -3)]],
	21: [BossView.SHEETS[21], Rect2(1130, 930, 208, 206), Rect2(-126.0, -206.0, 208.0, 206.0), [
		Vector2(-126, -108), Vector2(-116, -168), Vector2(-84, -198), Vector2(-49, -206), Vector2(-7, -182), Vector2(57, -140), Vector2(65, -126), Vector2(81, -3), Vector2(-68, -1), Vector2(-110, -37)]],
	24: [BossView.SHEETS[24], Rect2(1145, 932, 190, 204), Rect2(-111.0, -204.0, 190.0, 204.0), [
		Vector2(-111, -122), Vector2(-107, -132), Vector2(-71, -188), Vector2(-57, -200), Vector2(-36, -204), Vector2(-8, -194), Vector2(58, -144), Vector2(78, -5), Vector2(-24, -1), Vector2(-77, -3)]],
	27: [BossView.SHEETS[27], Rect2(1121, 902, 240, 234), Rect2(-135.0, -234.0, 240.0, 234.0), [
		Vector2(-135, -138), Vector2(-111, -202), Vector2(-99, -218), Vector2(-75, -232), Vector2(-58, -234), Vector2(72, -178), Vector2(84, -168), Vector2(104, -18), Vector2(102, -1), Vector2(-103, -3)]],
}


static func fade(time: float) -> float:
	return smoothstep(1.14, FINISH - 0.10, time)


static func draw(canvas: CanvasItem, stage: int, feet: Vector2, facing: int, direction: int, time: float) -> void:
	if time >= FINISH:
		return
	if stage == 12:
		_settle_swan(canvas, feet, facing, time)
		return
	if stage == 15:
		var recoil := direction * 112.0 * smoothstep(0.0, IMPACT, time)
		var center := Vector2(clampf(feet.x + recoil, 196, 1084), feet.y)
		_landing_dust(canvas, center, direction, time - IMPACT)
		ChaomaView.draw(canvas, center, facing, 4, 7 if time < IMPACT else 8, Color.WHITE.lerp(GOLD, fade(time)))
		_motes(canvas, center, -170, 170, time - 1.14)
		return
	if not BODIES.has(stage):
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


# The giant folds its wings and returns to the size of the parent in the intro.
static func _settle_swan(canvas: CanvasItem, feet: Vector2, facing: int, time: float) -> void:
	var scale := lerpf(1.0, 0.48, smoothstep(STAGGER, SETTLE, time))
	var radius := 120.0 * scale
	var center := Vector2(clampf(feet.x, 182.0 * scale, 1280.0 - 182.0 * scale), feet.y)
	canvas.draw_set_transform(center, 0, Vector2(radius, 13.0 * scale) * (1.0 - fade(time)))
	if time < FINISH - 0.10:
		canvas.draw_circle(Vector2.ZERO, 1.0, INK)
	canvas.draw_set_transform(Vector2.ZERO)
	var frame := 3 if time < STAGGER else (2 if time < IMPACT else 11)
	SeventhView.draw(canvas, center, facing, 4, frame, Color.WHITE.lerp(GOLD, fade(time)), scale)
	_motes(canvas, center, -radius, radius, time - 1.14)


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
