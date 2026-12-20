extends SceneTree

const Station = preload("res://station.gd")
# Segment boundaries, crowd cap, guaranteed earnings, elite wave, fixture and support count.
const STOPS := {
	7: [[0, 3, 6, 9], 6, 455, 5, "vending", 1],
	10: [[0, 3, 6, 10], 6, 533, 9, "cone", 0],
	13: [[0, 3, 7, 11], 7, 533, 10, "scooter", 0],
	16: [[0, 3, 7, 11], 7, 533, 10, "hydrant", 1],
	19: [[0, 4, 8, 12], 8, 611, 15, "sign", 0],
	22: [[0, 4, 8, 12], 8, 611, 13, "bin", 2],
	29: [[0, 4, 8, 12], 8, 546, 11, "cardboard", 0],
	25: [[0, 4, 8, 12], 8, 611, 11, "crate", 0],
}

var failed := 0


func _initialize() -> void:
	_expect(Station.known_layout("taichung-12") and Station.known_layout("old-city-12")
		and not Station.known_layout("district-7-99"), "only recognized layouts may load")
	for stop: int in [0, 1, 4, 28]:
		_expect(Station.segment_starts(stop) == [0, 3, 6, 9] and Station.layout_id(stop) == "old-city-12",
			"chapter one retains its checkpoints at %d" % stop)
		for cleared: int in [0, 3, 6, 9]:
			var advanced := cleared >= (9 if stop == 0 else 6)
			_expect(Station.segment_advance_at(stop, cleared) == (50 if advanced else 0),
				"chapter one advance at %d after %d" % [stop, cleared])
	_expect(Station.DISTRICT_STOPS == STOPS.keys(), "all eight districts in travel order")
	for stop: int in STOPS:
		var signs: Array = Station.SEGMENT_NAMES[stop]
		_expect(signs.size() == 4, "four district signs at stop %d" % stop)
		for sign_text: String in signs:
			_expect(sign_text.length() in range(2, 7), "short street sign at %d" % stop)
		var layout := "district-%d-%d" % [stop, STOPS[stop][0][3] + 3]
		if not Station.is_district(stop):
			_expect(false, "district %d must be active" % stop)
			continue
		_expect(Station.has_segments(stop), "district %d has four sections" % stop)
		_expect(Station.layout_id(stop) == layout and Station.known_layout(layout), "version %s" % layout)
		_test_street(stop)
		_test_local_encounters(Station.new(stop))
		for roll in 16:
			_test_arrivals(Station.new(stop, roll))
	print("District routes: %d active, %d failed" % [Station.DISTRICT_STOPS.size(), failed])
	quit(1 if failed else 0)


func _test_street(stop: int) -> void:
	var station := Station.new(stop)
	var starts: Array = STOPS[stop][0]
	var count: int = starts.back() + 3
	_expect(Station.segment_starts(stop) == starts and station.waves.size() == count,
		"four sections at %d" % stop)
	_expect(station.enemy_limit == STOPS[stop][1] and station.attack_limit == 1,
		"crowd and attack slots are separate at %d" % stop)
	_expect(station.exit_x == Station.START_X + 12800 + (count - 12) * 1100,
		"street length at %d" % stop)
	var money := 0
	var surfaces := {}
	var section := 0
	var previous_left := Station.START_X
	for i in count:
		var wave: Dictionary = station.waves[i]
		var at: float = wave.at
		var label := "%d wave %d" % [stop, i + 1]
		var boundary := i > 0 and i in starts
		if boundary:
			_expect(surfaces.size() >= 2, "varied surfaces before %s" % label)
			surfaces.clear()
			section += 1
			station.segment_wave = i
			var retry := Station.new(stop)
			var advance := Station.segment_advance_at(stop, i)
			retry.resume_segment(i, advance)
			retry.cleared += 1
			retry.restart()
			_expect(retry.cleared == i and retry.clear_advance == advance and retry.hero_left() == station.waves[i - 1].at,
				"resume and retry from the same section at %s" % label)
		_expect(Station.is_segment_start(stop, i) == boundary and Station.segment_index(stop, i) == section,
			"checkpoint and HUD agree at %s" % label)
		_expect(Station.segment_advance_at(stop, i) == (50 if stop == 29 and i >= 12 else 0),
			"correct advance at %s" % label)
		_expect(wave.surface in ["asphalt", "tile", "tunnel"] and wave.landmark != "", "route at %s" % label)
		surfaces[wave.surface] = true
		_expect(not station.arrive(at - 1) and station.hero_left() == previous_left, "can turn back before %s" % label)
		var left := Station.camera_target(at, station.world_right) + 120.0
		_expect(station.arrive(at, left) and station.arena_locked == (i >= count - 2), "trigger and lock at %s" % label)
		if boundary:
			previous_left = station.waves[i - 1].at
			_expect(station.hero_left() == previous_left, "close previous section at %s" % label)
		if i == count - 2:
			_expect(station.rear_from_left(at) and not station.rear_from_left(station.hero_left()),
				"rear has space and must switch sides at the left wall at %s" % label)
		if i < count - 1:
			_expect(station.forward_limit() < station.waves[i + 1].at, "must walk to next wave after %s" % label)
		_expect(station.midnight == (stop == 7 and i == 9), "midnight at %s" % label)
		_expect((station.coach_x > 0) == (stop == 13 and i == 9), "coach at %s" % label)
		station.clear_wave()
		station.tick(0.5, at, at)
		money += Station.wave_cash(stop, i + 1)
	_expect(surfaces.size() >= 2 and Station.segment_index(stop, count) == 3 and not Station.is_segment_start(stop, count),
		"last section at %d" % stop)
	_expect(money + 50 + (70 if stop == 29 else 120) == STOPS[stop][2], "guaranteed income at %d" % stop)
	_expect(station.forward_limit() == station.exit_x, "open exit at %d" % stop)


