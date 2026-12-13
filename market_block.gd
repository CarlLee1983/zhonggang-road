extends RefCounted

const HEIGHTS := [11.4, 12.8, 10.8, 13.6]
const WALLS := ["28263e", "302841", "222c42", "262337"]
const TRIMS := ["4d465d", "59465e", "455468", "4e435a"]
const NAMES := ["豪華戲院", "電子遊藝", "冰宮", "唱片行"]
const INKS := ["ff775b", "ffd451", "6ce6ed", "fb83ba"]
const SIGN_CASES := ["6c2037", "693e31", "244b64", "54234f"]


static func build(b, variant: int) -> void:
	var style: int = posmod(variant, HEIGHTS.size())
	var height: float = HEIGHTS[style]
	var wall: String = WALLS[style]
	var trim: String = TRIMS[style]
	# Upper stories project over the open public arcade.
	b.box(0.0, (height + 3.25) * 0.5, 0.0, 10.1, height - 3.25, 7.0, wall)
	b.box(0.0, 1.62, -0.84, 10.1, 3.24, 5.32, wall)
	b.box(0.0, 0.06, 2.64, 10.1, 0.12, 1.72, "514452")
	b.box(0.0, 3.22, 0.0, 10.1, 0.27, 7.0, trim)
	b.box(0.0, 3.04, 3.22, 10.1, 0.09, 0.52, "202035")
	b.box(0.0, 3.06, 2.11, 10.1, 0.12, 0.54, "343148")
	for column: int in range(4):
		var x: float = -4.70 + float(column) * (9.40 / 3.0)
		b.box(x, 1.61, 3.18, 0.49, 3.22, 0.50, trim)
		b.box(x, 0.28, 3.18, 0.66, 0.56, 0.62, "252337")
		b.box(x, 2.91, 3.18, 0.64, 0.22, 0.63, "54485d")
	for bay: int in range(3):
		var x: float = -3.14 + float(bay) * 3.14
		b.box(x, 1.40, 1.84, 2.62, 2.55, 0.09, "1b1928")
		b.box(x, 1.34, 1.90, 2.38, 2.34, 0.09, "353141")
		for slat: int in range(7):
			b.box(x, 0.34 + float(slat) * 0.34, 1.96, 2.37, 0.036, 0.04, "494051")
		b.box(x, 2.95, 2.44, 1.18, 0.09, 0.22, "3d3040")
		b.box(x, 2.89, 2.44, 0.94, 0.055, 0.13, "ad744d")

	var floor_count: int = 3 if height < 13.0 else 4
	var story: float = (height - 3.42) / float(floor_count)
	for level: int in range(floor_count):
		var elevation: float = 3.42 + story * float(level)
		b.box(0.0, elevation + 0.05, 3.51, 10.1, 0.10, 0.12, trim)
		for bay: int in range(3):
			var x: float = -3.14 + float(bay) * 3.14
			var glow: int = (level * 2 + bay + style) % 5
			_window(b, x, elevation + 1.23, style, glow, level == 0)
			if (level + bay + style) % 3 == 1:
				_air_unit(b, x + 0.95, elevation + 0.52, 3.63)
	for pier: int in range(4):
		var x: float = -4.95 + float(pier) * 3.30
		b.box(x, (height + 3.4) * 0.5, 3.50, 0.16, height - 3.4, 0.19, trim)
	b.box(0.0, (height + 3.5) * 0.5, 3.63, 0.076, height - 3.5, 0.08, "676071")
	b.box(0.0, 3.57, 3.49, 10.1, 0.06, 0.05, "191c2b")
	_roof(b, height, style, trim)
	_blade_sign(b, style)


static func _window(b, x: float, y: float, style: int, glow: int, lower_floor: bool) -> void:
	var w: float = 1.86 if style == 2 else 2.10
	b.box(x, y, 3.53, w + 0.18, 1.51, 0.14, "171925")
	b.box(x, y, 3.59, w + 0.08, 1.38, 0.10, TRIMS[style])
	var glass: String = "dda76d" if glow == 0 else "60494f" if glow == 1 else "242a41"
	var inner: String = "ad7857" if glow == 0 else "413547" if glow == 1 else "292f47"
	b.box(x, y, 3.65, w - 0.12, 1.19, 0.036, glass)
	b.box(x + w * 0.22, y, 3.68, w * 0.44, 1.18, 0.03, inner)
	b.box(x, y, 3.70, 0.066, 1.27, 0.06, "222132")
	b.box(x, y - 0.31, 3.70, w, 0.058, 0.06, "222132")
	b.box(x, y - 0.73, 3.64, w + 0.36, 0.14, 0.31, TRIMS[style])
	if lower_floor and (style == 1 or style == 3):
		for grille: int in [-1, 1]:
			b.box(x + float(grille) * (w / 6.0), y - 0.38, 3.77, 0.031, 0.64, 0.037, "3c3448")
		b.box(x, y - 0.07, 3.77, w, 0.048, 0.06, "3c3448")


