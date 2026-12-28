extends Node3D
## Wren takes the bear's fur (docs/survival.md): he walks round behind its back and kneels, cuts along its side, pulls the hide back
## over the spine, and after a while swings it round his shoulders. How the hide moves, and his hands and eyes with it, was worked out by
## tools/bearskin/make.py, so it is the same every time. This node's space is his: X to his right, Y up, Z towards him, and the ground
## under the bear is at 0. It is used by wildlife.gd and open_day.gd: `await run()`, and then free it.

const Hand := preload("res://scripts/hand.gd")
const Sleeve := preload("res://scripts/sleeve.gd")
const Blood := preload("res://scripts/blood.gd")
const Solid := preload("res://scripts/solid.gd")
const Pelt := preload("res://scripts/pelt.gd")
const FPS := 30.0
const FOV := 58.0
# how the belly of the bear lay when tools/bearskin/dead.gd wrote it down
const BELLY := Transform3D(Vector3(-0.18862025, 1.1242875, 0.0), Vector3(1.1242515, 0.18861423, 0.009118961), Vector3(0.008993272, 0.0015088064, -1.1399635), Vector3(-0.23442161, 0.120616324, -0.006110153))
const KNEEL := Vector3(0, 0, 1.10)
const BODY := Rect2(-1.30, -1.00, 2.60, 2.00) # what he walks round
const HEAVES := [0.35, 1.55, 2.75] # seconds into the flap's film: when he pulls
const THICK := 0.017 # the edge of the hide in his fists
const REST := Vector2(0.15, 0.31) # on the flap's grid: where his left hand lies while he cuts
const STROKE := 2.6
static var films := [] # what make.py wrote: [frames, front, eyes, hands] of the flap and of the hide
static var looks := PackedFloat32Array()
static var shape := PackedFloat32Array() # where the flap is on the standing bear, as in make.py
var world: Node3D
var man: CharacterBody3D
var bear: Node3D
var press: Callable # waits until he presses E: (what it says)
var fade: Callable # the dark: (how much, seconds)
var worn: Callable # it is on his shoulders
var better := false # the trapper's knife
var side := 1.0
var size := 1.0 # the old bear is bigger than the one in the films: then all of the scene is, his hands and eyes too, and it looks the same to him
var flap: MeshInstance3D
var hide_: MeshInstance3D
var coat: Array[ShaderMaterial] = [] # every layer of what moves now
var hands: Array[Node3D] = []
var sleeves: Array[MeshInstance3D] = []
var knife: Node3D
var cuts: Node3D # the hand with the knife
var lies: Node3D # the flat hand
var in_cut := Transform3D.IDENTITY # the knife in its hand
var opened: Array = []
var shut: Array = []
var grips: Array[Transform3D] = []
var eye := Vector3.ZERO
var pitch := 0.0
var yaw := 0.0
var tall := 0.0
var clock := 0.0
var follows := Vector3.ZERO # when he stands up it comes with him
var where := {"near": 0.0, "cut": 0.0, "press": 0.0, "rest": 0.0} # what the scene moves, from 0 to 1
const EACH := 7
var differs := PackedVector3Array()
var lowest := INF # and how high his fist stayed over the cut
var worst := 0.0 # for the check: how far his fists were from the hide
var fixed := false # the check and the pictures move it by hand
var now := 0.0
var film := -1

static func _load() -> void:
	if films:
		return
	var f := FileAccess.open("res://assets/made/bearskin.bin", FileAccess.READ)
	for k in 2:
		var n := f.get_32()
		var u := f.get_32()
		var v := f.get_32()
		var all := f.get_buffer(n * u * v * 12).to_float32_array()
		var pictures: Array[Image] = []
		for i in n:
			var one := PackedFloat32Array()
			one.resize(u * v * 4)
			for a in u: # the grid is written along v first
				for b in v:
					var from := (i * u * v + a * v + b) * 3
					var to := (b * u + a) * 4
					one[to] = all[from]
					one[to + 1] = all[from + 1]
					one[to + 2] = all[from + 2]
			pictures.append(Image.create_from_data(u, v, false, Image.FORMAT_RGBAF, one.to_byte_array()))
		var t := Texture2DArray.new()
		t.create_from_images(pictures)
		films.append({"n": n, "u": u, "v": v, "frames": t, "all": all, "front": f.get_buffer(n * 4).to_float32_array(), "eyes": f.get_buffer(n * 16).to_float32_array(), "hands": f.get_buffer(n * 56).to_float32_array()})
	looks = f.get_buffer(films[1].u * films[1].v * 28).to_float32_array()
	shape = f.get_buffer(24).to_float32_array()

func _init(w: Node3D, b: Node3D, p: Callable, f: Callable, on: Callable) -> void:
	world = w
	bear = b
	man = w.player
	press = p
	fade = f
	worn = on

## The slow part, while the game loads: the films, and how his fingers close
static func warm(w: Node3D) -> void:
	_load()
	for right: bool in [true, false]:
		var h := Hand.new(right)
		w.add_child(h)
		h.wrap(THICK, 0.10)
		if right:
			h.wrap(0.0135, 0.45)
		h.queue_free()

# ---------- where it is

