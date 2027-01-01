extends SceneTree
## A sheet of the hand radio close up, alone and in his hand: tools/open_shots.sh radio model
const Radio := preload("res://scripts/field_radio.gd")
const Hand := preload("res://scripts/hand.gd")
func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()
func _run() -> void:
	for i in 200:
		if root.mode == Window.MODE_WINDOWED and root.size == Vector2i(1600, 900):
			break
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1600, 900)
		await process_frame
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.50, 0.56)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.82, 0.95)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 34
	cam.near = 0.01
	root.add_child(cam)
	cam.make_current()
	var at := func(r: Node3D, p: Vector3) -> void:
		r.position = p
	var a := Radio.new()
	root.add_child(a)
	at.call(a, Vector3(-0.17, 0, 0))
	a.rotation.y = 0.35
	var b := Radio.new()
	root.add_child(b)
	b.rotation.y = PI - 0.5
	at.call(b, Vector3(-0.055, 0, 0))
	b.pulled = 0.5
	b.show_so(0.0)
	var x := 0.07
	for right: bool in [false, true]:
		var c := Radio.new()
		root.add_child(c)
		at.call(c, Vector3(x, 0, 0))
		c.rotation.y = 0.0 if not right else 0.0
		x += 0.15
		var h := Hand.new(right)
		root.add_child(h)
		var g: Transform3D = h.palm_box(Vector2(Radio.WIDE, Radio.DEEP) * 0.5, 0.55)
		var way := Vector3.LEFT if not right else Vector3.RIGHT
		var held := c.transform * Transform3D(Basis(way, Vector3.UP, way.cross(Vector3.UP)), Vector3(0, 0.060, 0))
		h.transform = held * g.affine_inverse()
	var i := 0
	for q: Array in [[Vector3(0.02, 0.20, 0.62), Vector3(0.02, 0.085, 0)], [Vector3(-0.17, 0.20, 0.27), Vector3(-0.165, 0.09, 0)], [Vector3(0.14, 0.16, -0.50), Vector3(0.10, 0.07, 0)], [Vector3(0.05, 0.36, 0.26), Vector3(0.12, 0.07, 0)]]:
		cam.position = q[0]
		cam.look_at(q[1])
		for k in 6:
			await process_frame
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("res://shots/radio_%02d.png" % i)
		i += 1
	quit()
