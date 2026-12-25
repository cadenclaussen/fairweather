extends Node3D
## What Wren holds in his hand in the scenes of day_one.gd: the last ration bar, half of it, and the photo of Ines.
## Also the bar lying in the cabin, and the half that Tomas holds. snare.gd adds what he holds on Day 2.

enum {WHOLE, HALF, PHOTO}
const LIES := Vector3(1.12, 0.722, 0.56) # on the cabin floor, under the lamp
const LONG := 0.125
const WIDE := 0.042
const HIGH := 0.019
const UP := Vector3(0.05, -0.105, -0.36) # where the hand is held, seen from the eyes
const DOWN := Vector3(0.10, -0.48, -0.30)
const OUT := Vector3(-0.01, -0.12, -0.55)
const CARRY := Vector3(0.27, -0.02, -0.66) # with something heavy hanging from it, while he walks
const DO := Vector3(-0.06, -0.24, -0.62) # reaching down to what he kneels at
const HIP := Vector3(0.52, -0.72, -0.42)
const THUMB := [-0.10, 0.30, 0.40] # how far each joint of the thumb closes over the bar
const MOUTH := Vector3(0.0, -0.17, -0.17)

var world: Node3D
var bar: Node3D # the one to find
var hand := Node3D.new()
var arms: Node3D
var held: Array[Node3D] = []
var his: Node3D
var fist := Transform3D.IDENTITY # where something lies in his closed hand
var eaten := 25.0 # seconds before Tomas has finished his
var clock := 0.0
var at := DOWN
var foil := StandardMaterial3D.new()
var oats := StandardMaterial3D.new()

func _init(w: Node3D) -> void:
	world = w

func _ready() -> void:
	hand.visible = false
	foil.albedo_color = Color(0.62, 0.60, 0.50)
	foil.metallic = 0.55
	foil.roughness = 0.42
	foil.cull_mode = BaseMaterial3D.CULL_DISABLED
	foil.normal_enabled = true
	foil.normal_scale = 0.6
	foil.normal_texture = load("res://assets/textures/rock_face_03/rock_face_03_nor_gl.jpg") # its cracks look like creased foil
	foil.uv1_triplanar = true
	foil.uv1_scale = Vector3.ONE * 9.0
	oats.albedo_color = Color(0.50, 0.36, 0.20)
	oats.normal_enabled = true
	oats.normal_scale = 1.6
	oats.normal_texture = foil.normal_texture
	oats.roughness = 0.95
	oats.uv1_triplanar = true
	oats.uv1_scale = Vector3.ONE * 14.0
	bar = _bar(WHOLE)
	world.wreck.heli.add_child(bar)
	bar.position = LIES
	bar.rotation = Vector3(0.0, 0.5, 0.0)

## A bar in its wrapper, or half of one with the broken end showing. X is along it.
func _bar(which: int) -> Node3D:
	var out := Node3D.new()
	var end := LONG / 2.0 if which == WHOLE else 0.0
	out.add_child(_tube(foil, 40, func(t: float, a: float) -> Vector3:
		var x := lerpf(-LONG / 2.0, end, t)
		if which == HALF and t == 1.0:
			x += sin(a * 5.0) * 0.0025 + sin(a * 11.0 + 1.0) * 0.0015 # torn
		var tip := LONG / 2.0 - absf(x) if which == WHOLE or x < 0.0 else 1.0
		var full := smoothstep(0.008, 0.020, tip) # flat where it is sealed
		var p := _round(a, lerpf(WIDE + 0.006, WIDE, full), lerpf(0.0012, HIGH, full))
		return Vector3(x, p.y + sin(x * 900.0) * 0.0005 * (1.0 - full), p.x)))
	if which == HALF:
		out.add_child(_tube(oats, 14, func(t: float, a: float) -> Vector3:
			var x := lerpf(-0.012, 0.013, minf(t / 0.7, 1.0))
			var p := _round(a, WIDE - 0.004, HIGH - 0.003) * (1.0 - smoothstep(0.7, 1.0, t))
			var rough := sin(a * 7.0 + t * 19.0) * sin(a * 3.0 - t * 31.0)
			return Vector3(x + rough * 0.0022 * smoothstep(0.4, 0.7, t), p.y, p.x) + Vector3(0, p.y, p.x) * rough * 0.05))
	else:
		var words := Label3D.new()
		words.text = "RATION BAR\nOATS & HONEY"
		words.font_size = 48
		words.outline_size = 0
		words.pixel_size = 0.00016
		words.modulate = Color(0.10, 0.12, 0.10)
		words.shaded = true
		words.position.y = HIGH / 2.0 + 0.0008
		words.rotation.x = -PI / 2.0
		out.add_child(words)
	return out

