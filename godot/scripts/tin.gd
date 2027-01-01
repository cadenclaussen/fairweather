extends Node3D
## The tin of peaches as it is opened and emptied (peaches.gd). It stands on its own zero, and looks like the sealed one (finds.gd) until `cut` is more than 0.
## `cut`: how far the knife has gone round the lid, 0 to 1. `open`: how far the lid is bent up, in radians. It hangs on by its side to -X.
## `full`: 1 with everything in it, 0 with only a little syrup at the bottom.

const Finds := preload("res://scripts/finds.gd")
const R := Finds.TIN.x
const H := Finds.TIN.y
const LID := 0.0425 # the cut goes round here
const LEVEL := H - 0.0035 # the lid lies this high
const HINGE := -0.030
const FROM := -2.35 # where the cut begins and ends, from +X round over +Z
const TO := 2.35
const LONG := 0.057 # a slice
const TOP := 0.010 # the fingers hold it this far from its end
const THIN := 0.0064 # and there it is half as thick as this
const STANDS := [-1.20, -1.80, 0.75] # round the rim: for Ines, for Tomas and for himself
var cut := 0.0
var open := 0.0
var full := 1.0
var slices: Array[Node3D] = []
var lid := MeshInstance3D.new()
var slit := MeshInstance3D.new()
var syrup := MeshInstance3D.new()
var shown := Vector2(-9, -9)
var steel := Finds.tinned()
static var slice_mesh: ArrayMesh
static var flesh: StandardMaterial3D

func _ready() -> void:
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rows := [[0.0025, 0.0005], [0.0025, R - 0.004], [0.0, R - 0.0025], [0.0, R], [0.0035, R + 0.0006], [0.0045, R - 0.0012], [H - 0.0045, R - 0.0012], [H - 0.0035, R + 0.0006], [H, R], [H, R - 0.0025], [LEVEL, R - 0.0035], [LEVEL, LID + 0.0001]]
	Finds.turned(self, steel, rows.map(func(q: Array) -> Array: return [q[0], q[1], q[1]]), 56)
	var inner := StandardMaterial3D.new() # bright inside, where it never rusted
	inner.albedo_color = Color(0.62, 0.60, 0.55)
	inner.metallic = 0.7
	inner.roughness = 0.35
	inner.cull_mode = BaseMaterial3D.CULL_DISABLED
	Finds.turned(self, inner, [[LEVEL - 0.0004, LID + 0.0001], [LEVEL - 0.0006, R - 0.0045], [LEVEL - 0.004, R - 0.0026], [0.006, R - 0.0026], [0.005, 0.0005]].map(func(q: Array) -> Array: return [q[0], q[1], q[1]]), 48)
	Finds.label(self)
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.03, 0.02, 0.015)
	black.roughness = 1.0
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	slit.material_override = black
	slit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lid.material_override = steel
	add_child(lid)
	add_child(slit)
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.30, 0.105, 0.014)
	wet.roughness = 0.07
	wet.metallic_specular = 0.5
	var disc := CylinderMesh.new()
	disc.top_radius = R - 0.0028
	disc.bottom_radius = R - 0.0028
	disc.height = 0.002
	disc.radial_segments = 40
	syrup.mesh = disc
	syrup.material_override = wet
	add_child(syrup)
	# three stand up against the rim, one for each of them; the others lie in the syrup
	for a: float in STANDS:
		var s := slice()
		s.transform = stands(a)
		slices.append(s)
		add_child(s)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 9:
		var s := slice()
		var a := i * 2.4
		var r := 0.024 * sqrt((i + 0.3) / 9.0)
		s.transform = Transform3D(Basis(Vector3.UP, PI / 2 - a + rng.randf_range(-0.2, 0.2)) * Basis(Vector3.RIGHT, rng.randf_range(-0.35, 0.35)) * Basis(Vector3.BACK, PI / 2 + rng.randf_range(-0.25, 0.25)), Vector3(cos(a) * r, H - 0.0255 - rng.randf() * 0.004, sin(a) * r)) * Transform3D(Basis(Vector3.BACK, 0.0), Vector3(0, -(LONG * 0.5 - TOP), 0))
		slices.append(s)
		add_child(s)
	_show()

## A slice that leans on the rim at this angle (from +X, over +Z), its end above it. X, Y and Z as in the hand that takes it: see leaf_hand.gd
static func stands(a: float) -> Transform3D:
	var out := Vector3(cos(a), 0, sin(a))
	var y := (-out * 0.62 + Vector3.DOWN).normalized()
	var z := (out - y * out.dot(y)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), out * (R - 0.0090) + Vector3.UP * (H + 0.0155))

