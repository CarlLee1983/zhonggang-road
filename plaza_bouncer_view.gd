extends RefCounted

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const HumanFx = preload("res://mob_human_fx.gd")
const BossVfx = preload("res://boss_vfx.gd")
const SHEET := preload("res://assets/characters/plaza_bouncer.png")
const CELL := Vector2(256, 192)
const DEFEAT_TIME := 0.82
const WALK := [4, 5, 6, 5]

const WALK_START := 0.25


class Entry:
	var start: Vector2
	var arrival: float

	func _init(pos: Vector2, time: float) -> void:
		start = pos
		arrival = time


# Track simultaneous arrivals independently without retaining defeated fighters.
var _entries: Dictionary[int, Entry] = {}


static func applies(stop: int, kind: int, style: String) -> bool:
	return stop == 1 and kind == 1 and style == "melee"


func entry_age(foe: Combat.Fighter, time: float) -> float:
	var id := foe.get_instance_id()
	if not _entries.has(id):
		for previous in _entries.keys():
			if not is_instance_id_valid(previous):
				_entries.erase(previous)
		_entries[id] = Entry.new(foe.pos, time)
	var entry := _entries[id]
	if foe.pose not in ["idle", "walk"] or foe.hp < foe.max_hp:
		entry.arrival = time - 1.0
	return time - entry.arrival


func entry_offset(foe: Combat.Fighter, age: float) -> Vector2:
	var start := _entries[foe.get_instance_id()].start
	return (start - foe.pos) * (1.0 - smoothstep(WALK_START, 0.40, age))


static func _body(canvas: CanvasItem, feet: Vector2, facing: int, frame: int, tint: Color) -> void:
	var source := Rect2(Vector2(frame % 4, floori(frame / 4.0)) * CELL, CELL)
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(facing, 1))
	canvas.draw_texture_rect_region(SHEET, Rect2(CELL * Vector2(-0.5, -1), CELL), source, tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw(canvas: CanvasItem, feet: Vector2, foe: Combat.Fighter, time: float, age: float) -> void:
	canvas.draw_set_transform(feet, 0.0, Vector2(1, 0.17))
	canvas.draw_circle(Vector2.ZERO, 55.0, Color("15112699"))
	var frame := 2
	var tint := Color.WHITE
	var fx := -1
	var socket := Vector2.ZERO
	match foe.pose:
		"warn":
			frame = 7
			socket = Vector2(11, -148)
			fx = 8 + clampi(floori((1.0 - foe._pose_time / Station.MELEE_WARN) * 4.0), 0, 3)
			socket.x += 29 - 6 * (fx - 8)
		"punch":
			frame = 8 if foe._pose_time > 0.11 else 9
			socket = Vector2(122, -81) if frame == 8 else Vector2(53, -32)
			fx = clampi(floori((1.0 - foe._pose_time / 0.22) * 4.0), 0, 3)
		"hurt":
			frame = 10
			tint = Color("ffb9a2")
		"walk", "idle":
			if age < 0.18:
				frame = 0 if age < 0.10 else 1
			elif age < WALK_START:
				frame = 2
			elif foe.pose == "walk":
				frame = WALK[posmod(floori(time * 9.0), 4)]
			elif foe._recovery > 0.48 or fposmod(time, 1.6) > 1.1:
				frame = 3
	_body(canvas, feet, foe.facing, frame, tint)
	if fx >= 0:
		BossVfx.draw(canvas, HumanFx.SHEET, feet + socket * Vector2(foe.facing, 1), fx, foe.facing)


static func knockdown(canvas: CanvasItem, feet: Vector2, away: int, flight: float) -> void:
	var anchor := feet - Vector2(0, 96 * sin(PI * flight))
	_body(canvas, anchor, -away, 10 if flight < 0.38 else 11, Color.WHITE)


static func defeat(canvas: CanvasItem, feet: Vector2, away: int, age: float) -> void:
	var flight := clampf((age - 0.08) / 0.34, 0.0, 1.0)
	var landing := feet + Vector2(away * 88 * flight, -184.0 * flight * (1.0 - flight))
	var tint := Color(Color.WHITE, 1.0 - smoothstep(0.64, DEFEAT_TIME, age))
	_body(canvas, landing, -away, 10 if flight < 0.38 else 11, tint)
