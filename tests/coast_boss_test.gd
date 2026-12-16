extends SceneTree

const Combat = preload("res://combat.gd")
const Battle = preload("res://chapter_boss.gd")
const FRAME := 1.0 / 60.0

var failures := 0


func _initialize() -> void:
	_check_move(78, "oar_sweep", "鮪魚橫掃")
	_check_move(195, "anchor", "海鮮籃")
	_check_move(340, "geyser", "擴音器叫賣")
	_check_move(210, "tidal_wave", "全部一百！", true)
	print("Coast boss: %d failed" % failures)
	quit(int(failures > 0))


func _check_move(gap: int, key: String, label: String, enraged := false) -> void:
	var battle := Battle.new(24)
	var boss := Combat.Fighter.new(Vector2(780, 600), battle.health(), 3, -1)
	var hero := Combat.Fighter.new(boss.pos - Vector2(gap, 0), 100, 0, 1)
	if enraged:
		boss.hp = floori(boss.max_hp * 0.5)
	var seen := {}
	for tick in 420:
		battle.step(boss, hero, FRAME)
		seen[battle.phase] = true
		var attacking := battle.phase in ["warn", "active"]
		if battle.coast_call() != (label if attacking else ""):
			printerr("Unexpected call for ", key, " during ", battle.phase)
			failures += 1
			return
		if battle.phase == "recover":
			break
	if battle.move != key or not seen.has_all(["warn", "active", "recover"]):
		printerr("Missing attack cycle for ", key)
		failures += 1
