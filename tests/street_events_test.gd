extends SceneTree

const Combat = preload("res://combat.gd")
const Station = preload("res://station.gd")
const FRAME := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	_healing_basket()
	_basket_threshold(100, 30)
	_basket_threshold(115, 34)
	_basket_charged_sweep()
	_plaza()
	_plaza_throw_token()
	_night()
	_clock()
	_avoid_quake()
	_last_bell()
	_performance()
	_closed_returns()
	print("Street event failures: ", failures)
	quit(int(failures > 0))


func _wave(stage: int, wave: int) -> Combat:
	var game := Combat.new()
	game.stage = stage
	game.station = Station.new(stage, 0)
	game.station.cleared = wave - 1
	game.hero.pos.x = game.station.waves[wave - 1].at
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	return game


func _tick(game: Combat, frames := 1) -> void:
	for frame in frames:
		game.step(FRAME, Vector2.ZERO, false, false, false)


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _healing_basket() -> void:
	var game := _wave(0, 1)
	game.hero.hp = 10
	var foe := game.enemies[0]
	foe.hp = 1
	foe.pos = game.hero.pos + Vector2(80, 0)
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(game.enemies_defeated == 1 and foe.hp == 0, "opening punch defeats a street foe")
	_expect(game.hero.hp == 10, "the knockout itself does not heal")
	_tick(game, 60)
	_expect(game.hero.hp == 10, "basket waits for pickup")
	for frame in 60:
		game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(game.hero.pos.x > foe.pos.x, "walk past the knockout position")
	_expect(game.hero.hp == 30, "walking over the fallen foe's basket restores 20 HP, got %d" % game.hero.hp)
	var after_pickup := game.hero.hp
	for frame in 60:
		game.step(FRAME, Vector2.LEFT, false, false, false)
	_expect(game.hero.hp == after_pickup, "walking back cannot collect the same basket twice")


func _basket_threshold(max_hp: int, threshold: int) -> void:
	var game := _wave(0, 1)
	game.hero.max_hp = max_hp
	game.hero.hp = threshold + 1
	var first := game.enemies[0]
	first.hp = 1
	first.pos = game.hero.pos + Vector2(80, 0)
	var second := Combat.Fighter.new(game.hero.pos + Vector2(400, 0), 1, 1, -1)
	game.enemies.append(second)
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(first.hp == 0 and game.healing_basket == Vector2.ZERO,
		"no basket at %d/%d HP" % [threshold + 1, max_hp])
	_tick(game, 25)
	game.hero.hp = threshold
	second.pos = game.hero.pos + Vector2(80, 0)
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(second.hp == 0 and game.healing_basket != Vector2.ZERO,
		"later KO in the same wave still drops a basket at %d/%d HP" % [threshold, max_hp])


func _basket_charged_sweep() -> void:
	var game := _wave(0, 1)
	game.hero.hp = 10
	var origin := game.hero.pos
	var first := game.enemies[0]
	first.hp = 1
	first.pos = origin + Vector2(145, 0)
	game.enemies.append(Combat.Fighter.new(origin + Vector2(285, 0), 1, 1, -1))
	var last := Combat.Fighter.new(origin + Vector2(550, 0), 1, 1, -1)
	game.enemies.append(last)
	game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
	_tick(game, 15)
	_expect(game.enemies_defeated == 2 and game.hero.pos.is_equal_approx(origin + Vector2(210, 0)),
		"charged punch sweeps two foes and finishes over the first drop")
	_expect(game.healing_basket == first.pos and game.hero.hp == 10,
		"the first basket remains visible and uncollected during its fall")
	for frame in 30:
		_tick(game)
		if game.basket_heal > 0:
			break
	_expect(game.hero.hp == 30 and game.basket_heal == 20 and game.healing_basket == Vector2.ZERO,
		"landing within reach heals once and reports the gain")
	_tick(game)
	_expect(game.basket_heal == 0, "pickup feedback lasts one step")
	_tick(game, 20)
	last.pos = game.hero.pos + Vector2(80, 0)
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(last.hp == 0 and game.healing_basket == Vector2.ZERO,
		"another low-health KO cannot replace the collected basket in this wave")
	_tick(game, 30)
	game.hero.pos.x = game.station.waves[1].at
	_tick(game)
	if game.enemies.is_empty() or game.station.cleared != 1:
		_expect(false, "second wave starts after the sweep and final punch")
		return
	var cart := game.enemies[0]
	cart.hp = 1
	cart.pos = game.hero.pos + Vector2(80, 0)
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(cart.hp == 0 and game.healing_basket != Vector2.ZERO, "next wave can drop a new basket")


