extends SceneTree
## Pictures of the places of the open day (docs/exploring.md), each with a post where it will stand: tools/open_shots.sh spots
## The eye stands where the forest and the land leave the view free.
const SPOTS := [["cabin", Vector2(856, 268), 26.0], ["tower", Vector2(-820, -552), 46.0], ["spring", Vector2(-672, -388), 22.0], ["waterfall", Vector2(-795, -306), 26.0],
	["bridge", Vector2(-596, -509), 26.0], ["grove", Vector2(-600, -612), 24.0], ["graves", Vector2(-330, -1254), 20.0], ["crewman", Vector2(-15, -1278.4), 12.0],
	["old_bear", Vector2(-864, -1444), 30.0], ["fire_1", Vector2(-596, 176), 20.0], ["fire_2", Vector2(-576, -1020), 20.0], ["fire_3", Vector2(432, -992), 20.0], ["radio_1", Vector2(126, 242), 12.0], ["radio_2", Vector2(631.4, -313.2), 12.0]]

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
	w.player.set_physics_process(false)
	w.evening.midday(0.4)
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 6000
	cam.fov = 66
	root.add_child(cam)
	cam.make_current()
	var args := OS.get_cmdline_user_args()
	for s: Array in SPOTS:
		if args.size() > 1 and not args.has(s[0]):
			continue
		var p: Vector2 = s[1]
		var post := MeshInstance3D.new()
		var pole := CylinderMesh.new()
		pole.top_radius = 0.06
		pole.bottom_radius = 0.06
		pole.height = 4.0
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("1e6fd0")
		pole.material = m
		post.mesh = pole
		root.add_child(post)
		post.position = w.at(p.x, p.y, 2.0)
		var trunks: Array[Vector2] = []
		var c := Vector2i((p / 32.0).floor())
		for j in range(-2, 3):
			for i in range(-2, 3):
				for kind: Array in w.forest.blocks.get(c + Vector2i(i, j), {}).values():
					for t: Transform3D in kind:
						trunks.append(Vector2(t.origin.x, t.origin.z))
		var best := Vector2.ZERO
		var least := INF
		for k in 48:
			var eye := p + Vector2.from_angle(k * TAU / 48.0) * float(s[2])
			var high: Vector3 = w.at(eye.x, eye.y, 1.7)
			var cost: float = absf(high.y - w.height(p.x, p.y)) * 0.12 + w._slope(eye.x, eye.y) * 2.0
			for f in range(1, 12):
				var on := high.lerp(w.at(p.x, p.y, 1.5), f / 12.0)
				cost += maxf(0.0, w.height(on.x, on.z) + 0.4 - on.y) * 6.0
			for t in trunks:
				var near := t.distance_to(Geometry2D.get_closest_point_to_segment(t, eye, p))
				cost += 1.5 if near < 2.0 else 0.0
				cost += 5.0 if t.distance_to(eye) < 3.0 else 0.0
			if cost < least:
				least = cost
				best = eye
		cam.position = w.at(best.x, best.y, 1.7)
		cam.look_at(w.at(p.x, p.y, 3.0))
		w.player.position = w.at(best.x, best.y)
		for i in 36:
			await process_frame
		var close := trunks.filter(func(t: Vector2) -> bool: return t.distance_to(p) < 8.0).size()
		print("%s height %.0f slope %.0f deg, %d trunks within 8 m, seen from %s" % [s[0], w.height(p.x, p.y), rad_to_deg(atan(w._slope(p.x, p.y))), close, best.round()])
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("res://shots/spot_%s.png" % s[0])
		post.free()
	quit()
