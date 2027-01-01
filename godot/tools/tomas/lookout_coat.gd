extends SceneTree
## Tomas's jacket for the two lookouts (scripts/men.gd), who are seen standing and from close by (scripts/lookout.gd): cut closer, and its
## seams, flaps and hems smoothed, which stood off the cloth like splinters once an arm was raised. Writes assets/made/lookout_coat.res.
## godot --headless --path . -s tools/tomas/lookout_coat.gd
const SLIM := 0.011
const ROUNDS := 9 # how often each corner moves towards the middle of its neighbours
const SMALL := 0.045 # a loose piece no longer than this is a button, which keeps its shape

func _initialize() -> void:
	var a: Array = load("res://assets/characters/tomas/jacket.res").surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / v.size()
	# corners at one place are one point
	var id := {}
	var of := PackedInt32Array()
	var p := PackedVector3Array()
	var w: Array[Dictionary] = []
	for i in v.size():
		var k := v[i].snapped(Vector3.ONE * 0.0004)
		if not id.has(k):
			id[k] = p.size()
			p.append(v[i])
			var d := {}
			for j in per:
				if weights[i * per + j] > 0.0:
					d[bones[i * per + j]] = weights[i * per + j]
			w.append(d)
		of.append(id[k])
	var near: Array[Dictionary] = []
	near.resize(p.size())
	for i in p.size():
		near[i] = {}
	for t in range(0, ix.size(), 3):
		for e in 3:
			var x := of[ix[t + e]]
			var y := of[ix[t + (e + 1) % 3]]
			if x != y:
				near[x][y] = true
				near[y][x] = true
	# the loose pieces
	var piece := PackedInt32Array()
	piece.resize(p.size())
	piece.fill(-1)
	var small: Array = []
	var pieces := 0
	for i in p.size():
		if piece[i] >= 0:
			continue
		var all := PackedInt32Array([i])
		piece[i] = pieces
		var box := AABB(p[i], Vector3.ZERO)
		var n := 0
		while n < all.size():
			for j: int in near[all[n]]:
				if piece[j] < 0:
					piece[j] = pieces
					all.append(j)
					box = box.expand(p[j])
			n += 1
		if box.size.length() < SMALL:
			small.append(all)
		pieces += 1
	var loose := PackedByteArray()
	loose.resize(p.size())
	for s: PackedInt32Array in small:
		for i in s:
			loose[i] = 1
	var lone: Array = [] # the neighbours as a list, which is quicker
	for i in p.size():
		lone.append(PackedInt32Array(near[i].keys()))
	var was := p.duplicate()
	for r in ROUNDS:
		var q := p.duplicate()
		for i in p.size():
			var l: PackedInt32Array = lone[i]
			if loose[i] or l.is_empty():
				continue
			var sum := Vector3.ZERO
			for j in l:
				sum += p[j]
			q[i] = p[i].lerp(sum / l.size(), 0.6)
		p = q
		if r % 2 == 0: # and the bones they follow
			var u: Array[Dictionary] = []
			for i in p.size():
				if loose[i]:
					u.append(w[i])
					continue
				var d: Dictionary = w[i].duplicate()
				for b: int in d:
					d[b] *= 0.5
				for j: int in lone[i]:
					for b: int in w[j]:
						d[b] = d.get(b, 0.0) + w[j][b] * 0.5 / lone[i].size()
				u.append(d)
			w = u
	var n := _normals(p, ix, of)
	for r in 4:
		var m := n.duplicate()
		for i in p.size():
			for j: int in lone[i]:
				m[i] += n[j]
			m[i] = m[i].normalized()
		n = m
	for i in p.size():
		if not loose[i]:
			p[i] -= n[i] * SLIM
	for s: PackedInt32Array in small: # a button goes with the cloth behind it
		var best := INF
		var on := 0
		for i in p.size():
			if not loose[i] and was[i].distance_squared_to(was[s[0]]) < best:
				best = was[i].distance_squared_to(was[s[0]])
				on = i
		for i in s:
			p[i] += p[on] - was[on]
			w[i] = w[on]
	n = _normals(p, ix, of)
	var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in v.size():
		v[i] = p[of[i]]
		nn[i] = n[of[i]]
		var d: Dictionary = w[of[i]]
		var keys := d.keys()
		keys.sort_custom(func(x: int, y: int) -> bool: return d[x] > d[y])
		var sum := 0.0
		for j in mini(per, keys.size()):
			sum += d[keys[j]]
		for j in per:
			bones[i * per + j] = keys[j] if j < keys.size() else 0
			weights[i * per + j] = d[keys[j]] / sum if j < keys.size() else 0.0
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nn
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = weights
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	print("%d points, %d pieces, %d small: %s" % [p.size(), pieces, small.size(), error_string(ResourceSaver.save(out, "res://assets/made/lookout_coat.res", ResourceSaver.FLAG_COMPRESS))])
	quit()

func _normals(p: PackedVector3Array, ix: PackedInt32Array, of: PackedInt32Array) -> PackedVector3Array:
	var n := PackedVector3Array()
	n.resize(p.size())
	for t in range(0, ix.size(), 3):
		var x := of[ix[t]]
		var y := of[ix[t + 1]]
		var z := of[ix[t + 2]]
		var f := (p[z] - p[x]).cross(p[y] - p[x])
		n[x] += f
		n[y] += f
		n[z] += f
	for i in n.size():
		n[i] = n[i].normalized()
	return n
