extends RefCounted

const TITLES := [
	"舊城風雲", "不夜商圈", "七期暗潮", "朝馬暴走",
	"東海夜行", "大肚山之巔", "海線狂潮", "港口決戰",
]

const STOPS := [
	{"name": "台中車站", "chapter": 1, "number": 1, "type": "fight", "boss": "", "line": "阿豪：阿凱說在車站等我，人呢？"},
	{"name": "第一廣場", "chapter": 1, "number": 2, "type": "fight", "boss": "", "line": "搬貨機撞進廣場，刮落阿凱的吊飾。"},
	{"name": "綠川", "chapter": 1, "number": 3, "type": "rest", "boss": "", "line": "攤主：你朋友跟著貨車往第二市場去。"},
	{"name": "第二市場", "chapter": 1, "number": 4, "type": "boss", "boss": "六角霸主", "line": "六角霸主：想查貨車，就先過我這關！"},
	{"name": "中華路夜市", "chapter": 1, "number": 5, "type": "fight", "boss": "", "line": "失控的搬貨機沿著夜市翻找空箱。"},
	{"name": "茄苳公園", "chapter": 1, "number": 6, "type": "rest", "boss": "", "line": "樹下的貨單寫著科博館，還畫了個圈。"},
	{"name": "科博館", "chapter": 1, "number": 7, "type": "boss", "boss": "暴龍零號", "line": "響聲從恐龍模型底下傳來：港區指令接收。"},

	{"name": "廣三SOGO", "chapter": 2, "number": 1, "type": "fight", "boss": "", "line": "百貨卸貨區，搬貨機還在照表出貨。"},
	{"name": "頂何厝", "chapter": 2, "number": 2, "type": "rest", "boss": "", "line": "店家：阿凱借電話報案，市府說會派人。"},
	{"name": "市政府", "chapter": 2, "number": 3, "type": "boss", "boss": "西裝執行長", "line": "執行長：我早叫總公司停機，他們照送。"},

	{"name": "新光三越", "chapter": 3, "number": 1, "type": "fight", "boss": "", "line": "新光後門的貨箱貼著台中港通行證。"},
	{"name": "大遠百", "chapter": 3, "number": 2, "type": "rest", "boss": "", "line": "警衛：昨晚有人踩輪鞋一路追到秋紅谷。"},
	{"name": "秋紅谷", "chapter": 3, "number": 3, "type": "boss", "boss": "輪鞋飛燕", "line": "飛燕：我拍到了，拖走阿凱的車開向朝馬。"},

	{"name": "朝馬轉運站", "chapter": 4, "number": 1, "type": "fight", "boss": "", "line": "客運站廣播疏散，搬貨機撞破候車棚。"},
	{"name": "朝馬路口", "chapter": 4, "number": 2, "type": "rest", "boss": "", "line": "司機：貨車擦撞護欄，還硬上交流道。"},
	{"name": "台中交流道", "chapter": 4, "number": 3, "type": "boss", "boss": "扳手師傅", "line": "師傅：這台拖過你的朋友，定位還在跳。"},

	{"name": "澄清醫院", "chapter": 5, "number": 1, "type": "fight", "boss": "", "line": "搬貨機擋住急診車道，先讓救護車過。"},
	{"name": "台中榮總", "chapter": 5, "number": 2, "type": "rest", "boss": "", "line": "阿凱傳來語音：我在車上，要往海邊了。"},
	{"name": "東海大學", "chapter": 5, "number": 3, "type": "boss", "boss": "蒙面拳師", "line": "拳師：貨車抄了上大肚山的小路。"},

	{"name": "東海商圈", "chapter": 6, "number": 1, "type": "fight", "boss": "", "line": "巷裡散了一地紙箱，綁帶拖出一道車痕。"},
	{"name": "都會公園", "chapter": 6, "number": 2, "type": "rest", "boss": "", "line": "阿豪在欄杆邊看見港口的吊臂亮了。"},
	{"name": "大肚山", "chapter": 6, "number": 3, "type": "boss", "boss": "山風之靈", "line": "山風之靈：順我送來的汽笛聲下山。"},

	{"name": "靜宜大學", "chapter": 7, "number": 1, "type": "fight", "boss": "", "line": "學生把失控的搬貨機引離校門。"},
	{"name": "沙鹿老街", "chapter": 7, "number": 2, "type": "rest", "boss": "", "line": "老闆：那輛車沒停，直直開往梧棲。"},
	{"name": "梧棲", "chapter": 7, "number": 3, "type": "boss", "boss": "梧棲船長", "line": "船長：拿通行證，趕在貨輪離港前進去！"},

	{"name": "台中港入口", "chapter": 8, "number": 1, "type": "fight", "boss": "", "line": "閘門一開，搬貨機成排堵住貨車道。"},
	{"name": "海港倉庫", "chapter": 8, "number": 2, "type": "rest", "boss": "", "line": "無線電傳來阿凱的聲音：我在最後一箱！"},
	{"name": "貨櫃碼頭", "chapter": 8, "number": 3, "type": "boss", "boss": "失控吊櫃機", "line": "吊臂停下，阿豪拉開櫃門救出阿凱。"},
]
