extends SceneTree
## Mends Tomas's clothes after stage2.py, and writes a .res for each beside tomas.glb (scripts/tomas.gd wears them).
## Boots: the tops inside his trousers are cut off, or they come through the cloth.
## Bandages: they were wound round the boot tops too, and are drawn in to the trousers.
## Jacket: it comes as big flat faces with sharp corners. They are split and rounded, and each point follows
## the same bones as the cloth round it, or it tears when he sits.
## godot --headless --path . -s tools/tomas/clothes.gd            and the same with -- ines for hers, or -- viktor

var DIR := "res://assets/characters/tomas/"
const BOOT := 0.135 # what is higher than this on a boot is inside the trousers
const ROUND := 0.032 # how large the corners are that are taken off
const SMALL := 0.035 # a loose piece no longer than this is a button, which keeps its shape
const THICK := 0.009 # how far pockets and flaps may stand off the cloth
const NEAR := 0.07 # how far round a point its cloth is looked at

var collar := INF # above this, round the neck, the cloth stays as it was modelled: the collar lies close on it
var sewn := {} # where on the cloth each corner of a button hangs

func _initialize() -> void:
	var ines := OS.get_cmdline_user_args().has("ines")
	if ines:
		DIR = "res://assets/characters/ines/"
		collar = 1.375
	var viktor := OS.get_cmdline_user_args().has("viktor")
	if viktor:
		DIR = "res://assets/characters/viktor/"
	var body: Node3D = (load(DIR + ("ines.glb" if ines else ("viktor.glb" if viktor else "tomas.glb"))) as PackedScene).instantiate()
	var trousers: PackedVector3Array = body.find_children("pants", "MeshInstance3D", true, false)[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if m.name == "boots":
			_save(m, _boots(m.mesh.surface_get_arrays(0)))
		elif str(m.name).begins_with("wrap"):
			_save(m, _wrap(m.mesh.surface_get_arrays(0), trousers))
		elif m.name == "jacket":
			_save(m, _jacket(m.mesh.surface_get_arrays(0)))
	if not ines and not viktor:
		_clean("jacket_color")
	_plain("jacket_color")
	_plain("jacket_normal")
	body.free()
	quit()

func _save(m: MeshInstance3D, a: Array) -> void:
	var out := ArrayMesh.new()
	var eight := (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() == 8
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if eight else 0)
	print(m.name, " ", error_string(ResourceSaver.save(out, DIR + str(m.name) + ".res", ResourceSaver.FLAG_COMPRESS)))

func _boots(a: Array) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var from: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var to := PackedInt32Array()
	for t in range(0, from.size(), 3):
		if minf(v[from[t]].y, minf(v[from[t + 1]].y, v[from[t + 2]].y)) < BOOT:
			to.append_array([from[t], from[t + 1], from[t + 2]])
	a[Mesh.ARRAY_INDEX] = to
	return a

## At the sides it still goes over the two sticks
func _wrap(a: Array, trousers: PackedVector3Array) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var box := AABB(v[0], Vector3.ZERO)
	for p in v:
		box = box.expand(p)
	var leg := PackedVector3Array()
	var mid := Vector3.ZERO
	for p in trousers:
		if p.x > 0.0 and absf(p.y - box.get_center().y) < box.size.y * 0.5 + 0.02:
			leg.append(p)
			mid += p
	mid /= leg.size()
	for i in v.size():
		var out := (v[i] - mid) * Vector3(1, 0, 1)
		var way := out.normalized()
		var wide := 0.0
		for p in leg:
			var to := (p - mid) * Vector3(1, 0, 1)
			if to.normalized().dot(way) > 0.94:
				wide = maxf(wide, to.length())
		var edge := absf(v[i].y - box.get_center().y) / (box.size.y * 0.5)
		var fit := minf(out.length(), wide + 0.010 - 0.006 * pow(edge, 4.0))
		v[i] += way * (lerpf(fit, out.length(), smoothstep(0.45, 0.75, absf(way.x))) - out.length())
	a[Mesh.ARRAY_VERTEX] = v
	return a

func _jacket(a: Array) -> Array:
	a = _round(_finer(a))
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var each := b.size() / v.size()
	var cells := {}
	for i in v.size():
		var c := Vector3i((v[i] / NEAR).floor())
		if not cells.has(c):
			cells[c] = PackedInt32Array()
		cells[c].append(i)
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var done := {}
	for i in v.size():
		var key := v[i].snapped(Vector3.ONE * 0.00002)
		key = sewn.get(key, key)
		if not done.has(key):
			var sum := {}
			var c := Vector3i((key / NEAR).floor())
			for x in range(-1, 2):
				for y in range(-1, 2):
					for z in range(-1, 2):
						for o: int in cells.get(c + Vector3i(x, y, z), PackedInt32Array()):
							var d := 1.0 - v[o].distance_squared_to(key) / (NEAR * NEAR)
							if d > 0.0:
								for k in each:
									var n := b[o * each + k]
									sum[n] = sum.get(n, 0.0) + w[o * each + k] * d * d
			var best := sum.keys()
			best.sort_custom(func(p: int, q: int) -> bool: return sum[p] > sum[q])
			best = best.slice(0, 8)
			var all := 0.0
			for n: int in best:
				all += sum[n]
			var one := []
			for k in 8:
				one.append([best[k], sum[best[k]] / all] if k < best.size() else [0, 0.0])
			done[key] = one
		for p: Array in done[key]:
			bones.append(p[0])
			weights.append(p[1])
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = weights
	return a

## Every triangle becomes four
func _finer(a: Array) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var from: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var to := PackedInt32Array()
	var mid := {}
	for t in range(0, from.size(), 3):
		var c := [from[t], from[t + 1], from[t + 2]]
		var m := []
		for q in 3:
			var x: int = c[q]
			var y: int = c[(q + 1) % 3]
			var key := Vector2i(mini(x, y), maxi(x, y))
			if not mid.has(key):
				mid[key] = v.size()
				v.append((v[x] + v[y]) / 2.0)
				n.append((n[x] + n[y]).normalized())
				u.append((u[x] + u[y]) / 2.0)
				var sum := {}
				for k in 4:
					sum[b[x * 4 + k]] = sum.get(b[x * 4 + k], 0.0) + w[x * 4 + k] / 2.0
					sum[b[y * 4 + k]] = sum.get(b[y * 4 + k], 0.0) + w[y * 4 + k] / 2.0
				var best := sum.keys()
				best.sort_custom(func(p: int, r: int) -> bool: return sum[p] > sum[r])
				for k in 4:
					b.append(best[k] if k < best.size() else 0)
					w.append(sum[best[k]] if k < best.size() else 0.0)
			m.append(mid[key])
		to.append_array([c[0], m[0], m[2], m[0], c[1], m[1], m[2], m[1], c[2], m[0], m[1], m[2]])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_TEX_UV] = u
	out[Mesh.ARRAY_BONES] = b
	out[Mesh.ARRAY_WEIGHTS] = w
	out[Mesh.ARRAY_INDEX] = to
	return out

