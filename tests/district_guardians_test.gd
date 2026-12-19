extends SceneTree

const Guardians = preload("res://district_guardians.gd")
var failed := 0


func _initialize() -> void:
	_test_choices()
	_test_actions()
	_test_combos()
	_test_roster()
	print("District guardian failures: ", failed)
	quit(1 if failed else 0)


func _test_choices() -> void:
	var state := {"hp": 100, "max_hp": 100, "allies": 0, "pending": 1, "healed": false, "last": "", "chain": 0}
	for stage in [7, 22]:
		var call := "captain_radio" if stage == 7 else "club_command"
		var attack := "captain_guard" if stage == 7 else "club_rush"
		state.last = attack
		state.pending = 1
		_expect(Guardians.choose_move(stage, state) == call, "Call queued allies")
		state.pending = 0
		_expect(Guardians.choose_move(stage, state) == attack, "Fight alone when allies are gone")
		state.allies = 1
		_expect(Guardians.choose_move(stage, state) == call, "Command living allies")
		state.last = call
		_expect(Guardians.choose_move(stage, state) == attack, "Do not keep calling")
		state.allies = 0

	state.last = ""
	for move in ["jelly_frost", "jelly_slide", "jelly_jump", "slap_left", "slap_right", "jelly_frost"]:
		_expect(Guardians.choose_move(19, state) == move, "Keep the jelly king's jump and slaps")
		state.last = move
	_expect(Guardians.choose_move(16, state) == "nurse_whistle", "Do not heal at full HP")
	state.hp -= 1
	_expect(Guardians.choose_move(16, state) == "nurse_heal", "Heal after taking damage")
	state.healed = true
	_expect(Guardians.choose_move(16, state) == "nurse_whistle", "Only one successful heal")
	_expect(Guardians.choose_move(4, state) == "", "Do not take over night market attacks")


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error(label)


func _test_actions() -> void:
	var state := {"hp": 50, "max_hp": 100, "last": "captain_guard", "healed": false, "chain": 0}
	var hit := {"front": true, "charged": false}
	_expect(Guardians.blocks(state, hit), "Captain blocks a frontal punch")
	hit.charged = true
	_expect(not Guardians.blocks(state, hit), "Charged punches break the guard")
	hit.charged = false
	hit.front = false
	_expect(not Guardians.blocks(state, hit), "Attack from behind")
	state.last = "captain_radio"
	hit.front = true
	_expect(not Guardians.blocks(state, hit), "No guard while calling")
	for move in ["captain_radio", "nurse_whistle", "club_command"]:
		var call := Guardians.resolve(move, state)
		_expect(call.get("count") == (2 if move == "club_command" else 1), "Bound the call: " + move)
	state.hp = 99
	_expect(Guardians.resolve("nurse_heal", state).get("amount") == 1, "Cap healing at max HP")
	state.healed = true
	_expect(Guardians.resolve("nurse_heal", state).get("amount") == 0, "Reject a repeated heal")


func _test_combos() -> void:
	var state := {"hp": 50, "max_hp": 100, "chain": 0}
	for move in ["captain_guard", "boutique_kicks", "coach_cases", "nurse_whistle",
			"jelly_slide", "club_rush", "shop_cart", "dock_crate"]:
		state.hp = 50
		state.chain = 0
		var normal := Guardians.resolve(move, state)
		state.hp = 49
		var low := Guardians.resolve(move, state)
		if move in ["boutique_kicks", "coach_cases", "shop_cart"]:
			_expect(normal.get("follow") == move, "Two hits even at half HP: " + move)
			_expect(normal.get("warn") != low.get("warn"), "Timing changes below half: " + move)
		else:
			_expect(not normal.has("follow"), "No early combo at exactly half: " + move)
		var follow: String = "dock_hook" if move == "dock_crate" else move
		_expect(low.get("follow") == follow and low.get("warn", 0.0) >= 0.4, "Readable follow-up: " + move)
		state.chain = 1
		var end := Guardians.resolve(follow, state)
		_expect(not end.has("follow") and end.get("action") != "call", "Stop after one follow-up: " + move)


func _test_roster() -> void:
	var roster := {
		7: ["百貨保全隊長", "captain_guard", "strike", "captain_radio", "call"],
		10: ["精品櫃王", "boutique_kicks", "strike", "boutique_mirror", "mirror"],
		13: ["末班車長", "coach_dash", "rush", "coach_cases", "strike"],
		16: ["暴走護理長", "nurse_heal", "heal", "nurse_whistle", "call"],
		19: ["雞腳凍大王", "jelly_frost", "projectile", "jelly_slide", "rush"],
		22: ["社團總召", "club_command", "call", "club_rush", "rush"],
		29: ["失控購物狂", "shop_cart", "rush", "shop_gift", "projectile"],
		25: ["碼頭工頭", "dock_crate", "strike", "dock_hook", "strike"],
	}
	var state := {"hp": 50, "max_hp": 100, "healed": false, "chain": 0, "allies": 1, "last": ""}
	for stage in roster:
		var entry: Array = roster[stage]
		_expect(Guardians.title(stage) == entry[0] and Guardians.line(stage) != "", entry[0])
		state.last = ""
		state.healed = false
		for index in [1, 3]:
			var move: String = entry[index]
			_expect(Guardians.choose_move(stage, state) == move, "Choose " + move)
			_expect(Guardians.second(move) == (index == 3) and Guardians.hint(move) != "", "Show " + move)
			var action: String = entry[index + 1]
			_expect(Guardians.resolve(move, state).get("action") == action, "Resolve " + move)
			var attack := Guardians.attack(move)
			_expect(attack.get("warn", 0.0) >= 0.65 and attack.get("rest", 0.0) > 0.0, "Tell and recovery: " + move)
			if action == "rush":
				_expect(attack.get("rush", 0.0) * attack.get("duration", 0.0) >= attack.get("trigger", INF), "Rush reaches target: " + move)
			if action == "strike" or move == "nurse_whistle":
				_expect(attack.get("reach", 0.0) >= attack.get("trigger", INF) and attack.get("damage", 0) > 0, "Threaten at trigger: " + move)
			state.last = move
			state.healed = move == "nurse_heal"
	_expect(Guardians.attack("cart").is_empty() and Guardians.resolve("cart", state).is_empty(), "Leave old cart alone")
