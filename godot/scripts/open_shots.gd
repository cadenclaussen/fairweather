extends SceneTree
## Pictures of the open day (docs/exploring.md), and the frame rate. Run it with tools/open_shots.sh.
## Each view: where the eye stands, how high, where it looks, how high above the ground there, how wide
const VIEWS := {
	"start": [Vector2(8.4, 12.8), 1.66, Vector2(12, -30), 5.0, 60.0],
	"forest": [Vector2(24, 14), 1.6, Vector2(50, -10), 2.0, 60.0],
	"meadow": [Vector2(-72, -78), 1.7, Vector2(-150, -150), 1.0, 60.0],
	"lake": [Vector2(-31, -186), 1.7, Vector2(60, -420), 8.0, 60.0],
	"slope": [Vector2(14, 12), 1.7, Vector2(4, 70), 6.0, 60.0],
	"camp": [Vector2(12.5, 8.5), 1.7, Vector2(0, -2), 1.2, 60.0],
	"tracks": [Vector2(21.5, 12.5), 1.66, Vector2(15, 9), 0.0, 60.0],
	"wreck": [Vector2(3.4, 4.6), 1.7, Vector2(-1.6, -2.8), 1.2, 62.0],
	"shore": [Vector2(-60, -200), 1.7, Vector2(-110, -222), 0.3, 62.0],
	"gorge": [Vector2(-625, -500), 1.7, Vector2(-575, -545), 6.0, 66.0],
	"den": [Vector2(125, 158), 1.6, Vector2(130, 168), 0.8, 62.0],
	"fall": [Vector2(-792, -326), 1.7, Vector2(-794.5, -299), 7.0, 72.0],
	"fall_cleft": [Vector2(-793.2, -303.0), 14.0, Vector2(-794.6, -291.0), 20.5, 66.0],
	"fall_high": [Vector2(-790.0, -312.0), 24.0, Vector2(-794.8, -292.0), 20.0, 60.0],
	"fall_mouth": [Vector2(-793.6, -297.2), 22.6, Vector2(-794.9, -288.5), 23.4, 78.0],
	"fall_far": [Vector2(-786, -346), 3.5, Vector2(-795, -299), 9.0, 66.0],
	"fall_foot": [Vector2(-790.8, -307), 1.7, Vector2(-795, -300), 4.5, 78.0],
	"fall_up": [Vector2(-794.5, -304.8), 2.2, Vector2(-794.3, -297), 11.0, 78.0],
	"fall_in": [Vector2(-793.0, -292.3), 1.65, Vector2(-794.2, -295.2), 1.3, 84.0],
	"fall_rope": [Vector2(-794.0, -292.7), 1.1, Vector2(-794.75, -291.95), 0.0, 50.0],
	"fall_back": [Vector2(-792.7, -294.6), 1.65, Vector2(-794.75, -291.7), 0.5, 80.0],
	"fall_door": [Vector2(-792.6, -298.3), 2.0, Vector2(-794.0, -292.0), 1.0, 80.0],
	"station": [Vector2(-234, -1256), 1.7, Vector2(-240, -1268), 1.6, 66.0],
	"cabin": [Vector2(850.5, 258), 1.7, Vector2(856, 268), 1.6, 62.0],
	"cabin_side": [Vector2(847, 271), 1.8, Vector2(856, 268), 1.5, 62.0],
	"cabin_porch": [Vector2(855.0, 261.6), 1.65, Vector2(855.9, 265.3), 1.2, 66.0],
	"cabin_in": [Vector2(855.75, 266.2), 1.72, Vector2(856.0, 270.6), 0.95, 80.0],
	"cabin_back": [Vector2(856.7, 270.2), 1.72, Vector2(855.0, 265.6), 0.8, 80.0],
	"cabin_wall": [Vector2(855.8, 268.6), 1.72, Vector2(855.85, 270.6), 1.45, 66.0],
	"cabin_bunk": [Vector2(856.2, 268.6), 1.72, Vector2(854.4, 269.6), 0.5, 66.0],
	"cabin_stove": [Vector2(855.9, 268.0), 1.6, Vector2(857.5, 269.2), 0.5, 66.0],
	"tower": [Vector2(-836, -545), 1.7, Vector2(-820, -552), 8.5, 74.0],
	"tower_far": [Vector2(-832, -536), 21.0, Vector2(-820, -552), 12.0, 60.0],
	"tower_foot": [Vector2(-823.5, -558.5), 1.7, Vector2(-820, -553), 4.5, 78.0],
	"tower_deck": [Vector2(-817.9, -554.0), 15.75, Vector2(-821.8, -551.0), 14.9, 78.0],
	"tower_in": [Vector2(-818.8, -553.1), 15.7, Vector2(-820.8, -550.6), 14.7, 78.0],
	"spring": [Vector2(-662.6, -391.8), 1.7, Vector2(-682, -386.8), 0.6, 70.0],
	"spring_near": [Vector2(-667.2, -385.0), 1.7, Vector2(-680.5, -387.6), 0.4, 74.0],
	"spring_edge": [Vector2(-678.2, -379.0), 1.6, Vector2(-683.0, -388.5), 0.2, 70.0],
	"spring_falls": [Vector2(-677.4, -386.6), 1.2, Vector2(-684.2, -387.6), 0.3, 66.0],
	"spring_source": [Vector2(-691.6, -386.2), 1.5, Vector2(-697.4, -387.3), 0.4, 62.0],
	"spring_down": [Vector2(-697.0, -384.2), 1.9, Vector2(-676, -387.4), 0.4, 74.0],
	"spring_run": [Vector2(-663.0, -374.6), 1.7, Vector2(-673, -385.5), 0.6, 62.0],
	"spring_tower": [Vector2(-817.6, -549.6), 15.75, Vector2(-674, -387), 6.0, 40.0],
	"spring_top": [Vector2(-672, -376), 17.0, Vector2(-682, -387), 0.0, 66.0],
	"bridge": [Vector2(-593.6, -506.0), 1.7, Vector2(-597.0, -530), -1.5, 70.0], # heights above the near landing
	"bridge_near": [Vector2(-595.7, -511.6), 1.62, Vector2(-596.6, -515.2), -0.6, 78.0],
	"bridge_down": [Vector2(-595.9, -512.7), 1.62, Vector2(-597.2, -519.5), -9.0, 84.0],
	"bridge_side": [Vector2(-616, -511.5), 3.8, Vector2(-594, -537), -3.0, 72.0],
	"bridge_far": [Vector2(-595.4, -581.0), -1.7, Vector2(-596.2, -560), -4.6, 68.0],
	"bridge_post": [Vector2(-597.9, -510.4), 1.5, Vector2(-596.5, -512.4), 0.35, 60.0],
	"bridge_sill": [Vector2(-597.3, -513.6), 1.0, Vector2(-596.45, -512.3), -0.05, 60.0],
	"bridge_whole": [Vector2(-572, -545), 6.0, Vector2(-597, -544), -5.0, 88.0],
	"bridge_below": [Vector2(-580, -550), -84.0, Vector2(-597, -541), -3.0, 60.0],
	"grove": [Vector2(-595.6, -582.0), 1.7, Vector2(-596.5, -606), 1.6, 66.0],
	"grove_edge": [Vector2(-594.6, -597.6), 1.7, Vector2(-597.5, -611), 1.4, 72.0],
	"grove_low": [Vector2(-589.2, -599.8), 1.1, Vector2(-599.5, -611), 1.2, 66.0],
	"grove_seep": [Vector2(-603.2, -611.6), 1.6, Vector2(-613, -612.6), 0.3, 66.0],
	"grove_back": [Vector2(-611.5, -616.0), 1.9, Vector2(-595.5, -606.0), 0.0, 70.0],
	"grove_tree": [Vector2(-601.6, -603.6), 1.6, Vector2(-600.9, -606.4), 0.9, 60.0],
	"grove_wood": [Vector2(-600.4, -590.6), 1.65, Vector2(-601.8, -588.0), 1.4, 60.0],
	"grove_crust": [Vector2(-593.2, -598.9), 1.5, Vector2(-593.8, -601.0), 0.0, 70.0],
	"grove_root": [Vector2(-608.6, -605.6), 1.5, Vector2(-606.0, -603.6), 0.5, 55.0],
	"grove_snap": [Vector2(-584.6, -610.4), 1.5, Vector2(-586.3, -612.2), 0.4, 55.0],
	"grove_butt": [Vector2(-586.5, -614.4), 1.4, Vector2(-586.7, -612.1), 0.5, 55.0],
	"grove_root2": [Vector2(-609.3, -621.6), 1.6, Vector2(-607.0, -622.0), 0.5, 60.0],
	"grove_snap2": [Vector2(-583.4, -597.0), 1.5, Vector2(-585.6, -595.8), 0.4, 60.0],
	"grove_top": [Vector2(-588, -590), 19.0, Vector2(-597, -608), 0.0, 66.0],
	"lair": [Vector2(-833.0, -1412.5), 1.66, Vector2(-856.0, -1441.0), 0.6, 66.0],
	"lair_gate": [Vector2(-831.6, -1413.2), 1.66, Vector2(-835.5, -1416.5), 1.9, 66.0],
	"lair_claws": [Vector2(-833.6, -1414.9), 1.66, Vector2(-835.5, -1416.5), 2.0, 60.0],
	"lair_skull": [Vector2(-855.6, -1441.3), 1.3, Vector2(-854.0, -1442.3), 0.25, 50.0],
	"lair_bed": [Vector2(-859.2, -1441.0), 1.66, Vector2(-865.2, -1446.0), 0.4, 66.0],
	"lair_elk": [Vector2(-855.6, -1438.6), 1.5, Vector2(-852.8, -1441.6), 0.3, 66.0],
	"lair_prints": [Vector2(-843.0, -1423.0), 1.66, Vector2(-845.5, -1427.5), 0.0, 66.0],
	"crewman": [Vector2(-25.0, -1280.6), 1.66, Vector2(-13.0, -1278.0), 0.9, 66.0],
	"crewman_ridge": [Vector2(-19.5, -1281.0), 1.66, Vector2(-13.0, -1277.5), 0.7, 74.0],
	"crewman_side": [Vector2(-18.0, -1277.0), 1.66, Vector2(-15.0, -1278.6), 0.6, 74.0],
	"crewman_path": [Vector2(-40.0, -1262.0), 1.66, Vector2(-18.0, -1266.0), 2.6, 74.0],
	"crewman_meadow": [Vector2(-66.0, -1246.0), 1.66, Vector2(-24.0, -1268.0), 4.0, 74.0],
	"crewman_up": [Vector2(-18.0, -1212.0), 1.66, Vector2(-50.0, -1238.0), 8.0, 74.0],
	"graves": [Vector2(-325.6, -1245.6), 1.7, Vector2(-330.2, -1254.2), 0.7, 62.0],
	"graves_far": [Vector2(-326.0, -1237.0), 1.7, Vector2(-330, -1254), 1.4, 62.0],
	"graves_near": [Vector2(-330.6, -1250.9), 1.62, Vector2(-330.1, -1254.8), 0.35, 74.0],
	"graves_1": [Vector2(-331.5, -1253.2), 1.05, Vector2(-331.8, -1255.1), 0.62, 60.0],
	"graves_2": [Vector2(-329.7, -1253.3), 1.05, Vector2(-330.0, -1255.3), 0.62, 60.0],
	"graves_3": [Vector2(-328.0, -1253.1), 1.05, Vector2(-328.2, -1254.9), 0.62, 60.0],
	"graves_glasses": [Vector2(-327.95, -1254.0), 1.0, Vector2(-328.02, -1254.95), 0.72, 40.0],
	"graves_stones": [Vector2(-333.3, -1252.6), 1.0, Vector2(-331.5, -1254.0), 0.2, 60.0],
	"graves_side": [Vector2(-334.2, -1252.6), 1.5, Vector2(-329.5, -1254.2), 0.3, 66.0],
	"graves_back": [Vector2(-326.2, -1258.6), 1.7, Vector2(-330, -1253.0), 0.5, 66.0],
	"graves_shovel": [Vector2(-325.9, -1252.4), 1.45, Vector2(-327.0, -1254.4), 0.55, 60.0],
	"signal1": [Vector2(-603.5, 180.0), 1.66, Vector2(-596.0, 176.0), 1.2, 62.0],
	"signal1_far": [Vector2(-560.0, 164.0), 1.66, Vector2(-596.0, 176.0), 2.0, 50.0],
	"signal2": [Vector2(-583.0, -1018.5), 1.66, Vector2(-576.0, -1020.0), 1.2, 62.0],
	"signal2_far": [Vector2(-562.0, -996.0), 1.66, Vector2(-576.0, -1020.0), 2.0, 55.0],
	"signal3": [Vector2(433.5, -999.0), 1.66, Vector2(432.0, -992.0), 1.0, 62.0],
	"signal3_far": [Vector2(414.0, -1008.0), 1.66, Vector2(432.0, -992.0), 1.5, 55.0],
	"signal_in": [Vector2(-598.2, 176.3), 1.0, Vector2(-596.7, 176.1), 0.15, 60.0],
	"signal_board": [Vector2(-598.0, 180.6), 1.55, Vector2(-597.3, 178.6), 1.25, 50.0],
	"radio_hill": [Vector2(131.5, 250.0), 1.9, Vector2(122.0, 236.0), 0.6, 66.0],
	"radio_cairn": [Vector2(125.8, 243.2), 1.66, Vector2(126.8, 240.0), 0.7, 60.0],
	"radio_view": [Vector2(126.0, 242.0), 1.66, Vector2(-130, -126), 0.0, 66.0],
	"radio_mast": [Vector2(626.0, -306.5), 1.66, Vector2(632.0, -316.0), 3.0, 74.0],
	"radio_box": [Vector2(631.0, -313.6), 1.6, Vector2(631.9, -315.9), 0.6, 66.0],
	"radio_crest": [Vector2(631.4, -313.2), 1.66, Vector2(-130, -126), 0.0, 66.0],
	"radio_far": [Vector2(604.0, -340.0), 1.66, Vector2(632.0, -316.0), 4.0, 50.0],
	"above": [Vector2(60, 130), 110.0, Vector2(-90, -130), 0.0, 60.0]}

