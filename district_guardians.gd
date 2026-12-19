extends RefCounted

const TITLES := {
	7: "百貨保全隊長", 10: "精品櫃王", 13: "末班車長", 16: "暴走護理長",
	19: "雞腳凍大王", 22: "社團總召", 29: "失控購物狂", 25: "碼頭工頭",
}
const LINES := {
	7: "打烊了，請走回頭路！", 10: "這雙鞋，全球限量！",
	13: "末班車，過站不停！", 16: "誰准你下床的？",
	19: "一口咬下，透心涼！", 22: "各社點名，跟我上！",
	29: "最後一件是我的！", 25: "船沒靠岸，誰都別過！",
}
const HINTS := {
	"captain_guard": "格擋反擊　蓄力拳破防", "captain_radio": "呼叫支援　留意兩側",
	"boutique_kicks": "連踢　上下換線", "boutique_mirror": "鏡像假動作　上下換線",
	"coach_dash": "高速突進　上下換線", "coach_cases": "行李連砸　退後",
	"nurse_heal": "服藥回血　上前打斷", "nurse_whistle": "吹哨召援　退後",
	"jelly_frost": "冰凍噴射　上下換線", "jelly_slide": "滑行衝撞　上下換線",
	"club_command": "陣型指揮　留意兩側", "club_rush": "集體突擊　上下換線",
	"shop_cart": "推車連撞　上下換線", "shop_gift": "禮盒飛來　上下換線",
	"dock_crate": "貨箱重砸　跳起閃避", "dock_hook": "吊鉤橫掃　退後",
}
const ATTACKS := {
	"captain_guard": {"speed": 178.0, "trigger": 106.0, "lane": 34.0, "reach": 132.0, "warn": 1.05, "rest": 1.1, "damage": 12},
	"captain_radio": {"speed": 165.0, "trigger": 310.0, "lane": 100.0, "warn": 0.85, "rest": 1.0, "damage": 0},
	"boutique_kicks": {"speed": 200.0, "trigger": 122.0, "lane": 32.0, "reach": 152.0, "warn": 0.7, "rest": 1.15, "damage": 10},
	"boutique_mirror": {"speed": 180.0, "trigger": 260.0, "lane": 32.0, "reach": 130.0, "warn": 0.95, "rest": 1.25, "damage": 14},
	"coach_dash": {"speed": 192.0, "trigger": 255.0, "lane": 25.0, "warn": 0.82, "rest": 1.35, "damage": 15, "rush": 680.0, "duration": 0.48},
	"coach_cases": {"speed": 180.0, "trigger": 112.0, "lane": 36.0, "reach": 145.0, "warn": 0.86, "rest": 1.3, "damage": 12},
	"nurse_heal": {"speed": 175.0, "trigger": 220.0, "lane": 65.0, "warn": 1.15, "rest": 1.1, "damage": 0},
	"nurse_whistle": {"speed": 194.0, "trigger": 108.0, "lane": 38.0, "reach": 134.0, "warn": 0.78, "rest": 1.15, "damage": 12},
	"jelly_frost": {"speed": 175.0, "trigger": 295.0, "lane": 22.0, "warn": 0.92, "rest": 1.15, "damage": 10},
	"jelly_slide": {"speed": 175.0, "trigger": 235.0, "lane": 25.0, "warn": 0.82, "rest": 1.3, "damage": 14, "rush": 585.0, "duration": 0.52},
	"club_command": {"speed": 182.0, "trigger": 330.0, "lane": 120.0, "warn": 0.9, "rest": 1.2, "damage": 0},
	"club_rush": {"speed": 200.0, "trigger": 232.0, "lane": 25.0, "warn": 0.8, "rest": 1.25, "damage": 13, "rush": 620.0, "duration": 0.48},
	"shop_cart": {"speed": 196.0, "trigger": 250.0, "lane": 25.0, "warn": 0.88, "rest": 1.4, "damage": 15, "rush": 625.0, "duration": 0.52},
	"shop_gift": {"speed": 180.0, "trigger": 290.0, "lane": 22.0, "warn": 0.82, "rest": 1.1, "damage": 12},
	"dock_crate": {"speed": 172.0, "trigger": 118.0, "lane": 38.0, "reach": 146.0, "warn": 0.98, "rest": 1.3, "damage": 18},
	"dock_hook": {"speed": 181.0, "trigger": 140.0, "lane": 52.0, "reach": 165.0, "warn": 0.95, "rest": 1.25, "damage": 16},
}
const ROTATIONS := {
	7: ["captain_guard", "captain_radio"],
	10: ["boutique_kicks", "boutique_mirror"],
	13: ["coach_dash", "coach_cases"],
	16: ["nurse_heal", "nurse_whistle"],
	19: ["jelly_frost", "jelly_slide", "jelly_jump", "slap_left", "slap_right"],
	22: ["club_command", "club_rush"],
	29: ["shop_cart", "shop_gift"],
	25: ["dock_crate", "dock_hook"],
}


static func choose_move(stage: int, snapshot: Dictionary) -> String:
	if not ROTATIONS.has(stage):
		return ""
	if stage == 16:
		return "nurse_heal" if snapshot.hp < snapshot.max_hp and not snapshot.healed else "nurse_whistle"
	if stage in [7, 22] and snapshot.allies == 0 and snapshot.get("pending", 0) == 0:
		return "captain_guard" if stage == 7 else "club_rush"
	var moves: Array = ROTATIONS[stage]
	return moves[(moves.find(snapshot.last) + 1) % moves.size()]


static func blocks(snapshot: Dictionary, hit: Dictionary) -> bool:
	return snapshot.last == "captain_guard" and hit.front and not hit.charged


static func resolve(move: String, snapshot: Dictionary) -> Dictionary:
	if not ATTACKS.has(move):
		return {}
	var low: bool = snapshot.hp * 2 < snapshot.max_hp
	var first: bool = snapshot.chain == 0
	match move:
		"captain_radio", "club_command":
			return {"action": "call", "count": 2 if move == "club_command" else 1}
		"boutique_mirror":
			return {"action": "mirror"}
		"nurse_heal":
			var amount := 0 if snapshot.healed else clampi(snapshot.max_hp - snapshot.hp, 0, 40)
			return {"action": "heal", "amount": amount}
		"nurse_whistle":
			if first:
				var call := {"action": "call", "count": 1}
				if low:
					call.follow = move
					call.warn = 0.6
				return call
		"jelly_frost", "shop_gift":
			return {"action": "projectile"}

	var result := {"action": "rush" if ATTACKS[move].has("rush") else "strike"}
	if not first:
		return result
	match move:
		# Leave the hero's 0.75 s immunity intact between the two hits.
		"boutique_kicks": result.warn = 0.85 if low else 0.6
		"coach_cases": result.warn = 0.6 if low else 0.82
		"shop_cart": result.warn = 0.68 if low else 0.9
		"captain_guard", "jelly_slide", "club_rush", "dock_crate":
			if low:
				result.warn = ATTACKS["dock_hook" if move == "dock_crate" else move].warn
	if result.has("warn"):
		result.follow = "dock_hook" if move == "dock_crate" else move
	return result


static func attack(move: String) -> Dictionary:
	return ATTACKS.get(move, {})


static func title(stage: int) -> String:
	return TITLES.get(stage, "")


static func line(stage: int) -> String:
	return LINES.get(stage, "")


static func second(move: String) -> bool:
	for moves: Array in ROTATIONS.values():
		if moves[1] == move:
			return true
	return false


static func hint(move: String) -> String:
	return HINTS.get(move, "")
