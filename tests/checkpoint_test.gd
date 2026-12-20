extends SceneTree

const Combat = preload("res://combat.gd")
const TrafficTactics = preload("res://tests/traffic_tactics.gd")
const DT := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	for test in [_route, _invalid, _ship, _traffic, _assistance, _shop, _third_wave, _segments,
			_expanded_segments, _museum_passage, _legacy_street, _legacy_bridge, _luggage, _passage]:
		if test.call() != true:
			failures += 1
	print("Checkpoints: %d failures" % failures)
	quit(int(failures > 0))


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _advance(game: Combat) -> void:
	game.hero.pos.x = game.station.exit_x if game.station != null else Combat.EXIT_X
	game.step(DT, Vector2.RIGHT, false, false, false)


func _enter_after(stage: int) -> Combat:
	var game := Combat.new()
	game.station = null
	game.state = "clear"
	game.stage = stage
	game.cash = 500
	game.energy = 8
	game.hero.hp = 80
	game.rating.hit("jab")
	_advance(game)
	return game


func _resume(game: Combat) -> Combat:
	var fresh := Combat.new()
	var data: Dictionary = JSON.parse_string(JSON.stringify(game.checkpoint_data()))
	_expect(fresh.resume_checkpoint(data), "resume valid checkpoint")
	return fresh


func _third_wave() -> bool:
	var game := _enter_after(0)
	for frame in 1200:
		if game.station.cleared == 2 and game.station.active:
			break
		game.hero.pos.x = game.station.waves[game.station.cleared].at
		game.step(DT, Vector2.RIGHT, false, false, false)
		game.enemies.clear()
	_expect(game.station.cleared == 2 and game.station.active, "reached third wave")
	game.cash = 800
	game.energy = 0
	game.hero.hp = 1
	game.rating.hit("kick")
	game.hero.pose = "punch"
	var fresh := _resume(game)
	_expect(fresh.stage == 1 and fresh.station.waves == game.station.waves and fresh.station.cleared == 0,
		"first plaza wave with original lineup")
	_expect(fresh.cash == 500 and fresh.energy == 8 and fresh.hero.hp == 80 and fresh.hero.pose == "idle",
		"restore resources and clear actions")
	_expect(fresh.rating.best == 1 and fresh.rating.hits == 0 and fresh.rating.progress() == 0.25,
		"keep chapter high and entry rating without active combo")
	return true


func _shop() -> bool:
	var game := _enter_after(1)
	game.cash = 2000
	for item in [1, 2, 3, 4]:
		game.buy(item)
	var fresh := _resume(game)
	_expect(fresh.hero.max_hp == 115 and fresh.attack_bonus == 3 and fresh.cash == game.cash,
		"shopping survives")
	for item in [1, 2, 3, 4]:
		_expect(not fresh.purchase_blocker(item).is_empty(), "purchases retain their limits")
	_advance(fresh)
	fresh.hero.hp = 0
	fresh.state = "lost"
	fresh.cash += 100
	fresh = _resume(fresh)
	_expect(fresh.hero.hp == 115 and fresh.cash == game.cash, "loss restarts boss with purchases")
	fresh.state = "lost"
	fresh.retry_boss()
	_expect(fresh.supply_damage_scale == 0.8 and fresh.supply_attack_scale == 1.2, "C keeps supplies")
	fresh.state = "lost"
	fresh.retry_checkpoint()
	_expect(fresh.stage == 2 and fresh.cash == 500 and fresh.attack_bonus == 0, "B restores shop entry")
	return true


func _assistance() -> bool:
	var game := _enter_after(0)
	for loss in 3:
		game.step(DT, Vector2.ZERO, false, false, false)
		game.hero.hp = 1
		for frame in 1200:
			game.step(DT, Vector2.RIGHT, false, false, false)
			if game.state == "lost":
				break
		_expect(game.state == "lost" and game.deaths == loss + 1, "street deaths accumulate")
		if loss < 2:
			game = _resume(game)
	_expect(game.can_accept_street_assistance(), "losses survive restarts")
	game.retry_checkpoint(true)
	_expect(game.hero.hp == 100, "accepting aid heals this attempt")
	game.enemies_defeated = 19
	var fresh := _resume(game)
	_expect(fresh.hero.hp == 80 and fresh.is_assisted() and fresh.used_assistance,
		"E assistance persists")
	_expect(fresh.enemies_defeated == 19 and fresh.deaths == 3, "preserve cumulative counters")
	fresh.state = "clear"
	fresh.review_clue()
	fresh = _resume(fresh)
	_expect(fresh.has_plaza_shadow, "reviewed clue persists with entry resources")
	fresh.reset()
	_expect(not fresh.used_assistance, "new run resets assistance history")
	return true


