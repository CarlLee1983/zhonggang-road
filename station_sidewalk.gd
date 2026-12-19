extends RefCounted

const Station = preload("res://station.gd")
const StationWalker = preload("res://station_walker.gd")
const Cels = preload("res://station_cels.gd")

# Leave the edge empty for a beat after the fight, even at a standstill.
const RUN_IN := 72.0
const RIGHT := Station.VIEW_WIDTH + RUN_IN

var _walker := StationWalker.new()
var _was_active := false
var _pet_age := -1.0
var _pet_x := 0.0
var _direction := -1
var _dog := false


func update(dt: float, skyline: float, station: Station, hero_x: float) -> void:
	_walker.update(dt, skyline, station.active, hero_x)
	# One crossing after the first wave of a stretch. No replay on checkpoint load.
	if station.active:
		_pet_age = -1.0
	elif _was_active and station.cleared - 1 in Station.segment_starts(station.stage):
		var stretch := Station.segment_index(station.stage, station.cleared - 1)
		_dog = (station.stage in [1, Station.MUSEUM_PLAZA_STOP]) != (stretch % 2 == 1)
		_direction = -1 if hero_x < 640 else 1
		_pet_x = skyline + (RIGHT if _direction < 0 else -RUN_IN)
		_pet_age = 0.0
	_was_active = station.active
	if _pet_age >= 0.0:
		_pet_age += dt
		_pet_x += _direction * 125.0 * dt
		if _pet_x < skyline - RUN_IN or _pet_x > skyline + RIGHT:
			_pet_age = -1.0


func draw(canvas: CanvasItem, skyline: float, feet: float) -> void:
	_walker.draw(canvas, skyline, feet)
	if _pet_age >= 0.0:
		var frame := floori(_pet_age / 0.085) % 8 + (8 if _dog else 0)
		Cels.pet(canvas, Vector2(_pet_x - skyline, feet + 4), frame, _direction)
