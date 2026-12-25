extends Node3D
## What the player sees of himself in a roll: his arms, legs and boots, and the dark as he tucks his head in.
## The body is parts of Tomas's model, bent into place in code. It is only shown during a roll.
## All places are in the player's own space: feet at zero, forwards is -Z.

const PARTS := {"hands": ["wrist", "finger", "metacarpal"], "jacket": ["upperarm", "lowerarm", "wrist"], "pants": ["upperleg", "lowerleg", "foot"], "boots": []}
const COAT := Color(0.50, 0.60, 0.72) # laid over Tomas's jacket, so that the two do not match
const BOOT_TOP := 0.29
static var cut_out := {} # the parts, made once and shared by all the arms in the game
var skel: Skeleton3D
var bind := {} # bone name -> where it is in the standing model
var bones: Array[String] = []
var legs: Array[MeshInstance3D] = []
var arms: Array[MeshInstance3D] = []
var planted: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO] # where each hand is put down, in the world
var dark := ColorRect.new()

func _ready() -> void:
	var tomas: Node3D = load("res://scripts/tomas.gd").new() # only for its materials
	var body: Node3D = (load("res://assets/characters/tomas/tomas.glb") as PackedScene).instantiate()
	add_child(body)
	skel = body.find_children("*", "Skeleton3D", true, false)[0]
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var part := str(m.name)
		if not PARTS.has(part):
			m.queue_free()
			continue
		if not bind:
			for i in m.skin.get_bind_count():
				bind[String(m.skin.get_bind_name(i))] = m.skin.get_bind_pose(i).affine_inverse()
		if PARTS[part]:
			if not cut_out.has(part):
				cut_out[part] = _only(m, PARTS[part])
			m.mesh = cut_out[part]
		var mat: BaseMaterial3D = tomas._material(part)
		if part == "jacket":
			mat.albedo_color = COAT
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 4.0
		if part in ["hands", "jacket"]:
			arms.append(m)
		else:
			legs.append(m)
	tomas.free()
	for i in skel.get_bone_count():
		bones.append(skel.get_bone_name(i))
	var layer := CanvasLayer.new()
	layer.layer = 0 # under the words
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/tuck.gdshader")
	dark.material = mat
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dark)
	add_child(layer)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	done()

## Keeps only the triangles that hang on the named bones, so that no chest or hips get in front of the eyes
func _only(m: MeshInstance3D, names: Array) -> ArrayMesh:
	var a := m.mesh.surface_get_arrays(0)
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var n: int = a[Mesh.ARRAY_VERTEX].size()
	var each := b.size() / n
	var good: Array[bool] = []
	for i in m.skin.get_bind_count():
		good.append(names.any(func(s: String) -> bool: return String(m.skin.get_bind_name(i)).begins_with(s)))
	var keep := PackedByteArray()
	keep.resize(n)
	for v in n:
		var sum := 0.0
		for k in each:
			if good[b[v * each + k]]:
				sum += w[v * each + k]
		keep[v] = 1 if sum > 0.6 else 0
		if m.name == "pants" and a[Mesh.ARRAY_VERTEX][v].y < BOOT_TOP:
			keep[v] = 0 # tucked into the boots, or they show through
	var from: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var to := PackedInt32Array()
	for t in range(0, from.size(), 3):
		if keep[from[t]] and keep[from[t + 1]] and keep[from[t + 2]]:
			to.append_array([from[t], from[t + 1], from[t + 2]])
	a[Mesh.ARRAY_INDEX] = to
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out

func done() -> void:
	visible = false
	dark.visible = false

## Chooses where the hands go down, `ahead` metres in front of him
func start(ahead: float) -> void:
	var space := get_world_3d().direct_space_state
	for i in 2:
		var p := to_global(Vector3(-0.19 if i == 0 else 0.19, 0.0, -ahead - 0.05 * i))
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.DOWN)
		q.exclude = [get_parent().get_rid()]
		var hit := space.intersect_ray(q)
		planted[i] = hit.position if hit else p

func _ramp(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)

