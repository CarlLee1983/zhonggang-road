extends RefCounted

const PortView = preload("res://port_view.gd")
const CoastView = preload("res://coast_view.gd")
const TunghaiView = preload("res://tunghai_view.gd")
const Combat = preload("res://combat.gd")
const MachineFx = preload("res://mob_machine_fx.gd")
const StreetEnemiesView = preload("res://street_enemies_view.gd")
const StreetMachineView = preload("res://street_machine_view.gd")
const PearlSealerView = preload("res://pearl_sealer_view.gd")
const StationCartView = preload("res://station_cart_view.gd")
const OldCityView = preload("res://old_city_view.gd")
const NightHumansView = preload("res://night_humans_view.gd")
const NightStallView = preload("res://night_stall_view.gd")
const PlazaKingpinView = preload("res://plaza_kingpin_view.gd")
const PlazaBouncerView = preload("res://plaza_bouncer_view.gd")
const PlazaDancerView = preload("res://plaza_dancer_view.gd")
const PlazaHeavyView = preload("res://plaza_heavy_view.gd")
const PlazaSpeakerView = preload("res://plaza_speaker_view.gd")
const PlazaNightView = preload("res://plaza_night_view.gd")
const StationHumansView = preload("res://station_humans_view.gd")
const Station = preload("res://station.gd")
const Route = preload("res://route.gd")
const DistrictView = preload("res://district_view.gd")
const STREET = preload("res://assets/station-street.png")
const PLAZA = preload("res://assets/plaza-street.png")
const NIGHT = preload("res://assets/night-street.png")
const SPEAKER = preload("res://assets/neon-speaker.png")
const STALL = preload("res://assets/runaway-stall.png")
const CART = preload("res://assets/luggage-cart.png")
const TRAFFIC = preload("res://assets/station-traffic.png")
const PARCEL = preload("res://assets/loader-parcel.png")
const PARCEL_HALF := Vector2(Station.BOX_HALF_WIDTH, 17)
const COMMUTER_FRAME := Rect2(1198, 245, 255, 438)
const HeroView = preload("res://hero_view.gd")
const INK := Color("151831")
const GOLD := Color("ffda52")
const MINT := Color("68ffe0")
const SMOKE := Color("eee0be")
const BURST_LENGTH := 0.46
var plaza_bouncer := PlazaBouncerView.new()
var bursts: Array[Dictionary] = []
var _phone_feet := Vector2.ZERO
var _ticket_side := 0
var _slip_time := 0.0
var _slip_origin := Vector2.ZERO
var _slip_direction := 1
var _evade_time := 0.0
var _evade_feet := Vector2.ZERO
var _evade_direction := 1


func reset() -> void:
	bursts.clear()
	_phone_feet = Vector2.ZERO
	_ticket_side = 0
	_slip_time = 0.0
	_evade_time = 0.0


func evade(feet: Vector2, direction: int) -> void:
	_evade_feet = feet
	_evade_direction = direction
	_evade_time = 0.24


func defeat(feet: Vector2, kind: int, direction: int, style: String, elite: bool, stop := -1, roll := 0, old_city := "") -> void:
	if OldCityView.SHEETS.has(old_city):
		bursts.append({"old_city": old_city, "feet": feet, "direction": direction,
			"duration": OldCityView.DEFEAT_TIME, "age": 0.0})
		return
	if kind in [Station.PASSENGER_KIND, Station.SON_KIND]:
		return # Their exits play once the last reinforcement is down.
	if kind == Station.GUARDIAN_KIND:
		bursts.append({"kind": kind, "feet": feet, "direction": direction,
			"duration": 1.44, "age": 0.0})
		return
	if kind in [Station.KIOSK_KIND, Station.JELLY_KIND, Station.MINI_KIND]:
		bursts.append({"kind": kind, "feet": feet, "direction": direction,
			"duration": 1.25 if kind == Station.KIOSK_KIND else 0.44, "age": 0.0})
		return
	var station_human := StationHumansView.applies(stop, kind)
	var station_cart := StationCartView.applies(stop, kind)
	var night_human := NightHumansView.variant(stop, kind, style)
	var night_stall := NightStallView.applies(stop, kind)
	var duration := StationHumansView.DEFEAT_TIME if station_human else BURST_LENGTH
	var plaza_bouncer_defeat := PlazaBouncerView.applies(stop, kind, style)
	var plaza_dancer := PlazaDancerView.applies(stop, kind, style)
	var night := PlazaNightView.variant(stop, kind, style, roll)
	var kingpin := PlazaKingpinView.applies(stop, kind, style)
	var heavy := PlazaHeavyView.applies(stop, kind, style)
	var speaker := PlazaSpeakerView.applies(stop, kind, style)
	if night_human:
		duration = NightHumansView.DEFEAT_TIME
	elif night_stall:
		duration = NightStallView.DEFEAT_TIME
	elif night:
		duration = PlazaNightView.DEFEAT_TIME
	elif kingpin:
		duration = PlazaKingpinView.DEFEAT_TIME
	elif heavy:
		duration = PlazaHeavyView.DEFEAT_TIME
	elif speaker:
		duration = PlazaSpeakerView.DEFEAT_TIME
	elif plaza_bouncer_defeat:
		duration = PlazaBouncerView.DEFEAT_TIME
	elif plaza_dancer:
		duration = PlazaDancerView.DEFEAT_TIME
	bursts.append({"plaza_bouncer": plaza_bouncer_defeat, "station_human": station_human, "station_cart": station_cart,
		"plaza_dancer": plaza_dancer, "night": night, "heavy": heavy, "speaker": speaker, "kingpin": kingpin,
		"night_human": night_human, "night_stall": night_stall,
		"duration": StationCartView.DEFEAT_TIME if station_cart else duration,
		"feet": feet, "kind": kind, "direction": direction, "style": style, "elite": elite, "age": 0.0})


