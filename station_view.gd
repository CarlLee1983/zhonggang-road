extends RefCounted

const Textures = preload("res://district_textures.gd")
const PortView = preload("res://port_view.gd")
const CoastView = preload("res://coast_view.gd")
const TunghaiView = preload("res://tunghai_view.gd")
const Combat = preload("res://combat.gd")
const MachineFx = preload("res://mob_machine_fx.gd")
const StreetEnemiesView = preload("res://street_enemies_view.gd")
const StreetMachineView = preload("res://street_machine_view.gd")
const PearlSealerView = preload("res://pearl_sealer_view.gd")
const StationPorterView = preload("res://station_porter_view.gd")
const StationCartView = preload("res://station_cart_view.gd")
const OldCityView = preload("res://old_city_view.gd")
const NightHumansView = preload("res://night_humans_view.gd")
const MuseumView = preload("res://museum_view.gd")
const DistrictGuardianView = preload("res://district_guardian_view.gd")
const NightBossView = preload("res://night_boss_view.gd")
const NightStallView = preload("res://night_stall_view.gd")
const PlazaKingpinView = preload("res://plaza_kingpin_view.gd")
const PlazaLeaderView = preload("res://plaza_leader_view.gd")
const PlazaBouncerView = preload("res://plaza_bouncer_view.gd")
const PlazaDancerView = preload("res://plaza_dancer_view.gd")
const PlazaHeavyView = preload("res://plaza_heavy_view.gd")
const PlazaSpeakerView = preload("res://plaza_speaker_view.gd")
const PlazaNightView = preload("res://plaza_night_view.gd")
const StationHumansView = preload("res://station_humans_view.gd")
const StationSidewalk = preload("res://station_sidewalk.gd")
const StationLuggageView = preload("res://station_luggage_view.gd")
const Station = preload("res://station.gd")
const Route = preload("res://route.gd")
const DistrictView = preload("res://district_view.gd")
const STATION_BLOCKS := [
	"res://assets/station-street.png",
	"res://assets/station-arcade.png",
	"res://assets/station-transit.png",
	"res://assets/station-sunset.png",
]
const FOLIAGE_FRAMES := [
	Rect2i(43, 22, 687, 326), Rect2i(806, 22, 688, 322),
	Rect2i(33, 416, 695, 328), Rect2i(794, 416, 707, 297),
	Rect2i(166, 859, 100, 101), Rect2i(526, 863, 117, 88),
	Rect2i(916, 859, 96, 95), Rect2i(1271, 868, 117, 86),
]
const STEMS := [381, 385, 387, 386]
const BLOCK_WIDTH := 2524.0
const OVERLAP := 32.0
const PLAZA := "res://assets/plaza-street.png"
const PLAZA_BLOCKS := [
	PLAZA,
	"res://assets/plaza-neon.png",
	"res://assets/plaza-overpass.png",
	"res://assets/plaza-stage.png",
]
const NIGHT := "res://assets/night-street.png"
static var MOVIE: Texture2D:
	get: return Textures.art("res://assets/props/night_movie.png")
const MOVIE_PERIOD := 5.25
const NIGHT_BLOCKS := [
	NIGHT,
	"res://assets/night-stalls.png",
	"res://assets/night-alley.png",
	"res://assets/night-cinema.png",
]
static var SPEAKER: Texture2D:
	get: return Textures.art("res://assets/neon-speaker.png")
static var STALL: Texture2D:
	get: return Textures.art("res://assets/runaway-stall.png")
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
const GUARDIAN_DOWN := -2
const LOADER_FALL_TIME := 0.86
const LOADER_FALL_FRAMES := [
	Rect2i(74, 160, 398, 290), Rect2i(536, 113, 415, 336), Rect2i(1068, 63, 416, 369),
	Rect2i(44, 642, 428, 303), Rect2i(522, 673, 446, 269), Rect2i(1012, 712, 489, 230),
]
static var _loader_fall: Array[ImageTexture] = []
static var _foliage: Array[ImageTexture] = []
var _sidewalk := StationSidewalk.new()
var _luggage := StationLuggageView.new()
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
	_luggage = StationLuggageView.new()
	_sidewalk = StationSidewalk.new()
	bursts.clear()
	_phone_feet = Vector2.ZERO
	_ticket_side = 0
	_slip_time = 0.0
	_evade_time = 0.0


