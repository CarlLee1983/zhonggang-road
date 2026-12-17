extends RefCounted

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const Cels = preload("res://station_cels.gd")
const PLATFORM := Vector2(2198, 420)
const PADS := [Vector2(81, -4), Vector2(44, -2), Vector2(-88, -2)]
const FLIGHT := 35.0 / 60.0
const THANKS_END := 3.12
var _thanks := -1.0
var _direct := false
var _collected := 0
var _last := -1
var _age := 0.0
var _origin_x := 0.0
var _direction := 1


func update(game: Combat, skyline: float, dt: float) -> void:
	# A checkpoint starts beyond the pickup area. Its saved bags have already landed.
	if _collected == 0 and game.station.segment_left > Station.START_X:
		_collected = game._luggage
		if game.luggage_count() == Combat.LUGGAGE.size():
			_thanks = THANKS_END
		return
	var x := PLATFORM.x - skyline
	_age = minf(_age + dt, FLIGHT)
	var added := game._luggage & ~_collected
	_collected = game._luggage
	for id in Combat.LUGGAGE.size():
		if added & (1 << id):
			_last = id
			_age = 0.0
			_origin_x = game.hero.pos.x
			_direction = game.hero.facing
			_direct = x > 150 and x < 1050
	if _thanks >= 0:
		_thanks = minf(_thanks + dt, THANKS_END)
	elif game.luggage_count() == Combat.LUGGAGE.size() and x >= 148 and x < 1035:
		_thanks = 0.0


func draw_sidewalk(canvas: CanvasItem, skyline: float, time: float) -> void:
	var feet := PLATFORM - Vector2(skyline, 0)
	if feet.x < -140 or feet.x >= 1400:
		return
	Cels.shadow(canvas, feet, 23, 0.32)
	Cels.traveler(canvas, feet, _pose(time))
	for id in [0, 2, 1]:
		if not (_collected & (1 << id)) or (id == _last and _age < FLIGHT):
			continue
		var at: Vector2 = feet + PADS[id]
		Cels.shadow(canvas, at, Cels.SHADOW[id] * Cels.SIDEWALK, 0.28)
		Cels.bag(canvas, at, id, 0, Cels.SIDEWALK)
	if _thanks >= 2.17 and _thanks < THANKS_END:
		var u := (_thanks - 2.17) / 0.95
		var pos := feet - Vector2(36, 58)
		pos.x = lerpf(pos.x, 644, smoothstep(0.28, 0.90, u)) - 14 * sin(PI * minf(u / 0.40, 1))
		pos.y = lerpf(pos.y, 287, smoothstep(0, 0.34, u)) + 28 * smoothstep(0.46, 0.92, u)
		var pose := 1 if u < 0.24 else (0 if u < 0.60 else 2)
		var size := lerpf(0.27, 0.61, smoothstep(0.22, 0.55, u))
		Cels.bag(canvas, pos, 3, pose, size, 1 - smoothstep(0.69, 1, u))


func _pose(time: float) -> int:
	if _thanks < 0:
		var phase := fposmod(time, 3.8)
		if phase < 0.80: return 0
		if phase < 0.96: return 1
		if phase < 1.35: return 2
		if phase < 2.83: return 3
		if phase < 3.36: return 2
		if phase < 3.50: return 1
		return 0
	if _thanks < 0.18: return 4
	if _thanks < 0.44: return 5
	if _thanks < 0.57: return 6
	if _thanks < 0.88: return 7
	if _thanks < 1.02: return 6
	if _thanks < 1.15: return 5
	if _thanks < 1.35: return 8
	if _thanks < 1.58: return 9
	if _thanks < 2.17: return 10
	return 11


func draw_pickup(canvas: CanvasItem, left: float, skyline: float, hero_x: float) -> void:
	if _last < 0 or _age >= FLIGHT:
		return
	var pos: Vector2 = Combat.LUGGAGE[_last] - Vector2(left, 0)
	if _direct:
		var f := _age / FLIGHT
		pos = pos.lerp(PLATFORM + PADS[_last] - Vector2(skyline, 0), f)
		pos += Vector2(54 * _direction * sin(PI * f), -320 * f * (1 - f))
		# Summing 28 ticks at 60 Hz lands just below the 80% cel boundary.
		var pose := 1 if f < 0.35 else (2 if f < 0.8 - 1e-9 else 0)
		Cels.bag(canvas, pos, _last, pose, lerpf(1.0, Cels.SIDEWALK, smoothstep(0.33, 1, f)))
		return
	if _age >= 0.40 - 1e-9:  # Likewise at the end of the 24-tick fade.
		return
	pos.x += clampf(hero_x - _origin_x, -160, 160)
	var u := _age / 0.40
	var swing := 105.0 if _last == 0 else 100.0
	pos += Vector2(_direction * swing * u * (2 - u), -u * (192 - 98 * u))
	var size := lerpf(1.0, Cels.SIDEWALK, smoothstep(0.14, 1, u))
	Cels.bag(canvas, pos, _last, 1 if u < 0.37 else 2, size, 1 - smoothstep(0.62, 1, u))
