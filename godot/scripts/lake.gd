extends Node3D
## The frozen lake (docs/survival.md, "Dangers"). `thin()` says how thin the ice is at a place, from 0 (white, holds
## anything) to 1 (clear, over the deep middle and where the river runs in). The shader draws the same numbers, so what
## the player sees is what holds him. `strain` grows on clear ice, quickly when he runs, and at 1 it breaks: `broke`.

signal broke
const TOP := 0.02 # how high the ice is
const FROM := Vector2(-460, -900) # the part of the lake that thin() knows, in metres
const SIZE := Vector2(800, 690)
const CELL := 2.5
const WHITE := 0.30 # up to here it holds
const CLEAR := 0.80 # from here on it is as weak as it gets
const RATES := [0.05, 0.07, 0.13, 0.42, 0.12] # strain a second on the clearest ice: standing, crouching, walking, running, sliding
const GAP := 11.0 # metres of dark ice he slides over, if there is white ice behind it
const LAND := 4.0 # and so much of that
const PLATE := 58.0 # how big the white plates are in the evening, in metres, and how wide the widest cracks between them
const CRACK := 6.0
const EASES := 0.22 # and how fast it goes again on white ice
const SOUNDS := [0.16, 0.42, 0.66, 0.84] # groans at the first, cracks at the others
# always white: the way in the west (docs/map/index.html), and the lookouts' way, which their flags mark (places.gd)
const WEST := [Vector2(-188, -240), Vector2(-216, -404), Vector2(-185, -530), Vector2(-144, -640), Vector2(60, -776), Vector2(232, -786)]
const EAST := [Vector2(-60, -225), Vector2(-52, -256), Vector2(144, -404), Vector2(228, -600), Vector2(256, -780)]
var world: Node3D
var mat := ShaderMaterial.new()
var map := PackedFloat32Array()
var wide := int(SIZE.x / CELL)
var strain := 0.0
var on := false # the player can fall through: only once the story has sent him out here
var softer := false
var reached := 0 # how many of SOUNDS
var next_groan := 0.0

func _init(w: Node3D) -> void:
	world = w

func _ready() -> void:
	var n := FastNoiseLite.new()
	n.seed = 21
	n.frequency = 0.012
	n.fractal_octaves = 3
	var deep := int(SIZE.y / CELL)
	map.resize(wide * deep)
	for j in deep:
		for i in wide:
			var x := FROM.x + (i + 0.5) * CELL
			var z := FROM.y + (j + 0.5) * CELL
			var q := n.get_noise_2d(x, z)
			var middle := 1.25 - Vector2(x / 1.15, z + 530.0).length() / 144.0
			var river := 1.30 - Vector2(x + 350.0, z + 544.0).length() / 124.0
			var t := clampf(maxf(maxf(middle, river) + q * 0.55, smoothstep(0.10, 0.42, q) * 0.85), 0.0, 1.0)
			# ragged, so that it does not look like a road
			map[j * wide + i] = t * smoothstep(11.0, 30.0, _from_way(Vector2(x, z)) + n.get_noise_2d(x * 2.3 + 500.0, z * 2.3) * 26.0) if t > 0.0 else 0.0
	var pm := PlaneMesh.new()
	pm.size = Vector2(2400, 2080)
	var ice := MeshInstance3D.new()
	ice.mesh = pm
	ice.position = Vector3(0, TOP, -600)
	mat.shader = load("res://shaders/ice.gdshader")
	mat.set_shader_parameter("noise_t", world.noise_tex)
	_show()
	mat.set_shader_parameter("thin_from", FROM)
	mat.set_shader_parameter("thin_size", Vector2(wide, deep) * CELL)
	ice.material_override = mat
	add_child(ice)
	# he walks on it. Only the lake itself: the gorges are walled off, and their water is too fast to freeze.
	var box := BoxShape3D.new()
	box.size = Vector3(SIZE.x, 4, SIZE.y)
	var c := CollisionShape3D.new()
	c.shape = box
	var body := StaticBody3D.new()
	body.position = Vector3(FROM.x + SIZE.x / 2.0, TOP - 2.0, FROM.y + SIZE.y / 2.0)
	body.add_child(c)
	add_child(body)

func _show() -> void:
	mat.set_shader_parameter("thin_t", ImageTexture.create_from_image(Image.create_from_data(wide, map.size() / wide, false, Image.FORMAT_RF, map.to_byte_array())))

## After a day of sun, on the way back (docs/story.md): only the lookouts' way is still white all along. Everywhere else the
## ice has broken up into wide white plates, with dark cracks between them. No crack is wider than he can cross on foot, and he
## slides straight over them: small dark patches everywhere, and one very long one, were only annoying (the user, 2026-12-25).
func soften() -> void:
	if softer:
		return
	softer = true
	var n := FastNoiseLite.new()
	n.seed = 9
	n.frequency = 0.02
	for j in map.size() / wide:
		for i in wide:
			var p := FROM + Vector2(i + 0.5, j + 0.5) * CELL
			var h: float = world.height(p.x, p.y)
			if h >= TOP:
				continue
			# how far it is to the nearest edge of its plate, in metres, along ragged lines
			var q := p + Vector2(n.get_noise_2d(p.x * 2.2, p.y * 2.2), n.get_noise_2d(p.x * 2.2 + 900.0, p.y * 2.2)) * 6.0
			var edge := _from_crack(q)
			var half := lerpf(1.0, CRACK * 0.5, clampf(0.5 + n.get_noise_2d(p.x + 300.0, p.y) * 1.4, 0.0, 1.0))
			var worn := 0.74 * (1.0 - smoothstep(half * 0.55, half + 1.6, edge))
			worn *= smoothstep(16.0, 44.0, _from_way(p, [EAST])) * smoothstep(-1.0, -5.0, h)
			var k := j * wide + i
			map[k] = lerpf(map[k], worn, smoothstep(-300.0, -250.0, p.x)) # where the river runs in it stays as it was
	_show()