func evade(feet: Vector2, direction: int) -> void:
	_evade_feet = feet
	_evade_direction = direction
	_evade_time = 0.24


func puppet_exit(feet: Vector2, broken: bool) -> void:
	bursts.append({"clockwork": true, "feet": feet, "direction": 1, "broken": broken, "duration": 0.46, "age": 0.0})


static func guardian_frame(foe: Combat.Fighter, time: float) -> int:
	if foe.pose == "knocked_down":
		return GUARDIAN_DOWN
	if foe.district >= 0:
		return DistrictGuardianView.body_frame(foe, time)
	if foe.porter:
		return StationPorterView.body_frame(foe, time)
	if foe.kind == Station.STALL_KIND:
		return NightBossView.body_frame(foe, time)
	if foe.old_city == "dancer":
		return PlazaLeaderView.body_frame(foe, time)
	if foe.old_city == "general":
		return MuseumView.body_frame(foe, time)
	return -1


func defeat(feet: Vector2, kind: int, direction: int, style: String, elite: bool,
		stop := -1, roll := 0, old_city := "", porter := false, contact_delay := 0.0, guardian := false,
		facing := 0, before_contact := -1, before_height := 0.0) -> void:
	if guardian and Station.is_district(stop):
		bursts.append({"district": stop, "feet": feet, "direction": direction,
			"facing": facing if facing != 0 else -direction,
			"before_contact": before_contact, "before_height": before_height,
			"duration": Station.GUARDIAN_FALL_TIME, "age": 0.0, "delay": contact_delay})
		return
	if guardian and old_city == "general":
		bursts.append({"clockmaker": true, "feet": feet, "direction": direction,
			"facing": facing if facing != 0 else -direction,
			"before_contact": before_contact,
			"duration": Station.GUARDIAN_FALL_TIME, "age": 0.0, "delay": contact_delay})
		return
	if guardian and kind == Station.STALL_KIND:
		var driver_facing := facing if facing != 0 else -direction
		bursts.append({"night_boss": true, "feet": feet, "direction": direction, "facing": driver_facing,
			"before_contact": before_contact,
			"duration": NightBossView.FALL_TIME, "age": 0.0, "delay": contact_delay})
		return
	if porter:
		bursts.append({"porter": true, "feet": feet, "direction": direction,
			"facing": facing, "before_contact": before_contact,
			"duration": Station.PORTER_FALL_TIME, "age": 0.0, "delay": contact_delay})
		return
	if guardian and old_city == "dancer":
		bursts.append({"plaza_leader": true, "feet": feet, "direction": direction,
			"facing": facing, "before_contact": before_contact,
			"duration": PlazaLeaderView.FALL_TIME, "age": 0.0, "delay": contact_delay})
		return
	if OldCityView.SHEETS.has(old_city):
		bursts.append({"old_city": old_city, "feet": feet, "direction": direction,
			"duration": OldCityView.DEFEAT_TIME, "age": 0.0,
			"delay": contact_delay if OldCityView.FALLS.has(old_city) else 0.0})
		return
	if kind in [Station.PASSENGER_KIND, Station.SON_KIND]:
		return # Their exits play once the last reinforcement is down.
	if stop == 0 and kind == Station.LOADER_KIND and not elite:
		bursts.append({"station_loader": true, "feet": feet, "direction": direction,
			"duration": LOADER_FALL_TIME, "age": 0.0, "delay": contact_delay})
		return
	if kind == Station.GUARDIAN_KIND:
		bursts.append({"kind": kind, "feet": feet, "direction": direction,
			"duration": 1.44, "age": 0.0})
		return
	if kind in [Station.KIOSK_KIND, Station.JELLY_KIND, Station.MINI_KIND]:
		bursts.append({"kind": kind, "feet": feet, "direction": direction,
			"duration": 1.25 if kind == Station.KIOSK_KIND else 0.44, "age": 0.0})
		return
	var station_human := StationHumansView.applies(stop, kind)
	if station_human and old_city == "shield":
		style = old_city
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


func _skyline(offset: float) -> float:
	return roundf(100.0 + (offset - 100.0) * 0.7)


