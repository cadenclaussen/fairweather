extends Node3D
## The way of the hurt elk on the morning of Day 3 (docs/story.md): from the edge of the woods below the camp down into the meadow, through
## the trees on its other side, and up to the cliff. Where it went the grass is trodden and the frost is off, so the trail is a dark
## lane with hoofprints and drops of blood in it. It is drawn into one picture that the ground and the plants read
## (shaders/trod.gdshaderinc), as far as the elk has come: `reach`.
## PATH was planned between the trees (docs/task.md 99): plan it again if the forest changes there.

const PATH: Array[Vector2] = [Vector2(-26.2, -53.1), Vector2(-32.2, -52.3), Vector2(-38.1, -52.3), Vector2(-43.8, -50.3), Vector2(-48.7, -53.5), Vector2(-52.4, -58.2), Vector2(-57.9, -60.2), Vector2(-63.8, -59.1), Vector2(-68.4, -62.7), Vector2(-73.8, -64.2), Vector2(-76, -69.7), Vector2(-76.1, -75.8), Vector2(-79, -80.9), Vector2(-83.3, -85.3), Vector2(-87.8, -89.2), Vector2(-93.4, -91.6), Vector2(-97.8, -95.8), Vector2(-102.1, -100.1), Vector2(-106.4, -104.4), Vector2(-110.7, -108.7), Vector2(-114.9, -112.9), Vector2(-119.2, -117.2), Vector2(-123.2, -121.8), Vector2(-123.5, -127.7), Vector2(-122, -133.5), Vector2(-120.9, -139.5), Vector2(-117.5, -144.4), Vector2(-113.1, -148.6), Vector2(-107.4, -150), Vector2(-101.3, -150), Vector2(-95.2, -150), Vector2(-89.1, -150), Vector2(-83.1, -150.3), Vector2(-78.2, -153.8), Vector2(-73.5, -157.5), Vector2(-67.6, -158.8), Vector2(-61.7, -160), Vector2(-56.1, -162.1), Vector2(-50.9, -164.9), Vector2(-44.9, -165.8), Vector2(-38.9, -165), Vector2(-33, -164), Vector2(-26.9, -164), Vector2(-20.9, -164), Vector2(-14.8, -164), Vector2(-8.7, -164), Vector2(-6, -168.4), Vector2(-5.8, -174.5), Vector2(-1.8, -178.6), Vector2(4.3, -179), Vector2(10.4, -179), Vector2(16.2, -177.5), Vector2(22.1, -176.2), Vector2(27.7, -178.2), Vector2(33.5, -179.9), Vector2(39, -182.1), Vector2(43.3, -186.4), Vector2(46.1, -191.8), Vector2(48.9, -197.1), Vector2(49.1, -203.1), Vector2(50.6, -209), Vector2(53.4, -214.4), Vector2(57.1, -219.1), Vector2(61.4, -223.4), Vector2(66.0, -227.3), Vector2(71.2, -231.6), Vector2(77.0, -235.0)]
const CORNER := Vector2(-140, -250)
const SIZE := Vector2(232, 214)
const FINE := 5.0 # dots to a metre
const STEP := 0.74 # metres from one print to the next
const SEEN := 40 # prints that are there at once: the nearest ones
const LOST := 52.0 # metres before its end: up on the cliff the ground is too hard for prints. There are only scrapes and drops
var w: Node3D
var way := Curve2D.new()
var long := 0.0
var reach := 0.0 # how far along it the elk has come, in metres
var drawn := 0.0
var img: Image
var tex: ImageTexture
var rough := FastNoiseLite.new()
var prints: Array[Decal] = []
var bled: Array = [] # where he cut it: from there on it bleeds more
var first := -1
var wait := 0.0

func _init(world: Node3D) -> void:
	w = world
	for i in PATH.size():
		var along := (PATH[mini(i + 1, PATH.size() - 1)] - PATH[maxi(i - 1, 0)]) * 0.17
		way.add_point(PATH[i], -along, along)
	long = way.get_baked_length()

