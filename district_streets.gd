extends RefCounted

# Segment starts count cleared waves. Cash is per first, middle and last
# wave, excluding the elite, street clear and optional errand.
const STREETS := {
	7: {
		"starts": [0, 3, 6, 9], "limit": 6, "cash": [60, 20, 25], "fixture": "vending",
		"waves": [
			{"landmark": "入口廣場", "surface": "tile", "intro": "百貨搬運機", "foes": ["mall_loader"]},
			{"landmark": "百貨騎樓", "surface": "tile", "foes": ["melee", "dash"], "alternates": ["heavy", "dash"]},
			{"landmark": "配送車道", "surface": "asphalt", "cargo": "box", "foes": ["loader", "melee"], "rear": ["dash", "melee"]},

			{"landmark": "霓虹唱片行", "surface": "tile", "foes": ["speaker", "dash", "melee"]},
			{"landmark": "百貨側門", "surface": "asphalt", "elite": "elite_loader", "foes": ["elite_loader", "heavy", "melee"]},
			{"landmark": "騎樓電玩", "surface": "tile", "foes": ["dash", "melee", "speaker"], "rear": ["melee", "dash"]},

			{"landmark": "地下街入口", "surface": "tunnel", "foes": ["guard", "dash", "heavy"]},
			{"landmark": "置物櫃", "surface": "tile", "foes": ["loader", "melee", "dash"], "rear": ["melee", "dash"]},
			{"landmark": "地下街出口", "surface": "tunnel", "foes": ["heavy", "skater", "dash"], "alternates": ["loader", "melee"]},

			{"landmark": "午夜音樂鐘", "surface": "tile", "intro": "午夜櫥窗女王", "midnight": true, "foes": ["queen", "mannequin", "melee"]},
			{"landmark": "管風琴廣場", "surface": "asphalt", "cargo": "cart", "foes": ["guard", "dash", "loader", "melee", "heavy"], "rear": ["dash", "melee"]},
			{"landmark": "百貨正門", "surface": "tile", "intro": "百貨保全隊長", "guardian": true, "hp": 320, "foes": ["captain", "melee"], "delays": [6.0]},
		],
	},
	10: {
		"starts": [0, 3, 6, 10], "limit": 6, "cash": [70, 25, 18], "fixture": "cone",
		"waves": [
			{"landmark": "玻璃入口", "surface": "tile", "intro": "保全巡邏機", "foes": ["patrol"]},
			{"landmark": "百貨廣場", "surface": "asphalt", "foes": ["heavy", "melee"], "alternates": ["dash", "skater"]},
			{"landmark": "配送區", "surface": "asphalt", "cargo": "box", "foes": ["patrol", "melee", "loader"]},

			{"landmark": "施工圍籬", "surface": "asphalt", "foes": ["heavy", "dash"], "rear": ["skater", "melee"]},
			{"landmark": "保全亭", "surface": "tile", "foes": ["pom", "skater", "guard"]},
			{"landmark": "進貨倉門", "surface": "tunnel", "foes": ["heavy", "loader", "dash"], "rear": ["melee", "dash"]},

			{"landmark": "精品街", "surface": "tile", "foes": ["shopper", "skater", "guard"]},
			{"landmark": "配送側門", "surface": "asphalt", "foes": ["patrol", "heavy", "melee"], "rear": ["skater", "dash"]},
			{"landmark": "珠寶櫥窗", "surface": "tile", "elite": "madam", "foes": ["madam", "guard"], "alternates": ["heavy", "loader"]},
			{"landmark": "玻璃迴廊", "surface": "tunnel", "foes": ["dash", "pom", "skater", "shopper"]},

			{"landmark": "候車灣", "surface": "asphalt", "foes": ["patrol", "skater", "heavy"], "rear": ["melee", "dash"]},
			{"landmark": "時尚廣場", "surface": "tile", "cargo": "cart", "foes": ["guard", "heavy", "patrol", "pom", "melee"], "rear": ["dash", "skater"]},
			{"landmark": "精品櫃", "surface": "tile", "intro": "精品櫃王", "guardian": true, "hp": 340, "foes": ["boutique"]},
		],
	},
	13: {
		"starts": [0, 3, 7, 11], "limit": 7, "cash": [65, 23, 22], "fixture": "scooter",
		"waves": [
			{"landmark": "客運大廳", "surface": "tile", "intro": "客運拖車機", "foes": ["tow"]},
			{"landmark": "候車棚", "surface": "asphalt", "foes": ["dash", "heavy", "melee"], "rear": ["melee", "dash"]},
			{"landmark": "客運側門", "surface": "tile", "cargo": "box", "foes": ["patrol", "dash", "melee"], "alternates": ["heavy", "dash"]},

			{"landmark": "客運維修廠", "surface": "tunnel", "foes": ["tow", "heavy", "melee", "dash"]},
			{"landmark": "拖車道", "surface": "asphalt", "foes": ["dash", "patrol", "tow"], "rear": ["dash", "melee"]},
			{"landmark": "修車棚", "surface": "tunnel", "foes": ["heavy", "melee", "loader", "dash"]},
			{"landmark": "車道口", "surface": "asphalt", "foes": ["tow", "dash", "patrol", "melee"], "rear": ["melee", "dash"]},

			{"landmark": "售票大廳", "surface": "tile", "foes": ["heavy", "dash", "melee", "guard"]},
			{"landmark": "驗票口", "surface": "tunnel", "foes": ["dash", "patrol", "heavy"], "rear": ["dash", "melee"]},
			{"landmark": "聯排月台", "surface": "asphalt", "coach": true, "elite": "ghost_driver", "foes": ["heavy", "dash", "ghost_driver"]},
			{"landmark": "轉乘走廊", "surface": "tile", "foes": ["melee", "dash", "dash", "heavy"]},

			{"landmark": "夜間車道", "surface": "asphalt", "foes": ["tow", "dash", "heavy", "patrol"], "rear": ["melee", "dash"]},
			{"landmark": "月台入口", "surface": "tunnel", "cargo": "cart", "foes": ["patrol", "melee", "dash", "heavy", "tow", "dash"], "rear": ["dash", "melee"]},
			{"landmark": "第零月台", "surface": "tile", "intro": "末班車長", "guardian": true, "hp": 350, "foes": ["conductor"]},
		],
	},
	16: {
		"starts": [0, 3, 7, 11], "limit": 7, "cash": [65, 23, 22], "fixture": "hydrant",
		"waves": [
			{"landmark": "醫院門口", "surface": "tile", "intro": "失控運送床", "foes": ["gurney"]},
			{"landmark": "急診車道", "surface": "asphalt", "foes": ["tow", "melee", "dash"], "alternates": ["heavy", "dash"]},
			{"landmark": "掛號廳", "surface": "tile", "cargo": "box", "foes": ["gurney", "dash", "heavy"], "rear": ["melee", "dash"]},

			{"landmark": "藥局街", "surface": "asphalt", "foes": ["melee", "loader", "heavy", "dash"]},
			{"landmark": "家庭診所", "surface": "tile", "foes": ["gurney", "dash", "melee"], "rear": ["heavy", "dash"]},
			{"landmark": "領藥窗口", "surface": "tile", "foes": ["heavy", "dash", "patrol", "melee"]},
			{"landmark": "接駁廊道", "surface": "tunnel", "foes": ["loader", "heavy", "dash", "gurney"], "rear": ["dash", "melee"]},

			{"landmark": "救護車庫", "surface": "tunnel", "foes": ["tow", "patrol", "dash", "melee"]},
			{"landmark": "醫院側門", "surface": "asphalt", "foes": ["gurney", "melee", "dash"], "rear": ["melee", "heavy"]},
			{"landmark": "零號診間", "surface": "tile", "elite": "kiosk", "foes": ["kiosk", "dash", "heavy"], "alternates": ["loader", "melee"]},
			{"landmark": "地下通道", "surface": "tunnel", "foes": ["patrol", "dash", "heavy", "melee"]},

			{"landmark": "急診坡道", "surface": "asphalt", "foes": ["gurney", "melee", "dash", "patrol"], "rear": ["dash", "melee"]},
			{"landmark": "急診前廊", "surface": "tile", "cargo": "cart", "foes": ["gurney", "heavy", "dash", "melee", "loader", "dash"], "rear": ["melee", "dash"]},
			{"landmark": "急診入口", "surface": "tile", "intro": "暴走護理長", "guardian": true, "hp": 330, "foes": ["nurse", "dash"], "delays": [6.0]},
		],
	},
	19: {
		"starts": [0, 4, 8, 12], "limit": 8, "cash": [70, 27, 20], "fixture": "sign",
		"waves": [
			{"landmark": "夜間食街", "surface": "tile", "intro": "暴走外送機", "foes": ["courier"]},
			{"landmark": "餐館街", "surface": "asphalt", "foes": ["pearl", "melee", "heavy", "dash"]},
			{"landmark": "窄巷", "surface": "tunnel", "cargo": "box", "foes": ["courier", "heavy", "dash"], "rear": ["dash", "melee"]},
			{"landmark": "餐館側門", "surface": "tile", "foes": ["loader", "gurney", "melee"], "alternates": ["dash", "heavy"]},

			{"landmark": "雞腳凍攤", "surface": "tile", "foes": ["stall", "melee", "dash", "heavy"]},
			{"landmark": "蒸籠街", "surface": "asphalt", "foes": ["courier", "patrol", "melee"], "rear": ["dash", "heavy"]},
			{"landmark": "取餐處", "surface": "tile", "foes": ["pearl", "dash", "melee", "courier"]},
			{"landmark": "夜間廣場", "surface": "asphalt", "foes": ["heavy", "stall", "dash", "patrol"], "rear": ["melee", "dash"]},

			{"landmark": "早餐街", "surface": "asphalt", "foes": ["courier", "dash", "loader", "heavy"]},
			{"landmark": "豆漿店", "surface": "tile", "foes": ["heavy", "dash", "pearl"], "rear": ["melee", "dash"]},
			{"landmark": "外送亭", "surface": "tile", "foes": ["tow", "dash", "heavy", "courier", "melee"]},
			{"landmark": "商圈出口", "surface": "asphalt", "foes": ["stall", "courier", "melee"], "rear": ["dash", "melee"]},

			{"landmark": "迎風坡", "surface": "asphalt", "foes": ["pearl", "heavy", "dash", "stall", "melee"]},
			{"landmark": "茶樓廣場", "surface": "tile", "cargo": "cart", "foes": ["courier", "heavy", "dash", "melee", "pearl", "stall", "dash"], "rear": ["dash", "melee"]},
			{"landmark": "日出茶樓", "surface": "tile", "intro": "雞腳凍大王", "guardian": true, "hp": 350, "elite": "jelly", "foes": ["jelly"]},
		],
	},
	22: {
		"starts": [0, 4, 8, 12], "limit": 8, "cash": [70, 27, 20], "fixture": "bin",
		"waves": [
			{"landmark": "校門", "surface": "tile", "intro": "校園廣播機", "foes": ["broadcast"]},
			{"landmark": "校園步道", "surface": "asphalt", "foes": ["broadcast", "dash", "melee", "heavy"]},
			{"landmark": "校園側門", "surface": "asphalt", "cargo": "box", "foes": ["patrol", "heavy", "dash"], "rear": ["dash", "melee"]},
			{"landmark": "紅磚教室", "surface": "tile", "foes": ["courier", "patrol", "dash"], "alternates": ["heavy", "melee"]},

			{"landmark": "社團街", "surface": "asphalt", "foes": ["speaker", "melee", "heavy", "dash"]},
			{"landmark": "廣播廣場", "surface": "tile", "foes": ["broadcast", "speaker", "melee"], "rear": ["dash", "melee"]},
			{"landmark": "教室走道", "surface": "tunnel", "foes": ["gurney", "heavy", "dash", "loader"]},
			{"landmark": "活動中心", "surface": "tile", "foes": ["guard", "broadcast", "dash", "melee"], "rear": ["melee", "dash"]},

			{"landmark": "操場", "surface": "asphalt", "foes": ["dash", "patrol", "heavy", "courier"]},
			{"landmark": "體育館", "surface": "tile", "foes": ["speaker", "heavy", "dash", "melee"], "rear": ["dash", "melee"]},
			{"landmark": "看臺下", "surface": "tunnel", "foes": ["broadcast", "melee", "heavy", "dash"]},
			{"landmark": "山路廣場", "surface": "asphalt", "foes": ["melee", "dash", "heavy", "patrol"], "rear": ["dash", "melee"]},

			{"landmark": "蓋夏圖書館", "surface": "tile", "elite": "guardian", "foes": ["guardian", "melee", "dash"], "alternates": ["tow", "courier"]},
			{"landmark": "館前廣場", "surface": "asphalt", "cargo": "cart", "foes": ["broadcast", "speaker", "dash", "heavy", "patrol", "melee", "dash"], "rear": ["dash", "melee"]},
			{"landmark": "圖書館前廊", "surface": "tile", "intro": "社團總召", "guardian": true, "hp": 340, "foes": ["chief", "dash", "melee"], "delays": [6.0, 0.6]},
		],
	},
	29: {
		"starts": [0, 4, 8, 12], "limit": 8, "cash": [70, 26, 18], "fixture": "cardboard",
		"waves": [
			{"landmark": "商場入口", "surface": "tile", "intro": "提袋購物客", "foes": ["shopper"]},
			{"landmark": "露天步道", "surface": "asphalt", "foes": ["skater", "shopper", "melee", "dash"]},
			{"landmark": "商場側門", "surface": "tile", "cargo": "box", "foes": ["shopper", "guard", "dash"], "rear": ["skater", "melee"]},
			{"landmark": "購物廣場", "surface": "asphalt", "foes": ["patrol", "heavy", "shopper"], "alternates": ["melee", "skater"]},

			{"landmark": "購物街", "surface": "tile", "foes": ["skater", "dash", "shopper", "melee"]},
			{"landmark": "購物步道", "surface": "asphalt", "foes": ["skater", "skater", "heavy", "loader"], "rear": ["dash", "melee"]},
			{"landmark": "海景商店", "surface": "tile", "foes": ["patrol", "guard", "shopper", "dash"]},
			{"landmark": "港景迴廊", "surface": "tunnel", "foes": ["melee", "skater", "shopper"], "rear": ["dash", "skater"]},

			{"landmark": "海港步道", "surface": "asphalt", "foes": ["loader", "shopper", "dash", "heavy"]},
			{"landmark": "船錨廣場", "surface": "tile", "foes": ["guard", "melee", "skater", "patrol"], "rear": ["melee", "dash"]},
			{"landmark": "第37號車廂", "surface": "tile", "cargo": "cart", "elite": "passenger", "foes": ["passenger", "skater", "shopper"], "alternates": ["skater", "patrol"]},
			{"landmark": "臨港出口", "surface": "asphalt", "foes": ["dash", "heavy", "melee", "skater"]},

			{"landmark": "遊樂碼頭", "surface": "asphalt", "foes": ["skater", "shopper", "guard", "loader"], "rear": ["dash", "melee"]},
			{"landmark": "港景廣場", "surface": "tile", "cargo": "cart", "foes": ["shopper", "patrol", "skater", "dash", "loader", "melee", "heavy"], "rear": ["skater", "dash"]},
			{"landmark": "摩天輪", "surface": "tile", "intro": "失控購物狂", "guardian": true, "hp": 370, "foes": ["shopper_king"]},
		],
	},
	25: {
		"starts": [0, 4, 8, 12], "limit": 8, "cash": [70, 27, 20], "fixture": "crate",
		"waves": [
			{"landmark": "通行閘", "surface": "asphalt", "intro": "重型貨櫃機", "foes": ["container"]},
			{"landmark": "等候道", "surface": "asphalt", "foes": ["cart", "heavy", "dash"], "rear": ["melee", "dash"]},
			{"landmark": "貨櫃車道", "surface": "tunnel", "cargo": "box", "foes": ["dash", "patrol", "gurney", "heavy"]},
			{"landmark": "貨櫃區", "surface": "asphalt", "foes": ["container", "melee", "loader"], "alternates": ["dash", "heavy"]},

			{"landmark": "海關檢查哨", "surface": "tile", "foes": ["patrol", "guard", "melee", "dash"]},
			{"landmark": "貨檢側門", "surface": "asphalt", "foes": ["broadcast", "dash", "heavy", "cart"], "rear": ["dash", "melee"]},
			{"landmark": "貨檢區", "surface": "tunnel", "foes": ["courier", "tow", "loader", "melee"]},
			{"landmark": "海關出口", "surface": "tile", "foes": ["container", "heavy", "dash"], "rear": ["melee", "dash"]},

			{"landmark": "貨櫃堆場", "surface": "asphalt", "foes": ["container", "dash", "heavy", "patrol"]},
			{"landmark": "裝卸月台", "surface": "tile", "foes": ["loader", "tow", "melee", "dash"], "rear": ["melee", "dash"]},
			{"landmark": "港區車道", "surface": "asphalt", "elite": "son", "foes": ["son", "heavy", "dash"], "alternates": ["stall", "tow"]},
			{"landmark": "港區出口", "surface": "tunnel", "foes": ["broadcast", "cart", "patrol", "courier"]},

			{"landmark": "碼頭入口", "surface": "asphalt", "foes": ["container", "dash", "loader", "heavy"], "rear": ["melee", "dash"]},
			{"landmark": "起重機下", "surface": "tunnel", "cargo": "cart", "foes": ["container", "dash", "melee", "patrol", "tow", "heavy", "courier"], "rear": ["dash", "melee"]},
			{"landmark": "吊鉤碼頭", "surface": "asphalt", "intro": "碼頭工頭", "guardian": true, "hp": 380, "foes": ["foreman"]},
		],
	},
}
