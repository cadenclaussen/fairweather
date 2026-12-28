extends SceneTree
## Sits Viktor down on his bench, lays the snow of the storm on him and writes all of it, no longer moving, into assets/made/viktor.res
## (scripts/crewman.gd shows it). First make.py, an import and tools/tomas/clothes.gd -- viktor.
##   godot --headless --path . -s tools/viktor/sit.gd
## He looks along +Z. Zero is on the snow under his hips. The seat is at SEAT, and the ground at GROUND, under the snow.

const DIR := "res://assets/characters/viktor/"
const Roll := preload("res://scripts/roll_body.gd")
const SEAT := 0.25
const GROUND := -0.20
const HIP := Vector3(0, SEAT + 0.098, 0.0)
const FEET := [Vector3(0.150, GROUND + 0.093, 0.50), Vector3(-0.175, GROUND + 0.093, 0.44)]
const OUT := [0.24, -0.30]
const SPINE := [["spine05", 0.02], ["spine04", 0.05], ["spine03", 0.08], ["spine02", 0.09], ["spine01", 0.08]] # a little bowed, against the stone
const LEATHER := 0.0021 # his gloves are his hands, this much thicker (as Wren's)
const CELL := 0.005
const FROM := Vector2(-0.62, -0.46)
const SIZE := Vector2i(248, 264)
var skel: Skeleton3D
var bind := {}
var aims := Roll.new()
var parts := {}

func _initialize() -> void:
	var body: Node3D = (load(DIR + "viktor.glb") as PackedScene).instantiate()
	root.add_child(body)
	await process_frame # before that the skeleton does not follow
	skel = body.find_children("*", "Skeleton3D", true, false)[0]
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var n := str(m.name)
		if n in ["eyes", "lashes"] and n == "eyes": # his eyes are shut
			continue
		if n in ["boots", "jacket"]:
			m.mesh = load(DIR + n + ".res")
		parts[n] = m
		for i in m.skin.get_bind_count():
			bind[String(m.skin.get_bind_name(i))] = m.skin.get_bind_pose(i).affine_inverse()
	aims.skel = skel
	aims.bind = bind
	for i in skel.get_bone_count():
		aims.bones.append(skel.get_bone_name(i))
	_pose()
	var out := ArrayMesh.new()
	var high := _empty()
	for n: String in ["face", "beard", "brows", "lashes", "hat_crown", "hat_cuff", "jacket", "pants", "boots", "hands"]:
		var a := _baked(parts[n])
		var free := PackedColorArray() # red: where snow may lie. Not round his left hand, which holds the note.
		for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
			free.append(Color(smoothstep(0.100, 0.155, p.distance_to(note * Vector3(-0.005, 0, -0.01))), 1, 1))
		if n in ["hat_crown", "hat_cuff", "jacket", "pants", "boots"]:
			a[Mesh.ARRAY_COLOR] = free
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_name(out.get_surface_count() - 1, n)
		if n in ["hat_crown", "hat_cuff", "jacket", "pants", "boots", "hands", "face"]:
			_raster(high, a, n == "face")
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _snow(high))
	out.surface_set_name(out.get_surface_count() - 1, "snow")
	out.set_meta("note", note)
	out.set_meta("curl", CURL)
	out.set_meta("hand", skel.get_bone_global_pose(skel.find_bone("wrist.L")).origin)
	out.set_meta("eyes", skel.get_bone_global_pose(skel.find_bone("eye.L")).origin.lerp(skel.get_bone_global_pose(skel.find_bone("eye.R")).origin, 0.5))
	out.set_meta("shoulder", skel.get_bone_global_pose(skel.find_bone("upperarm01.L")).origin)
	print("note ", note, "\neyes ", out.get_meta("eyes"), " shoulder ", out.get_meta("shoulder"), " box ", out.get_aabb())
	print(error_string(ResourceSaver.save(out, "res://assets/made/viktor.res", ResourceSaver.FLAG_COMPRESS)))
	aims.dark.free()
	aims.free()
	quit()

static func about(on: Vector3, axis: Vector3, angle: float) -> Transform3D:
	var b := Basis(axis, angle)
	return Transform3D(b, on - b * on)

var note := Transform3D.IDENTITY # the middle of it on his leg: Y up out of it, X towards the side of his leg