func _ready() -> void:
	rough.frequency = 0.4
	img = Image.create_empty(int(SIZE.x * FINE), int(SIZE.y * FINE), false, Image.FORMAT_RG8)
	tex = ImageTexture.create_from_image(img)
	for m: ShaderMaterial in _read_by():
		m.set_shader_parameter("trod_t", tex)
		m.set_shader_parameter("trod_at", Vector4(CORNER.x, CORNER.y, SIZE.x, SIZE.y))
	var pictures := _pictures()
	for i in SEEN:
		var d := Decal.new()
		d.size = Vector3(0.30, 0.5, 0.30)
		d.cull_mask = 1
		d.texture_albedo = pictures[0]
		d.texture_normal = pictures[1]
		d.normal_fade = 0.4
		d.upper_fade = 0.2
		d.lower_fade = 0.2
		d.distance_fade_enabled = true
		d.distance_fade_begin = 11.0
		d.distance_fade_length = 3.5
		d.visible = false
		add_child(d)
		prints.append(d)

func _read_by() -> Array:
	return w.evening.frosted

func _exit_tree() -> void:
	for m: ShaderMaterial in _read_by():
		m.set_shader_parameter("trod_t", null)

func at(s: float) -> Vector2:
	return way.sample_baked(clampf(s, 0.0, long))

func ahead(s: float) -> Vector2:
	return (at(s + 0.5) - at(s - 0.5)).normalized()

## The elk has come this far
func grow(to: float) -> void:
	reach = maxf(reach, to)
	if reach - drawn < 0.5:
		return
	while drawn < reach:
		_press(drawn)
		drawn += 0.16
	tex.update(img)

## Treads the plants down here, in a lane as wide as the elk and never quite even
func _press(s: float) -> void:
	var hard := smoothstep(long - LOST + 5.0, long - LOST - 5.0, s)
	if hard <= 0.0: # now and then a hoof scraped the frost off, and blood fell beside it
		if fmod(s, 3.6) < 0.16:
			var on := ahead(s)
			var c := at(s) + on.orthogonal() * rough.get_noise_1d(s * 9.0) * 0.5
			for i in 4:
				_dab(c + on * (i - 1.5) * 0.10, 0.15, 0.95, 0)
			for i in 3 + 2 * _cut(s):
				var h := fposmod(sin(s * 7.1 + i * 12.9898) * 43758.5453, 1.0)
				_dab(c + Vector2.from_angle(h * TAU) * (0.12 + 0.35 * fposmod(h * 17.0, 1.0)), 0.13 + 0.06 * fposmod(h * 31.0, 1.0), 0.95, 1)
		return
	var p := at(s) + ahead(s).orthogonal() * rough.get_noise_1d(s * 1.3) * 0.16
	_dab(p, 0.30 + 0.10 * rough.get_noise_1d(s * 3.0 + 50.0), (0.92 + 0.3 * rough.get_noise_1d(s * 2.0 + 90.0)) * hard, 0)
	# it bleeds on its left side, a drop now and then, and more where it stood still
	var h := fposmod(sin(floorf(s / 0.16) * 12.9898) * 43758.5453, 1.0)
	if h > 0.962 - 0.05 * _cut(s):
		_dab(p + ahead(s).orthogonal() * -0.22 + Vector2(fposmod(h * 97.0, 1.0) - 0.5, fposmod(h * 57.0, 1.0) - 0.5) * 0.24, 0.11 + 0.11 * fposmod(h * 31.0, 1.0), 0.9, 1)

## How many of his cuts it had by then, at most 3
func _cut(s: float) -> int:
	return mini(3, bled.filter(func(b: float) -> bool: return b <= s).size())

## Where it stood for a while
func rested(s: float) -> void:
	for i in 14:
		var a := i * 2.4
		var q := Vector2(cos(a), sin(a)) * 0.20 * sqrt(float(i))
		_dab(at(s) + q, 0.34, 0.85, 0)
		if i % 5 == 1:
			_dab(at(s) + q * 0.7 + ahead(s).orthogonal() * -0.25, 0.12 + 0.03 * (i % 3), 0.95, 1)
	tex.update(img)

