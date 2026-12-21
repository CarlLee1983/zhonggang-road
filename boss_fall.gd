extends RefCounted

const Textures = preload("res://district_textures.gd")
const IMPACT := 0.78
const FINISH := 1.80
const STAGGER := 0.16
const SETTLE := 1.06
const GOLD := Color("f5bf59")
const BRIGHT := Color("fff1b0")
const INK := Color("241c2a")
const PortView = preload("res://port_view.gd")
const CoastView = preload("res://coast_view.gd")
const DaduView = preload("res://dadu_view.gd")
const NightView = preload("res://night_view.gd")
const TunghaiView = preload("res://tunghai_view.gd")
const ChaomaView = preload("res://chaoma_view.gd")
const SeventhView = preload("res://seventh_view.gd")
const BossView = preload("res://boss_view.gd")

# Knockback crops and feet-relative silhouettes for rotating floor contact and edge clamping.
const BODIES := {
	3: [BossView.SHEETS[3], Rect2(1147, 930, 194, 206), Rect2(-109.0, -206.0, 194.0, 206.0), [
		Vector2(-109, -166), Vector2(-101, -188), Vector2(-67, -206), Vector2(-50, -202), Vector2(64, -144), Vector2(84, -45), Vector2(74, -35), Vector2(56, -23), Vector2(-35, -1), Vector2(-107, -83)]],
	6: [BossView.SHEETS[6], Rect2(1134, 884, 236, 252), Rect2(-122.0, -252.0, 236.0, 252.0), [
		Vector2(-122, -148), Vector2(-76, -230), Vector2(-28, -252), Vector2(-7, -250), Vector2(69, -176), Vector2(113, -18), Vector2(111, -7), Vector2(-50, -1), Vector2(-78, -5), Vector2(-118, -49)]],
	9: [NightView.SHEETS[1], NightView.FRAMES[3][7][0], NightView.FRAMES[3][7][1], [
		Vector2(-82, -18), Vector2(-61, -104), Vector2(-15, -145), Vector2(28, -151), Vector2(65, -127), Vector2(63, -58), Vector2(83, -10), Vector2(76, -2), Vector2(-65, -1)]],
	24: [CoastView.SHEETS[CoastView.AUNT], CoastView.FRAMES[CoastView.AUNT][7][0], CoastView.FRAMES[CoastView.AUNT][7][1], [
		Vector2(-101, -106), Vector2(-57, -173), Vector2(-20, -213), Vector2(66, -210), Vector2(91, -144), Vector2(114, -57), Vector2(99, 0), Vector2(-70, 0), Vector2(-78, -24)]],
}


static func fade(time: float) -> float:
	return smoothstep(1.32, FINISH - 0.10, time)


static func _recoil(stage: int, feet: Vector2, direction: int, time: float) -> Vector2:
	var recoil := direction * 112.0 * smoothstep(0.0, IMPACT, time)
	if stage == 18:
		var stagger := 5.0 * sin(time * 36.0) * (1.0 - smoothstep(STAGGER, IMPACT, time))
		recoil = direction * (46.0 * smoothstep(0.0, IMPACT, time) + stagger)
	var margin := 196.0 if stage == 15 else 125.0
	if stage == 27:
		margin = 140.0
	return Vector2(clampf(feet.x + recoil, margin, 1280.0 - margin), feet.y)


class Tumble:
	var origin: Vector2
	var rotation: float
	var left: float
	var right: float


static func _tumble(stage: int, feet: Vector2, facing: int, direction: int, time: float) -> Tumble:
	var body: Array = BODIES[stage]
	var rect: Rect2 = body[2]
	var pivot := Vector2(0, rect.get_center().y)
	var mirror := Vector2(-facing if stage == 24 else facing, 1)
	var flight := clampf((time - STAGGER) / (IMPACT - STAGGER), 0.0, 1.0)
	var settle := clampf((time - IMPACT) / (SETTLE - IMPACT), 0.0, 1.0)
	var travel := 10.0 + 138.0 * (1.0 - pow(1.0 - flight, 2.0)) + 22.0 * (1.0 - pow(1.0 - settle, 2.0))
	var lift := 344.0 * flight * (1.0 - flight) + 30.0 * settle * (1.0 - settle)
	var rotation := direction * (lerpf(0.13, 1.48, flight * flight) + 0.09 * settle - 0.12 * sin(PI * settle))

	if stage == 6:
		travel = 8.0 + 48.0 * flight + 5.0 * sin(time * 36.0) * (1.0 - flight)
		lift = 12.0 * settle * (1.0 - settle)
		rotation = direction * (0.13 + 1.40 * pow(flight, 3.0) + 0.04 * settle)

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
	var pose := Tumble.new()
	pose.origin = origin
	pose.rotation = rotation
	pose.left = left
	pose.right = right
	return pose