func _pose() -> void:
	var hips: Vector3 = (aims._at("upperleg01.L") + aims._at("upperleg01.R")) * 0.5
	var at := Transform3D(Basis.IDENTITY, HIP - hips) * about(hips, Vector3.RIGHT, -0.26)
	var m := at
	var backs := {}
	for q: Array in SPINE:
		m = m * about(aims._at(q[0]), Vector3.RIGHT, q[1]) * about(aims._at(q[0]), Vector3.BACK, 0.010)
		backs[q[0]] = m
	for i in skel.get_bone_count():
		var n := skel.get_bone_name(i)
		if bind.has(n):
			var lower := n.contains("leg") or n.begins_with("foot") or n.begins_with("toe") or n.begins_with("pelvis") or n == "root"
			skel.set_bone_global_pose(i, (at if lower else backs.get(n, m)) * (bind[n] as Transform3D))
	for i in 2:
		var which: String = [".L", ".R"][i]
		var s := 1.0 - 2.0 * i
		aims._leg(which, at * aims._at("upperleg01" + which), FEET[i], Vector3(s * 0.20, 1.0, 0.6))
		aims._place(["foot", "toe"], which, Transform3D(Basis(Vector3.UP, OUT[i]), FEET[i]) * Transform3D(Basis.IDENTITY, -aims._at("foot" + which)))
	# his head has sunk a little, and to one side
	for q: Array in [["neck01", 0.10, 0.03, 0.03], ["head", 0.13, 0.07, 0.05]]:
		var b := skel.find_bone(q[0])
		var now := skel.get_bone_global_pose(b)
		now.basis = Basis(Vector3.RIGHT, q[1]) * Basis(Vector3.BACK, q[2]) * Basis(Vector3.UP, q[3]) * now.basis
		skel.set_bone_global_pose(b, now)
	# his hands lie on his legs. The left one lies on the note
	var legs := _empty()
	_raster(legs, _baked(parts["pants"]), false)
	for i in 2:
		var which: String = [".L", ".R"][i]
		var s := 1.0 - 2.0 * i
		var hip := skel.get_bone_global_pose(skel.find_bone("upperleg01" + which)).origin
		var knee := skel.get_bone_global_pose(skel.find_bone("lowerleg01" + which)).origin
		var on := hip.lerp(knee, [0.50, 0.56][i]) + Vector3(-s * [0.004, 0.012][i], 0.12, 0)
		var fingers := (Vector3(-s * [0.16, 0.34][i], 0, 1.0)).normalized()
		var a := legs_at(legs, on)
		var b := legs_at(legs, on + fingers * 0.12)
		fingers = (b - a).normalized()
		var back := Vector3(s * 0.10, 1, 0)
		back = (back - fingers * back.dot(fingers)).normalized()
		var wrist := a + Vector3(0, 0.05, 0)
		var over := 0.0
		for go in 6:
			aims._arm(which, -s, m * aims._at("upperarm01" + which), wrist, fingers, back, Vector3(s * 0.75, -0.50, -0.55))
			var gap := INF
			for p in _hand_points(which, false):
				gap = minf(gap, p.y - _height(legs, p) - LEATHER * 1.2 - over)
			if gap < 100.0:
				wrist.y -= gap + 0.0012 # the cloth gives a little
		_fingers(legs, which, s, fingers, -back, over, [1.0, 1.5][i])
		if i == 0: # and once more, on top of the note
			_lay_note(legs, skel.get_bone_global_pose(skel.find_bone("finger3-1.L")).origin, fingers)
			var with_it := legs.duplicate()
			for q in 261:
				for r in 211:
					var u := (q / 260.0 - 0.5) * 0.130
					var c := note * Vector3(u, 0.0009 - CURL * u * u, (r / 210.0 - 0.5) * 0.105)
					var e := ((Vector2(c.x, c.z) - FROM) / CELL).round()
					var k := int(e.y) * SIZE.x + int(e.x)
					with_it[k] = maxf(with_it[k], c.y)
			for j in range(1, 6): # its fingers open again
				for n in range(1, 4):
					skel.reset_bone_pose(skel.find_bone("finger%d-%d.L" % [j, n]))
			wrist.y += 0.05
			for go in 6:
				aims._arm(which, -s, m * aims._at("upperarm01" + which), wrist, fingers, back, Vector3(s * 0.75, -0.50, -0.55))
				var gap := INF
				for p in _hand_points(which, false):
					gap = minf(gap, p.y - _height(with_it, p) - LEATHER * 1.2)
				if gap < 100.0:
					wrist.y -= gap - 0.0003
			_fingers(with_it, which, s, fingers, -back, 0.0006, 1.0)

