extends RefCounted
# Static low-poly models. Each face gets a baked pixel-palette light value.
var points := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var signs := []
const FONT = preload("res://assets/fonts/noto-sans-tc-800-subset.ttf")

func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	var i := points.size()
	points.append_array(PackedVector3Array([a,b,c,d]))
	for n in 4:
		colors.append(tint)
	indices.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,hex: String) -> void:
	_face(a,b,c,d,Color(hex))

func box(x:float,y:float,z:float,w:float,h:float,d:float,hex:String) -> void:
	_prism(Vector3(x,y,z), Vector3.RIGHT*w*0.5, Vector3.UP*h*0.5, Vector3.BACK*d*0.5,Color(hex))

func _prism(o:Vector3,r:Vector3,u:Vector3,f:Vector3,tint:Color) -> void:
	var l := o-r
	var h := o+r
	_face(l-u+f,h-u+f,h+u+f,l+u+f,tint)
	_face(l-u-f,h-u-f,h+u-f,l+u-f,tint.darkened(0.34))
	_face(l+u-f,l+u+f,h+u+f,h+u-f,tint.lerp(Color("ffdead"),0.19))
	_face(l-u-f,l-u+f,h-u+f,h-u-f,tint.darkened(0.52))
	_face(l-u-f,l-u+f,l+u+f,l+u-f,tint*Color(0.81,0.71,0.88))
	_face(h-u-f,h-u+f,h+u+f,h+u-f,tint*Color(0.61,0.57,0.77))

func beam(a:Vector3,b:Vector3,t:float,hex:String) -> void:
	var u := (b-a).normalized()
	var r := u.cross(Vector3.BACK if absf(u.z)<0.91 else Vector3.RIGHT).normalized()
	_prism((a+b)*0.5,r*t*0.5,(b-a)*0.5,r.cross(u)*t*0.5, Color(hex))

func tube(x:float,y:float,z:float,r:float,h:float,hex:String,axis: String="y",sides:int=10) -> void:
	var o := Vector3(x,y,z)
	var u := Vector3.UP if axis=="y" else (Vector3.RIGHT if axis=="x" else Vector3.BACK)
	var v := Vector3.BACK if axis!="z" else Vector3.UP
	var w := u.cross(v)
	var top := o+u*h*0.5
	var bottom := o-u*h*0.5
	var c := Color(hex)
	var a := v*r
	for i in sides:
		var angle := TAU*(i+1)/sides
		var b := (v*cos(angle)+w*sin(angle))*r
		var light := clampf(0.78+0.27*(a+b).normalized().dot(Vector3(-0.48,0.48,0.75)),0.54,1.03)
		_face(bottom+a,bottom+b,top+b,top+a,c*Color(light,light,light,1))
		_face(top,top+a,top+b,top,c.lightened(0.14))
		_face(bottom,bottom+a,bottom+b,bottom,c.darkened(0.34))
		a=b

func lantern(x:float,y:float,z:float,r:float,hex: String="ee4934") -> void:
	tube(x,y,z,r,1.56*r,hex)
	for side in [-1,1]:
		tube(x,y+side*0.93*r,z,0.82*r,0.32*r,hex)
		tube(x,y+side*1.14*r,z,0.60*r,0.16*r,"37203a")
		tube(x,y+side*0.66*r,z,1.018*r,0.09*r,"ffcf62")
	box(x,y-1.5*r,z,r*0.25,r*0.63,r*0.25,"ffc445")
	box(x-0.24*r,y+0.1*r,z+0.98*r,0.22*r,0.77*r,0.04*r,"ffcd89")

func sign(text:String,x:float,y:float,z:float,w:float,h:float,ink:String,bg:String) -> void:
	box(x,y,z,w,h,0.022,bg)
	signs.append([text,Vector3(x,y,z+0.018),0.0,w,h,ink,false])

func sign_side(text:String,x:float,y:float,z:float,w:float,h:float,ink:String,bg:String) -> void:
	box(x,y,z,0.24,h,w,bg)
	for side:float in [-1.0,1.0]:
		signs.append([text,Vector3(x+side*0.135,y,z),side*PI*0.5,w,h,ink,true])

func finish() -> MeshInstance3D:
	var surface := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=indices
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.surface_set_material(0,mat)
	var node := MeshInstance3D.new()
	node.mesh=surface
	for info:Array in signs:
		var label := Label3D.new()
		var text: String=info[0]
		var vertical:bool=info[6]
		label.font=FONT
		label.font_size=48
		label.outline_size=0
		label.modulate=Color(info[5])
		label.position=info[1]
		label.rotation.y=info[2]
		label.double_sided=false
		label.text="\n".join(text.split("")) if vertical else text
		label.line_spacing=-13
		label.pixel_size=minf(info[3]*0.93/(48*(1 if vertical else text.length())),info[4]*0.91/(54*(text.length() if vertical else 1)))
		label.visibility_range_end=53.0
		node.add_child(label)
	return node
