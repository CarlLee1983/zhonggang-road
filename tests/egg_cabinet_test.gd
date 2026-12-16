extends SceneTree

var cabinet := preload("res://egg_cabinet.gd").new()
var session := self
var sound := self
var book := {"dates": ["", "", "", "", ""], "scenes": [], "best": 0, "plays": 0, "perfect": 0}
var replayed := []
var failures := 0


func egg_book() -> Dictionary:
	return book


func cue(_name: String) -> void:
	pass


func render_scene(_m, id: String, seconds: float) -> void:
	_expect(is_equal_approx(seconds, 0.5), "Replay starts from the beginning")
	replayed.append(id)


func _initialize() -> void:
	for action in ["west", "east", "north", "south", "punch", "back"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	call_deferred("_run")


func _tap(action: String) -> bool:
	await process_frame
	Input.action_press(action)
	var exited := cabinet.step(self, 0.016)
	Input.action_release(action)
	return exited


func _run() -> void:
	cabinet.open(self, render_scene)
	await _tap("north")
	await _tap("punch")
	_expect(await _tap("back"), "No detail or replay before the first round")
	_expect(replayed.is_empty(), "Locked scenes cannot replay")
	book.dates[0] = "2026-12-12"
	book.plays = 1
	cabinet.open(self, render_scene)
	await _tap("punch")
	_expect(not await _tap("back"), "Back closes detail before leaving cabinet")
	await _tap("east")
	await _tap("punch")
	_expect(await _tap("back"), "Locked prizes have no detail")

	book.scenes = ["max", "collection", "perfect", "best"]
	book.dates.fill("2026-12-14")
	book.best = 480
	book.perfect = 1
	var before := book.duplicate(true)
	cabinet.open(self, render_scene)
	await _tap("south")
	for scene in book.scenes:
		await _tap("punch")
		await process_frame
		cabinet.step(self, 0.5)
		cabinet.draw(self)
		_expect(not await _tap("back"), "Back closes replay " + scene)
		await _tap("east")
	_expect(replayed == book.scenes, "All unlocked scenes replay, including lower priorities")
	_expect(before == book, "Replaying must preserve records")
	print("Egg cabinet failures: ", failures)
	quit(int(failures > 0))


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
