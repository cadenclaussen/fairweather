extends SceneTree
## Checks Wren taking the bear's fur (scripts/skinning.gd), without a window. Three runs, side by side:
##   for k in "flat" "left" "spots"; do Godot --headless --path godot --fixed-fps 60 -s scripts/skin_check.gd -- $k & done; wait
## flat: the whole scene on the open day, from the fight with the trapper's knife. left: the same with the bear on its other side, from the
## belly's side. spots: at trees, on slopes and in the dens there is always a place to kneel.
var failures := 0
var w: Node3D

func _initialize() -> void:
	_run()

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failures += 0 if ok else 1

func _run() -> void:
	w = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await process_frame
	var args := OS.get_cmdline_user_args()
	if args.has("spots"):
		await _spots()
	else:
		await _scene(args.has("left"))
	print("failures: ", failures)
	quit(1 if failures else 0)

func _scene(left: bool) -> void:
	var p: CharacterBody3D = w.player
	w.new_bear()
	var b: Node3D = w.bear
	for i in 5:
		await process_frame
	p.position = b.position + Vector3(-2.0, 0.1, 0.0)
	p.rotation.y = -PI / 2.0
	w.knife.cut()
	await process_frame
	_expect(not w.can_skin(), "a living bear keeps its fur")
	w.built.had.knife = true
	w.knife.take_better()
	for i in 240:
		var to: Vector3 = b.middle() - p.position
		p.rotation.y = atan2(-to.x, -to.z)
		if b.state != b.DEAD and not w.knife.moving or w.knife.clock > w.knife.free_at:
			w.knife.cut()
		await process_frame
		if b.state == b.DEAD:
			break
	_expect(b.state == b.DEAD, "one cut with the trapper's knife kills it, for testing")
	b.beast.falls = -1.0 if left else 1.0
	for i in 200:
		await process_frame
	_expect(b.beast.fallen >= 1.0, "it lies there")
	p.velocity = Vector3.ZERO
	var side: Vector3 = b.global_basis.x * b.beast.falls
	p.position = b.middle() + side * (-1.7 if left else 1.6)
	p.position.y = w._soil(p.position.x, p.position.z) + 0.05
	for i in 20:
		await process_frame
	_expect(w.can_skin(), "he can take its fur")
	var worn := [w.cold.coat, false]
	var last: Vector3 = p.cam.global_position
	var turned: Vector3 = -p.cam.global_basis.z
	var jump := 0.0
	var spin := 0.0
	var through := INF
	var hands := {}
	var fast := {}
	var frames := 0
	w.take_fur()
	var scene: Node3D
	while w.skins and frames < 60 * 90:
		await process_frame
		frames += 1
		if w.asked and frames % 20 == 0:
			w.asked = ""
		if not is_instance_valid(scene):
			for c in w.get_children():
				if c.get_script() == load("res://scripts/skinning.gd"):
					scene = c
			continue
		var dark: bool = w.hud.black.modulate.a > 0.98
		if not dark:
			jump = maxf(jump, last.distance_to(p.cam.global_position))
			spin = maxf(spin, turned.angle_to(-p.cam.global_basis.z))
		last = p.cam.global_position
		turned = -p.cam.global_basis.z
		through = minf(through, scene.to_local(last).y) if scene.is_inside_tree() else through
		for h: Node3D in [scene.lies, scene.cuts] + scene.hands:
			if not is_instance_valid(h):
				continue
			var key: String = "flat hand" if h == scene.lies else "knife" if h == scene.cuts else "fists"
			if h.is_visible_in_tree() and hands.has(h) and not dark:
				# seen from his eyes: what he would notice
				if hands[h].distance_to(h.position) > 0.075:
					print("      %s at %.2f s: film %d, picture %.1f, from %v to %v" % [key, frames / 60.0, scene.film, scene.now, hands[h], h.position])
				fast[key] = maxf(fast.get(key, 0.0), hands[h].distance_to(h.position))
			if h.is_visible_in_tree():
				hands[h] = h.position
			else:
				hands.erase(h)
	_expect(not w.skins and w.furs == 1 and b.has_meta("skinned"), "the scene comes to its end (%.0f s)" % (frames / 60.0))
	_expect(is_equal_approx(w.cold.coat, 0.5) and worn[0] == 1.0, "he loses heat half as fast")
	_expect(load("res://scripts/pelt.gd").worn, "and wears it on his sleeves")
	_expect(jump < 0.045 and spin < 0.06, "his eyes never jump (%.3f m and %.3f in a frame at most)" % [jump, spin])
	_expect(through > 0.9, "nor sink into it (%.2f m over the ground)" % through)
	for k: String in fast:
		_expect(fast[k] < 0.075, "%s: no jump (%.3f m in a frame at most)" % [k, fast[k]])
	_expect(fast.size() == 3, "all his hands were there")
	_expect(not w.can_skin(), "it can be taken only once")
	for i in 30:
		await process_frame
	var at := p.position
	_expect(p.is_physics_processing() and not p.held and absf(p.cam.position.y - (p.TALL - p.EYES)) < 0.04, "he stands, and can walk again")
	_expect(absf(at.y - w._soil(at.x, at.z)) < 0.12, "on the ground (%.2f m)" % (at.y - w._soil(at.x, at.z)))

func _spots() -> void:
	var p: CharacterBody3D = w.player
	var dens: Array = w.dens
	var at := []
	for d: Node3D in dens:
		at.append(["in its den", d.global_position, d])
		at.append(["before its den", d.front, d])
	var trees := 0
	for q: Array in w.bases.cells.get(Vector2i(2, 1), []) + w.bases.cells.get(Vector2i(5, 6), []):
		if trees < 6:
			at.append(["at a tree", q[0].origin + Vector3(0.7, 0, 0.3), null])
			trees += 1
	for q: Vector2 in [Vector2(8, 70), Vector2(60, 120), Vector2(-40, 100), Vector2(500, -970)]:
		at.append(["on a slope of %.0f degrees" % rad_to_deg(atan(w._slope(q.x, q.y))), w.at(q.x, q.y), null])
	for s: Array in at:
		var b: Node3D = load("res://scripts/bear.gd").new(w, s[1])
		if s[2]:
			b.lair = s[2]
			b.hole = s[2].global_position
		b.position = s[1]
		w.add_child(b)
		b.beast.falls = 1.0 if randf() < 0.5 else -1.0
		if s[0] == "in its den":
			b.beast.roof = b.position.y
		b.beast.land()
		b.lie_dead()
		for i in 3:
			await process_frame
		var k: Node3D = load("res://scripts/skinning.gd").new(w, b, Callable(), Callable(), Callable())
		w.add_child(k)
		k._load()
		k._place()
		var there: bool = k._fits()
		if not there:
			k._drag()
			await process_frame
			await process_frame
			k._place()
		_expect(k._fits(), "%s: he can kneel there%s" % [s[0], "" if there else ", %.1f m from where it died" % b.position.distance_to(s[1])])
		k.free()
		b.free()
