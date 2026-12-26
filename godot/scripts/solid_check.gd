extends SceneTree
## Checks that no animal goes into anything solid, without a window. Three runs, side by side:
##   for k in bear small wolf; do Godot --headless --path godot --fixed-fps 60 -s scripts/solid_check.gd -- $k & done; wait
## Each is sent straight at the cabin, from all round it, and at the tower, and must never be in it, but come past it.
const Solid := preload("res://scripts/solid.gd")
const Critter := preload("res://scripts/critter.gd")
const Fowl := preload("res://scripts/fowl.gd")
var failures := 0
class Day extends Node:
	var world: Node3D
	var player: CharacterBody3D
	var busy := false
	func _init(v: Node3D) -> void:
		world = v
		player = v.player
var w: Node3D

func _initialize() -> void:
	_run()

func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "WRONG ", what)
	failures += 0 if ok else 1

func _run() -> void:
	seed(4)
	w = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	for i in 3:
		await process_frame
	var p: CharacterBody3D = w.player
	p.set_physics_process(false)
	var how: String = OS.get_cmdline_user_args()[0]
	var cabin: Node3D = w.built.cabin
	_expect(Solid.near(w, cabin.global_position + Vector3.UP, 3.5), "the cabin is solid")
	_expect(not Solid.near(w, w.at(838, 262) + Vector3.UP, 1.5), "open snow is not")
	await call("_" + how, p, cabin)
	print("failures: ", failures)
	quit(1 if failures else 0)

## How deep any part of its body is in something
func _deep(at: Node3D, posts: Array, trunks := false) -> float:
	return Solid._out(w, at.global_position, Vector3(-sin(at.rotation.y), 0, -cos(at.rotation.y)), posts, trunks).length()

func _bear(p: CharacterBody3D, cabin: Node3D) -> void:
	var worst := 0.0
	var came := 0
	var Bear: GDScript = load("res://scripts/bear.gd")
	for n in 8: # he stands behind the cabin, and it wants him. South of it is a cliff
		var a: float = [1.35, 1.6, 1.9, 2.2, -1.35, -1.6, -1.9, -2.2][n]
		var from := cabin.global_position + Vector3(sin(a), 0, cos(a)) * 8.0
		var him := cabin.global_position - Vector3(sin(a), 0, cos(a)) * 6.0
		p.position = w.at(him.x, him.z, 0.05)
		var b: Node3D = Bear.new(w, w.at(from.x, from.z))
		b.position = w.at(from.x, from.z)
		w.add_child(b)
		b.beast.land()
		b._enrage()
		b.set_process(false)
		var least := INF
		for i in 60 * 14:
			w.cold.health = 1.0
			b._process(1.0 / 60.0)
			worst = maxf(worst, _deep(b, Bear.POSTS))
			least = minf(least, b._to_him().length())
		came += 1 if least < 2.6 else 0
		if least >= 2.6:
			print("      from %.1f: no nearer than %.1f m, it stands at %.1f %.1f" % [a, least, b.position.x - 856, b.position.z - 268])
			print("      in state %d, angry %s" % [b.state, b.angry])
		# and dies against the wall
		var wall := cabin.global_position + Vector3(sin(a), 0, cos(a)) * 9.0
		var to := (cabin.global_position - wall) * Vector3(1, 0, 1)
		b.global_position = Solid.stop(w, wall, wall + to, atan2(-to.x, -to.z) + 0.7, Bear.POSTS)
		b.rotation.y = atan2(-to.x, -to.z) + 0.7
		b.wound = b.TOUGH - 0.5
		b.cut_by(2.0, true)
		for i in 120:
			b._process(1.0 / 60.0)
		if n % 2 == 0:
			_expect(b.state == b.DEAD and _deep(b, Bear.LYING) < 0.12, "dead beside the wall it does not lie in it (%.2f m)" % _deep(b, Bear.LYING))
		b.free()
		await process_frame
	_expect(worst < 0.06, "no part of the bear goes into the cabin (%.3f m at most)" % worst)
	_expect(came >= 7, "and it finds the way round it (%d of 8)" % came)

