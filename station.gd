extends RefCounted

const Route = preload("res://route.gd")
const District = preload("res://district_streets.gd")
const DISTRICT_STOPS := [7, 10, 13, 16, 19, 22, 29, 25]
const CITY_STARTS := [0, 3, 6, 9]

const START_X := 300.0
const EXIT_X := START_X + 1920.0
const LONG_EXIT_X := START_X + 2880.0
const LONG_WORLD_RIGHT := 3460.0
const WORLD_RIGHT := 2500.0
const ENEMY_RIGHT := WORLD_RIGHT - 70.0
const VIEW_WIDTH := 1280.0
const EDGE_MARGIN := 70.0
const ATTACK_LIMIT := 1
const ENTRY_PROTECTION := 0.5
const PORTER_FALL_TIME := 1.12
const GUARDIAN_FALL_TIME := 0.82
const PLAZA_LEADER_FALL_TIME := 1.15
const STALL_GUARDIAN_FALL_TIME := 1.24
const CART_KIND := 4
const SPEAKER_KIND := 5
const STALL_KIND := 6
const LOADER_KIND := 7
const ELITE_KIND := 8
const PATROL_KIND := 9
const TOW_KIND := 10
const GURNEY_KIND := 11
const COURIER_KIND := 12
const BROADCAST_KIND := 13
const CONTAINER_KIND := 14
const PEARL_KIND := 15
const KIOSK_KIND := 16
const GHOST_KIND := 17
const JELLY_KIND := 18
const JELLY_DROP_TIME := 0.35
const MINI_KIND := 19
const GUARDIAN_KIND := 20
const PASSENGER_KIND := 21
const SON_KIND := 22
const DOOR_TIME := 1.84
const NOISE_LIMIT := 3
const DADU_STOP := 19
const BOOST_RADIUS := 245.0
const BOOST_TIME := 3.4
const BROADCAST_RADII := Vector2(145.0, 68.0)
const QUAKE_REACH := 258.0
const QUAKE_LANE := 64.0
const QUAKE_HALF_WIDTH := 24.0
const TOW_TURN_SPEED := 144.0
const SOGO_STOP := 7
const CHAOMA_STOP := 13
const COACH_Y := 505.0
const COACH_DRIVE := 1.25
const COACH_DOOR := COACH_DRIVE + 0.48
const COACH_ENTRY := COACH_DOOR + 0.54
const MUSEUM_PLAZA_STOP := 28
const OUTLET_STOP := 29
const BOX_SPEED := 455.0
const BOX_RANGE := 342.0
const BOX_LANE := 22.0
const BOX_HALF_WIDTH := 19.0
const BOX_WARN := 0.7
const BOX_OFFSET := 48.0
const BOX_INTERVAL := 0.23
const ELITE_ENTRY := 0.7
const ENEMY_LIMIT := 2
const REAR_NOTICE := 1.0
const REAR_CLEARANCE := 450.0
const PULSE_RADII := Vector2(188.0, 90.0)
const STALL_REACH := 120.0
const STALL_LANE := 45.0
const CART_CHARGE_SPEED := 640.0
const CART_CHARGE_TIME := 0.38
const DASH_SPEED := 585.0
const DASH_TIME := 0.27
const CART_HALF_WIDTH := 32.0
const CART_LANE := 25.0
const CART_WARN := 0.6
const MELEE_REACH := 108.0
const MELEE_LANE := 33.0
const MELEE_WARN := 0.4

# A wave owns one landmark and its front arrivals.
const WAVES := [
	{"at": 760.0, "surface": "tile", "landmark": "舊站出口", "foes": [
		[Vector2(1080, 580), 58, 1],
	]},
	{"at": 1700.0, "landmark": "站前廣場", "intro": "暴走行李車", "foes": [
		[Vector2(2050, 600), 114, CART_KIND],
		[Vector2(2250, 540), 48, 1], [Vector2(2250, 660), 48, 1],
	]},
	{"at": 2750.0, "landmark": "站前步道", "foes": [
		[Vector2(3100, 640), 68, 2], [Vector2(3100, 575), 56, 1, "melee", false, "tourist"],
		[Vector2(3310, 605), 48, 1],
	]},
	{"at": 3850.0, "surface": "asphalt", "landmark": "站前路口", "foes": [
		[Vector2(4200, 600), 66, 1, "dash", false, "commuter"],
		[Vector2(4410, 660), 56, 1], [Vector2(4410, 540), 62, 1, "dash", false, "commuter"],
	]},
	{"at": 4950.0, "landmark": "接送區", "foes": [
		[Vector2(5300, 571), 62, 1, "dash", false, "commuter"], [Vector2(5300, 642), 68, 2],
	], "rear": [[Vector2(0, 560), 50, 1], [Vector2(0, 640), 50, 1]]},
	{"at": 6050.0, "surface": "tile", "landmark": "商店騎樓", "foes": [
		[Vector2(6400, 565), 70, 2, "heavy", false, "shield"], [Vector2(6400, 635), 70, 2, "heavy", false, "shield"],
		[Vector2(6700, 600), 76, LOADER_KIND, "loader"],
	]},
	{"at": 7150.0, "surface": "asphalt", "landmark": "公車站", "foes": [
		[Vector2(7500, 640), 62, 1], [Vector2(7500, 577), 66, 1, "dash", false, "commuter"],
		[Vector2(7700, 600), 68, 2],
	], "rear": [[Vector2(0, 560), 52, 1], [Vector2(0, 640), 52, 1]]},
	{"at": 8250.0, "surface": "tunnel", "landmark": "地下道", "foes": [
		[Vector2(8600, 580), 68, 2, "heavy"], [Vector2(8800, 620), 54, 1],
	], "rear": [[Vector2(0, 580), 56, 1, "dash"], [Vector2(0, 620), 56, 1, "dash"]]},
	{"at": 9350.0, "surface": "asphalt", "landmark": "候車亭", "foes": [
		[Vector2(9700, 650), 108, 1, "dash", true, "driver"], [Vector2(9700, 600), 96, CART_KIND],
		[Vector2(9910, 560), 58, 2],
	]},
	{"at": 10450.0, "surface": "tile", "landmark": "行李寄放區", "cargo": "box", "foes": [
		[Vector2(10800, 600), 82, 2, "heavy"], [Vector2(11000, 565), 74, 2, "heavy"],
		[Vector2(11000, 635), 56, 1],
	]},
	{"at": 11550.0, "landmark": "轉運廣場", "foes": [
		[Vector2(11900, 570), 70, 2, "heavy"], [Vector2(11900, 640), 58, 1, "dash"],
		[Vector2(12100, 600), 54, 1], [Vector2(12200, 540), 72, LOADER_KIND, "loader"],
	], "rear": [[Vector2(0, 565), 54, 1], [Vector2(0, 635), 54, 1]]},
	{"at": 12650.0, "landmark": "站前大廣場", "intro": "站前搬運王", "porter": true, "foes": [
		[Vector2(13000, 600), 300, CART_KIND],
	]},
]