## Bends the body to moment `t` of a roll, from 0 to 1. `eye` is where the eyes are and `pitch` how far the view is tipped up.
## `flow` is which way the picture slides over the screen, and so which way the dark crosses it.
func pose(t: float, eye: Vector3, pitch: float, flow: Vector2, cover: float) -> void:
	visible = true
	dark.visible = absf(cover) < 1.0
	(dark.material as ShaderMaterial).set_shader_parameter("at", cover)
	(dark.material as ShaderMaterial).set_shader_parameter("way", flow)
	var lean := Basis(Vector3.RIGHT, pitch)
	for m in arms:
		m.visible = t < 0.9
	for m in legs:
		m.visible = t > 0.44
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var side := ".L" if i == 0 else ".R"
		# arms: up from below, down on the ground, and held low in front on the way up
		var shoulder := eye + lean * Vector3(s * 0.20, -0.20, 0.04)
		var low := eye + Vector3(s * 0.24, -0.62, -0.20)
		var ground := to_local(planted[i]) + Vector3.UP * 0.035
		var hand := low.lerp(ground, _ramp(0.0, 0.2, t))
		if t > 0.45:
			hand = eye + lean * Vector3(s * 0.27, -0.30 - 0.5 * _ramp(0.62, 0.88, t), -0.42)
		var flat := _ramp(0.05, 0.2, t) if t < 0.45 else 0.35
		var fingers := Vector3(-s * 0.25, -0.5 * (1.0 - flat), -1.0).normalized()
		var back := Vector3(s * (1.0 - flat) * 0.8, 1.0, 0.0).normalized()
		_arm(side, s, shoulder, hand, fingers, back)
		# legs: over the head and down in front of him until the boots land
		var hip := eye + lean * Vector3(s * 0.10, -0.62, -0.08)
		var up := lerpf(1.75, -0.95, _ramp(0.44, 0.88, t + 0.03 * s))
		var foot := hip + Vector3(s * 0.04, sin(up), -cos(up)) * lerpf(0.72, 0.55, _ramp(0.5, 0.88, t))
		foot.y = maxf(foot.y, 0.09)
		_leg(side, hip, foot, lean * Vector3(s * 0.15, 0.6, -0.5))

func _frame(x: Vector3, hint: Vector3) -> Basis:
	var a := x.normalized()
	var c := a.cross(hint).normalized()
	return Basis(a, c.cross(a), c)

## The move that takes a bone from the standing model to its new place
func _move(from: Vector3, x: Vector3, hint: Vector3, to: Vector3, new_x: Vector3, new_hint: Vector3) -> Transform3D:
	var r := _frame(new_x, new_hint) * _frame(x, hint).inverse()
	return Transform3D(r, to - r * from)

## Where the elbow or knee goes, for two bones of these lengths. `pole` is the side it bends to.
func _bend(a: Vector3, c: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
	var d := a.distance_to(c)
	var x := (c - a) / d
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	return a + x * along + (pole - x * pole.dot(x)).normalized() * sqrt(maxf(0.0, l1 * l1 - along * along))

func _place(names: Array, side: String, move: Transform3D) -> void:
	for i in bones.size():
		var n := bones[i]
		if n.ends_with(side) and bind.has(n) and names.any(func(s: String) -> bool: return n.begins_with(s)):
			skel.set_bone_global_pose(i, move * (bind[n] as Transform3D))

func _at(n: String) -> Vector3:
	return (bind[n] as Transform3D).origin

## `s` is 1 for the right arm and -1 for the left. The elbow goes to the side of `pole`, by itself outwards and back.
func _arm(side: String, s: float, a: Vector3, c: Vector3, fingers: Vector3, back: Vector3, pole := Vector3.INF) -> void:
	var a0 := _at("upperarm01" + side)
	var b0 := _at("lowerarm01" + side)
	var c0 := _at("wrist" + side)
	var l1 := a0.distance_to(b0)
	var l2 := b0.distance_to(c0)
	c = a + (c - a).limit_length((l1 + l2) * 0.985)
	if pole == Vector3.INF:
		pole = Vector3(s * 0.9, -0.1, 0.5)
	var b := _bend(a, c, l1, l2, pole)
	var pole0 := Vector3(0, 0, -1)
	var upper := _move(a0, b0 - a0, pole0, a, b - a, pole)
	var lower := _move(b0, c0 - b0, pole0, b, c - b, pole)
	var f0 := _at("finger3-1" + side) - c0
	var back0 := f0.cross(_at("finger2-1" + side) - _at("finger5-1" + side)) * s
	var hand := _move(c0, f0, back0, c, fingers, back)
	# the forearm takes up most of the hand's twist
	var q := (hand.basis * lower.basis.inverse()).get_rotation_quaternion()
	var x := (c - b).normalized()
	var r := Basis(x, wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(x), q.w), -PI, PI) * 0.6) * lower.basis
	_place(["upperarm"], side, upper)
	_place(["lowerarm01"], side, lower)
	_place(["lowerarm02"], side, Transform3D(r, b - r * b0))
	_place(["wrist", "metacarpal", "finger"], side, hand)

func _leg(side: String, a: Vector3, c: Vector3, pole: Vector3) -> void:
	var a0 := _at("upperleg01" + side)
	var b0 := _at("lowerleg01" + side)
	var c0 := _at("foot" + side)
	var l1 := a0.distance_to(b0)
	var l2 := b0.distance_to(c0)
	c = a + (c - a).limit_length((l1 + l2) * 0.985)
	var b := _bend(a, c, l1, l2, pole)
	var pole0 := Vector3(0, 0, 1)
	_place(["upperleg"], side, _move(a0, b0 - a0, pole0, a, b - a, pole))
	_place(["lowerleg", "foot", "toe"], side, _move(b0, c0 - b0, pole0, b, c - b, pole))
