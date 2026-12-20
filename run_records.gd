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
	"寄物牌的主人": ["廣三百貨", "唱片行外，失主接過寄物牌。寄放的是送給女兒的第一張唱片。"],
	"雨中的提袋": ["新光三越", "圍籬旁，客人打開精品提袋，鬆了口氣。媽媽的生日卡沒淋濕。"],
	"回家的月台": ["朝馬", "迷路的乘客拿回自己的車票，請維修廠的師傅指了路。"],
	"報平安": ["澄清醫院", "藥局旁的電話接回聽筒，傳來一句「媽，我等一下就到家」。"],
	"加辣的那份": ["東海商圈", "攤主把吹走的點餐單夾回板子上，這才想起誰的雞腳要加辣。"],
	"海風裡的點歌": ["靜宜大學", "社團街的廣播又響了。錄音帶裡，學姊點了首歌送給新生。"],
	"遠行的箱子": ["三井購物街", "旅客接過行李箱，翻出一頂小草帽，替孩子擋住海邊的太陽。"],
	"趕上交班": ["台中港入口", "工人把失而復得的工作證掛回胸前，趕在交班前跑過檢查哨。"],
	"百貨保全隊長": ["廣三百貨", "音樂鐘前，蓄力拳能破開正面格擋。聽到無線電就留意援兵。"],
	"精品櫃王": ["新光三越", "雨夜廣場上別追著倒影跑。上下換線避開連踢，等他收腳。"],
	"末班車長": ["朝馬", "第零月台上先換線避開突進。行李會連砸兩次，別急著靠近。"],
	"暴走護理長": ["澄清醫院", "急診門口，護理長受傷後會服藥回血。哨音一響，留意援兵。"],
	"雞腳凍大王": ["東海商圈", "日出茶樓前，避開冰霜再閃過滑撞。大王倒下後，還有兩隻小的。"],
	"社團總召": ["靜宜大學", "圖書館前一聲令下，社員接力衝來。閃過第一個還得繼續走。"],
	"失控購物狂": ["三井購物街", "摩天輪下，購物車會連撞兩次。閃過拋來的禮盒再靠近。"],
	"碼頭工頭": ["台中港入口", "雷雨中盯緊工頭的手。舉箱時上下換線，再提防吊鉤橫掃。"],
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
