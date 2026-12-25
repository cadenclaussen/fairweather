extends Node3D
## Hare tracks in the white frost on the morning of Day 2. They lead from past the tree stump to a narrow gap between two
## trees, where the snare goes. Each bound leaves two small prints one behind the other, and two long ones ahead of them.

const PATH: Array[Vector2] = [Vector2(11.7, -11.9), Vector2(14.0, -10.8), Vector2(16.2, -8.6), Vector2(18.9, -6.0), Vector2(20.4, -2.6), Vector2(20.2, 0.6), Vector2(18.5, 4.05), Vector2(17.0, 6.6), Vector2(14.6, 9.4)]
const SNARE := 6 # which point of it is the gap
const BOUND := 0.62 # metres from one group of prints to the next
const LONG := 0.52 # what one picture covers
const WIDE := 0.36
var world: Node3D
var prints: Array[Vector3] = [] # up to the gap
var way := Vector3.ZERO # which way the hare runs through the gap

func _init(w: Node3D) -> void:
	world = w

func _ready() -> void:
	var curve := Curve2D.new()
	for i in PATH.size():
		var along := (PATH[mini(i + 1, PATH.size() - 1)] - PATH[maxi(i - 1, 0)]) * 0.17
		curve.add_point(PATH[i], -along, along)
	var gap := curve.get_closest_offset(PATH[SNARE])
	var pictures := _pictures()
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var t := 0.0
	while t < curve.get_baked_length() - 0.3:
		var p := curve.sample_baked(t)
		var on := (curve.sample_baked(t + 0.2) - p).normalized()
		var side := Vector2(-on.y, on.x) * r.randf_range(-0.05, 0.05)
		var d := Decal.new()
		d.size = Vector3(WIDE, 0.4, LONG)
		d.cull_mask = 1
		d.texture_albedo = pictures[0]
		d.texture_normal = pictures[1]
		d.normal_fade = 0.6
		d.upper_fade = 0.2
		d.lower_fade = 0.2
		d.distance_fade_enabled = true
		d.distance_fade_begin = 22.0
		d.distance_fade_length = 8.0
		d.position = world.at(p.x + side.x, p.y + side.y)
		d.rotation.y = atan2(-on.x, -on.y) + r.randf_range(-0.12, 0.12)
		add_child(d)
		if t <= gap:
			prints.append(d.position)
		t += BOUND * r.randf_range(0.85, 1.2)
	var at := curve.sample_baked(gap)
	var next := curve.sample_baked(gap + 0.3)
	way = Vector3(next.x - at.x, 0.0, next.y - at.y).normalized()

## The prints under the blood fade as it covers them
func cover(at: Vector3, wide: float, much: float) -> void:
	for d: Node in get_children():
		if d is Decal and (d.position - at).length() < wide:
			d.albedo_mix = 1.0 - much
			d.visible = much < 1.0

## How far he is from the nearest print
func away(p: Vector3) -> float:
	var best := INF
	for q in prints:
		best = minf(best, Vector2(p.x - q.x, p.z - q.z).length())
	return best

## One bound seen from above, running up the picture: how dark the frost is where the feet pressed it, and its bumps
func _pictures() -> Array[ImageTexture]:
	const H := 256
	var w := int(H * WIDE / LONG)
	var rough := FastNoiseLite.new()
	rough.frequency = 0.05
	# where each foot was, half its width and half its length, in metres from the middle, and how it is turned
	var feet := [[Vector2(-0.012, 0.165), Vector2(0.020, 0.030), 0.05], [Vector2(0.022, 0.060), Vector2(0.020, 0.030), -0.08], [Vector2(-0.060, -0.110), Vector2(0.027, 0.064), -0.10], [Vector2(0.062, -0.095), Vector2(0.027, 0.064), 0.12]]
	var deep := func(x: int, y: int) -> float:
		var p := Vector2((x + 0.5) / w - 0.5, (y + 0.5) / H - 0.5) * Vector2(WIDE, LONG)
		p += Vector2(rough.get_noise_2d(x, y), rough.get_noise_2d(x + 900, y)) * 0.006
		var out := 0.0
		for f: Array in feet:
			var q: Vector2 = (p - f[0]).rotated(f[2])
			var far: float = (q / f[1]).length()
			var toes: float = 0.12 * cos(q.x / f[1].x * 7.0) * smoothstep(0.1, -0.9, q.y / f[1].y) # the front edge is notched
			out = maxf(out, smoothstep(1.12, 0.80, far - toes))
		return out
	var pressed := PackedFloat32Array()
	for y in H:
		for x in w:
			pressed.append(deep.call(x, y))
	var dark := Image.create(w, H, false, Image.FORMAT_RGBA8)
	var bumps := Image.create(w, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in w:
			var d := pressed[y * w + x]
			var n := rough.get_noise_2d(x * 2.0, y * 2.0)
			dark.set_pixel(x, y, Color(0.075, 0.066, 0.045, d * (0.86 + 0.14 * n)))
			var lean := Vector2(pressed[y * w + mini(x + 1, w - 1)] - pressed[y * w + maxi(x - 1, 0)], pressed[mini(y + 1, H - 1) * w + x] - pressed[maxi(y - 1, 0) * w + x]) * 1.2
			var up := Vector3(lean.x, -lean.y, 1.0).normalized()
			bumps.set_pixel(x, y, Color(up.x * 0.5 + 0.5, up.y * 0.5 + 0.5, up.z, d))
	dark.generate_mipmaps()
	bumps.generate_mipmaps()
	return [ImageTexture.create_from_image(dark), ImageTexture.create_from_image(bumps)]
