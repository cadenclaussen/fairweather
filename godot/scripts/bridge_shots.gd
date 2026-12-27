extends SceneTree
## Films him mending the rope bridge as he sees it into shots/mend_*.png:
##   tools/open_shots.sh bridge [from] [to] [step]      seconds; "side" from beside him, "walk": the view from the bridge, "fur": with the bear's fur on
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
	for a in args:
		if a.is_valid_float():
			n.append(a.to_float())
	var b: Node3D = w.built.bridge
	var c: Node3D = b.work
	var p: CharacterBody3D = w.player
	p.cam.make_current()
	p.set_physics_process(false)
	p.global_position = b.position + Vector3(0.25, -0.1, 1.7)
	p.rotation.y = 0.1
	p.cam.rotation.x = -0.15
	for i in 40:
		await process_frame
	w.built.had["rope"] = true
	c.set_process(false)
	preload("res://scripts/pelt.gd").wear(args.has("fur"))
	if args.has("side"):
		var eye := Camera3D.new()
		eye.fov = 60
		root.add_child(eye)
		eye.global_position = b.position + (Vector3(1.9, 1.6, -0.6) if not args.has("post") else Vector3(-1.3, 2.3, -0.3))
		eye.look_at(b.position + (Vector3(-0.2, 0.7, -0.4) if not args.has("post") else c.POST))
		eye.make_current()
	if args.has("walk"): # on the bridge, as he sees it
		b.whole = true
		p.play = true
		p.set_physics_process(true)
		var k := 0
		for v: Array in [[8.0, 0.0, -0.25], [30.0, 0.0, -0.10], [30.0, 0.35, -1.15], [32.0, -1.2, -0.45], [52.0, PI, -0.15]]:
			p.global_position = b.position + Vector3(0, b._line1(v[0]) + 0.08, -v[0])
			p.velocity = Vector3.ZERO
			p.rotation.y = v[1]
			p.cam.rotation.x = v[2]
			for i in 90:
				await process_frame
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_png("res://shots/mend_%02d.png" % k)
			k += 1
		quit()
		return
	c.start(p)
	var i := 0
	var next: float = n[0] if n.size() > 0 else 0.5
	var last: float = n[1] if n.size() > 1 else c.ends
	var step: float = n[2] if n.size() > 2 else 1.0
	print("hauled %.2f wound %.2f dark %.2f hung %.2f ends %.2f" % [c.hauled, c.wound, c.dark, c.hung, c.ends])
	while c.t < minf(last, c.ends) - 0.0001:
		c.t += 1.0 / 60.0
		c.breath += 1.0 / 60.0
		c.pose()
		if c.t >= next:
			for k in 3:
				await process_frame
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_png("res://shots/mend_%02d.png" % i)
			print("%02d %.2f mend %.3f" % [i, c.t, b.mend])
			i += 1
			next += step
	quit()