func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for i in 200:
		if root.mode == Window.MODE_WINDOWED and root.size == Vector2i(1600, 900):
			break
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1600, 900)
		await process_frame
	var t0 := Time.get_ticks_msec()
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	print("load ms ", Time.get_ticks_msec() - t0)
	w.player.set_physics_process(false)
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 6000
	root.add_child(cam)
	cam.make_current()
	# somebody walked past the "tracks" view
	var at := Vector2(24, 13)
	for i in 34:
		var way := Vector2.from_angle(PI + 0.55 * sin(i * 0.13) + 0.35)
		at += way * 0.7
		w.tracks.step(at + Vector2(way.y, -way.x) * (0.105 if i % 2 else -0.105), way.angle(), 0.9)
	var noon := args.has("noon")
	if noon:
		w.evening.midday(0.4)
	elif args.has("dusk"):
		w.evening.show_at(w.evening.DUSK)
	else:
		w.evening.dawn()
	if args.has("lit"): # the signal fires burn
		for k in 3:
			w.built.signals.resume(k, 150.0)
	if args.has("later"): # a minute goes by, so that steam has risen
		Engine.time_scale = 12.0
		await create_timer(60.0).timeout
		Engine.time_scale = 1.0
	for i in 30: # the light from the sky reaches the land over several frames
		await process_frame
	var named := Array(args).filter(func(a: String) -> bool: return VIEWS.has(a))
	for n: String in VIEWS:
		if (named or Array(OS.get_cmdline_user_args()).has("map")) and not named.has(n):
			continue
		var v: Array = VIEWS[n]
		cam.fov = v[4]
		cam.position = w.at(v[0].x, v[0].y, v[1])
		cam.look_at(w.at(v[2].x, v[2].y, v[3]))
		if n in ["fall_in", "fall_door", "fall_rope", "fall_back"]: # above the floor of the hollow
			cam.position.y = 147.6 + v[1]
			cam.look_at(Vector3(v[2].x, 147.6 + v[3], v[2].y))
		elif n in ["fall_cleft", "fall_high", "fall_mouth"]:
			cam.position.y = 136.0 + v[1]
			cam.look_at(Vector3(v[2].x, 136.0 + v[3], v[2].y))
		elif n in ["fall", "fall_far", "fall_foot", "fall_up"]:
			cam.look_at(Vector3(v[2].x, 136.0 + v[3], v[2].y))
		if n in ["tower_deck", "tower_in", "tower_far"]: # heights above the middle of the tower, not above the rock below him
			var g: float = w.height(-820, -552)
			cam.position.y = g + v[1]
			cam.look_at(Vector3(v[2].x, g + v[3], v[2].y))
		if n.begins_with("bridge"):
			var g: float = w.built.bridge.position.y
			cam.position.y = g + v[1]
			cam.look_at(Vector3(v[2].x, g + v[3], v[2].y))
			if args.has("mended"): # both, one after the other
				w.built.bridge.whole = true
				for i in 12:
					await process_frame
				RenderingServer.force_draw(false)
				root.get_texture().get_image().save_png("res://shots/open_%s_mended.png" % n)
			w.built.bridge.whole = false
		w.player.position = w.at(v[0].x, v[0].y)
		for i in 40:
			await process_frame
		var a := Time.get_ticks_usec()
		for i in 60:
			await process_frame
		print("%s  %.1f ms  %.1fM triangles" % [n, (Time.get_ticks_usec() - a) / 60000.0, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("res://shots/open_%s%s.png" % ["noon_" if noon else "", n])
	if named.is_empty() or args.has("map"):
		w.player.position = w.at(-560, -470)
		w.on = 4
		w.player.play = true
		if not w.places:
			w._open()
			w.read_map(true)
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		for i in 50:
			await process_frame
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("res://shots/open_map.png")
	quit()
