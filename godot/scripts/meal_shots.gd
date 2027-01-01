extends SceneTree
## Films the three sharing the peaches (peaches.gd) as he sees it, into shots/meal_*.png:
##   tools/open_shots.sh meal [from] [to] [step]     seconds into the scene; "side", "ines" or "tomas" from beside them, "own" with his old knife, "fur"
##   tools/open_shots.sh meal talk fur               or another of TALKS in chat.gd: a talk about something he found, one picture for each line
##   tools/open_shots.sh meal after                  the empty tin in the snow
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
	var n := []
	for a in args:
		if a.is_valid_float():
			n.append(a.to_float())
	if args.has("fur"):
		preload("res://scripts/pelt.gd").wear(true)
	w.evening.midday(0.4)
	var p: CharacterBody3D = w.player
	p.set_physics_process(false)
	for i in 30:
		await process_frame
	var talks := args.find("talk")
	var c: Node3D = w.fireside.chat if talks >= 0 else w.fireside.meal
	w.built.had = {} if args.has("own") else {"knife": true}
	w.built.had["peaches"] = true
	if talks >= 0:
		w.built.had["been"] = [args[talks + 1]]
	p.global_position = c.to_global(Vector3(0.1, 0, 0.9))
	p.rotation.y = c.global_rotation.y
	p.cam.make_current()
	c.use(p)
	c.set_process(false)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = 40.0
	var from: float = n[0] if n.size() else 1.0
	var to: float = n[1] if n.size() > 1 else 30.0
	var step: float = n[2] if n.size() > 2 else 2.6
	var times := []
	if talks >= 0:
		for q: Array in c.lines:
			times.append(float(q[0]) + 1.5)
	elif args.has("after"):
		times = [30.3]
	else:
		while from < to - 0.001:
			times.append(from)
			from += step
	var i := 0
	while i < times.size():
		c.t += 1.0 / 30.0
		c.pose(1.0 / 30.0)
		await process_frame
		if c.t < times[i]:
			continue
		for who: String in ["side", "ines", "tomas"]:
			if args.has(who):
				cam.make_current()
				if who == "side":
					cam.look_at_from_position(c.to_global(Vector3(0.9, 1.5, 1.3)), c.to_global(Vector3(-0.1, 0.75, -0.3)))
				elif who == "ines":
					cam.look_at_from_position(w.fireside.ines.to_global(Vector3(-0.35, 1.15, 1.05)), w.fireside.ines.to_global(Vector3(0.08, 0.86, 0.25)))
				else:
					cam.look_at_from_position(w.tomas.to_global(Vector3(0.45, 0.85, 1.25)), w.tomas.to_global(Vector3(-0.15, 0.58, 0.25)))
		for k in 2:
			await process_frame
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("res://shots/meal_%02d.png" % i)
		i += 1
	print("pictures: ", i)
	quit()
