extends RefCounted

const OUTLINE := "281b35"
const GOLD := "fbc467"
const CREAM := "ffe4a8"
const STEEL := "647f8a"
const NAMES := ["泡沫紅茶", "古早味刨冰", "現滷滷味", "香酥雞排"]
const MENUS := ["紅茶・奶茶", "紅豆・花生", "豆干・米血", "雞排・甜不辣"]
const CANVAS := ["ca453b", "267e76", "ae521e", "bc333e"]
const CANVAS_LIGHT := ["f3aa58", "8ed8b7", "efb357", "fbcd72"]
const ENAMEL := ["8e3443", "286361", "744333", "88364a"]

static func build(b, variant: int) -> void:
	var style := posmod(variant, NAMES.size())
	var awning: String = CANVAS[style]
	var stripe: String = CANVAS_LIGHT[style]
	var enamel: String = ENAMEL[style]

	# Low platform and a recessed cart with open service windows on three sides.
	b.box(0, 0.07, -0.06, 5.2, 0.14, 3.1, OUTLINE)
	b.box(0, 0.17, -0.06, 5.04, 0.08, 2.96, "6d4852")
	b.box(0, 0.68, 0.49, 4.65, 0.98, 1.64, OUTLINE)
	b.box(0, 0.69, 0.53, 4.49, 0.78, 1.61, enamel)
	b.box(0, 1.17, 0.53, 4.82, 0.13, 1.84, OUTLINE)
	b.box(0, 1.25, 0.53, 4.74, 0.1, 1.78, CREAM)
	b.box(0, 1.205, 1.44, 4.62, 0.04, 0.05, GOLD)
	for x in [-1.51, 0.0, 1.51]:
		b.box(x, 0.7, 1.349, 1.4, 0.59, 0.025, stripe)
		b.box(x, 0.70, 1.37, 1.26, 0.44, 0.026, enamel)
		b.box(x, 0.7, 1.39, 0.13, 0.13, 0.025, GOLD)
	for side in [-1.0, 1.0]:
		b.box(side * 2.34, 0.7, 0.52, 0.07, 0.62, 1.45, stripe)
		b.box(side * 2.39, 0.7, 0.52, 0.045, 0.44, 1.32, enamel)
		for z in [0.09, 0.52, 0.95]:
			b.box(side * 2.42, 0.7, z, 0.04, 0.13, 0.09, GOLD)
		for z in [-1.36, 1.29]:
			b.box(side * 2.41, 1.78, z, 0.16, 3.14, 0.16, OUTLINE)
			b.box(side * 2.41, 1.95, z + 0.082, 0.055, 2.65, 0.028, stripe)
			b.box(side * 2.41, 0.39, z, 0.23, 0.25, 0.23, enamel)
		b.box(side * 2.41, 3.12, -0.04, 0.17, 0.18, 2.83, OUTLINE)
		b.lantern(side * 2.34, 2.74, 1.51, 0.21, "e94b36")
		b.lantern(side * 2.41, 2.75, -0.77, 0.17, "e78334")

	b.box(0, 1.35, -1.4, 4.69, 2.26, 0.11, "4a3451")
	b.box(0, 2.25, -1.326, 4.55, 0.92, 0.05, enamel)
	for x in [-1.7, -0.56, 0.56, 1.7]:
		b.box(x, 2.25, -1.29, 0.93, 0.67, 0.045, "a66d59")
		b.box(x, 2.36, -1.25, 0.79, 0.07, 0.044, stripe)
		for offset in [-0.23, 0.0, 0.23]:
			b.box(x + offset, 2.18, -1.25, 0.12, 0.052, 0.044, "e5ae70")
	b.box(0, 1.56, -1.13, 4.45, 0.11, 0.48, "725053")
	b.box(0, 3.09, 1.23, 4.51, 0.19, 0.25, "372338")
	b.box(0, 2.975, 1.24, 3.56, 0.09, 0.17, "ffbd64")
	b.box(0, 2.93, 1.24, 3.44, 0.03, 0.13, "ffe7a6")

	# Each strip falls from the ridge to the eaves, finishing in a scalloped hem.
	var strip_width := 5.52 / 12.0
	for i in range(12):
		var x: float = -2.76 + i * strip_width
		var end := x + strip_width
		var cloth: String = awning if i % 2 == 0 else stripe
		b.quad(Vector3(x, 3.91, -0.25), Vector3(end, 3.91, -0.25),
			Vector3(end, 3.31, 1.69), Vector3(x, 3.31, 1.69), cloth)
		b.quad(Vector3(x, 3.91, -0.25), Vector3(end, 3.91, -0.25),
			Vector3(end, 3.36, -1.72), Vector3(x, 3.36, -1.72), cloth)
		b.box(x + strip_width * 0.5, 3.225, 1.684, strip_width, 0.21, 0.11, cloth)
		b.box(x + strip_width * 0.5, 3.096, 1.686, strip_width * 0.72, 0.06, 0.106, cloth)
		b.box(x + strip_width * 0.5, 3.048, 1.688, strip_width * 0.42, 0.04, 0.108, cloth)
	for side in [-1.0, 1.0]:
		var x: float = side * 2.76
		b.beam(Vector3(x, 3.35, -1.72), Vector3(x, 3.91, -0.25), 0.08, OUTLINE)
		b.beam(Vector3(x, 3.91, -0.25), Vector3(x, 3.32, 1.68), 0.08, OUTLINE)
		b.quad(Vector3(x, 3.91, -0.25), Vector3(x, 3.32, 1.68),
			Vector3(x, 3.21, 1.68), Vector3(x, 3.21, -0.25), awning)
		b.quad(Vector3(x, 3.36, -1.72), Vector3(x, 3.91, -0.25),
			Vector3(x, 3.21, -0.25), Vector3(x, 3.21, -1.72), awning)
		b.box(x, 3.24, -0.02, 0.075, 0.075, 3.39, stripe)
	b.box(0, 3.93, -0.25, 5.59, 0.09, 0.14, OUTLINE)

	# A lightbox above the scallops and a small suspended menu in the service bay.
	for x in [-1.38, 1.38]:
		b.beam(Vector3(x, 3.4, 1.14), Vector3(x, 4.05, 1.63), 0.11, OUTLINE)
	b.box(0, 3.88, 1.63, 3.76, 0.83, 0.26, OUTLINE)
	b.box(0, 3.9, 1.772, 3.58, 0.7, 0.039, GOLD)
	b.sign(NAMES[style], 0, 3.9, 1.799, 3.39, 0.56, "fff1ae", enamel)
	for x in [0.95, 1.75]:
		b.box(x, 2.78, 1.24, 0.036, 0.33, 0.04, "62424a")
	b.box(1.35, 2.49, 1.24, 1.27, 0.36, 0.1, OUTLINE)
	b.sign(MENUS[style], 1.35, 2.49, 1.299, 1.17, 0.27, "6c3439", CREAM)

	_vendor(b, stripe)
	_goods(b, style)

