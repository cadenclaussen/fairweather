extends SceneTree
## Films Wren on the bench beside the crewman, as he sees it, into shots/bench_*.png:
##   tools/open_shots.sh sit [from] [to] [step]      seconds from when he begins to sit down (he reads at 21.6); "side", "front" or "near" from outside,
##   "dawn", "fur", "end" or "left": where he comes from, "told": Ines has told him about Viktor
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
	var args := OS.get_cmdline_user_args()
	if args.has("dawn"):
		w.evening.dawn()
	else:
		w.evening.midday(0.4)
	var n := []
	for a in args:
		if a.is_valid_float():
			n.append(a.to_float())
	var p: CharacterBody3D = w.player
	p.cam.make_current()
	p.set_physics_process(false)
	var c: Node3D = w.built.crewman.bench
	if args.has("told"):
		w.built.had["told"] = true
	for i in 4:
		await process_frame
	var o := Vector2(1.6, -0.1) if args.has("end") else (Vector2(-1.1, 0.7) if args.has("left") else Vector2(0.75, 1.35))
	p.global_position = c.to_global(Vector3(o.x, 0, o.y))
	p.global_position.y = w.height(p.global_position.x, p.global_position.z)
	var to: Vector3 = c.to_global(Vector3(0, 0.9, 0.1)) - p.cam.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	p.cam.rotation.x = -0.3
	for i in 40:
		await process_frame
	preload("res://scripts/pelt.gd").wear(args.has("fur"))
	print("ready: ", c.ready_for(p))
	c.use(p)
	c.set_process(false)
	print("walks ", "%.2f m in %.2f s" % [c.long, c.walk])
	var eye: Camera3D = null
	for q: Array in [["side", Vector3(2.0, 1.05, 1.15), Vector3(0.55, 0.62, 0.15), 40.0], ["front", Vector3(0.55, 1.15, 2.1), Vector3(0.42, 0.65, 0.1), 40.0], ["near", Vector3(0.62, 0.86, 0.95), Vector3(0.25, 0.50, 0.32), 40.0]]:
		if args.has(q[0]):
			eye = Camera3D.new()
			eye.near = 0.03
			root.add_child(eye)
			eye.global_position = c.to_global(q[1])
			eye.look_at(c.to_global(q[2]))
			eye.fov = q[3]
			eye.make_current()
	var i := 0
	var next: float = (n[0] if n.size() else 0.0) + c.walk
	var last: float = (n[1] if n.size() > 1 else 99.0) + c.walk
	var step: float = n[2] if n.size() > 2 else 1.0
	while c.t < minf(last, c.ends()) - 0.02:
		c.step(1.0 / 60.0)
		if c.waits:
			c.waits = false
		if c.t >= next - 0.001:
			for k in 2:
				await process_frame
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_png("res://shots/bench_%02d.png" % i)
			i += 1
			next += step
	quit()