func _place() -> void:
	side = bear.beast.falls
	var k := Transform3D(Basis.from_scale(Vector3(side, 1, 1)), Vector3.ZERO)
	var beast: Node3D = bear.beast
	var is_now: Transform3D = beast.model.global_transform * beast.now[beast.spine[1]]
	var there := is_now * (k * BELLY * k).affine_inverse()
	size = bear.big / 1.14
	there.basis = there.basis.orthonormalized().scaled(Vector3.ONE * size)
	global_transform = there * Transform3D(Basis(Vector3(0, 0, -side), Vector3.UP, Vector3(side, 0, 0)), Vector3(0, 0, shape[0]))

func _soil(p: Vector3) -> float:
	return world._soil(p.x, p.z) if world.has_method("_soil") else world.height(p.x, p.z)

## Whether he can kneel here and get here: the ground neither far below nor above, and no trunk in the way
func _fits() -> bool:
	if bear.beast.roof < INF or global_basis.y.angle_to(Vector3.UP) > 0.50:
		return false
	for p: Vector3 in [KNEEL, Vector3(0.45, 0, 1.0), Vector3(-0.45, 0, 1.0), Vector3(0, 0, 1.5)]:
		if absf(to_local(Vector3(to_global(p).x, _soil(to_global(p)), to_global(p).z)).y) > 0.34:
			return false
	for p: Vector3 in [KNEEL, Vector3(0, 0, 0.1), Vector3(0.75, 0, 0.1), Vector3(-0.75, 0, 0.1), Vector3(0.6, 0, 1.2), Vector3(-0.6, 0, 1.2)]:
		var g := to_global(p)
		g.y = _soil(g)
		if Solid.full(world, g, 0.40, 0.15):
			return false
	if world.get("bases"):
		for p: Vector3 in [KNEEL, Vector3(0, 0, 0.3), Vector3(0.7, 0, 0.7), Vector3(-0.7, 0, 0.7)]:
			var g := to_global(p)
			for i in range(-1, 2):
				for j in range(-1, 2):
					for q: Array in world.bases.cells.get(Vector2i(floori(g.x / 24.0) + i, floori(g.z / 24.0) + j), []):
						if Vector2(q[0].origin.x - g.x, q[0].origin.z - g.z).length() < 0.62 + q[2] * q[0].basis.x.length():
							return false
	return true

## It lies in its den, on a cliff or against a tree: in the dark he drags it to where there is room
func _drag() -> void:
	var from: Vector3 = bear.global_position
	var turn: float = bear.rotation.y
	bear.beast.roof = INF
	var middle: Vector3 = bear.lair.front if bear.lair and from.distance_to(bear.lair.front) < 9.0 else from
	for far: float in [0.0, 1.0, 1.8, 2.6, 3.6, 4.8, 6.0, 8.0, 10.0]:
		for i in (1 if far == 0.0 else 10):
			for t in 6:
				var p := middle + Vector3(far, 0, 0).rotated(Vector3.UP, i * TAU / 10.0)
				p.y = _soil(p)
				if p.y < 0.5:
					continue
				bear.global_position = p
				bear.rotation.y = turn + t * TAU / 6.0
				bear.beast.land()
				_place()
				if _fits():
					return
	bear.global_position = from # nowhere: then where it lies
	bear.rotation.y = turn
	bear.beast.land()
	_place()

# ---------- what he sees

func _build() -> void: # a little in each frame, while he walks
	_load()
	_make_flap()
	await get_tree().process_frame
	_make_hide()
	for i in 2:
		await get_tree().process_frame
		var h := Hand.new(i == 1)
		add_child(h)
		opened.append(_pose(h))
		grips.append(h.wrap(THICK, 0.10))
		shut.append(_pose(h))
		hands.append(h)
		var s := Sleeve.new(i)
		add_child(s)
		sleeves.append(s)
		h.hide()
		s.hide()
	await get_tree().process_frame
	lies = Hand.new(false)
	add_child(lies)
	_rest_hand()
	lies.hide()
	await get_tree().process_frame
	cuts = Hand.new(true)
	add_child(cuts)
	in_cut = cuts.wrap(0.0135, 0.45)
	if better:
		knife = preload("res://scripts/finds.gd").knife()
	else:
		var maker: Node3D = preload("res://scripts/snare.gd").new(world, null)
		(maker.bark as StandardMaterial3D).normal_texture = load("res://assets/textures/brown_leather/brown_leather_nor_gl.jpg")
		knife = maker.make_knife()
		maker.free()
	knife.transform = in_cut
	cuts.add_child(knife)
	for n: Node3D in hands + sleeves + [lies, cuts]:
		n.hide()
	var fill := OmniLight3D.new() # a little light back off the snow
	fill.light_color = Color(0.92, 0.95, 1.0)
	fill.light_energy = 0.42
	fill.omni_range = 1.7
	fill.light_specular = 0.2
	fill.position = Vector3(-0.3, 1.15, 0.85)
	add_child(fill)

func _pose(h: Node3D) -> Array:
	return range(h.skel.get_bone_count()).map(func(b: int) -> Quaternion: return h.skel.get_bone_pose_rotation(b))