## A rectangle with round corners
func _round(a: float, wide: float, high: float) -> Vector2:
	var c := cos(a)
	var s := sin(a)
	return Vector2(signf(c) * pow(absf(c), 0.45) * wide, signf(s) * pow(absf(s), 0.45) * high) * 0.5

func _tube(m: Material, rings: int, point: Callable) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 32
	for i in rings + 1:
		for k in sides + 1:
			st.set_smooth_group(0)
			st.set_uv(Vector2(i / float(rings), k / float(sides)))
			st.add_vertex(point.call(i / float(rings), k * TAU / sides))
	for i in rings:
		for k in sides:
			var n := i * (sides + 1) + k
			for j: int in [n, n + 1, n + sides + 1, n + 1, n + sides + 2, n + sides + 1]:
				st.add_index(j)
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	return mi

## His right hand, closed round the bar as if it were a handle: the end to eat stands up out of his fist
func _make_hand() -> void:
	world.player.cam.add_child(hand)
	arms = preload("res://scripts/arms.gd").new()
	hand.add_child(arms)
	var wrist := Vector3(0.085, -0.035, 0.030)
	var elbow := Vector3(0.24, -0.27, 0.26)
	var fingers := Vector3(-1.0, 0.42, -0.42).normalized()
	var palm := Vector3(-0.35, 0.15, 1.0)
	palm = (palm - fingers * palm.dot(fingers)).normalized()
	arms._arm(".L", -1.0, Vector3(-0.3, -1.4, 0.9), Vector3(-0.3, -1.6, 0.6), Vector3.FORWARD, Vector3.UP) # out of sight
	arms.sleeve(wrist + (elbow - wrist).normalized() * -0.028, elbow)
	arms._arm(".R", 1.0, elbow + Vector3(0.05, -0.08, 0.08), wrist, fingers, -palm)
	arms.grip(".R", 1.0, fingers, palm, 1.4, THUMB)
	# the light that comes back off his coat and the ground: without it the hand is only a black shape before the fire
	var fill := OmniLight3D.new()
	fill.light_color = Color(1.0, 0.72, 0.48)
	fill.light_energy = 0.16
	fill.omni_range = 0.6
	fill.light_specular = 0.2
	fill.position = Vector3(-0.10, 0.16, 0.26)
	hand.add_child(fill)
	# along the bar, across the fingers, and out of the palm
	var up := fingers.cross(palm).normalized()
	up = up if up.y > 0.0 else -up
	fist = Transform3D(Basis(up.cross(palm), up, palm), wrist + fingers * 0.088 + palm * 0.026)
	for which in [WHOLE, HALF]:
		var b := _bar(which)
		var turn := Basis(up, palm, up.cross(palm)) * Basis(Vector3.UP, 0.12)
		b.transform = Transform3D(turn, wrist + fingers * 0.088 + palm * 0.026 + up * (0.030 if which == WHOLE else 0.062))
		hand.add_child(b)
		for m: GeometryInstance3D in b.get_children():
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		held.append(b)

	var card := _photo()
	card.transform = Transform3D(Basis(fingers, up, fingers.cross(up)), wrist + fingers * 0.075 + palm * 0.022 + up * 0.072)
	if card.basis.z.dot(palm) < 0.0:
		card.basis = Basis(-fingers, up, (-fingers).cross(up))
	hand.add_child(card)
	held.append(card)