const SEGMENT_NAMES := {
	0: ["舊站風情", "市區人潮", "客運轉運區", "站前決戰"],
	1: ["商場騎樓", "霓虹街", "天橋下", "玻璃舞台"],
	4: ["燈籠巷", "叫號攤區", "攤巷交錯", "市場尾"],
	MUSEUM_PLAZA_STOP: ["博館廣場", "博館走道", "戶外展示區", "科博館入口"],
	7: ["百貨廣場", "霓虹唱片行", "地下街", "管風琴廣場"],
	10: ["玻璃入口", "進貨工地", "珠寶櫥窗", "時尚廣場"],
	13: ["客運大廳", "客運維修廠", "售票大廳", "第零月台"],
	16: ["醫院門口", "藥局街", "救護車庫", "急診入口"],
	19: ["夜間食街", "雞腳凍攤", "早餐街", "日出茶樓"],
	22: ["大學校門", "社團街", "體育館", "蓋夏圖書館"],
	29: ["商場入口", "購物街", "海港步道", "遊樂碼頭"],
	25: ["通行閘", "海關檢查哨", "貨櫃堆場", "吊鉤碼頭"],
}

const PLAZA_WAVES := [
	{"at": 760.0, "surface": "tile", "landmark": "商場騎樓", "intro": "霓虹音箱機", "foes": [
		[Vector2(1110, 600), 140, SPEAKER_KIND, "pulse"],
	]},
	{"at": 1700.0, "landmark": "電玩入口", "cargo": "box", "foes": [
		[Vector2(2050, 565), 58, 1, "melee"], [Vector2(2050, 635), 58, 1, "melee"],
	], "alternates": [
		[Vector2(2260, 600), 74, 2, "heavy"], [Vector2(2260, 600), 62, 1, "dash"],
	]},
	{"at": 2750.0, "landmark": "電玩街", "delays": [0.5], "foes": [
		[Vector2(3100, 565), 85, 2, "dash"], [Vector2(3100, 635), 74, 2, "heavy"],
		[Vector2(3300, 600), 58, 1, "melee"],
	]},
	{"at": 3850.0, "surface": "asphalt", "landmark": "商場側門", "roll_bit": 2, "foes": [
		[Vector2(4200, 565), 74, 2, "heavy"], [Vector2(4200, 635), 67, 2, "melee"],
	], "alternates": [
		[Vector2(4410, 600), 58, 1, "melee"], [Vector2(4410, 600), 62, 1, "dash"],
	]},
	{"at": 4950.0, "landmark": "霓虹街", "delays": [1.2, 1.8], "foes": [
		[Vector2(5300, 565), 88, SPEAKER_KIND, "pulse"], [Vector2(5300, 635), 108, 1, "dash", true, "dancer"],
		[Vector2(5500, 600), 58, 1, "melee"],
	]},
	{"at": 6050.0, "landmark": "商場出口", "foes": [
		[Vector2(6400, 565), 58, 1, "melee"], [Vector2(6400, 635), 62, 1, "dash"],
		[Vector2(6600, 600), 58, 1, "melee"],
	]},
	{"at": 7150.0, "surface": "tile", "landmark": "騎樓", "foes": [
		[Vector2(7500, 600), 62, 1, "dash"], [Vector2(7500, 535), 85, 2, "dash"],
		[Vector2(7700, 665), 58, 1, "melee"],
	]},
	{"at": 8250.0, "landmark": "廣場中央", "cargo": "cart", "foes": [
		[Vector2(8600, 565), 74, 2, "heavy"], [Vector2(8600, 635), 67, 2, "melee"],
		[Vector2(8800, 600), 58, 1, "melee"], [Vector2(8900, 535), 62, 1, "dash"],
	]},
	{"at": 9350.0, "surface": "tunnel", "landmark": "天橋下", "roll_bit": 0, "foes": [
		[Vector2(9700, 600), 88, SPEAKER_KIND, "pulse"], [Vector2(9700, 535), 58, 1, "melee"],
	], "rear": [
		[Vector2(0, 565), 62, 1, "dash"], [Vector2(0, 635), 58, 1, "melee"],
	]},
	{"at": 10450.0, "surface": "tile", "landmark": "橋頭", "foes": [
		[Vector2(10800, 565), 58, 1, "melee"], [Vector2(10800, 635), 74, 2, "heavy"],
		[Vector2(11000, 600), 58, 1, "melee"],
	]},
	{"at": 11550.0, "landmark": "行人天橋", "roll_bit": 3, "delays": [0.65], "foes": [
		[Vector2(11900, 565), 88, SPEAKER_KIND, "pulse"], [Vector2(11900, 635), 180, 2, "kingpin"],
		[Vector2(12100, 600), 58, 1, "melee"], [Vector2(12200, 535), 62, 1, "dash"],
	], "rear": [
		[Vector2(0, 565), 58, 1, "melee"], [Vector2(0, 635), 58, 1, "melee"],
	]},
	{"at": 12650.0, "landmark": "玻璃舞台", "guardian": true, "intro": "霓虹舞團團長", "foes": [
		[Vector2(13000, 600), 300, 1, "dash", false, "dancer"],
	]},
]