static func _vendor(b, apron: String) -> void:
	var x := -0.55
	b.box(x - 0.11, 0.57, -0.61, 0.18, 0.72, 0.21, "37354b")
	b.box(x + 0.11, 0.57, -0.61, 0.18, 0.72, 0.21, "37354b")
	b.box(x, 1.27, -0.61, 0.54, 0.61, 0.31, "625064")
	b.box(x, 1.29, -0.443, 0.40, 0.53, 0.05, apron)
	b.box(x, 1.55, -0.409, 0.19, 0.09, 0.027, CREAM)
	b.box(x, 1.66, -0.60, 0.14, 0.17, 0.14, "b87959")
	b.box(x, 1.87, -0.62, 0.29, 0.38, 0.27, "d9976d")
	b.box(x, 1.86, -0.73, 0.30, 0.34, 0.07, "583c48")
	b.box(x, 2.05, -0.61, 0.33, 0.10, 0.30, apron)
	b.box(x, 2.00, -0.46, 0.32, 0.05, 0.18, apron)
	for side in [-1.0, 1.0]:
		b.box(x + side * 0.068, 1.90, -0.477, 0.035, 0.04, 0.018, OUTLINE)
		b.beam(Vector3(x + side * 0.27, 1.47, -0.61),
			Vector3(x + side * 0.37, 1.29, -0.45), 0.16, "625064")
		b.beam(Vector3(x + side * 0.37, 1.29, -0.45),
			Vector3(x + side * 0.34, 1.38, -0.10), 0.12, "d9976d")