## Moves each point to the middle of the cloth round it, and then most of the way back, which takes corners off without shrinking it.
## Buttons and other small pieces only move along with the cloth under them.
func _round(a: Array) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	# points at the same place are one
	var id := {}
	var of := PackedInt32Array()
	var at := PackedVector3Array()
	for p in v:
		var key := p.snapped(Vector3.ONE * 0.00002)
		if not id.has(key):
			id[key] = at.size()
			at.append(p)
		of.append(id[key])
	# loose pieces
	var up := PackedInt32Array(range(at.size()))
	var top := func(i: int) -> int:
		while up[i] != i:
			up[i] = up[up[i]]
			i = up[i]
		return i
	for t in range(0, ix.size(), 3):
		for q in 2:
			up[top.call(of[ix[t + q]])] = top.call(of[ix[t + q + 1]])
	var pieces := {}
	for i in at.size():
		var root: int = top.call(i)
		if not pieces.has(root):
			pieces[root] = PackedInt32Array()
		pieces[root].append(i)
	var cloth := 0 # the jacket itself is the largest
	for root: int in pieces:
		if pieces[root].size() > pieces.get(cloth, []).size():
			cloth = root
	var small := PackedByteArray() # everything that lies on the cloth
	for i in at.size():
		small.append(0 if top.call(i) == cloth else 1)
	var near := _neighbours(at, ROUND, small)
	var was := at.duplicate()
	for go in 2:
		for pull: float in [0.8, -0.55]:
			var face := _normals(at, of, ix)
			var next := at.duplicate()
			for i in at.size():
				if small[i]:
					continue
				var sum := Vector3.ZERO
				var all := 0.0
				for o: int in near[i]:
					var facing := face[o].dot(face[i])
					if facing > 0.0:
						var d := maxf(0.0, 1.0 - was[o].distance_squared_to(was[i]) / (ROUND * ROUND)) * facing
						sum += at[o] * d
						all += d
				if all > 0.0:
					next[i] = at[i].lerp(sum / all, pull)
			at = next
	var face := _normals(at, of, ix)
	for root: int in pieces:
		if root == cloth:
			continue
		var box := AABB(was[root], Vector3.ZERO)
		for i: int in pieces[root]:
			box = box.expand(was[i])
		var button := box.size.length() < SMALL
		var by := Vector3.ZERO
		if button: # sewn on where its middle is
			var o := _nearest(was, small, box.get_center())
			var high := (box.get_center() - was[o]).dot(face[o])
			by = at[o] - was[o] + face[o] * (_low(high) + 0.0045 - high)
		for i: int in pieces[root]:
			if not button:
				var o := _nearest(was, small, was[i], near[i])
				var high := (was[i] - was[o]).dot(face[o])
				by = at[o] - was[o] + face[o] * (_low(high) - high)
			at[i] = was[i] + by
		if button:
			var o := _nearest(was, small, box.get_center())
			for i: int in pieces[root]:
				sewn[at[i].snapped(Vector3.ONE * 0.00002)] = at[o].snapped(Vector3.ONE * 0.00002)
	if collar < INF:
		for i in at.size():
			at[i] = at[i].lerp(was[i], smoothstep(collar - 0.03, collar, was[i].y) * smoothstep(0.17, 0.13, Vector2(was[i].x, was[i].z).length()))
	face = _normals(at, of, ix)
	for i in v.size():
		v[i] = at[of[i]]
		n[i] = face[of[i]]
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	return a

