extends Node3D
## Wren's two hands when he finishes the hare (day_two.gd): the left holds it down, the right draws the knife across its neck.
## The knife leads: it is placed on the hare, the hand is closed round it, and the arm follows from a shoulder below his eyes,
## with bones as long as they are. So the hands touch what they hold and the arms are never too long.
## This node lies on the ground under the hare's neck: X to his right (towards its head), Y up, -Z away from him.

const Hand := preload("res://scripts/hand.gd")
const Blood := preload("res://scripts/blood.gd")
const EYE := Vector3(-0.04, 0.64, 0.44) # where his eyes are, and what he looks at
const AT := Vector3(-0.045, 0.07, -0.015)
const FOV := 50.0
const POINT := Vector3(-0.0075, 0.150, 0.0) # the part of the edge that cuts, on the knife
const RINGS := 34
const SIDES := 18
var snare: Node3D
var hare: Node3D
var holding: Node3D
var cutting: Node3D
var knife: Node3D
var grip := Transform3D.IDENTITY # where the knife is in his hand
var sleeves: Array[MeshInstance3D] = []
var cloth := StandardMaterial3D.new()
var folds: Array[PackedFloat32Array] = []
var upper := 0.27 # how long his arms are
var lower := 0.25
# what the scene moves, each from 0 to 1
var hold := 0.0
var near := 0.0 # the knife, from out of sight to over its neck
var press := 0.0
var draw := 0.0
var lift := 0.0
var clock := 0.0
const STEPS := 12

func _init(s: Node3D, h: Node3D) -> void:
	snare = s
	hare = h

func _ready() -> void:
	holding = Hand.new(false)
	cutting = Hand.new(true)
	add_child(holding)
	add_child(cutting)
	holding.drape([[-0.12, -0.05, 0.15], [0.02, 0.20, 0.18], [0.05, 0.22, 0.18], [0.08, 0.24, 0.20], [0.08, 0.26, 0.20]], 0.9)
	grip = cutting.hold(0.0125, 0.62)
	knife = snare.make_knife()
	knife.transform = grip
	cutting.add_child(knife)
	upper = cutting._at("upperarm01.R").distance_to(cutting._at("lowerarm01.R"))
	lower = cutting._at("lowerarm01.R").distance_to(cutting._at("wrist.R"))
	cloth.albedo_color = Color(0.105, 0.125, 0.155)
	cloth.roughness = 0.95
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.normal_enabled = true
	cloth.normal_scale = 0.55
	cloth.normal_texture = load("res://assets/textures/curly_teddy_natural/curly_teddy_natural_nor_gl.jpg")
	cloth.uv1_scale = Vector3(2.5, 6.0, 1.0)
	for i in 2:
		var m := MeshInstance3D.new()
		m.material_override = cloth
		add_child(m)
		sleeves.append(m)
		folds.append(_folds(i))
	# a little light back off the frost
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.92, 0.95, 1.0)
	fill.light_energy = 0.30
	fill.omni_range = 1.3
	fill.light_specular = 0.3
	fill.position = Vector3(-0.25, 0.55, 0.30)
	add_child(fill)
	for i in STEPS + 1:
		_cut(i / float(STEPS))
	_place()

func _process(dt: float) -> void:
	clock += dt
	_place()

func _ease(t: float) -> float:
	return smoothstep(0.0, 1.0, t)

## A place on the hare's side, measured from the middle of the cut in the model's own units
func _on(uv: Vector2) -> Vector3:
	return to_local(hare.surface(uv))

## The same along the cut, between places that have been looked up before
func _cut(t: float) -> Vector3:
	var i := mini(int(t * STEPS), STEPS - 1)
	return _on(hare.cut_at(i / float(STEPS))).lerp(_on(hare.cut_at((i + 1) / float(STEPS))), t * STEPS - i)

func _place() -> void:
	var shake := Vector3(sin(clock * 9.0), sin(clock * 11.3 + 1.0), sin(clock * 7.7 + 2.0)) * 0.0007
	# the left hand lies over its shoulder, and moves with its breath and its struggle
	var h := _ease(hold)
	var fingers := Vector3(0.30, -0.02, -0.95).normalized()
	var down := Vector3(0.04, -1.0, 0.0)
	down = (down - fingers * down.dot(fingers)).normalized()
	var b := Basis(down, down.cross(fingers) * -1.0, -fingers)
	b = b if b.determinant() > 0.0 else Basis(down, down.cross(fingers), -fingers)
	var on := _on(Vector2(-5.6, 0.9)) + Vector3.UP * 0.020
	var wrist := on - b * Vector3(0.012, 0.0, -0.080)
	wrist += Vector3(-0.16, 0.05, 0.42) * (1.0 - h) + Vector3.UP * 0.07 * sin(h * PI)
	wrist += Vector3(0.25, 1.0, 0.2) * hare.stir * 0.005 * h + shake * 0.6
	holding.visible = hold > 0.0
	sleeves[0].visible = holding.visible
	if holding.visible:
		_arm_to(0, holding, wrist, b, EYE + Vector3(-0.21, -0.20, 0.10), Vector3(-0.75, -0.55, 0.35))
	# the knife
	cutting.visible = near > 0.0
	sleeves[1].visible = cutting.visible
	if cutting.visible:
		var far := _cut(0.0)
		var close := _cut(1.0)
		var way := (far - close) * Vector3(1, 0, 1)
		way = way.normalized().rotated(Vector3.UP, 0.42) # from his right, so that the blade is seen
		way = (way + Vector3.DOWN * lerpf(0.16, 0.36, _ease(draw))).normalized()
		var edge := Vector3(-0.12, -1.0, 0.0)
		edge = (edge - way * edge.dot(way)).normalized()
		var k := Basis(-edge, way, (-edge).cross(way))
		var point: Vector3 = _cut(clampf(draw, 0.0, 1.0))
		var n := _ease(near)
		var out := 1.0 - _ease(press)
		var off := Vector3(0.012, 0.052, 0.012) * out + shake * (0.4 + out)
		off += Vector3(0.03, 0.055, 0.055) * _ease(lift)
		off += Vector3(0.16, 0.02, 0.44) * (1.0 - n) + Vector3.UP * 0.05 * sin(n * PI)
		k = Basis(Vector3.RIGHT, 0.5 * (1.0 - n)) * k
		var at := Transform3D(k, point + Vector3.DOWN * 0.004 - k * POINT + off)
		var hand := at * grip.affine_inverse()
		_arm_to(1, cutting, hand.origin, hand.basis, EYE + Vector3(0.21, -0.20, 0.10), Vector3(0.85, -0.25, 0.30))

