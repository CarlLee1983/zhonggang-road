extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const Session = preload("res://run_session.gd")
const FRAME := 1.0 / 60.0
const FIXTURES := {7: "vending", 10: "cone", 13: "scooter", 16: "hydrant",
	19: "sign", 22: "bin", 29: "cardboard", 25: "crate"}

var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if Station.DISTRICT_STOPS.size() != 8 or FIXTURES.size() != 8 or not FIXTURES.has_all(Station.DISTRICT_STOPS):
		printerr("District prop tests require all eight stops.")
		quit(1)
		return
	for stage: int in FIXTURES:
		for wave: int in [2, 8]:
			var game := _arrive(stage, wave)
			var overshoot := _arrive(stage, wave, 880.0)
			_expect(overshoot.hero.pos.distance_to(overshoot.district_prop.pos) >= 145.0
				and overshoot.district_prop.pos.x < overshoot.station.enemy_right - 100, "clear of the road edge")
			_expect(game.cargo_pos == Vector2.ZERO, "%d wave %d has no generic cargo" % [stage, wave])
			var prop := game.district_prop
			_expect(prop != null and prop.kind == FIXTURES[stage], "%d wave %d fixture" % [stage, wave])
			if prop != null:
				_expect(prop.pos.x > game.hero.pos.x + 145 and prop.pos.x < game.station.enemy_right - 100
					and prop.pos.y == 600 and game.enemies[0].pos.distance_to(prop.pos) >= 120, "clear approach")
	for stage: int in [7, 29, 25]:
		_test_supply(stage)
	for stage: int in [29, 25]:
		for same_frame in [true, false]:
			_test_supply_save(stage, 8, 52, same_frame)
			_test_supply_save(stage, 8, 65, same_frame)
			_test_supply_save(stage, 2, 65, same_frame)
	_test_basket_save()
	_test_throw(10, false)
	_test_flight()
	_test_throw(22, false)
	_test_throw(22, true)
	_test_water()
	_test_sign()
	_test_scooter()
	print("District props: %d active, %d failed" % [Station.DISTRICT_STOPS.size(), failed])
	quit(int(failed > 0))


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)


func _arrive(stage: int, wave := 2, travel := 0.0) -> Combat:
	var game := Combat.new()
	game.stage = stage
	game.station = Station.new(stage)
	game.station.cleared = wave - 1
	game.hero.pos.x = game.station.waves[wave - 1].at + travel
	game.started = true
	game.step(FRAME, Vector2.ZERO, false, false, false)
	return game


func _alone(stage: int) -> Combat:
	var game := _arrive(stage)
	game.station.waves[1].foes.resize(1)
	game.station.rear_pending = false
	var foe := game.enemies[0]
	foe.pos = game.district_prop.pos + Vector2(330, 0)
	foe.pose = "hurt"
	foe._pose_time = 8.0
	return game


func _test_supply(stage: int) -> void:
	for facing: int in [-1, 1]:
		var game := _alone(stage)
		var prop := game.district_prop
		var hp := game.hero.max_hp - (6 if facing < 0 else 20)
		game.hero.hp = hp
		game.hero.pos = prop.pos - Vector2(facing * 120, 0)
		game.hero.facing = facing
		game.step(0.5, Vector2.ZERO, facing > 0, facing < 0, false)
		_expect(game.energy == 0 and game.rating.hits == 0 and game.hero.hp == hp,
			"striking a fixture has no combat credit or automatic healing")
		game.enemies.clear()
		game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(not game.station.active and game.district_prop != null, "drop remains after settlement")
		game.step(0.4, Vector2.ZERO, false, false, false)
		game.hero.pos = prop.pos + Vector2(facing * 85, 0)
		game.step(FRAME, Vector2.ZERO, false, false, true)
		_expect(game.hero.height > 0 and game.hero.hp == hp, "airborne pickup excluded")
		for frame in 60:
			game.step(FRAME, Vector2.ZERO, false, false, false)
		game.step(FRAME, Vector2.ZERO, false, false, false)
		game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(game.hero.hp == mini(game.hero.max_hp, hp + 10), "ground pickup heals once, capped")
		game.hero.pos.x = game.station.waves[2].at
		game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(game.station.active and game.district_prop == null, "next arrival clears fixtures")

	var charge := _alone(stage)
	charge.step(0.3, Vector2.ZERO, true, false, false, -1, true)
	_expect(charge.hero.pos.x == charge.district_prop.pos.x - 85, "charge stops short of fixture")
	charge.state = "lost"
	charge.retry_checkpoint()
	_expect(charge.district_prop == null, "retry clears fixture")


