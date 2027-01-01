extends SceneTree
## Films him listening to the radio as he sees it into shots/radio_*.png:
##   tools/open_shots.sh radio hill|tower|mast [from] [to] [step]      seconds; "side" from beside him, "fur": with the bear's fur on
##   tools/open_shots.sh radio lend|report [from] [to] [step]          with Tomas at the fire (lend.gd)
##   tools/open_shots.sh radio model                                   the radio close up (radio_model_shots.gd)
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
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	w.evening.midday(0.4)
	var args := OS.get_cmdline_user_args()
	var n := []
	var where := "hill"
	for a in args:
		if a.is_valid_float():
			n.append(a.to_float())
		elif a in ["hill", "tower", "mast", "lend", "report"]:
			where = a
	var p: CharacterBody3D = w.player
	p.cam.make_current()
	p.set_physics_process(false)
	for i in 4:
		await process_frame
	var fire := where in ["lend", "report"]
	var c: Node3D = w.fireside.lend if fire else w.built.listen
	w.built.had = {} if where == "lend" else {"radio": true}
	if where == "report":
		w.built.had["heard"] = {"hill": true, "tower": true, "mast": true}
	var at: Transform3D = c.global_transform * Transform3D(Basis.IDENTITY, Vector3(-0.2, 0, 1.9)) if fire else c.places[where] * Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.4, 0, 0.8))
	p.global_position = at.origin
	if where != "tower":
		p.global_position.y = w.height(at.origin.x, at.origin.z)
	p.rotation.y = at.basis.get_euler().y
	w.bases.update_around(p.position)
	w.forest.update_around(p.position)
	for i in 40:
		await process_frame
	preload("res://scripts/pelt.gd").wear(args.has("fur"))
	if fire:
		c.use(p)
	else:
		c.begin(p, where)
	c.set_process(false)
	if args.has("side"):
		var eye := Camera3D.new()
		eye.fov = 50
		eye.near = 0.03
		root.add_child(eye)
		eye.global_position = c.to_global(Vector3(-0.9, 1.7, -1.1))
		eye.look_at(c.to_global(Vector3(0, 1.35, -0.2)))
		eye.make_current()
	var i := 0
	var last: float = n[1] if n.size() > 1 else 99.0
	var next: float = n[0] if n.size() else 0.5
	var step: float = n[2] if n.size() > 2 else 1.0
	while c.t < minf(last, c.ends) - 0.02:
		c.t += 1.0 / 60.0
		c.pose(1.0 / 60.0)
		if c.t >= next - 0.001:
			for k in 2:
				await process_frame
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_png("res://shots/radio_%02d.png" % i)
			i += 1
			next += step
	print("pictures: ", i, " of ", c.ends, " s")
	quit()