func _sidewalk_left(stop: int, left: float) -> float:
	return _skyline(left) if Station.has_segments(stop) else roundf(left)


func update_station(game: Combat, left: float, dt: float) -> void:
	if game.station == null or not Station.has_segments(game.stage):
		return
	var skyline := _sidewalk_left(game.stage, left)
	if game.stage == 0:
		_luggage.update(game, skyline, dt)
	_sidewalk.update(dt, skyline, game.station, game.hero.pos.x - left)


func draw_pickup(canvas: CanvasItem, left: float, hero_x: float) -> void:
	_luggage.draw_pickup(canvas, left, _skyline(left), hero_x)


func street(canvas: CanvasItem, offset: float, time: float, stop: int, title := false, reveal := 0.0,
		movie_age := -1.0, midnight := false, midnight_age := 0.0) -> void:
	var skyline := _sidewalk_left(stop, offset)
	var reactive := not title and Station.has_segments(stop)
	if Station.is_district(stop):
		DistrictView.draw_district(canvas, stop, offset, time, _sidewalk if reactive else null,
				midnight, midnight_age, broadcast_frame(time))
		return
	if stop == Route.BRIDGE_STAGE or DistrictView.PANORAMAS.has(stop):
		DistrictView.draw_street(canvas, stop, skyline, time, _sidewalk if reactive else null)
		if stop == Route.PROVIDENCE:
			# The bracket attaches to the palm, library column and broadcast mast.
			var frame := broadcast_frame(time)
			for mount: Vector2 in [Vector2(288, 264), Vector2(1448, 260), Vector2(2757, 326)]:
				CoastView.draw(canvas, CoastView.EXTRAS, frame, mount - Vector2(offset, 0), -1)
		return
	if stop == 0:
		# Anchor the original title framing at x=100. Each three-wave stretch
		# advances one panorama, with the next tree masking the previous edge.
		for i in STATION_BLOCKS.size():
			var x := i * (BLOCK_WIDTH - OVERLAP) - 12.0 - skyline
			if x < Station.VIEW_WIDTH and x + BLOCK_WIDTH > 0:
				_station_block(canvas, Textures.art(STATION_BLOCKS[i]), x, i > 0)
	elif stop in [1, 4]:
		var blocks := PLAZA_BLOCKS if stop == 1 else NIGHT_BLOCKS
		for i in blocks.size():
			var x := i * (BLOCK_WIDTH - OVERLAP) - 12.0 - skyline
			if x < Station.VIEW_WIDTH and x + BLOCK_WIDTH > 0:
				_station_block(canvas, Textures.art(blocks[i]), x, i > 0)
				if i == blocks.size() - 1:
					if stop == 1 and reveal > 0.0:
						_plaza_reflection(canvas, x, reveal)
					elif stop == 4 and movie_age >= 0.0:
						_night_movie(canvas, x, movie_age)
				if i == 0 and stop == 1:
					_sign_lights(canvas, Vector2(1480 + x, 312), Color("b5fff4"), time)
					_sign_lights(canvas, Vector2(1860 + x, 345), Color("ffc7fa"), time + 0.7)
				elif i == 0:
					_sign_lights(canvas, Vector2(218 + x, 263), Color("ffe46a"), time)
					_sign_lights(canvas, Vector2(1935 + x, 314), Color("ffc870"), time + 0.7)
	else:
		var start := floorf((offset - 20) / DistrictView.CITY_STEP) * DistrictView.CITY_STEP
		for i in 2:
			var x := start + i * DistrictView.CITY_STEP - offset
			var night := Textures.art(NIGHT)
			DistrictView.city_block(canvas, night, x, Rect2(Vector2.ZERO, night.get_size()))
			_sign_lights(canvas, Vector2(218 + x, 263), Color("ffe46a"), time)
			_sign_lights(canvas, Vector2(1935 + x, 314), Color("ffc870"), time + 0.7)
	# Keep sidewalk traffic behind cars as they cross.
	if stop == 0 and not title:
		_station_road(canvas, offset)
		_station_wind(canvas, offset, time)
		_station_lights(canvas, skyline, time)
		_luggage.draw_sidewalk(canvas, skyline, time)
	if reactive:
		_sidewalk.draw(canvas, skyline, 445 if stop == 1 else 431)
	else:
		var step := absf(roundf(sin(time * 13) * 2.0))
		var passerby := Vector2(_traffic_x(650 + time * 44, skyline, 80, Station.WORLD_RIGHT + 160), 431).round()
		canvas.draw_rect(Rect2(passerby + Vector2(-14, -1), Vector2(28, 3)), Color("2a294442"))
		canvas.draw_texture_rect_region(TRAFFIC, Rect2(passerby + Vector2(-22, -75 - step), Vector2(44, 75)), COMMUTER_FRAME)
	var traffic := Vector2(_traffic_x(2715 + time * 118, offset, 180, Station.WORLD_RIGHT + 400), 490).round()
	var tint := Color("bb9dd5") if stop == 4 else Color.WHITE
	DistrictView.draw_taxi(canvas, traffic, tint, false)
	if title:
		_station_lights(canvas, skyline, time)


