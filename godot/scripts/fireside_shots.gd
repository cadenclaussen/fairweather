extends SceneTree
## Pictures of Ines and Tomas at the fire on the open day (scripts/fireside.gd). Run it with "tools/open_shots.sh fire".
## Views: `VIEWS`. Hours: day, dusk, night (day if none is named). "film" takes one picture every fifth of a second of one view,
## "rate" prints what she costs. "warm" has her hold out her hands, "tomas" or "me" is what she looks at.
const VIEWS := { # from, height, to, height, width; measured from the fire along the way to her (x) and to her right (y)
	"both": [Vector2(-1.9, -3.4), 1.6, Vector2(1.5, 0.6), 0.75, 58.0],
	"across": [Vector2(-2.3, 0.3), 1.35, Vector2(2.2, 0.75), 0.75, 62.0],
	"her": [Vector2(1.05, -0.62), 1.25, Vector2(2.6, 0.02), 0.86, 46.0],
	"face": [Vector2(1.55, -0.18), 1.12, Vector2(2.6, 0.0), 1.10, 28.0],
	"hands": [Vector2(1.35, -0.50), 1.15, Vector2(2.25, 0.0), 0.55, 40.0],
	"feet": [Vector2(1.35, -0.95), 0.65, Vector2(2.35, 0.0), 0.15, 50.0],
	"side": [Vector2(2.75, -1.75), 1.0, Vector2(2.55, 0.0), 0.65, 52.0],
	"back": [Vector2(4.3, -0.9), 1.6, Vector2(2.6, 0.2), 0.62, 56.0],
	"above": [Vector2(5.6, 1.4), 4.2, Vector2(2.4, 1.6), 0.0, 62.0],
	"him": [Vector2(2.35, 0.25), 1.15, Vector2(2.2, 2.1), 0.75, 50.0]}

func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

func _run() -> void:
	var args := Array(OS.get_cmdline_user_args())
	for i in 200:
		if root.mode == Window.MODE_WINDOWED and root.size == Vector2i(1600, 900):
			break
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1600, 900)
		await process_frame
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	w.player.set_physics_process(false)
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 6000
	root.add_child(cam)
	cam.make_current()
	var ines: Node3D = w.fireside.ines
	var f := Vector2(w.FIRE)
	var x := (Vector2(ines.position.x, ines.position.z) - f).normalized()
	var y := -x.orthogonal() # towards Tomas
	if y.dot(Vector2(w.tomas.position.x, w.tomas.position.z) - f) < 0.0:
		y = -y
	var hours := args.filter(func(a: String) -> bool: return a in ["day", "dusk", "night"])
	var named := args.filter(func(a: String) -> bool: return VIEWS.has(a))
	if args.has("warm"):
		ines.warm_to = 1.0
		ines.next_warm = 99.0
	print("Tomas to Ines %.2f m, to the fire %.2f and %.2f m" % [w.tomas.position.distance_to(ines.position), Vector2(w.tomas.position.x, w.tomas.position.z).distance_to(f), Vector2(ines.position.x, ines.position.z).distance_to(f)])
	for h: String in (hours if hours else ["day"]):
		if h == "day":
			w.evening.midday(0.4)
		else:
			w.evening.show_at(w.evening.DUSK if h == "dusk" else w.evening.NIGHT)
		for i in 60:
			await process_frame
		for n: String in VIEWS:
			if named and not named.has(n):
				continue
			var v: Array = VIEWS[n]
			var a: Vector2 = f + x * v[0].x + y * v[0].y
			var b: Vector2 = f + x * v[2].x + y * v[2].y
			cam.fov = v[4]
			cam.position = w.at(a.x, a.y, v[1])
			cam.look_at(w.at(b.x, b.y, v[3]))
			if args.has("me") or args.has("tomas"):
				ines.gaze = cam.position if args.has("me") else w.fireside._his_eyes()
			for i in 50:
				await process_frame
			if args.has("rate"):
				for on: bool in [true, false, true, false]:
					w.fireside.visible = on
					w.fireside.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
					ines.process_mode = w.fireside.process_mode
					for i in 40:
						await process_frame
					var t := Time.get_ticks_usec()
					for i in 240:
						await process_frame
					print(n, " ", h, " with her " if on else " without ", "%.2f ms" % ((Time.get_ticks_usec() - t) / 240000.0))
				continue
			if args.has("film"):
				var next := Time.get_ticks_msec()
				for i in 24:
					while Time.get_ticks_msec() < next:
						await process_frame
					next += 200
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_jpg("res://shots/fireside_film_%02d.jpg" % i, 0.9)
				continue
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://shots/fireside_%s_%s.png" % [n, h])
	quit()
