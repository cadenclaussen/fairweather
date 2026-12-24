extends SceneTree
## Walks from the start to several places without a window and reports where the feet end up:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/walk_check.gd -- shots
func _initialize() -> void:
	_run()

func _run() -> void:
	var w: Node3D = (load("res://scenes/wreck_night.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await physics_frame
	var t0 := Time.get_ticks_msec()
	for i in 60:
		await physics_frame
	print("60 physics steps take ms: ", Time.get_ticks_msec() - t0)
	var p: CharacterBody3D = w.player
	for goal: Vector2 in [Vector2(3.2, 3.0), Vector2(-1.6, -2.8), Vector2(30, -20), Vector2(0, 60), Vector2(0, 110)]:
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_W
		ev.pressed = true
		Input.parse_input_event(ev)
		var ev2 := InputEventKey.new()
		ev2.physical_keycode = KEY_SHIFT
		ev2.pressed = true
		Input.parse_input_event(ev2)
		var worst := 0.0
		var n := 0
		while n < 900 and Time.get_ticks_msec() - t0 < 45000 and Vector2(p.position.x, p.position.z).distance_to(goal) > 0.6:
			p.rotation.y = atan2(-(goal.x - p.position.x), -(goal.y - p.position.z))
			await physics_frame
			n += 1
			worst = maxf(worst, absf(p.position.y - w.height(p.position.x, p.position.z)))
		print("to %s: ended at %.1f, %.1f after %.1f s, feet at most %.2f m off the ground" % [goal, p.position.x, p.position.z, n / 60.0, worst])
	quit()