func _coat(whole: bool) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	var from: Array = bear.skin.slice(0, bear.beast.KINDS[bear.kind].shells) # its nearest coat
	for m: ShaderMaterial in from:
		var c: ShaderMaterial = m.duplicate()
		c.shader = load("res://shaders/hide.gdshader")
		c.next_pass = null
		c.set_shader_parameter("skinned", 0.0)
		c.set_shader_parameter("mouth", 0.0)
		c.set_shader_parameter("frames", films[1 if whole else 0].frames)
		c.set_shader_parameter("mirror", side)
		c.set_shader_parameter("whole", whole)
		c.set_shader_parameter("flap_from", Vector4(shape[1], shape[2], shape[3], shape[4]))
		c.set_shader_parameter("flap_side", 0.0 if whole else side)
		if whole:
			c.set_shader_parameter("rooted", bear.skin[0].get_shader_parameter("rooted"))
			c.set_shader_parameter("longest", 0.052)
			c.set_shader_parameter("scarred", false) # it does not know where on him it was
			var none := []
			none.resize(8)
			none.fill(Vector4.ZERO)
			c.set_shader_parameter("cuts", none)
		if out:
			out[-1].next_pass = c
		out.append(c)
	return out

## The piece of the bear's own skin that he pulls back
func _make_flap() -> void:
	var beast: Node3D = bear.beast
	var a: Array = beast.body.mesh.surface_get_arrays(0)
	var into: Transform3D = global_transform.affine_inverse() * beast.model.global_transform
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var much: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var lines: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	var stood: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var number := {}
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var at := PackedVector3Array()
	var normals := PackedVector3Array()
	var hair := PackedFloat32Array()
	var colours := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var base := PackedFloat32Array()
	var corners := PackedInt32Array()
	var moves: Array[Transform3D] = []
	for m: Transform3D in beast.now:
		moves.append(into * m)
	var on := func(i: int) -> Vector2:
		var s := Vector3(stood[i * 3], stood[i * 3 + 1], stood[i * 3 + 2])
		return Vector2((s.z - shape[1]) / (shape[2] - shape[1]), (shape[3] - rad_to_deg(atan2(s.x * side, s.y - shape[5]))) / (shape[3] - shape[4]))
	var old: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for t in range(0, old.size(), 3):
		var inside := true
		for k in 3:
			var q: Vector2 = on.call(old[t + k])
			inside = inside and q.x > -0.06 and q.x < 1.06 and q.y > -0.10 and q.y < 0.85
		if not inside:
			continue
		for k in 3:
			var i := old[t + k]
			if not number.has(i):
				number[i] = at.size()
				var p := Vector3.ZERO
				var n := Vector3.ZERO
				var h := Vector3.ZERO
				for j in 4:
					var m := moves[joints[i * 4 + j]]
					var w := much[i * 4 + j]
					p += m * points[i] * w
					n += m.basis * (a[Mesh.ARRAY_NORMAL][i] as Vector3) * w
					h += m.basis * Vector3(lines[i * 4], lines[i * 4 + 1], lines[i * 4 + 2]) * w
				at.append(p)
				normals.append(n.normalized())
				h = h.normalized()
				hair.append_array([h.x, h.y, h.z, lines[i * 4 + 3]])
				colours.append(a[Mesh.ARRAY_COLOR][i])
				uv.append(on.call(i))
				uv2.append(a[Mesh.ARRAY_TEX_UV2][i])
				base.append_array([stood[i * 3], stood[i * 3 + 1], stood[i * 3 + 2]])
			corners.append(number[i])
	_compare(at, uv)
	for again in 2: # finer, because it bends more than the bear does
		var halves := {}
		var finer := PackedInt32Array()
		for t in range(0, corners.size(), 3):
			var m := []
			for k in 3:
				var i := corners[t + k]
				var j := corners[t + (k + 1) % 3]
				var key := Vector2i(mini(i, j), maxi(i, j))
				if not halves.has(key):
					halves[key] = at.size()
					at.append((at[i] + at[j]) * 0.5)
					normals.append((normals[i] + normals[j]).normalized())
					var h := (Vector3(hair[i * 4], hair[i * 4 + 1], hair[i * 4 + 2]) + Vector3(hair[j * 4], hair[j * 4 + 1], hair[j * 4 + 2])).normalized()
					hair.append_array([h.x, h.y, h.z, hair[i * 4 + 3]])
					colours.append(colours[i].lerp(colours[j], 0.5))
					uv.append((uv[i] + uv[j]) * 0.5)
					uv2.append((uv2[i] + uv2[j]) * 0.5)
					for c in 3:
						base.append((base[i * 3 + c] + base[j * 3 + c]) * 0.5)
				m.append(halves[key])
			finer.append_array([corners[t], m[0], m[2], m[0], corners[t + 1], m[1], m[2], m[1], corners[t + 2], m[0], m[1], m[2]])
		corners = finer
	out[Mesh.ARRAY_VERTEX] = at
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_TANGENT] = hair
	out[Mesh.ARRAY_COLOR] = colours
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_TEX_UV2] = uv2
	out[Mesh.ARRAY_CUSTOM0] = base
	out[Mesh.ARRAY_INDEX] = corners
	flap = _shown(out, _coat(false))