func _plaza() -> void:
	var game := _wave(1, 2)
	_expect(game.cargo_pos != Vector2.ZERO and not game.cargo_is_cart, "arcade entrance has a box")
	game.hero.pos = game.cargo_pos - Vector2(60, 0)
	game.enemies[0].pos = game.cargo_pos + Vector2(125, 0)
	var controls := Combat.Controls.new()
	controls.grab_pressed = true
	game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
	_tick(game, 20)
	var events := game.street_events
	_expect(events.pickup != Vector2.ZERO, "pushing box into foe drops token")
	game.hero.pos = events.pickup
	_tick(game)
	_expect(events.pickup == Vector2.ZERO and events.destination == Vector2.ZERO, "wait for wave 3")
	game.station.active = false
	game.station.cleared = 3
	_tick(game)
	_expect(events.destination != Vector2.ZERO and events.discovery == "", "return to cabinet")
	game.hero.pos = events.destination
	_tick(game)
	_expect(events.discovery == "阿凱的最高分" and events.hint.contains("99900"), "read high score")


func _plaza_throw_token() -> void:
	var game := _wave(1, 2)
	game.hero.pos = game.cargo_pos - Vector2(70, 0)
	var foe := game.enemies[0]
	foe.pos = game.hero.pos + Vector2(55, 0)
	var controls := Combat.Controls.new()
	controls.grab_pressed = true
	game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
	_expect(game.grabbed == foe, "grab light foe beside arcade box")
	game.cargo_pos = game.hero.pos + Vector2(198, 0)
	controls.grab_pressed = true
	game.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
	_tick(game, 30)
	var events := game.street_events
	_expect(game.cargo_pos == Vector2.ZERO and events.pickup != Vector2.ZERO, "throwing foe into box also drops token")
	game.hero.pos = events.pickup
	_tick(game)
	_expect(events.pickup == Vector2.ZERO, "thrown-box token can be picked up")
	game.station.active = false
	game.station.cleared = 3
	_tick(game)
	game.hero.pos = events.destination
	_tick(game)
	_expect(events.discovery == "阿凱的最高分", "thrown-box token completes arcade discovery")

	var miss := _wave(1, 2)
	miss.cargo_pos.x = miss.station.enemy_right - 30
	miss.hero.pos.x = miss.cargo_pos.x - 60
	miss.enemies[0].pos.y = 530
	controls.grab_pressed = true
	miss.step(FRAME, Vector2.ZERO, false, false, false, -1, false, false, false, controls)
	_tick(miss, 10)
	_expect(miss.cargo_pos == Vector2.ZERO and miss.street_events.pickup == Vector2.ZERO, "wall break without target drops no token")


func _night() -> void:
	var game := _wave(4, 4)
	var events := game.street_events
	_expect(events.pickup == Vector2.ZERO and not events.calling, "ticket waits until alley clears")
	game.station.clear_wave()
	_tick(game)
	_expect(events.pickup != Vector2.ZERO and events.pickup.y > 640, "number one in side alley")
	if events.pickup == Vector2.ZERO:
		return
	game.hero.pos = events.pickup
	_tick(game)
	_expect(events.pickup == Vector2.ZERO and not events.calling and events.destination != Vector2.ZERO,
		"counter waits quietly until sixth wave clears")
	game.station.cleared = 6
	_tick(game)
	_expect(events.destination != Vector2.ZERO and events.call_number, "counter calls number one")
	var counter := events.destination
	var cash := game.cash
	game.hero.pos = counter
	_tick(game)
	_expect(events.discovery == "最後一號" and events.hint.contains("蚵仔煎") and not events.calling, "return ticket and silence call")
	_expect(events.destination == counter and not events.call_number, "serve at the same counter on return")
	_tick(game, 175)
	_expect(events.destination == counter and not events.calling and not events.call_number, "dish stays visible for three seconds")
	_tick(game, 10)
	_expect(events.destination == Vector2.ZERO and events.hint == "" and not events.calling
		and game.cash == cash and events.discovery == "最後一號", "walking near the served counter cannot restart the call or reward")
	for wave in [7, 9, 11]:
		game = _wave(4, wave)
		_expect(game.cargo_is_cart and not game.cargo_has_top, "empty cart at wave %d" % wave)


func _clock() -> void:
	var game := _wave(28, 7)
	var events := game.street_events
	_expect(events.puppet != Vector2.ZERO and events.raising, "clock raises before quake")
	_expect(game.station.projectiles.is_empty(), "no quake during windup")
	_tick(game, 60)
	_expect(events.since_bell >= 0 and not game.station.projectiles.is_empty(), "quake follows bell")
	game.hero.pos = events.puppet - Vector2(80, 0)
	game.hero.invuln = 5.0
	var cash := game.cash
	game.step(FRAME, Vector2.ZERO, true, false, false)
	_expect(events.puppet != Vector2.ZERO and events.puppet_hit and events.puppet_hurt > 0.0,
		"non-lethal hit triggers puppet hit feedback")
	_tick(game, 1)
	_expect(not events.puppet_hit, "puppet_hit resets on the following step")
	for frame in 25:
		if game.can_attack():
			break
		_tick(game, 1)
	game.step(FRAME, Vector2.ZERO, false, true, false)
	_expect(events.puppet == Vector2.ZERO and events.puppet_hit and events.puppet_broken and events.puppet_stop_pos != Vector2.ZERO
		and game.cash == cash and game.enemies_defeated == 0,
		"kick breaks clock with exit position and without bounty")
	_tick(game, 5)
	_expect(events.puppet == Vector2.ZERO and not events.puppet_broken, "clock stays broken until next encounter")