func _grab(game: Combat, down: bool, dt := FRAME) -> void:
	var controls := Combat.Controls.new()
	controls.grab_pressed = true
	controls.grab_down = down
	game.step(dt, Vector2.ZERO, false, false, false, -1, false, false, false, controls)


func _test_throw(stage: int, down: bool) -> void:
	for direction: int in [-1, 1]:
		for hz: int in [2, 30, 60, 144]:
			var game := _alone(stage)
			var prop := game.district_prop
			game.hero.pos = prop.pos - Vector2(direction * 70, 0)
			game.hero.facing = direction
			var far := game.enemies[0]
			far.pos = prop.pos + Vector2(direction * 290, 0)
			var near := Combat.Fighter.new(prop.pos + Vector2(direction * 180, 0), 100, 1, -direction)
			var miss := Combat.Fighter.new(prop.pos + Vector2(direction * 100, 65), 100, 1, -direction)
			for enemy in [near, miss]:
				enemy.pose = "hurt"
				enemy._pose_time = 3.0
				game.enemies.append(enemy)
			var impacts := 0
			var sounds := 0
			var dt := 1.0 / hz
			for frame in hz:
				if frame == 0:
					_grab(game, down, dt)
				else:
					game.step(dt, Vector2.ZERO, false, false, false)
				if game.prop_cues.has("fixture_" + prop.kind):
					sounds += 1
				for event in game.throw_impacts:
					impacts += 1
					_expect(event.target == near and event.direction == direction and not event.cargo
						and event.get("fixture") == prop.kind, "closest target, actual collision direction")
			_expect(near.hp == 84 and far.hp == far.max_hp and miss.hp == 100 and impacts == 1 and sounds == 1
				and game.energy == 0 and game.rating.hits == 1, "%s direction %d at %d Hz" % [prop.kind, direction, hz])

	for action in ["grab", "carry", "counter", "air", "back"]:
		var game := _alone(stage)
		game.hero.pos = game.district_prop.pos - Vector2(60, 0)
		match action:
			"grab":
				game.enemies.clear()
				game.enemies.append(Combat.Fighter.new(game.hero.pos + Vector2(45, 0), 100, 1, -1))
			"carry": game.carrying_parcel = true
			"counter": game.counter_time = 0.01
			"air": game.hero.height = 30
			"back": game.hero.facing = -1
		_grab(game, down)
		_expect(not game.district_prop.used and (action != "grab" or game.grabbed != null)
			and (action != "carry" or not game.carrying_parcel), "%s takes precedence" % action)