static func release_cutouts() -> void:
	if _foliage.is_empty():
		return
	_foliage.clear()
	_loader_fall.clear()
	StationPorterView.release_cutouts()
	preload("res://station_cels.gd").release_cutouts()
	preload("res://throw_fx.gd").release_cutouts()
	OldCityView.release_cutouts()
	StationHumansView.release_cutouts()


static func prepare() -> void:
	if not _foliage.is_empty() or DisplayServer.get_name() == "headless":
		return
	StationPorterView.prepare()
	preload("res://station_cels.gd").prepare()
	preload("res://throw_fx.gd").prepare()
	OldCityView.prepare_falls()
	StationHumansView.prepare()
	_loader_fall = preload("res://station_cels.gd")._cutout(
			load("res://assets/characters/station_loader_fall.png"), LOADER_FALL_FRAMES)
	_foliage = preload("res://station_cels.gd")._cutout(
			preload("res://assets/props/station_branches.png"), FOLIAGE_FRAMES)


func _station_wind(canvas: CanvasItem, offset: float, time: float) -> void:
	if _foliage.is_empty():
		prepare()
		if _foliage.is_empty():
			return
	var near := roundf(offset * 1.25)
	for anchor: int in [919, 2090, 2980, 3910, 4820, 5860, 6980, 7890, 8970, 10280, 11420, 12610, 13710, 15360]:
		var x := anchor - near
		if x < -360 or x > Station.VIEW_WIDTH + 300:
			continue
		var phase := time + anchor * 0.007
		var block := mini(3, anchor / 4300)
		var branch := _foliage[block]
		# The pivot sits on the cut end of the stem, safely above the visible frame.
		var scale := 0.46 + 0.04 * cos(anchor)
		canvas.draw_set_transform(Vector2(x, -17), 0.018 * sin(phase * 1.8), Vector2.ONE * scale)
		canvas.draw_texture(branch, Vector2(-STEMS[block], 0))
		var fall := fposmod(phase, 5.2) / 5.2
		var drift := Vector2(-65 + 148 * fall + 32 * sin(10 * fall), 72 + 232 * fall)
		var leaf := _foliage[4 + block]
		var alpha := smoothstep(0.0, 0.08, fall) * (1.0 - smoothstep(0.72, 1.0, fall))
		canvas.draw_set_transform(Vector2(x, 0) + drift, phase * 2.1, Vector2.ONE * 0.16)
		canvas.draw_texture(leaf, -leaf.get_size() * 0.5, Color(Color.WHITE, alpha))
		canvas.draw_set_transform(Vector2.ZERO)


func _station_road(canvas: CanvasItem, offset: float) -> void:
	# Eight full lane markings from the arcade, below the curb and clear of tree shadows.
	# Use one world-space phase even when two panoramas overlap.
	const ASPHALT := Rect2(220, 510, 1696, 214)
	const WIDTH := 1971.0
	var x := -fposmod(offset + 33.0, WIDTH)
	while x < Station.VIEW_WIDTH:
		canvas.draw_texture_rect_region(Textures.art(STATION_BLOCKS[1]), Rect2(x, 512, WIDTH, 220), ASPHALT)
		x += WIDTH


