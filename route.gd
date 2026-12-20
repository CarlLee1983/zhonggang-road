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
	{"name": "台中車站", "chapter": 1, "number": 1, "type": "fight", "music": "station", "boss": "",
		"line": "阿豪：說好來接我，明早吃菜頭粿。阿凱人咧？",
		"thought": "每次接我，他總從背後敲兩下行李箱。叩、叩。『我在這啦！』",
		"clear_line": "阿豪：沒人來敲兩下行李箱。去一廣找他！"},
	{"name": "第一廣場", "chapter": 1, "number": 2, "type": "fight", "music": "plaza", "boss": "",
		"line": "阿豪：一廣音箱旁那個吊飾……阿凱的！",
		"thought": "走散了就去老機台碰頭。他顧著破紀錄，我顧著換零錢。",
		"clue_thought": "一廣離海這麼遠，玻璃裡那艘船，怎麼像是朝我開過來？"},
	{"name": "綠川", "chapter": 1, "number": 3, "type": "rest", "music": "river", "boss": "",
		"line": "攤主：阿凱說貨車上的船會動，追去第二市場了！",
		"thought": "小時候在綠川比誰騎得快，輸的請紅茶。等我追上你，這杯你請。",
		"clue_thought": "原來你也看見那艘船了。我只顧著看玻璃，你已經追出兩條街。"},
	{"name": "第二市場", "chapter": 1, "number": 4, "type": "boss", "music": "market", "boss": "六角霸主",
		"line": "六角霸主：六條通都能走，你偏要追那台車？",
		"thought": "上回在六角樓繞了三圈才找到攤子。這回得先找到人。",
		"clear_line": "六角霸主：車往中華路去了！快，戲要散了！"},
	{"name": "中華路夜市", "chapter": 1, "number": 5, "type": "fight", "music": "night_market", "boss": "",
		"line": "攤車空蕩蕩的，還有人喊著「一號」。",
		"thought": "以前看完晚場，都是他排蚵仔煎，我去買飲料。一號，有人領嗎？",
		"clue_thought": "黑白片裡那個人一歪頭，我就認出來了。阿凱，你後面那座鐘……"},
	{"name": "茄苳公園", "chapter": 1, "number": 6, "type": "rest", "music": "park", "boss": "",
		"line": "阿豪：茄苳樹下聽得這麼清楚，科博館的鐘？",
		"thought": "他說迷了路就站著別動，等人來找。好啦，這次換我去找你。",
		"clue_thought": "銀幕上你回頭的時候，我差一點就在戲院門口喊出你的名字。"},
	{"name": "科博館", "chapter": 1, "number": 8, "type": "boss", "music": "museum", "boss": "暴龍零號",
		"line": "暴龍零號：港區指令，攔截追車的人！",
		"thought": "暴龍沒追那台貨車，倒是衝著我來。港口那頭有人在看。",
		"clear_line": "暴龍零號：攔截失敗……通知廣三，攔住他！"},

	{"name": "廣三SOGO", "chapter": 2, "number": 1, "type": "fight", "music": "sogo", "boss": "",
		"line": "廣三音樂鐘一響，櫥窗裡的假人跨了出來。",
		"thought": "科博館那座鐘才剛停，廣三這座就接著響。中港路的天又黑了。",
		"clear_line": "頂何厝還有家店亮著燈，去問問老闆！"},
	{"name": "頂何厝", "chapter": 2, "number": 2, "type": "rest", "music": "dinghe", "boss": "",
		"line": "店家：超跑替貨車開路，你朋友追去市府了！",
		"thought": "老闆說那少年仔跑了幾步，還回頭看了兩次。阿凱，你在等我嗎？"},
	{"name": "市政府", "chapter": 2, "number": 3, "type": "boss", "music": "executive", "boss": "七期超跑少爺",
		"line": "少爺：敢追我爸的貨車？先追上我啊！",
		"thought": "剛剛頂何厝還是半夜，追到市政府，太陽曬得我眼睛都睜不開。",
		"clear_line": "少爺：爸！新光後門那批貨，快叫人載走！"},

	{"name": "新光三越", "chapter": 3, "number": 1, "type": "fight", "boss": "",
		"line": "阿豪：新光後門這批貨，貼的全是台中港通行證。",
		"thought": "櫥窗擦得亮晶晶，後門那幾箱卻淋著雨。誰這麼趕著出貨？",
		"clear_line": "阿豪：大遠百那邊有警衛，問他車往哪走！"},
	{"name": "大遠百", "chapter": 3, "number": 2, "type": "rest", "boss": "",
		"line": "警衛：車往朝馬去啦！過秋紅谷時喇叭按個不停。",
		"thought": "『燈塔閃第四下就出貨。』剛才電話裡那句話，說的是哪批貨？"},
	{"name": "秋紅谷", "chapter": 3, "number": 3, "type": "boss", "boss": "黑天鵝王",
		"line": "阿豪：小天鵝嚇壞了，牠才擋在前面！",
		"thought": "小的躲在翅膀底下，大的盯著我。換作是我，也不會讓人過。",
		"clear_line": "小天鵝游回岸邊。朝馬那頭響起了發車鈴。"},

	{"name": "朝馬第零月台", "chapter": 4, "number": 1, "type": "fight", "boss": "",
		"line": "廣播：往台中港的末班車，請到第零月台。",
		"thought": "每次在朝馬搭夜車，阿凱都陪我等到車開。今天怎麼只剩司機？",
		"clear_line": "幽靈末班車司機遞來一張朝馬單程車票。"},
	{"name": "朝馬路口", "chapter": 4, "number": 2, "type": "rest", "boss": "",
		"line": "阿豪：票背畫了交流道，圈了澄清。阿凱的字！",
		"thought": "他畫圈總要繞兩遍。以前幫我點早餐，『加蛋』旁邊也是這樣。"},
	{"name": "台中交流道", "chapter": 4, "number": 3, "type": "boss", "boss": "中港路大塞獸",
		"line": "阿豪：過了交流道就是澄清。讓我過去！",
		"thought": "票上印著單程。我偏要把人帶回去，兩個人一起回去。",
		"clear_line": "車陣讓出一條路。澄清醫院的燈還亮著。"},

	{"name": "澄清醫院", "chapter": 5, "number": 1, "type": "fight", "boss": "",
		"line": "午夜廣播：請阿豪到零號診間領阿凱的掛號單。",
		"thought": "我只想聽他回一句『沒事啦』。哪怕下一句又是問早餐吃什麼。",
		"clear_line": "掛號單背面寫著「女鬼橋」。"},
	{"name": "台中榮總", "chapter": 5, "number": 2, "type": "rest", "boss": "",
		"line": "阿凱的語音：我被抓上貨車了！他們要去台中港！",
		"thought": "我把語音倒回去。最後那兩聲，叩、叩。跟你來舊站接我時一樣。"},
	{"name": "東海大學", "chapter": 5, "number": 4, "type": "boss", "boss": "東海乳牛學長",
		"line": "學長：找那台貨車？剛轉進東海商圈！",
		"thought": "我一身汗跑進東海，指路的學長居然在嚼草。阿凱準會笑翻。",
		"clue_thought": "學姊把合照交到我手上。紙都黃了，兩個人還笑得那麼開心。",
		"clear_line": "學長：雞腳凍那攤旁邊，有剛壓的車痕！"},

	{"name": "東海商圈", "chapter": 6, "number": 1, "type": "fight", "boss": "",
		"line": "雞腳凍攤前，兩道新車痕一路往山上去。",
		"thought": "他買雞腳凍老愛說『小辣就好』，結果每次都偷夾我那份辣的。",
		"clear_line": "阿豪：去都會公園！那裡看得見港口。"},
	{"name": "都會公園", "chapter": 6, "number": 2, "type": "rest", "boss": "",
		"line": "阿豪：往西看，港邊那排吊臂亮燈了。",
		"thought": "以前來都會公園看夜景，你說要教我認港口。我那時只顧著吃。"},
	{"name": "大肚山", "chapter": 6, "number": 3, "type": "boss", "boss": "大肚山風神",
		"line": "風神：想看清海上的船影？先站穩了！",
		"thought": "風把外套吹得啪啪響。我把車票塞進內袋，手還是捨不得放。",
		"clear_line": "風神：往海上看！跟著汽笛聲下山！"},

	{"name": "靜宜大學", "chapter": 7, "number": 1, "type": "fight", "boss": "",
		"line": "蓋夏圖書館的閉館廣播裡，混進一聲汽笛。",
		"thought": "剛才在山頂聽見的聲音，怎麼從靜宜的喇叭裡傳出來了？",
		"clear_line": "阿豪：沙鹿老街那麼多攤，總有人認得車！"},
	{"name": "沙鹿老街", "chapter": 7, "number": 2, "type": "rest", "boss": "",
		"line": "老闆：那台貨車跟著魚車，直直開去梧棲啦！",
		"thought": "老闆不用看錶，光看哪一攤的魚到了，就知道貨車過去多久。"},
	{"name": "梧棲", "chapter": 7, "number": 3, "type": "boss", "boss": "梧棲海產阿姨",
		"line": "阿姨：少年仔，鮪魚尚青！先來一尾啦！",
		"thought": "阿姨，我找人啦！剛才跟在魚車後面那台，有沒有開進港？",
		"clear_line": WUQI_WARNING},

	{"name": "台中港入口", "chapter": 8, "number": 2, "type": "fight", "boss": "",
		"line": "少爺：市政府那場不算！這次我自己來！",
		"thought": "名冊上明明有我跟阿凱。要是點起名來，他沒應聲怎麼辦？",
		"clear_line": "倉庫識別證到手了！"},
	{"name": "海港倉庫", "chapter": 8, "number": 3, "type": "rest", "boss": "",
		"line": "阿凱：港區指令是建商下的！我在最後一箱！",
		"thought": "無線電一陣沙沙響。我敲了兩下，那頭也回了兩下。"},
	{"name": "貨櫃碼頭", "chapter": 8, "number": 4, "type": "boss", "boss": PORT_BOSSES[0],
		"line": "阿豪打開貨櫃救出阿凱，建商父子倉皇逃走。",
		"thought": "建商連吊櫃機都能遙控。阿凱，聽到我敲兩下就往裡頭躲！"},

	{"name": "科博館前廣場", "chapter": 1, "number": 7, "type": "fight", "music": "museum_plaza", "boss": "",
		"line": "報時木人走下水運儀象臺，堵住了館門。",
		"thought": "小時候我跟阿凱趴在玻璃上等木人舉牌。哪看過它跑來廣場？"},
	{"name": "三井Outlet", "chapter": 8, "number": 1, "type": "fight", "music": "outlet", "boss": "",
		"line": "廣播：摩天輪只有36個車廂，別搭第37號！",
		"thought": "阿姨叫我來摩天輪找人。我從頭數了兩次，怎麼每次都多一個？",
		"clear_line": "乘客名冊上有我和阿凱！"},
	{"name": "女鬼橋", "chapter": 5, "number": 3, "type": "fight", "music": "bridge", "boss": "",
		"line": "女鬼學姊：末班車……還會來嗎？",
		"thought": "她一直看著我身後。剛才在舊站，我也這樣看著每個走過來的人。",
		"clue_thought": "她說好要一起回家。合照裡那個人，到底讓她等了多久？",
		"clear_line": "學姊讓開了。橋那頭就是東海大學。"},
]


static func next_stage(stage: int) -> int:
	var index := ORDER.find(stage)
	if index == -1 or index + 1 == ORDER.size():
		return -1
	return ORDER[index + 1]