func print_slip(feet: Vector2, facing: int) -> void:
	_slip_time = 1.04
	_slip_origin = feet
	_slip_direction = facing


func draw_slip(canvas: CanvasItem, left: float) -> void:
	# Let the 0.22 s lash finish. The loose paper no longer follows the kiosk.
	if _slip_time <= 0.0 or _slip_time > 0.82:
		return
	var age := 0.82 - _slip_time
	var frame := 6 if age < 0.24 else (7 if age < 0.48 else 8)
	var pos := _slip_origin + Vector2(_slip_direction * (138 + 88 * age) - left, -117 + 148 * age * age)
	TunghaiView.draw(canvas, TunghaiView.PROPS, frame, pos, _slip_direction)


func tick(dt: float) -> void:
	_slip_time = maxf(0.0, _slip_time - dt)
	_evade_time = maxf(0.0, _evade_time - dt)
	for i in range(bursts.size() - 1, -1, -1):
		bursts[i].age += dt
		if bursts[i].age >= bursts[i].duration:
			bursts.remove_at(i)


func street(canvas: CanvasItem, offset: float, time: float, stop: int) -> void:
	if stop == Route.BRIDGE_STAGE or DistrictView.PANORAMAS.has(stop):
		DistrictView.draw_street(canvas, stop, offset, time)
		if stop == Route.PROVIDENCE:
			# The bracket attaches to the palm, library column and broadcast mast.
			var frame := broadcast_frame(time)
			for mount: Vector2 in [Vector2(288, 264), Vector2(1448, 260), Vector2(2757, 326)]:
				CoastView.draw(canvas, CoastView.EXTRAS, frame, mount - Vector2(offset, 0), -1)
		return
	var background: Texture2D = PLAZA if stop == 1 else (NIGHT if stop == 4 else STREET)
	canvas.draw_texture_rect(background, Rect2(-12.0 - offset, -10.0, Station.WORLD_RIGHT + 24.0, 742.0), false)
	# Keep sidewalk traffic behind cars as they cross.
	var step := absf(roundf(sin(time * 13) * 2.0))
	var passerby := Vector2(fposmod(650 + time * 44, Station.WORLD_RIGHT + 160) - 80 - offset, 431).round()
	canvas.draw_rect(Rect2(passerby + Vector2(-14, -1), Vector2(28, 3)), Color("2a294442"))
	canvas.draw_texture_rect_region(TRAFFIC, Rect2(passerby + Vector2(-22, -75 - step), Vector2(44, 75)), COMMUTER_FRAME)
	var traffic := Vector2(fposmod(time * 118.0 + 2715.0, Station.WORLD_RIGHT + 400) - 180.0 - offset, 490).round()
	var tint := Color("bb9dd5") if stop == 4 else Color.WHITE
	DistrictView.draw_taxi(canvas, traffic, tint, false)
	if stop == 1:
		_sign_lights(canvas, Vector2(1480 - offset, 312), Color("b5fff4"), time)
		_sign_lights(canvas, Vector2(1860 - offset, 345), Color("ffc7fa"), time + 0.7)
		return
	if stop == 4:
		_sign_lights(canvas, Vector2(218 - offset, 263), Color("ffe46a"), time)
		_sign_lights(canvas, Vector2(1935 - offset, 314), Color("ffc870"), time + 0.7)
		return
	var flicker := Color("c8ffda") if fposmod(time, 1.8) < 1.4 else Color("469b9a")
	canvas.draw_rect(Rect2(1792 - offset, 337, 42, 6), Color("1d363f"))
	for i in 6:
		canvas.draw_rect(Rect2(1795 + (i * 7) - offset, 339, 4, 2), flicker)