static func _air_unit(b, x: float, y: float, z: float) -> void:
	b.box(x, y, z, 0.61, 0.36, 0.36, "686775")
	b.box(x - 0.03, y, z + 0.19, 0.33, 0.27, 0.035, "323043")
	for vent: int in range(3):
		b.box(x - 0.03, y - 0.075 + 0.075 * float(vent), z + 0.214, 0.25, 0.024, 0.024, "56576a")
	b.box(x, y - 0.21, z, 0.72, 0.07, 0.42, "40394a")


static func _roof(b, y: float, style: int, trim: String) -> void:
	b.box(0.0, y, 0.0, 10.1, 0.22, 7.0, trim)
	b.box(0.0, y + 0.25, 3.38, 10.1, 0.42, 0.24, WALLS[style])
	b.box(0.0, y + 0.47, 3.38, 10.1, 0.10, 0.32, trim)
	b.box(0.0, y + 0.24, -3.40, 10.1, 0.42, 0.20, WALLS[style])
	for side: int in [-1, 1]:
		b.box(float(side) * 4.91, y + 0.23, 0.0, 0.28, 0.40, 6.60, WALLS[style])
	var x: float = -2.55 + float(style) * 0.57
	b.box(x, y + 0.17, 0.75, 1.61, 0.22, 1.52, "353747")
	b.tube(x, y + 0.73, 0.75, 0.63, 0.91, "777888", "y", 10)
	b.tube(x, y + 1.20, 0.75, 0.65, 0.10, "87828d", "y", 10)
	b.tube(x, y + 1.28, 0.75, 0.50, 0.09, "747181", "y", 10)
	for band: int in range(3):
		b.tube(x, y + 0.41 + 0.28 * float(band), 0.75, 0.65, 0.050, "57596b", "y", 10)
	b.beam(Vector3(x + 0.62, y + 0.79, 0.75), Vector3(x + 0.91, y + 0.79, 0.75), 0.08, "676376")
	b.beam(Vector3(x + 0.91, y + 0.82, 0.75), Vector3(x + 0.91, y + 0.12, 0.75), 0.08, "676376")
	b.box(2.68, y + 0.39, -0.83, 1.81, 0.62, 1.89, "343247")
	b.box(2.68, y + 0.72, -0.83, 1.98, 0.12, 2.02, trim)


static func _blade_sign(b, style: int) -> void:
	var x: float = [-2.49, 1.72, 2.80, -1.06][style]
	var y: float = [7.87, 7.72, 7.46, 7.78][style]
	var ink: String = INKS[style]
	var casing: String = SIGN_CASES[style]
	# Keep the casing behind both text planes. The outer edge ends 2.7m past the facade.
	b.box(x, y, 4.85, 0.22, 4.28, 2.70, "1d192b")
	b.box(x, y, 4.83, 0.23, 4.14, 2.57, casing)
	for anchorage: float in [-1.56, 1.56]:
		b.box(x, y + anchorage, 3.62, 0.73, 0.20, 0.34, "201c2a")
		b.beam(Vector3(x, y + anchorage, 3.48), Vector3(x, y + anchorage, 4.25), 0.17, "2a2335")
	for side: int in [-1, 1]:
		var edge: float = x + float(side) * 0.128
		b.box(edge, y, 6.04, 0.041, 3.92, 0.068, ink)
		b.box(edge, y, 3.62, 0.041, 3.92, 0.068, ink)
		b.box(edge, y + 1.96, 4.83, 0.041, 0.068, 2.45, ink)
		b.box(edge, y - 1.96, 4.83, 0.041, 0.068, 2.45, ink)
		for marker: float in [-0.72, 0.0, 0.72]:
			b.box(edge, y + 1.78, 4.83 + marker, 0.025, 0.062, 0.094, ink)
	b.sign_side(NAMES[style], x, y - 0.09, 4.83, 2.31, 3.69, ink, casing)