## What stands far off the cloth comes down the most, and what lies on top stays on top
func _low(high: float) -> float:
	return THICK * (1.0 - exp(-high / THICK)) if high > 0.0 else high

func _nearest(at: PackedVector3Array, small: PackedByteArray, to: Vector3, among := PackedInt32Array()) -> int:
	var best := -1
	var far := INF
	for i: int in (among if among else PackedInt32Array(range(at.size()))):
		if not small[i] and at[i].distance_squared_to(to) < far:
			far = at[i].distance_squared_to(to)
			best = i
	return best

func _neighbours(at: PackedVector3Array, far: float, small: PackedByteArray) -> Array[PackedInt32Array]:
	var cells := {}
	for i in at.size():
		var c := Vector3i((at[i] / far).floor())
		if not cells.has(c):
			cells[c] = []
		if not small[i]:
			cells[c].append(i)
	var out: Array[PackedInt32Array] = []
	for i in at.size():
		var c := Vector3i((at[i] / far).floor())
		var list := PackedInt32Array()
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					for o: int in cells.get(c + Vector3i(x, y, z), []):
						if at[o].distance_squared_to(at[i]) < far * far:
							list.append(o)
		out.append(list)
	return out

func _normals(at: PackedVector3Array, of: PackedInt32Array, ix: PackedInt32Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(at.size())
	for t in range(0, ix.size(), 3):
		var x := of[ix[t]]
		var y := of[ix[t + 1]]
		var z := of[ix[t + 2]]
		var c := (at[z] - at[x]).cross(at[y] - at[x])
		out[x] += c
		out[y] += c
		out[z] += c
	for i in out.size():
		out[i] = out[i].normalized()
	return out

## The badge on the chest becomes plain cloth, copied from another part of the picture. Safe to run again.
func _plain(n: String) -> void:
	var path := ProjectSettings.globalize_path(DIR + n + ".png")
	var pic := Image.load_from_file(path)
	var one := pic.get_width() / 1200.0
	var badge := Rect2i(Vector2i(Vector2(688, 708) * one), Vector2i(Vector2(484, 476) * one))
	pic.blit_rect(pic, Rect2i(Vector2i(Vector2(120, 330) * one), badge.size), badge.position)
	pic.save_png(path)

## Dark stains look like camouflage: none is darker than most of the cloth. Safe to run again.
func _clean(n: String) -> void:
	var path := ProjectSettings.globalize_path(DIR + n + ".png")
	var pic := Image.load_from_file(path)
	var part := Rect2i(0, 0, int(pic.get_width() * 0.506), pic.get_height())
	var usual := Color(0.232, 0.255, 0.194)
	for y in part.size.y:
		for x in part.size.x:
			var c := pic.get_pixel(x, y)
			var low := smoothstep(0.90, 0.72, c.g / usual.g)
			if low > 0.0:
				var k := usual * 0.90
				pic.set_pixel(x, y, Color(lerpf(c.r, k.r, low), lerpf(c.g, k.g, low), lerpf(c.b, k.b, low)))
	pic.save_png(path)
