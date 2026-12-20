extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const Route = preload("res://route.gd")
const FRAME := 1.0 / 60.0
const STREETS := [7, 10, 13, 16, 19, 22, 29, 25]
var failures := 0


func _initialize() -> void:
	if Station.DISTRICT_STOPS != STREETS:
		printerr("District progress tests require all eight stops in travel order.")
		quit(1)
		return
	for stop: int in STREETS:
		_legacy(stop)
		_layout(stop)
		_street(stop)
	print("District checkpoints: %d enabled, %d failures" % [Station.DISTRICT_STOPS.size(), failures])
	quit(int(failures > 0))


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _enter(stop: int) -> Combat:
	# Arrive through the previous shop, so the fallback is a real shop snapshot.
	var game := Combat.new()
	var index := Route.ORDER.find(stop) - 1
	while Route.STOPS[Route.ORDER[index]].type != "rest":
		index -= 1
	game.station = null
	game.cash = 500
	game.hero.max_hp = 115
	game.has_movie = true
	for destination in [Route.ORDER[index], stop]:
		game.stage = Route.ORDER[Route.ORDER.find(destination) - 1]
		game.state = "clear"
		game.hero.pos.x = Combat.EXIT_X
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	game.cash = 610
	game.hero.hp = 11
	game.energy = 6
	game.attack_bonus = 3
	return game


func _legacy(stop: int) -> void:
	for layout in ["", "taichung-12", "old-city-12"]:
		var data := _enter(stop).checkpoint_data()
		if layout.is_empty():
			for key in ["street_layout", "segment_wave", "segment_advance", "luggage"]:
				data.erase(key)
		else:
			data.street_layout = layout
		if layout != "old-city-12":
			data.erase("street_cleared")
		var fresh := Combat.new()
		_expect(fresh.resume_checkpoint(data) and fresh.stage == stop and fresh.station.cleared == 0
			and fresh.hero.hp == 11 and fresh.hero.max_hp == 115 and fresh.energy == 6
			and fresh.cash == 610 and fresh.attack_bonus == 3 and fresh.has_movie,
			"%s entrance retains original resources at %d" % [layout, stop])
		_expect(fresh.checkpoint_data().street_layout == Station.layout_id(stop), "save current street layout")
		data.segment_wave = 3
		_expect(not Combat.valid_checkpoint(data), "old layout cannot skip waves at %d" % stop)


func _layout(stop: int) -> void:
	var data := _enter(stop).checkpoint_data()
	for wave: int in Station.segment_starts(stop):
		var advance := 50 if stop == 29 and wave == 12 else 0
		data.segment_wave = wave
		data.segment_advance = advance
		var item: String = {13: "has_ticket", 29: "has_manifest", 25: "has_warehouse_badge"}.get(stop, "")
		if not item.is_empty() and wave == (11 if stop == 13 else 12):
			_expect(not Combat.valid_checkpoint(data), "cannot skip the only %s encounter" % item)
			data.progress[item] = true
		_expect(Combat.valid_checkpoint(data), "valid segment at %d after wave %d" % [stop, wave])
		data.segment_advance = 50 - advance
		_expect(not Combat.valid_checkpoint(data), "wrong advance at %d after wave %d" % [stop, wave])
		data.segment_advance = advance
		data.segment_wave = wave + 1
		_expect(not Combat.valid_checkpoint(data), "only segment starts are resumable")
		data.segment_wave = wave
		for other: int in STREETS:
			if other == stop:
				continue
			data.street_layout = Station.layout_id(other)
			_expect(not Combat.valid_checkpoint(data), "reject district %d layout at %d" % [other, stop])
		data.street_layout = Station.layout_id(stop)