func _small(p: CharacterBody3D, cabin: Node3D) -> void:
	var wild: Node = load("res://scripts/wildlife.gd").new(Day.new(w))
	p.position = w.at(700, 300, 0.05)
	for place: Array in [["cabin", cabin.global_position, 9.0], ["tower", w.built.tower.global_position, 7.0]]:
		for kind: String in ["hare", "fox", "goat", "doe", "elk"]:
			var worst := 0.0
			var past := 0
			for n in 6:
				var a := n * TAU / 6.0 + 0.35
				var c := Critter.new(kind, w, wild)
				var from: Vector3 = place[1] + Vector3(sin(a), 0, cos(a)) * place[2]
				var over: Vector3 = place[1] - Vector3(sin(a), 0, cos(a)) * place[2]
				c.position = w.at(from.x, from.z)
				w.add_child(c)
				c.beast.land()
				for i in 60 * 20:
					c.goal = w.at(over.x, over.z)
					c.speed = c.how.runs if n % 2 else c.how.walks * 2.0
					c.state = c.RUN
					c._move(1.0 / 60.0)
					if _deep(c, c.posts) > maxf(worst, 0.05):
						print("      %s from %.1f: %.2f m in at %.2f %.2f after %d" % [kind, a, _deep(c, c.posts), c.position.x - place[1].x, c.position.z - place[1].z, i])
					worst = maxf(worst, _deep(c, c.posts))
					if Vector2(c.position.x - over.x, c.position.z - over.z).length() < 1.5:
						past += 1
						break
					if i == 1199:
						print("      %s from %.1f stands at %.2f %.2f, goes to %.2f %.2f" % [kind, a, c.position.x - place[1].x, c.position.z - place[1].z, over.x - place[1].x, over.z - place[1].z])
				c.free()
			_expect(worst < 0.15 and past >= 4, "%s, %s: never in it (%.3f m at most), and past it %d of 6" % [place[0], kind, worst, past])
			await process_frame
	var inside := 0
	for n in 12: # a raven that flies from one side to the other, low
		var a := n * TAU / 12.0
		var f := Fowl.new("raven", w, wild)
		f.position = w.at(856 + sin(a) * 14.0, 268 + cos(a) * 14.0, 1.2)
		w.add_child(f)
		f.fly(w.at(856 - sin(a) * 14.0, 268 - cos(a) * 14.0))
		for i in 60 * 12:
			f._fly(1.0 / 60.0)
			var q: Vector3 = cabin.to_local(f.global_position)
			if absf(q.x) < 2.1 and absf(q.z) < 2.6 and q.y > 0.0 and q.y < 2.9:
				inside += 1
			if f.state != f.FLY:
				break
		f.free()
	_expect(inside == 0, "no bird flies through the cabin (%d moments in it)" % inside)
	_expect(not wild.fits(cabin.global_position), "and nothing is put down in it")
	wild.free()

func _wolf(p: CharacterBody3D, cabin: Node3D) -> void:
	var worst := 0.0
	var came := 0
	var Foe: GDScript = load("res://scripts/foe.gd")
	for n in 8:
		var a: float = [1.35, 1.6, 1.9, 2.2, -1.35, -1.6, -1.9, -2.2][n]
		var from := cabin.global_position + Vector3(sin(a), 0, cos(a)) * 7.0
		var him := cabin.global_position - Vector3(sin(a), 0, cos(a)) * 5.5
		p.position = w.at(him.x, him.z, 0.05)
		var f: Node3D = Foe.new(w)
		f.position = w.at(from.x, from.z)
		w.add_child(f)
		f.set_process(false)
		var least := INF
		for i in 60 * 14:
			f._process(1.0 / 60.0)
			worst = maxf(worst, _deep(f, Foe.POSTS))
			least = minf(least, f._to_him().length())
		came += 1 if least < 3.6 else 0
		f.free()
		await process_frame
	_expect(worst < 0.05, "no part of a wolf goes into the cabin (%.3f m at most)" % worst)
	_expect(came >= 7, "and it finds the way round it (%d of 8)" % came)
