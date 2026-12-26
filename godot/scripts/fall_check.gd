extends SceneTree
## Checks the frozen waterfall: its rock joins the valley, nothing grows in it, and he can walk into the hollow and to the rope.
##   Godot --headless --path godot --fixed-fps 60 -s scripts/fall_check.gd
var bad := 0

func _initialize() -> void:
	_run()

func _expect(ok: bool, what: String) -> void:
	print(("ok    " if ok else "WRONG ") + what)
	bad += 0 if ok else 1

func _run() -> void:
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	for i in 5:
		await physics_frame
	var f: Node3D = w.fall
	var space := w.get_world_3d().direct_space_state
	var down := func(x: float, z: float) -> Vector3:
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, 230, z), Vector3(x, 100, z))
		q.exclude = [f.bodies.ice.get_rid()]
		var hit := space.intersect_ray(q)
		return hit.position if hit else Vector3.INF
	# along the edges: just inside is the new rock, just outside the valley
	var worst := 0.0
	var where := Vector2.ZERO
	for i in 208:
		var t := (i + 0.5) * 0.25
		for q: Array in [[Vector2(f.FROM.x, f.FROM.y + t), Vector2(1, 0)], [Vector2(f.TO.x, f.FROM.y + t), Vector2(-1, 0)], [Vector2(minf(f.FROM.x + t, f.TO.x - 0.1), f.FROM.y), Vector2(0, 1)], [Vector2(minf(f.FROM.x + t, f.TO.x - 0.1), f.TO.y), Vector2(0, -1)]]:
			var a: Vector2 = q[0] + q[1] * 0.02
			var b: Vector2 = q[0] - q[1] * 0.02
			var step := 0.0 # against the hillside as it was: part of any difference is only its slope
			for c: Vector2 in [a, b]:
				step = maxf(step, absf(down.call(c.x, c.y).y - w._triangle(w.val_h, w.VAL_W, (c.x - w.VAL_X) / w.VAL_STEP, (c.y - w.VAL_Z) / w.VAL_STEP)))
			if step > worst:
				worst = step
				where = q[0]
	_expect(worst < 0.05, "the rock joins the valley (off by %.3f m at most, at %.1f %.1f)" % [worst, where.x, where.y])
	# what height() says is what he stands on, out in the open
	worst = 0.0
	for i in 400:
		var x: float = lerpf(f.FROM.x + 1, f.TO.x - 1, fmod(i * 0.618, 1.0))
		var z: float = lerpf(-322.0, -309.0, i / 400.0)
		var y: float = down.call(x, z).y
		worst = maxf(worst, absf(y - w.height(x, z)))
	_expect(worst < 0.12, "height() is the ground before the fall (off by %.3f m)" % worst)
	var trunks := 0
	for c in range(-2, 3):
		for d in range(-2, 3):
			for kind: Array in w.forest.blocks.get(Vector2i(floori(-794 / 32.0) + c, floori(-302 / 32.0) + d), {}).values():
				for t: Transform3D in kind:
					trunks += 1 if Vector2(t.origin.x + 794, t.origin.z + 304).length() < 11.0 else 0
	_expect(trunks == 0, "no tree stands in it (%d)" % trunks)
	# from the ledge through the gap in the ice and to the rope, on his own feet
	var p: CharacterBody3D = w.player
	var walk := func(to: Vector2, most: int) -> float:
		for i in most:
			var d := to - Vector2(p.position.x, p.position.z)
			if d.length() < 0.12:
				break
			p.rotation.y = atan2(-d.x, -d.y)
			if i == 0:
				_key(true)
			await physics_frame
		_key(false)
		for i in 10:
			await physics_frame
		return to.distance_to(Vector2(p.position.x, p.position.z))
	p.position = Vector3(-792.7, f.FLOOR + 0.9, -296.6)
	p.velocity = Vector3.ZERO
	for i in 40:
		await physics_frame
	_expect(p.is_on_floor() and absf(p.position.y - f.FLOOR) < 0.8, "he can stand on the ledge (%.2f m above the floor of the hollow)" % (p.position.y - f.FLOOR))
	var left: float = await walk.call(Vector2(-792.65, -293.4), 240)
	_expect(left < 0.4, "he gets in through the ice (%.2f m short)" % left)
	left = await walk.call(Vector2(-794.0, -292.5), 240)
	_expect(left < 0.4 and absf(p.position.y - f.FLOOR) < 0.25, "and to the rope (%.2f m short, %.2f m up)" % [left, p.position.y - f.FLOOR])
	var over := space.intersect_ray(PhysicsRayQueryParameters3D.create(p.position + Vector3(0, 0.5, 0), p.position + Vector3(0, 6, 0)))
	_expect(over and over.position.y - p.position.y > 1.9, "there is room over his head (%.2f m)" % (over.position.y - p.position.y if over else 0.0))
	var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(f.ROPE + Vector3(0.235, 0.5, 0), f.ROPE + Vector3(0.235, -0.5, 0)))
	_expect(under and absf(under.position.y - f.ROPE.y) < 0.02, "the rope lies on the rock (%.3f m off)" % (under.position.y - f.ROPE.y if under else 9.0))
	left = await walk.call(Vector2(-792.65, -293.4), 240)
	left = await walk.call(Vector2(-792.7, -296.4), 240)
	_expect(left < 0.4, "and out again (%.2f m short)" % left)
	print("all well" if bad == 0 else "%d wrong" % bad)
	quit(bad)

func _key(down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_W
	e.pressed = down
	Input.parse_input_event(e)