## How much of the cut the knife has already passed: it only shows beyond the point of the blade
func opened() -> float:
	return clampf(draw * 1.08 - 0.08, 0.0, 1.0) if press >= 1.0 else 0.0

func _arm_to(i: int, hand: Node3D, wrist: Vector3, turn: Basis, shoulder: Vector3, pole: Vector3) -> void:
	hand.transform = Transform3D(turn.orthonormalized(), wrist)
	var to := wrist - shoulder
	var most := (upper + lower) * 0.97
	if to.length() > most: # he leans in
		shoulder += to.normalized() * (to.length() - most)
	var elbow: Vector3 = hand._bend(shoulder, wrist, upper, lower, pole)
	sleeves[i].mesh = _sleeve(folds[i], wrist, turn.orthonormalized(), elbow, shoulder)

## Uneven creases: across the sleeve, deeper at the elbow and where it is pushed up at the cuff
func _folds(which: int) -> PackedFloat32Array:
	var n := FastNoiseLite.new()
	n.seed = 20 + which
	n.frequency = 1.0
	n.fractal_octaves = 2
	var out := PackedFloat32Array()
	for i in RINGS:
		var t := i / float(RINGS - 1)
		var much := 0.0035 + 0.0045 * exp(-pow((t - 0.52) / 0.13, 2.0)) + 0.002 * exp(-pow((t - 0.10) / 0.06, 2.0))
		for k in SIDES + 1:
			var a := (k % SIDES) * TAU / SIDES
			var f := n.get_noise_3d(cos(a) * 0.8 + t * 3.0, sin(a) * 0.8, t * 13.0)
			out.append((1.0 - absf(f) * 3.2) * much * smoothstep(0.02, 0.08, t))
	return out

## One sleeve from the cuff round the elbow to the shoulder
func _sleeve(fold: PackedFloat32Array, wrist: Vector3, turn: Basis, elbow: Vector3, shoulder: Vector3) -> ArrayMesh:
	var start := wrist + turn.z * -0.019
	var path := PackedVector3Array()
	for i in RINGS:
		var t := i / float(RINGS - 1)
		if t < 0.42: # out of the cuff in the direction of the hand, then along the forearm
			var u := t / 0.42
			path.append(start.bezier_interpolate(start + turn.z * 0.05, wrist.lerp(elbow, 0.45), wrist.lerp(elbow, 0.80), u))
		elif t < 0.62:
			var u := (t - 0.42) / 0.20
			var a := wrist.lerp(elbow, 0.80)
			var c := elbow.lerp(shoulder, 0.22)
			path.append(a.lerp(elbow, u).lerp(elbow.lerp(c, u), u))
		else:
			path.append(elbow.lerp(shoulder, 0.22 + 0.78 * (t - 0.62) / 0.38))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := turn.y
	for i in RINGS:
		var t := i / float(RINGS - 1)
		var along := (path[mini(i + 1, RINGS - 1)] - path[maxi(i - 1, 0)]).normalized()
		side = (side - along * side.dot(along)).normalized()
		var other := along.cross(side)
		var wide := lerpf(0.0385, 0.047, smoothstep(0.0, 0.5, t)) + 0.011 * smoothstep(0.5, 1.0, t)
		wide += 0.0025 * (1.0 - smoothstep(0.045, 0.06, t)) # the hem
		wide *= 0.80 if i == 0 else 1.0 # turned in, so that it is not hollow
		var flat := lerpf(0.80, 1.0, smoothstep(0.0, 0.3, t)) # a wrist is not round
		for k in SIDES + 1:
			var a := k * TAU / SIDES
			var r := wide + fold[i * (SIDES + 1) + k]
			st.set_smooth_group(0)
			st.set_uv(Vector2(k / float(SIDES), t))
			st.add_vertex(path[i] + (side * cos(a) + other * sin(a) * flat) * r)
	for i in RINGS - 1:
		for k in SIDES:
			var n := i * (SIDES + 1) + k
			for j: int in [n, n + SIDES + 1, n + 1, n + 1, n + SIDES + 1, n + SIDES + 2]:
				st.add_index(j)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

## The knife and the gloves after the cut
func bloody() -> void:
	snare.bloody(knife)
	Blood.glove(cutting, grip.origin + grip.basis.y * 0.045, 0.042, 0.85)
	Blood.glove(holding, Vector3(0.01, 0.045, -0.13), 0.040, 0.7)