func _traffic() -> bool:
	var game := _enter_after(13)
	_advance(game)
	for loss in 3:
		game.hero.hp = 1
		for frame in 200:
			game.step(DT, Vector2.RIGHT, false, false, false)
			if game.state == "lost":
				break
		if loss < 2:
			game = _resume(game)
			_expect(game.traffic != null and game.traffic.passed == 0, "restart at traffic")
	_expect(game.can_accept_boss_assistance(), "traffic losses persist")
	game.retry_boss(true)
	_expect(game.hero.hp == 100, "E heals a low-health traffic attempt")
	game = _resume(game)
	_expect(game.is_assisted() and game.used_assistance and game.hero.hp == 100, "traffic assistance persists")
	game.hero.hp = 23
	TrafficTactics.cross(game)
	game = _resume(game)
	_expect(game.traffic == null and game.chapter_boss != null and not game.is_assisted()
		and game.used_assistance and game.hero.hp == 23, "resume after traffic without transferring aid")
	for loss in 3:
		game.hero.hp = 1
		for frame in 1200:
			game.step(DT, Vector2.ZERO, false, false, false)
			if game.state == "lost":
				break
		if loss < 2:
			game = _resume(game)
	_expect(game.can_accept_boss_assistance(), "boss losses persist")
	game.retry_boss(true)
	_expect(game.hero.hp == 100, "E heals a low-health boss attempt")
	game = _resume(game)
	_expect(game.is_assisted() and game.hero.hp == 100, "the assisted retry starts at full HP on disk")
	game.state = "lost"
	game.retry_boss()
	_expect(game.hero.hp == 100 and _resume(game).hero.hp == 100, "C also saves the full-health retry")
	return true


func _ship() -> bool:
	var game := _enter_after(25)
	game.has_ticket = true
	game.has_photo = true
	game.has_manifest = true
	_advance(game)
	game.enemies.clear()
	game.step(DT, Vector2.ZERO, false, false, false)
	_expect(game.state == "won", "port complete")
	game = _resume(game)
	_expect(game.state == "won" and game.enemies.is_empty() and game.cash == 800
		and game.record_flash(), "wait for boarding with rewards")
	_expect(game.board_ship(), "board from resumed port")
	for room in 6:
		var fresh := _resume(game)
		_expect(fresh.ghost_room == room and fresh.ghost_enemy != null and fresh.enemies.size() == 1,
			"resume ship fight %d" % room)
		fresh.state = "lost"
		fresh.retry_boss()
		_expect(fresh.ghost_room == room and fresh.hero.hp == 100, "C restores current ship fight")
		fresh.state = "lost"
		fresh.retry_checkpoint()
		_expect(fresh.ghost_room == 0 and fresh.cash == 800, "B returns to deck")
		if room < 5:
			game.state = "clear"
			game.ghost_enemy.skip_intro()
			game.enemies.clear()
			_advance(game)
	return true


func _invalid() -> bool:
	var game := _enter_after(1)
	_advance(game)
	for key in ["stage", "street_roll", "ghost_room", "traffic", "checkpoint", "deaths"]:
		var data := game.checkpoint_data()
		data[key] = {"stage": 200, "street_roll": "x", "ghost_room": 1, "traffic": true,
			"checkpoint": {}, "deaths": -1}[key]
		_expect(not Combat.new().resume_checkpoint(data), "reject invalid %s" % key)
	for key in ["progress", "checkpoint"]:
		var data := game.checkpoint_data()
		data[key].rating.rank = 8
		_expect(not Combat.new().resume_checkpoint(data), "reject invalid %s rating" % key)
	return true


