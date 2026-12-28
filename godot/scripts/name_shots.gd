extends SceneTree
## Films Wren at the graves as he sees it into shots/names_*.png:
##   tools/open_shots.sh names [1|2|3 as "grave1"] [from] [to] [step]      seconds from when he kneels; "side" from beside him, "last": the end after the third, "fur", "foot" or "back": where he comes from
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
	var c: Node3D = w.built.graves.names
	var which := 0
	for i in 3:
		if args.has("grave%d" % (i + 1)):
			which = i
	for i in 4:
		await process_frame
	var o: Vector2 = w.built.graves._place(which, Vector2(0.4, -2.9) if args.has("back") else (Vector2(0.1, 1.55) if args.has("foot") else Vector2(1.0, 0.5)))
	p.global_position = c.to_global(Vector3(o.x, 0, o.y))
	p.global_position.y = w.height(p.global_position.x, p.global_position.z)
	var to: Vector3 = c.to_global(w.built.graves.boards[which].origin) - p.cam.global_position
	p.rotation.y = atan2(-to.x, -to.z) + 0.15
	p.cam.rotation.x = -0.2
	if args.has("last"):
		w.built.had["names"] = {(which + 1) % 3: true, (which + 2) % 3: true}
	for i in 40:
		await process_frame
	preload("res://scripts/pelt.gd").wear(args.has("fur"))
	c.use(p)
	c.set_process(false)
	print("grave ", c.on + 1, ", walks ", "%.2f m in %.2f s" % [c.long, c.walk])
	var eye: Camera3D = null
	if args.has("side"):
		eye = Camera3D.new()
		eye.fov = 45
		eye.near = 0.03
		root.add_child(eye)
		eye.global_position = c.to_global(w.built.graves.boards[which] * Vector3(-0.75, 0.32, 0.75))
		eye.look_at(c.to_global(w.built.graves.boards[which] * Vector3(0.12, -0.06, 0.1)))
		eye.make_current()
	var i := 0
	var next: float = (n[0] if n.size() else 0.0) + c.walk
	var last: float = (n[1] if n.size() > 1 else 99.0) + c.walk
	var step: float = n[2] if n.size() > 2 else 1.0
	while c.t < minf(last, c.ends()) - 0.02:
		c.t += 1.0 / 60.0
		c.pose(1.0 / 60.0)
		for s: Node3D in c.snows:
			s._process(1.0 / 60.0)
			s.set_process(false)
		if c.t >= next - 0.001:
			for k in 2:
				await process_frame
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_png("res://shots/names_%02d.png" % i)
			i += 1
			next += step
	print("pictures: ", i)
	quit()
