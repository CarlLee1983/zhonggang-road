extends RefCounted

const Cels = preload("res://station_cels.gd")

enum { WALK, PHONE, STARTLED, FLEE, HIDDEN }

var _x := 580.0
var _direction := 1
var _frame := 0
var _state := WALK
var _age := 0.0


func _change(state: int) -> void:
	_state = state
	_age = 0.0


func _enter(skyline: float, from_right: bool) -> void:
	_direction = -1 if from_right else 1
	_x = skyline + (1320 if from_right else -40)
	_frame = 0
	_change(WALK)


func update(dt: float, skyline: float, active: bool, hero_x: float) -> void:
	# Only recycle beyond the widest running stride, even if the camera reverses.
	var screen_x := _x - skyline
	var outside := screen_x < -50 or screen_x > 1330
	if _state in [WALK, PHONE]:
		if active:
			_direction = -1 if screen_x < 650 else 1
			_change(HIDDEN if outside else STARTLED)
		elif outside:
			_enter(skyline, screen_x < 0)
	_age += dt
	match _state:
		STARTLED:
			_frame = 9 if _age < 0.1 else (10 if _age < 0.34 else 11)
			if _age >= 0.49:
				_change(FLEE)
		FLEE:
			_x += _direction * 265.0 * dt
			_frame = 12 + floori(_age * 13) % 4
			if outside:
				_change(HIDDEN)
		HIDDEN:
			if active:
				_age = 0.0
			elif _age >= 0.38:
				_enter(skyline, hero_x < 640)
		WALK:
			_x += _direction * 74.0 * dt
			_frame = floori(_age * 8) % 8
			if _age > 1.02:
				_change(PHONE)
		PHONE:
			_frame = 9 if _age < 0.12 else 8
			if _age > 1.67:
				_change(WALK)


func draw(canvas: CanvasItem, skyline: float, feet: float) -> void:
	if _state != HIDDEN:
		Cels.walker(canvas, Vector2(_x - skyline, feet), _frame, _direction)
