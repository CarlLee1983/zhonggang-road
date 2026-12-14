extends SceneTree
## Offline bake. Run with a graphics display via --script assets/baseball/render_team.gd.

const Model := preload("res://assets/baseball/player_model.gd")
const Motion := preload("res://assets/baseball/player_motion.gd")
const FRAME := Vector2i(304, 240)
const GRID := Vector2i(8, 5)
const OUTLINE := 2


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Team rendering requires a graphics display. Run without --headless.")
		quit(1)
		return

	var viewport := _studio()
	var ink := Image.create_empty(FRAME.x, FRAME.y, false, Image.FORMAT_RGBA8)
	ink.fill(Color("101731"))
	for role in Model.ROSTER.size():
		var player := Model.build(role)
		viewport.add_child(player)
		var atlas := Image.create_empty(FRAME.x * GRID.x, FRAME.y * GRID.y, false, Image.FORMAT_RGBA8)
		for index in GRID.x * GRID.y:
			Motion.pose(player, role, index / 32.0)
			await RenderingServer.frame_post_draw
			var frame := viewport.get_texture().get_image()
			var bounds := frame.get_used_rect()
			if not bounds.has_area() or not Rect2i(Vector2i.ZERO, FRAME).encloses(bounds.grow(OUTLINE)):
				push_error("%s frame %d blank or clipped (bounds %s)" % [Model.ROSTER[role].name, index, bounds])
				quit(1)
				return
			frame.convert(Image.FORMAT_RGBA8)
			var cell := Vector2i(index % GRID.x, floori(float(index) / GRID.x))
			var origin := cell * FRAME + bounds.position
			# Dilate the alpha silhouette with a two-pixel disk before compositing the pose.
			for y in range(-OUTLINE, OUTLINE + 1):
				for x in range(-OUTLINE, OUTLINE + 1):
					if x * x + y * y <= OUTLINE * OUTLINE:
						atlas.blit_rect_mask(ink, frame, bounds, origin + Vector2i(x, y))
			atlas.blend_rect(frame, bounds, origin)
		player.free()
		var path := "res://assets/baseball/%s.png" % Model.ROSTER[role].name
		var error := atlas.save_png(path)
		if error != OK:
			push_error("Cannot write %s (%s)" % [path, error_string(error)])
			quit(1)
			return
		print("Rendered ", path, " ", atlas.get_size())
	quit()


func _studio() -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = FRAME
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = FRAME.y
	camera.position = Vector3(8, 104, 500)
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("dce7ff")
	camera.environment.ambient_light_energy = 0.5
	viewport.add_child(camera)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, -30, 0)
	key.light_color = Color("fff1d9")
	key.light_energy = 1.15
	viewport.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, 65, 0)
	fill.light_color = Color("aacfff")
	fill.light_energy = 0.55
	viewport.add_child(fill)
	return viewport