func _performance() -> void:
	var game := _wave(28, 9)
	var events := game.street_events
	_expect(not events.raising, "mummy demonstrates first")
	game.enemies.clear()
	game.station.clear_wave()
	_tick(game)
	_expect(events.destination != Vector2.ZERO, "return to safe display")
	var display := events.destination
	game.hero.pos = display
	var health := game.hero.hp
	_tick(game, 70)
	_expect(events.performance == 1 and events.discovery == "", "first ring only")
	game.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(events.performance == 0 and events.puppet == Vector2.ZERO, "a single step interrupts even within reach")
	_tick(game, 70)
	_expect(events.performance == 1, "the show restarts after stopping")
	game.hero.pos += Vector2(100, 0)
	_tick(game)
	_expect(events.performance == 0, "walking away interrupts show")
	game.hero.pos = events.destination
	var bells := 0
	for frame in 230:
		_tick(game)
		if events.bell:
			bells += 1
	_expect(bells == 3 and events.puppet == Vector2.ZERO and events.destination == display,
		"all three bells play at the display without a combat puppet")
	_expect(events.since_bell > 0.3, "the third strike advances into a bow")
	_expect(events.discovery == "整點報時" and events.performance == 3, "three bells and bow")
	_expect(game.hero.hp == health and game.station.projectiles.is_empty(), "harmless after clear")
	game.hero.pos.x = game.station.waves[9].at
	_tick(game)
	_expect(events.destination == Vector2.ZERO and events.since_bell < 0.0 and not events.bell,
		"wave ten drops the exhibit and its final bell")
	_expect(events.puppet_hp > 0 and events.performance == 0 and events.raising,
		"wave ten replaces the exhibition with a new clock at the entrance")
	_tick(game, 60)
	_expect(events.since_bell >= 0.0 and not game.station.projectiles.is_empty(), "wave ten tests jumping")
	var crowd := _wave(28, 11)
	_tick(crowd, 75)
	_expect(crowd.street_events.puppet == Vector2.ZERO and crowd.station.projectiles.is_empty(),
		"the clock stays silent in the five-enemy crowd")


func _closed_returns() -> void:
	for pair in [[1, 3], [4, 6], [28, 9]]:
		var game := Combat.new()
		game.stage = pair[0]
		game.station = Station.new(game.stage, 0)
		game.station.resume_segment(pair[1], 0)
		game.hero.pos.x = game.station.segment_left
		game.step(FRAME, Vector2.RIGHT, false, false, false)
		var events := game.street_events
		_expect(events.pickup == Vector2.ZERO and events.destination == Vector2.ZERO
			and events.hint == "" and not events.calling, "no return on resume at %d" % game.stage)
	var night := _wave(4, 6)
	night.station.clear_wave()
	_tick(night)
	_expect(night.street_events.calling, "counter calls before crossing")
	night.hero.pos.x = night.station.waves[6].at - 12
	for frame in 30:
		night.step(FRAME, Vector2.RIGHT, false, false, false)
	_expect(night.station.active and night.cargo_is_cart and night.street_events.hint.contains("按 L"),
		"walking into wave seven replaces the counter hint with the push action")
	_expect(not night.street_events.calling and night.street_events.destination == Vector2.ZERO
		and night.street_events.pickup == Vector2.ZERO, "crossing closes counter")


func _avoid_quake() -> void:
	for jump in [false, true]:
		var game := _wave(28, 7)
		for frame in 75:
			_tick(game)
			if game.street_events.bell:
				break
		_expect(game.street_events.bell, "clock rings after windup")
		game.step(FRAME, Vector2.ZERO, false, false, jump)
		_tick(game, 27)
		_expect(game.hero.hp == game.hero.max_hp - (0 if jump else 16), "jump on the bell clears the quake")


func _last_bell() -> void:
	var game := _wave(28, 12)
	var foe := game.enemies[0]
	foe.hp = 1
	game.hero.pos = foe.pos - Vector2(80, 0)
	for frame in 270:
		_tick(game)
		if game.street_events.bell:
			break
	_expect(game.street_events.puppet != Vector2.ZERO and not game.station.projectiles.is_empty(),
		"clockmaker summons an attacking puppet")
	game.hero.pos = foe.pos - Vector2(80, 0)
	game.step(FRAME, Vector2.ZERO, true, false, false, -1.0, true)
	_expect(game.state == "clear" and game.street_events.bell and game.street_events.puppet == Vector2.ZERO
		and game.street_events.puppet_stop_pos != Vector2.ZERO and not game.street_events.puppet_broken
		and game.station.projectiles.is_empty(), "defeat ends the attack, records exit pos, and plays the last bell")
	var health := game.hero.hp
	_tick(game, 45)
	_expect(not game.street_events.bell and game.hero.hp == health, "no lingering quake or bell")