func _make_hide() -> void:
	var f: Dictionary = films[1]
	var fine := 2 # corners between two points of the grid
	var nu: int = (f.u - 1) * fine + 1
	var nv: int = (f.v - 1) * fine + 1
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var at := PackedVector3Array()
	var normals := PackedVector3Array()
	var hair := PackedFloat32Array()
	var colours := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var base := PackedFloat32Array()
	var corners := PackedInt32Array()
	for a in nu:
		for b in nv:
			var i: int = (mini(roundi(a / float(fine)), f.u - 1) * f.v + mini(roundi(b / float(fine)), f.v - 1)) * 7
			at.append(Vector3(0, 0.5, 0))
			normals.append(Vector3.UP)
			hair.append_array([1.0, 0.0, 0.0, 1.0])
			uv.append(Vector2(a / float(nu - 1), b / float(nv - 1)))
			uv2.append(Vector2(0.35, 0.0))
			colours.append(Color(looks[i + 3], looks[i + 4], looks[i + 5], clampf(looks[i + 6], 0.55, 0.9)))
			base.append_array([a / float(nu - 1) * 1.2, 0.31, b / float(nv - 1) * 1.1]) # flat: its hairs stand on a plane
			if a < nu - 1 and b < nv - 1:
				var n := a * nv + b
				corners.append_array([n, n + nv, n + 1, n + 1, n + nv, n + nv + 1] if side > 0.0 else [n, n + 1, n + nv, n + 1, n + nv + 1, n + nv])
	out[Mesh.ARRAY_VERTEX] = at
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_TANGENT] = hair
	out[Mesh.ARRAY_COLOR] = colours
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_TEX_UV2] = uv2
	out[Mesh.ARRAY_CUSTOM0] = base
	out[Mesh.ARRAY_INDEX] = corners
	hide_ = _shown(out, _coat(true))

func _shown(arrays: Array, layers: Array[ShaderMaterial]) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = layers[0]
	m.set_meta("coat", layers)
	m.custom_aabb = AABB(Vector3(-2, -1, -3), Vector3(4, 5, 7))
	m.layers = 2 # marks of blood stay on the ground
	m.visible = false
	add_child(m)
	return m

func _set_coat(m: MeshInstance3D, what: String, to: Variant) -> void:
	for c: ShaderMaterial in m.get_meta("coat"):
		c.set_shader_parameter(what, to)

func _set_bear(what: String, to: Variant) -> void:
	for c: ShaderMaterial in bear.skin:
		c.set_shader_parameter(what, to)

# ---------- places on the bear, and in the films

## A place on its side before he pulls. X is along it to his right, Y round it from the cut towards him: both from 0 to 1.
func _on(q: Vector2) -> Vector3:
	var f: Dictionary = films[0]
	var u: float = (q.x if side > 0.0 else 1.0 - q.x) * (f.u - 1)
	var v: float = q.y * (f.v - 1)
	var i: int = clampi(int(u), 0, f.u - 2)
	var j: int = clampi(int(v), 0, f.v - 2)
	var get_ := func(a: int, b: int) -> Vector3:
		var n: int = (a * f.v + b) * 3
		return Vector3(f.all[n] * side, f.all[n + 1], f.all[n + 2])
	return _differs(q) + (get_.call(i, j) as Vector3).lerp(get_.call(i + 1, j), u - i).lerp((get_.call(i, j + 1) as Vector3).lerp(get_.call(i + 1, j + 1), u - i), v - j)

## No two bears lie quite alike: how far this one is from the one in the films, there on its side
func _differs(q: Vector2) -> Vector3:
	if differs.is_empty():
		return Vector3.ZERO
	var p := Vector2(q.x if side > 0.0 else 1.0 - q.x, q.y / 0.8).clamp(Vector2.ZERO, Vector2.ONE) * (EACH - 1.0)
	var i := mini(int(p.x), EACH - 2)
	var j := mini(int(p.y), EACH - 2)
	var t := p - Vector2(i, j)
	return differs[i * EACH + j].lerp(differs[(i + 1) * EACH + j], t.x).lerp(differs[i * EACH + j + 1].lerp(differs[(i + 1) * EACH + j + 1], t.x), t.y)

func _compare(at: PackedVector3Array, uv: PackedVector2Array) -> void:
	var out := PackedVector3Array()
	for i in EACH:
		for j in EACH:
			var q := Vector2(i / (EACH - 1.0), j / (EACH - 1.0) * 0.8)
			var p := Vector3.ZERO
			var from := Vector3.ZERO
			var all := 0.0
			for n in at.size():
				var d := (uv[n] - q).length_squared()
				if d < 0.02 and uv[n].x > 0.0 and uv[n].x < 1.0 and uv[n].y > 0.0:
					var w := exp(-d / 0.002)
					all += w
					p += at[n] * w
					from += _on(Vector2(uv[n].x if side > 0.0 else 1.0 - uv[n].x, uv[n].y)) * w
			out.append((p - from) / all if all > 0.0 else Vector3.ZERO)
	differs = out

