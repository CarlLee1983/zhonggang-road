extends RefCounted

const BossVfx = preload("res://boss_vfx.gd")
const Station = preload("res://station.gd")
const StreetMachineView = preload("res://street_machine_view.gd")
const SHEET := preload("res://assets/fx/mob_machine_vfx.png")


static func draw(canvas: CanvasItem, feet: Vector2, kind: int, facing: int, pose: String,
		remaining: float, time: float, street_move: String, elite: bool) -> void:
	var offset := Vector2.ZERO
	var frame := 0
	match pose:
		"warn":
			offset = _windup_socket(kind, elite)
			frame = 9 if remaining <= 0.16 else 8
		"punch":
			frame = _phase(remaining, 0.22)
			offset = Vector2(126 if street_move == "riposte" else 98, -54)
			if kind == Station.PEARL_KIND and street_move != "forks":
				offset = Vector2(104, -55)
			elif kind in [Station.LOADER_KIND, Station.ELITE_KIND]:
				var swing := clampf(1.0 - remaining / 0.22, 0.0, 1.0)
				var raised := 1.0 - smoothstep(0.28, 1.0, swing)
				offset = Vector2(108, StreetMachineView.tray_height(elite, raised) - 8.0)
		"canopy":
			# Follow the cloth as it retracts. Keep the sparks inside the leading edge.
			offset = Vector2(Station.STALL_REACH - 38.0 - 52.0 * (1.0 - smoothstep(0.0, 0.58, remaining)), -86)
			frame = _phase(remaining, 0.84)
		"pulse", "broadcast":
			var speaker := pose == "pulse"
			frame = 4 + _phase(remaining, 0.38 if speaker else 0.42)
			offset = Vector2(52, -48 if speaker else -90)
			BossVfx.draw(canvas, SHEET, feet + Vector2(-offset.x * facing, offset.y), frame, -facing)
		"throw":
			frame = 10 if remaining > Station.BOX_INTERVAL * 0.5 else 11
			offset = Vector2(63, -29)
		"charge":
			frame = 12 + posmod(floori(time * 18.0), 2)
			offset = Vector2(-78, -50)
		"quake":
			if remaining < 0.20:
				return
			frame = 14 if remaining > 0.34 else 15
			offset = Vector2(72, -6)
		_:
			return
	BossVfx.draw(canvas, SHEET, feet + Vector2(offset.x * facing, offset.y), frame, facing)


static func _phase(remaining: float, duration: float) -> int:
	return clampi(floori((1.0 - remaining / duration) * 4.0), 0, 3)


static func _windup_socket(kind: int, elite: bool) -> Vector2:
	match kind:
		Station.LOADER_KIND, Station.ELITE_KIND:
			return Vector2(-20, -118 if elite else -115)
		Station.SPEAKER_KIND:
			return Vector2(34, -46)
		Station.STALL_KIND:
			return Vector2(74, -88)
		Station.PEARL_KIND:
			return Vector2(76, -55)
		Station.BROADCAST_KIND:
			return Vector2(52, -90)
		Station.CONTAINER_KIND:
			return Vector2(68, -24)
		Station.PATROL_KIND:
			return Vector2(61, -52) if elite else Vector2(55, -54)
		_:
			return Vector2(64, -50)
