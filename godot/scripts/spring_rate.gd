extends SceneTree
## Prints how long a frame takes at the hot spring, with him in it, and what each part costs:
##   tools/open_shots.sh wade rate
func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

func _ms(w: Node3D) -> float:
	for i in 12:
		await process_frame
	var t := 0.0
	for i in 40:
		await process_frame
		t += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
	return t / 40.0

func _run() -> void:
	await process_frame
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	w.evening.midday(0.4)
	var p: CharacterBody3D = w.player
	p.cam.make_current()
	for v: Array in [["in the pool, looking up the terraces", Vector2(-672.6, -386.6), PI / 2.0, 0.05], ["in the pool, looking down", Vector2(-672.6, -386.6), PI / 2.0, -0.8], ["from the top", Vector2(-697.5, -387.2), -PI / 2.0, -0.35], ["at the camp", Vector2(8.4, 12.8), 0.0, 0.0]]:
		p.velocity = Vector3.ZERO
		p.position = w.at(v[1].x, v[1].y, 0.05)
		p.rotation.y = v[2]
		p.cam.rotation.x = v[3]
		for i in 90:
			await process_frame
		var all: float = await _ms(w)
		var line := "%-38s %.1f ms" % [v[0], all]
		if v[0] != "at the camp":
			w.spring.water.next_pass = null
			for part: Array in [["water", w.spring.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D and n.material_override == w.spring.water or n is MeshInstance3D and n.get_surface_override_material(0) == w.spring.water)], ["steam", w.spring.steam], ["him", [w.wade]], ["plants", [w.undergrowth] if w.get("undergrowth") else []], ["everything there", [w.spring]]]:
				for n: Node3D in part[1]:
					n.visible = false
				line += "   %s %.1f" % [part[0], all - await _ms(w)]
				for n: Node3D in part[1]:
					n.visible = true
		print(line)
	quit()
