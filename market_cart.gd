extends RefCounted

const INK := "24172f"
const STEEL := "788fa0"
const BRIGHT_STEEL := "bfd7d1"
const GLASS := "bcefe2"
const CREAM := "fff0bb"

static func build(b, variant: int) -> void:
	var kind := posmod(variant, 3)
	var names: Array[String] = ["鹽酥雞", "糖葫蘆", "烤玉米"]
	var bodies: Array[String] = ["af363b", "ad325d", "9a4a29"]
	var panels: Array[String] = ["693145", "682341", "654035"]
	var red: Array[String] = ["e65339", "e44a54", "ef6f37"]
	var gold: Array[String] = ["ffca59", "ffd17a", "ffcb4d"]

	b.box(0, 0.40, -0.02, 2.68, 0.16, 1.39, INK)
	b.box(0, 0.83, -0.03, 2.54, 0.78, 1.32, bodies[kind])
	b.box(0, 1.25, 0.00, 2.71, 0.13, 1.48, INK)
	b.box(0, 1.33, 0.00, 2.66, 0.08, 1.45, BRIGHT_STEEL)
	b.box(0, 0.50, 0.02, 2.71, 0.08, 1.42, STEEL)
	b.box(0, 0.98, 0.64, 2.25, 0.35, 0.035, panels[kind])
	b.box(0, 1.14, 0.666, 2.24, 0.025, 0.015, gold[kind])
	b.sign(names[kind], 0.0, 0.985, 0.669, 1.93, 0.25, CREAM, panels[kind])

	for side: float in [-1.0, 1.0]:
		b.tube(side * 1.30, 0.285, -0.15, 0.282, 0.24, INK, "x", 12)
		b.tube(side * 1.428, 0.285, -0.15, 0.185, 0.035, "454057", "x", 12)
		b.tube(side * 1.451, 0.285, -0.15, 0.126, 0.030, STEEL, "x", 10)
		b.tube(side * 1.469, 0.285, -0.15, 0.058, 0.010, CREAM, "x", 8)
		b.box(side * 1.00, 0.26, 0.53, 0.19, 0.25, 0.14, STEEL)
		b.tube(side * 1.00, 0.12, 0.53, 0.117, 0.11, INK, "x", 10)
		b.box(side * 1.276, 0.88, 0.05, 0.025, 0.24, 0.94, panels[kind])
		b.box(side * 1.293, 0.92, 0.05, 0.032, 0.04, 0.51, STEEL)
		b.beam(Vector3(side * 1.23, 1.09, -0.60), Vector3(side * 1.23, 1.54, -0.76), 0.07, INK)
		b.box(side * 1.21, 1.55, -0.767, 0.43, 0.09, 0.08, "655c70")
		b.box(side * 1.29, 1.54, -0.28, 0.05, 0.08, 0.40, BRIGHT_STEEL)

	_reflectors(b)
	_awning(b, red[kind], gold[kind])
	_case(b)
	match kind:
		0: _fried_chicken(b)
		1: _candied_fruit(b)
		2: _corn(b)


static func _reflectors(b) -> void:
	for face: float in [-1.0, 1.0]:
		var z := 0.70 if face > 0.0 else -0.72
		b.box(0, 0.68, z, 2.60, 0.27, 0.034, INK)
		b.box(0, 0.68, z + face * 0.025, 2.51, 0.203, 0.02, "e84e39")
		for stripe in range(6):
			var x := -1.22 + float(stripe) * 0.399
			var plane := z + face * 0.037
			b.quad(Vector3(x, 0.581, plane), Vector3(x + 0.19, 0.581, plane),
				Vector3(x + 0.32, 0.779, plane), Vector3(x + 0.13, 0.779, plane), CREAM)
		for side: float in [-1.0, 1.0]:
			b.box(side * 1.29, 0.68, z, 0.125, 0.15, 0.072, "f6a448")
	for side: float in [-1.0, 1.0]:
		b.box(side * 1.30, 0.68, 0.0, 0.055, 0.26, 1.32, INK)
		b.box(side * 1.331, 0.68, 0.0, 0.022, 0.20, 1.22, "e05a42")
		for stripe in range(3):
			var z := -0.60 + float(stripe) * 0.40
			var x := side * 1.345
			b.quad(Vector3(x, 0.58, z), Vector3(x, 0.58, z + 0.19),
				Vector3(x, 0.78, z + 0.33), Vector3(x, 0.78, z + 0.14), CREAM)