func _test_water() -> void:
	for direction: int in [-1, 1]:
		var game := _alone(16)
		var prop := game.district_prop
		game.hero.pos = prop.pos - Vector2(direction * 100, 0)
		game.hero.facing = direction
		var near := Combat.Fighter.new(prop.pos + Vector2(direction * 80, 0), 100, 1, -direction)
		var elite := Combat.Fighter.new(near.pos, 100, 1, -direction)
		elite.elite = true
		var away := Combat.Fighter.new(near.pos + Vector2(0, 66), 100, 1, -direction)
		for enemy in [near, elite, away]:
			enemy.pose = "warn"
			enemy._pose_time = 2.0
			game.enemies.append(enemy)
		game.step(0.1, Vector2.ZERO, true, false, false)
		_expect(near.pose == "warn", "no interruption before water is visible")
		game.step(0.15, Vector2.ZERO, false, false, false)
		_expect(near.pose == "hurt" and near.hp == 100 and game.rating.hits == 0
			and game.prop_cues == ["fixture_hydrant"], "spray interrupts once without damage")
		_expect(away.pose == "warn" and elite.pose == "warn", "spray respects lane and rank")
		near.pose = "warn"
		near._pose_time = 2.0
		for frame in 30:
			game.step(FRAME, Vector2.ZERO, false, false, false)
			_expect(game.prop_cues.is_empty(), "spray sound is not repeated")
		_expect(near.pose == "warn", "same fighter cannot be pinned")
		game.enemies.clear()
		game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(game.district_prop == null, "water ends on wave clear")


func _test_sign() -> void:
	var game := _alone(19)
	var prop := game.district_prop
	game.hero.pos = prop.pos - Vector2(120, 0)
	game.hero.facing = -1
	game.step(0.6, Vector2.ZERO, true, false, false)
	_expect(not prop.used, "facing away misses")
	game.hero.facing = 1
	game.hero.pos.y += 60
	game.step(0.6, Vector2.ZERO, true, false, false)
	_expect(not prop.used, "other lane misses")
	game.hero.pos.y -= 60
	game.step(0.6, Vector2.ZERO, false, false, false)
	game.step(0.1, Vector2.ZERO, false, true, false)
	_expect(prop.used and game.prop_cues.is_empty(), "sign tilts before landing")
	game.step(0.5, Vector2.ZERO, false, false, false)
	_expect(game.prop_cues == ["fixture_sign"] and game.rating.hits == 0, "single landing sound, no score")


func _test_scooter() -> void:
	for side: int in [-1, 1]:
		var game := _alone(13)
		var center := game.district_prop.pos
		game.hero.pos = center - Vector2(side * 100, 0)
		game.hero.facing = side
		game.step(0.4, Vector2.ZERO, true, false, false)
		_expect(game.prop_cues == ["fixture_scooter"], "scooter impact")
		game.step(0.95, Vector2.RIGHT * side, false, false, false)
		_expect((game.hero.pos.x - center.x) * side <= -65, "one long frame cannot bypass the scooter")
		game.step(0.4, Vector2.DOWN * side, false, false, false)
		game.step(0.6, Vector2.RIGHT * side, false, false, false)
		_expect((game.hero.pos.x - center.x) * side > 75, "outer lane stays traversable")
		game.hero.pos = center - Vector2(side * 155, 0)
		game.enemies.clear()
		var enemy := Combat.Fighter.new(center + Vector2(side * 190, 0), 100, 1, -side, "melee")
		game.enemies.append(enemy)
		var bypass := false
		var stuck := false
		for frame in 240:
			game.step(FRAME, Vector2.ZERO, false, false, false)
			if absf(enemy.pos.x - center.x) < 65:
				bypass = true
				if absf(enemy.pos.y - center.y) < 20:
					stuck = true
			if enemy.pose == "warn":
				break
		_expect(bypass and not stuck and enemy.pose == "warn", "enemy can detour and resume an attack")
		game.enemies.clear()
		game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(game.district_prop == null, "scooter releases on clear")