func _station_lights(canvas: CanvasItem, skyline: float, time: float) -> void:
	var flicker := Color("c8ffda") if fposmod(time, 1.8) < 1.4 else Color("469b9a")
	canvas.draw_rect(Rect2(1792 - skyline, 337, 42, 6), Color("1d363f"))
	for i in 6:
		canvas.draw_rect(Rect2(1795 + (i * 7) - skyline, 339, 4, 2), flicker)


func _traffic_x(travel: float, camera: float, margin: float, period: float) -> float:
	# On the long route wrap in screen space, so the reset always happens offscreen.
	return fposmod(travel - camera, period) - margin


func _station_block(canvas: CanvasItem, art: Texture2D, x: float, blend: bool) -> void:
	if not blend:
		canvas.draw_texture_rect(art, Rect2(x, -10, BLOCK_WIDTH, 742), false)
		return
	var split := OVERLAP / BLOCK_WIDTH
	var clear := Color(Color.WHITE, 0.0)
	canvas.draw_polygon(
			PackedVector2Array([Vector2(x, -10), Vector2(x + OVERLAP, -10),
					Vector2(x + OVERLAP, 732), Vector2(x, 732)]),
			PackedColorArray([clear, Color.WHITE, Color.WHITE, clear]),
			PackedVector2Array([Vector2.ZERO, Vector2(split, 0), Vector2(split, 1), Vector2.DOWN]), art)
	canvas.draw_texture_rect_region(art, Rect2(x + OVERLAP, -10, BLOCK_WIDTH - OVERLAP, 742),
			Rect2(Vector2(split * art.get_width(), 0), art.get_size() * Vector2(1.0 - split, 1)))


static func _movie_frame(age: float) -> int:
	return mini(3, floori(fposmod(age, MOVIE_PERIOD) / 0.75))


func review_movie(canvas: CanvasItem, offset: float, age: float) -> void:
	# Keep the normal camera during E review, even back in the previous alley.
	var cinema_x := (NIGHT_BLOCKS.size() - 1) * (BLOCK_WIDTH - OVERLAP) - 12.0 - _skyline(offset)
	if age >= MOVIE_PERIOD or cinema_x + 2169 <= Station.VIEW_WIDTH:
		return
	var frame := _movie_frame(age)
	var screen := Rect2(750, 125, 352, 198)
	var source := Rect2(Vector2(frame % 2, frame >> 1) * screen.size, screen.size)
	canvas.draw_rect(screen.grow(5), INK)
	canvas.draw_texture_rect_region(MOVIE, screen, source)


func _night_movie(canvas: CanvasItem, x: float, age: float) -> void:
	# This screen slopes upwards under the cinema's lamps. Keep the image
	# inside its four corners as the camera follows the panorama.
	var screen := PackedVector2Array([Vector2(x + 1807, 151), Vector2(x + 2169, 134),
			Vector2(x + 2169, 321), Vector2(x + 1807, 321)])
	var frame := _movie_frame(age)
	var uv := Vector2(frame % 2, frame >> 1) * 0.5
	canvas.draw_polygon(screen, PackedColorArray([Color.WHITE]),
			PackedVector2Array([uv, uv + Vector2(0.5, 0), uv + Vector2(0.5, 0.5), uv + Vector2(0, 0.5)]),
			MOVIE)


