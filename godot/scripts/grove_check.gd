extends SceneTree
## Checks the dead grove without a window: Godot --headless --path godot --fixed-fps 60 -s scripts/grove_check.gd -- shots
## He walks from the bridge to the water, right round it and at it from every side: he must never get into it, never be caught and never fall.
var wrong := 0

func _initialize() -> void:
	_run()

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	wrong += 0 if ok else 1

func _run() -> void:
	await process_frame
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	var g: Node3D = w.grove
	var p: CharacterBody3D = w.player
	p.play = true
	var off := -INF
	for t: Array in g.trees.slice(0, g.trees.size() - 4): # the last four have fallen
		var o: Vector3 = t[1].origin
		off = maxf(off, o.y - w._soil(o.x, o.z))
	_expect(off < 0.0, "no tree stands above the ground (%.3f m)" % off)
	var step := 0.0
	for i in 400: # along the border the finer ground meets the valley's
		var f := i / 400.0
		for q: Array in [[Vector2(lerpf(g.FROM.x, g.TO.x, f), g.FROM.y), Vector2(0, 1)], [Vector2(lerpf(g.FROM.x, g.TO.x, f), g.TO.y), Vector2(0, -1)], [Vector2(g.FROM.x, lerpf(g.FROM.y, g.TO.y, f)), Vector2(1, 0)], [Vector2(g.TO.x, lerpf(g.FROM.y, g.TO.y, f)), Vector2(-1, 0)]]:
			var a: Vector2 = q[0] + q[1] * 0.02
			var b: Vector2 = q[0] - q[1] * 0.02
			step = maxf(step, absf(w._soil(a.x, a.y) - w._soil(b.x, b.y)))
	_expect(step < 0.05, "no step where the finer ground begins (%.3f m)" % step)
	var nearest := INF
	var deepest := INF
	var reached := 0
	var caught := []
	for k in 16:
		var way := Vector2.from_angle(TAU * k / 16.0)
		var from: Vector2 = g.POOL + way * 13.0
		p.global_position = w.at(from.x, from.y, 0.1)
		p.velocity = Vector3.ZERO
		var best := INF
		for i in 460:
			var to: Vector2 = g.POOL - Vector2(p.global_position.x, p.global_position.z)
			# he goes round a trunk that is in his way
			p.rotation.y = atan2(-to.x, -to.y) + (0.9 if i % 230 > 150 else 0.0)
			var e := InputEventKey.new()
			e.physical_keycode = KEY_W
			e.pressed = true
			Input.parse_input_event(e)
			await physics_frame
			var here := Vector2(p.global_position.x, p.global_position.z)
			var d: float = g.wet[g._at(here)].x if g.has(here.x, here.y) else 9.0
			best = minf(best, d)
			deepest = minf(deepest, p.global_position.y - w._soil(here.x, here.y))
		nearest = minf(nearest, best)
		if best < 0.7:
			reached += 1
		else:
			caught.append("%d: %.1f m" % [k, best])
	_expect(nearest > -0.35, "he never gets into the water (%.2f m from its edge)" % nearest)
	_expect(reached >= 14, "he can walk up to it from %d of 16 sides %s" % [reached, caught])
	_expect(deepest > -0.12, "and never sinks into the ground (%.2f m)" % deepest)
	print("wrong: ", wrong)
	quit(1 if wrong else 0)