func _eye_in(k: int, at: float) -> Array:
	var f: Dictionary = films[k]
	var i: int = clampi(int(at), 0, f.n - 2)
	var t := clampf(at - i, 0.0, 1.0)
	var e := func(n: int) -> Quaternion: return Quaternion(f.eyes[n * 4], f.eyes[n * 4 + 1], f.eyes[n * 4 + 2], f.eyes[n * 4 + 3])
	var a: Quaternion = e.call(i)
	var b: Quaternion = e.call(i + 1)
	return [Vector3(a.x, a.y, a.z).lerp(Vector3(b.x, b.y, b.z), t), lerpf(a.w, b.w, t)]

## What his fist holds then. If the bear lies on its other side, his left hand has what was in his right.
func _grip_in(k: int, h: int, at: float) -> Transform3D:
	var f: Dictionary = films[k]
	var i: int = clampi(int(at), 0, f.n - 2)
	var swap := side < 0.0
	var g := func(n: int) -> Transform3D:
		var o: int = (n * 2 + (1 - h if swap else h)) * 7
		var b := Basis(Quaternion(f.hands[o + 3], f.hands[o + 4], f.hands[o + 5], f.hands[o + 6]).normalized())
		var p := Vector3(f.hands[o], f.hands[o + 1], f.hands[o + 2])
		if swap:
			var x := b.x * Vector3(-1, 1, 1)
			var y := b.y * Vector3(-1, 1, 1)
			b = Basis(x, y, x.cross(y))
			p.x = -p.x
		return Transform3D(b, p)
	return (g.call(i) as Transform3D).interpolate_with(g.call(i + 1), clampf(at - i, 0.0, 1.0))

# ---------- his arms

## The flat hand on its side: it holds the skin while he cuts
func _rest_hand() -> void:
	var on := _on(REST)
	var ahead := _on(REST - Vector2(0, 0.10))
	var fingers := (ahead - on + Vector3(0.05, 0, 0)).normalized()
	var over := (_on(REST + Vector2(0.05, 0)) - _on(REST - Vector2(0.05, 0))).normalized()
	var up := over.cross(fingers).normalized()
	if up.y < 0.0:
		up = -up
	var down := -up # the palm of the left hand faces X
	var b := Basis(down, (-fingers).cross(down), -fingers)
	var wrist := on - fingers * 0.085 + up * 0.051
	lies.transform = Transform3D(b.orthonormalized(), wrist)
	lies.set_meta("home", lies.transform)
	var high := func(p: Vector3) -> float:
		var q := REST
		for i in 5: # where on its side this is
			var here := _on(q)
			var dx := (_on(q + Vector2(0.02, 0)) - here)
			var dy := (_on(q + Vector2(0, 0.02)) - here)
			var to := p - here
			q += Vector2(to.dot(dx) / dx.length_squared(), to.dot(dy) / dy.length_squared()) * 0.02
			q = q.clamp(Vector2(0.02, 0.0), Vector2(0.98, 0.95))
		return _on(q).y + 0.026 # on the fur, pressed down
	lies.rest_on(high, lies.transform, 0.65)

func _soft(t: float) -> float:
	return smoothstep(0.0, 1.0, t)

func _shoulder(i: int) -> Vector3:
	var s := -1.0 if i == 0 else 1.0
	return eye + Vector3(0.20 * s, -0.22, 0.07)

func _arm(i: int, hand: Node3D, pole: Vector3) -> void:
	hand.show()
	sleeves[i].show()
	sleeves[i].follow(hand, _shoulder(i), pole)

func _knife_and_flat() -> void:
	var shake := Vector3(sin(clock * 9.0), sin(clock * 11.3 + 1.0), sin(clock * 7.7 + 2.0)) * 0.0006
	if where.rest > 0.0:
		var r := _soft(where.rest)
		var home: Transform3D = lies.get_meta("home")
		lies.transform = Transform3D(home.basis, home.origin + Vector3(-0.14, -0.02, 0.46) * (1.0 - r) + Vector3.UP * 0.09 * sin(r * PI) + shake)
		_arm(0, lies, Vector3(-0.8, -0.5, 0.3))
	else:
		lies.hide()
	if where.near > 0.0:
		var n := _soft(where.near)
		var q := Vector2(lerpf(0.88, 0.12, where.cut), 0.0)
		var on := _on(q)
		var on_to := (_on(q + Vector2(0.03, 0)) - _on(q - Vector2(0.03, 0))).normalized()
		var way := (Vector3(-0.30, -0.90, -0.30) + Vector3.DOWN * 0.05 * sin(clock * 3.1)).normalized() # which way the blade points
		way = way.rotated(on_to, 0.10 * sin(where.cut * PI))
		var edge := -on_to # from his right to his left: the wrist comes after it
		edge = (edge - way * edge.dot(way)).normalized()
		var k := Basis(-edge, way, (-edge).cross(way))
		var p := _soft(where.press)
		var tip := Vector3(0.0, 0.168 if better else 0.158, 0.0)
		var at := on - k * tip + way * (0.010 * p - 0.022) + Vector3(-0.01, 0.05, 0.015) * (1.0 - p) + shake
		at += Vector3(lerpf(0.20, 0.62, where.cut), -0.02 - 0.16 * where.cut, lerpf(0.50, 0.34, where.cut)) * (1.0 - n) + Vector3.UP * 0.07 * sin(n * PI)
		lowest = minf(lowest, (at + k * Vector3(0, 0.02, 0)).y - on.y) if n >= 1.0 else lowest
		cuts.transform = (Transform3D(k, at) * in_cut.affine_inverse()).orthonormalized()
		_arm(1, cuts, Vector3(0.80, -0.55, 0.30))
	else:
		cuts.hide()
	for i in 2:
		sleeves[i].visible = [lies, cuts][i].visible
	_press_fur([lies, cuts])