func _plaza_reflection(canvas: CanvasItem, x: float, reveal: float) -> void:
	canvas.draw_rect(Rect2(x, -10, BLOCK_WIDTH, 742), Color(0.02, 0.04, 0.13, 0.72 * reveal))
	# Leave the stage truss and the window mullions in front of the ship.
	var liner := Rect2(445, 34, 390, 270)
	var ratio := liner.size / Vector2(420, 203)
	var tint := Color(1, 1, 1, 0.84 * reveal)
	for row: Vector2 in [Vector2(180, 226), Vector2(249, 328), Vector2(332, 383)]:
		for pane: Vector2 in [Vector2(1255, 1331), Vector2(1334, 1412), Vector2(1416, 1487),
				Vector2(1491, 1555), Vector2(1559, 1620), Vector2(1624, 1675)]:
			var rect := Rect2(pane.x, row.x, pane.y - pane.x, row.y - row.x)
			var crop := Rect2(liner.position + (rect.position - Vector2(1255, 180)) * ratio, rect.size * ratio)
			rect.position.x += x
			canvas.draw_texture_rect_region(Textures.art("res://assets/ghost-ship/sea.png"), rect, crop, tint)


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
		jump: HeroView.Silhouette = null, porter := false) -> void:
	canvas.draw_set_transform(feet.round(), 0, Vector2(1, 6.0 / Station.BOX_HALF_WIDTH))
	canvas.draw_circle(Vector2.ZERO, Station.BOX_HALF_WIDTH, Color(INK, 0.27), true, -1.0, true)
	canvas.draw_circle(Vector2.ZERO, Station.BOX_HALF_WIDTH * 0.76, Color(INK, 0.38), true, -1.0, true)
	canvas.draw_set_transform(Vector2.ZERO)
	var flight := clampf(distance / 138.0, 0.0, 1.0)
	# Match the last painted box in the overhand throw, above the cart.
	var release_y := -145.0 if porter else StreetMachineView.LAUNCH_TRAY - PARCEL_HALF.y
	var airborne := lerpf(release_y, -30.0, flight * flight)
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
	if foe.district >= 0:
		DistrictGuardianView.knockdown(canvas, feet, foe.district, foe.facing, flight)
		return
	if foe.porter:
		StationPorterView.fall(canvas, feet - Vector2(0, 96 * sin(PI * flight)), away, flight * 0.54)
		return
	if foe.guardian and foe.old_city == "general":
		MuseumView.knockdown(canvas, feet, foe.facing, flight)
		return
	if foe.guardian and foe.old_city == "dancer":
		PlazaLeaderView.knockdown(canvas, feet, away, flight)
		return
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
		OldCityView.knockdown(canvas, feet, away, flight, foe.old_city, 1.0, foe)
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
		if foe.guardian:
			NightBossView.knockdown(canvas, feet, foe.facing, flight)
			return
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


# Screen coordinates. Keep the original side even if the hero crosses the coach.
func ticket_driver_x(coach_x: float, hero_x: float) -> float:
	if _ticket_side == 0:
		_ticket_side = 1 if hero_x < coach_x else -1
	var anchor := maxf(coach_x, hero_x) if _ticket_side > 0 else minf(coach_x, hero_x)
	# Leave room for the outstretched ticket (123 px) and the street zoom.
	return clampf(anchor + 185.0 * _ticket_side, 150.0, Station.VIEW_WIDTH - 150.0)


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
		var driver := Vector2(ticket_driver_x(feet.x, hero_x - left), feet.y + 45)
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


# Hold the recoil until the visible strike. Settle and fade at the original time.
static func fall_age(burst: Dictionary) -> float:
	var delay: float = burst.get("delay", 0.0)
	var settle := 0.41 if burst.get("station_loader", false) else 0.52
	if delay <= 0.0 or burst.age >= settle:
		return burst.age
	return maxf(burst.age - delay, 0.0) * settle / (settle - delay)


static func loader_fall_frame(age: float) -> int:
	var frame := 0
	for cue in [0.06, 0.14, 0.26, 0.32, 0.41]:
		if age >= cue:
			frame += 1
	return frame


func _draw_loader_fall(canvas: CanvasItem, feet: Vector2, direction: int, age: float) -> void:
	if _loader_fall.is_empty():
		return
	var frame := loader_fall_frame(age)
	var flight := clampf(age / 0.26, 0.0, 1.0)
	var bounce := clampf((age - 0.26) / 0.15, 0.0, 1.0)
	var lift := 104.0 * flight * (1.0 - flight) + 20.0 * bounce * (1.0 - bounce)
	var slide := 44.0 * flight + 9.0 * bounce * (2.0 - bounce)
	var ground := (feet + Vector2(direction * slide, 0)).round()
	var alpha := 1.0 - smoothstep(0.64, LOADER_FALL_TIME, age)
	canvas.draw_set_transform(ground, 0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 72.0, Color("151126bb") * Color(Color.WHITE, alpha))
	canvas.draw_set_transform(ground - Vector2(0, roundf(lift)), 0, Vector2(-direction, 1))
	var texture := _loader_fall[frame]
	var size := (texture.get_size() * 0.395).round()
	canvas.draw_texture_rect(texture, Rect2(Vector2(-roundf(size.x * 0.46), -size.y), size), false, Color(Color.WHITE, alpha))
	canvas.draw_set_transform(Vector2.ZERO)


