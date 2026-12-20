extends RefCounted

const DADU_PEAK := 21
const PROVIDENCE := 22
const WUQI := 24
const WUQI_WARNING := "阿姨：去摩天輪找人！小心海上的幽靈船！"
const FATHER_NAME := "七期建商大亨"

const TITLES := [
	"舊城風雲", "不夜商圈", "七期暗潮", "朝馬暴走",
	"東海夜行", "大肚山之巔", "海線狂潮", "港口決戰",
]

# STOPS is indexed by stable stage ID. ORDER is the order players visit.
const BRIDGE_STAGE := 30
const ORDER := [
	0, 1, 2, 3, 4, 5, 28, 6,
	7, 8, 9,
	10, 11, 12,
	13, 14, 15,
	16, 17, BRIDGE_STAGE, 18,
	19, 20, 21,
	22, 23, 24,
	29, 25, 26, 27,
]
const FINAL_STAGE := 27
const PORT_BOSSES := ["失控吊櫃機", "台中港機械巨神", "黃金動力裝甲建商"]

const STOPS := [
	{"name": "台中車站", "chapter": 1, "number": 1, "type": "fight", "music": "station", "boss": "", "line": "阿豪：說好來接我，明早吃菜頭粿。阿凱人咧？"},
	{"name": "第一廣場", "chapter": 1, "number": 2, "type": "fight", "music": "plaza", "boss": "", "line": "阿豪：一廣的音箱旁……是阿凱的吊飾！"},
	{"name": "綠川", "chapter": 1, "number": 3, "type": "rest", "music": "river", "boss": "", "line": "攤主：阿凱說貨車上的船會動，追去第二市場了！"},
	{"name": "第二市場", "chapter": 1, "number": 4, "type": "boss", "music": "market", "boss": "六角霸主", "line": "六角霸主：貨車往中華路啦！先闖過六條通吧！"},
	{"name": "中華路夜市", "chapter": 1, "number": 5, "type": "fight", "music": "night_market", "boss": "", "line": "戲院都散場了，空無一人的攤車還在喊「一號」。"},
	{"name": "茄苳公園", "chapter": 1, "number": 6, "type": "rest", "music": "park", "boss": "", "line": "阿豪：茄苳樹下都聽得見……是科博館的報時鐘！"},
	{"name": "科博館", "chapter": 1, "number": 8, "type": "boss", "music": "museum", "boss": "暴龍零號", "line": "暴龍零號：收到港區指令。攔住追車的人！"},

	{"name": "廣三SOGO", "chapter": 2, "number": 1, "type": "fight", "music": "sogo", "boss": "", "line": "廣三的音樂鐘一響，中港路的日夜全亂了！"},
	{"name": "頂何厝", "chapter": 2, "number": 2, "type": "rest", "music": "dinghe", "boss": "", "line": "店家：有台超跑替貨車開路，阿凱追去市府了！"},
	{"name": "市政府", "chapter": 2, "number": 3, "type": "boss", "music": "executive", "boss": "七期超跑少爺", "line": "少爺：敢追我爸的貨車？先追上我啊！"},

	{"name": "新光三越", "chapter": 3, "number": 1, "type": "fight", "boss": "", "line": "新光後門的貨箱貼著台中港通行證。"},
	{"name": "大遠百", "chapter": 3, "number": 2, "type": "rest", "boss": "", "line": "警衛：貨車往朝馬去了，經過秋紅谷還猛按喇叭！"},
	{"name": "秋紅谷", "chapter": 3, "number": 3, "type": "boss", "boss": "黑天鵝王", "line": "阿豪：喇叭嚇到小天鵝了！牠在護著孩子。"},

	{"name": "朝馬第零月台", "chapter": 4, "number": 1, "type": "fight", "boss": "", "line": "廣播：往台中港的末班車，請到第零月台。", "clear_line": "幽靈末班車司機遞來一張朝馬單程車票。"},
	{"name": "朝馬路口", "chapter": 4, "number": 2, "type": "rest", "boss": "", "line": "阿豪：票背畫了交流道，圈了澄清。阿凱的字！"},
	{"name": "台中交流道", "chapter": 4, "number": 3, "type": "boss", "boss": "中港路大塞獸", "line": "阿豪：往澄清要過交流道……車子全衝過來了！"},

	{"name": "澄清醫院", "chapter": 5, "number": 1, "type": "fight", "boss": "", "line": "午夜廣播：阿豪請到零號診間領阿凱的掛號單。", "clear_line": "掛號單背面寫著「女鬼橋」。"},
	{"name": "台中榮總", "chapter": 5, "number": 2, "type": "rest", "boss": "", "line": "阿凱的語音：我被抓上貨車了！他們要去台中港！"},
	{"name": "東海大學", "chapter": 5, "number": 4, "type": "boss", "boss": "東海乳牛學長", "line": "學長：那台貨車剛轉進東海商圈！"},

	{"name": "東海商圈", "chapter": 6, "number": 1, "type": "fight", "boss": "", "line": "東海別墅的雞腳凍攤旁，車痕一路往山上去。"},
	{"name": "都會公園", "chapter": 6, "number": 2, "type": "rest", "boss": "", "line": "阿豪：往西就能看見台中港……吊臂上的燈亮了！"},
	{"name": "大肚山", "chapter": 6, "number": 3, "type": "boss", "boss": "大肚山風神", "line": "風神：想看清船影，先過我這關！"},

	{"name": "靜宜大學", "chapter": 7, "number": 1, "type": "fight", "boss": "", "line": "校園廣播：蓋夏圖書館要閉館了……哪來的汽笛？"},
	{"name": "沙鹿老街", "chapter": 7, "number": 2, "type": "rest", "boss": "", "line": "老闆：那台貨車跟著魚車，直直開去梧棲啦！"},
	{"name": "梧棲", "chapter": 7, "number": 3, "type": "boss", "boss": "梧棲海產阿姨", "line": "阿姨：少年仔，鮪魚尚青！先來一尾啦！"},

	{"name": "台中港入口", "chapter": 8, "number": 2, "type": "fight", "boss": "", "line": "少爺：上次在市政府不算！這次我自己來。", "clear_line": "倉庫識別證到手了！"},
	{"name": "海港倉庫", "chapter": 8, "number": 3, "type": "rest", "boss": "", "line": "阿凱：港區指令是建商下的！我在最後一箱！"},
	{"name": "貨櫃碼頭", "chapter": 8, "number": 4, "type": "boss", "boss": PORT_BOSSES[0], "line": "阿豪打開貨櫃救出阿凱，建商父子倉皇逃走。"},

	{"name": "科博館前廣場", "chapter": 1, "number": 7, "type": "fight", "music": "museum_plaza", "boss": "", "line": "水運儀象臺的報時木人跑出來了！"},
	{"name": "三井Outlet", "chapter": 8, "number": 1, "type": "fight", "music": "outlet", "boss": "", "line": "廣播：摩天輪只有36個車廂，別搭第37號！", "clear_line": "乘客名冊上有我和阿凱！"},
	{"name": "女鬼橋", "chapter": 5, "number": 3, "type": "fight", "music": "bridge", "boss": "", "line": "女鬼學姊：末班車……還會來嗎？", "clear_line": "學姊讓開了。橋那頭就是東海大學。"},
]


static func next_stage(stage: int) -> int:
	var index := ORDER.find(stage)
	if index == -1 or index + 1 == ORDER.size():
		return -1
	return ORDER[index + 1]