func _route() -> bool:
	var game := Combat.new()
	for stop: int in Combat.Route.ORDER:
		_expect(game.stage == stop, "route reaches %d" % stop)
		var fresh := _resume(game)
		_expect(fresh.stage == stop and fresh.state == game.state and fresh.started, "resume stop %d" % stop)
		if game.station != null:
			_expect(fresh.station.waves == game.station.waves, "same foes at stop %d" % stop)
		if game.traffic != null:
			TrafficTactics.cross(game)
		if stop == Combat.Route.FINAL_STAGE:
			break
		game.enemies.clear()
		game.state = "clear"
		if game.station != null:
			game.station.cleared = game.station.waves.size()
		_advance(game)
	var wrong_shop := game.checkpoint_data()
	wrong_shop.checkpoint_stage = 2
	_expect(not Combat.valid_checkpoint(wrong_shop), "reject unrelated shop as B destination")
	return true


func _clear_until(game: Combat, target: int) -> void:
	for frame in 3600:
		if game.station.cleared >= target:
			return
		game.hero.pos.x = game.station.waves[game.station.cleared].at
		if game.stage == 0:
			game.step(DT, Vector2.RIGHT, false, false, false)
			game.enemies.clear()
			continue
		game.hero.invuln = 1.0
		var kick := false
		for enemy in game.enemies.duplicate():
			if enemy.elite:
				enemy.hp = 1
				enemy.pos = game.hero.pos + Vector2(60, 0)
				kick = true
			else:
				game.enemies.erase(enemy)
		game.step(DT, Vector2.RIGHT, false, kick, false)
	_expect(false, "reach wave %d" % target)


func _segments() -> bool:
	var game := Combat.new()
	game.hero.hp = 8
	game.energy = 5
	game.supply_attack_scale = 1.2
	for cleared in [3, 6, 9]:
		_clear_until(game, cleared)
		var hp := game.hero.hp
		var wallet := game.cash
		var fresh := _resume(game)
		_expect(fresh.station.cleared == cleared and fresh.hero.pos.x == game.station.waves[cleared - 1].at,
			"load next segment at its entrance")
		_expect(fresh.hero.hp == hp and fresh.cash == wallet, "save exactly the settled resources")
		for frame in 40:
			game.step(DT, Vector2.LEFT, false, false, false)
		_expect(game.hero.pos.x < game.station.waves[cleared - 1].at, "backtrack before entering")
		_clear_until(fresh, cleared + 1)
		for frame in 360:
			fresh.step(DT, Vector2.LEFT, false, false, false)
		_expect(fresh.hero.pos.x == game.station.waves[cleared - 1].at, "cannot return after crossing")
		fresh.cash += 300
		fresh.energy = 0
		fresh.supply_attack_scale = 1.0
		fresh.state = "lost"
		fresh.retry_checkpoint()
		_expect(fresh.station.cleared == cleared and fresh.cash == wallet and fresh.energy == 5
			and fresh.supply_attack_scale == 1.2 and fresh.hero.hp == 70, "retry restores segment and HP floor")
		var again := _resume(fresh)
		_expect(again.cash == wallet and again.hero.hp == hp, "reload cannot retain retry healing or extra payout")
		for loss in 2:
			again.step(DT, Vector2.ZERO, false, false, false)
			again.state = "lost"
			if loss == 0:
				again = _resume(again)
		_expect(again.can_accept_street_assistance(), "three defeats at segment still unlock assistance")
		again.retry_checkpoint(true)
		_expect(again.hero.hp == again.hero.max_hp and again.station.cleared == cleared,
			"assisted retry starts at same segment with full HP")
		again = _resume(again)
		_expect(again.is_assisted() and again.hero.hp == hp, "aid persists without free healing on reload")
	return true