static func _awaiting_contact(burst: Dictionary) -> bool:
	return burst.get("before_contact", -1) != -1 and burst.age < burst.delay and not is_equal_approx(burst.age, burst.delay)


func pending_guardian_contact() -> bool:
	return bursts.any(_awaiting_contact)


static func draw_before_contact(canvas: CanvasItem, feet: Vector2, burst: Dictionary) -> void:
	var down: bool = burst.before_contact == GUARDIAN_DOWN
	if burst.has("district"):
		if down:
			DistrictGuardianView.knockdown(canvas, feet, burst.district, burst.facing, 1.0)
		else:
			DistrictGuardianView.draw_frame(canvas, feet, burst.district, burst.facing, burst.before_contact, burst.before_height)
	elif burst.get("porter", false):
		if down:
			StationPorterView.fall(canvas, feet, -burst.facing, 0.54)
		else:
			StationPorterView.draw_frame(canvas, feet, burst.facing, burst.before_contact)
	elif burst.get("clockmaker", false):
		if down:
			MuseumView.knockdown(canvas, feet, burst.facing, 1.0)
		else:
			MuseumView.draw_frame(canvas, feet, burst.facing, burst.before_contact)
	elif burst.get("night_boss", false):
		if down:
			NightBossView.knockdown(canvas, feet, burst.facing, 1.0)
		else:
			NightBossView.draw_frame(canvas, feet, burst.facing, burst.before_contact)
	elif burst.get("plaza_leader", false):
		if down:
			PlazaLeaderView.knockdown(canvas, feet, -burst.facing, 1.0)
		else:
			PlazaLeaderView.draw_frame(canvas, feet, burst.facing, burst.before_contact)


func draw_effects(canvas: CanvasItem, left: float, phone_active := false, actors: Array = []) -> void:
	if _evade_time > 0.0:
		var center := _evade_feet - Vector2(left, 0)
		for i in range(1, 4):
			var tint := Color(MINT, _evade_time * 0.86 / i)
			canvas.draw_set_transform(center + Vector2(-i * 23 * _evade_direction, -i * 7), 0, Vector2(_evade_direction, 1))
			HeroView.draw_afterimage(canvas, tint)
		canvas.draw_set_transform(Vector2.ZERO)
	for burst: Dictionary in bursts:
		var feet: Vector2 = burst.feet
		if burst.get("clockwork", false):
			var progress: float = burst.age / burst.duration
			MuseumView.clockwork(canvas, feet - Vector2(left, 0), 7 if burst.broken else 0,
					1.0 - smoothstep(0.25, 1.0, progress))
			continue
		var age: float = burst.age / BURST_LENGTH
		var direction: int = burst.get("direction", 1)
		if burst.get("station_loader", false):
			_draw_loader_fall(canvas, feet - Vector2(left, 0), direction, fall_age(burst))
			continue
		if _awaiting_contact(burst):
			# Until contact the guardian still sorts like a fighter, in front of or behind the hero.
			actors.append({"pos": feet, "held_guardian": burst})
			continue
		if burst.get("porter", false):
			StationPorterView.fall(canvas, feet - Vector2(left, 0), direction, fall_age(burst))
			continue
		if burst.has("district"):
			DistrictGuardianView.fall(canvas, feet - Vector2(left, 0), burst.district, burst.facing, direction, fall_age(burst))
			continue
		if burst.get("clockmaker", false):
			MuseumView.fall(canvas, feet - Vector2(left, 0), burst.facing, direction, fall_age(burst))
			continue
		if burst.get("night_boss", false):
			NightBossView.fall(canvas, feet - Vector2(left, 0), burst.facing, direction, fall_age(burst))
			continue
		if burst.get("plaza_leader", false):
			PlazaLeaderView.fall(canvas, feet - Vector2(left, 0), direction, fall_age(burst))
			continue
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
			OldCityView.defeat(canvas, feet - Vector2(left, 0), direction, fall_age(burst), burst.old_city)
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
