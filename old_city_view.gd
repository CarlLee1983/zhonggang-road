extends RefCounted

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const HumanFx = preload("res://mob_human_fx.gd")
const BossVfx = preload("res://boss_vfx.gd")
const NightView = preload("res://night_view.gd")
const GroundFx = preload("res://ground_fx.gd")
const SHEETS := {
	"queen": NightView.SHEETS[0],
	"mannequin": NightView.SHEETS[0],
	"commuter": preload("res://assets/characters/commuter.png"),
	"tourist": preload("res://assets/characters/tourist.png"),
	"dancer": preload("res://assets/characters/dancer.png"),
	"chef": preload("res://assets/characters/chef.png"),
	"ghost": preload("res://assets/characters/ghost.png"),
	"midnight": preload("res://assets/characters/midnight.png"),
	"general": preload("res://assets/characters/general.png"),
}
# Contact cel, wind-up highlight and attack highlight relative to the soles.
const CONTACT := {
	"commuter": [3, Vector2(52, -83), Vector2(95, -76)],
	"tourist": [3, Vector2(51, -92), Vector2(90, -39)],
	"dancer": [4, Vector2(65, -75), Vector2(119, -110)],
	"chef": [4, Vector2(55, -106), Vector2(94, -100)],
	"ghost": [3, Vector2(91, -77), Vector2(156, -84)],
	"midnight": [5, Vector2(34, -124), Vector2(155, -128)],
	"general": [5, Vector2(57, -75), Vector2(86, -40)],
}
const DEFEAT_TIME := 0.82
const CELL := Vector2(256, 208)


static func draw(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float) -> void:
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 55, Color("15112699"))
	if foe.old_city in ["queen", "mannequin"]:
		var actor := 0 if foe.old_city == "queen" else 1
		var tint := Color("ffb9a2") if foe.pose == "hurt" else Color.WHITE
		NightView.draw(canvas, feet, foe.facing, actor, _window_frame(foe, time), tint)
		return
	var contact: Array = CONTACT[foe.old_city]
	var hit: int = contact[0]
	var frame := 0
	var fx := -1
	var socket := Vector2.ZERO
	match foe.pose:
		"walk":
			frame = [0, 1, 0, 7][floori(time * 12) % 4]
		"warn":
			var duration := float(Combat.street_attack(foe.street_move).get("warn", Station.MELEE_WARN))
			var progress := clampf(1.0 - foe._pose_time / duration, 0, 1)
			frame = clampi(hit - ceili(foe._pose_time * 12), 0, hit - 1)
			socket = contact[1]
			fx = 8 + mini(3, floori(progress * 4))
		"charge", "punch", "quake":
			var duration := 0.22
			if foe.pose == "charge":
				duration = Combat.charge_time(foe)
			elif foe.pose == "quake":
				duration = 0.45
			var progress := clampf(1.0 - foe._pose_time / duration, 0, 1)
			frame = mini(7, hit + floori(progress * (8 - hit)))
			if foe.pose == "charge":
				socket = Vector2(-56, -12)
				fx = 12
			elif frame == hit:
				# The two film attacks reach beyond the cel. End the streak before recoil.
				socket = contact[2]
				fx = 4 if foe.kind == 2 else 0
				progress *= 8 - hit
			if fx >= 0:
				fx += mini(3, floori(progress * 4))
		"hurt":
			_body(canvas, feet, foe.facing, foe.old_city, 7, -0.18 * foe.facing, Color("ffb9a2"))
			return
	_body(canvas, feet, foe.facing, foe.old_city, frame)
	if fx >= 0:
		BossVfx.draw(canvas, HumanFx.SHEET, feet + socket * Vector2(foe.facing, 1), fx, foe.facing)


static func _window_frame(foe: Combat.Fighter, time: float) -> int:
	match foe.pose:
		"walk", "retreat":
			return floori(time * 5) % 2
		"warn":
			var duration := float(Combat.street_attack(foe.street_move).get("warn", Station.MELEE_WARN))
			return 2 if foe._pose_time > duration * 0.56 else 3
		"punch", "charge":
			return 4 if foe._pose_time > 0.1 else 5
		"hurt":
			return 6
	return 0


static func mirror(canvas: CanvasItem, foe: Combat.Fighter, left: float, time: float) -> void:
	var feet := foe.mirror_pos - Vector2(left, 0)
	var direction := foe.mirror_facing
	var strike := Combat.street_attack("mirror")
	var width := float(strike.reach)
	var lane := float(strike.lane)
	var area := Rect2(feet.x - (width if direction < 0 else 0.0), feet.y - lane, width, lane * 2)
	var warning := foe.mirror_active
	var phase := 1.0 - foe._pose_time / float(strike.warn) if warning else 1.0
	var tint := Color("58faff", 0.36 + phase * 0.4)
	if warning:
		GroundFx.lane(canvas, area, tint, GroundFx.SWIPE, direction, -1.0, phase)
	NightView.draw(canvas, feet, direction, 0, _window_frame(foe, time), tint)


static func _body(canvas: CanvasItem, feet: Vector2, facing: int, id: String, frame: int,
		angle := 0.0, tint := Color.WHITE) -> void:
	var source := Rect2(Vector2(frame % 4, floori(frame / 4.0)) * CELL, CELL)
	canvas.draw_set_transform(feet.round(), angle, Vector2(facing, 1))
	canvas.draw_texture_rect_region(SHEETS[id], Rect2(Vector2(-128, -208), CELL), source, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func knockdown(canvas: CanvasItem, feet: Vector2, away: int, flight: float, id: String,
		alpha := 1.0) -> void:
	if id in ["queen", "mannequin"]:
		var landing := feet - Vector2(0, 96 * sin(PI * flight))
		NightView.draw(canvas, landing, -away, 0 if id == "queen" else 1,
			6 if flight < 0.62 else 7, Color(Color.WHITE, alpha))
		return
	# Rotate the whole recovery cel about the torso as the body falls.
	var tilt := smoothstep(0.0, 0.82, flight)
	var angle := away * tilt * PI * 0.5
	var center := feet - Vector2(0, lerpf(78, 48, tilt) + 96 * sin(PI * flight))
	var pivot := center + Vector2(0, 78).rotated(angle)
	_body(canvas, pivot, -away, id, 7, angle, Color(Color.WHITE, alpha))


static func defeat(canvas: CanvasItem, feet: Vector2, away: int, age: float, id: String) -> void:
	var flight := clampf(age / 0.46, 0.0, 1.0)
	var landing := feet + Vector2(away * 116 * flight, 0)
	knockdown(canvas, landing, away, flight, id, 1.0 - smoothstep(0.58, DEFEAT_TIME, age))