static func _awning(b, red: String, gold: String) -> void:
	for side: float in [-1.0, 1.0]:
		for row: float in [-1.0, 1.0]:
			b.box(side * 1.21, 2.00, row * 0.57, 0.102, 1.36, 0.10, INK)
			b.box(side * 1.21, 2.14, row * 0.613, 0.045, 1.0, 0.022, "a77764")
		b.beam(Vector3(side * 1.43, 2.70, 0.80), Vector3(side * 1.43, 3.04, -0.13), 0.07, INK)
		b.beam(Vector3(side * 1.43, 3.04, -0.13), Vector3(side * 1.43, 2.76, -0.75), 0.07, INK)
		b.box(side * 1.20, 2.63, -0.05, 0.081, 0.081, 1.40, INK)

	for stripe in range(9):
		var x := -1.413 + float(stripe) * 0.314
		var right := x + 0.314
		var cloth := red if stripe % 2 == 0 else gold
		b.quad(Vector3(x, 2.72, 0.80), Vector3(right, 2.72, 0.80),
			Vector3(right, 3.055, -0.13), Vector3(x, 3.055, -0.13), cloth)
		b.quad(Vector3(x, 3.055, -0.13), Vector3(right, 3.055, -0.13),
			Vector3(right, 2.76, -0.75), Vector3(x, 2.76, -0.75), cloth)
		b.box(x + 0.157, 2.64, 0.79, 0.309, 0.18, 0.045, cloth)
		b.box(x + 0.157, 2.535, 0.79, 0.235, 0.055, 0.045, cloth)
		b.box(x + 0.157, 2.69, -0.754, 0.309, 0.15, 0.038, cloth)
	b.box(0, 3.055, -0.13, 2.87, 0.057, 0.066, gold)
	b.box(0, 2.59, 0.63, 2.60, 0.11, 0.13, INK)
	b.box(0, 2.53, 0.632, 2.49, 0.028, 0.085, CREAM)
	for x: float in [-1.22, -0.83, -0.42, 0.0, 0.42, 0.83, 1.22]:
		b.box(x, 2.48, 0.655, 0.061, 0.075, 0.061, "ffd06a")


static func _case(b) -> void:
	b.box(0, 1.41, 0.13, 2.38, 0.09, 0.94, INK)
	b.box(0, 1.46, 0.13, 2.30, 0.045, 0.87, "a27b62")
	b.box(0, 1.80, -0.365, 2.29, 0.71, 0.052, "453044")
	b.box(0, 2.17, 0.14, 2.40, 0.055, 0.97, "385962")
	b.box(0, 2.195, 0.14, 2.36, 0.025, 0.93, "89b6ae")
	b.box(0, 2.16, 0.624, 2.42, 0.06, 0.049, GLASS)
	b.box(0, 1.46, 0.625, 2.42, 0.05, 0.05, "719393")
	b.box(0, 2.10, -0.317, 2.13, 0.046, 0.029, "ffd393")
	b.box(0, 1.83, 0.635, 0.040, 0.71, 0.042, "6e9696")
	for side: float in [-1.0, 1.0]:
		for row: float in [-0.362, 0.619]:
			b.box(side * 1.164, 1.82, row, 0.075, 0.73, 0.074, "59818b")
		# Sparse highlights let the food remain visible through the glazed opening.
		var x := side * 1.207
		b.quad(Vector3(x, 1.65, 0.56), Vector3(x, 1.65, 0.47),
			Vector3(x, 2.125, 0.03), Vector3(x, 2.125, 0.14), GLASS)
		b.quad(Vector3(x, 1.85, 0.57), Vector3(x, 1.85, 0.53),
			Vector3(x, 2.125, 0.28), Vector3(x, 2.125, 0.32), "8abfc0")
		for streak in range(2):
			var left := side * 0.63 - 0.36 + float(streak) * 0.12
			b.quad(Vector3(left, 1.94, 0.65), Vector3(left + 0.038, 1.94, 0.65),
				Vector3(left + 0.197, 2.118, 0.65), Vector3(left + 0.141, 2.118, 0.65), GLASS)


