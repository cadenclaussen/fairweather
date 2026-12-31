extends SceneTree
## Films the signal fires into shots/signal_*.png:
##   tools/open_shots.sh signal 1|2|3 [from] [to] [step]    he lights it, as he sees it, in seconds; "side" from beside him, "fur" with the bear's fur on
##   tools/open_shots.sh signal 1|2|3 burn 60 100 300       how it looks after so many seconds; "far" from the camp, "wide" from further off, "dusk" or "night"
##   tools/open_shots.sh signal flare [1|2|3]               the lookouts' flare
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
	var args := OS.get_cmdline_user_args()
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	if args.has("dusk"):
		w.evening.morning = false
		w.evening.hold = 0.62
		w.evening.show_at(0.62)
	elif args.has("night"):
		w.evening.morning = false
		w.evening.hold = 1.0
		w.evening.show_at(1.0)
	else:
		w.evening.midday(0.4)
	var n := []
	for a in args:
		if a.is_valid_float():
			n.append(a.to_float())
	var which := int(n.pop_front()) - 1 if n.size() else 0
	var p: CharacterBody3D = w.player
	p.cam.make_current()
	p.set_physics_process(false)
	var all: Node3D = w.built.signals
	var pyre: Node3D = all.pyres[which]
	var c: Node3D = all.scenes[which]
	var at := func(q: Vector3) -> Vector3:
		var g: Vector3 = pyre.to_global(q)
		return Vector3(g.x, w._soil(g.x, g.z) + q.y, g.z)
	p.global_position = at.call(Vector3(0.5, 0, 2.7))
	p.rotation.y = pyre.rotation.y + 0.15
	w.bases.update_around(p.position)
	w.forest.update_around(p.position)
	for i in 40:
		await process_frame
	preload("res://scripts/pelt.gd").wear(args.has("fur"))
	var count := [0]
	var shoot := func() -> void:
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("res://shots/signal_%02d.png" % count[0])
		count[0] += 1
	if args.has("burn") or args.has("flare"):
		var eye := Camera3D.new()
		eye.fov = 60
		eye.far = 6000
		root.add_child(eye)
		eye.global_position = at.call(Vector3(1.4, 1.66, 5.6))
		eye.look_at(pyre.global_position + Vector3.UP * 1.9)
		if args.has("wide"):
			eye.global_position = at.call(Vector3(9, 1.7, 14))
			eye.look_at(pyre.global_position + Vector3.UP * 9.0)
		if args.has("far"):
			eye.global_position = Vector3(20, w._soil(20, -190) + 1.7, -190) # out on the lake
			eye.fov = 50
			eye.look_at(pyre.global_position + Vector3.UP * 60.0)
		if args.has("flare"):
			eye.fov = 50
			eye.look_at(all.flare.global_position + Vector3.UP * 60.0)
		eye.make_current()
		w.bases.update_around(eye.position)
		w.forest.update_around(eye.position)
		if args.has("flare"):
			n = [0.6, 1.5, 3.0, 6.0, 12.0, 20.0]
			all.fly()
		for s: float in n:
			if args.has("flare"):
				while all.flare_t < s:
					await process_frame
			else:
				if s > 3.0:
					all.resume(which, s - 1.0)
				else:
					pyre.age = 0.0
				while pyre.age < s:
					await process_frame
			for k in 2:
				await process_frame
			shoot.call()
		print("pictures: ", count[0])
		quit()
		return
	c.use(p)
	c.set_process(false)
	if args.has("side"):
		var eye := Camera3D.new()
		eye.fov = 52
		eye.near = 0.03
		root.add_child(eye)
		eye.global_position = pyre.to_global(Vector3(-1.05, 0.85, 1.75))
		eye.look_at(pyre.to_global(Vector3(0.10, 0.42, 1.10)))
		eye.make_current()
	var last: float = n[1] if n.size() > 1 else 99.0
	var next: float = n[0] if n.size() else 0.5
	var step: float = n[2] if n.size() > 2 else 1.0
	while c.t < minf(last, c.ENDS) - 0.02:
		c.t += 1.0 / 30.0
		c.pose(1.0 / 30.0)
		if c.t > c.CATCH or c.t >= next - 0.001: # the smoke rises with the frames
			await process_frame
		if c.t >= next - 0.001:
			await process_frame
			shoot.call()
			next += step
	print("pictures: ", count[0])
	quit()