func _sign_lights(canvas: CanvasItem, at: Vector2, tint: Color, time: float) -> void:
	for i in 9:
		var flicker := 0.38 + 0.62 * maxf(0.0, sin(time * 6 - i * 0.62))
		canvas.draw_rect(Rect2(at + Vector2(i * 13, 0), Vector2(4, 4)), Color(tint, flicker))


static func broadcast_frame(elapsed: float) -> int:
	var phase := fposmod(elapsed, 3.76)
	if phase < 0.72 or phase >= 2.4:
		return 0
	return 1 if fposmod(phase - 0.72, 0.84) < 0.4 else 2


static func book_frame(progress: float) -> int:
	return 3 + clampi(floori(progress * 3.0), 0, 2)


func book(canvas: CanvasItem, feet: Vector2, direction: int, remaining: float) -> void:
	var t := clampf(1.0 - remaining / Station.BOX_RANGE, 0, 1)
	var height := 116.0 - 58.0 * t + 330.0 * t * (1.0 - t)
	CoastView.draw(canvas, CoastView.EXTRAS, book_frame(t), feet - Vector2(0, height), direction)


func cargo(canvas: CanvasItem, feet: Vector2, direction: int, time: float, distance := 0.0,
		jump: HeroView.Silhouette = null) -> void:
	canvas.draw_set_transform(feet.round(), 0, Vector2(1, 6.0 / Station.BOX_HALF_WIDTH))
	canvas.draw_circle(Vector2.ZERO, Station.BOX_HALF_WIDTH, Color(INK, 0.27), true, -1.0, true)
	canvas.draw_circle(Vector2.ZERO, Station.BOX_HALF_WIDTH * 0.76, Color(INK, 0.38), true, -1.0, true)
	canvas.draw_set_transform(Vector2.ZERO)
	var flight := clampf(distance / 138.0, 0.0, 1.0)
	var airborne := lerpf(StreetMachineView.LAUNCH_TRAY - PARCEL_HALF.y, -30.0, flight * flight)
	airborne -= 10.0 * sin(PI * flight)
	var center := (feet + Vector2(0, airborne + roundf(sin(time * 30.0) * 3.0 * flight))).round()
	var parcel := Transform2D(0.0, Vector2(direction, 1), 0.0, center)
	for i in range(3):
		var streak := Rect2(center - Vector2(direction * (30 + 12 * i), -i * 9), Vector2(10, 3))
		var tint := Color(SMOKE, 0.85 - i * 0.22)
		if jump != null and jump.bounds.intersects(streak):
			_draw_uncovered(canvas, jump, streak, Transform2D.IDENTITY, tint)
		else:
			canvas.draw_rect(streak, tint)
	canvas.draw_set_transform_matrix(parcel)
	if jump != null and jump.bounds.intersects(Rect2(center - PARCEL_HALF, PARCEL_HALF * 2)):
		_draw_uncovered(canvas, jump, Rect2(-PARCEL_HALF, PARCEL_HALF * 2), parcel, Color.WHITE, PARCEL)
	else:
		canvas.draw_texture(PARCEL, -PARCEL_HALF)
	canvas.draw_set_transform(Vector2.ZERO)


# Only the parcel and its trail pass under the hero. Changing either actor's
# depth would also reorder the loader mast and fighters in adjacent lanes.
func _draw_uncovered(canvas: CanvasItem, jump: HeroView.Silhouette, area: Rect2, placement: Transform2D,
		tint: Color, texture: Texture2D = null) -> void:
	var width := int(area.size.x)
	for y in int(area.size.y):
		var start := 0
		for x in width + 1:
			var pixel := area.position + Vector2(x + 0.5, y + 0.5)
			if x < width and not jump.covers(placement * pixel):
				continue
			if x > start:
				var strip := Rect2(start, y, x - start, 1)
				var dest := Rect2(area.position + strip.position, strip.size)
				if texture != null:
					canvas.draw_texture_rect_region(texture, dest, strip, tint)
				else:
					canvas.draw_rect(dest, tint)
			start = x + 1


