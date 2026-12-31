extends SceneTree
## Films the scenes with Ines's bottle as he sees them into shots/bottle_*.png:
##   tools/open_shots.sh bottle give|fill|bring|tell|note [from] [to] [step]      seconds; "side" from beside him, "over" from over his shoulder, "near" close to the bottle, "fur": with the bear's fur on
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
	var p: CharacterBody3D = w.player
	p.cam.make_current()
	p.set_physics_process(false)
	var fills := args.has("fill")
	var c: Node3D = w.grove.sample if fills else w.fireside.talk
	for i in 4:
		await process_frame
	if fills:
		var best := 0 # as he comes from the bridge
		for i in c.spots.size():
			if c.spots[i].origin.distance_to(Vector3(-595, 84, -590)) < c.spots[best].origin.distance_to(Vector3(-595, 84, -590)):
				best = i
		print("places on the shore: ", c.spots.size())
		c.transform = c.spots[best]
		p.global_position = c.to_global(Vector3(0.3, 0.2, 1.0))
		p.rotation.y = c.rotation.y + 0.2
	else:
		p.global_position = c.to_global(Vector3(0.7, 0, 1.9))
		p.global_position.y = w.height(p.global_position.x, p.global_position.z)
		p.rotation.y = c.rotation.y + 0.3
	w.built.had = {"bottle": true} if fills else ({"names": {0: 1, 1: 1, 2: 1}} if args.has("tell") else {"sample": true} if args.has("bring") else {"note": true} if args.has("note") else {"fires": {0: 90.0}} if args.has("smoke") else {"fires": {0: 90.0, 1: 90.0, 2: 90.0}} if args.has("three") else {})
	for i in 40:
		await process_frame
	preload("res://scripts/pelt.gd").wear(args.has("fur"))
	c.use(p)
	c.set_process(false)
	w.fireside.set_process(false)
	if args.has("side") or args.has("over"):
		var eye := Camera3D.new()
		eye.fov = 50
		eye.near = 0.03
		root.add_child(eye)
		eye.global_position = c.to_global(Vector3(0.50, 1.15, 1.25) if args.has("over") else Vector3(-1.1, 0.75, -0.7) if fills else Vector3(-0.75, 1.25, 1.55))
		eye.look_at(c.to_global(Vector3(0, 0.35, -0.2) if fills else Vector3(-0.1, 0.75, 0.4)))
		eye.make_current()
	var near: Camera3D = null
	if args.has("near"): # close to the bottle, from between him and the other side
		near = Camera3D.new()
		near.fov = 40
		near.near = 0.02
		root.add_child(near)
		near.make_current()
	var i := 0
	var last: float = n[1] if n.size() > 1 else 99.0
	var ends: float = c.ENDS if fills else c.TOLD if args.has("tell") else c.READ if args.has("note") else c.SMOKE if args.has("smoke") else c.THREE if args.has("three") else (c.BROUGHT if args.has("bring") else c.GIVEN)
	var next: float = n[0] if n.size() else 0.5
	var step: float = n[2] if n.size() > 2 else 1.0
	while c.t < minf(last, ends) - 0.02:
		c.t += 1.0 / 60.0
		c.pose(1.0 / 60.0)
		if near:
			var on: Vector3 = c.bottle.global_transform * Vector3(0, 0.10, 0)
			near.global_position = on + c.global_basis * (Vector3(-0.25, 0.22, -0.42) if fills else Vector3(0.12, 0.16, 0.48))
			near.look_at(on)
		if c.t >= next - 0.001:
			for k in 2:
				await process_frame
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_png("res://shots/bottle_%02d.png" % i)
			i += 1
			next += step
	print("pictures: ", i)
	quit()