static func _tray(b, x: float, z: float, width: float, depth: float, color: String) -> void:
	b.box(x, 1.49, z, width, 0.064, depth, color)
	for side: float in [-1.0, 1.0]:
		b.box(x + side * (width * 0.5 - 0.016), 1.54, z, 0.032, 0.07, depth, BRIGHT_STEEL)
		b.box(x, 1.54, z + side * (depth * 0.5 - 0.016), width, 0.07, 0.032, BRIGHT_STEEL)


static func _fried_chicken(b) -> void:
	_tray(b, -0.57, 0.15, 0.96, 0.69, "885047")
	_tray(b, 0.44, 0.15, 0.78, 0.69, "885047")
	var crusts: Array[String] = ["bd6233", "f0a448", "dd823b", "f8be62"]
	for row in range(3):
		for column in range(7):
			var x := -0.93 + float(column) * 0.118 + float(row % 2) * 0.036
			var z := -0.07 + float(row) * 0.175
			b.tube(x, 1.57 + float((column + row) % 3) * 0.018, z, 0.078, 0.139,
				crusts[(column * 3 + row) % crusts.size()], "y", 6)
	for x: float in [0.15, 0.40, 0.64]:
		b.box(x, 1.575, 0.20, 0.14, 0.087, 0.22, "cb7d36")
		b.box(x + 0.025, 1.63, 0.20, 0.13, 0.062, 0.16, "f7b951")
	for index in range(3):
		b.box(0.88 + float(index) * 0.06, 1.68, -0.13, 0.086, 0.38, 0.25, "dba96c")


static func _candied_fruit(b) -> void:
	_tray(b, 0.0, 0.09, 2.08, 0.74, "683a49")
	b.box(0, 1.70, -0.12, 2.02, 0.08, 0.13, "a76a67")
	for skewer in range(9):
		var x := -0.87 + float(skewer) * 0.218
		var high := float(skewer % 2) * 0.14
		b.beam(Vector3(x, 1.51, 0.34), Vector3(x, 2.11, -0.23), 0.026, "edc08a")
		for fruit in range(3):
			var y := 1.67 + float(fruit) * 0.133 + high
			var z := 0.34 - (y - 1.51) * 0.95
			var glaze := "de3e51" if skewer % 3 != 1 else "ff7252"
			b.tube(x, y, z, 0.079, 0.112, glaze, "y", 8)
			b.box(x - 0.021, y + 0.023, z + 0.077, 0.044, 0.035, 0.012, "ffc4a8")


static func _corn(b) -> void:
	b.box(0, 1.54, 0.08, 2.05, 0.15, 0.70, "433644")
	b.box(0, 1.62, 0.08, 1.94, 0.045, 0.61, "8e4a43")
	for bar in range(9):
		b.box(-0.90 + float(bar) * 0.224, 1.655, 0.08, 0.028, 0.023, 0.63, "9e8175")
	for cob in range(6):
		var x := -0.80 + float(cob) * 0.32
		var y := 1.73 + float(cob % 2) * 0.044
		b.tube(x, y, 0.105, 0.088, 0.42, "d99038", "z", 8)
		for kernels in range(5):
			var z := -0.065 + float(kernels) * 0.072
			var band := "ffd165" if (kernels + cob) % 3 != 1 else "c47735"
			b.tube(x, y + 0.011, z, 0.091, 0.056, band, "z", 8)
		b.tube(x, y, -0.159, 0.030, 0.138, "a88f63", "z", 6)