func local_enemy(canvas: CanvasItem, feet: Vector2, kind: int, facing: int, pose: String, remaining: float, time: float, street_move: String, boxes_left := 0, stop := -1) -> void:
	if kind in [Station.LOADER_KIND, Station.ELITE_KIND]:
		_loader(canvas, feet, kind == Station.ELITE_KIND, facing, pose, remaining, time, street_move, boxes_left)
	elif StationCartView.applies(stop, kind):
		StationCartView.draw(canvas, feet, facing, pose, remaining, time)
	elif NightStallView.applies(stop, kind):
		NightStallView.draw(canvas, feet, facing, pose, remaining, time)
	elif kind == Station.CART_KIND:
		cart(canvas, feet, facing, pose, time)
	else:
		_speaker_or_stall(canvas, feet, kind, facing, pose, remaining, time)
	MachineFx.draw(canvas, feet, kind, facing, pose, remaining, time, street_move, kind == Station.ELITE_KIND)


func _speaker_or_stall(canvas: CanvasItem, feet: Vector2, kind: int, facing: int, pose: String, remaining: float, time: float) -> void:
	var speaker := kind == Station.SPEAKER_KIND
	var warning_now := pose == "warn"
	var attacking := pose in ["pulse", "canopy"]
	canvas.draw_set_transform(feet, 0, Vector2(1, 0.16))
	canvas.draw_circle(Vector2.ZERO, 67, Color("151126aa"))
	canvas.draw_set_transform(Vector2.ZERO)
	var tint := Color("ffc0aa") if pose == "hurt" else Color.WHITE
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(facing, 1))
	if speaker:
		_speaker_parts(canvas, pose, remaining, time, tint)
	else:
		_stall_parts(canvas, pose, remaining, time, tint)
	if speaker and (warning_now or attacking):
		for i in 5:
			var height := roundf(4 + 13 * absf(sin(time * 18 + i * 1.2)))
			canvas.draw_rect(Rect2(14 + i * 7, -80 - height, 4, height), Color(MINT, 0.82))

	canvas.draw_set_transform(Vector2.ZERO)


func _speaker_parts(canvas: CanvasItem, pose: String, remaining: float, time: float, tint: Color) -> void:
	var frame := Rect2(Vector2.ZERO, SPEAKER.get_size())
	var target := Rect2(-79.5, -150, 159, 157)
	if pose == "walk":
		var step := sin(time * 19.0)
		StreetMachineView.piece(canvas, SPEAKER, frame, target, Rect2(0, 0, 202, 168), tint)
		for i in 2:
			var phase := step if i == 0 else -step
			var sole := Vector2(phase * 3.0, -maxf(phase, 0.0) * 7.0)
			StreetMachineView.shear(canvas, SPEAKER, frame, target, Rect2(i * 101, 168, 101, 32), Vector2.ZERO, sole, tint)
	else:
		canvas.draw_texture_rect(SPEAKER, target, false, tint)
	if pose in ["warn", "pulse"]:
		var progress := smoothstep(0.0, 0.38, remaining) if pose == "pulse" else 0.55
		var pressure := progress * sin(time * 43.0) * 0.28
		StreetMachineView.rotor(canvas, SPEAKER, frame, target, Vector2(102, 136), Vector2(12, 14), 0.0, tint, pressure)
		StreetMachineView.rotor(canvas, SPEAKER, frame, target, Vector2(140, 138), Vector2(11, 13), 0.0, tint, -pressure)


func _stall_parts(canvas: CanvasItem, pose: String, remaining: float, time: float, tint: Color) -> void:
	var frame := Rect2(Vector2.ZERO, STALL.get_size())
	var target := Rect2(-86.5, -133, 173, 139)
	if pose in ["warn", "canopy"]:
		var unfold := 0.54 * (1.0 - smoothstep(0.0, 0.9, remaining)) if pose == "warn" else smoothstep(0.0, 0.58, remaining)
		# Slide a second section of the painted cloth from behind the fixed
		# roof. This keeps the stripes and the stall's face at their true size.
		var panel := Rect2(56, 32, 115, 50)
		var travel := (Station.STALL_REACH - target.position.x) * frame.size.x / target.size.x - panel.end.x
		StreetMachineView.piece(canvas, STALL, frame, target, panel, tint, Vector2(travel, 6) * unfold)
	canvas.draw_texture_rect(STALL, target, false, tint)
	if pose == "walk":
		for wheel: Vector2 in [Vector2(50, 176), Vector2(119, 176)]:
			StreetMachineView.rotor(canvas, STALL, frame, target, wheel, Vector2(7, 8), time * 15.0, tint)


