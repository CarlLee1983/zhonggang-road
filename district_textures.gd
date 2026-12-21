extends RefCounted

const BLOCKS := [
	"res://assets/streets/stage-%d-2.png",
	"res://assets/streets/stage-%d-3.png",
	"res://assets/streets/stage-%d-4.png",
]
const ERRAND := "res://assets/props/errand_%d.png"
const BODY := "res://assets/characters/guardian_%d.png"
const FALL := "res://assets/characters/guardian_%d_fall.png"

const PREPARE := [BLOCKS[1], BLOCKS[2], ERRAND, BODY, FALL]
const FIRST_LOAD := 0.12
const INTERVAL := 0.09

static var _stage := -1
static var _mode := ""
static var _load_frame := -1
static var _next_at := FIRST_LOAD
static var _textures: Dictionary[String, Texture2D] = {}


static func begin_visit(stage: int) -> void:
	_next_at = FIRST_LOAD
	sync_stage(stage)


static func sync_stage(stage: int, mode := "") -> void:
	if stage != _stage or mode != _mode:
		_mode = mode
		_next_at = FIRST_LOAD
		_stage = stage
		_textures.clear()


# Shared alongside the scheduled district panels, without changing their loading cadence.
static func art(path: String) -> Texture2D:
	if not _textures.has(path):
		_textures[path] = load(path)
	return _textures[path]


static func texture(stage: int, path: String) -> Texture2D:
	# A checkpoint can restore a different stage after the view resets.
	if stage != _stage:
		begin_visit(stage)
	if not _textures.has(path):
		_textures[path] = load(path % stage)
		_load_frame = Engine.get_process_frames()
	return _textures[path]


static func prepare_next(stage: int, visit_time: float) -> void:
	if stage != _stage:
		begin_visit(stage)
	# Give visible art priority, including on a cold jump to a later panel.
	if _load_frame == Engine.get_process_frames():
		_next_at = maxf(_next_at, visit_time + INTERVAL)
		return
	if visit_time < _next_at:
		return
	for path: String in PREPARE:
		if not _textures.has(path):
			texture(stage, path)
			# Several physics steps can precede a single draw. Never catch up.
			_next_at = visit_time + INTERVAL
			return
	_next_at = INF
