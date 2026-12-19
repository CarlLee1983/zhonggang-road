extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0
const Records = preload("res://run_records.gd")
const GUARDIANS := ["百貨保全隊長", "精品櫃王", "末班車長", "暴走護理長", "雞腳凍大王", "社團總召", "失控購物狂", "碼頭工頭"]
var failures := 0


func _initialize() -> void:
	var entries := Records.JOURNAL.keys()
	_expect(entries.size() == 24, "three pages of eight discoveries")
	_expect(entries.slice(16) == GUARDIANS, "last page lists guardians in route order")
	var titles := []
	for stage in Station.DISTRICT_STOPS:
		var title := _return_item(stage, false)
		_expect(title not in titles and title in entries.slice(8, 16), "unique errand %d" % stage)
		titles.append(title)
		_expect(_return_item(stage, true) == title, "late pickup still pays %d" % stage)
		_skip(stage)
	if titles.size() == 8:
		_expect(titles == entries.slice(8, 16), "errands follow route order")
	print("District journal failures: ", failures)
	quit(int(failures > 0))


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _street(stage: int) -> Combat:
	var game := Combat.new()
	game.started = true
	game.stage = stage
	game.station = Station.new(stage)
	var street := game.station
	var a: int = Station.segment_starts(stage)[1]
	street.segment_wave = a
	street.segment_left = street.waves[a - 1].at
	street.cleared = a + 1
	game.hero.pos = Vector2(street.waves[a].at + 300, 600)
	game.step(FRAME, Vector2.ZERO, false, false, false)
	return game


func _return_item(stage: int, late: bool) -> String:
	var game := _street(stage)
	var street := game.station
	var event := game.street_events
	var cash := game.cash
	var b: int = Station.segment_starts(stage)[2]
	if late:
		street.cleared = b - 1
		game.hero.pos.x = street.waves[b - 1].at - 40
		game.step(FRAME, Vector2.ZERO, false, false, false)
		_expect(event.hint.contains("左"), "guide back to missed item")
	var item := event.pickup
	_expect(item != Vector2.ZERO and item.x > street.segment_left and item.x < street.waves[street.cleared].at,
		"side lane accessible before next wave")
	game.hero.pos = item
	event.tick(FRAME, street, game.hero, [], Vector2.ZERO, false)
	_expect(event.pickup == item and event.discovery == "", "no pickup while busy")
	game.hero.pose = "hurt"
	event.tick(FRAME, street, game.hero, [], Vector2.ZERO)
	_expect(event.pickup == item and event.discovery == "", "no pickup when hurt")
	game.hero.pose = "walk"
	game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(event.pickup == Vector2.ZERO and event.hint != "" and game.cash == cash, "carry without payment")
	street.cleared = b - 1
	game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(event.destination.x >= street.segment_left and event.destination.x < item.x and event.recipient_frame == 1,
		"recipient reachable on return")
	game.hero.pos = event.destination
	event.tick(FRAME, street, game.hero, [], Vector2.ZERO, false)
	_expect(not event.rewarded and event.discovery == "", "no handoff while busy")
	game.hero.height = 10
	event.tick(FRAME, street, game.hero, [], Vector2.ZERO)
	_expect(not event.rewarded and event.discovery == "", "no handoff midair")
	game.hero.height = 0
	game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(event.rewarded and event.recipient_frame == 2 and game.cash == cash + 30, "handoff pays once")
	for frame in 50:
		game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(not event.rewarded and event.recipient_frame == 3 and game.cash == cash + 30, "thanks without repeat")
	_expect(not game.has_ticket and not game.has_manifest and not game.has_warehouse_badge, "no story items")
	return event.discovery


func _skip(stage: int) -> void:
	var game := _street(stage)
	var street := game.station
	var event := game.street_events
	var cash := game.cash
	var b: int = Station.segment_starts(stage)[2]
	street.cleared = b - 1
	game.hero.pos.x = street.waves[b - 1].at
	game.step(FRAME, Vector2.ZERO, false, false, false)
	_expect(street.active and event.pickup == Vector2.ZERO and event.destination == Vector2.ZERO,
		"last fight closes errand")
	street.active = false
	street.cleared = b
	event.tick(FRAME, street, game.hero, [], Vector2.ZERO)
	_expect(game.cash == cash and event.discovery == "" and event.pickup == Vector2.ZERO and event.hint == "",
		"no late errand at checkpoint")