## The photo of Ines, from the back, with what she wrote on it. The picture itself waits until Ines is made.
func _photo() -> Node3D:
	var out := Node3D.new()
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.74, 0.69, 0.58)
	paper.roughness = 0.8
	paper.normal_enabled = true
	paper.normal_scale = 0.12
	paper.normal_texture = foil.normal_texture # soft creases, from being carried in a pocket
	var box := BoxMesh.new()
	box.size = Vector3(0.095, 0.125, 0.0006)
	var sheet := MeshInstance3D.new()
	sheet.mesh = box
	sheet.material_override = paper
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.add_child(sheet)
	var pen := SystemFont.new()
	pen.font_names = PackedStringArray(["Bradley Hand", "Segoe Print", "Ink Free", "cursive"])
	var words := Label3D.new()
	words.font = pen
	words.text = "My second autumn here.\nCome and see it before\nyou get too old\nto climb.\n\nInes"
	words.font_size = 64
	words.outline_size = 0
	words.pixel_size = 0.000115
	words.line_spacing = -6.0
	words.modulate = Color(0.10, 0.12, 0.24)
	words.shaded = true
	words.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	words.position = Vector3(0.0, 0.016, 0.0007)
	words.rotation.z = 0.04
	out.add_child(words)
	return out

## Puts another thing in his hand, to be shown with hold(). Y in it stands up out of his fist, and Z faces him.
func add(thing: Node3D, up := 0.0) -> int:
	if not arms:
		_make_hand()
	thing.transform = Transform3D(fist.basis, fist.origin + fist.basis.y * up)
	hand.add_child(thing)
	for m: Node in thing.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	thing.visible = false
	held.append(thing)
	return held.size() - 1

func _move(to: Vector3, seconds: float) -> void:
	await create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(self, "at", to, seconds).finished

## Brings the hand up with this in it
func hold(which: int, to := UP) -> void:
	if not arms:
		_make_hand()
	for i in held.size():
		held[i].visible = i == which
	hand.visible = true
	_move(to, 1.0)

func lower() -> void:
	await _move(DOWN, 0.8)
	hand.visible = false

## Down to his hip with it
func put_away() -> void:
	await _move(HIP, 0.55)
	hand.visible = false

func reach() -> void:
	await _move(DO, 0.9)

func offer() -> void:
	await get_tree().create_timer(1.0).timeout
	await _move(OUT, 0.9)

## To his mouth, below the view, and back. The second bite finishes it.
func bite() -> void:
	await _move(MOUTH + Vector3.DOWN * 0.12, 0.7)
	_chew()
	var last: bool = held[HALF].scale.x < 1.0
	if not last:
		held[HALF].translate_object_local(Vector3(LONG * -0.19, 0.0, 0.0)) # shorter at the top, still in his fist
		held[HALF].scale.x = 0.62
	await get_tree().create_timer(0.35).timeout
	if last:
		await lower()
	else:
		await _move(UP, 0.7)

func _chew() -> void:
	for i in 3:
		world.sound.later(0.1 + i * 0.42, "chew", Vector3.INF, -2.0 * i)

## One piece off the stick
func nibble(piece: Node3D) -> void:
	await _move(MOUTH + Vector3.DOWN * 0.12, 0.7)
	piece.visible = false
	_chew()
	await get_tree().create_timer(0.35).timeout
	await _move(UP, 0.7)

## Puts the other half of the bar, or something on a stick, in Tomas's right hand
func give(tomas: Node3D, what: Node3D = null) -> void:
	if his:
		his.get_parent().queue_free()
	eaten = 25.0
	if what:
		tomas.take(what)
		his = what
		return
	var grip := BoneAttachment3D.new()
	tomas.skel.add_child(grip)
	grip.bone_name = "wrist.R"
	his = _bar(HALF)
	grip.add_child(his)
	his.global_transform = tomas.global_transform * Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.BACK, PI / 2.0), Vector3(0.030, 0.434, 0.322))

func _process(dt: float) -> void:
	clock += dt
	hand.position = at + Vector3(sin(clock * 0.9) * 0.002, sin(clock * 1.5) * 0.003, 0.0)
	if not his:
		return
	# eaten some time later, while nobody is looking
	eaten -= dt
	var cam: Camera3D = world.player.cam
	if eaten < 0.0 and (his.global_position - cam.global_position).normalized().dot(-cam.global_basis.z) < 0.4:
		his.get_parent().queue_free()
		his = null
		world.tomas.put_down()