func _clear_wave(game: Combat) -> bool:
	var street := game.station
	var wave := street.cleared
	# Keep the real elite KO, reinforcements and clue sequences, skip ordinary fights.
	for frame in 1200:
		game.hero.pos = Vector2(street.waves[wave].at, 600)
		game.hero.invuln = 1.0
		var kick := false
		for enemy in game.enemies.duplicate():
			if not enemy.elite:
				game.enemies.erase(enemy)
			elif enemy.hp > 0:
				enemy.hp = 1
				enemy.pos = game.hero.pos + Vector2(75, 0)
				kick = true
		game.step(FRAME, Vector2.ZERO, false, kick, false)
		if street.cleared > wave:
			return true
	_expect(false, "timed out at %d wave %d" % [game.stage, wave + 1])
	return false


func _street(stop: int) -> void:
	var game := _enter(stop)
	var starts := Station.segment_starts(stop)
	_retry(game.checkpoint_data())
	var earnings: int = {7: 455, 10: 533, 13: 533, 16: 533, 19: 611, 22: 611, 29: 546, 25: 611}[stop]
	for wave in range(1, game.station.waves.size() + 1):
		if not _clear_wave(game):
			return
		var label := "%d after wave %d" % [stop, wave]
		_expect(game.has_ticket == (stop == 13 and wave >= 10)
			and game.has_manifest == (stop == 29 and wave >= 11)
			and game.has_warehouse_badge == (stop == 25 and wave >= 11), "story timing at " + label)
		var street := game.station
		_expect(street.port_pos == Vector2.ZERO and street.carriage == Vector2.ZERO
			and street.phone_pos == Vector2.ZERO and street.coach_time < 0.0 and street.ticket_time == 0.0,
			"story actors leave at " + label)
		var data := game.checkpoint_data()
		if wave in starts:
			_retry(data)
			if wave == starts[1]:
				_errand(data, starts[2])
			var fresh := Combat.new()
			_expect(fresh.resume_checkpoint(data) and fresh.cash == game.cash and fresh.has_movie
				and fresh.has_ticket == game.has_ticket and fresh.has_manifest == game.has_manifest
				and fresh.has_warehouse_badge == game.has_warehouse_badge
				and fresh.hero.hp == 11 + 5 * starts.find(wave) and fresh.station.cleared == wave
				and fresh.hero.pos.x == game.station.waves[wave - 1].at, "settled resources at " + label)
			if stop == 29 and wave == 12:
				_outlet_replay(fresh)
			if stop == 19 and wave == 12:
				_jelly_pickup(fresh)
		elif wave < starts[3]:
			_expect(not data.progress.has_ticket and not data.progress.has_manifest
				and not data.progress.has_warehouse_badge, "pending clues roll back at " + label)
	_expect(game.state == "clear" and game.cash == 610 + earnings and game.hero.hp == 36,
		"street %d clears with $%d and 25 HP" % [stop, earnings])
	var projected := game.checkpoint_data()
	var next := Combat.new()
	_expect(next.resume_checkpoint(projected) and next.stage == Route.next_stage(stop)
		and next.hero.hp == (36 if stop == 29 else 81) and next.cash == 610 + earnings
		and next.has_movie, "clear commits next stop %d" % stop)
	if stop == 29:
		_expect(next.station != null and next.station.attempt == 1 and next.has_manifest
			and next.checkpoint_stage == 23 and projected.checkpoint.cash == 500, "port entrance and last shop")
	else:
		_expect(next.state == "rest" and next.checkpoint_stage == next.stage
			and projected.progress == projected.checkpoint, "new pre-purchase snapshot")
	_cross(game, projected)


func _outlet_replay(game: Combat) -> void:
	_expect(game.has_manifest and game.station.clear_advance == 50, "wave twelve banks the manifest and advance")
	if not _clear_wave(game) or not _clear_wave(game):
		return
	var before := game.cash
	if not _clear_wave(game):
		return
	var port := Combat.new()
	_expect(game.cash == before + 18 + 70 and port.resume_checkpoint(game.checkpoint_data())
		and port.stage == 25 and port.has_manifest and port.cash == game.cash,
		"replayed finale transfers manifest with only the remaining $70 clear bonus")


