extends SceneTree
## Walks him into the trapper's cabin and stands him on the lookout tower:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/built_check.gd
var bad := 0

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	bad += 0 if ok else 1

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	var p: CharacterBody3D = w.player
	var built: Node3D = w.built
	var c: Node3D = built.cabin
	var walk := func(from: Vector3, to: Vector3, seconds: float) -> Vector3:
		p.position = from
		p.velocity = Vector3.ZERO
		p.rotation.y = atan2(from.x - to.x, from.z - to.z)
		Input.action_press("ui_up")
		var key := InputEventKey.new()
		key.physical_keycode = KEY_W
		key.pressed = true
		Input.parse_input_event(key)
		for i in int(seconds * 60):
			await physics_frame
		var up := key.duplicate()
		up.pressed = false
		Input.parse_input_event(up)
		Input.action_release("ui_up")
		await physics_frame
		return p.position
	await physics_frame
	var door: Node3D = c.door
	var use := func() -> void:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_E
		key.pressed = true
		Input.parse_input_event(key)
		await physics_frame
		var up := key.duplicate()
		up.pressed = false
		Input.parse_input_event(up)
	var look := func(from: Vector3, to: Vector3) -> void:
		p.position = from
		p.rotation.y = atan2(from.x - to.x, from.z - to.z)
		p.cam.rotation.x = 0.0
		for i in 20:
			await physics_frame
	var shut: Vector3 = await walk.call(w.at(855.5, 262.5, 0.1), Vector3(855.5, 0, 272), 2.5)
	_expect(shut.z - c.position.z < -c.Z, "the shut door keeps him out (%.2f)" % (shut.z - c.position.z))
	for from_inside: bool in [false, true]:
		var side := 1.0 if from_inside else -1.0
		await look.call(c.position + Vector3(-0.5, 0.15, -c.Z + side * 1.2), c.position + Vector3(-0.5, 0, -c.Z))
		_expect(door.ready_for(p) and w.prompt.text.ends_with("Open the door"), "E opens it from %s" % ("inside" if from_inside else "outside"))
		await use.call()
		var nearest := INF
		var worst := 0.0
		var far := 0.0
		for i in 150:
			await process_frame
			if door.state == door.OPENING:
				if door.angle > 0.02 and door.angle < door.HOLDS:
					var arm: Array = door.arms[1 if from_inside else 0]
					var held: Vector3 = arm[0].global_transform * arm[2].origin
					worst = maxf(worst, held.distance_to(door.to_global(door._handle(from_inside))))
					far = maxf(far, arm[0].global_position.distance_to(p.cam.global_position))
				var end: Vector3 = door.to_global(Vector3(door.wide, 0, 0))
				var on := Geometry2D.get_closest_point_to_segment(Vector2(p.position.x, p.position.z), Vector2(door.global_position.x, door.global_position.z), Vector2(end.x, end.z))
				nearest = minf(nearest, on.distance_to(Vector2(p.position.x, p.position.z)))
		_expect(worst < 0.003, "his hand stays on the handle (%.4f m off)" % worst)
		_expect(far < 0.85, "within his reach (%.2f m)" % far)
		_expect(nearest > 0.30, "the door never touches him (%.2f m)" % nearest)
		_expect(door.state == door.STANDS and not p.held, "it stands open and he is free to walk")
		var to := c.position + Vector3(-0.45, 0, -c.Z - side * 3.0)
		if from_inside: # round the end of the open door
			await walk.call(p.position, c.position + Vector3(-0.35, 0, -c.Z + 0.3), 0.8)
		var end: Vector3 = await walk.call(p.position, to, 1.6)
		_expect((end.z - c.position.z + c.Z) * side < -0.6, "he walks through (%.2f)" % (end.z - c.position.z + c.Z))
		for i in 240:
			await process_frame
		_expect(door.state == door.SHUT and door.angle == 0.0 and not door.leaf.disabled, "and it shuts behind him")
	# he stops in the doorway: it waits
	await look.call(c.position + Vector3(-0.5, 0.15, -c.Z - 1.2), c.position + Vector3(-0.5, 0, -c.Z))
	await use.call()
	for i in 150:
		await process_frame
	p.position = c.position + Vector3(-0.5, 0.15, -c.Z + 0.2)
	for i in 400:
		await process_frame
	_expect(door.state == door.STANDS, "it does not shut on him in the doorway")
	var at: Vector3 = await walk.call(p.position, Vector3(855.5, 0, 272), 3.0)
	var inside := at - c.position
	_expect(absf(inside.x) < 2.0 and inside.z > -2.0 and inside.z < 2.6, "he walks in through the door %s" % inside)
	_expect(absf(inside.y - c.FLOOR) < 0.06, "and stands on its floor (%.2f)" % inside.y)
	at = await walk.call(c.position + Vector3(0.3, 0.15, 0.0), Vector3(870, 0, 268), 3.0)
	_expect(at.x - c.position.x < 2.1, "he does not walk out through the wall (%.2f)" % (at.x - c.position.x))
	at = await walk.call(w.at(864, 268, 1.0), Vector3(850, 0, 268), 5.0)
	_expect(at.x - c.position.x > 2.2, "nor in through it (%.2f)" % (at.x - c.position.x))
	var t: Node3D = built.tower
	# the braces between the legs: from every side he is stopped before he is under the tower
	var space := w.get_world_3d().direct_space_state
	for k in 4:
		var out := Vector3.FORWARD.rotated(Vector3.UP, k * PI / 2.0)
		var hits := 0
		for j in 9:
			for i in 12:
				var from := t.position + out * 6.0 + out.cross(Vector3.UP) * lerpf(-1.4, 1.4, i / 11.0) + Vector3.UP * lerpf(4.5, 7.2, j / 8.0)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - out * 5.0))
				hits += 1 if hit and hit.collider == t.body else 0
		_expect(hits >= 6, "the braces are solid on side %d (%d of 108 rays)" % [k, hits])
	at = await walk.call(t.position + Vector3(-2.0, t.DECK + 0.1, 0.0), t.position + Vector3(-2.0, 0, 9), 4.0)
	_expect(absf(at.y - t.position.y - t.DECK) < 0.08, "the deck and the rail of the tower hold him (%.2f)" % (at.y - t.position.y))
	at = await walk.call(t.position + Vector3(2.0, t.DECK + 0.1, 0.0), t.position + Vector3(-9, 0, 0), 2.0)
	_expect(at.x - t.position.x < 1.3, "he walks into its room (%.2f)" % (at.x - t.position.x))
	# what stands in the rooms is solid: he walks at it for a second and a half
	var tw: Node3D = w.built.tower
	for q: Array in [["the cabin's stool", c, Vector3(-0.98, 0.12, -0.72), Vector3(0.15, 0.12, -0.72)], ["the chopping block", c, Vector3(0.83, 0.12, 0.92), Vector3(0.83, 0.12, -0.3)], ["the bucket", c, Vector3(0.72, 0.12, 2.15), Vector3(-0.35, 0.12, 2.0)], ["the tower's stool", tw, Vector3(-0.95, tw.DECK + 0.03, -0.75), Vector3(-0.95, tw.DECK + 0.03, 0.6)]]:
		p.position = q[1].position + q[3]
		p.velocity = Vector3.ZERO
		var way: Vector3 = q[2] - q[3]
		p.rotation.y = atan2(-way.x, -way.z)
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.physical_keycode = KEY_W
			e.pressed = down
			Input.parse_input_event(e)
			for i in (90 if down else 5):
				await physics_frame
		var left: Vector3 = p.position - q[1].position - q[2]
		var from: Vector3 = p.position - q[1].position - q[3]
		_expect(Vector2(left.x, left.z).length() > 0.25 and Vector2(left.x, left.z).length() < 0.9 and absf(from.y) < 0.15, "%s stops him (%.2f m from its middle, %.2f m up)" % [q[0], Vector2(left.x, left.z).length(), from.y])
	# the ladder cannot be taken through the wall of the room, wherever he looks from in there, but it can from the deck
	var through := 0
	for x: float in [-1.1, 0.0, 1.1]:
		for turn in 8:
			for pitch: float in [-1.0, -0.5, 0.0]:
				p.position = tw.position + Vector3(x, tw.DECK + 0.03, -1.1)
				p.rotation.y = turn * PI / 4.0
				p.cam.rotation.x = pitch
				through += 1 if w.built.near(p) else 0
	_expect(through == 0, "no climbing down through the wall (%d ways)" % through)
	p.position = tw.position + Vector3(1.0, tw.DECK + 0.03, -2.2)
	p.rotation.y = PI * 0.5
	p.cam.rotation.x = -0.5
	_expect(w.built.near(p) == tw.climb, "but from the deck he can")
	print("all well" if bad == 0 else "%d wrong" % bad)
	quit(bad)
