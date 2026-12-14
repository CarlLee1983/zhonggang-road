extends RefCounted
## Articulated models for the sprite bake. Sculpt in frontal view (+Z),
## then orient each independent joint along the animator's +X forward axis.

const NAVY := Color("16254b")
const BLUE := Color("305797")
const INK := Color("100f22")
const RED := Color("e22b39")
const GOLD := Color("ffbc32")
const CREAM := Color("fff7dd")
const SHADE := Color("b1c0d5")
const WHITE := Color("fffdf8")

const TEAL := Color("087d88")
const PLUM := Color("522768")
const COPPER := Color("9d431d")
const AMBER := Color("ee9826")

# The bake and animator share the same lineup. The front patch and cap peak
# contrast with the crown so each silhouette reads at street scale.
const ROSTER := [
	{name="pitcher", number=1, windup=0, pitcher=true, jersey=CREAM, accent=RED, crown=NAVY, patch=BLUE,
		peak=RED, skin=Color("ffb172"), hair=INK, locks=9, jaw=13, eyes=5.4, size=1.0},
	{name="pitcher_2", number=2, windup=8, pitcher=true, jersey=TEAL, accent=GOLD, crown=TEAL, patch=CREAM,
		peak=NAVY, skin=Color("d87e44"), hair=Color("482738"), locks=4, jaw=16, eyes=4.8, size=1.08},
	{name="pitcher_3", number=3, windup=-11, pitcher=true, jersey=RED, accent=NAVY, crown=CREAM, patch=RED,
		peak=RED, skin=Color("ffd096"), hair=COPPER, locks=16, jaw=11, eyes=6.2, size=0.94},
	{name="batter_a", number=7, stance=14, jersey=CREAM, accent=BLUE, crown=RED, patch=RED, peak=NAVY,
		skin=Color("ffd299"), hair=Color("8b3721"), locks=15, jaw=11, eyes=6.3, size=0.93},
	{name="batter_b", number=8, stance=0, jersey=NAVY, accent=GOLD, crown=NAVY, patch=CREAM, peak=GOLD,
		skin=Color("cd7545"), hair=Color("27192c"), locks=5, jaw=17, eyes=4.2, size=1.12, slant=true},
	{name="batter_c", number=5, stance=-12, jersey=BLUE, accent=RED, crown=BLUE, patch=NAVY, peak=CREAM,
		skin=Color("f69464"), hair=Color("182144"), locks=12, jaw=12, eyes=5.2, size=1.02},
	{name="batter_d", number=6, stance=-17, jersey=CREAM, accent=TEAL, crown=TEAL, patch=NAVY, peak=GOLD,
		skin=Color("ffb887"), hair=Color("713445"), locks=18, jaw=14, eyes=6.1, size=0.97, slant=true},
	{name="slugger_a", number=4, stance=18, star=true, jersey=PLUM, accent=GOLD, crown=PLUM, patch=GOLD,
		peak=PLUM, skin=Color("f8a45c"), hair=INK, locks=16, jaw=17, eyes=4.7, size=1.25},
	{name="slugger_b", number=9, stance=-9, star=true, jersey=GOLD, accent=RED, crown=RED, patch=NAVY,
		peak=GOLD, skin=Color("a95539"), hair=Color("322035"), locks=6, jaw=18, eyes=4.1, size=1.3, slant=true},
]

var _body := Node3D.new()
var _surface := SurfaceTool.new()
var _material := StandardMaterial3D.new()
var _player: Dictionary
var _pitcher: bool
var _star: bool
var _skin: Color
var _hair: Color
var _accent: Color


static func build(role: int) -> Node3D:
	var sculptor = new()
	return sculptor._assemble(role)


func _assemble(role: int) -> Node3D:
	_player = ROSTER[role]
	_pitcher = _player.get("pitcher", false)
	_star = _player.get("star", false)
	_skin = _player.skin
	_hair = _player.hair
	_accent = _player.accent
	_material.vertex_color_use_as_albedo = true
	_material.roughness = 0.8
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_head()
	_finish("Head")
	_jersey()
	for side in ["R", "L"]:
		_limbs(side)
		_hand(side)
		_finish("Hand" + side)
	_gear()
	return _body