func _jelly_pickup(game: Combat) -> void:
	if not _clear_wave(game) or not _clear_wave(game):
		return
	game.hero.max_hp = 100
	game.hero.hp = 65
	if not _clear_wave(game):
		return
	var before := game.checkpoint_data()
	_expect(before.stage == 20 and before.progress.hp == 75 and before.checkpoint.hp == 75,
		"the first rest save precedes the jelly pickup")
	game.hero.pos = game.station.jelly_box
	for frame in 60:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	var after := game.checkpoint_data()
	_expect(game.hero.hp == 95 and after.progress.hp == 95 and after.checkpoint.hp == 95
		and before.progress.hp == 75 and before.checkpoint.hp == 75, "post-clear pickup refreshes both saved HP values")
	_cross(game, after)


func _cross(game: Combat, projected: Dictionary) -> void:
	var stop := game.stage
	for frame in 240:
		if game.stage != stop:
			break
		game.hero.pos.x = game.station.exit_x
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.stage != stop and game.checkpoint_data() == projected, "live exit matches projected %d" % stop)


func _retry(data: Dictionary) -> void:
	var game := Combat.new()
	if not game.resume_checkpoint(data):
		_expect(false, "valid checkpoint before retry")
		return
	for loss in 3:
		game.step(FRAME, Vector2.ZERO, false, false, false)
		game.cash += 120
		game.hero.hp = 0
		game.energy = 0
		game.state = "lost"
		_expect(game.can_accept_street_assistance() == (loss == 2), "aid requires three losses")
		game.retry_checkpoint(loss == 2)
		_expect(game.station.cleared == data.segment_wave and game.hero.hp == (115 if loss == 2 else 81)
			and game.cash == data.progress.cash and game.energy == data.progress.energy
			and game.has_movie and game.has_ticket == data.progress.has_ticket
			and game.has_manifest == data.progress.has_manifest and game.has_warehouse_badge == data.progress.has_warehouse_badge,
			"retry restores settled resources at %d after %d" % [data.stage, data.segment_wave])
		game.resume_checkpoint(game.checkpoint_data())
		_expect(game.hero.hp == data.progress.hp and game.is_assisted() == (loss == 2)
			and game.station.attempt == loss + 2, "retry healing cannot be banked")


func _errand(entry: Dictionary, boundary: int) -> void:
	var game := Combat.new()
	if not game.resume_checkpoint(entry):
		_expect(false, "resume before errand")
		return
	for attempt in 2:
		while game.station.cleared < boundary - 1:
			if not _clear_wave(game):
				return
		var event := game.street_events
		var cash := game.cash
		game.hero.pos = event.pickup
		game.carrying_parcel = true
		for frame in 60:
			game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(event.pickup != Vector2.ZERO, "busy hands cannot pick up an errand")
		game.carrying_parcel = false
		game.step(FRAME, Vector2.ZERO, false, false, false)
		game.hero.pos = event.destination
		for frame in 2:
			game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(game.cash == cash + 30 and not event.discovery.is_empty(), "one errand payout")
		_expect(game.checkpoint_data().progress.cash == entry.progress.cash, "unsettled payout not banked")
		if attempt == 0:
			game.state = "lost"
			game.retry_checkpoint()
			_expect(game.cash == entry.progress.cash and game.street_events.discovery.is_empty(),
				"loss restores second segment without the reward")
	var rewarded := game.cash
	if _clear_wave(game):
		_expect(game.resume_checkpoint(game.checkpoint_data()) and game.station.cleared == boundary
			and game.cash == rewarded + Station.wave_cash(game.stage, boundary), "errand banked once")
		game.step(FRAME, Vector2.ZERO, false, false, false)
		game.state = "lost"
		game.retry_checkpoint()
		_expect(game.cash == rewarded + Station.wave_cash(game.stage, boundary), "retry keeps settled errand")
