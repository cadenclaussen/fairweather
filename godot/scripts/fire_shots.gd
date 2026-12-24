extends SceneTree
## Pictures of the fire at sunset and at night, and what it costs. Run it through tools/fire_shots.sh.
var w: Node3D
var cam := Camera3D.new()

func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

func _snap(n: String, frames := 12) -> void:
	for i in frames:
		await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("res://shots/fire_%s.png" % n)

func _from(eye: Vector3, at: Vector3) -> void:
	cam.position = w.fire.position + eye
	cam.look_at(w.fire.position + at)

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
	cam.near = 0.05
	cam.far = 6000
	cam.fov = 62
	root.add_child(cam)
	cam.make_current()
	w.evening.show_at(0.56)
	w.fire.clear()
	_from(Vector3(1.5, 1.5, 2.0), Vector3(-0.4, 0.3, -0.3))
	await _snap("0_cold", 40)
	w.fire.lay(5)
	w.fire.kindle()
	for t: float in [0.10, 0.28, 0.55, 1.0]:
		while w.fire.heat < t:
			await process_frame
		await _snap("1_heat_%02d" % int(t * 10), 1)
	for i in 120: # let the smoke rise
		await process_frame
	await _snap("2_sunset")
	w.evening.show_at(1.0)
	await _snap("3_night", 40)
	_from(Vector3(0.9, 0.75, 1.2), Vector3(0, 0.32, 0))
	await _snap("4_close")
	_from(Vector3(0.5, 1.66, 0.9), Vector3(0, 0.1, 0))
	await _snap("5_above")
	_from(Vector3(5.5, 1.66, 7.0), Vector3(-1.5, 0.8, -1.5))
	await _snap("6_camp")
	_from(Vector3(1.5, 1.5, 2.0), Vector3(-0.4, 0.3, -0.3))
	var a := Time.get_ticks_usec()
	for i in 90:
		await process_frame
	print("by the fire %.1f ms" % ((Time.get_ticks_usec() - a) / 90000.0))
	# what he sees with wood in his arms
	w.evening.show_at(0.5)
	w.fire.clear()
	w.player.cam.make_current()
	for n in [2, 5]:
		w.wood.carry(n)
		w.player.cam.rotation.x = 0.0 if n == 2 else -0.5
		await _snap("7_arms_%d" % n, 25)
	w.wood.carry(0)
	cam.make_current()
	for i in 2:
		var b: Vector3 = w.wood.where(w.wood.lying[i + 2]) - w.fire.position
		_from(b - Vector3(b.x, 0, b.z).normalized() * 3.5 + Vector3.UP * 1.5, b)
		await _snap("8_branch_%d" % i, 20)
	quit()