func _loader(canvas: CanvasItem, feet: Vector2, elite: bool, facing: int, pose: String, remaining: float, time: float, street_move: String, boxes_left := 0) -> void:
	canvas.draw_set_transform(feet, 0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 72.0, Color("151126bb"))
	canvas.draw_set_transform(Vector2.ZERO)
	var forks := street_move == "forks"
	var tell := pose == "warn"
	var warn_length := 0.9 if forks else Station.BOX_WARN
	var windup := clampf(1.0 - remaining / warn_length, 0.0, 1.0) if tell else 0.0
	var raised := 0.0
	var reach := 0.0
	var weight := 0.0
	var carrying := tell and not forks
	if tell:
		raised = smoothstep(0.08, 0.92, windup)
		weight = 3.0 * sin(windup * PI)
	elif pose == "throw":
		var progress := clampf(1.0 - remaining / Station.BOX_INTERVAL, 0.0, 1.0)
		raised = 1.0 - smoothstep(0.12, 0.59, progress)
		weight = 5.0 * sin(progress * PI)
		if boxes_left > 0 and progress > 0.60:
			raised = smoothstep(0.60, 1.0, progress)
			carrying = true
	elif pose == "punch" and forks:
		var swing := clampf(1.0 - remaining / 0.22, 0.0, 1.0)
		raised = 1.0 - smoothstep(0.28, 1.0, swing)
		reach = 16.0 * (1.0 - smoothstep(0.20, 0.84, swing))
		weight = 7.0 * sin(swing * PI)
	elif pose == "walk":
		weight = 1.5 + sin(time * 27.0)
	elif pose == "hurt":
		weight = 8.0 * smoothstep(0.0, 0.21, remaining)
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(facing, 1))
	var tint := Color("ffc0aa") if pose == "hurt" else Color.WHITE
	var spin := time * 14.0 if pose == "walk" else 0.0
	StreetMachineView.loader(canvas, tint, elite, raised, reach, spin, weight)
	if tell and int(time * 16.0) % 2 == 0:
		var beacon := Vector2(-23, -119 if elite else -116)
		canvas.draw_rect(Rect2(beacon, Vector2(6, 3)), Color(GOLD, 0.75))
	if carrying:
		var tray := StreetMachineView.tray_height(elite, raised)
		canvas.draw_texture(PARCEL, Vector2(Station.BOX_OFFSET, roundf(tray) - PARCEL_HALF.y) - PARCEL_HALF)
	canvas.draw_set_transform(Vector2.ZERO)


func _draw_local_texture(canvas: CanvasItem, kind: int, tint: Color, elite := false) -> void:
	if kind == Station.PEARL_KIND:
		PearlSealerView.texture(canvas, tint)
		return
	if kind >= Station.LOADER_KIND:
		StreetMachineView.texture(canvas, kind, tint, elite or kind == Station.ELITE_KIND)
		return
	var texture: Texture2D = CART if kind == Station.CART_KIND else (SPEAKER if kind == Station.SPEAKER_KIND else STALL)
	var width := 159.0 if kind == Station.SPEAKER_KIND else 173.0
	var height := 157.0 if kind == Station.SPEAKER_KIND else 139.0
	if kind == Station.CART_KIND:
		width = 166
		height = 166
	canvas.draw_texture_rect(texture, Rect2(-width / 2.0, -height + 2.0, width, height), false, tint)


