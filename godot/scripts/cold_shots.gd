extends SceneTree
## Pictures of the cold and of a fire burning down, and what the frost costs. Run it through tools/cold_shots.sh (cold_shots.sh frost: only the frost).
var w: Node3D
var hud: CanvasLayer
var cold: Node

func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_run()

func _snap(n: String, frames := 12) -> void:
	for i in frames:
		await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("res://shots/cold_%s.png" % n)

func _stand(p: Vector2, at: Vector3) -> void:
	w.player.position = w.at(p.x, p.y, 0.03)
	var to: Vector3 = at - w.player.position - Vector3.UP * 1.66
	w.player.rotation.y = atan2(-to.x, -to.z)
	w.player.cam.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())

func _time(what: String) -> void:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for with: bool in [true, false, true, false]:
		hud.visible = with
		cold.mine.visible = with
		cold.his.visible = with
		for i in 20:
			await process_frame
		var a := Time.get_ticks_usec()
		var gpu := 0.0
		for i in 60:
			await process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()) / 60.0
		print("%s, %s: %.1f ms a frame, %.2f on the graphics chip" % [what, "with frost and breath" if with else "without", (Time.get_ticks_usec() - a) / 60000.0, gpu])
	hud.visible = true
	cold.mine.visible = true
	cold.his.visible = true

func _breathe(who: Node, at: float) -> void:
	for i in 900:
		if absf(fmod(who.clock, 1.0) - at) < 0.02:
			return
		await process_frame

func _run() -> void:
	for i in 100:
		if root.mode == Window.MODE_WINDOWED and root.size == Vector2i(1600, 900):
			break
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(1600, 900)
		await process_frame
	w = (load("res://scenes/wreck_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await process_frame
	w.player.set_physics_process(false)
	hud = preload("res://scripts/hud.gd").new()
	root.add_child(hud)
	hud.ice_mat.set_shader_parameter("noise_t", w.noise_tex)
	cold = preload("res://scripts/cold.gd").new(w, hud)
	cold.paused = true
	root.add_child(cold)
	w.player.cam.make_current()
	w.evening.show_at(0.56)
	w.fire.clear()
	var lake: Vector3 = Vector3(36, 14, -640)
	_stand(Vector2(8.4, 12.8), lake)
	for i in 60:
		await process_frame
	await _breathe(cold.mine, 0.32)
	await _snap("0_breath", 1)
	for c: float in [0.55, 0.35, 0.15, 0.0]:
		cold.warmth = c
		cold.health = 1.0 if c > 0.0 else 0.5
		await _snap("1_warmth_%02d" % int(c * 100))
	await _time("full frost")
	cold.warmth = 0.2
	w.evening.show_at(1.0)
	await _snap("2_night", 40)
	if OS.get_cmdline_user_args().has("frost"):
		quit()
		return
	cold.warmth = 1.0
	_stand(Vector2(3.0, 1.0), w.tomas.global_transform * w.tomas.mouth_at().origin)
	w.tomas.talking = true
	for n in 2:
		w.fire.lay(5)
		w.fire.set_heat(1.0 if n == 0 else 0.0)
		w.evening.show_at(1.0 if n == 0 else 0.56)
		for i in 60:
			await process_frame
		await _breathe(cold.his, 0.30)
		await _snap("3_tomas_%d" % n, 1)
	_stand(Vector2(6.0, 1.4), w.fire.position + Vector3.UP * 0.2)
	w.evening.show_at(1.0)
	w.fire.set_heat(1.0)
	w.fire.kindle()
	w.fire.catching = false
	cold.set_process(false)
	hud.burn(1.0)
	await _snap("5_burn")
	hud.burn(0.0)
	cold.set_process(true)
	for f: float in [4.0, 2.4, 1.2, 0.4, 0.0]:
		w.fire.fuel = f
		w.fire.set_heat(w.fire._most_heat())
		await _snap("4_fuel_%02d" % int(f * 10), 50)
	quit()
