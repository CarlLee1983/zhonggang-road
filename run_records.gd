extends RefCounted

const JOURNAL := {
	"巷口炒麵": ["地方美食", "把敵人撞上貨箱，沿著巷口的香味找到一盤熱炒麵。"],
	"遺失的行李": ["隱藏事件", "在舊站出口、站前廣場和步道找回旅客的三件行李。"],
	"舊車站明信片": ["地標明信片", "旅客送的謝禮。紅磚鐘樓下，人潮來來去去。"],
	"白牌車阿財": ["地方敵人", "在候車亭帶著行李車衝來。先換線避開車頭。"],
	"站前搬運王": ["小頭目", "蓄力拳能打斷推車。血量低於一半後，小心回頭再撞。"],
	"阿凱的最高分": ["第一廣場", "推箱撞出代幣。老機台的榜首，還留著阿凱的名字。"],
	"最後一號": ["中華路夜市", "交回一號號碼牌，攤主端出最後一份蚵仔煎。"],
	"整點報時": ["科博館前廣場", "展示窗前響了三次鐘，報時木人向阿豪行禮。"],
}
const TARGET_MINUTES := {"port": 60, "ghost": 75, "true": 85}
const CUT_OFFS := [30, 45, 60, 70, 80, 90, 98]


static func apply(records: Dictionary, run: Dictionary) -> Dictionary:
	records.merge({"total": 0, "endings": {}, "unlocks": [], "badges": [], "settled": {}})
	var result := {"seen": records.endings.has(run.ending), "notices": []}
	for entry in run.get("journal", []):
		if not records.has("journal"):
			records.journal = []
		_award(records.journal, entry, result.notices)
	if run.has("checkpoint") and not run.checkpoint.won and run.chapter < 9:
		return result
	if run.ending != "":
		_score(run)
	if records.settled.has(run.run_id):
		return result
	_award(records.unlocks, "台中彩蛋", result.notices)
	if run.ending == "":
		return result

	records.settled[run.run_id] = true
	records.total += 1
	if not result.seen:
		records.endings[run.ending] = {
			"first_updated": run.updated, "last_updated": run.updated,
			"date": run.date, "seconds": run.seconds, "deaths": run.deaths, "assisted": run.assisted,
		}
		result.notices.append("首次達成結局")
	else:
		var best: Dictionary = records.endings[run.ending]
		# A failed slot can be written after another slot cleared the same ending.
		if run.updated < best.get("first_updated", 0):
			best.first_updated = run.updated
			best.date = run.date
		if run.updated >= best.get("last_updated", 0):
			best.last_updated = run.updated
			best.assisted = run.assisted
		if run.seconds < best.seconds:
			best.seconds = run.seconds
			result.notices.append("最快通關時間")
		if run.deaths < best.deaths:
			best.deaths = run.deaths
			result.notices.append("最低死亡次數")
	if run.ending != "port":
		_award(records.unlocks, "阿凱", result.notices)
		_award(records.unlocks, "本機雙人模式", result.notices)
	if run.ending == "true":
		_award(records.unlocks, "專屬紀念圖", result.notices)
		_award(records.badges, "真結局徽章", result.notices)
	if records.endings.size() == 3:
		_award(records.badges, "全結局制霸徽章", result.notices)
	return result


static func _award(collection: Array, reward: String, notices: Array) -> void:
	if reward not in collection:
		collection.append(reward)
		notices.append(reward)


static func _score(run: Dictionary) -> void:
	var combat := 0.0
	for chapter in run.chapters:
		combat += chapter.peak * 10
	combat /= run.chapters.size()
	var survival := maxi(0, 20 - run.deaths * 2)
	var overtime := maxf(0.0, run.seconds - TARGET_MINUTES[run.ending] * 60)
	var speed := maxi(0, 10 - floori(overtime / 300.0))
	run.score = roundi(combat + survival + speed)
	run.grade = CUT_OFFS.bsearch(run.score, false)


static func available(records: Dictionary, released: Array) -> Array:
	var unlocked := []
	for reward in records.get("unlocks", []):
		if reward in released:
			unlocked.append(reward)
	return unlocked