func _dab(p: Vector2, wide: float, much: float, what: int) -> void:
	var c := (p - CORNER) * FINE
	var r := wide * FINE + 1.0
	for y in range(floori(c.y - r), ceili(c.y + r) + 1):
		for x in range(floori(c.x - r), ceili(c.x + r) + 1):
			if x < 1 or y < 1 or x >= img.get_width() - 1 or y >= img.get_height() - 1:
				continue
			var k := much * smoothstep(r, r * 0.35, Vector2(x + 0.5, y + 0.5).distance_to(c))
			var o := img.get_pixel(x, y)
			o[what] = maxf(o[what], k)
			img.set_pixel(x, y, o)

## How far this is from the trail, and where on it
func near(p: Vector3) -> Array:
	var q := Vector2(p.x, p.z)
	var s := way.get_closest_offset(q)
	return [q.distance_to(at(minf(s, reach))), s]

## The nearest prints are laid out as he goes
func _process(dt: float) -> void:
	wait -= dt
	if wait > 0.0 or not w.player:
		return
	wait = 0.25
	var s: float = near(w.player.global_position)[1]
	var from := maxi(0, floori(s / STEP) - SEEN / 2)
	if from == first and drawn == reach:
		return
	first = from
	for i in SEEN:
		var d := prints[i]
		var n := from + i
		var u := n * STEP + 0.12 * rough.get_noise_1d(n * 31.0)
		d.visible = u < reach and u < long - LOST
		if not d.visible:
			continue
		var on := ahead(u)
		# left and right in turn. It drags the lame one, whose prints are crooked
		var side := 1.0 if n % 2 else -1.0
		var p := at(u) + on.orthogonal() * side * (0.13 + 0.03 * rough.get_noise_1d(n * 17.0))
		d.position = w.at(p.x, p.y)
		d.rotation.y = atan2(-on.x, -on.y) + side * 0.10 + (0.5 * rough.get_noise_1d(n * 7.0) if n % 4 == 1 else 0.0)

## A cloven hoof from above, with the two small marks behind it: pressed into the cold ground, 11 cm long
func _pictures() -> Array[ImageTexture]:
	const N := 160
	var deep := func(x: float, y: float) -> float:
		var p := Vector2(x / N - 0.5, y / N - 0.5) * 0.30
		p += Vector2(rough.get_noise_2d(x * 0.12, y * 0.12), rough.get_noise_2d(x * 0.12 + 70.0, y * 0.12)) * 0.006
		var out := 0.0
		for side: float in [-1.0, 1.0]:
			var q := (p - Vector2(side * 0.0235, -0.012)).rotated(side * -0.09)
			var narrow := lerpf(0.0125, 0.0205, smoothstep(-0.055, 0.02, q.y)) # pointed in front
			out = maxf(out, smoothstep(1.10, 0.78, (q / Vector2(narrow, 0.056)).length()))
			out = maxf(out, 0.7 * smoothstep(1.2, 0.7, ((p - Vector2(side * 0.029, 0.072)) / Vector2(0.008, 0.010)).length()))
		return out
	var dark := Image.create_empty(N, N, false, Image.FORMAT_RGBA8)
	var bumps := Image.create_empty(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var k: float = deep.call(x, y)
			var dx: float = deep.call(x + 2.0, y) - deep.call(x - 2.0, y)
			var dy: float = deep.call(x, y + 2.0) - deep.call(x, y - 2.0)
			var n := Vector3(-dx * 1.4, dy * 1.4, 1.0).normalized()
			var edge := clampf(absf(dx) + absf(dy), 0.0, 1.0)
			dark.set_pixel(x, y, Color(0.030, 0.022, 0.014, maxf(k * 0.86, edge * 0.5)))
			bumps.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, maxf(k, edge)))
	dark.generate_mipmaps()
	bumps.generate_mipmaps()
	return [ImageTexture.create_from_image(dark), ImageTexture.create_from_image(bumps)]
