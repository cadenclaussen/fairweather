extends MeshInstance3D
## Ines's scarf as cloth. It lies folded, half under the crate, until take_scarf.gd wakes it. Then it is a line of points that
## fall, lie on the ground and hang from the hands that hold them, with the knitting laid round that line.
## The ground is at height 0 here, and Y is up.

const COUNT := 34
const STEP := 0.049 # metres between the points
const RINGS := 3 # drawn between one point and the next
const SIDES := 18
const FLOOR := 0.050 # the leaves stand up a little: it lies on top of them
const HALF := 0.078 # half as wide as it is
const LAID := [Vector2(0.02, -0.12), Vector2(-0.27, -0.08), Vector2(-0.31, 0.06), Vector2(-0.10, 0.11), Vector2(0.20, 0.13), Vector2(0.28, 0.24), Vector2(0.10, 0.35), Vector2(-0.16, 0.385), Vector2(-0.33, 0.46)]
var p := PackedVector3Array()
var old := PackedVector3Array()
var side := PackedVector3Array() # which way its width lies
var grip := 26 # the point in his fist
var grab := 0.0 # how firmly he holds it, from 0 to 1
var fist := Transform3D.IDENTITY # Y runs along the cloth in it
var under := 17 # the point that lies over his other hand
var rests := 0.0
var palm := Vector3.ZERO
var awake := false
var round_fist := 0.052 # how far from its middle the cloth stays
var rough := FastNoiseLite.new()

func _init(m: Material) -> void:
	material_override = m
	rough.seed = 14
	rough.frequency = 1.0
	var line := Curve2D.new()
	for i in LAID.size():
		var a: Vector2 = LAID[maxi(i - 1, 0)]
		var b: Vector2 = LAID[mini(i + 1, LAID.size() - 1)]
		line.add_point(LAID[i], (a - b) / 6.0, (b - a) / 6.0)
	for i in COUNT:
		var q := line.sample_baked(line.get_baked_length() * i / (COUNT - 1.0))
		p.append(Vector3(q.x, FLOOR + 0.010 * absf(sin(i * 0.55)), q.y))
	old = p.duplicate()
	for i in COUNT:
		side.append(_along(i).cross(Vector3.UP).normalized())
	_draw_it()

func _along(i: int) -> Vector3:
	return (p[mini(i + 1, COUNT - 1)] - p[maxi(i - 1, 0)]).normalized()

func _process(dt: float) -> void:
	if not awake:
		return
	var parts := 3
	var h := minf(dt, 0.034) / parts
	for part in parts:
		_fall(h)
	# its width lies flat on the ground, and turns with the hand where it hangs
	var turn := 1.0 - exp(-dt * 9.0)
	for far in COUNT:
		for i: int in ([grip] if far == 0 else [grip - far, grip + far]):
			if i < 0 or i >= COUNT:
				continue
			var way := _along(i)
			var from: Vector3 = fist.basis.z if i == grip else side[i + (1 if i < grip else -1)]
			var flat := way.cross(Vector3.UP)
			flat = flat if flat.dot(side[i]) >= 0.0 else -flat
			var want := from.lerp(flat, 1.0 - smoothstep(FLOOR + 0.01, 0.15, p[i].y) * grab)
			want -= way * want.dot(way)
			if want.length() > 0.05:
				side[i] = side[i].lerp(want.normalized(), turn).normalized()
	_draw_it()

func _fall(h: float) -> void:
	for i in COUNT:
		var v := (p[i] - old[i]) * 0.982
		if p[i].y < FLOOR + 0.006: # wool drags on the leaves
			v *= Vector3(0.35, 1.0, 0.35)
		old[i] = p[i]
		p[i] += v + Vector3.DOWN * 9.8 * h * h
	for again in 14:
		for i in COUNT - 1:
			_apart(i, i + 1, STEP, 0.5, false)
		for i in COUNT - 2:
			_apart(i, i + 2, STEP * 1.5, 0.25, true) # it does not fold sharply
		for i in COUNT:
			p[i].y = maxf(p[i].y, FLOOR)
		if grab > 0.0:
			for k: int in [-1, 0, 1]:
				p[grip + k] = p[grip + k].lerp(fist * Vector3(0, k * STEP * 0.85, 0), grab)
			for i in COUNT:
				if absi(i - grip) > 1: # round the fist, not through it
					_out(i, fist * Vector3(0.012, 0, 0), round_fist)
		if rests > 0.0:
			p[under] = p[under].lerp(palm, rests)
			p[under + 1] = p[under + 1].lerp(palm + (p[grip] - palm).normalized() * STEP, rests * 0.6)

func _apart(i: int, j: int, far: float, much: float, only_out: bool) -> void:
	var d := p[j] - p[i]
	var l := d.length()
	if l < 0.0001 or only_out and l > far:
		return
	d *= (l - far) / l * much
	p[i] += d
	p[j] -= d

func _out(i: int, from: Vector3, near: float) -> void:
	var d := p[i] - from
	var l := d.length()
	if l < near and l > 0.0001:
		p[i] = from + d / l * near

func _draw_it() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := (COUNT - 1) * RINGS + 1
	for r in rows:
		var i := mini(r / RINGS, COUNT - 2)
		var t := (r - i * RINGS) / float(RINGS)
		var a := p[maxi(i - 1, 0)]
		var d := p[mini(i + 2, COUNT - 1)]
		var at := p[i].cubic_interpolate(p[i + 1], a, d, t)
		var way := (p[i + 1] - a).normalized().lerp((d - p[i]).normalized(), t).normalized()
		var x := side[i].lerp(side[i + 1], t)
		x = (x - way * x.dot(way)).normalized()
		var z := way.cross(x)
		# gathered to a roll where he holds it
		var g := exp(-pow((r / float(RINGS) - grip) * STEP / 0.085, 2.0)) * grab
		var o := exp(-pow((r / float(RINGS) - under) * STEP / 0.07, 2.0)) * rests * 0.35
		var half := lerpf(HALF, 0.021, maxf(g, o))
		var end := minf(r, rows - 1 - r) / float(rows - 1)
		var thick := lerpf(0.0050, 0.017, g) * smoothstep(-0.002, 0.004, end)
		for k in SIDES + 1:
			var w := k * TAU / SIDES
			var c := cos(w)
			var fold := (sin(c * 5.2 + r * 0.045) * 0.011 + rough.get_noise_2d(r * 0.10, c * 1.6) * 0.022) * (1.0 - g)
			st.set_smooth_group(0)
			st.set_color(Color.WHITE * (0.80 + clampf(fold * 16.0, -0.35, 0.20))) # darker in the folds
			st.set_uv(Vector2(r / float(rows - 1) * 3.4, k / float(SIDES) * 2.0))
			var v := at + x * c * half + z * (sin(w) * thick + fold)
			v.y = maxf(v.y, FLOOR - 0.012 + 0.006 * sin(w) + 0.004 * c)
			st.add_vertex(v)
	for r in rows - 1:
		for k in SIDES:
			var n := r * (SIDES + 1) + k
			for j: int in [n, n + SIDES + 1, n + 1, n + 1, n + SIDES + 1, n + SIDES + 2]:
				st.add_index(j)
	st.generate_normals()
	st.generate_tangents()
	mesh = st.commit()