const NIGHT_WAVES := [
	{"at": 760.0, "surface": "asphalt", "landmark": "夜市招牌", "intro": "末班蚵仔煎", "foes": [
		[Vector2(1110, 600), 140, STALL_KIND, "stall"],
	]},
	{"at": 1700.0, "landmark": "燈籠巷", "foes": [
		[Vector2(2050, 565), 99, 2, "heavy"], [Vector2(2050, 635), 58, 1, "melee"],
	], "rear": [
		[Vector2(0, 565), 81, 1, "dash"], [Vector2(0, 635), 87, 2, "melee"],
	]},
	{"at": 2750.0, "surface": "tile", "landmark": "燈籠廣場", "foes": [
		[Vector2(3100, 565), 82, 2, "heavy", false, "chef"], [Vector2(3100, 635), 72, 1, "mummy", false, "ghost"],
		[Vector2(3300, 600), 58, 1, "melee"],
	]},
	{"at": 3850.0, "surface": "asphalt", "landmark": "叫號攤區", "roll_bit": 2, "foes": [
		[Vector2(4200, 565), 58, 1, "melee"], [Vector2(4200, 635), 58, 1, "melee"],
	], "alternates": [
		[Vector2(4410, 600), 67, 2, "melee"], [Vector2(4410, 600), 62, 1, "dash"],
	]},
	{"at": 4950.0, "landmark": "放映攤", "delays": [1.2, 1.8], "foes": [
		[Vector2(5300, 565), 108, STALL_KIND, "stall"], [Vector2(5300, 635), 120, 1, "mummy", true, "midnight"],
		[Vector2(5500, 600), 58, 1, "melee"],
	]},
	{"at": 6050.0, "landmark": "攤區出口", "foes": [
		[Vector2(6400, 565), 58, 1, "melee"], [Vector2(6400, 635), 62, 1, "dash"],
		[Vector2(6600, 600), 67, 2, "melee"],
	]},
	{"at": 7150.0, "surface": "tile", "landmark": "開闊走道", "cargo": "empty_cart", "foes": [
		[Vector2(7500, 600), 58, 1, "melee"], [Vector2(7500, 535), 74, 2, "heavy"],
		[Vector2(7700, 665), 62, 1, "dash"],
	]},
	{"at": 8250.0, "surface": "tunnel", "landmark": "窄巷", "roll_bit": 0, "foes": [
		[Vector2(8600, 565), 108, STALL_KIND, "stall"], [Vector2(8600, 635), 58, 1, "melee"],
		[Vector2(8800, 600), 67, 2, "melee"],
	], "rear": [
		[Vector2(0, 565), 62, 1, "dash"], [Vector2(0, 635), 58, 1, "melee"],
	]},
	{"at": 9350.0, "surface": "asphalt", "landmark": "攤巷交錯", "cargo": "empty_cart", "foes": [
		[Vector2(9700, 600), 67, 2, "melee"], [Vector2(9700, 535), 58, 1, "melee"],
		[Vector2(9900, 665), 74, 2, "heavy"], [Vector2(10000, 600), 62, 1, "dash"],
	]},
	{"at": 10450.0, "landmark": "轉角", "foes": [
		[Vector2(10800, 565), 108, STALL_KIND, "stall"], [Vector2(10800, 635), 58, 1, "melee"],
		[Vector2(11000, 600), 62, 1, "dash"],
	]},
	{"at": 11550.0, "landmark": "市場尾", "roll_bit": 3, "cargo": "empty_cart", "foes": [
		[Vector2(11900, 565), 108, STALL_KIND, "stall"], [Vector2(11900, 635), 67, 2, "melee"],
		[Vector2(12100, 600), 58, 1, "melee"], [Vector2(12200, 535), 62, 1, "dash"],
	], "rear": [
		[Vector2(0, 565), 58, 1, "melee"], [Vector2(0, 635), 62, 1, "dash"],
	]},
	{"at": 12650.0, "surface": "tile", "landmark": "銀幕前", "guardian": true, "intro": "夜市攤王", "foes": [
		[Vector2(13000, 600), 320, STALL_KIND, "stall", false],
	]},
]

const SOGO_WAVES := [
	{"at": 760.0, "landmark": "入口廣場", "intro": "百貨搬運機", "foes": [
		[Vector2(1100, 600), 119, LOADER_KIND, "loader"],
	]},
	{"at": 1330.0, "landmark": "百貨騎樓", "foes": [
		[Vector2(1640, 605), 180, ELITE_KIND, "loader"],
	], "alternates": [
		[Vector2(1590, 560), 78, 1, "dash"], [Vector2(1590, 645), 81, 2, "heavy"],
	]},
	{"at": 1550.0, "landmark": "百貨側門", "foes": [
		[Vector2(1800, 568), 74, 2, "heavy"],
	]},
	{"at": 1770.0, "landmark": "配送車道", "foes": [
		[Vector2(2010, 643), 76, 2, "melee"],
	], "roll_bit": 2, "rear": [
		[Vector2(0, 562), 74, 1, "dash"], [Vector2(0, 642), 77, 2, "melee"],
	]},
	{"at": 2030.0, "landmark": "午夜音樂鐘", "intro": "午夜櫥窗女王", "foes": [
		[Vector2(2250, 600), 105, 1, "mirror", false, "queen"],
		[Vector2(2290, 568), 72, 1, "dash", false, "mannequin"],
	]},
]