## The folded note (scripts/note.gd) bends round his leg under his hand and stands out on the side where Wren sits down
func _lay_note(legs: PackedFloat32Array, mid: Vector3, fingers: Vector3) -> void:
	# the way his leg runs, from the middle of it at two places
	var ridge := func(z: float) -> Vector3:
		var best := Vector3(0, -INF, z)
		for i in 60:
			var x := 0.04 + i * 0.004
			var y := _height(legs, Vector3(x, 0, z))
			if y > best.y:
				best = Vector3(x, y, z)
		return best
	var a: Vector3 = ridge.call(mid.z - 0.05)
	var b: Vector3 = ridge.call(mid.z + 0.05)
	var z := (b - a).normalized()
	var x := Vector3.UP.cross(z).normalized().rotated(z, -NOTE_DOWN)
	var over := (a + b) * 0.5 + x * 0.030
	note = Transform3D(Basis(x, z.cross(x), z), over)
	var least := INF # lifted until it lies on the cloth, and touches it
	for i in 27:
		for j in 9:
			var u := (i / 26.0 - 0.5) * 0.130
			var c := note * Vector3(u, -CURL * u * u, (j / 8.0 - 0.5) * 0.105)
			var h := _height(legs, c)
			if h > 0.2:
				least = minf(least, c.y - h)
	note.origin += note.basis.y * (0.0012 - least)
	print("lifted ", 0.0012 - least)

const CURL := 4.2
const NOTE_DOWN := 0.22 # it hangs down a little towards Wren

func legs_at(h: PackedFloat32Array, p: Vector3) -> Vector3:
	return Vector3(p.x, _height(h, p), p.z)

func legs_normal(h: PackedFloat32Array, p: Vector3) -> Vector3:
	const D := 0.035
	return Vector3(_height(h, p - Vector3(D, 0, 0)) - _height(h, p + Vector3(D, 0, 0)), 2.0 * D, _height(h, p - Vector3(0, 0, D)) - _height(h, p + Vector3(0, 0, D))).normalized()

## The skin of a hand, or only that of the end of one finger from joint `j` on
func _hand_points(which: String, fingers: bool, f := 0, j := 0) -> PackedVector3Array:
	var a := _points(parts["hands"])
	var out := PackedVector3Array()
	for i in a[0].size():
		var n: String = a[1][i]
		if not n.ends_with(which) or n.contains("lowerarm"):
			continue
		if fingers != n.begins_with("finger"):
			continue
		if fingers and not (n.begins_with("finger%d" % f) and int(n.substr(8, 1)) >= j):
			continue
		out.append(a[0][i])
	return out

func _points(m: MeshInstance3D) -> Array:
	var a := m.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var each := b.size() / v.size()
	var moves := _moves(m)
	var at := PackedVector3Array()
	var names := []
	for i in range(0, v.size(), 2):
		var p := Vector3.ZERO
		var most := 0
		for k in each:
			var q := w[i * each + k]
			if q > 0.0:
				p += (moves[b[i * each + k]] * v[i]) * q
			if q > w[i * each + most]:
				most = k
		at.append(p)
		names.append(String(m.skin.get_bind_name(b[i * each + most])))
	return [at, names]

func _fingers(h: PackedFloat32Array, which: String, s: float, along: Vector3, palm: Vector3, over: float, loose: float) -> void:
	for f in range(2, 6): # side by side
		var b := skel.find_bone("finger%d-1%s" % [f, which])
		var now := skel.get_bone_global_pose(b)
		var points := (skel.get_bone_global_pose(skel.find_bone("finger%d-2%s" % [f, which])).origin - now.origin).normalized()
		var flat := (points - palm * points.dot(palm)).normalized()
		now.basis = Basis.IDENTITY.slerp(Basis(Quaternion(flat, along)), 0.62) * now.basis
		skel.set_bone_global_pose(b, now)
	var t := skel.find_bone("finger1-1" + which)
	var th := skel.get_bone_global_pose(t)
	var way := (skel.get_bone_global_pose(skel.find_bone("finger1-3" + which)).origin - th.origin).normalized()
	th.basis = Basis.IDENTITY.slerp(Basis(Quaternion(way, along)), 0.30) * th.basis
	skel.set_bone_global_pose(t, th)
	var axis := along.cross(palm).normalized()
	for f in range(1, 6):
		for j in range(1, 4):
			var b := skel.find_bone("finger%d-%d%s" % [f, j, which])
			var turned := 0.0
			var most: float = ([0.55, 0.35, 0.25] if f == 1 else [0.60, 0.42, 0.30])[j - 1] * loose
			var step := func(by: float) -> void:
				var now := skel.get_bone_global_pose(b)
				now.basis = Basis(axis, by) * now.basis
				skel.set_bone_global_pose(b, now)
			step.call(-0.30 if j == 1 else -0.05)
			while turned < most + 0.30:
				step.call(0.05)
				turned += 0.05
				var gap := INF
				for p in _hand_points(which, true, f, j):
					gap = minf(gap, p.y - _height(h, p) - LEATHER * 1.2 - over)
				if gap < 0.0:
					step.call(-0.05)
					break

