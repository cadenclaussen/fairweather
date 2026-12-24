extends SceneTree
## Takes pictures and measures the frame rate. It opens a window, so keep it on the laptop's own screen:
##   Godot --path godot --windowed --resolution 1600x900 --screen $(godot/tools/laptop_screen.sh) --disable-vsync --audio-driver Dummy -s scripts/shots.gd -- shots
const VIEWS := [["heli_side", Vector3(3.4, 1.7, 4.6), Vector3(-1.6, 1.2, -2.8), 62.0], ["heli_nose", Vector3(5.2, 1.6, -3.6), Vector3(-0.6, 1.0, -3.2), 58.0], ["heli_tail", Vector3(-6.2, 1.6, 2.6), Vector3(-3.0, 1.1, -1.6), 58.0], ["heli_cabin", Vector3(1.2, 1.55, -0.2), Vector3(-0.8, 0.9, -3.4), 62.0], ["heli_torn_tail", Vector3(-5.6, 1.7, 30.0), Vector3(-9, 10.6, 36), 60.0], ["fireside", Vector3(5.6, 1.25, 2.6), Vector3(1.6, 0.6, 0.2)], ["tomas", Vector3(3.55, 1.05, 1.15), Vector3(1.85, 0.62, 0.5)], ["face", Vector3(3.0, 0.92, 0.30), Vector3(1.95, 0.83, 0.42), 24.0], ["face_side", Vector3(2.75, 0.95, 1.25), Vector3(1.93, 0.72, 0.42), 36.0]]

const WIDE := [["rocks_base", Vector3(14.4, 1.55, 6.1), Vector3(12.4, 0.42, 3.2)],
	["right_base", Vector3(11, 1.66, 13), Vector3(32, 3, 16)],
	["east_base", Vector3(76, 1.66, 24), Vector3(92, 3, 26)],
	["hillside_base", Vector3(193, 1.66, 38), Vector3(208, 3, 42)],
	["fir_base", Vector3(-11.4, 0.85, -10.2), Vector3(-13, 0.35, -11), 48.0],
	["birch_base", Vector3(-9, 0.95, -13), Vector3(-10.5, 0.35, -14), 48.0],
	["start", Vector3(8.4, 1.66, 12.8), Vector3(12, 5, -30)], ["camp", Vector3(12.5, 1.7, 8.5), Vector3(0, 1.2, -2)], ["grove", Vector3(-12, 1.6, 3.5), Vector3(-30, 4.5, 16)], ["forest", Vector3(24, 1.6, 14), Vector3(50, 4, -10)], ["lake", Vector3(-31, 1.7, -186), Vector3(60, -48, -420)], ["meadow", Vector3(-72, 1.7, -78), Vector3(-150, -28, -150)], ["meadow_in", Vector3(-130, 1.7, -126), Vector3(-60, -20, -60)], ["above", Vector3(60, 150, 130), Vector3(-90, -20, -130)], ["slope", Vector3(14, 1.7, 12), Vector3(4, 24, 70)], ["floor", Vector3(14, 1.5, 9), Vector3(17.5, 0.0, 5)], ["west", Vector3(8.4, 1.66, 12.8), Vector3(-60, 12, -60)], ["moon", Vector3(-130, 1.66, -126), Vector3(-783.3, 531.9, 384.4), 60.0], ["moon_close", Vector3(-130, 1.66, -126), Vector3(-783.3, 531.9, 384.4), 8.0], ["moon_fire", Vector3(5.6, 1.66, 2.6), Vector3(-647.7, 560.9, 513.0), 62.0], ["tail_view", Vector3(-5.6, 1.66, 29.9), Vector3(20, 0, -170)], ["climb", Vector3(-1, 1.66, 20), Vector3(-7, 9, 34)], ["peak", Vector3(-130, 1.7, -126), Vector3(16, 230, 392)], ["snow", Vector3(128, 1.7, 408), Vector3(224, 265, 408)], ["cliff", Vector3(24, 1.7, 128), Vector3(24, 88, 148)]]

func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

## macOS opens the window full screen on some launches and not on others, which spoils comparisons
func _fix_size() -> void:
	for i in 200:
		if root.mode == Window.MODE_WINDOWED and root.size == Vector2i(1600, 900):
			break
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1600, 900)
		await process_frame
	print("window ", root.size)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	# the hours, night if none is named: several can be taken in one run
	var hours := {"day": 0.0, "gold": 0.40, "sunset": 0.56, "dusk": 0.72, "night": 1.0}
	var times := hours.keys().filter(func(n: String) -> bool: return args.has(n))
	if times.is_empty():
		times = ["night"]
	await _fix_size()
	var t0 := Time.get_ticks_msec()
	var w: Node3D = (load("res://scenes/wreck_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await process_frame
	print("load ms ", Time.get_ticks_msec() - t0)
	w.player.set_physics_process(false)
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 6000
	cam.fov = 60
	root.add_child(cam)
	cam.make_current()
	var views: Array = WIDE if args.has("wide") else VIEWS
	# name views to take only those, for example: shots.sh day wide floor grove
	var named := views.filter(func(v: Array) -> bool: return args.has(v[0]))
	for time: String in times:
		w.evening.show_at(hours[time])
		for i in 30: # the light from the sky reaches the land over several frames
			await process_frame
		for v in (views if named.is_empty() else named):
			if args.has("heli") and not String(v[0]).begins_with("heli"):
				continue
			var g: float = w.height(v[1].x, v[1].z)
			cam.fov = v[3] if v.size() > 3 else 60.0
			cam.position = v[1] + Vector3(0, g, 0)
			var ref_y: float = w.height(v[2].x, v[2].z) if v[0].ends_with("_base") else w.height(1.4, 0.7)
			cam.look_at(v[2] + Vector3(0, ref_y, 0))
			for i in 40:
				await process_frame
			var a := Time.get_ticks_usec()
			for i in 60:
				await process_frame
			var ms := (Time.get_ticks_usec() - a) / 60000.0
			print("%s %s  %.1f ms  %.0f fps  %.1fM triangles" % [time, v[0], ms, 1000.0 / ms, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
			# a covered window stops drawing: the frame rate is then far too high, but the picture is still right
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_png("res://shots/%s%s.png" % ["" if time == "night" else time + "_", v[0]])
	if OS.get_cmdline_user_args().has("cost"):
		cam.position = Vector3(8.4, 1.7 + w.height(8.4, 12.8), 12.8)
		cam.look_at(Vector3(16, 9 + w.height(1.4, 0.7), -60))
		var tests := {"all on": func() -> void: pass, "no volumetric fog": func() -> void: w.env.volumetric_fog_enabled = false, "no ssao either": func() -> void: w.env.ssao_enabled = false, "no moon shadow": func() -> void: w.moon.shadow_enabled = false, "no fire shadow": func() -> void: w.fire_light.shadow_enabled = false, "no msaa": func() -> void: root.msaa_3d = Viewport.MSAA_DISABLED, "no glow": func() -> void: w.env.glow_enabled = false, "trees and tufts hidden": func() -> void:
			for c in w.get_children():
				if c is MultiMeshInstance3D or (c is MeshInstance3D and (c.visibility_range_begin > 0 or c.visibility_range_end > 0)):
					c.hide()}
		for n: String in tests:
			tests[n].call()
			for i in 20:
				await process_frame
			var a := Time.get_ticks_usec()
			for i in 50:
				await process_frame
			print("%-24s %.1f ms" % [n, (Time.get_ticks_usec() - a) / 50000.0])
	quit()