const MUSEUM_PLAZA_WAVES := [
	{"at": 760.0, "surface": "tile", "landmark": "博館廣場", "intro": "繃帶木乃伊", "foes": [
		[Vector2(1110, 600), 48, 1, "mummy"],
	]},
	{"at": 1700.0, "landmark": "廣場步道", "foes": [
		[Vector2(2050, 565), 48, 1, "mummy"], [Vector2(2050, 635), 58, 1, "melee"],
	], "alternates": [
		[Vector2(2260, 600), 58, 1, "melee"], [Vector2(2260, 600), 62, 1, "dash"],
	]},
	{"at": 2750.0, "surface": "asphalt", "landmark": "廣場側門", "foes": [
		[Vector2(3100, 600), 48, 1, "mummy"], [Vector2(3100, 535), 58, 1, "melee"],
		[Vector2(3300, 665), 62, 1, "dash"],
	]},
	{"at": 3850.0, "surface": "tile", "landmark": "博館走道", "roll_bit": 2, "foes": [
		[Vector2(4200, 565), 48, 1, "mummy"], [Vector2(4200, 635), 67, 2, "melee"],
	], "alternates": [
		[Vector2(4410, 600), 58, 1, "melee"], [Vector2(4410, 600), 67, 2, "melee"],
	]},
	{"at": 4950.0, "landmark": "水運機關", "delays": [1.2, 1.8], "foes": [
		[Vector2(5300, 565), 48, 1, "mummy"], [Vector2(5300, 635), 120, 2, "container", true, "general"],
		[Vector2(5500, 600), 48, 1, "mummy"],
	]},
	{"at": 6050.0, "landmark": "走道出口", "foes": [
		[Vector2(6400, 565), 58, 1, "melee"], [Vector2(6400, 635), 62, 1, "dash"],
		[Vector2(6600, 600), 58, 1, "melee"],
	]},
	{"at": 7150.0, "surface": "asphalt", "landmark": "戶外展示區", "foes": [
		[Vector2(7500, 600), 58, 1, "melee"], [Vector2(7500, 535), 67, 2, "melee"],
		[Vector2(7700, 665), 62, 1, "dash"],
	]},
	{"at": 8250.0, "landmark": "展示窗", "delays": [0.45, 1.6, 0.45], "foes": [
		[Vector2(8600, 565), 58, 1, "melee"], [Vector2(8600, 635), 67, 2, "melee"],
		[Vector2(8800, 600), 74, 2, "heavy"], [Vector2(8900, 535), 62, 1, "dash"],
	]},
	{"at": 9350.0, "landmark": "報時木人", "foes": [
		[Vector2(9700, 600), 48, 1, "mummy"], [Vector2(9700, 535), 58, 1, "melee"],
		[Vector2(9900, 665), 67, 2, "melee"],
	]},
	{"at": 10450.0, "surface": "tile", "landmark": "入口步道", "foes": [
		[Vector2(10800, 565), 48, 1, "mummy"], [Vector2(10800, 635), 58, 1, "melee"],
		[Vector2(11000, 600), 62, 1, "dash"],
	]},
	{"at": 11550.0, "landmark": "入口廣場", "roll_bit": 3, "foes": [
		[Vector2(11900, 565), 48, 1, "mummy"], [Vector2(11900, 635), 74, 2, "heavy"],
		[Vector2(12100, 600), 58, 1, "melee"], [Vector2(12200, 535), 62, 1, "dash"],
	], "rear": [
		[Vector2(0, 565), 58, 1, "melee"], [Vector2(0, 635), 62, 1, "dash"],
	]},
	{"at": 12650.0, "landmark": "科博館入口", "guardian": true, "intro": "報時機關師", "foes": [
		[Vector2(13000, 600), 340, 2, "container", false, "general"],
	]},
]

