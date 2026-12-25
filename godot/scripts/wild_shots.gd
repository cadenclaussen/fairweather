extends SceneTree
## Pictures of the wild animals where they live: tools/wild_shots.sh (usage there)
const Fowl := preload("res://scripts/fowl.gd")
const Critter := preload("res://scripts/critter.gd")
const LIT := Vector2(12.0, 40.0) # short grass in the sun
var w: Node3D
var wild: Node3D
var cam := Camera3D.new()

func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_run()

func _wait(seconds: float) -> void:
	for i in roundi(seconds * 60):
		await process_frame

func _snap(n: String) -> void:
	await process_frame
	await process_frame
	var where := ""
	for c: Node3D in wild.ground + wild.birds:
		if c.is_inside_tree() and not cam.is_position_behind(c.global_position):
			var p := cam.unproject_position(c.global_position)
			if Rect2(0, 0, 1120, 700).has_point(p):
				where += " %s %d,%d (%d m)" % [c.kind, p.x, p.y, cam.position.distance_to(c.global_position)]
	print(n, ":", where)
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_jpg("res://shots/wild_%s.jpg" % n, 0.9)

func _look(from: Vector3, to: Vector3, wide := 45.0) -> void:
	cam.fov = wide
	cam.position = from
	cam.look_at(to)
	cam.make_current()

func _clear() -> void:
	for l: Array in [wild.ground, wild.birds]:
		for c: Node3D in l:
			c.free()
		l.clear()
	wild.coming.clear()
	wild.groups.clear()
	wild.waited.clear()
	wild.look = 1e9

func _stand(x: float, z: float) -> void:
	w.player.position = w.at(x, z, 0.05)