## The hair lies flat under his hands, or it would stand up through them
func _press_fur(under: Array) -> void:
	var from: Array[Vector4] = []
	var to: Array[Vector3] = []
	for h: Node3D in under:
		var a := h.to_global(Vector3(0, 0, -0.01))
		from.append(Vector4(a.x, a.y, a.z, 1.0 if h.visible else 0.0))
		to.append(h.to_global(Vector3(0, 0, -0.15)))
	_set_bear("press_from", from)
	_set_bear("press_to", to)
	_set_coat(flap, "press_from", from)
	_set_coat(flap, "press_to", to)

## Both fists on the hide, `there` from out of sight (0) to where they hold it (1), `closed` the fingers
func _fists(k: int, at: float, there: float, closed: float) -> void:
	for h in 2:
		var g := _grip_in(k, h, at)
		var s := -1.0 if h == 0 else 1.0
		var t := _soft(there)
		g.origin += follows
		if k == 0:
			g.origin += _differs(Vector2([0.30, 0.70][h], 0.0)) * smoothstep(0.30, 0.04, _front(at))
		# his fingers come over the edge from above, and then go under it
		g.origin += Vector3(0.10 * s, -0.10, 0.50) * (1.0 - t) + Vector3.UP * (0.10 * sin(t * PI) + 0.030 * (1.0 - closed) * t) - g.basis.x * 0.030 * (1.0 - closed)
		for b in opened[h].size():
			hands[h].skel.set_bone_pose_rotation(b, (opened[h][b] as Quaternion).slerp(shut[h][b], lerpf(0.22, 1.0, closed)))
		hands[h].transform = (g * grips[h].affine_inverse()).orthonormalized()
		var low := clampf((eye.y - g.origin.y) * 3.0, -1.0, 1.0)
		_arm(h, hands[h], Vector3(0.75 * s, -0.55 - 0.2 * low, 0.25))
		if closed >= 1.0 and there >= 1.0:
			worst = maxf(worst, _hide_at(k, h, at).distance_to(g.origin - follows))
	if k == 0:
		_press_fur(hands)

## Where the hide itself is, in that hand
func _hide_at(k: int, h: int, at: float) -> Vector3:
	var f: Dictionary = films[k]
	var i: int = clampi(roundi(at), 0, f.n - 1)
	var u: Array = [0.30, 0.70] if k == 0 else [0.25, 0.75]
	var j := h if side > 0.0 else 1 - h
	var least := Vector3.INF
	var g := _grip_in(k, h, i).origin
	for a in range(int(u[j] * (f.u - 1)) - 1, int(u[j] * (f.u - 1)) + 3):
		var n: int = ((i * f.u + a) * f.v) * 3
		var p := Vector3(f.all[n] * side, f.all[n + 1], f.all[n + 2])
		if p.distance_to(g) < least.distance_to(g):
			least = p
	return least

# ---------- his eyes

func _look() -> void:
	var g := to_global(eye)
	man.global_position = Vector3(g.x, man.global_position.y, g.z)
	man.cam.position = Vector3(0, g.y - man.global_position.y, 0)
	man.rotation.y = yaw
	man.cam.rotation.x = pitch

func _process(dt: float) -> void:
	if not fixed:
		clock += dt

func _tick() -> float:
	await get_tree().process_frame
	return get_process_delta_time()

## Moves something from 0 to 1 over these seconds, and calls `each` with it every frame
func _over(seconds: float, each: Callable) -> void:
	var t := 0.0
	while t < seconds:
		t = minf(t + await _tick(), seconds)
		each.call(t / seconds)

func _to(what: String, to: float, seconds: float) -> void:
	var from: float = where[what]
	await _over(seconds, func(t: float) -> void:
		where[what] = lerpf(from, to, t)
		_knife_and_flat())

func _still(seconds: float) -> void:
	await _over(seconds, func(_t: float) -> void: _knife_and_flat())

func _ask(what: String, each: Callable) -> void:
	var done := [false]
	(func() -> void:
		await press.call(what)
		done[0] = true).call()
	while not done[0]:
		await _tick()
		each.call()

## The way to where he kneels, round the bear and never over it
func _way() -> Curve3D:
	var c := Curve3D.new()
	var a := to_local(man.global_position) * Vector3(1, 0, 1)
	var points := [a]
	var box := BODY
	if a.z < box.end.y - 0.02 and (absf(a.x) < box.end.x or a.z < box.end.y - 0.5):
		var s := 1.0 if a.x >= 0.0 else -1.0
		if absf(a.x) < box.end.x and a.z < 0.0:
			points.append(Vector3((box.end.x + 0.15) * s, 0, minf(a.z, box.position.y)))
		points.append(Vector3((box.end.x + 0.05) * s, 0, box.end.y - 0.15))
	points.append(KNEEL + Vector3(0, 0, 0.12))
	for i in points.size():
		var before: Vector3 = points[maxi(i - 1, 0)]
		var after: Vector3 = points[mini(i + 1, points.size() - 1)]
		var along: Vector3 = (after - before) * 0.20
		var inner := i > 0 and i < points.size() - 1
		c.add_point(points[i], -along if inner else Vector3.ZERO, along if inner else Vector3.ZERO)
	return c