# Each later street opens with a solo introduction. Roll bits keep split
# reinforcements and rear arrivals tied to their original choices.
const LOCAL_UNITS := {
	"mall_loader": [114, LOADER_KIND, "loader"], "elite_loader": [91, ELITE_KIND, "loader"],
	"queen": [100, 1, "mirror"], "mannequin": [67, 1, "dash"],
	"kiosk": [108, KIOSK_KIND, "paper"],
	"ghost_driver": [99, 2, "dash"],
	"pom": [54, 1, "pounce"], "guard": [82, 2, "shoulder"], "madam": [106, 2, "handbag"],
	"patrol": [106, PATROL_KIND, "patrol"], "tow": [99, TOW_KIND, "tow"],
	"gurney": [94, GURNEY_KIND, "gurney"], "courier": [88, COURIER_KIND, "courier"],
	"broadcast": [96, BROADCAST_KIND, "broadcast"], "container": [136, CONTAINER_KIND, "container"],
	"pearl": [86, PEARL_KIND, "pearl"],
	"guardian": [123, GUARDIAN_KIND, "melee"],
	"passenger": [123, PASSENGER_KIND, "dive"],
	"son": [133, SON_KIND, "flying_kick"],
	"jelly": [123, JELLY_KIND, "jelly_jump"],
	"melee": [64, 1, "melee"], "dash": [68, 1, "dash"], "heavy": [86, 2, "heavy"],
	"shopper": [74, 2, "shopper"], "skater": [62, 1, "skater"],
	"loader": [85, LOADER_KIND, "loader"], "speaker": [104, SPEAKER_KIND, "pulse"],
	"stall": [101, STALL_KIND, "stall"], "cart": [100, CART_KIND, "melee"],
}
const MID_ANCHORS := [760.0, 1160.0, 1570.0, 1970.0, 2380.0, 2800.0]
const LATE_ANCHORS := [760.0, 1320.0, 1570.0, 1830.0, 2090.0, 2350.0, 2610.0, 2900.0]
const LONG_LAYOUTS := {
	10: {"intro": "保全巡邏機", "local": "patrol", "landmark": "玻璃入口",
		"groups": [
			{"landmark": "百貨廣場", "foes": ["heavy", "melee"]},
			{"landmark": "配送區", "foes": ["patrol", "melee"], "roll_bit": 0, "alternates": ["dash", "loader"]},
			{"landmark": "配送側門", "foes": ["dash"], "roll_bit": 1, "rear": true},
			{"landmark": "保全亭", "foes": ["pom", "skater"], "roll_bit": 1, "alternates": ["melee", "dash"]},
			{"landmark": "候車灣", "foes": ["madam", "guard"], "roll_bit": 2, "alternates": ["heavy", "loader"]},
		]},
	CHAOMA_STOP: {"intro": "客運拖車機", "local": "tow", "landmark": "客運大廳",
		"groups": [
			{"landmark": "候車棚", "foes": ["dash"], "roll_bit": 0, "rear": true},
			{"landmark": "客運側門", "foes": ["patrol", "dash"], "roll_bit": 0, "alternates": ["melee", "heavy"]},
			{"landmark": "聯排月台", "foes": ["tow", "melee"]},
			{"landmark": "車道口", "foes": ["patrol", "heavy"], "roll_bit": 1, "alternates": ["dash", "loader"]},
			{"landmark": "第零月台", "foes": ["heavy"], "finale": "ghost_driver", "roll_bit": 2, "alternates": ["melee", "dash"]},
		]},
	16: {"intro": "失控運送床", "local": "gurney", "landmark": "急診入口",
		"groups": [
			{"landmark": "掛號廳", "foes": ["gurney", "melee"]},
			{"landmark": "急診車道", "foes": ["tow", "melee"], "roll_bit": 0, "alternates": ["dash", "heavy"]},
			{"landmark": "接駁廊道", "foes": ["loader"], "roll_bit": 1, "rear": true},
			{"landmark": "醫院側門", "foes": ["heavy", "melee"], "roll_bit": 1, "alternates": ["patrol", "dash"]},
			{"landmark": "零號診間", "foes": ["kiosk", "dash"], "roll_bit": 2, "alternates": ["heavy", "loader"]},
		]},
	DADU_STOP: {"intro": "暴走外送機", "local": "courier", "landmark": "夜間食街",
		"groups": [
			{"landmark": "餐館街", "foes": ["pearl", "melee"]},
			{"landmark": "窄巷", "foes": ["courier"], "roll_bit": 0, "alternates": ["dash", "melee"], "rear": true},
			{"landmark": "餐館側門", "foes": ["loader", "gurney", "melee"]},
			{"landmark": "取餐處", "foes": ["courier", "patrol"], "roll_bit": 1, "alternates": ["loader", "dash"]},
			{"landmark": "夜間廣場", "foes": ["heavy"], "roll_bit": 2, "alternates": ["patrol", "dash"], "rear": true},
			{"landmark": "外送亭", "foes": ["tow", "dash", "heavy"]},
			{"landmark": "商圈出口", "foes": ["jelly", "melee"], "roll_bit": 3, "alternates": ["stall", "heavy"]},
		]},
	22: {"intro": "校園廣播機", "local": "broadcast", "landmark": "校門",
		"groups": [
			{"landmark": "校園步道", "foes": ["broadcast", "dash"]},
			{"landmark": "校園側門", "foes": ["patrol"], "roll_bit": 1, "rear": true},
			{"landmark": "紅磚教室", "foes": ["courier", "patrol"], "roll_bit": 0, "alternates": ["heavy", "melee"]},
			{"landmark": "教室走道", "foes": ["gurney", "heavy"], "roll_bit": 1, "alternates": ["dash", "loader"]},
			{"landmark": "廣播廣場", "foes": ["broadcast", "speaker"], "roll_bit": 2, "alternates": ["dash", "melee"]},
			{"landmark": "山路廣場", "foes": ["melee", "dash", "heavy"]},
			{"landmark": "蓋夏圖書館", "foes": ["guardian", "melee"], "roll_bit": 3, "alternates": ["tow", "courier"]},
		]},
	25: {"intro": "重型貨櫃機", "local": "container", "landmark": "通行閘",
		"groups": [
			{"landmark": "等候道", "foes": ["cart"], "roll_bit": 0, "alternates": ["stall", "speaker"], "rear": true},
			{"landmark": "貨櫃車道", "foes": ["dash", "patrol", "gurney"]},
			{"landmark": "貨櫃區", "foes": ["container", "melee"], "roll_bit": 2, "alternates": ["dash", "heavy"]},
			{"landmark": "貨檢側門", "foes": ["broadcast"], "roll_bit": 2, "rear": true},
			{"landmark": "貨檢區", "foes": ["courier", "tow", "loader"]},
			{"landmark": "港區車道", "foes": ["broadcast", "cart"], "roll_bit": 1, "alternates": ["patrol", "courier"]},
			{"landmark": "港區出口", "foes": ["son", "heavy"], "roll_bit": 3, "alternates": ["stall", "tow"]},
		]},
	OUTLET_STOP: {"intro": "提袋購物客", "local": "shopper", "landmark": "商場入口",
		"groups": [
			{"landmark": "露天步道", "foes": ["skater", "shopper"]},
			{"landmark": "商場側門", "foes": ["shopper"], "roll_bit": 1, "rear": true},
			{"landmark": "購物廣場", "foes": ["patrol", "heavy"], "roll_bit": 0, "alternates": ["melee", "skater"]},
			{"landmark": "購物步道", "foes": ["skater", "skater"], "roll_bit": 1, "alternates": ["melee", "loader"]},
			{"landmark": "港景迴廊", "foes": ["melee", "skater"], "roll_bit": 2, "alternates": ["dash", "shopper"]},
			{"landmark": "港景廣場", "foes": ["loader", "shopper", "dash"]},
			{"landmark": "臨港出口", "foes": ["passenger", "skater"], "roll_bit": 3, "alternates": ["skater", "patrol"]},
		]},
}