## The middle of the plate in this square of a grid
func _plate(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5) + 0.36 * Vector2(sin(c.x * 127.1 + c.y * 311.7), sin(c.x * 269.5 + c.y * 183.3))) * PLATE

## How far this is from the line where two plates meet, in metres
func _from_crack(p: Vector2) -> float:
	var c := Vector2i((p / PLATE).floor())
	var near: Array[Vector2] = []
	var mine := Vector2.INF
	for j in range(-1, 2):
		for i in range(-1, 2):
			var at := _plate(c + Vector2i(i, j))
			near.append(at)
			if at.distance_squared_to(p) < mine.distance_squared_to(p):
				mine = at
	var out := INF
	for at in near:
		if at != mine:
			out = minf(out, ((at + mine) * 0.5 - p).dot((at - mine).normalized()))
	return out

## How far this is from the nearer of the two safe ways, in metres
func _from_way(p: Vector2, ways := [WEST, EAST]) -> float:
	var out := INF
	for way: Array in ways:
		for i in way.size() - 1:
			out = minf(out, p.distance_to(Geometry2D.get_closest_point_to_segment(p, way[i], way[i + 1])))
	return out

## How thin the ice is here, from 0 to 1
func thin(x: float, z: float) -> float:
	var u := clampf((x - FROM.x) / CELL - 0.5, 0.0, wide - 1.001)
	var v := clampf((z - FROM.y) / CELL - 0.5, 0.0, map.size() / wide - 1.001)
	var i := int(u)
	var j := int(v)
	var k := j * wide + i
	return lerpf(lerpf(map[k], map[k + 1], u - i), lerpf(map[k + wide], map[k + wide + 1], u - i), v - j)

## Whether this is out on the ice, and not on the shore
func is_ice(p: Vector3) -> bool:
	return p.y < TOP + 0.25 and world.height(p.x, p.z) < TOP and Rect2(FROM, SIZE).has_point(Vector2(p.x, p.z))

## How many metres of ice this way he can slide over, up to `most`: white ice, and dark cracks in it no wider than GAP
func white_ahead(p: Vector3, way: Vector3, most: float) -> float:
	if not on or not is_ice(p):
		return 0.0
	var far := 0.0
	var good := 0.0 # the end of the last white ice
	var from := -1.0 # where the crack began that he is looking over
	while far < most + GAP + LAND:
		var x := p.x + way.x * far
		var z := p.z + way.z * far
		if world.height(x, z) > TOP:
			break
		if thin(x, z) > WHITE:
			if from < 0.0: # it begins here
				from = far
			if far - from > GAP:
				break
		elif from < 0.0:
			good = far + 1.0
		elif thin(x + way.x * LAND, z + way.z * LAND) <= WHITE and world.height(x + way.x * LAND, z + way.z * LAND) < TOP:
			good = far + 1.0 # behind a crack, with enough of it to land on
			from = -1.0
		if good >= most:
			break
		far += 1.0
	return minf(good, most)

## The nearest place to here where the ice is white, a little way in
func white_near(p: Vector3) -> Vector3:
	for r in range(2, 200, 2):
		for i in 24:
			var a := i * TAU / 24.0
			var x := p.x + cos(a) * r
			var z := p.z + sin(a) * r
			if thin(x, z) < WHITE - 0.06 and world.height(x, z) < -1.0:
				return Vector3(x, TOP + 0.03, z)
	return p

## The cracks round his feet, from 0 to 1, and the hole they end in
func crack(at: Vector3, much: float) -> void:
	mat.set_shader_parameter("crack_at", Vector3(at.x, at.z, much))

func hole(at: Vector3, there := true) -> void:
	mat.set_shader_parameter("hole_at", Vector3(at.x, at.z, 1.0 if there else 0.0))

func _process(dt: float) -> void:
	var p: CharacterBody3D = world.player
	if not on or not p:
		return
	var soft := smoothstep(WHITE, CLEAR, thin(p.position.x, p.position.z)) if is_ice(p.position) else 0.0
	if soft <= 0.0:
		strain = maxf(0.0, strain - EASES * dt)
	elif not p.held:
		var speed := Vector2(p.velocity.x, p.velocity.z).length()
		var how := 4 if p.sliding else 3 if speed > 2.4 or p.rolling > 0.0 else 1 if p.crouched else 2 if speed > 0.4 else 0
		strain += soft * float(RATES[how]) * dt
	while reached > 0 and strain < SOUNDS[reached - 1] - 0.12:
		reached -= 1
	if reached < SOUNDS.size() and strain > SOUNDS[reached]:
		world.sound.play("groan" if reached == 0 else "ice_crack", p.position, reached * 1.5)
		reached += 1
		next_groan = randf_range(2.0, 3.5)
	next_groan -= dt
	if soft > 0.0 and strain > SOUNDS[0] and next_groan < 0.0:
		next_groan = randf_range(2.5, 4.5)
		world.sound.play("groan", p.position + Vector3(randf_range(-20, 20), 0, randf_range(-20, 20)))
	if strain > 0.0 or reached > 0:
		crack(p.position, smoothstep(SOUNDS[1], 1.0, strain))
	if strain >= 1.0:
		strain = 0.0
		reached = 0
		broke.emit()