func _test_flight() -> void:
	var game := _alone(10)
	var prop := game.district_prop
	game.hero.pos = prop.pos - Vector2(65, 0)
	game.enemies[0].hp = 16
	game.station.projectiles.append({"pos": game.hero.pos, "direction": -1, "remaining": 150.0})
	_grab(game, false)
	_expect(game.hero.hp == game.hero.max_hp - 10 and prop.moving and game.station.projectiles.is_empty(),
		"an enemy shot still lands while the cone travels the other way")
	var initial := prop.pos
	game.step(0.0, Vector2.ZERO, false, false, false)
	_expect(prop.pos == initial and game.prop_cues.is_empty(), "zero step freezes flight and clears sounds")
	var cash := game.cash
	game.step(0.48, Vector2.ZERO, false, false, false)
	_expect(game.district_prop == null and not game.station.active and game.station.cleared == 2
		and game.cash == cash + Station.wave_cash(10, 2) and game.enemies_defeated == 1
		and game.rating.hits == 1 and game.throw_impacts.size() == 1, "final KO and wave settle together")
	game = _alone(10)
	game.hero.pos = game.district_prop.pos - Vector2(65, 0)
	_grab(game, false)
	initial = game.district_prop.pos
	game.energy = Combat.TEAM_COST
	_expect(game.call_team(), "can chain into team attack")
	game.step(0.12, Vector2.ZERO, false, false, false)
	_expect(game.district_prop.pos == initial and game.throw_impacts.is_empty(), "cinematic freezes flight")


func _test_supply_save(stage: int, wave: int, hp: int, same_frame: bool) -> void:
	var label := "%d wave %d HP %d same frame %s" % [stage, wave, hp, same_frame]
	var main := preload("res://main.tscn").instantiate()
	preload("res://tests/test_game.gd").mount(root, main)
	main.set_physics_process(false)
	_expect(main.session.start(main, 1), "isolated slot " + label)
	var game: Combat = main.game
	# Both port streets resume with the same pre-purchase fallback at Shalu.
	var entry := game.checkpoint_data()
	entry.stage = stage
	entry.street_layout = Station.layout_id(stage)
	entry.checkpoint_stage = 23
	entry.checkpoint = entry.progress.duplicate(true)
	entry.progress.hp = hp
	entry.progress.has_manifest = stage == 25
	_expect(game.resume_checkpoint(entry), "valid port entry " + label)
	var street := game.station
	street.cleared = wave - 1
	street.waves[wave - 1].foes.resize(1)
	street.waves[wave - 1].erase("rear")
	game.hero.pos.x = street.waves[wave - 1].at
	game.step(FRAME, Vector2.ZERO, false, false, false)
	main.session.observe(main)
	var prop := game.district_prop
	game.hero.pos = prop.pos - Vector2(110, 0)
	game.step(0.45, Vector2.ZERO, true, false, false)
	var drop := prop.pickup
	_expect(drop != Vector2.ZERO and game.hero.hp == hp, "supply released " + label)
	# Detect redundant autosaves even if they store the same entry HP.
	var lock := String(main.save_directory).path_join(".slot1.lock")
	if wave == 2:
		_expect(DirAccess.make_dir_absolute(lock) == OK, "guard non-checkpoint pickup " + label)
	game.enemies.clear()
	game.hero.pos = drop if same_frame else drop + Vector2(100, 0)
	game.step(FRAME, Vector2.ZERO, false, false, false)
	main.session.observe(main)
	var after_wave := hp + (5 if wave == 8 else 0)
	var saved_wave := 8 if wave == 8 else 0
	_expect(street.cleared == wave and game.hero.hp == after_wave + (10 if same_frame else 0),
		"wave and pickup timing " + label)
	if not same_frame:
		var before := Session.new(main.save_directory)
		_expect(before.statuses[0] == "ok" and before.slots[0].checkpoint.progress.hp == after_wave, "before returning " + label)
		game.hero.pos = drop
		game.step(FRAME, Vector2.ZERO, false, false, false)
		main.session.observe(main)
	if wave == 8:
		_expect(DirAccess.make_dir_absolute(lock) == OK, "guard repeated pickup " + label)
	game.step(FRAME, Vector2.ZERO, false, false, false)
	main.session.observe(main)
	_expect(not main.session.failed, "no redundant autosave " + label)
	DirAccess.remove_absolute(lock)
	_expect(game.hero.hp == after_wave + 10 and prop.pickup == Vector2.ZERO, "pickup once " + label)
	var settled := after_wave + 10 if wave == 8 else hp
	var reopened := Session.new(main.save_directory)
	var saved_hp: int = reopened.slots[0].checkpoint.progress.hp if reopened.statuses[0] == "ok" else -1
	_expect(saved_hp == settled, "disk after pickup %s got %d expected %d" % [label, saved_hp, settled])
	game.state = "lost"
	game.retry_checkpoint()
	_expect(game.hero.hp == maxi(70, settled) and game.station.cleared == saved_wave and game.district_prop == null,
		"retry with 70 percent floor " + label)
	_expect(game.checkpoint_data().progress.hp == settled, "retry preserves settled HP " + label)
	_expect(reopened.resume_run(main, 1) and main.game.hero.hp == settled
		and main.game.station.cleared == saved_wave and main.game.district_prop == null,
		"resume exact settled HP " + label)
	_expect(DirAccess.make_dir_absolute(lock) == OK, "guard first resumed frame " + label)
	main.game.step(FRAME, Vector2.ZERO, false, false, false)
	reopened.observe(main)
	_expect(not reopened.failed, "resumed idle frame does not rotate the save " + label)
	DirAccess.remove_absolute(lock)
	main.free()