var exit_x := EXIT_X
var world_right := WORLD_RIGHT
var arena_left := 0.0
var arena_locked: bool:
	get:
		return active and (not has_segments(stage) or cleared >= waves.size() - 2)
var enemy_left: float:
	get:
		return hero_left() if active else (EDGE_MARGIN if world_right == LONG_WORLD_RIGHT else START_X)
var enemy_right: float:
	get:
		if arena_locked:
			return arena_left + VIEW_WIDTH - EDGE_MARGIN
		if active:
			# Leave space for reinforcements while keeping the next encounter ahead.
			return waves[cleared].at + (600.0 if is_segment_start(stage, cleared + 1) else 900.0)
		return world_right - EDGE_MARGIN
var attack_limit := ATTACK_LIMIT
var enemy_limit := ENEMY_LIMIT
var noise := 0
var projectiles: Array[Dictionary] = []
var waves: Array
var stage: int
var rear_notice := 0.0
var rear_pending := false
var clear_advance := 0
var coach_time := -1.0
var coach_x := 0.0
var ticket_time := 0.0
var jelly_box := Vector2.ZERO
var jelly_age := 0.0
var port_phase := ""
var port_time := 0.0
var port_pos := Vector2.ZERO
var port_facing := -1
var carriage := Vector2.ZERO
var phone_pos := Vector2.ZERO
var phone_facing := 1
var phone_phase := ""
var _phone_elapsed := 0.0
var cleared := 0
var segment_wave := 0
var segment_advance := 0
var segment_left := START_X
var active := false
var midnight: bool:
	get:
		if is_district(stage):
			return stage == SOGO_STOP and active and waves[cleared].get("midnight", false)
		return stage == SOGO_STOP and (cleared == waves.size() or (active and cleared == waves.size() - 1))
var flash := 0.0
var porter_fall := 0.0
var attempt := 1
var assisted := false
var elapsed := 0.0
var effective := 0.0
var idle := 0.0
var backtrack := 0.0
var _frontier := START_X
var _opened := false


func _init(stop: int = 0, roll: int = 0) -> void:
	stage = stop
	if stop == Route.BRIDGE_STAGE:
		world_right = 1560.0
		exit_x = 1440.0
		waves = [{"at": 760.0, "landmark": "女鬼橋", "intro": "女鬼學姊", "foes": [
			[Vector2(1060, 600), 175, GHOST_KIND, "float_dash"],
		]}]
		return
	if is_district(stop):
		var street: Dictionary = District.STREETS[stop]
		waves = _district_waves(street, roll)
		exit_x = START_X + 12800.0 + 1100.0 * (waves.size() - 12)
		world_right = exit_x + 300.0
		enemy_limit = street.limit
		return
	if LONG_LAYOUTS.has(stop):
		exit_x = LONG_EXIT_X
		world_right = LONG_WORLD_RIGHT
		waves = _long_waves(LONG_LAYOUTS[stop], roll)
		return
	var layout := WAVES
	if has_segments(stop):
		exit_x = START_X + 12800.0
		world_right = exit_x + 300.0
		enemy_limit = 5
	match stop:
		1: layout = PLAZA_WAVES
		4: layout = NIGHT_WAVES
		SOGO_STOP: layout = SOGO_WAVES
		MUSEUM_PLAZA_STOP: layout = MUSEUM_PLAZA_WAVES
	waves = layout.duplicate(true)
	for i in waves.size():
		var wave: Dictionary = waves[i]
		var pick: int = (roll >> int(wave.get("roll_bit", i))) & 1
		if wave.has("alternates"):
			wave.foes.append(wave.alternates[pick])
		if wave.has("rear"):
			wave.rear = wave.rear[pick]


static func is_street(stop: int) -> bool:
	return has_segments(stop) or stop in [SOGO_STOP, Route.BRIDGE_STAGE] or LONG_LAYOUTS.has(stop)


func _district_waves(layout: Dictionary, roll: int) -> Array:
	var result: Array = layout.waves.duplicate(true)
	var lanes := [600.0, 535.0, 665.0]
	for i in result.size():
		var wave: Dictionary = result[i]
		var at: float = WAVES[i].at if i < WAVES.size() else WAVES.back().at + (i + 1 - WAVES.size()) * 1100.0
		wave.at = at
		if i in [1, 7]:
			wave.fixture = layout.fixture
		var pick := (roll >> (i % 4)) & 1
		if wave.has("alternates"):
			wave.foes.append(wave.alternates[pick])
		if wave.has("rear"):
			wave.rear = _spawn(wave.rear[pick], 0.0, 565.0 if pick == 0 else 635.0)
		for j in wave.foes.size():
			var code: String = wave.foes[j]
			var elite: bool = wave.get("elite", "") == code
			if j == 0 and wave.get("guardian", false):
				var kind := JELLY_KIND if code == "jelly" else 2
				wave.foes[j] = [Vector2(at + 410.0, 600), wave.hp, kind, code, elite, "", true]
				continue
			var offset := 350.0 if j < 3 else 560.0
			if LOCAL_UNITS[code][2] in ["loader", "pearl"]:
				offset = 600.0
			wave.foes[j] = _spawn(code, at + offset, lanes[j % 3], elite)
	return result


