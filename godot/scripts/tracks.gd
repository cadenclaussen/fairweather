extends Node
## The footprints Wren leaves in fresh snow (docs/exploring.md). Every print stays for good, so he can follow his own trail home.
## The ground is cut into squares of SQUARE metres. The squares round him are drawn as pictures, one layer each, which
## shaders/tracks.gdshaderinc reads. When he walks on, a layer is given to a new square, and its old prints are drawn into it again.

const SQUARE := 5.0 # the same three numbers as in the shader
const ROUND := 16
const PIXELS := 256
const STRIDE := 0.70 # metres from one foot to the other, walking
const RUNS := 1.05
const HIP := 0.105 # how far each foot is from the middle
const LONG := 0.31 # the boot
const WIDE := 0.115

var w: Node3D
var prints := {} # square: [[x, z, the way it points, how deep], ...]
var layers := {} # layer number: the square drawn in it
var waiting: Array[Vector2i] = []
var pictures := Texture2DArray.new()
var blank: Image
var middle := Vector2i(1 << 20, 0)
var left := false
var gone := 0.0
var was := Vector2.INF
var rough := FastNoiseLite.new()

func _init(world: Node3D) -> void:
	w = world
	rough.seed = 9
	rough.frequency = 0.09
	blank = Image.create_empty(PIXELS, PIXELS, true, Image.FORMAT_R8)
	blank.fill(Color(0.5, 0.5, 0.5))
	var all: Array[Image] = []
	for i in ROUND * ROUND:
		all.append(blank)
	pictures.create_from_images(all)
	for m: ShaderMaterial in _snows():
		m.set_shader_parameter("tracks_t", pictures)

## The snow he can leave prints in: the land, and what is blown up against the cabin
func _snows() -> Array:
	return [w.ground_mat] + ([w.laid[true]] if w.laid.has(true) else []) + ([w.spring.mat] if w.spring else [])

func _process(_dt: float) -> void:
	var p: CharacterBody3D = w.player
	if not p:
		return
	var at := Vector2(p.position.x, p.position.z)
	_look_round(at)
	_draw_waiting()
	if was == Vector2.INF or at.distance_to(was) > 3.0: # he was put somewhere else
		was = at
		return
	var moved := at - was
	was = at
	if not p.is_on_floor() or moved.length() < 0.0005 or p.position.y - w.height(at.x, at.y) > 0.6: # not through the bridge or the tower's floor
		return
	gone += moved.length()
	var fast := Vector2(p.velocity.x, p.velocity.z).length()
	if gone < lerpf(STRIDE, RUNS, smoothstep(2.0, 4.0, fast)) * (0.8 if p.crouched else 1.0):
		return
	gone = 0.0
	left = not left
	var way := moved.normalized()
	step(at + Vector2(way.y, -way.x) * (HIP if left else -HIP), way.angle(), 1.0 if fast > 3.0 else 0.85)

## A print here. Not on the ice, by the fire, or where the snow has slid off.
func step(at: Vector2, angle: float, deep: float) -> void:
	if w.height(at.x, at.y) < 0.15 or at.distance_to(w.FIRE) < 2.4 or w._slope(at.x, at.y) > 0.95:
		return
	var mark := [at.x, at.y, angle + randf_range(-0.09, 0.09), deep * randf_range(0.88, 1.0)]
	# a print on the edge belongs to both squares
	for q in _squares(at):
		if not prints.has(q):
			prints[q] = []
		prints[q].append(mark)
		if layers.get(_layer(q)) == q and not waiting.has(q):
			waiting.push_front(q)

func _squares(at: Vector2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var q := Vector2i(((at + c * LONG) / SQUARE).floor())
		if not out.has(q):
			out.append(q)
	return out

func _layer(q: Vector2i) -> int:
	return posmod(q.x, ROUND) + posmod(q.y, ROUND) * ROUND

func _look_round(at: Vector2) -> void:
	var here := Vector2i((at / SQUARE).floor())
	if here == middle:
		return
	middle = here
	for m: ShaderMaterial in _snows():
		m.set_shader_parameter("tracks_at", Vector2(here))
	for j in range(-ROUND / 2 + 1, ROUND / 2):
		for i in range(-ROUND / 2 + 1, ROUND / 2):
			var q := here + Vector2i(i, j)
			var old: Variant = layers.get(_layer(q))
			if old != q:
				layers[_layer(q)] = q
				if prints.has(q) or old != null and prints.has(old):
					waiting.append(q)

## One picture a frame, so that nothing ever stutters
func _draw_waiting() -> void:
	while not waiting.is_empty():
		var q: Vector2i = waiting.pop_front()
		if layers.get(_layer(q)) == q:
			pictures.update_layer(_drawn(q), _layer(q))
			return

func _drawn(q: Vector2i) -> Image:
	if not prints.has(q):
		return blank
	var data := PackedByteArray()
	data.resize(PIXELS * PIXELS)
	data.fill(128)
	for p: Array in prints[q]:
		_press(data, q, p)
	var i := Image.create_from_data(PIXELS, PIXELS, false, Image.FORMAT_R8, data)
	i.generate_mipmaps()
	return i

## One boot pressed in: a sole narrow in the middle, deepest at the heel and toe, with snow pushed up round it
func _press(data: PackedByteArray, q: Vector2i, p: Array) -> void:
	var scale := (PIXELS - 4.0) / SQUARE
	var mid := (Vector2(p[0], p[1]) - Vector2(q) * SQUARE) * scale + Vector2(2, 2)
	var way := Vector2.from_angle(p[2])
	var reach := int(LONG * scale)
	for y in range(maxi(0, int(mid.y) - reach), mini(PIXELS, int(mid.y) + reach + 1)):
		for x in range(maxi(0, int(mid.x) - reach), mini(PIXELS, int(mid.x) + reach + 1)):
			var d := (Vector2(x + 0.5, y + 0.5) - mid) / scale
			var along := d.dot(way) / (LONG * 0.5)
			var across := d.dot(Vector2(-way.y, way.x)) / (WIDE * 0.5)
			var waist := 1.0 - 0.22 * exp(-pow((along + 0.15) * 3.2, 2.0)) + 0.10 * smoothstep(0.0, 0.6, along)
			var edge := Vector2(along, across / waist).length() if absf(along) > 0.72 else maxf(absf(along), absf(across) / waist)
			edge += rough.get_noise_2d(x + q.x * PIXELS, y + q.y * PIXELS) * 0.16
			if edge > 1.75:
				continue
			var down: float = p[3] * (0.88 + 0.12 * absf(along)) * (1.0 - smoothstep(0.80, 1.14, edge))
			var up: float = 0.36 * smoothstep(1.0, 1.22, edge) * (1.0 - smoothstep(1.22, 1.75, edge))
			var k := y * PIXELS + x
			if down > 0.02:
				data[k] = mini(data[k], int(128.0 - 118.0 * down))
			elif data[k] >= 128:
				data[k] = maxi(data[k], int(128.0 + 90.0 * up))

## For the saved game
func keep() -> Dictionary:
	return prints

func restore(old: Dictionary) -> void:
	prints = old
	for q: Vector2i in layers.values():
		if prints.has(q) and not waiting.has(q):
			waiting.append(q)