func cart(canvas: CanvasItem, feet: Vector2, facing: int, pose: String, time: float) -> void:
	var charging := pose == "charge"
	var warning_now := pose == "warn"
	canvas.draw_set_transform(feet, 0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 68, Color("151126aa"))
	# The source gutter contains faint stray pixels above the actual handle.
	var frame := Rect2(0, 170, CART.get_width(), CART.get_height() - 170)
	var scale := 184.0 / CART.get_width()
	var target := Rect2(Vector2(-92, -171 + frame.position.y * scale), frame.size * scale)
	if charging:
		canvas.draw_set_transform(feet, 0.12 * facing, Vector2(facing, 1))
		for i in [3, 2, 1]:
			var trail := Rect2(target.position - Vector2(37 * i, 0), target.size)
			canvas.draw_texture_rect_region(CART, trail, frame, Color(MINT, 0.27 / i))
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(facing, 1))
	var tint := Color("ffc0aa") if pose == "hurt" else Color.WHITE
	var lean := 0.0
	if warning_now:
		lean = -24.0 - 8.0 * sin(time * 29.0)
	elif charging:
		lean = 26.0
	elif pose == "walk":
		lean = 7.0 * sin(time * 24.0)
	StreetMachineView.suspension(canvas, CART, frame, target, 845, 942, lean, tint)
	if pose in ["walk", "charge"]:
		for wheel: Vector2 in [Vector2(287, 1044), Vector2(708, 1044)]:
			StreetMachineView.rotor(canvas, CART, frame, target, wheel, Vector2(41, 50), time * (30.0 if charging else 15.0), tint)
	canvas.draw_set_transform(Vector2.ZERO)


func knockdown(canvas: CanvasItem, foe: Combat.Fighter, feet: Vector2, flight: float, away: int, stop := -1, roll := 0) -> void:
	if foe.kind in [Station.PASSENGER_KIND, Station.SON_KIND]:
		StreetEnemiesView.draw_enemy(canvas, feet - Vector2(0, 96 * sin(PI * flight)), foe, 0)
		return
	if foe.kind == Station.GUARDIAN_KIND:
		var frame := StreetEnemiesView.guardian_frame(foe.pose, foe.street_move, foe._pose_time, 0)
		CoastView.draw(canvas, CoastView.GUARDIAN, frame, feet - Vector2(0, 96 * sin(PI * flight)), foe.facing)
		return
	if foe.kind in [Station.JELLY_KIND, Station.MINI_KIND]:
		var frame := StreetEnemiesView.jelly_frame(foe.kind, foe.pose)
		StreetEnemiesView.draw_jelly(canvas, feet, foe.kind, foe.facing, frame, 96 * sin(PI * flight))
		return
	if foe.kind in [Station.KIOSK_KIND, Station.GHOST_KIND]:
		StreetEnemiesView.draw_enemy(canvas, feet - Vector2(0, 96 * sin(PI * flight)), foe, 0.0)
		return
	if OldCityView.SHEETS.has(foe.old_city):
		OldCityView.knockdown(canvas, feet, away, flight, foe.old_city)
		return
	if StationHumansView.applies(stop, foe.kind):
		StationHumansView.draw_knockdown(canvas, feet, foe, away, flight)
		return
	var night_human := NightHumansView.variant(stop, foe.kind, foe._style)
	if night_human:
		NightHumansView.knockdown(canvas, feet, away, flight, night_human)
		return
	var night := PlazaNightView.variant(stop, foe.kind, foe._style, roll)
	if night:
		PlazaNightView.knockdown(canvas, feet, away, flight, night)
		return
	if PlazaKingpinView.applies(stop, foe.kind, foe._style):
		PlazaKingpinView.knockdown(canvas, feet, away, flight)
		return
	if PlazaHeavyView.applies(stop, foe.kind, foe._style):
		PlazaHeavyView.knockdown(canvas, feet, away, flight)
		return
	if PlazaSpeakerView.applies(stop, foe.kind, foe._style):
		PlazaSpeakerView.knockdown(canvas, feet, away, flight)
		return
	if PlazaBouncerView.applies(stop, foe.kind, foe._style):
		PlazaBouncerView.knockdown(canvas, feet, away, flight)
		return
	if PlazaDancerView.applies(stop, foe.kind, foe._style):
		PlazaDancerView.knockdown(canvas, feet, away, flight)
		return
	var tilt := smoothstep(0.0, 0.85, flight) * smoothstep(0.0, 0.26, foe._pose_time)
	var anchor := feet - Vector2(away * 58, 58) * tilt
	anchor.y -= 96 * sin(PI * flight)
	if NightStallView.applies(stop, foe.kind):
		NightStallView.draw(canvas, anchor, foe.facing, foe.pose, foe._pose_time, 0.0, away * tilt * 1.46)
		return
	if StationCartView.applies(stop, foe.kind):
		StationCartView.draw(canvas, anchor, foe.facing, foe.pose, foe._pose_time, 0.0, away * tilt * 1.46)
		return
	canvas.draw_set_transform(anchor.round(), away * tilt * 1.46, Vector2(foe.facing, 1))
	if foe.kind >= Station.CART_KIND:
		_draw_local_texture(canvas, foe.kind, Color.WHITE, true)
	else:
		StreetEnemiesView.human_texture(canvas, foe.kind, foe._style, tilt, Color.WHITE)
	canvas.draw_set_transform(Vector2.ZERO)