func _finish(label: String) -> void:
	_surface.generate_normals()
	_surface.index()
	var joint := MeshInstance3D.new()
	joint.name = label
	joint.mesh = _surface.commit()
	joint.material_override = _material
	_body.add_child(joint)
	_surface = SurfaceTool.new()
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)


# Profile rows are [height, half-width, depth radius, forward shift, lateral shift].
# Material boundaries follow the actual rings, including on bent and tapered parts.
func _loft(rows: Array, color: Color, bands := {}, transform := Transform3D.IDENTITY,
		steps := 24, panels := {}) -> void:
	var last := PackedVector3Array()
	for i in rows.size():
		var r: Array = rows[i]
		var center := Vector3(r[4] if r.size() > 4 else 0, r[0], r[3] if r.size() > 3 else 0)
		var ring := PackedVector3Array()
		for j in steps:
			var angle := TAU * j / steps
			var p := transform * (center + Vector3(sin(angle) * r[1], 0, cos(angle) * r[2]))
			ring.append(Vector3(p.z, p.y, -p.x))
		if i > 0:
			for j in steps:
				var k := (j + 1) % steps
				_surface.set_color(bands.get(i, panels.get(j, color)))
				for point in [last[j], ring[j], ring[k], last[j], ring[k], last[k]]:
					_surface.add_vertex(point)
		last = ring


func _oval(p: Vector3, size: Vector3, color: Color, tilt := 0.0) -> void:
	var rows := []
	for i in 9:
		var t := PI * (i / 8.0 - 0.5)
		rows.append([sin(t) * size.y, cos(t) * size.x, cos(t) * size.z])
	_loft(rows, color, {}, Transform3D(Basis(Vector3.BACK, tilt), p), 16)


func _cord(a: Vector3, b: Vector3, radius: float, color: Color, end := -1.0) -> void:
	var length := a.distance_to(b)
	var tip := radius if end < 0 else end
	var axis := Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	_loft([[-radius * 0.45, 0, 0], [0, radius, radius], [length, tip, tip],
		[length + tip * 0.45, 0, 0]], color, {}, Transform3D(axis, a), 10)


func _head() -> void:
	var jaw := _player.jaw as int
	_loft([[1,0,0,9], [2,7,8,8], [5,jaw,13,5], [11,20,17,3],
		[19,22,20,1], [31,22,20,1], [39,19,17], [44,0,0]], _skin)
	# Layered nape, sideburns and swept locks underneath the cap.
	_loft([[3,0,0,-12], [7,14,9,-11], [17,22,15,-8],
		[27,24,19,-5], [36,23,20,-3], [40,0,0]], _hair)
	for s in [-1, 1]:
		for i in 4:
			var length := _player.locks as int
			var root := Vector3(s * (19 - i), 24 - i, 5 - 6 * i)
			_cord(root, root + Vector3(4*s, -length-i, -7-i), 6, _hair, 0.15)
		if _pitcher:
			_oval(Vector3(s*22,16,1), Vector3(5,6,4), _skin)
			_oval(Vector3(s*25,16,2), Vector3(2.5,3.6,2.4), _skin.darkened(0.27))
		_cord(Vector3(s*18,32,10), Vector3(s*20,13,11), 6, _hair, 0.35)
		_cord(Vector3(s*16,34,12), Vector3(s*13,23,17), 5, _hair, 0.1)
		_eye(s)
	_loft([[11,0,0,20], [13,2.6,3.4,20.5], [18,0,0,20]], _skin)
	var mouth := Color("601f2b")
	if _player.number in [3, 7, 6]:
		_cord(Vector3(-6,9,19.3), Vector3(2,8,19.3), 1.5, mouth, 0.55)
	else:
		_oval(Vector3(0,8,18.5), Vector3(5.6,2 if _player.number in [8, 2, 4, 9] else 1,1.1), mouth)
		if _player.number in [8, 2, 4, 9]:
			_oval(Vector3(0,8.4,19.1), Vector3(4.7,1,0.9), WHITE)
	_cap()


