extends RefCounted
## The sockets below are measured in the destination rectangle of each atlas cell.
## Dots are transparent. Digits index ink, shadow, base and highlight.

const CELL := 2.5
const PENDANT := [
	"..0110.", "..0210.", ".01210.", "0112210", "0123320",
	"0133220", ".01210.", "..000..",
]
const TAIL := [
	"000............", "0120...........", ".0130..........", ".01320.........",
	"..01220........", "...013200..0000", "....01132000122", ".....0011322113",
	".......00000112", "............000",
]
const TIE := [
	".0120..", ".02210.", "..0230.", "..0120.", "..0120.",
	".01220.", ".01230.", ".011320", "..0110.", "...00..",
]
const CURL := [
	".......000000", ".....00122220", "....013332210", "....023222110",
	"..0012221000", ".01322100....", "0122210......", "012100.......",
	"010..........", "00...........",
]
const RAG := [
	"...0100", "..01210", "..02320", ".012220", ".02320.",
	".02210.", "013210.", "01220..", ".0010..", "...00..",
]
const SASH := [
	"..0000........", ".0122200......", "01332221000000", "01322223211212",
	".0122211223322", "...00011322111", "......00000000", "..............",
	".....000......", "...00121000000", "..012332121212", ".0132222332212",
	"01222112112211", "01210000000000", ".00...........",
]
const LOCK := [
	"....000........", "..001120.......", ".01233210000000", "013322233321222",
	"0130.0122223133", ".00...000123222", ".........000000",
]
const ROPE := [
	"..000000", ".0123321", "01321122", "0120.011", "0120.012",
	".0130022", ".0123320", "..00210.", "...0120.", "....00..",
]
const VENTS := [
	"...000000000", "..0132312122", ".01123112112", "012322322320",
	"010010010010", "012322322320", "010010010010", "012322322320",
	"011211211210", ".00000000000",
]


const ORIGINS := {
	3: [Vector2(93, 78), Vector2(66, 87), Vector2(139, 91), Vector2(157, 76)],
	6: [Vector2(1, 131), Vector2(-1, 112), Vector2(-1, 132), Vector2(9, 146)],
	9: [Vector2(109, 103), Vector2(117, 102), Vector2(102, 104), Vector2(100, 98)],
	12: [Vector2(22, 37), Vector2(15, 35), Vector2(14, 40), Vector2(15, 41)],
	15: [Vector2(38, 166), Vector2(55, 137), Vector2(29, 169), Vector2(59, 170)],
	18: [Vector2(21, 74), Vector2(16, 59), Vector2(22, 66), Vector2(21, 66)],
	21: [Vector2(3, 92), Vector2(19, 53), Vector2(5, 86), Vector2(3, 72)],
	24: [Vector2(16, 101), Vector2(13, 87), Vector2(2, 92), Vector2(8, 101)],
	27: [Vector2(28, 61), Vector2(37, 58), Vector2(12, 65), Vector2(17, 66)],
}


static func draw(canvas: CanvasItem, origin: Vector2, stage: int, frame: int,
		phase: String, progress: float, elapsed: float, tint: Color) -> void:
	var swing := _swing(phase, progress, elapsed)
	match stage:
		6:
			_piece(canvas, origin, TAIL,
				[Color("211920"), Color("937360"), Color("d6ad8d"), Color("ffe6c6")],
				swing * 8.0, true, tint)
		12:
			_piece(canvas, origin, CURL,
				[Color("291929"), Color("861c4c"), Color("c53c70"), Color("fa83a4")],
				swing * 14.0, true, tint)
		18:
			_piece(canvas, origin, SASH,
				[Color("241830"), Color("49205b"), Color("8846a0"), Color("be71bc")],
				swing * 19.0, true, tint)
		21:
			_piece(canvas, origin, LOCK,
				[Color("322937"), Color("79718c"), Color("cfc4d7"), Color("fbf2e9")],
				swing * 16.0, true, tint)
		24:
			_piece(canvas, origin, ROPE,
				[Color("271e2b"), Color("78604a"), Color("ba9770"), Color("e4c295")],
				swing * 7.0, false, tint)
		27:
			_piece(canvas, origin, VENTS,
				[Color("211a26"), Color("554c56"), Color("8e7e78"),
				Color("a48571").lerp(Color("f1be88"), 0.5 + 0.5 * sin(elapsed * 21.0))],
				0.0, true, tint)
		3:
			_piece(canvas, origin, PENDANT,
				[Color("372315"), Color("a46c22"), Color("f2ac20"), Color("ffec87")],
				swing * 5.0, false, tint)
		9:
			_piece(canvas, origin, TIE,
				[Color("252034"), Color("a95212"), Color("ef9e20"), Color("ffdc66")],
				swing * 6.0 + [0.0, -11.0, -5.0, 8.0][frame], false, tint)
		15:
			_piece(canvas, origin, RAG,
				[Color("252038"), Color("7a3549"), Color("ae535d"), Color("db7e78")],
				swing * 8.0, false, tint)


static func _swing(phase: String, progress: float, elapsed: float) -> float:
	# Match the endpoints even on moves that keep the same drawing across phases.
	var stride := 0.73 * sin(elapsed * 15.0)
	match phase:
		"approach":
			return stride
		"warn":
			return lerpf(stride, 0.85, smoothstep(0.0, 0.82, progress))
		"active":
			return 0.85 * cos(progress * TAU)
		"recover":
			var settle := 0.85 * cos(progress * TAU * 1.4) * (1.0 - progress)
			return lerpf(settle, stride, smoothstep(0.6, 1.0, progress))
		"enrage":
			return lerpf(stride, sin(elapsed * 21.0), sin(progress * PI))
	return 0.28 * sin(elapsed * 6.0)


# Each column or row lags a little more toward the tip. The stitched edge stays fixed.
static func _piece(canvas: CanvasItem, origin: Vector2, rows: Array, palette: Array[Color],
		sway: float, trailing: bool, tint: Color) -> void:
	var width: int = rows[0].length()
	var pixel := Vector2(CELL, CELL + 0.5) if trailing else Vector2(CELL + 0.5, CELL)
	var colors: Array[Color] = []
	for color in palette:
		colors.append(color * tint)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var shade := row.unicode_at(x) - 48
			if shade < 0:
				continue
			var fraction := 1.0 - float(x) / (width - 1) if trailing else float(y) / (rows.size() - 1)
			var drift := roundf(sway * fraction * fraction)
			var point := Vector2(x, y) * CELL + (Vector2(0, drift) if trailing else Vector2(drift, 0))
			canvas.draw_rect(Rect2(origin.round() + point, pixel), colors[shade])