func _legacy_street() -> bool:
	var game := Combat.new()
	game.hero.max_hp = 115
	game.hero.hp = 23
	game.cash = 175
	game.attack_bonus = 3
	game.has_photo = true
	var data := game.checkpoint_data()
	data.erase("street_layout")
	data.erase("segment_wave")
	data.erase("segment_advance")
	var fresh := Combat.new()
	_expect(fresh.resume_checkpoint(data) and fresh.station.cleared == 0 and fresh.hero.hp == 23
		and fresh.hero.max_hp == 115 and fresh.cash == 175 and fresh.attack_bonus == 3 and fresh.has_photo,
		"legacy street keeps growth, cash, clues and unhealed HP at station entrance")
	for wave in [3, 6]:
		data.segment_wave = wave
		data.segment_advance = 50
		_expect(fresh.resume_checkpoint(data) and fresh.station.cleared == 0 and fresh.cash == 175
			and fresh.station.clear_advance == 0 and fresh.has_photo, "seven-wave saves restart the street")
	for wave in [-1, 1, 2.5, 7, 9, "3"]:
		data.segment_wave = wave
		_expect(not Combat.valid_checkpoint(data), "reject invalid segment %s" % wave)
	data = game.checkpoint_data()
	for wave in [1, 4, 7, 10, 12]:
		data.segment_wave = wave
		_expect(not Combat.valid_checkpoint(data), "only settled segment boundaries are valid")
	data.segment_wave = 9
	data.luggage = 8
	_expect(not Combat.valid_checkpoint(data), "invalid bag mask")
	data.luggage = 0
	for layout in ["unknown", null, 1, [], {}]:
		data.street_layout = layout
		_expect(not Combat.valid_checkpoint(data), "unknown or malformed layout cannot resume a segment")
	for stop: int in Combat.Station.DISTRICT_STOPS:
		data = game.checkpoint_data()
		data.street_layout = Combat.Station.layout_id(stop)
		_expect(not Combat.valid_checkpoint(data), "district layout cannot load at the station")
	data = game.checkpoint_data()
	data.street_layout = "taichung-12"
	data.erase("street_cleared")
	data.segment_wave = 6
	_expect(fresh.resume_checkpoint(data) and fresh.station.cleared == 6, "keep existing station segment")
	for stage in [1, 4, 28]:
		data = _street(stage).checkpoint_data()
		data.street_layout = "taichung-12"
		data.erase("street_cleared")
		data.progress.merge({"hp": 23, "max_hp": 115, "attack_bonus": 3, "has_photo": true}, true)
		_expect(fresh.resume_checkpoint(data) and fresh.stage == stage and fresh.station.cleared == 0
			and fresh.hero.hp == 23 and fresh.hero.max_hp == 115 and fresh.attack_bonus == 3
			and fresh.cash == 500 and fresh.has_photo, "old street %d keeps progress at entrance" % stage)
		data.segment_wave = 3
		_expect(not Combat.valid_checkpoint(data), "do not apply station segments to old street %d" % stage)
		data = _street(stage).checkpoint_data()
		data.street_cleared = true
		_expect(not Combat.valid_checkpoint(data), "cannot resume a cleared exit at wave one")
		data.street_cleared = false
		data.segment_wave = 6
		_expect(not Combat.valid_checkpoint(data), "cannot lose the elite advance after wave six")
		data.segment_advance = 50
		data.luggage = 1
		_expect(not Combat.valid_checkpoint(data), "luggage belongs to the station only")
	return true


func _legacy_bridge() -> bool:
	var game := _enter_after(16)
	game.buy(3)
	_advance(game)
	for unversioned in [false, true]:
		var data := game.checkpoint_data()
		if unversioned:
			for key in ["street_layout", "street_cleared", "segment_wave", "segment_advance", "luggage"]:
				data.erase(key)
		data.street_assisted = true
		data.used_assistance = true
		for ticket in [false, true]:
			for photo in [false, true]:
				data.progress.has_ticket = ticket
				data.progress.has_photo = photo
				var fresh := Combat.new()
				_expect(fresh.resume_checkpoint(data) and fresh.stage == Combat.Route.BRIDGE_STAGE,
					"legacy bridge keeps the saved location")
				if not (ticket and photo):
					_expect(fresh.state == "fight" and fresh.station.cleared == 0 and fresh.is_assisted(),
						"without both ticket and photo the bridge remains playable")
					continue
				_expect(fresh.state == "clear" and fresh.enemies.is_empty() and not fresh.station.active
					and not fresh.is_assisted() and fresh.used_assistance and fresh.hero.pos.x > 70.0
					and fresh.hero.pos.x < 1210.0, "resume a visible, peaceful bridge without local aid")
				for frame in 240:
					fresh.step(DT, Vector2.RIGHT, false, false, false)
					if fresh.stage != Combat.Route.BRIDGE_STAGE:
						break
				_expect(fresh.stage == 18 and fresh.has_photo and fresh.has_ticket and fresh.hero.hp == 80
					and fresh.supply_damage_scale == 0.8 and fresh.cash == game.cash,
					"walk out without fighting again or adjusting legacy resources")
		data.checkpoint_stage = 2
		_expect(not Combat.new().resume_checkpoint(data), "a bridge photo cannot bypass shop validation")
	return true