func _eye(s: int) -> void:
	var center := Vector3(9*s,19,19)
	var angle := 0.47 * s
	var face := Basis(Vector3.UP, angle)
	var height := _player.eyes as float
	var slope := 0.24 * s
	# Local orbit follows the cheek plane. Upper lid and iris sit above the sclera.
	for layer in [[INK, 7.7, height+0.65, 0], [WHITE, 7.1, height, 0.45]]:
		var t := Transform3D(face * Basis(Vector3.BACK, slope), center + face.z * layer[3])
		_loft([[-layer[2],0,0], [-layer[2]*0.8,layer[1]*0.67,1],
			[-1,layer[1],1.6], [layer[2]*0.65,layer[1],1.5],
			[layer[2],layer[1]*0.75,0.8], [layer[2],0,0]], layer[0], {}, t, 16)
	var iris := center + face * Vector3(1.1,0.2,1.5)
	_oval(iris, Vector3(3.5,height*0.98,1.75), INK)
	_oval(iris + face*Vector3(0,-1.9,1.35), Vector3(2,1.5,0.4), _accent)
	_oval(iris + face*Vector3(0.7,1.7,1.65), Vector3(1.1,1.35,0.6), WHITE)
	_cord(center + face*Vector3(-6*s,2,2.3), center + face*Vector3(7*s,6,1), 1.2, INK, 1.7)
	_cord(center + face*Vector3(-6*s,4,2), center + face*Vector3(8*s,9,0), 1.5, _hair, 2.6)
	if not _pitcher:
		_cord(center + face*Vector3(-1*s,-7,0.3), center + face*Vector3(6*s,-6,-1),
			1.65, NAVY, 1.15)


func _cap() -> void:
	var crown := _player.crown as Color
	var front := _player.patch as Color
	var trim := _player.peak as Color
	_loft([[28,0,0], [28,24,22], [30,25,23], [38,25,23], [46,22,20],
		[51,15,14], [53,7,7], [53,0,0]], crown, {1:INK, 2:trim},
		Transform3D.IDENTITY, 24, {21:front,22:front,23:front,0:front,1:front,2:front})
	_oval(Vector3(0,53,0), Vector3(4,2,4), trim)
	# Projecting visor with dark underside and contrast piping.
	_loft([[27.6,0,0,21], [28,23,18,21], [29,24,19,21], [30.5,23,18,21],
		[31,16,12,18], [31,0,0,18]], trim, {1:INK,2:NAVY,3:GOLD},
		Transform3D(Basis(Vector3.RIGHT,-0.067), Vector3(0,-1,0)))
	var letter := NAVY if front in [CREAM, GOLD] else CREAM
	_cord(Vector3(-8,44,21.8), Vector3(8,44,21.8), 2.2, letter)
	_cord(Vector3(0,44,22), Vector3(0,34,23.5), 2.2, letter)
	_cord(Vector3(-4,34,23), Vector3(4,34,23), 1.5, letter)
	for s in [-1,1]:
		if _star:
			# Raised gold wings and jaw protection on the cleanup hitters' helmets.
			_cord(Vector3(s*25,34,4), Vector3(s*18,43,-16), 3.2, GOLD, 0.25)
			_cord(Vector3(s*25,34,4), Vector3(s*22,36,-13), 2.3, AMBER, 0.2)
			_cord(Vector3(s*24,18,0), Vector3(s*18,8,16), 4.7, crown, 3.3)
			_cord(Vector3(s*27,18,1), Vector3(s*20,8,17), 1.8, GOLD)
		_oval(Vector3(s*24,39,4), Vector3(1.5,1.7,1.7), GOLD)
		if not _pitcher:
			_oval(Vector3(s*23,21,0), Vector3(5,11,8), crown)
			_oval(Vector3(s*27,20,1), Vector3(2,4.5,4.5), trim)
			_oval(Vector3(s*28,20,1), Vector3(1.5,3,3), INK)


