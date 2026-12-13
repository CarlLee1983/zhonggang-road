extends RefCounted
const Race = preload("res://race.gd")
const Kit := preload("res://mesh_kit.gd")
const Stall := preload("res://market_stall.gd")
const Block := preload("res://market_block.gd")
const Cart := preload("res://market_cart.gd")
const SIZE := Vector2i(1080, 800)
const FIRST := 1377.0
const LAST := 1980.0
const RIDERS := preload("res://assets/race/riders.png")

var viewport: SubViewport
var camera: Camera3D
var entries: Array[Array] = []
var templates := {}
var riders: Array[Sprite3D] = []
var glow := GradientTexture2D.new()


static func covers(distance: float) -> bool:
	var lap_distance := fposmod(distance, Race.L)
	return lap_distance >= FIRST and lap_distance <= LAST


static func replaces_prop(prop: Array) -> bool:
	return prop[1] == "tent" or prop[1] == "lanterns" or (
		prop[1] == "arrow" and prop[0] >= 1568.0 and prop[0] <= 1868.0)


func attach(canvas: Node2D) -> void:
	if is_instance_valid(viewport):
		if viewport.get_parent() != canvas:
			viewport.reparent(canvas)
		return
	entries.clear()
	riders.clear()
	viewport = SubViewport.new()
	camera = Camera3D.new()
	viewport.size=SIZE
	viewport.transparent_bg=true
	viewport.own_world_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	canvas.add_child(viewport)
	camera.position = Vector3(0,3.24,0)
	camera.far=163
	camera.current=true
	var env:=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffdabc")
	camera.environment=env
	viewport.add_child(camera)
	for k in 3:
		var rider:=Sprite3D.new()
		rider.texture=RIDERS
		rider.region_enabled=true
		rider.pixel_size=2.28/106.0
		rider.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		rider.visible=false
		viewport.add_child(rider)
		riders.append(rider)
	var falloff:=Gradient.new()
	falloff.colors=PackedColorArray([Color(1,1,1,0.47),Color(1,1,1,0.16),Color(1,1,1,0.045),Color(1,1,1,0)])
	falloff.offsets=PackedFloat32Array([0,0.26,0.58,1.0])
	glow.gradient=falloff
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(0.5,0.5)
	glow.fill_to=Vector2(1.0,0.5)
	for k in 4:
		_make("stall"+str(k),Stall,k)
		_make("block"+str(k),Block,k)
		if k<3:_make("cart"+str(k),Cart,k)
	var arch := Kit.new()
	for side:float in [-1,1]:
		arch.box(7.38*side,3.7,0,0.105,7.4,0.105,"2c2032")
		arch.box(7.38*side,1.15,0,0.15,2.30,0.15,"eba958")
		arch.box(7.38*side,0.23,0,0.48,0.46,0.48,"393147")
	var last := Vector3(-7.38,7.28,0)
	for i in range(1,19):
		var t:=float(i)/18.0
		var now:=Vector3(lerpf(-7.38,7.38,t),7.28-1.39*sin(t*PI),0)
		arch.beam(last,now,0.043,"241c32")
		if i%2:
			arch.lantern(now.x,now.y-0.49,0,0.35,"f74436" if i%4==1 else "ffac36")
		else:
			arch.box(now.x,now.y-0.10,0,0.108,0.21,0.108,"fff5a2")
		last=now
	templates.arch=arch.finish()
	for sign_dir:float in [-1.0,1.0]:
		var board:=Kit.new()
		board.box(0,0.72,0,0.11,1.44,0.12,"282238")
		board.box(0,1.6,0,2.04,1.19,0.13,"211528")
		board.box(0,1.6,0.08,1.89,1.04,0.04,"ffcd47")
		for col:float in [-0.40,0.40]:
			for vert:float in [-1.0,1.0]:
				var a:=Vector3(col-sign_dir*0.30,1.6+vert*0.44,0.11)
				var b:=Vector3(col+sign_dir*0.06,1.6,0.11)
				var edge:=Vector3(sign_dir*0.34,0,0)
				board.quad(a,a+edge,b+edge,b,"271935")
		templates["right" if sign_dir>0 else "left"]=board.finish()
	for bend: Array in Race.ARCS:
		if bend[0] < 1568.0 or bend[1] > 1868.0:
			continue
		var dir:=signf(bend[2])
		for step in [10,36,64]:
			_add("right" if dir>0 else "left",bend[0]+step,-dir*7.65,dir*24)
	for i in range(20):
		_add("arch",1519+i*24,0,0)
	for side:float in [-1,1]:
		for i in 46:
			_add("block"+str((i+(1 if side>0 else 0))%4),1505+i*10,side*17.9,-side*90)
		for i in 58:
			var kind := (i+(2 if side>0 else 0))%4
			_add("stall"+str(kind),1515+i*8+(2 if side>0 else 0),side*10.62,-side*52)
	var cart_index := 0
	for hazard: Array in Race.HAZARDS:
		if hazard[2] == "stall":
			_add("cart" + str(cart_index), hazard[0], hazard[1] * 6.4, [14, -18, 16][cart_index])
			cart_index += 1
	for node:Node in templates.values():node.free()
	templates.clear()