func _walk() -> void:
	var c := _way()
	var long := c.get_baked_length() * size
	var seconds := maxf(1.7, 0.6 + long / 1.35)
	var high: float = man.cam.position.y
	var yaw0: float = man.rotation.y
	var pitch0: float = man.cam.rotation.x
	var ends := atan2(global_basis.z.x, global_basis.z.z)
	var ground: float = man.global_position.y
	var steps := [0]
	await _over(seconds, func(t: float) -> void:
		var s := _soft(t)
		var g := to_global(c.sample_baked(long / size * s))
		ground = lerpf(ground, _soil(g), 0.25)
		man.global_position = Vector3(g.x, ground, g.z)
		var to := to_global(Vector3(0, 0.35, 0.35)) - g
		to.y = 0.0
		var turn := lerp_angle(atan2(-to.x, -to.z), ends, smoothstep(0.65, 1.0, t))
		man.rotation.y = lerp_angle(yaw0, turn, smoothstep(0.0, minf(0.75, 1.3 / seconds), t))
		man.cam.rotation.x = lerpf(pitch0, -atan(1.15 / maxf(to.length(), 1.0)), smoothstep(0.0, 0.4, t))
		var pace := sin(clampf(t, 0.0, 1.0) * PI)
		man.cam.position.y = high + sin(long * s / 0.70 * TAU) * 0.020 * minf(1.0, pace * 2.0)
		var n := int(long * s / 0.70)
		if n > steps[0]:
			steps[0] = n
			world.sound.play("step_snow" if world.get("white") else "step_grass", g))
	yaw = ends
	man.rotation.y = ends

func _kneel() -> void:
	var from := to_local(man.cam.global_position)
	var pitch0: float = man.cam.rotation.x
	var e := _eye_in(0, 0.0)
	var fov: float = man.cam.fov
	world.sound.play("cloth", Vector3.INF, 3.0)
	await _over(1.5, func(t: float) -> void:
		var s := _soft(t)
		eye = from.lerp(e[0], s)
		eye.z += 0.10 * sin(s * PI) # his weight goes back as his knees go forward
		pitch = lerpf(pitch0, e[1], _soft(t)) - 0.06 * sin(s * PI)
		man.cam.fov = lerpf(fov, FOV, s)
		_look())

# ---------- the scene

