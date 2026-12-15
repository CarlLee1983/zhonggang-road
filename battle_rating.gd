extends RefCounted

const GRADES := ["D", "C", "B", "A", "S", "SS", "SSS", "MAX"]
const TITLES := ["菜鳥", "有兩下", "有夠派", "真功夫", "夭壽猛", "有夠秋", "台中扛霸子", "中港路傳說"]
const HIT_WINDOW := 2.0
const REPEAT_POINTS := [5, 2, 1]
const POINTS_PER_RANK := [40, 50, 60, 80, 100, 125, 160]
const MAX_RANK := 7

var hits := 0
var best := 0
var remaining := 0.0
var rank := 0
var peak := 0
var _points := 0
var _last_move := ""
var _repeats := 0


func chapter_bonus() -> int:
	return peak * 20


func progress() -> float:
	return 1.0 if rank == MAX_RANK else float(_points) / POINTS_PER_RANK[rank]


func hit(move: String) -> void:
	hits += 1
	best = maxi(best, hits)
	remaining = HIT_WINDOW
	if move == _last_move:
		_gain(REPEAT_POINTS[_repeats])
		_repeats = mini(_repeats + 1, REPEAT_POINTS.size() - 1)
	else:
		_gain(10 if _last_move.is_empty() else 15)
		_last_move = move
		_repeats = 0


func _gain(points: int) -> void:
	if rank == MAX_RANK:
		return
	_points += points
	if _points >= POINTS_PER_RANK[rank]:
		_points -= POINTS_PER_RANK[rank]
		rank += 1
		peak = maxi(rank, peak)


func throw_collision() -> void:
	hit("throw_collision")
	_gain(10)


func perfect_defense() -> void:
	_gain(10)


func damaged() -> void:
	_break_streak()
	_last_move = ""
	_repeats = 0
	rank = maxi(0, rank - 1)
	_points = 0


func tick(dt: float) -> void:
	if hits == 0:
		return
	remaining -= dt
	if remaining <= 1e-9:
		_break_streak()


func _break_streak() -> void:
	hits = 0
	remaining = 0.0


func snapshot() -> Dictionary:
	return {
		"hits": hits, "best": best, "remaining": remaining, "rank": rank, "peak": peak,
		"points": _points, "last_move": _last_move, "repeats": _repeats,
	}


func restore(entry: Dictionary) -> void:
	hits = entry.hits
	best = entry.best
	remaining = entry.remaining
	rank = entry.rank
	peak = entry.peak
	_points = entry.points
	_last_move = entry.last_move
	_repeats = entry.repeats