func _test_basket_save() -> void:
	var main := preload("res://main.tscn").instantiate()
	preload("res://tests/test_game.gd").mount(root, main)
	main.set_physics_process(false)
	_expect(main.session.start(main, 1), "isolated basket slot")
	var game: Combat = main.game
	var entry := game.checkpoint_data()
	entry.stage = 25
	entry.street_layout = Station.layout_id(25)
	entry.segment_wave = 4
	entry.segment_advance = Station.segment_advance_at(25, 4)
	entry.checkpoint_stage = 23
	entry.checkpoint = entry.progress.duplicate(true)
	entry.progress.hp = 20
	entry.progress.has_manifest = true
	_expect(game.resume_checkpoint(entry), "valid port segment before the basket drop")
	game.station.cleared = 7
	var wave: Dictionary = game.station.waves[7]
	wave.foes = [wave.foes.back()]
	wave.erase("rear")
	game.hero.pos.x = wave.at
	game.step(FRAME, Vector2.ZERO, false, false, false)
	main.session.observe(main)
	var foe := game.enemies[0]
	foe.hp = 1
	foe.pos = game.hero.pos + Vector2(80, 0)
	game.step(FRAME, Vector2.ZERO, true, false, false)
	main.session.observe(main)
	for frame in 60:
		game.step(FRAME, Vector2.ZERO, false, false, false)
		main.session.observe(main)
	var before := Session.new(main.save_directory)
	_expect(game.station.cleared == 8 and game.hero.hp == 25 and game.healing_basket != Vector2.ZERO
		and before.statuses[0] == "ok" and before.slots[0].checkpoint.progress.hp == 25,
		"wave eight saves the five HP reward before the basket is collected")
	game.hero.pos = game.healing_basket
	game.step(FRAME, Vector2.ZERO, false, false, false)
	main.session.observe(main)
	_expect(game.hero.hp == 45 and game.healing_basket == Vector2.ZERO, "collect the landed basket after the save")
	var reopened := Session.new(main.save_directory)
	game.state = "lost"
	game.retry_checkpoint()
	_expect(game.hero.hp == 70 and game.station.cleared == 8 and game.healing_basket == Vector2.ZERO,
		"retry applies the health floor without respawning the basket")
	_expect(game.checkpoint_data().progress.hp == 45,
		"retry retains the earned 45 HP, got %d" % game.checkpoint_data().progress.hp)
	_expect(reopened.resume_run(main, 1) and main.game.hero.hp == 45 and main.game.station.cleared == 8
		and main.game.healing_basket == Vector2.ZERO, "resume with 45 HP and no basket, got %d HP" % main.game.hero.hp)
	main.free()