# ---------- the standing model, as it is now

func _moves(m: MeshInstance3D) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i in m.skin.get_bind_count():
		var b := m.skin.get_bind_bone(i)
		if b < 0:
			b = skel.find_bone(m.skin.get_bind_name(i))
		out.append(skel.get_bone_global_pose(b) * m.skin.get_bind_pose(i))
	return out

const FACE := {"eyeBlinkLeft": 1.0, "eyeBlinkRight": 1.0, "browInnerUp": 0.10, "mouthSmileLeft": 0.10, "mouthSmileRight": 0.08}

func _baked(m: MeshInstance3D) -> Array:
	var a := m.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var each := b.size() / v.size()
	if m.mesh.get_blend_shape_count():
		var shapes := m.mesh.surface_get_blend_shape_arrays(0)
		var plain := v.duplicate()
		var relative: bool = (m.mesh as ArrayMesh).blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
		for i in m.mesh.get_blend_shape_count():
			var much: float = FACE.get(String(m.mesh.get_blend_shape_name(i)), 0.0)
			if much > 0.0:
				var to: PackedVector3Array = shapes[i][Mesh.ARRAY_VERTEX]
				for k in v.size():
					v[k] += (to[k] if relative else to[k] - plain[k]) * much
	var moves := _moves(m)
	for i in v.size():
		var p := Vector3.ZERO
		var d := Vector3.ZERO
		var all := 0.0
		for k in each:
			var q := w[i * each + k]
			if q > 0.0:
				var t := moves[b[i * each + k]]
				p += (t * v[i]) * q
				d += (t.basis * n[i]) * q
				all += q
		v[i] = p / all
		n[i] = d.normalized()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_TEX_UV] = a[Mesh.ARRAY_TEX_UV]
	out[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
	if a[Mesh.ARRAY_COLOR]:
		out[Mesh.ARRAY_COLOR] = a[Mesh.ARRAY_COLOR]
	if not str(m.name) in ["beard", "lashes", "brows"]: # the pictures of the cloth need to know which way they lie
		var st := SurfaceTool.new()
		st.create_from_arrays(out)
		st.generate_tangents()
		out = st.commit_to_arrays()
	return out

# ---------- the snow on him: seen from above, wherever something is flat enough and wide enough

func _empty() -> PackedFloat32Array:
	var h := PackedFloat32Array()
	h.resize(SIZE.x * SIZE.y)
	h.fill(-1000.0)
	return h

var bare := {} # cells where his face is uppermost

func _raster(h: PackedFloat32Array, a: Array, face: bool) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for t in range(0, ix.size(), 3):
		var p := v[ix[t]]
		var q := v[ix[t + 1]]
		var r := v[ix[t + 2]]
		var a2 := (Vector2(p.x, p.z) - FROM) / CELL
		var b2 := (Vector2(q.x, q.z) - FROM) / CELL
		var c2 := (Vector2(r.x, r.z) - FROM) / CELL
		var d := (b2 - a2).cross(c2 - a2)
		if absf(d) < 1e-9:
			continue
		for y in range(maxi(0, ceili(minf(a2.y, minf(b2.y, c2.y)))), mini(SIZE.y - 1, floori(maxf(a2.y, maxf(b2.y, c2.y)))) + 1):
			for x in range(maxi(0, ceili(minf(a2.x, minf(b2.x, c2.x)))), mini(SIZE.x - 1, floori(maxf(a2.x, maxf(b2.x, c2.x)))) + 1):
				var e := Vector2(x, y) - a2
				var u := e.cross(c2 - a2) / d
				var w := (b2 - a2).cross(e) / d
				if u >= -0.001 and w >= -0.001 and u + w <= 1.001:
					var high := p.y + (q.y - p.y) * u + (r.y - p.y) * w
					var k := y * SIZE.x + x
					if high > h[k]:
						h[k] = high
						if face:
							bare[k] = true

func _height(h: PackedFloat32Array, p: Vector3) -> float:
	var e := (Vector2(p.x, p.z) - FROM) / CELL
	var i := clampi(floori(e.x), 0, SIZE.x - 2)
	var j := clampi(floori(e.y), 0, SIZE.y - 2)
	var f := e - Vector2(i, j)
	var k := j * SIZE.x + i
	return lerpf(lerpf(h[k], h[k + 1], f.x), lerpf(h[k + SIZE.x], h[k + SIZE.x + 1], f.x), f.y)

func _snow(h: PackedFloat32Array) -> Array:
	var W := SIZE.x
	var noise := FastNoiseLite.new()
	noise.seed = 9
	noise.frequency = 1.0
	# evened out first: snow does not follow every fold
	var soft := h.duplicate()
	for go in 5:
		var was := soft.duplicate()
		for y in range(1, SIZE.y - 1):
			for x in range(1, W - 1):
				var k := y * W + x
				if was[k] < -100.0:
					continue
				var sum := was[k] * 2.0
				var all := 2.0
				for o: int in [k - 1, k + 1, k - W, k + W]:
					if absf(was[o] - was[k]) < 0.03:
						sum += was[o]
						all += 1.0
				soft[k] = sum / all
	var far := PackedFloat32Array() # how far it is to where none can lie
	far.resize(h.size())
	var hand := skel.get_bone_global_pose(skel.find_bone("finger3-1.L")).origin
	for y in range(2, SIZE.y - 2):
		for x in range(2, W - 2):
			var k := y * W + x
			if soft[k] < -100.0 or bare.has(k):
				continue
			var steep := Vector2(soft[k + 2] - soft[k - 2], soft[k + 2 * W] - soft[k - 2 * W]) / (4.0 * CELL)
			var p := FROM + Vector2(x, y) * CELL
			if steep.length() > (1.45 if soft[k] > 1.05 else 0.95) + 0.35 * noise.get_noise_2d(p.x * 14.0, p.y * 14.0):
				continue
			if ((p - Vector2(hand.x, hand.z)) / Vector2(0.115, 0.135)).length() < 1.0 + 0.25 * noise.get_noise_2d(p.x * 18.0, p.y * 18.0): # his hand, and what it holds
				continue
			if soft[k] < 0.0:
				continue
			far[k] = 1.0
	for y in range(1, SIZE.y - 1):
		for x in range(1, W - 1):
			var k := y * W + x
			if far[k] > 0.0:
				far[k] = minf(minf(far[k - 1], far[k - W]) + CELL, minf(far[k - W - 1], far[k - W + 1]) + CELL * 1.41)
	for y in range(SIZE.y - 2, 0, -1):
		for x in range(W - 2, 0, -1):
			var k := y * W + x
			if far[k] > 0.0:
				far[k] = minf(far[k], minf(minf(far[k + 1], far[k + W]) + CELL, minf(far[k + W - 1], far[k + W + 1]) + CELL * 1.41))
	# only patches that are big enough stay
	var patch := {}
	for k in far.size():
		if far[k] <= 0.0 or patch.has(k):
			continue
		var all := [k]
		patch[k] = true
		var i := 0
		var most := 0.0
		while i < all.size():
			var c: int = all[i]
			i += 1
			most = maxf(most, far[c])
			for o: int in [c - 1, c + 1, c - W, c + W]:
				if far[o] > 0.0 and not patch.has(o):
					patch[o] = true
					all.append(o)
		if most < 0.020:
			for c: int in all:
				far[c] = 0.0
	# a soft edge: how much of the place round each point has snow. Where that is a half, it meets what it lies on
	var full := PackedFloat32Array()
	full.resize(far.size())
	for k in far.size():
		full[k] = 1.0 if far[k] > 0.0 else 0.0
	for go in 7:
		var was := full.duplicate()
		for y in range(1, SIZE.y - 1):
			for x in range(1, W - 1):
				var k := y * W + x
				full[k] = (was[k] * 2.0 + was[k - 1] + was[k + 1] + was[k - W] + was[k + W]) / 6.0
	# what it lies on, going on a little way past the edge
	var under := soft.duplicate()
	var own := PackedByteArray() # 1 where there is snow, or where its edge hangs over
	own.resize(far.size())
	for k in far.size():
		own[k] = 1 if far[k] > 0.0 else 0
	for go in 5:
		var was := under.duplicate()
		var of := own.duplicate()
		for y in range(1, SIZE.y - 1):
			for x in range(1, W - 1):
				var k := y * W + x
				if of[k]:
					continue
				var near := -1000.0
				for o: int in [k - 1, k + 1, k - W, k + W]:
					if of[o]:
						near = maxf(near, was[o])
				if near > -100.0:
					own[k] = 1
					if near - soft[k] > 0.02: # it ends in the air there, and turns down
						under[k] = near - 0.007 - 0.003 * go
	var top := PackedFloat32Array()
	top.resize(far.size())
	for k in far.size():
		var e := 1.0 - clampf(far[k] / 0.075, 0.0, 1.0)
		var p := FROM + Vector2(k % W, k / W) * CELL
		var much := 0.042 * sqrt(1.0 - e * e) * (1.0 + 0.45 * noise.get_noise_2d(p.x * 6.0, p.y * 6.0) + 0.12 * noise.get_noise_2d(p.x * 24.0, p.y * 24.0))
		top[k] = much * (0.5 if soft[k] > 1.05 else 1.0)
	for go in 6:
		var was := top.duplicate()
		for y in range(1, SIZE.y - 1):
			for x in range(1, W - 1):
				var k := y * W + x
				top[k] = (was[k] * 2.0 + was[k - 1] + was[k + 1] + was[k - W] + was[k + W]) / 6.0
	# every point of the net: how high the snow is there, and `full` cuts it off along a clean line
	const CUT := 0.30
	var y_at := func(k: int) -> float:
		var on := full[k] - 0.42
		return under[k] + (minf(top[k], on * 0.10) + 0.004 * smoothstep(0.0, 0.1, on) if on > 0.0 else on * 0.055)
	var good := func(x: int, y: int) -> bool:
		var k := y * W + x
		var low := INF
		var high := -INF
		var most := 0.0
		for o: int in [k, k + 1, k + W + 1, k + W]:
			if not own[o]:
				return false
			low = minf(low, under[o])
			high = maxf(high, under[o])
			most = maxf(most, full[o])
		return most > CUT and high - low < 0.022
	# the pieces that hang together, and only the large ones
	var of := {}
	var sizes := []
	for y in range(1, SIZE.y - 2):
		for x in range(1, W - 2):
			var c := Vector2i(x, y)
			if of.has(c) or not good.call(x, y):
				continue
			var all: Array[Vector2i] = [c]
			of[c] = sizes.size()
			var i := 0
			while i < all.size():
				var q := all[i]
				i += 1
				for o: Vector2i in [q + Vector2i.LEFT, q + Vector2i.RIGHT, q + Vector2i.UP, q + Vector2i.DOWN]:
					if o.x > 0 and o.y > 0 and o.x < W - 2 and o.y < SIZE.y - 2 and not of.has(o) and good.call(o.x, o.y):
						of[o] = sizes.size()
						all.append(o)
			sizes.append(all.size())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := {}
	var add := func(p: Vector3) -> void:
		var key := Vector3i((p * 20000.0).round())
		if not at.has(key):
			at[key] = at.size()
			st.set_smooth_group(0)
			st.set_uv(Vector2(p.x, p.z))
			st.set_color(Color.WHITE)
			st.add_vertex(p)
		st.add_index(at[key])
	for c: Vector2i in of:
		if sizes[of[c]] < 60:
			continue
		var k := c.y * W + c.x
		for tri: Array in [[k, k + 1, k + W + 1], [k, k + W + 1, k + W]]:
			var ring: Array[Vector3] = []
			for i in 3:
				var o: int = tri[i]
				var n: int = tri[(i + 1) % 3]
				var p := Vector3(FROM.x + (o % W) * CELL, y_at.call(o), FROM.y + (o / W) * CELL)
				var q := Vector3(FROM.x + (n % W) * CELL, y_at.call(n), FROM.y + (n / W) * CELL)
				if full[o] >= CUT:
					ring.append(p)
				if (full[o] >= CUT) != (full[n] >= CUT):
					var t := (CUT - full[o]) / (full[n] - full[o])
					ring.append(p.lerp(q, t) if o < n else q.lerp(p, 1.0 - t))
			for i in range(2, ring.size()):
				add.call(ring[0])
				add.call(ring[i - 1])
				add.call(ring[i])
	st.generate_normals()
	st.generate_tangents()
	print("snow ", at.size(), " points")
	return st.commit_to_arrays()