func _run() -> void:
	w = (load("res://scenes/wreck_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await process_frame
	var d: Node = w.day_one
	wild = d.wild
	d.hud.visible = false
	d.step = d.MORNING
	d.border.set_process(false)
	d.cold.set_process(false)
	d.opening.kill()
	d.lines.clear()
	w.evening.show_at(0.40)
	w.evening.hold = 0.40
	w.add_child(cam)
	cam.far = 6000
	var a := OS.get_cmdline_user_args().slice(1)
	if a == PackedStringArray(["rate"]):
		await _rate()
		quit()
		return
	for n: String in a if a else ["den", "bear", "deer", "goats", "elk", "small", "tree", "birds", "sky"]:
		_clear()
		await call("_" + n)
	quit()

## A place to look from with no trunk in the way
func _open(p: Vector3, far: float) -> Vector3:
	var best := p
	var most := -1.0
	for i in 24:
		var q: Vector3 = p + Vector3(cos(i * TAU / 24), 0, sin(i * TAU / 24)) * far
		var room := 9.0
		for t: Array in wild._trunks(p, far + 4.0):
			var o: Vector3 = t[0].origin
			room = minf(room, Geometry3D.get_closest_point_to_segment(Vector3(o.x, 0, o.z), Vector3(p.x, 0, p.z), Vector3(q.x, 0, q.z)).distance_to(Vector3(o.x, 0, o.z)))
		if room > most:
			most = room
			best = w.at(q.x, q.z)
	return best

func _den() -> void:
	var f: Vector3 = wild.den.front
	_stand(f.x - 40, f.z - 40)
	var out: Vector3 = (f - wild.den.position).normalized()
	_look(f + out * 3.0 + Vector3.UP * 1.7, wild.den.position + Vector3.UP * 0.8, 55.0)
	await _wait(1.0)
	await _snap("den1")
	_look(wild.den.position + out * 4.2 + out.cross(Vector3.UP) * 1.6 + Vector3.UP * 1.5, wild.den.position + Vector3.UP * 0.7, 55.0)
	await _wait(0.2)
	await _snap("den2")

## The other two dens
func _dens() -> void:
	for i in 3:
		wild.here = i
		var f: Vector3 = wild.den.front
		var out: Vector3 = (f - wild.den.position).normalized()
		_stand(f.x + out.x * 30, f.z + out.z * 30)
		w.player.set_physics_process(false)
		_look(f + out * 3.0 + Vector3.UP * 1.7, wild.den.position + Vector3.UP * 0.8, 55.0)
		await _wait(1.5)
		await _snap("dens%d" % i)
		_look(wild.den.position + out * 4.2 + out.cross(Vector3.UP) * 1.6 + Vector3.UP * 1.5, wild.den.position + Vector3.UP * 0.7, 55.0)
		await _wait(0.3)
		await _snap("dens%d_close" % i)

func _bear() -> void:
	var f: Vector3 = wild.den.front
	var out: Vector3 = (f - wild.den.position).normalized()
	_stand(f.x + out.x * 20, f.z + out.z * 20)
	wild._bear()
	await _wait(0.4)
	wild.bear.goal = f
	wild.bear.busy_with = "eat"
	wild.bear.next = 9.0
	await _wait(0.8)
	var b: Vector3 = wild.bear.global_position
	_look(_open(b, 6.0) + Vector3.UP * 1.4, b + Vector3.UP * 0.7, 45.0)
	await _snap("bear")

func _deer() -> void:
	_stand(8, 13)
	wild._herd("deer", wild.DEER, 260.0, true, wild._deer)
	await _wait(2.5)
	var c: Vector3 = wild.groups.deer[1].global_position
	_look(_open(c, 13.0) + Vector3.UP * 1.7, c + Vector3.UP * 0.8, 40.0)
	await _wait(0.3)
	await _snap("deer")
	_look(w.at(6.35, 2.0, 1.7), c, 25.0)
	await _snap("deer_far")

func _goats() -> void:
	_stand(8, 13)
	wild._herd("goats", wild.GOATS, 420.0, true, wild._goats)
	await _wait(2.0)
	var c: Vector3 = wild.groups.goats[0].global_position
	_look(w.at(6.35, 2.0, 1.7), c, 25.0)
	await _wait(0.2)
	await _snap("goats1")
	_look(c + (w.at(8, 13) - c).normalized() * 16.0 + Vector3.UP * 5.0, c, 45.0)
	await _wait(0.2)
	await _snap("goats2")

func _elk() -> void:
	_stand(343, -850)
	wild._herd("elk", wild.ELK, 520.0, true, wild._elk)
	await _wait(2.0)
	var c: Vector3 = wild.groups.elk[0].global_position
	_look(w.at(335.8, -846.2, 1.7), c, 20.0)
	await _wait(0.4)
	await _snap("elk1")
	_look(w.at(c.x - 15, c.z + 10, 1.8), c + Vector3.UP, 45.0)
	await _wait(0.2)
	await _snap("elk2")

## The small ones side by side on the forest floor
func _small() -> void:
	_stand(60, 60)
	var i := 0
	for q: Array in [["hare", 0.0, 0.0, "stand"], ["squirrel", 0.75, 0.35, "sit"], ["chipmunk", -0.55, 0.62, "sit"], ["ermine", 1.35, -0.15, "up"], ["marmot", -1.25, -0.3, "eat"], ["fox", 0.35, -1.7, "sit"]]:
		var c: Node3D = wild._add(q[0], w.at(LIT.x + q[1], LIT.y + q[2]))
		await process_frame
		await process_frame
		c.how = c.how.duplicate()
		c.how.minds = 0.0
		c.how.flees = 0.0
		c.does = q[3]
		c.long = 99.0
		c.rotation.y = PI + [0.9, -0.7, 1.2, 0.5, -1.0, 0.6][i]
		c.beast.land()
		i += 1
	_look(w.at(LIT.x + 0.1, LIT.y + 3.2, 0.75), w.at(LIT.x + 0.1, LIT.y - 0.2, 0.22), 42.0)
	await _wait(1.0)
	await _snap("small")

func _tree() -> void:
	var t: Array = []
	for x in range(20, 60, 4):
		t = wild.trunk(w.at(x, 40), w.at(x + 9, 40), 8.0, true)
		if t:
			break
	var at: Vector3 = t[0].origin
	_stand(at.x + 7, at.z)
	var c: Node3D = wild._add("squirrel", w.at(at.x + 1.2, at.z + 0.8))
	await _wait(0.1)
	c.tree = t
	c.global_position = w.at(at.x - 0.4, at.z)
	c.round_it = -PI / 2
	c.high = 1.2
	c.top = 1.4
	c.beast.cling = true
	c._go(Critter.CLIMB)
	var b: Node3D = wild._bird("chickadee", Vector3.ZERO)
	var out := Vector3(-0.6, 0, 0.8)
	b.sit(at + Vector3.UP * 1.75 + out * (t[2] * 0.95), out)
	await _wait(1.0)
	_look(at + Vector3(-1.3, 1.6, 1.5), at + Vector3.UP * 1.5, 40.0)
	await _snap("tree")

func _birds() -> void:
	_stand(60, 60)
	for q: Array in [["raven", 0.0, 0.0], ["raven", 0.8, -0.5], ["grouse", -0.75, 0.25], ["chickadee", 0.45, 0.6]]:
		var b: Node3D = wild._bird(q[0], w.at(LIT.x + q[1], LIT.y + q[2]))
		b.sit(b.position)
		b.rotation.y = PI + randf_range(-1.2, 1.2)
	var o: Node3D = wild._bird("owl", w.at(LIT.x - 0.8, LIT.y - 1.1, 1.0))
	o.sit(o.position)
	var stump: Mesh = w.meshes("res://assets/models/tree_stump_01/tree_stump_01.gltf")[0]
	var s := MeshInstance3D.new()
	s.mesh = stump
	s.scale = Vector3.ONE * (1.0 / stump.get_aabb().size.y)
	s.position = w.at(LIT.x - 0.8, LIT.y - 1.1) - Vector3.UP * stump.get_aabb().position.y * s.scale.y
	w.add_child(s)
	_look(w.at(LIT.x, LIT.y + 3.0, 0.9), w.at(LIT.x - 0.1, LIT.y - 0.4, 0.42), 42.0)
	await _wait(0.8)
	await _snap("birds")
	s.queue_free()

func _sky() -> void:
	_stand(8.4, 12.8)
	wild._ravens()
	var g: Node3D = wild._bird("eagle", w.at(20, 0, 14))
	g.past(g.position, Vector3(-6, 0, -9))
	wild._geese()
	await _wait(0.6)
	var over: Vector3 = wild.birds[0].global_position
	_look(w.at(38, -30, 1.7), over, 60.0)
	await _snap("ravens")
	g.global_position = w.at(20, 0, 14)
	_look(g.global_position + Vector3(-3.5, -3.0, -3.0), g.global_position, 40.0)
	await _wait(0.1)
	await _snap("eagle")
	for i in 460: # they fly on, without waiting for it
		wild._process(0.05)
	var c: Vector3 = wild.birds[-5].global_position
	_look(w.at(38, -30, 1.7), c, 40.0)
	await _snap("geese")

## The dead bear without its fur, and the fur on his sleeves
func _fur() -> void:
	var f: Vector3 = wild.den.front
	_stand(f.x - 20, f.z - 20)
	wild.dead = {0: {"at": f, "turn": 1.0, "skinned": true}}
	wild._bear()
	await _wait(1.0)
	_look(_open(f, 4.0) + Vector3.UP * 1.7, f + Vector3.UP * 0.3, 55.0)
	await _snap("fur_bear")
	_stand(12, 40)
	w.player.rotation.y = 2.4
	w.player.cam.make_current()
	w.player.cam.rotation.x = -0.25
	wild._wear(1)
	d_knife()
	await _wait(1.2)
	await _snap("fur_knife")
	w.day_one.knife.stow()
	w.wood.carry(3)
	await _wait(1.0)
	await _snap("fur_wood")

func d_knife() -> void:
	w.day_one.knife.cut()

## The frame rate by the fire with all the animals and without them, in turns
func _rate() -> void:
	wild.look = 1e9
	_stand(9, 9)
	_look(w.at(9, 9, 1.7), w.at(4, 60, 14), 75.0)
	var sums := [0.0, 0.0]
	var counts := [0, 0]
	for turn in 8:
		_clear()
		var on := turn % 2
		if on:
			for q: Array in [["squirrel", 5, 20], ["hare", 12, 24], ["chipmunk", 7, 18], ["ermine", 9, 22], ["fox", 14, 38]]:
				wild._add(q[0], w.at(q[1], q[2]))
			wild._herd("deer", wild.DEER, 260.0, true, wild._deer)
			wild._herd("goats", wild.GOATS, 420.0, true, wild._goats)
			wild._ravens()
			wild._flock()
			wild._geese()
		await _wait(1.0)
		var t := Time.get_ticks_usec()
		var n := 0
		while Time.get_ticks_usec() - t < 3000000:
			await process_frame
			n += 1
		sums[on] += (Time.get_ticks_usec() - t) / 1000.0
		counts[on] += n
	for on in 2:
		print("rate ", "with animals: " if on else "without:      ", "%.1f fps, %.2f ms" % [1000.0 * counts[on] / sums[on], sums[on] / counts[on]])