func draw_carriage(canvas: CanvasItem, progress: Station, left: float) -> void:
	if progress.carriage == Vector2.ZERO:
		return
	var frame := 2
	if progress.port_phase == "door" and progress.port_time < 1.36:
		frame = 0 if progress.port_time < 1.0 else 1
	PortView.draw(canvas, PortView.EXTRAS, frame, progress.carriage - Vector2(left, 0), 1)


func draw_port(canvas: CanvasItem, progress: Station, left: float) -> void:
	if progress.port_phase in ["", "door"]:
		return
	var feet := progress.port_pos - Vector2(left, 0)
	feet.x = clampf(feet.x, 115.0, Station.VIEW_WIDTH - 115.0)
	var facing := progress.port_facing
	match progress.port_phase:
		"case", "manifest", "farewell":
			var frame := 6 if progress.port_phase == "case" else 7
			if progress.port_phase == "farewell":
				frame = 8
				feet.y -= 40.0 * smoothstep(1.52, 2.56, progress.port_time)
			PortView.draw(canvas, PortView.PASSENGER, frame, feet, facing)
		"badge":
			PortView.draw(canvas, PortView.SON, 7, feet, facing)
		"flee", "pickup":
			if progress.port_phase == "flee":
				var run := progress.port_time - 0.68
				var runner := Vector2(lerpf(feet.x, Station.VIEW_WIDTH + 100.0, run / 0.76), feet.y)
				if run < 0.12:
					# Frame 8 alone faces right on the original sheet.
					PortView.draw(canvas, PortView.SON, 8, runner, -1)
				else:
					PortView.draw(canvas, PortView.FLEE, 4 + floori((run - 0.12) / 0.08) % 4, runner, 1)
			var clue := 3 if progress.stage == Station.OUTLET_STOP else 4
			PortView.draw(canvas, PortView.EXTRAS, clue, feet, 1)


func draw_coach(canvas: CanvasItem, progress: Station, left: float, hero_x: float) -> void:
	if progress.coach_time < 0.0:
		return
	var t := minf(1.0, progress.coach_time / Station.COACH_DRIVE)
	var stop_x := progress.coach_x
	var x := lerpf(stop_x - 1250.0, stop_x, 1.0 - pow(1.0 - t, 3)) - left
	var feet := Vector2(x, Station.COACH_Y)
	var frame := 1 if t < 1.0 else (0 if progress.coach_time < Station.COACH_DOOR else 2)
	canvas.draw_set_transform(feet, 0, Vector2(1, 0.14))
	canvas.draw_circle(Vector2.ZERO, 200, Color("15112688"))
	OldCityView.ChaomaView.draw(canvas, feet, 1, 1, frame)
	# Let the knockdown finish before the driver reappears by the door.
	if progress.ticket_time >= OldCityView.DEFEAT_TIME and progress.active:
		if _ticket_side == 0:
			_ticket_side = 1 if hero_x < stop_x else -1
		var driver := feet + Vector2(185 * _ticket_side, 45)
		var facing := -_ticket_side
		var pose := 3 if progress.ticket_time < 1.55 else 5
		OldCityView.ChaomaView.draw(canvas, driver, facing, 0, pose)


func draw_phone(canvas: CanvasItem, progress: Station, left: float, hero_x: float) -> Vector2:
	# Pick a clear spot once. The hero can walk past her during the call.
	if _phone_feet == Vector2.ZERO:
		_phone_feet = progress.phone_pos - Vector2(left, 0)
		_phone_feet.x = clampf(_phone_feet.x, 72.0, 1208.0)
		if absf(_phone_feet.x - hero_x) < 145.0:
			_phone_feet.x = hero_x + (145 if hero_x < 640 else -145)
	canvas.draw_set_transform(_phone_feet, 0, Vector2(1, 0.15))
	canvas.draw_circle(Vector2.ZERO, 48, Color("15112688"))
	OldCityView.SeventhView.draw(canvas, _phone_feet, progress.phone_facing, 0,
		6 if progress.phone_phase == "look" else 7)
	return _phone_feet


