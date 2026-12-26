extends MeshInstance3D
## One sleeve of Wren's coat, from the cuff round the elbow to the shoulder. It follows a hand (hand.gd), with bones as long
## as his. Used by kill.gd and knife.gd. Add it beside the hand, in the same space.

const RINGS := 34
const SIDES := 18
var fold: PackedFloat32Array
var root := Vector3.ZERO # where it began last time: his shoulder
var elbow := Vector3.ZERO
var tuck := false # its upper end goes in under the shoulder of a coat (climb_body.gd)
var upper := 0.0 # how long his arm is
var lower := 0.0
var lean := INF # how far his shoulder may follow the hand before it would be seen. After that the arm is drawn longer.

func _init(which: int) -> void:
	fold = _folds(which)
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.105, 0.125, 0.155)
	cloth.roughness = 0.95
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.normal_enabled = true
	cloth.normal_scale = 0.55
	cloth.normal_texture = load("res://assets/textures/curly_teddy_natural/curly_teddy_natural_nor_gl.jpg")
	cloth.uv1_scale = Vector3(2.5, 6.0, 1.0)
	material_override = cloth
	preload("res://scripts/pelt.gd").over(cloth)

## Bends the arm from this shoulder to where the hand is. `pole` is the side the elbow goes to.
func follow(hand: Node3D, shoulder: Vector3, pole: Vector3) -> void:
	if upper == 0.0:
		upper = hand._at("upperarm01.R").distance_to(hand._at("lowerarm01.R"))
		lower = hand._at("lowerarm01.R").distance_to(hand._at("wrist.R"))
	var wrist := hand.position
	var to := wrist - shoulder
	var most := (upper + lower) * 0.97
	if to.length() > most: # he leans in
		shoulder += to.normalized() * minf(to.length() - most, lean)
	root = shoulder
	var longer := maxf(1.0, shoulder.distance_to(wrist) / most)
	elbow = hand._bend(shoulder, wrist, upper * longer, lower * longer, pole)
	mesh = _sleeve(wrist, hand.basis, elbow, shoulder)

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
func _sleeve(wrist: Vector3, turn: Basis, elbow: Vector3, shoulder: Vector3) -> ArrayMesh:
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
		wide *= 1.0 - 0.45 * smoothstep(0.86, 0.97, t) if tuck else 1.0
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