func _long_waves(layout: Dictionary, roll: int) -> Array:
	var anchors := MID_ANCHORS if layout.groups.size() == MID_ANCHORS.size() - 1 else LATE_ANCHORS
	var result := [{"at": anchors[0], "landmark": layout.landmark,
		"intro": layout.intro, "foes": [_spawn(layout.local, anchors[0] + 290.0, 600.0)]}]
	var lanes := [598.0, 552.0, 648.0]
	for i in layout.groups.size():
		var group: Dictionary = layout.groups[i]
		var at: float = anchors[i + 1]
		var codes: Array = group.foes.duplicate()
		var pick: int = (roll >> int(group.get("roll_bit", 0))) & 1
		if group.has("alternates"):
			codes.append(group.alternates[pick])
		if group.has("finale"):
			codes.append(group.finale)
		var wave := {"at": at, "landmark": group.landmark, "foes": []}
		var visible_right := camera_target(at, world_right) + VIEW_WIDTH - EDGE_MARGIN
		for j in codes.size():
			var offset: float = 360.0 if codes[j] == "son" else 192.0 + j * 44.0
			var x := minf(at + offset, visible_right)
			var elite: bool = i == layout.groups.size() - 1 and j == 0 and (codes[j] == "madam" or LOCAL_UNITS[codes[j]][1] >= CART_KIND)
			wave.foes.append(_spawn(codes[j], x, lanes[j], elite or codes[j] == group.get("finale", "")))
		if group.get("rear", false):
			wave.rear = _spawn("melee" if pick == 0 else "dash", 0.0, 568.0 if pick == 0 else 638.0)
		result.append(wave)
	return result


func _spawn(code: String, x: float, y: float, elite := false) -> Array:
	var unit: Array = LOCAL_UNITS[code]
	var spawn := [Vector2(x, y), unit[0] + (84 if elite else 0) + (12 if stage >= 19 else 5), unit[1], unit[2], elite]
	if code in ["pom", "guard", "madam", "ghost_driver", "queen", "mannequin"]:
		spawn.append(code)
	return spawn


static func camera_target(hero_x: float, right: float = WORLD_RIGHT) -> float:
	if right > LONG_WORLD_RIGHT:
		return clampf(hero_x - 490.0, 0.0, right - VIEW_WIDTH)
	var follow := 0.807 if right == LONG_WORLD_RIGHT else 0.70
	return clampf((hero_x - 490.0) * follow, 0.0, right - VIEW_WIDTH)


static func charge_distance(x: float, facing: int, kind: int = CART_KIND, right: float = ENEMY_RIGHT, left: float = START_X, travel: float = -1.0) -> float:
	var available := right - x if facing == 1 else x - left
	var distance := CART_CHARGE_TIME * CART_CHARGE_SPEED if kind == CART_KIND else DASH_TIME * DASH_SPEED
	return minf(available, distance if travel < 0.0 else travel)


func keep_hero_visible(view_x: float, hero_x: float) -> float:
	var left := maxf(0.0, hero_x - VIEW_WIDTH + EDGE_MARGIN)
	var right := minf(world_right - VIEW_WIDTH, hero_x - EDGE_MARGIN)
	return clampf(view_x, left, right)


# Ease the camera to a stop before the melee so the rear fighter can enter
# at full clearance. A dash can also carry the hero past the trigger.
func reserve_rear_space(left: float, hero_x: float) -> float:
	if not has_segments(stage) or cleared != waves.size() - 2 or not waves[cleared].has("rear"):
		return left
	var at := maxf(hero_x, waves[cleared].at)
	return minf(left, at - EDGE_MARGIN - REAR_CLEARANCE)


func rear_from_left(hero_x: float) -> bool:
	return hero_x - enemy_left >= REAR_CLEARANCE


func taxi_x() -> float:
	if stage == 0:
		if cleared == 4:
			return waves[4].at + 60.0
		if cleared == 6:
			return waves[6].at + 1100.0 - fposmod(1100.0 + elapsed * 210.0, 2750.0)
	return -INF


func hero_left() -> float:
	return arena_left + EDGE_MARGIN if arena_locked else segment_left


func forward_limit() -> float:
	return enemy_right if active else exit_x


func tick(dt: float, before_x: float, after_x: float) -> void:
	if not _opened:
		_opened = true
		_record("open")
	flash = maxf(0, flash - dt)
	var waiting_for_fall := porter_fall > 0.0 and cleared == waves.size() and after_x >= exit_x
	porter_fall = maxf(0.0, porter_fall - dt)
	elapsed += dt
	if coach_time >= 0.0:
		coach_time += dt
	# Combat time includes waiting for a tell. Between fights, only new progress
	# is counted in the route benchmark; returning to the frontier is exploration.
	if active or waiting_for_fall:
		effective += dt
	elif is_equal_approx(before_x, after_x):
		idle += dt
	elif after_x <= _frontier:
		backtrack += dt
	else:
		var progress_fraction := clampf((after_x - _frontier) / (after_x - before_x), 0, 1)
		effective += dt * progress_fraction
		backtrack += dt * (1.0 - progress_fraction)
	_frontier = maxf(_frontier, after_x)


