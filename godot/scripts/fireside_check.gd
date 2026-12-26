extends SceneTree
## Checks Ines and Tomas at the fire on the open day (scripts/fireside.gd, scripts/ines_sit.gd), without a window:
##   Godot --headless --path godot --fixed-fps 60 -s scripts/fireside_check.gd -- shots
## 90 seconds of her sitting there: nothing jumps, her feet stay where they are, and nothing sinks into anything.
var bad := 0

func _initialize() -> void:
	_run()

func _expect(ok: bool, what: String) -> void:
	print("ok   " if ok else "BAD  ", what)
	bad += 0 if ok else 1

func _run() -> void:
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await process_frame
	var ines: Node3D = w.fireside.ines
	var skel: Skeleton3D = ines.skel
	var there: Vector3 = w.tomas.position
	var apart := there.distance_to(ines.position)
	_expect(apart > 1.7 and apart < 2.6, "she sits %.2f m from Tomas: near, but not very close" % apart)
	w.fireside.process_mode = Node.PROCESS_MODE_DISABLED
	ines.process_mode = Node.PROCESS_MODE_DISABLED
	var watch := ["head", "wrist.L", "wrist.R", "finger3-3.L", "finger3-3.R", "finger1-3.L", "finger1-3.R", "braid4", "scarf4", "spine01", "eye.L"]
	var tips := []
	for s: String in [".L", ".R"]:
		for f in range(1, 6):
			tips.append([skel.find_bone("finger%d-3%s" % [f, s]), 0 if s == ".L" else 1, "finger%d%s" % [f, s]])
	var was := {}
	var went := {}
	var fast := {}
	var jerk := {}
	var foot0 := [skel.get_bone_global_pose(skel.find_bone("foot.L")).origin, skel.get_bone_global_pose(skel.find_bone("foot.R")).origin]
	var slid := 0.0
	var least := {}
	var when := {}
	var deep := 0.0
	var seen := {}
	var lift := [INF, -INF]
	var turned := 0.0
	var dt := 1.0 / 60.0
	for i in 5400:
		ines.live(dt)
		seen[ines.looks_at] = true
		for n: String in watch:
			var t := skel.get_bone_global_pose(skel.find_bone(n))
			var p := t.origin if n != "eye.L" else t.basis.y * 0.1
			if n in ["braid4", "scarf4"]:
				p = t * Vector3(0, 0.1, 0)
			if was.has(n):
				var v: Vector3 = (p - was[n]) / dt
				fast[n] = maxf(fast.get(n, 0.0), v.length())
				if went.has(n):
					var a: float = (v - went[n]).length() / dt
					if a > jerk.get(n, 0.0):
						jerk[n] = a
						when[n] = i * dt
				went[n] = v
			was[n] = p
		for k in 2:
			slid = maxf(slid, skel.get_bone_global_pose(skel.find_bone(["foot.L", "foot.R"][k])).origin.distance_to(foot0[k]))
		# her fingers against her legs: the bone is a finger's half thickness inside its skin
		for q: Array in tips:
			var bone: Transform3D = skel.get_bone_global_pose(q[0])
			for along: float in [0.0, 0.018]:
				var p := bone * Vector3(0, along, 0)
				for k in 2:
					var ankle: Vector3 = skel.get_bone_global_pose(skel.find_bone(["foot.L", "foot.R"][k])).origin
					for limb: Array in [[ines.hips_at[k], ines.knees[k], 0.080, 0.062], [ines.knees[k], ankle, 0.062, 0.050]]:
						var d: Vector3 = limb[1] - limb[0]
						var t := clampf((p - limb[0]).dot(d) / d.length_squared(), 0.0, 1.0)
						var room := p.distance_to(limb[0] + d * t) - lerpf(limb[2], limb[3], t) - 0.007
						if room < least.get(q[2], [INF])[0]:
							least[q[2]] = [room, i * dt, ines.warming.x]
		for c: Dictionary in ines.chains:
			for j in range(c.held, c.at.size()):
				var p: Vector3 = ines.global_transform.affine_inverse() * (c.at[j] as Vector3)
				deep = maxf(deep, p.distance_to(ines._outside(p, 0.0)))
		turned = maxf(turned, absf(ines.yaw.x))
	for n: String in watch:
		print("     %-12s fastest %.2f m/s, hardest %.1f m/s2 at %.1f s" % [n, fast[n], jerk[n], when[n]])
	for n: String in watch:
		if n == "eye.L":
			continue
		var most: float = {"braid4": 16.0, "scarf4": 16.0}.get(n, 5.0)
		_expect(jerk[n] < most and fast[n] < 0.7, "%s moves without a jump" % n)
	_expect(slid < 0.001, "her feet stay where they are (%.4f m)" % slid)
	for n: String in least:
		_expect(least[n][0] > -0.004, "%s stays out of her legs (%.3f m at %.1f s, hands out %.1f)" % [n, least[n][0], least[n][1], least[n][2]])
	_expect(deep < 0.012, "braid and scarf stay on her coat (%.3f m)" % deep)
	_expect(seen.size() == 2, "she looks at the fire and at Tomas")
	_expect(absf(ines.position.y - w.height(ines.position.x, ines.position.z)) < 0.01, "she sits on the ground's height")
	for k in 2:
		var on: Vector3 = ines.global_transform * (foot0[k] + Vector3(0, -0.093, 0))
		_expect(absf(on.y - w.height(on.x, on.z)) < 0.02, "boot %d stands on the ground (%.3f m)" % [k, on.y - w.height(on.x, on.z)])
	# Wren comes and goes
	var wren: Node3D = w.player
	wren.set_physics_process(false)
	wren.play = true
	var ahead: Vector3 = ines.global_basis.z
	wren.global_position = ines.global_position + ahead * 30.0
	w.fireside._process(dt)
	wren.global_position = ines.global_position + ahead * 2.2 + ines.global_basis.x * 0.8
	w.fireside._process(dt)
	for i in 90:
		ines.live(dt)
	var eyes: Vector3 = (wren.global_position + Vector3.UP * 1.55 - ines.eyes_at()).normalized()
	var e: int = skel.find_bone("eye.L")
	var look: Vector3 = (skel.global_transform.basis * (skel.get_bone_global_pose(e).basis * (ines.bind["eye.L"] as Transform3D).basis.inverse() * Vector3(0.03, -0.02, 1.0))).normalized()
	_expect(ines.looks_at == 2 and look.angle_to(eyes) < 0.16, "she looks up at Wren when he comes (%.0f degrees off)" % rad_to_deg(look.angle_to(eyes)))
	wren.global_position = ines.global_position + ahead * 100.0
	w.fireside._process(dt)
	_expect(not ines.is_processing(), "she costs nothing when he is far away")
	for i in 3:
		w.fireside._process(dt)
		ines.live(dt)
	_expect(ines.looks_at < 2, "and she does not look for him there")
	var t0 := Time.get_ticks_usec()
	for i in 300:
		ines.live(dt)
	print("     one moment of her takes %.2f ms" % ((Time.get_ticks_usec() - t0) / 300000.0))
	print("all well" if not bad else "%d BAD" % bad)
	quit(mini(bad, 1))
