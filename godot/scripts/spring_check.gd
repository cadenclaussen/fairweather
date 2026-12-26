extends SceneTree
## Checks the hot spring (scripts/spring.gd): nobody gets stuck in a pool, and nothing lies in the air.
##   Godot --headless --path godot --fixed-fps 60 -s scripts/spring_check.gd -- shots
## "low", "high" (the pools) and "shore" (away from the spring) are its three parts, which can run side by side.
const POOLS := [Vector2(-672.6, -386.8), Vector2(-679.6, -390.6), Vector2(-679.4, -383.2), Vector2(-675.9, -393.9), Vector2(-675.6, -379.9), Vector2(-682.9, -387.1), Vector2(-683.6, -392.6), Vector2(-683.1, -381.4),
	Vector2(-686.2, -389.4), Vector2(-686.4, -383.9), Vector2(-687.4, -394.0), Vector2(-689.5, -386.6), Vector2(-689.9, -391.4), Vector2(-692.6, -388.9), Vector2(-692.7, -384.4), Vector2(-695.3, -387.1)] # as in tools/spring/make.py

func _initialize() -> void:
	_run()

func say(good: bool, what: String) -> void:
	print("ok   " if good else "BAD  ", what)

func _run() -> void:
	await process_frame
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await physics_frame
	await physics_frame
	var p: CharacterBody3D = w.player
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_W
	ev.pressed = true
	Input.parse_input_event(ev)
	var args := OS.get_cmdline_user_args()
	var all := not (args.has("low") or args.has("high") or args.has("shore"))
	for n in POOLS.size():
		if not all and not args.has("low" if n < 7 else "high"):
			continue
		var from: Vector2 = POOLS[n]
		var level: float = w.spring.wet[w.spring._at(from)].y
		var out := 0
		var down := 0 # and how many of them towards the valley
		for k in 12:
			var way := Vector2.from_angle(TAU * k / 12.0)
			p.velocity = Vector3.ZERO
			p.position = w.at(from.x, from.y, 0.05)
			p.rotation.y = atan2(-way.x, -way.y)
			for i in (420 if n == 0 else 300):
				await physics_frame
				var at: Vector2 = w.spring.wet[w.spring._at(Vector2(p.position.x, p.position.z))]
				if at.x > 0.15 or absf(at.y - level) > 0.1:
					out += 1
					if way.x > 0.4:
						down += 1
					break
		say(out >= 3 and down >= 1, "pool %d: out of it in %d of 12 directions, %d of 5 down the slope" % [n, out, down])
	# and away from it, over the edge of the snow
	var shore := 0
	var away := 0
	var stuck := []
	for k in (21 if all or args.has("shore") else 0): # not up the mountain, where it is too steep
		var way := Vector2.from_angle(deg_to_rad(k * 10.0 - 100.0))
		var q := Vector2(-672.6, -386.8) if way.x > -0.3 else Vector2(-684.0, -387.0)
		for i in 400: # the last water this way
			q += way * 0.1
			if w.spring.has(q.x + way.x * 3.0, q.y + way.y * 3.0) and range(30).all(func(n: int) -> bool: return w.spring.wet[w.spring._at(q + way * 0.1 * n)].x > 0.3):
				break
		shore += 1
		p.velocity = Vector3.ZERO
		p.position = w.at(q.x, q.y, 0.05)
		p.rotation.y = atan2(-way.x, -way.y)
		var slow := 0
		for i in 260:
			await physics_frame
			if Vector2(p.position.x, p.position.z).distance_to(q) > 4.0:
				away += 1
				break
			slow = slow + 1 if Vector2(p.velocity.x, p.velocity.z).length() < 0.12 and i > 20 else 0
			if i == 259 or slow > 30:
				stuck.append("%d deg at %.1f %.1f" % [rad_to_deg(way.angle()), p.position.x, p.position.z])
				if args.has("why"):
					for c in p.get_slide_collision_count():
						var hit: KinematicCollision3D = p.get_slide_collision(c)
						print("   ", roundi(rad_to_deg(way.angle())), " ", hit.get_collider(), " ", hit.get_collider().get_parent().name, " slope ", roundi(rad_to_deg(hit.get_angle())), " ", hit.get_position() - p.position, " floor ", p.is_on_floor())
				break
	if shore > 0:
		say(away >= shore - 3, "from the shore he gets away in %d of %d directions: not at %s" % [away, shore, stuck])
	var high := -INF
	for c in w.spring.get_children():
		if c is StaticBody3D and c.get_child_count() > 0 and c.get_child(0) is MeshInstance3D:
			var m: MeshInstance3D = c.get_child(0)
			var box: AABB = m.global_transform * m.mesh.get_aabb()
			var mid := box.get_center()
			if Vector2(mid.x, mid.z).distance_to(w.spring.SOURCE) > 2.5 and Vector2(mid.x, mid.z).distance_to(w.spring.END) > 1.5:
				high = maxf(high, box.position.y - w.height(mid.x, mid.z))
	say(high < 0.0, "every stone reaches into the ground (%.2f m)" % high)
	quit()