func draw_effects(canvas: CanvasItem, left: float, phone_active := false) -> void:
	if _evade_time > 0.0:
		var center := _evade_feet - Vector2(left, 0)
		for i in range(1, 4):
			var tint := Color(MINT, _evade_time * 0.86 / i)
			canvas.draw_set_transform(center + Vector2(-i * 23 * _evade_direction, -i * 7), 0, Vector2(_evade_direction, 1))
			HeroView.draw_afterimage(canvas, tint)
		canvas.draw_set_transform(Vector2.ZERO)
	for burst: Dictionary in bursts:
		var age: float = burst.age / BURST_LENGTH
		var direction: int = burst.direction
		var feet: Vector2 = burst.feet
		if burst.get("kind") == Station.GUARDIAN_KIND:
			var tint := Color(Color.WHITE, 1.0 - smoothstep(1.1, burst.duration, burst.age))
			var recoil := 47.0 * smoothstep(0.0, 0.4, burst.age)
			CoastView.draw(canvas, CoastView.GUARDIAN, 6 if burst.age < 0.4 else 7,
				feet + Vector2(direction * recoil - left, 0), -direction, tint)
			continue
		if burst.get("kind") in [Station.JELLY_KIND, Station.MINI_KIND]:
			var recoil := smoothstep(0.0, burst.duration, burst.age)
			var frame := StreetEnemiesView.jelly_frame(burst.kind, "defeated")
			StreetEnemiesView.draw_jelly(canvas, feet + Vector2(direction * 54 * recoil - left, 0),
				burst.kind, -direction, frame, 0, Color(Color.WHITE, 1.0 - recoil))
			continue
		if burst.get("kind") == Station.KIOSK_KIND:
			var tint := Color(Color.WHITE, 1.0 - smoothstep(0.95, burst.duration, burst.age))
			TunghaiView.draw(canvas, TunghaiView.KIOSK, 7 if burst.age < 0.2 else 8, feet - Vector2(left, 0), -direction, tint)
			continue
		if burst.has("old_city"):
			if phone_active and burst.old_city == "madam":
				continue
			OldCityView.defeat(canvas, feet - Vector2(left, 0), direction, burst.age, burst.old_city)
			continue
		if burst.night_human:
			NightHumansView.defeat(canvas, feet - Vector2(left, 0), direction, burst.age, burst.night_human)
			continue
		if burst.night:
			PlazaNightView.defeat(canvas, feet - Vector2(left, 0), direction, burst.age, burst.night)
			continue
		if burst.kingpin:
			PlazaKingpinView.defeat(canvas, feet - Vector2(left, 0), direction, burst.age)
			continue
		if burst.heavy:
			PlazaHeavyView.defeat(canvas, feet - Vector2(left, 0), direction, burst.age)
			continue
		if burst.speaker:
			PlazaSpeakerView.defeat(canvas, feet - Vector2(left, 0), direction, burst.age)
			continue
		if burst.plaza_bouncer:
			PlazaBouncerView.defeat(canvas, feet - Vector2(left, 0), direction, burst.age)
			continue
		if burst.plaza_dancer:
			PlazaDancerView.defeat(canvas, feet - Vector2(left, 0), direction, burst.age)
			continue
		if burst.night_stall:
			NightStallView.defeat(canvas, feet - Vector2(left, 0), direction, burst.age)
			continue
		if burst.station_cart:
			StationCartView.defeat(canvas, feet - Vector2(left, 0), direction, burst.age)
			continue
		if burst.station_human:
			StationHumansView.defeat(canvas, feet - Vector2(left, 0), burst.kind, burst.style, direction, burst.age)
			continue
		var origin := feet + Vector2(direction * 126 * age - left, -sin(age * PI) * 106 - 25)
		canvas.draw_set_transform(origin.round(), direction * age * 1.9, Vector2(-direction, 1))
		var tint := Color(1.0, 0.83, 0.70, 1.0 - age)
		if burst.kind >= Station.CART_KIND:
			_draw_local_texture(canvas, burst.kind, tint, burst.elite)
		else:
			StreetEnemiesView.human_texture(canvas, burst.kind, burst.style, age, tint)
		canvas.draw_set_transform(Vector2.ZERO)
		for i in 9:
			var ray := Vector2.RIGHT.rotated(i * TAU / 9.0)
			var part := (feet - Vector2(left, 68) + ray * (17 + age * (60 + i * 9))).round()
			canvas.draw_rect(Rect2(part, Vector2(7, 5)), Color(GOLD if i % 2 else SMOKE, 1.0 - age))