func _test_local_encounters(station: Station) -> void:
	var waves := station.waves
	match station.stage:
		7:
			_expect(waves[4].foes[0][2] == Station.ELITE_KIND and waves[9].foes[0][5] == "queen"
				and waves[9].foes[1][5] == "mannequin", "the loader precedes the midnight duo")
		10:
			_expect(waves[4].foes[0][5] == "pom" and waves[8].foes[0][5] == "madam"
				and waves[8].foes[1][5] == "guard", "the guard escorts the caller")
		13:
			_expect(waves[9].coach and waves[9].foes[2][5] == "ghost_driver", "the driver waits for the coach")
		16:
			_expect(waves[9].foes[0][2] == Station.KIOSK_KIND, "registration kiosk at room zero")
		19:
			_expect(waves[1].foes[0][2] == Station.PEARL_KIND and waves.back().foes[0][2] == Station.JELLY_KIND,
				"the pearl machine and splitting guardian retain their identities")
		22:
			_expect(waves[12].foes[0][2] == Station.GUARDIAN_KIND, "library guard precedes the finale")
		29:
			_expect(waves[10].foes[0][2] == Station.PASSENGER_KIND and waves[10].cargo == "cart",
				"passenger opens the carriage wave with a loaded cart")
		25:
			_expect(waves[10].foes[0][2] == Station.SON_KIND, "the flying kick precedes the final checkpoint")


func _test_arrivals(station: Station) -> void:
	var stop := station.stage
	var count := station.waves.size()
	var elites := []
	for i in count:
		var wave: Dictionary = station.waves[i]
		var label := "%d wave %d" % [stop, i + 1]
		var total: int = wave.foes.size() + int(wave.has("rear"))
		_expect(total <= station.enemy_limit and (i != 0 or total == 1), "opening and crowd cap at %s" % label)
		if i == count - 2:
			_expect(total == station.enemy_limit and wave.has("rear"), "full melee with rear at %s" % label)
		if i == count - 1:
			_expect(total == 1 + STOPS[stop][5], "bounded guardian support at %s" % label)
			if total > 1:
				_expect(wave.delays.size() == total - 1 and wave.delays[0] > Station.ELITE_ENTRY,
					"support waits until after the guardian entry at %s" % label)
		if i in [1, 7]:
			_expect(wave.get("fixture") == STOPS[stop][4] and not wave.has("cargo"), "exclusive fixture at %s" % label)
		else:
			_expect(not wave.has("fixture"), "no extra fixtures at %s" % label)
		_expect(wave.get("guardian", false) == (i == count - 1), "only the finale is a guardian encounter at %s" % label)
		for j in wave.foes.size():
			var spawn: Array = wave.foes[j]
			if spawn[4]:
				elites.append(i + 1)
			_expect((spawn.size() > 6 and spawn[6]) == (i == count - 1 and j == 0), "one guardian at %s" % label)
			var minimum := 600 if spawn[3] in ["pearl", "loader"] else 350
			_expect(spawn[0].x >= wave.at + minimum and spawn[0].x <= wave.at + 690,
				"front within camera and clear of hero at %s" % label)
	_expect(elites == [STOPS[stop][3]], "one elite at %d" % stop)


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failed += 1
		push_error(message)