func _make(key:String, model:GDScript,k:int) -> void:
	var kit:=Kit.new()
	model.build(kit,k)
	templates[key]=kit.finish()

func _add(key:String, distance:float, lateral:float, yaw:float) -> void:
	var original:MeshInstance3D=templates[key]
	var model:=MeshInstance3D.new()
	model.mesh=original.mesh
	model.visible=false
	for child in original.get_children():
		model.add_child(child.duplicate())
	if key=="arch":
		for i in range(1,19,2):
			var t:=float(i)/18.0
			_glow(model,Vector3(lerpf(-7.38,7.38,t),6.79-1.39*sin(t*PI),0.38),2.50,"ffa646" if i%4==1 else "ffcc76")
	if key.begins_with("stall"):
		for post:float in [-2.34,2.34]:
			_glow(model,Vector3(post,2.74,1.78),1.64,"ff8b2b")
	viewport.add_child(model)
	entries.append([distance,lateral,deg_to_rad(yaw),model,key])

func _glow(parent:Node3D, pos:Vector3, size:float, tint:String) -> void:
	var light:=Sprite3D.new()
	light.texture=glow
	light.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	light.pixel_size=size/64
	light.modulate=Color(tint)
	light.position=pos
	light.visibility_range_end=46.0
	parent.add_child(light)

func is_attached(canvas: Node2D) -> bool:
	return is_instance_valid(viewport) and viewport.get_parent() == canvas


func disable() -> void:
	if is_instance_valid(viewport):
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


func paint(canvas: Node2D, view, race: Race) -> void:
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	camera.fov = rad_to_deg(2.0 * atan(float(SIZE.y) * 0.5 / view._focal))
	var start: float = view._distance
	for entry: Array in entries:
		var model: MeshInstance3D = entry[3]
		var z: float = view._ahead(entry[0])
		var key: String = entry[4]
		var cart := key.begins_with("cart")
		var limit := 128.0 if key.begins_with("block") else 104.0
		if cart or key == "left" or key == "right":
			limit = view.DRAW_DISTANCE
		model.visible = z <= limit
		if not model.visible:
			continue
		# Static props repeat each lap, while the camera projects absolute race distance.
		var distance := start + z
		var p: Vector3 = view._project(distance)
		var x: float = (p.x - 480.0) / p.z + entry[1]
		model.position = Vector3(x, 0, -z - view._view)
		var next: Vector3 = view._project(distance + 1.0)
		var slope := (next.x - 480.0) / next.z - (p.x - 480.0) / p.z
		model.rotation.y = entry[2] - atan(slope) * 0.62
		if cart or key.begins_with("stall"):
			var center := Vector2(p.x + entry[1] * p.z, p.y)
			var span := Vector2(1.78, 0.29) if cart else Vector2(3.3, 0.36)
			_shadow(canvas, center, span * p.z, Color("110e26c9"))
			if cart:
				_shadow(canvas, center, Vector2(1.3, 0.13) * p.z, Color("100d1cf0"))
	for i in riders.size():
		var sprite := riders[i]
		if i >= race.bots.size():
			sprite.visible = false
			continue
		var bot: Dictionary = race.bots[i]
		var dist: float = bot.s - start
		sprite.visible = dist >= -3.5 and dist <= view.DRAW_DISTANCE
		if not sprite.visible:
			continue
		var p: Vector3 = view._project(bot.s)
		var lane: float = bot.x * 6.4
		var alpha := clampf(1.0 + dist * 0.37, 0.0, 1.0)
		sprite.position = Vector3((p.x - 480.0) / p.z + lane, 52.0 * sprite.pixel_size, -dist - view._view)
		var pose := clampi(roundi(float(bot.lean) * 10.0), -10, 10) + 10
		var row := int(bot.id) * 4 + int(bot.brake) * 2 + int(sin(view._phase * 24.0) > 0.33)
		sprite.region_rect = Rect2(pose * 154, row * 108, 154, 108)
		sprite.modulate.a = alpha
		_shadow(canvas, Vector2(p.x + lane * p.z, p.y), Vector2(0.66, 0.12) * p.z, Color(0.13, 0.09, 0.19, alpha * 0.55))
	canvas.draw_texture(viewport.get_texture(), Vector2(-60, -203))


func _shadow(canvas:Node2D, center:Vector2, span:Vector2, color:Color) -> void:
	var poly:=PackedVector2Array()
	for i in 12:poly.append(center+Vector2.from_angle(i*TAU/12)*span)
	canvas.draw_colored_polygon(poly,color)
