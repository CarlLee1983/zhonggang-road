extends SceneTree

const BossView = preload("res://boss_view.gd")
const Combat = preload("res://combat.gd")
var failures := 0


func _initialize() -> void:
	_expect(not BossView.has_sheet(21), "the wind god no longer uses the original spirit's sheet")
	var game := Combat.new()
	game.stage = 21
	game._load_encounter()
	var battle := game.chapter_boss
	game.hero.pos = Vector2(540, 600)
	battle._begin("tornado", game.enemies[0], game.hero)
	battle.phase = "active"
	for sample in [[0.09, 0], [0.10, 1], [0.42, 1], [0.43, 2], [1.14, 2], [1.15, 1], [1.20, 0]]:
		battle.time = sample[0]
		var areas := battle.active_zones()
		_expect(areas.size() == sample[1], "tornado pull and damage windows at %.2f" % battle.time)
		if areas.size() == 2:
			_expect(areas[1] == Rect2(492, 578, 96, 44), "damaging eye remains centered on the target")
	print("Dadu wind: %d failures" % failures)
	quit(int(failures > 0))


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", label)
