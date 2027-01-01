extends "res://scripts/arms.gd"
## One gloved hand of Wren's, on its own, for scenes seen close up (kill.gd).
## The wrist is at zero, the fingers point along -Z and the thumb is up (Y). The palm faces -X on the right hand, X on the left.

const FAT := 0.0092 # half as thick as a finger in its glove
var side := ".R"
var s := 1.0
var palm := Vector3.LEFT

func _init(right := true) -> void:
	side = ".R" if right else ".L"
	s = 1.0 if right else -1.0
	palm = Vector3.LEFT * s

func _ready() -> void:
	super()
	for m in arms:
		if m.visible: # not the jacket
			_one_side(m)
	_arm(side, s, Vector3(0, 0, 0.45), Vector3.ZERO, Vector3.FORWARD, -palm)
	for m in arms:
		var g := m.material_override as BaseMaterial3D
		g.albedo_color = Color(0.50, 0.57, 0.60)
		g.grow = true # thick leather: no nails show through
		g.grow_amount = 0.0021
		g.normal_scale = 2.2
		g.roughness = 0.72

## Takes the other hand out of the mesh
func _one_side(m: MeshInstance3D) -> void:
	var a := m.mesh.surface_get_arrays(0)
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var each := b.size() / (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var to := PackedInt32Array()
	var from: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var mine := PackedByteArray() # which bones are this hand's
	for i in m.skin.get_bind_count():
		mine.append(1 if String(m.skin.get_bind_name(i)).ends_with(side) else 0)
	for t in range(0, from.size(), 3):
		var most := 0
		for k in each:
			if w[from[t] * each + k] > w[from[t] * each + most]:
				most = k
		if mine[b[from[t] * each + most]]:
			to.append_array([from[t], from[t + 1], from[t + 2]])
	a[Mesh.ARRAY_INDEX] = to
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.mesh = out

func _at_joint(f: int, j: int) -> Vector3:
	return skel.get_bone_global_pose(skel.find_bone("finger%d-%d%s" % [f, j, side])).origin

## The end of a finger: as far again past its last joint, nearly
func _tip(f: int) -> Vector3:
	if tips.is_empty():
		_measure()
	var a := _at_joint(f, 3)
	return a + skel.get_bone_global_pose(skel.find_bone("finger%d-3%s" % [f, side])).basis.orthonormalized() * (tips[f] as Vector3)

var tips := {}
func _measure() -> void:
	for f in range(1, 6):
		var b := skel.get_bone_global_pose(skel.find_bone("finger%d-3%s" % [f, side])).basis.orthonormalized()
		tips[f] = b.inverse() * ((_at_joint(f, 3) - _at_joint(f, 2)) * (0.75 if f == 1 else 0.95))

func _spin(f: int, j: int, axis: Vector3, angle: float) -> void:
	var i := skel.find_bone("finger%d-%d%s" % [f, j, side])
	var at := skel.get_bone_global_pose(i)
	at.basis = Basis(axis.normalized(), angle) * at.basis
	skel.set_bone_global_pose(i, at) # the later joints are carried along

func _end(f: int, j: int) -> Vector3:
	return _at_joint(f, j + 1) if j < 3 else _tip(f)

func _far(p: Vector3, on: Vector3, along: Vector3) -> float:
	return (p - on).cross(along).length()

## Closes the fingers round a handle this thick, each joint until it touches, and lays the thumb along it.
## Returns where the handle is: Y runs along it past the thumb, and -X is the way the knuckles face.
## `slant` turns it in the palm, from straight across (0) towards the forearm, as a knife is held to cut.
func hold(thick: float, slant := 0.0) -> Transform3D:
	_measure()
	var a := _at_joint(2, 1)
	var b := _at_joint(5, 1)
	var along := (a - b).normalized().rotated(Vector3.LEFT, slant)
	var on := (a * 0.6 + b * 0.4) + palm * (0.0125 + thick) + Vector3.BACK * (0.006 + slant * 0.012)
	var touch := thick + FAT
	for f in range(2, 6):
		# side by side first
		var d := (_at_joint(f, 2) - _at_joint(f, 1)).normalized()
		var flat := (d - along * d.dot(along) * 0.85).normalized()
		_spin(f, 1, d.cross(flat), d.angle_to(flat))
		for j in range(1, 4):
			var most: float = [1.45, 1.75, 1.15][j - 1]
			var turned := 0.0
			while turned < most:
				var from := _at_joint(f, j)
				var to := _end(f, j)
				var near := minf(_far(to, on, along), _far(from.lerp(to, 0.6), on, along))
				if near <= touch and turned > 0.2:
					break
				_spin(f, j, (along * 0.6 + (a - b).normalized() * 0.4) * s, 0.03)
				turned += 0.03
	# the thumb
	_reach(1, on + along * 0.047 + (Vector3.BACK * 0.75 + Vector3.UP * slant * 0.5 + palm * 0.65).normalized() * touch, 40)
	return Transform3D(_handle(along), on)

func _handle(along: Vector3) -> Basis:
	var x := (Vector3.BACK - along * along.z).normalized()
	return Basis(x, along, x.cross(along))

## Bends a finger's joints little by little until its end is here
func _reach(f: int, to: Vector3, times: int) -> void:
	for t in times:
		for j in [3, 2, 1]:
			var from := _at_joint(f, j)
			var now := (_tip(f) - from).normalized()
			var want := (to - from).normalized()
			var angle := now.angle_to(want)
			if angle > 0.002:
				_spin(f, j, now.cross(want), minf(angle * [0.5, 0.35, 0.2][j - 1], 0.08))

## Lays the hand over something round: every finger bends a little, one more than the next
func drape(bends: Array, spread := 0.0) -> void:
	_measure()
	var across := (_at_joint(2, 1) - _at_joint(5, 1)).normalized()
	for f in range(2, 6):
		var d := (_at_joint(f, 2) - _at_joint(f, 1)).normalized()
		var flat := (d - across * d.dot(across) * (1.0 - spread)).normalized()
		_spin(f, 1, d.cross(flat), d.angle_to(flat))
		for j in range(1, 4):
			_spin(f, j, across * s, bends[f - 1][j - 1])
	for j in range(1, 4):
		_spin(1, j, across * s, bends[0][j - 1])

## Rests the hand on something that is not flat: every finger bends, joint by joint, until it touches. `high` gives how high
## the thing is over a place, and `into` turns this hand's space into the space of that. Call it once, from the open hand.
func rest_on(high: Callable, into: Transform3D, spread := 0.9) -> void:
	_measure()
	var across := (_at_joint(2, 1) - _at_joint(5, 1)).normalized()
	var clear := func(p: Vector3) -> float:
		var q := into * p
		return q.y - high.call(q) - FAT
	for f in range(1, 6):
		if f > 1: # side by side first
			var d := (_at_joint(f, 2) - _at_joint(f, 1)).normalized()
			var flat := (d - across * d.dot(across) * (1.0 - spread)).normalized()
			_spin(f, 1, d.cross(flat), d.angle_to(flat))
		for j in range(1, 4):
			_spin(f, j, across * s, [-0.45, -0.10, -0.05][j - 1]) # lifted, and then down
			for k in 60:
				if minf(clear.call(_end(f, j)), clear.call(_at_joint(f, j).lerp(_end(f, j), 0.5))) < 0.0015 or k * 0.025 > [1.0, 0.75, 0.55][j - 1]:
					break
				_spin(f, j, across * s, 0.025)

# ---------- a grip that follows the real skin of the glove (climb.gd, door.gd, take.gd, stove.gd)

const PRESS := 0.0016 # how far the leather gives
static var found := {} # grips worked out before: each is slow to find, and always the same
var skin := {} # the glove's vertices by the bone that moves them most: [[vertex, normal], ...] in the space of that bone

func _skins() -> void:
	for m in arms:
		if not m.visible:
			continue
		var a := m.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var each := b.size() / v.size()
		var used := {}
		for i: int in a[Mesh.ARRAY_INDEX]:
			used[i] = true
		for i: int in used:
			var most := 0
			for k in each:
				if w[i * each + k] > w[i * each + most]:
					most = k
			var bind := b[i * each + most]
			var bone := m.skin.get_bind_bone(bind)
			if bone < 0:
				bone = skel.find_bone(m.skin.get_bind_name(bind))
			if not skin.has(bone):
				skin[bone] = []
			skin[bone].append(m.skin.get_bind_pose(bind) * (v[i] + n[i].normalized() * 0.0021))

func _bone(f: int, j: int) -> int:
	return skel.find_bone("finger%d-%d%s" % [f, j, side])

## How far the skin of this bone is from a round thing: below zero is inside it
func _gap(bone: int, on: Vector3, along: Vector3, thick: float) -> float:
	var at := skel.get_bone_global_pose(bone)
	var least := INF
	for p: Vector3 in skin.get(bone, []):
		least = minf(least, _far(at * p, on, along) - thick)
	return least

## Holds something round and this thick, as hold() does, but nothing goes into the glove: the palm rests on it, each finger bends
## until its skin touches, and the thumb comes round the other side. Returns the same as hold().
func wrap(thick: float, slant := 0.22) -> Transform3D:
	var key := "%s %.4f %.2f" % [side, thick, slant]
	if found.has(key):
		for i in skel.get_bone_count():
			skel.set_bone_pose_rotation(i, found[key][1][i])
		return found[key][0]
	if skin.is_empty():
		_skins()
	_measure()
	var a := _at_joint(2, 1)
	var b := _at_joint(5, 1)
	var along := (a - b).normalized().rotated(Vector3.LEFT, slant)
	var on := a * 0.55 + b * 0.45 + Vector3.BACK * (0.010 + minf(thick, 0.03) * 0.25 - maxf(0.0, thick - 0.03) * 0.9)
	# out of the palm, until it only presses on it
	var flesh: Array = skin.keys().filter(func(i: int) -> bool: return not skel.get_bone_name(i).begins_with("finger") or skel.get_bone_name(i).contains("-1") and not skel.get_bone_name(i).begins_with("finger1"))
	on += palm * thick * 0.5
	for i in 90:
		var least := INF
		for bone: int in flesh:
			least = minf(least, _gap(bone, on, along, thick))
		if least >= -PRESS:
			break
		on += palm * 0.001
	for f in range(2, 6):
		var d := (_at_joint(f, 2) - _at_joint(f, 1)).normalized()
		var flat := (d - along * d.dot(along) * 0.7).normalized()
		_spin(f, 1, d.cross(flat), d.angle_to(flat))
		for j in range(1, 4):
			var axis := (along * 0.6 + (a - b).normalized() * 0.4) * s
			var turned := 0.0
			while turned < [1.35, 1.65, 1.10][j - 1]:
				_spin(f, j, axis, 0.03)
				turned += 0.03
				var touch := INF
				for k in range(j, 4):
					touch = minf(touch, _gap(_bone(f, k), on, along, thick))
				if touch < -PRESS:
					_spin(f, j, axis, -0.03)
					break
	# the thumb: of all the ways round, the one that lies on the thing, clear of the fingers and least bent
	var rest := range(1, 4).map(func(j: int) -> Quaternion: return skel.get_bone_pose_rotation(_bone(1, j)))
	var x := _handle(along).x
	var z := x.cross(along)
	if z.dot(palm) < 0.0:
		z = -z
	var best := INF
	var kept := rest
	for high: float in [0.012, 0.026, 0.040]:
		for turn: float in [0.1, 0.5, 0.9, 1.3, 1.7]: # from the side of the wrist round to the front
			for lift: float in [0.009, 0.013, 0.020, 0.027, 0.035]:
				for j in 3:
					skel.set_bone_pose_rotation(_bone(1, j + 1), rest[j])
				_reach(1, on + along * high + (x * cos(turn) + z * sin(turn)) * (thick + lift), 26)
				var gap := INF
				for j in range(1, 4):
					gap = minf(gap, _gap(_bone(1, j), on, along, thick))
				var tip := _gap(_bone(1, 3), on, along, thick)
				var crossed := 0.0
				for f in range(2, 6):
					for j in range(1, 4):
						for t in 4:
							var p := _at_joint(1, 3).lerp(_tip(1), t / 3.0)
							var q := Geometry3D.get_closest_point_to_segment(p, _at_joint(f, j), _end(f, j))
							crossed = maxf(crossed, FAT * 2.0 + 0.001 - p.distance_to(q))
				var bent := 0.0
				for j in 3:
					bent += (skel.get_bone_pose_rotation(_bone(1, j + 1)) as Quaternion).angle_to(rest[j])
				var bad := maxf(0.0, -PRESS - gap) * 1600.0 + crossed * 700.0 + maxf(0.0, tip) * 130.0 + bent * 0.35 - turn * 0.5
				if bad < best:
					best = bad
					kept = range(1, 4).map(func(j: int) -> Quaternion: return skel.get_bone_pose_rotation(_bone(1, j)))
	for j in 3:
		skel.set_bone_pose_rotation(_bone(1, j + 1), kept[j])
	var out := Transform3D(_handle(along), on)
	found[key] = [out, range(skel.get_bone_count()).map(func(i: int) -> Quaternion: return skel.get_bone_pose_rotation(i))]
	return out

## Holds a flat box in the open hand, as one holds a telephone: its back lies on the palm and the fingers, which bend round its far edge, and the
## thumb comes round the near one. `half` is half its width and half its depth. Returns the middle of the box: Y runs up it and X to its near edge.
func palm_box(half: Vector2, slant: float, beyond := 0.018) -> Transform3D:
	var key := "%s box %.4v %.2f %.3f" % [side, half, slant, beyond]
	if found.has(key):
		for i in skel.get_bone_count():
			skel.set_bone_pose_rotation(i, found[key][1][i])
		return found[key][0]
	if skin.is_empty():
		_skins()
	_measure()
	var a := _at_joint(2, 1)
	var b := _at_joint(5, 1)
	var knuckles := (a - b).normalized()
	var along := knuckles.rotated(Vector3.LEFT, slant)
	along = (along - palm * along.dot(palm)).normalized()
	var x := (Vector3.BACK - along * along.z).normalized() # to the near edge
	x = (x - palm * x.dot(palm)).normalized()
	const ROUND := 0.006
	var on := a * 0.5 + b * 0.5 - x * beyond + palm * (half.y + 0.012)
	var gap := func(bone: int, mid: Vector3) -> float: # below zero is inside the box
		var at := skel.get_bone_global_pose(bone)
		var least := INF
		for p: Vector3 in skin.get(bone, []):
			var d := at * p - mid
			var q := Vector2(absf(d.dot(x)), absf(d.dot(palm))) - half + Vector2.ONE * ROUND
			least = minf(least, Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - ROUND)
		return least
	for f in range(2, 6): # the fingers lie nearly straight behind it first
		var d := (_at_joint(f, 2) - _at_joint(f, 1)).normalized()
		var flat := (d - knuckles * d.dot(knuckles) * 0.75).normalized()
		_spin(f, 1, d.cross(flat), d.angle_to(flat))
	var flesh: Array = skin.keys().filter(func(i: int) -> bool: return not skel.get_bone_name(i).begins_with("finger") or skel.get_bone_name(i).contains("-1") and not skel.get_bone_name(i).begins_with("finger1"))
	for i in 90:
		var least := INF
		for bone: int in flesh:
			least = minf(least, gap.call(bone, on))
		if least >= -PRESS:
			break
		on += palm * 0.001
	for f in range(2, 6):
		for j in range(1, 4):
			var axis := knuckles * s
			var turned: float = [-0.42, 0.0, 0.0][j - 1] # first a little away from it
			if turned:
				_spin(f, j, axis, turned)
			while turned < [0.60, 1.60, 1.45][j - 1]:
				_spin(f, j, axis, 0.03)
				turned += 0.03
				var touch := INF
				for k in range(j, 4):
					touch = minf(touch, gap.call(_bone(f, k), on))
				if touch < -PRESS:
					_spin(f, j, axis, -0.03)
					break
	# the thumb: over the near edge onto the front, or along the edge, whichever lies on it and is least bent
	var rest := range(1, 4).map(func(j: int) -> Quaternion: return skel.get_bone_pose_rotation(_bone(1, j)))
	var best := INF
	var kept := rest
	for high: float in [0.010, 0.024, 0.038, 0.052]:
		for spot: Vector2 in [Vector2(half.x + FAT, half.y * 0.4), Vector2(half.x + FAT * 0.8, half.y + FAT * 0.4), Vector2(half.x - 0.006, half.y + FAT), Vector2(half.x - 0.016, half.y + FAT)]:
			for lift: float in [0.0, 0.004, 0.009, 0.015]:
				for j in 3:
					skel.set_bone_pose_rotation(_bone(1, j + 1), rest[j])
				_reach(1, on + along * high + x * spot.x + palm * spot.y + (x * maxf(0.0, spot.x - half.x) + palm * maxf(0.0, spot.y - half.y)).normalized() * lift, 34)
				var least := INF
				for j in range(1, 4):
					least = minf(least, gap.call(_bone(1, j), on))
				var bent := 0.0
				for j in 3:
					bent += (skel.get_bone_pose_rotation(_bone(1, j + 1)) as Quaternion).angle_to(rest[j])
				var bad := maxf(0.0, -PRESS - least) * 1600.0 + maxf(0.0, gap.call(_bone(1, 3), on)) * 200.0 + bent * 0.4
				if bad < best:
					best = bad
					kept = range(1, 4).map(func(j: int) -> Quaternion: return skel.get_bone_pose_rotation(_bone(1, j)))
	for j in 3:
		skel.set_bone_pose_rotation(_bone(1, j + 1), kept[j])
	var out := Transform3D(Basis(x, along, x.cross(along)), on)
	found[key] = [out, range(skel.get_bone_count()).map(func(i: int) -> Quaternion: return skel.get_bone_pose_rotation(i))]
	return out

## Holds something as thin as a match between the ends of the thumb and the first finger, the others half closed behind them.
## Returns the same as hold(): Y runs along it, away from the hand.
func pinch(thick: float) -> Transform3D:
	var key := "%s pinch %.4f" % [side, thick]
	if found.has(key):
		for i in skel.get_bone_count():
			skel.set_bone_pose_rotation(i, found[key][1][i])
		return found[key][0]
	if skin.is_empty():
		_skins()
	_measure()
	var across := (_at_joint(2, 1) - _at_joint(5, 1)).normalized()
	var all := func() -> Array: return range(skel.get_bone_count()).map(func(i: int) -> Quaternion: return skel.get_bone_pose_rotation(i))
	var put := func(to: Array) -> void:
		for i in to.size():
			skel.set_bone_pose_rotation(i, to[i])
	for f in range(2, 6):
		var d := (_at_joint(f, 2) - _at_joint(f, 1)).normalized()
		var flat := (d - across * d.dot(across) * 0.8).normalized()
		_spin(f, 1, d.cross(flat), d.angle_to(flat))
		if f > 2:
			for j in range(1, 4):
				_spin(f, j, across * s, [[0.95, 0.80, 0.35], [1.10, 0.95, 0.45], [1.18, 1.05, 0.50]][f - 3][j - 1])
	# the bend of the first finger that lets the thumb meet it, end to end
	var from: Array = all.call()
	var best := INF
	var kept := from
	var out := Transform3D.IDENTITY
	for a: float in [0.5, 0.7, 0.9, 1.1, 1.3]:
		for b: float in [0.5, 0.75, 1.0, 1.25]:
			for c: float in [0.15, 0.4]:
				put.call(from)
				_spin(2, 1, across * s, a)
				_spin(2, 2, across * s, b)
				_spin(2, 3, across * s, c)
				var way := (_tip(2) - _at_joint(2, 3)).normalized()
				var under := way.cross(across).normalized()
				if under.dot(palm + Vector3.BACK * 0.5) < 0.0:
					under = -under
				var pad := _at_joint(2, 3).lerp(_tip(2), 0.75)
				_reach(1, pad + under * (FAT * 2.0 + thick * 2.0), 45)
				var gap := _tip(1).distance_to(pad) - FAT * 2.0 - thick * 2.0
				var thumb := (_tip(1) - _at_joint(1, 3)).normalized()
				var bad := absf(gap) * 400.0 + maxf(0.0, 0.2 - way.dot(thumb)) * 3.0 + absf(a - 0.8) * 0.4 + absf(b - 0.7) * 0.3
				if bad < best:
					best = bad
					kept = all.call()
					var press := (_tip(1) - pad).normalized()
					var along := way * 0.75 + across * 0.55
					along = (along - press * along.dot(press)).normalized()
					out = Transform3D(_handle(along), (pad + _tip(1)) * 0.5)
	put.call(kept)
	found[key] = [out, kept]
	return out

## Holds a sheet of paper: the thumb on one side and the fingers on the other. With `two` only the first finger is behind it, and the others are
## bent back into the palm. Returns where the thumb presses: Y goes on into the sheet, away from the hand, and Z out of it on the thumb's side.
func leaf(two := false) -> Transform3D:
	var key := "%s leaf %s" % [side, two]
	if found.has(key):
		for i in skel.get_bone_count():
			skel.set_bone_pose_rotation(i, found[key][1][i])
		return found[key][0]
	if skin.is_empty():
		_skins()
	_measure()
	var across := (_at_joint(2, 1) - _at_joint(5, 1)).normalized()
	for f in range(2, 6):
		var d := (_at_joint(f, 2) - _at_joint(f, 1)).normalized()
		var flat := (d - across * d.dot(across) * 0.9).normalized()
		_spin(f, 1, d.cross(flat), d.angle_to(flat))
		for j in range(1, 4):
			_spin(f, j, across * s, ([0.24, 0.10, -0.02] if f == 2 or not two else [[1.05, 1.15, 0.55], [1.20, 1.25, 0.60], [1.28, 1.30, 0.60]][f - 3])[j - 1])
	# the sheet lies against the end of the first finger
	var way := (_tip(2) - _at_joint(2, 2)).normalized()
	var n := way.cross(across).normalized()
	if n.dot(palm + Vector3.BACK) < 0.0:
		n = -n
	var most := -INF
	for f in ([2] if two else [2, 3, 4, 5]):
		for j in [2, 3]:
			for p: Vector3 in skin.get(_bone(f, j), []):
				most = maxf(most, (skel.get_bone_global_pose(_bone(f, j)) * p).dot(n))
	if not two: # the others come up to it too
		for f in range(2, 6):
			for go in 24:
				var high := -INF
				for p: Vector3 in skin.get(_bone(f, 3), []):
					high = maxf(high, (skel.get_bone_global_pose(_bone(f, 3)) * p).dot(n))
				if high > most - 0.0008:
					break
				_spin(f, 1, across * s, 0.006)
	for f in ([2] if two else [2, 3, 4, 5]):
		for p: Vector3 in skin.get(_bone(f, 3), []):
			most = maxf(most, (skel.get_bone_global_pose(_bone(f, 3)) * p).dot(n))
	var on := _at_joint(2, 3).lerp(_tip(2), 0.35)
	on += n * (most + 0.0003 - on.dot(n)) # paper does not give, as leather does - across * (0.001 if two else 0.006)
	var lift := FAT
	_reach(1, on + n * lift, 60)
	for i in 40: # until the thumb only presses on it
		var low := INF
		for p: Vector3 in skin.get(_bone(1, 3), []):
			low = minf(low, (skel.get_bone_global_pose(_bone(1, 3)) * p - on).dot(n))
		if low > 0.0002 and low < 0.0008:
			break
		lift += 0.0005 - low
		_reach(1, on + n * lift, 14)
	var out := Transform3D(Basis(way.cross(n), way, n), on)
	found[key] = [out, range(skel.get_bone_count()).map(func(i: int) -> Quaternion: return skel.get_bone_pose_rotation(i))]
	return out

## Holds a cap from above with the ends of all five fingers, as one does to unscrew it. Returns the middle of the cap: Y points out of the hand,
## to what the cap sits on, and X back towards the wrist.
func crown(thick: float) -> Transform3D:
	var key := "%s crown %.4f" % [side, thick]
	if found.has(key):
		for i in skel.get_bone_count():
			skel.set_bone_pose_rotation(i, found[key][1][i])
		return found[key][0]
	if skin.is_empty():
		_skins()
	_measure()
	var a := _at_joint(2, 1)
	var b := _at_joint(5, 1)
	var down := (palm * 0.93 + Vector3.FORWARD * 0.37).normalized()
	var ahead := (Vector3.FORWARD - down * Vector3.FORWARD.dot(down)).normalized()
	var beside := (a - b) - down * (a - b).dot(down)
	beside = (beside - ahead * beside.dot(ahead)).normalized()
	var on := a * 0.62 + b * 0.38 + down * 0.060 + ahead * 0.020
	for f in range(2, 6): # bent a little first, so that they close round it and not sideways
		for j in range(1, 4):
			_spin(f, j, (a - b).normalized() * s, [0.35, 0.45, 0.25][j - 1])
	for q: Array in [[2, 0.62], [3, 0.02], [4, -0.60], [5, -1.20], [1, PI - 0.35]]:
		var way := ahead * cos(q[1]) + beside * sin(q[1])
		var far := thick + FAT
		_reach(q[0], on + way * far, 60)
		for i in 30: # until its skin touches
			if _gap(_bone(q[0], 3), on, down, thick) >= -PRESS:
				break
			far += 0.0006
			_reach(q[0], on + way * far, 12)
	var out := Transform3D(_handle(down), on)
	found[key] = [out, range(skel.get_bone_count()).map(func(i: int) -> Quaternion: return skel.get_bone_pose_rotation(i))]
	return out

## Lays the hand flat on something flat, the fingers side by side. Returns the middle of the hand on that thing: X points back towards the wrist,
## Y past the thumb and Z into the thing. `under` then holds how far the glove's skin is from it, place by place (x, y, how far).
var under := []
func flat() -> Transform3D:
	var key := "%s flat" % side
	if found.has(key):
		for i in skel.get_bone_count():
			skel.set_bone_pose_rotation(i, found[key][1][i])
		under = found[key][2]
		return found[key][0]
	if skin.is_empty():
		_skins()
	_measure()
	# how far the palm stands out, in the space of the skeleton
	var out := -INF
	var hand_bones: Array = skin.keys().filter(func(i: int) -> bool: return skel.get_bone_name(i).begins_with("wrist") or skel.get_bone_name(i).begins_with("metacarpal"))
	for bone: int in hand_bones:
		for p: Vector3 in skin[bone]:
			out = maxf(out, (skel.get_bone_global_pose(bone) * p).dot(palm))
	# `into`: Y is up off the thing, which lies at zero
	var turn := Basis(Vector3.BACK.cross(-palm), -palm, Vector3.BACK).transposed()
	rest_on(func(_q: Vector3) -> float: return 0.0, Transform3D(turn, Vector3(0, out - 0.001, 0)), 0.85)
	var all: Array[Vector3] = []
	for bone: int in skin:
		if not skel.get_bone_name(bone).contains("arm"):
			for p: Vector3 in skin[bone]:
				all.append(skel.get_bone_global_pose(bone) * p)
	var most := -INF
	for p in all:
		most = maxf(most, p.dot(palm))
	var mid := (_at_joint(3, 1) + _at_joint(4, 1)) * 0.5 + Vector3.FORWARD * 0.015
	mid += palm * (most - PRESS - mid.dot(palm))
	var on := Transform3D(Basis(Vector3.BACK, Vector3.BACK.cross(-palm) if s < 0.0 else Vector3.UP, palm), mid)
	on.basis.y = on.basis.z.cross(on.basis.x)
	var cells := {}
	for p in all:
		var q := on.affine_inverse() * p
		for i in range(-1, 2):
			for j in range(-1, 2):
				var c := Vector2i(roundi(q.x / 0.004) + i, roundi(q.y / 0.004) + j)
				cells[c] = maxf(cells.get(c, -INF), q.z)
	for c: Vector2i in cells:
		if cells[c] > -0.035:
			under.append(Vector3(c.x * 0.004, c.y * 0.004, maxf(0.0, -cells[c])))
	found[key] = [on, range(skel.get_bone_count()).map(func(i: int) -> Quaternion: return skel.get_bone_pose_rotation(i)), under]
	return on

## Every point of the glove's skin, in the space of the hand (for the checks)
func points() -> PackedVector3Array:
	if skin.is_empty():
		_skins()
	var out := PackedVector3Array()
	var to := global_transform.affine_inverse() * skel.global_transform
	for bone: int in skin:
		var at := to * skel.get_bone_global_pose(bone)
		for p: Vector3 in skin[bone]:
			out.append(at * p)
	return out