func arrive(hero_x: float, visible_left := -1.0) -> bool:
	if active or flash > 0.0 or cleared == waves.size() or hero_x < float(waves[cleared].at):
		return false
	# Capture the actual view before smoothing; keep shake out of collision coordinates.
	arena_left = camera_target(hero_x, world_right) if visible_left < 0.0 else keep_hero_visible(visible_left, hero_x)
	arena_left = reserve_rear_space(arena_left, hero_x)
	# Park inside the captured view and keep the world position when the camera unlocks.
	if waves[cleared].get("coach", false) or (stage == CHAOMA_STOP and not is_district(stage) and cleared == waves.size() - 1):
		coach_x = arena_left + 840.0
	if segment_wave > 0 and cleared == segment_wave:
		segment_left = waves[cleared - 1].at
	active = true
	rear_pending = waves[cleared].has("rear")
	rear_notice = REAR_NOTICE if rear_pending else 0.0
	_record("encounter")
	return true


# Start after the last reinforcement and any finishing special have resolved.
func play_phone_call(dt: float) -> bool:
	if phone_phase == "":
		projectiles.clear()
		phone_phase = "look"
		return true
	_phone_elapsed += dt
	if _phone_elapsed >= 0.78 + 1.95:
		phone_phase = ""
		return false
	if _phone_elapsed >= 0.78:
		phone_phase = "call"
	return true


func play_port_clue(dt: float) -> bool:
	if port_phase == "":
		projectiles.clear()
	port_time += dt
	if stage == OUTLET_STOP:
		if port_time < 0.64:
			port_phase = "case"
		elif port_time < 1.52:
			port_phase = "manifest"
		elif port_time < 2.56:
			port_phase = "farewell"
		else:
			port_phase = "pickup"
		return port_time < 3.84
	if port_time < 0.68:
		port_phase = "badge"
	elif port_time < 1.44:
		port_phase = "flee"
	else:
		port_phase = "pickup"
	return port_time < 2.64


func play_ticket(dt: float) -> bool:
	ticket_time += dt
	return ticket_time < 2.8


func _reset_events() -> void:
	coach_time = -1.0
	coach_x = 0.0
	ticket_time = 0.0
	port_phase = ""
	port_time = 0.0
	port_pos = Vector2.ZERO
	carriage = Vector2.ZERO
	phone_pos = Vector2.ZERO
	phone_facing = 1
	phone_phase = ""
	_phone_elapsed = 0.0


func clear_wave() -> void:
	if is_district(stage):
		_reset_events()
	else:
		port_phase = ""
		carriage = Vector2.ZERO
	projectiles.clear()
	active = false
	arena_left = 0.0
	cleared += 1
	flash = 0.42
	_record("clear")


static func has_segments(stop: int) -> bool:
	return stop in [0, 1, 4, MUSEUM_PLAZA_STOP] or is_district(stop)


static func is_district(stop: int) -> bool:
	return stop in DISTRICT_STOPS


static func segment_starts(stop: int) -> Array:
	if is_district(stop):
		return District.STREETS[stop].starts
	return CITY_STARTS if has_segments(stop) else []


static func is_segment_start(stop: int, wave: int) -> bool:
	return wave > 0 and wave in segment_starts(stop)


static func segment_index(stop: int, cleared: int) -> int:
	var index := 0
	for start: int in segment_starts(stop):
		if start > cleared:
			break
		if start > 0:
			index += 1
	return index


static func layout_id(stop: int) -> String:
	if is_district(stop):
		return "district-%d-%d" % [stop, District.STREETS[stop].waves.size()]
	return "old-city-12"


static func known_layout(value: String) -> bool:
	if value in ["taichung-12", "old-city-12"]:
		return true
	for stop: int in DISTRICT_STOPS:
		if value == layout_id(stop):
			return true
	return false


static func segment_advance_at(stop: int, cleared: int) -> int:
	if stop == 0:
		return 50 if cleared >= 9 else 0
	if stop in [1, 4, MUSEUM_PLAZA_STOP]:
		return 50 if cleared >= 6 else 0
	return 50 if stop == OUTLET_STOP and is_district(stop) and cleared >= 12 else 0


# Base payment for the wave just cleared, before the elite and street bonuses.
static func wave_cash(stop: int, cleared: int) -> int:
	if is_district(stop):
		var street: Dictionary = District.STREETS[stop]
		return street.cash[0 if cleared == 1 else (2 if cleared == street.waves.size() else 1)]
	if has_segments(stop):
		return 60 if cleared == 1 else (10 if cleared == WAVES.size() else 20)
	if LONG_LAYOUTS.has(stop) and cleared == LONG_LAYOUTS[stop].groups.size() + 1:
		return 60
	return 60 if cleared == 1 else 30


func resume_segment(wave: int, advance: int) -> void:
	segment_wave = wave
	segment_advance = advance
	cleared = wave
	clear_advance = advance
	segment_left = START_X if wave == 0 else waves[wave - 1].at
	_frontier = segment_left


func restart() -> void:
	_record("retry")
	noise = 0
	jelly_box = Vector2.ZERO
	jelly_age = 0.0
	projectiles.clear()
	_reset_events()
	active = false
	arena_left = 0.0
	rear_notice = 0.0
	rear_pending = false
	flash = 0.0
	porter_fall = 0.0
	attempt += 1
	elapsed = 0.0
	effective = 0.0
	idle = 0.0
	backtrack = 0.0
	resume_segment(segment_wave, segment_advance)
	_opened = false


func finish(event: String) -> void:
	_record(event)


func _record(event: String) -> void:
	if OS.is_debug_build():
		print("[station] %s stage=%d attempt=%d wave=%d elapsed=%.3f effective=%.3f idle=%.3f backtrack=%.3f" % [
			event, stage, attempt, cleared + (1 if active else 0), elapsed, effective, idle, backtrack,
		])