## A slice of peach: a crescent along Y, thin along Z. Zero is where the fingers hold it, TOP from one end.
static func slice() -> MeshInstance3D:
	if not slice_mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		const N := 22
		const M := 16
		for i in N + 1:
			var u := clampf(i / float(N) * 2.0 - 1.0, -0.995, 0.995)
			var k := sqrt(1.0 - u * u)
			for j in M + 1:
				var a := j * TAU / M
				var x := cos(a) * 0.0138 * pow(k, 0.9)
				var fat := 0.0094 * k * (0.60 + 0.40 * cos(a)) # it is a wedge: thick on the outside, thin where the stone was
				var inside := smoothstep(0.1, -0.9, cos(a))
				st.set_color(Color(1.0, 1.0, 1.0).lerp(Color(0.72, 0.36, 0.28), inside * (0.7 + 0.3 * sin(i * 1.9))))
				st.add_vertex(Vector3(x + 0.014 * (1.0 - u * u) - 0.008, (u + 1.0) * 0.5 * LONG - TOP, sin(a) * maxf(fat, 0.0004)))
		for i in N:
			for j in M:
				var a := i * (M + 1) + j
				for q: int in [a, a + 1, a + M + 1, a + 1, a + M + 2, a + M + 1]:
					st.add_index(q)
		st.generate_normals()
		slice_mesh = st.commit()
		flesh = StandardMaterial3D.new()
		flesh.albedo_color = Color(0.74, 0.37, 0.055)
		flesh.vertex_color_use_as_albedo = true
		flesh.roughness = 0.30
		flesh.metallic_specular = 0.35
		flesh.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = slice_mesh
	mi.material_override = flesh
	return mi

static func _rough(a: float) -> float: # the knife does not go round smoothly
	return 0.0005 * sin(a * 17.0) + 0.0004 * sin(a * 41.0 + 1.0)

static func on_cut(a: float) -> Vector3:
	return Vector3(cos(a) * LID, LEVEL, sin(a) * LID)

## Where a point of the lid is when it is bent up this far
static func bent(p: Vector3, by: float) -> Vector3:
	var d := p.x - HINGE
	if d <= 0.0 or by <= 0.0:
		return p
	const SOFT := 0.010 # it bends over this much, and does not fold
	var n := minf(d, SOFT)
	var x := HINGE
	var y := p.y
	for i in 6: # along the curve
		var a := by * (i + 0.5) / 6.0 * n / SOFT
		x += cos(a) * n / 6.0
		y += sin(a) * n / 6.0
	if d > SOFT:
		x += cos(by) * (d - SOFT)
		y += sin(by) * (d - SOFT)
	return Vector3(x, y, p.z)

func _process(_dt: float) -> void:
	_show()

func _show() -> void:
	syrup.position.y = lerpf(0.016, H - 0.0155, full)
	for i in range(3, slices.size()):
		slices[i].visible = full > 0.5 and open > 0.0
	for i in 3:
		if slices[i].get_parent() == self:
			slices[i].visible = full > 0.5 and open > 0.0
			var s := stands(STANDS[i]) # the lid holds them down until it is out of their way
			slices[i].transform = s.translated(Vector3.DOWN * maxf(0.0, 0.034 - (s.origin.x - 0.012 - HINGE) * sin(minf(open, PI / 2))) * (1.0 - smoothstep(1.05, 1.5, open)))
	syrup.visible = open > 0.0
	var now := Vector2(cut, open)
	if now == shown:
		return
	shown = now
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 14
	const SIDES := 56
	for i in RINGS + 1:
		for j in SIDES + 1:
			var a := j * TAU / SIDES
			var r := i / float(RINGS)
			var p := Vector3(cos(a), 0, sin(a)) * r * (LID + _rough(a))
			p.y = LEVEL + 0.0012 * (smoothstep(0.70, 0.73, r) - smoothstep(0.77, 0.80, r)) + 0.0010 * (smoothstep(0.46, 0.49, r) - smoothstep(0.49, 0.52, r))
			st.add_vertex(bent(p, open))
	for i in RINGS:
		for j in SIDES:
			var a := i * (SIDES + 1) + j
			for q: int in [a, a + SIDES + 1, a + 1, a + 1, a + SIDES + 1, a + SIDES + 2]:
				st.add_index(q)
	st.generate_normals()
	lid.mesh = st.commit()
	slit.visible = cut > 0.0 and open <= 0.0
	if slit.visible:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := maxi(2, int(90 * cut))
		for j in n:
			for q: Array in [[j, -1], [j + 1, -1], [j, 1], [j + 1, -1], [j + 1, 1], [j, 1]]:
				var a := lerpf(FROM, TO, q[0] / float(n) * cut)
				st.add_vertex(Vector3(cos(a), 0, sin(a)) * (LID + _rough(a) + q[1] * 0.0006) + Vector3.UP * (LEVEL + 0.0003))
		st.generate_normals()
		slit.mesh = st.commit()