func run() -> void:
	man.velocity = Vector3.ZERO
	var fov: float = man.cam.fov
	_load()
	_place()
	if not _fits():
		await fade.call(1.0, 0.7)
		world.sound.play("cloth", Vector3.INF, 5.0)
		_drag()
		await get_tree().process_frame
		_place()
		man.set_physics_process(false)
		var g := to_global(KNEEL + Vector3(0, 0, 0.5))
		man.global_position = Vector3(g.x, _soil(g), g.z)
		man.rotation.y = atan2(global_basis.z.x, global_basis.z.z)
		await _build()
		await get_tree().create_timer(0.8).timeout
		fade.call(0.0, 0.8)
	else:
		man.set_physics_process(false)
		_build()
	world.sound.hush = 1.0
	await _walk()
	await _kneel()
	_set_bear("flap_from", Vector4(shape[1], shape[2], shape[3], shape[4]))
	_set_bear("flap_side", side)
	# a hand on it first
	await _to("rest", 1.0, 1.3)
	await _still(0.7)
	world.sound.play("knife")
	await _to("near", 1.0, 1.1)
	await _ask("Cut the hide", _knife_and_flat)
	await _to("press", 1.0, 0.30)
	world.sound.play("cut", to_global(_on(Vector2(0.8, 0))))
	world.sound.later(0.9, "tear", to_global(_on(Vector2(0.5, 0))), -6.0)
	await _over(STROKE, func(t: float) -> void:
		where.cut = lerpf(_soft(t), t, 0.35)
		# he looks along with it
		pitch = _eye_in(0, 0.0)[1] - 0.02 * sin(t * PI)
		yaw = atan2(global_basis.z.x, global_basis.z.z) - lerpf(0.12, -0.10, _soft(t)) * sin(minf(t * 3.0, 1.0) * PI * 0.5) * smoothstep(1.0, 0.85, t)
		_look()
		_set_bear("flap_cut", where.cut * 0.76 + 0.12)
		_knife_and_flat())
	_set_bear("flap_cut", 1.0)
	Blood.glove(cuts, in_cut.origin + in_cut.basis.y * 0.05, 0.035, 0.45)
	await _to("press", 0.0, 0.35)
	var away := create_tween()
	away.tween_property(self, "where:rest", 0.0, 0.9).set_delay(0.15)
	await _to("near", 0.0, 0.95)
	await _still(0.15)
	# both hands on the edge
	flap.show()
	_film(0, 0.0, false)
	world.sound.play("rustle", to_global(_on(Vector2(0.5, 0))), -8.0)
	await _over(1.0, func(t: float) -> void: _fists(0, 0.0, smoothstep(0.0, 0.72, t), smoothstep(0.70, 1.0, t)))
	await _ask("Pull", func() -> void: _fists(0, 0.0, 1.0, 1.0))
	for s: float in HEAVES:
		world.sound.later(s, "tear", to_global(_on(Vector2(0.5, 0.2))), -3.0)
		world.sound.later(s + 0.1, "cloth", Vector3.INF, 2.0)
	await _over((films[0].n - 1) / FPS, func(t: float) -> void: _film(0, t * (films[0].n - 1)))
	await _over(0.5, func(_t: float) -> void: _film(0, films[0].n - 1.0))
	# it is long work
	await fade.call(1.0, 0.9)
	world.sound.later(0.2, "tear", Vector3.INF, -6.0)
	world.sound.later(1.0, "cut", Vector3.INF, -4.0)
	world.sound.later(1.8, "tear", Vector3.INF, -6.0)
	flap.hide()
	_set_bear("flap_side", 0.0)
	_set_bear("flap_cut", 0.0)
	_set_bear("flap_front", 0.0)
	_set_bear("press_from", [Vector4.ZERO, Vector4.ZERO])
	bear.skin_it()
	for n: Node3D in hands + sleeves:
		n.hide()
	hide_.show()
	_show_hide(0.0)
	eye = _eye_in(1, 0.0)[0]
	pitch = _eye_in(1, 0.0)[1]
	_look()
	await get_tree().create_timer(0.3).timeout
	if not Pelt.worn: # drawn once in the dark, or the first time would make the picture stand still
		Pelt.wear(true)
		for s in sleeves:
			s.show()
		for i in 3:
			await get_tree().process_frame
		Pelt.wear(false)
		for s in sleeves:
			s.hide()
	await get_tree().create_timer(2.3).timeout
	await fade.call(0.0, 1.2)
	await _over(0.8, func(t: float) -> void: _reach_hide(t))
	await _ask("Put it on", func() -> void: _reach_hide(1.0))
	world.sound.play("cloth", Vector3.INF, 4.0)
	world.sound.later(0.7, "rustle", Vector3.INF, -8.0)
	world.sound.later(1.75, "cloth", Vector3.INF, 9.0)
	world.sound.later(2.05, "thud", Vector3.INF, -12.0)
	world.sound.later(3.0, "cloth", Vector3.INF, 5.0)
	var on := [false]
	await _over((films[1].n - 1) / FPS, func(t: float) -> void:
		var f: float = t * (films[1].n - 1)
		if f / FPS > 2.30 and not on[0]: # his arms are behind him
			on[0] = true
			worn.call()
		_film(1, f))
	await _over(0.35, func(_t: float) -> void: _film(1, films[1].n - 1.0))
	await _stand(fov)
	world.sound.hush = 0.0

## His fists close on the near edge
func _reach_hide(t: float) -> void:
	_fists(1, 0.0, smoothstep(0.0, 0.72, t), smoothstep(0.70, 1.0, t))

func _show_hide(f: float) -> void:
	_set_coat(hide_, "now", f)
	_set_coat(hide_, "lag", follows)

## One moment of a film: the hide, his hands on it, and his eyes
func _film(k: int, f: float, holds := true) -> void:
	film = k
	now = f
	var e := _eye_in(k, f)
	eye = e[0]
	pitch = e[1]
	yaw = atan2(global_basis.z.x, global_basis.z.z)
	if k == 0:
		var front := _front(f)
		_set_bear("flap_front", front)
		_set_coat(flap, "flap_front", front)
		_set_coat(flap, "now", f)
	else:
		_show_hide(f)
	_look()
	if holds:
		_fists(k, f, 1.0, 1.0)

func _front(f: float) -> float:
	var i: int = clampi(int(f), 0, films[0].n - 2)
	return lerpf(films[0].front[i], films[0].front[i + 1], clampf(f - i, 0.0, 1.0))

func _stand(fov: float) -> void:
	var last: float = films[1].n - 1.0
	var from: Array = _eye_in(1, last)
	var g := to_global(from[0])
	var ground := _soil(g)
	var up: float = man.EYES
	var high := to_local(Vector3(g.x, ground + man.TALL - up, g.z))
	world.sound.play("cloth", Vector3.INF, 4.0)
	await _over(1.7, func(t: float) -> void:
		var s := _soft(t)
		eye = (from[0] as Vector3).lerp(high, s)
		eye.z -= 0.07 * sin(s * PI)
		pitch = lerpf(from[1], -0.04, _soft(clampf(t * 1.25, 0.0, 1.0)))
		follows = eye - from[0] + Vector3(0, -0.16, 0.02) * smoothstep(0.35, 0.9, t) # and his hands sink
		man.cam.fov = lerpf(FOV, fov, s)
		_show_hide(last)
		_look()
		_fists(1, last, 1.0, 1.0))
	man.cam.fov = fov
	man.global_position.y = ground + 0.03
	man.cam.position = Vector3(0, man.TALL - up, 0)
	man.eyes = man.TALL - up
	man.velocity = Vector3.ZERO
	man.set_physics_process(true)
	if man.crouched:
		man._crouch(false)