static func _goods(b, style: int) -> void:
	match style:
		0:
			for i in range(3):
				var x := -1.75 + i * 0.49
				b.tube(x, 1.56, 0.51, 0.207, 0.52, "b46838")
				b.tube(x, 1.81, 0.51, 0.22, 0.06, CREAM)
				b.tube(x, 1.88, 0.51, 0.055, 0.08, GOLD)
				b.box(x, 1.58, 0.716, 0.13, 0.14, 0.026, "f4c36d")
			for i in range(6):
				var x := 0.4 + i * 0.26
				b.tube(x, 1.43, 1.01, 0.09, 0.26, "df9749")
				b.tube(x, 1.565, 1.01, 0.096, 0.038, CREAM)
				b.beam(Vector3(x, 1.57, 1.01), Vector3(x + 0.05, 1.76, 1.01), 0.024, "d34943")
		1:
			b.box(-1.48, 1.51, 0.48, 0.76, 0.42, 0.65, "4c9d89")
			b.box(-1.48, 1.85, 0.33, 0.65, 0.42, 0.36, "85b6a3")
			b.tube(-1.48, 2.02, 0.52, 0.26, 0.23, "c2e1cf", "z", 12)
			b.tube(-1.48, 1.52, 0.76, 0.24, 0.12, STEEL)
			b.tube(-1.48, 1.61, 0.76, 0.16, 0.11, "ddf3dd")
			var toppings := ["b6564b", "952e4b", "e0a74b", "63846a"]
			for i in range(4):
				var x := 0.26 + i * 0.45
				b.tube(x, 1.42, 0.98, 0.18, 0.23, STEEL)
				b.tube(x, 1.535, 0.98, 0.14, 0.03, toppings[i])
				b.beam(Vector3(x, 1.55, 0.98), Vector3(x + 0.11, 1.76, 0.84), 0.034, CREAM)
		2:
			var braised := ["bc7846", "825149", "dca05f"]
			for i in range(3):
				var x := -1.41 + i * 1.37
				b.box(x, 1.38, 0.87, 1.14, 0.19, 0.52, STEEL)
				b.box(x, 1.48, 0.87, 1.02, 0.035, 0.42, "503240")
				for row in range(2):
					for col in range(4):
						b.box(x - 0.36 + col * 0.24, 1.54, 0.76 + row * 0.21,
							0.19, 0.10, 0.147, braised[i])
			b.tube(-1.63, 1.55, 0.24, 0.35, 0.46, "708a86")
			b.tube(-1.63, 1.80, 0.24, 0.36, 0.07, "b3bb9e")
			b.box(-1.63, 1.88, 0.24, 0.18, 0.09, 0.08, OUTLINE)
		3:
			b.box(-1.44, 1.48, 0.55, 1.16, 0.35, 0.95, STEEL)
			b.box(-1.44, 1.666, 0.55, 0.98, 0.04, 0.70, "63454a")
			b.box(-1.44, 1.557, 1.045, 0.39, 0.10, 0.04, "342e47")
			b.tube(-1.4, 1.558, 1.075, 0.027, 0.031, "ff6d41", "z")
			b.box(0.77, 1.38, 0.88, 1.7, 0.16, 0.65, STEEL)
			b.box(0.77, 1.474, 0.88, 1.59, 0.035, 0.55, "624451")
			for i in range(5):
				var x := 0.16 + i * 0.31
				b.box(x, 1.56, 0.87, 0.25, 0.14, 0.38, "db8a3a")
				b.box(x + 0.015, 1.63, 0.85, 0.16, 0.054, 0.27, GOLD)
				b.box(x - 0.044, 1.663, 0.90, 0.056, 0.017, 0.059, "ba6430")
			for i in range(3):
				b.box(1.72 + i * 0.11, 1.54, 0.27, 0.085, 0.46, 0.38, CREAM)