func _jersey() -> void:
	var size := _player.size as float
	var kit: Color = _player.jersey
	var stripe := NAVY if kit in [CREAM, GOLD] else CREAM
	var panels := {}
	for j in [5,6,7,8,15,16,17,18]:
		panels[j] = _accent if j in [5,18] else NAVY
	_loft([[0,0,0], [1,14,11], [6,16,13], [10,15,12], [25,19,14,1],
		[33,22,14,1], [38,21,13], [42,12,10], [43,0,0]], kit, {1:NAVY},
		Transform3D(Basis.from_scale(Vector3(size,1,1)), Vector3.ZERO), 24, panels)
	_loft([[34,7,7], [41,11,11], [43,11,11], [44,8,8], [49,8,8], [49,0,0]],
		_skin, {1:NAVY,2:_accent,3:NAVY})
	for s in [-1,1]:
		_cord(Vector3(0,29,15.4), Vector3(7*s,36,14), 1.6, stripe)
		_cord(Vector3(7*s,36,14), Vector3(10*s,41,9), 1.6, stripe)
	_cord(Vector3(0,30,15.3),Vector3(0,4,13),0.85,stripe)
	for i in 3:
		_oval(Vector3(0,9+8*i,13.5+i), Vector3(1.2,1.2,1), GOLD)
	# Raised varsity numerals on the camera-side chest.
	var strokes: Array = {
		1:[[0,9],[4,12],[4,0]],
		2:[[0,12],[8,12],[8,6],[0,6],[0,0],[8,0]],
		3:[[0,12],[8,12],[8,6],[1,6],[8,6],[8,0],[0,0]],
		4:[[0,12],[0,6],[8,6],[6,6],[6,12],[6,0]],
		5:[[8,12],[0,12],[0,6],[8,6],[8,0],[0,0]],
		6:[[8,12],[0,12],[0,0],[8,0],[8,6],[0,6]],
		7:[[0,12],[8,12],[2,0]],
		8:[[0,6],[8,6],[8,12],[0,12],[0,0],[8,0],[8,6]],
		9:[[8,6],[0,6],[0,12],[8,12],[8,0],[0,0]],
	}[_player.number]
	var thread := RED if kit == CREAM else (NAVY if kit == GOLD else GOLD)
	for i in range(1,strokes.size()):
		var a: Array = strokes[i-1]
		var b: Array = strokes[i]
		_cord(Vector3(-13+a[0],14+a[1],11+0.5*a[0]),
			Vector3(-13+b[0],14+b[1],11+0.5*b[0]), 1.65, thread)
	_finish("Torso")
	_loft([[-12,0,0],[-9,12,10],[-5,17,13],[0,16,12],[1,16,12],[6,16,12],[6,0,0]],
		CREAM,{1:SHADE,4:_accent,5:NAVY,6:NAVY})
	_oval(Vector3(0,3.5,12),Vector3(5,3,1.5),GOLD)
	_finish("Pelvis")


func _limbs(side: String) -> void:
	var build_scale := _player.size as float
	var xform := Transform3D(Basis.from_scale(Vector3(build_scale,1,build_scale)),Vector3.ZERO)
	var kit: Color = _player.jersey
	_loft([[-1.24,0,0],[-1.11,6,6],[-0.92,7,7],[-0.68,7,7],[-0.67,10,10],
		[-0.55,10.5,10.5],[-0.49,10.5,10.5],[-0.39,10.5,10.5],[-0.1,11,11],
		[0.15,10,10],[0.32,7,7],[0.4,0,0]],kit,
		{1:NAVY,2:NAVY,3:NAVY,4:NAVY,5:_accent,6:CREAM,7:NAVY},xform)
	_finish("Arm"+side)
	_loft([[-1.08,0,0],[-1,5,5],[-0.94,6,6],[-0.72,6.5,6.5],
		[-0.66,6.5,6.5],[-0.3,8,8],[0,7,7],[0.23,4,4],[0.28,0,0]],
		NAVY,{2:GOLD,3:_accent,4:CREAM},xform)
	if _star:
		_loft([[-0.7,8,8],[-0.62,9,9],[-0.24,10,10],[-0.16,9,9]],
			GOLD,{2:kit},xform,16,{3:GOLD,4:GOLD,11:GOLD,12:GOLD})
	_finish("Forearm"+side)
	var piping := {5:NAVY,6:_accent,17:_accent,18:NAVY}
	_loft([[-1.22,0,0],[-1.12,8,8],[-0.96,9,10],[-0.86,10,11],[-0.71,9,10],
		[-0.3,11,12],[-0.06,11,12],[0.18,8,8],[0.22,0,0]],
		CREAM,{1:SHADE},xform,24,piping)
	_finish("Thigh"+side)
	_loft([[-1.05,0,0],[-1,6,6],[-0.62,7,8,-1],[-0.52,8,9,-1],
		[-0.46,8,9,-1],[-0.38,8,9,-1],[-0.28,8,9,-1],[-0.26,10,10],
		[-0.14,10.5,10.5],[0.05,9,10],[0.22,0,0]],NAVY,
		{3:_accent,4:CREAM,5:_accent,7:SHADE,8:SHADE,9:CREAM,10:CREAM},xform)
	_finish("Shin"+side)
	_loft([[-9,0,0,6],[-9,9,15,6],[-7,10,16,6],[-5,10,16,6],[-2,10,16,6],
		[1,9,14,5],[5,8,9,0],[8,8,8,-1],[8,0,0,-1]],NAVY,
		{1:INK,2:INK,3:CREAM,4:_accent,7:_accent,8:INK})
	for s in [-1,1]:
		_cord(Vector3(9*s,2,0),Vector3(9*s,-3,13),1.7,CREAM,0.4)
	for i in 3:
		_cord(Vector3(-4,5.4-1.3*i,7+3*i),Vector3(4,5.4-1.3*i,7+3*i),0.85,WHITE)
	_finish("Shoe"+side)


