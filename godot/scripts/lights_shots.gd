extends SceneTree
## Films the night of Day 5 as he sees it (night.gd) into shots/lights_*.png:
##   tools/open_shots.sh lights [from] [to] [step]      seconds since he opened his eyes; "fur" with the bear's fur over him, "told" if Ines has spoken of Viktor
##   tools/open_shots.sh lights close                    from E on
##   tools/open_shots.sh lights round                    looking round when they are brightest: up, to the sides, and at the others
##   tools/open_shots.sh lights rate                     what a frame costs with and without them
##   tools/open_shots.sh lights bed                      the bed by day
func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

func _take(n: int) -> void:
	for k in 3:
		await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("res://shots/lights_%02d.png" % n)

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
	var c: Node3D = w.fireside.bed.night
	var p: CharacterBody3D = w.player
	p.cam.make_current()
	for i in 10:
		await process_frame
	if args.has("bed"):
		w.evening.midday(0.4)
		p.set_physics_process(false)
		for v: Array in [[Vector3(1.6, 1.66, 0.6), 1.1, -0.62], [Vector3(-0.3, 1.5, 1.2), -0.15, -0.72], [Vector3(-1.5, 1.66, -1.6), -2.1, -0.6]]:
			p.global_position = c.to_global(v[0] * Vector3(1, 0, 1))
			p.cam.position.y = v[0].y
			p.rotation.y = v[1]
			p.cam.rotation.x = v[2]
			for i in 30:
				await process_frame
			await _take([1.1, -0.15, -2.1].find(v[1]))
		quit()
		return
	w.built.had = {"told": true} if args.has("told") else {}
	if args.has("fur"):
		w.furs = 2
	c.begin(p)
	var over := CanvasLayer.new()
	root.add_child(over)
	over.add_child(c.lids)
	c.lids.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.state = "looks"
	c.set_process(false)
	for i in 40: # the sky's light reaches the land over several frames
		await process_frame
	var round_: bool = args.has("round") or args.has("rate")
	var first: float = 70.0 if args.has("close") else (44.0 if round_ else (n[0] if n.size() else 1.0))
	while c.t < first - 0.001:
		c.pose(1.0 / 30.0)
		if int(c.t * 30.0) % 6 == 0: # the people move too, and the breath
			await process_frame
	if args.has("rate"):
		for look: Vector2 in [Vector2(0, 0.35), Vector2(0, 1.0)]:
			for on: bool in [true, false, true, false]:
				c.lights.visible = on
				for i in 30:
					await process_frame
				var a := Time.get_ticks_usec()
				for i in 120:
					c.his = true
					c.want = look
					if on:
						c.pose(1.0 / 60.0)
					await process_frame
				print("%s  %s  %.2f ms" % [look, "with the lights" if on else "without", (Time.get_ticks_usec() - a) / 120000.0])
		quit()
		return
	if round_:
		var i := 0
		for look: Vector2 in [Vector2(0.0, 1.35), Vector2(-1.7, 0.25), Vector2(1.7, 0.12), Vector2(1.3, 0.03), Vector2(0.0, -0.16), Vector2(0.8, 0.7)]:
			c.turn(Vector2.ZERO)
			c.want = look
			for k in 40:
				c.pose(1.0 / 30.0)
				if k % 4 == 0:
					await process_frame
			await _take(i)
			i += 1
		quit()
		return
	if args.has("close"):
		c.close()
	var i := 0
	var next: float = 0.0 if args.has("close") else first
	var last: float = n[1] if n.size() > 1 else 74.0
	var step: float = n[2] if n.size() > 2 else 6.0
	while (c.state == "closes" and c.shut < 6.9) if args.has("close") else c.t < last:
		c.pose(1.0 / 30.0)
		if int(c.t * 30.0) % 6 == 0:
			await process_frame
		if (c.shut if args.has("close") else c.t) >= next:
			await _take(i)
			i += 1
			next += 0.9 if args.has("close") else step
	print("pictures: ", i)
	quit()
