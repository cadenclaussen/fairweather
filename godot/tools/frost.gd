extends SceneTree
## Makes the frost for the edges of the screen into assets/made/frost.png:
##   Godot --headless --path godot -s tools/frost.gd
## Red is the ice: a rime of tiny needles, packed at the edge and scattered further in.
## Green is when each place freezes, so the shader can let the frost creep in and melt back.
const W := 1920
const H := 1200
const DEEP := 0.40 # how far in it reaches, in screen heights
const CRYSTALS := 260000
var ice := PackedFloat32Array()
var r := RandomNumberGenerator.new()
var patches := FastNoiseLite.new()
var fine := FastNoiseLite.new()

func _initialize() -> void:
	r.seed = 12
	patches.seed = 4
	patches.frequency = 0.007
	patches.fractal_octaves = 5
	patches.fractal_gain = 0.6
	fine.seed = 9
	fine.frequency = 0.03
	ice.resize(W * H)
	for i in CRYSTALS:
		var p := Vector2(r.randf() * W, r.randf() * H)
		var t := _when(p)
		if r.randf() < pow(clampf(1.0 - t, 0.0, 1.0), 2.6) * clampf(0.75 + fine.get_noise_2dv(p) * 1.6, 0.05, 1.0):
			_crystal(p, 1.0 - t)
	var img := Image.create(W, H, false, Image.FORMAT_RGB8)
	for y in H:
		for x in W:
			img.set_pixel(x, y, Color(ice[y * W + x], clampf(_when(Vector2(x, y)), 0.0, 1.0), 0.0))
	img.save_png("res://assets/made/frost.png")
	quit()

## 0 at the edge and 1 where the frost never reaches, in uneven patches and with rounded corners
func _when(p: Vector2) -> float:
	var a := minf(p.x, W - p.x) / (H * DEEP)
	var b := minf(p.y, H - p.y) / (H * DEEP)
	var k := 0.45
	var h := maxf(k - absf(a - b), 0.0) / k
	return maxf(0.0, minf(a, b) - h * h * k * 0.25) + patches.get_noise_2dv(p) * 0.34

## A few short needles from one point
func _crystal(p: Vector2, thick: float) -> void:
	var turn := r.randf() * TAU
	for i in r.randi_range(3, 6):
		var way := Vector2.from_angle(turn + i * PI / 3.0 + r.randf_range(-0.2, 0.2))
		var far := r.randf_range(2.0, 7.0) * lerpf(0.6, 1.25, thick)
		var much := r.randf_range(0.15, 0.6)
		var gone := 0.0
		while gone < far:
			var q := p + way * gone
			var x := int(q.x)
			var y := int(q.y)
			for j: Vector2i in [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x, y + 1), Vector2i(x + 1, y + 1)]:
				if j.x < 0 or j.y < 0 or j.x >= W or j.y >= H:
					continue
				var n := j.y * W + j.x
				var a := (1.0 - absf(q.x - j.x)) * (1.0 - absf(q.y - j.y)) * much * (1.0 - gone / far * 0.8)
				ice[n] = 1.0 - (1.0 - ice[n]) * (1.0 - a)
			gone += 0.8