func _hand(side: String) -> void:
	if _pitcher and side == "L":
		var leather := [Color("9c4021"), NAVY, Color("c45e24")][_player.number - 1] as Color
		_oval(Vector3.ZERO,Vector3(12,13,8),leather)
		for i in 5:
			var p := Vector3(6*i-12,13-absf(i-2)*3,1)
			_cord(Vector3((i-2)*4,-4,0),p,5,leather,3.8)
			_oval(p,Vector3(3.8,3.8,4),Color("c56127"))
			_cord(p+Vector3(-3,-1,3),p+Vector3(3,-1,3),1,GOLD)
		_oval(Vector3(0,2,5),Vector3(10,9,5),Color("672a23"))
		_oval(Vector3(-9,0,6),Vector3(5,11,5),leather,0.6)
		_oval(Vector3(0,-8,5),Vector3(10,4,4),NAVY)
	else:
		var glove := _skin if _pitcher else CREAM
		_oval(Vector3.ZERO,Vector3(8,8,7),glove)
		for i in 4:
			_oval(Vector3(3*i-5,0,4),Vector3(2.25,6-absf(i-1),4),glove)
		_oval(Vector3(-5,3,6),Vector3(3.5,6,3),glove,0.8)
		if not _pitcher:
			_oval(Vector3(0,0,-5),Vector3(7,6,3),_accent)


func _gear() -> void:
	if _pitcher:
		_oval(Vector3.ZERO, Vector3(6,6,6), WHITE)
		for s in [-1,1]:
			for i in range(-3,4):
				var p := Vector3(s*(2+0.2*i*i), i*1.35, 0)
				p.z = sqrt(36-p.length_squared())
				_oval(p, Vector3(0.65,1,0.65), RED)
		_finish("Ball")
	else:
		var timber := {7:Color("eda24b"), 8:NAVY, 5:RED, 6:CREAM}.get(_player.number, GOLD) as Color
		_loft([[-3,0,0],[-3,3.7,3.7],[0,3.7,3.7],[1,2.4,2.4],
			[22,2.5,2.5],[24,2.6,2.6],[29,2.5,2.5],[54,4,4],
			[65,5,5],[68,5.2,5.2],[71,5.4,5.4],[85,5.5,5.5],[87,5,5],[88,0,0]],
			timber,{2:RED,3:INK,4:NAVY,5:GOLD,9:RED,10:CREAM,12:GOLD})
		if _star:
			_loft([[47,3.7,3.7],[55,5.5,5.5],[58,5.9,5.9],[72,6.8,6.8],
				[76,6.9,6.9],[83,6.9,6.9],[86,6,6],[88,0,0]],
				GOLD,{1:AMBER,2:NAVY,4:_player.crown,6:AMBER})
		_finish("Bat")