func _luggage() -> bool:
	var game := Combat.new()
	game.started = true
	for i in Combat.LUGGAGE.size():
		_clear_until(game, i)
		game.hero.pos = Combat.LUGGAGE[i]
		var previous := game.cash
		game.step(DT, Vector2.ZERO, false, false, false)
		game.step(DT, Vector2.ZERO, false, false, false)
		_expect(game.cash == previous + (60 if i == 2 else 0), "three different bags give one bonus")
	_expect(_resume(game).cash == 0, "before wave three the bonus is provisional")
	game.state = "lost"
	game.retry_checkpoint()
	_expect(game.cash == 0 and game.remaining_luggage().size() == 3, "retry rolls back provisional bonus")
	return true


func _passage() -> bool:
	var game := Combat.new()
	_clear_until(game, 12)
	var next := _resume(game)
	_expect(game.state == "clear" and next.stage == 1 and next.station.cleared == 0
		and next.cash == 390 and next.hero.hp == game.hero.hp, "wave twelve settles the next stop before exit")
	return true


func _street(stage: int) -> Combat:
	if stage == 1:
		return _enter_after(0)
	var game := _enter_after(1 if stage == 4 else 4)
	_advance(game)
	if stage == 4:
		game.enemies.clear()
		game.state = "clear"
		_advance(game)
	return game


func _expanded_segments() -> bool:
	for stage in [1, 4, 28]:
		var game := _street(stage)
		game.hero.hp = 10
		for boundary in [3, 6, 9]:
			if boundary == 6:
				for attempt in 2:
					_clear_until(game, 5)
					_expect(game.cash == 690, "wave five pays the $50 elite advance once")
					game.state = "lost"
					game.retry_checkpoint()
					_expect(game.station.cleared == 3 and game.cash == 600 and game.hero.hp == 70,
						"losing before wave six rolls back the advance")
					game = _resume(game)
			_clear_until(game, boundary)
			game = _resume(game)
			var wallet: int = {3: 600, 6: 710, 9: 770}[boundary]
			var hp: int = {3: 15, 6: 20, 9: 25}[boundary]
			_expect(game.station.cleared == boundary and game.cash == wallet and game.hero.hp == hp,
				"stage %d resumes after wave %d with settled cash and HP" % [stage, boundary])
			game.step(DT, Vector2.RIGHT, false, false, false)
			game.state = "lost"
			game.retry_checkpoint()
			_expect(game.station.cleared == boundary and game.cash == wallet and game.hero.hp == 70,
				"stage %d retry at wave %d retains only settled earnings" % [stage, boundary + 1])
			game = _resume(game)
			_expect(game.hero.hp == hp, "retry healing is temporary")
		var assisted := _resume(game)
		assisted.step(DT, Vector2.RIGHT, false, false, false)
		assisted.state = "lost"
		_expect(assisted.can_accept_street_assistance(), "retries unlock aid in street %d" % stage)
		assisted.retry_checkpoint(true)
		_expect(assisted.hero.hp == 100 and assisted.station.cleared == 9, "aid starts at wave ten")
		assisted = _resume(assisted)
		_expect(assisted.is_assisted() and assisted.hero.hp == 25, "aid survives without retry healing")
		_clear_until(game, 12)
		_expect(game.cash == 890 and game.hero.hp == 35, "stage %d pays $390 and heals 25 HP" % stage)
	return true


func _museum_passage() -> bool:
	var game := _enter_after(4)
	game.buy(3)
	game.buy(4)
	_advance(game)
	for boundary in [3, 6, 9]:
		_clear_until(game, boundary)
		game = _resume(game)
		_expect(game.supply_damage_scale == 0.8 and game.supply_attack_scale == 1.2,
			"park supplies last through wave %d" % boundary)
	_clear_until(game, 12)
	game = _resume(game)
	_expect(game.stage == 6 and game.museum != null and game.cash == 560
		and game.supply_damage_scale == 1.0 and game.supply_attack_scale == 1.0,
		"museum starts with plaza earnings and consumed supplies")
	game.state = "lost"
	game.retry_boss()
	_expect(game.stage == 6 and game.museum != null and game.cash == 560, "C retries only the museum")
	game.state = "lost"
	game.retry_checkpoint()
	game = _resume(game)
	_expect(game.stage == 5 and game.cash == 500 and game.state == "rest", "B restores pre-purchase park wallet")
	_advance(game)
	_expect(game.stage == 28 and game.station.cleared == 0, "leaving park repeats the plaza")
	return true