static func center_at(stage: int, feet: Vector2, facing: int, direction: int, time: float) -> Vector2:
	if BODIES.has(stage):
		return _tumble(stage, feet, facing, direction, time).origin
	if stage == 12:
		var scale := lerpf(1.0, 0.48, smoothstep(STAGGER, SETTLE, time))
		return Vector2(clampf(feet.x, 182.0 * scale, 1280.0 - 182.0 * scale), feet.y - 92.0 * scale)
	var height := 108.0 if stage in [15, 27] else 80.0
	return _recoil(stage, feet, direction, time) - Vector2(0, height if time < IMPACT else height * 0.75)


static func draw(canvas: CanvasItem, stage: int, feet: Vector2, facing: int, direction: int, time: float) -> void:
	if time >= FINISH:
		return
	if stage == 12:
		_settle_swan(canvas, feet, facing, time)
		return
	if stage in [15, 18, 21, 27]:
		var center := _recoil(stage, feet, direction, time)
		var frame := 7 if time < IMPACT else 8
		if stage == 21:
			DaduView.draw(canvas, DaduView.WIND, frame, center, facing)
			return
		if stage == 18:
			_stone_chips(canvas, center, time - IMPACT)
			TunghaiView.draw(canvas, TunghaiView.COW, frame, center, facing)
			return
		_landing_dust(canvas, center, direction, time - IMPACT)
		if stage == 27:
			PortView.draw(canvas, PortView.GOLD, 1 if time < IMPACT else 8, center, facing)
		else:
			ChaomaView.draw(canvas, center, facing, 4, frame, Color.WHITE.lerp(GOLD, fade(time)))
		_motes(canvas, center, -170, 170, time - 1.14)
		return
	if not BODIES.has(stage):
		return
	var body: Array = BODIES[stage]
	var texture: Texture2D = Textures.art(body[0])
	var source: Rect2 = body[1]
	var target: Rect2 = body[2]
	var pivot := Vector2(0, target.get_center().y)
	var mirror := Vector2(-facing if stage == 24 else facing, 1)

	var pose := _tumble(stage, feet, facing, direction, time)
	var ground := Vector2(pose.origin.x, feet.y)
	var left := pose.left
	var right := pose.right
	var rotation := pose.rotation
	var origin := pose.origin
	var dissolve := fade(time)
	var shadow := Vector2((right - left) * (0.44 - 0.24 * dissolve), 10.0 * (1.0 - dissolve))
	if shadow.y >= 1.0:
		canvas.draw_set_transform(ground.round(), 0.0, shadow)
		canvas.draw_circle(Vector2.ZERO, 1.0, INK)
		canvas.draw_set_transform(Vector2.ZERO)
	if stage == 6:
		_stone_chips(canvas, ground, time - IMPACT)
	elif time >= IMPACT and time < IMPACT + 0.68:
		var landing := _tumble(stage, feet, facing, direction, IMPACT)
		_billows(canvas, Vector2(landing.origin.x, feet.y), direction, time - IMPACT)
	canvas.draw_set_transform(origin.round(), rotation, mirror)
	canvas.draw_texture_rect_region(texture, Rect2(target.position - pivot, target.size), source)
	canvas.draw_set_transform(Vector2.ZERO)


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
	_stone_chips(canvas, center, time - IMPACT)
	SeventhView.draw(canvas, center, facing, 4, frame, Color.WHITE, scale)


static func _billows(canvas: CanvasItem, ground: Vector2, direction: int, age: float) -> void:
	for i in 20:
		var life := (age - (i % 5) * 0.026) / (0.42 + 0.04 * (i % 4))
		if life <= 0.0 or life >= 1.0:
			continue
		var side := 1 if i % 2 else -1
		var drift := (1.0 - pow(1.0 - life, 3.0)) * (65 + i * 47 % 108)
		var rise := life * (28 + i * 31 % 64)
		var center := (ground + Vector2(side * (48 + drift) + direction * 22, -rise - 4)).round()
		var radius := roundf((16 + i * 13 % 18) * sin(PI * sqrt(life)))
		var alpha := (1.0 - life) * 0.78
		canvas.draw_circle(center, radius, Color(0.56, 0.49, 0.48, alpha))
		canvas.draw_circle(center - Vector2(0, radius * 0.32), radius * 0.86, Color(0.90, 0.84, 0.76, alpha))


static func _stone_chips(canvas: CanvasItem, ground: Vector2, age: float) -> void:
	if age < 0.0 or age >= 0.48:
		return
	for i in 18:
		var life := age / (0.28 + 0.04 * (i % 6))
		if life >= 1.0:
			continue
		var side := 1 if i % 2 else -1
		var x := side * (56 + (78 + i * 31 % 110) * life)
		var rise := (145 + i * 67 % 218) * life * (1.0 - life)
		var pos := (ground + Vector2(x, -rise - 8)).round()
		var size := Vector2(5 + i % 6, 4 + i % 5)
		canvas.draw_rect(Rect2(pos, size), Color("423d49"))
		canvas.draw_rect(Rect2(pos, (size * 0.65).round()), Color("aba39e"))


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
