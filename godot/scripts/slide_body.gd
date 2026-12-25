extends "res://scripts/roll_body.gd"
## What the player sees of himself while he slides over the ice (player.gd): both arms out for balance, swinging with each
## push, and his legs and boots if he looks down. The front foot glides and the back one pushes.
## Like roll_body.gd it is in the player's own space: feet at zero, forwards is -Z.

const Hand := preload("res://scripts/hand.gd")
const Sleeve := preload("res://scripts/sleeve.gd")
const ANKLE := 0.115 # how high the ankle is above the ice
var hands: Array[Node3D] = []
var sleeves: Array[Sleeve] = []
var coat := MeshInstance3D.new()
var out := 0.0 # how far the arms are up, from 0 to 1
var clock := 0.0

func _ready() -> void:
	super()
	for m in arms:
		m.queue_free()
	arms.clear()
	for m in legs:
		if m.skin and m.mesh == cut_out.get("pants"):
			m.mesh = _trimmed(m.mesh)
	for i in 2:
		var h := Hand.new(i == 1)
		add_child(h)
		# loosely open, the fingers a little apart
		h.drape([[0.30, 0.30, 0.25], [0.10, 0.20, 0.14], [0.16, 0.26, 0.18], [0.20, 0.32, 0.20], [0.24, 0.36, 0.22]], 0.4)
		h._reach(1, h._at_joint(2, 2) + h.palm * 0.022, 60) # the thumb along the first finger
		var c := Sleeve.new(i)
		add_child(c)
		c.lean = 0.0 # or the cut end of the sleeve comes into view when he looks down
		hands.append(h)
		sleeves.append(c)
		for m: Node in h.find_children("*", "GeometryInstance3D", true, false):
			(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# the front of his coat, over the tops of the legs
	var round_shape := SphereMesh.new()
	round_shape.radius = 1.0
	round_shape.height = 2.0
	coat.mesh = round_shape
	coat.material_override = sleeves[0].material_override
	coat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(coat)

## The trousers are cut off at the hips. The rags that are left between the legs would be seen from above.
func _trimmed(from: ArrayMesh) -> ArrayMesh:
	var a := from.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var top := _at("upperleg01.L").y - 0.07
	var all: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for t in range(0, all.size(), 3):
		var rag := false
		for k in 3:
			var p := v[all[t + k]]
			rag = rag or (p.y > top - 0.10 and absf(p.x) < 0.035) or p.y > top + 0.05
		if not rag:
			kept.append_array([all[t], all[t + 1], all[t + 2]])
	a[Mesh.ARRAY_INDEX] = kept
	var out_mesh := ArrayMesh.new()
	out_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out_mesh

## `stride` counts the pushes: each begins at a whole number, first off one foot and then off the other. `strong` is how hard
## he pushes, from 0 (only gliding) to 1, and `lean` how far he leans into a turn.
func glide(dt: float, eye: Vector3, stride: float, strong: float, lean: float, with_arms: bool, gone: bool) -> void:
	clock += dt
	out = move_toward(out, 0.0 if gone else 1.0, dt * (3.2 if gone else 2.4))
	visible = out > 0.0
	dark.visible = false
	if not visible:
		return
	var up := smoothstep(0.0, 1.0, out)
	var t := fposmod(stride, 1.0)
	var pushes := int(floorf(stride)) % 2 # 0: the right foot
	var push := sin(PI * smoothstep(0.0, 0.55, t)) * strong
	coat.transform = Transform3D(Basis(Vector3.RIGHT, -0.25) * Basis.from_scale(Vector3(0.235, 0.40, 0.19)), Vector3(0, eye.y - 0.70, 0.29))
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var mine := i != pushes # the arm opposite the pushing foot swings forward
		var swing := push * (1.0 if mine else -1.0)
		var sway := Vector3(sin(clock * 1.9 + i * 2.0) * 0.010, sin(clock * 2.6 + i) * 0.012 + s * lean * 0.10, 0.0)
		var wrist := Vector3(s * (0.41 - 0.03 * swing), -0.235 + 0.03 * swing, -0.47 - 0.07 * swing) + sway
		wrist = Vector3(s * 0.36, -0.78, -0.16).lerp(wrist, up)
		var h := hands[i]
		h.visible = with_arms
		sleeves[i].visible = with_arms
		if with_arms:
			# palms down, the hands turned a little outwards
			var fingers := Vector3(s * (0.40 - 0.15 * swing), 0.34 + 0.08 * swing, -1.0).normalized()
			var palm := Vector3(s * 0.15, -1.0, 0.0).normalized()
			var z := -fingers
			var x := -palm if i == 1 else palm
			x = (x - z * x.dot(z)).normalized()
			h.transform = Transform3D(Basis(x, z.cross(x), z), eye + wrist)
			sleeves[i].follow(h, eye + Vector3(s * 0.22, -0.30, 0.24), Vector3(s * 0.8, -0.75, 0.2))
		# the legs
		var side := ".L" if i == 0 else ".R"
		var hip := Vector3(s * 0.11, eye.y - 0.78, 0.34) # behind him: he leans forward, and its cut end is never seen
		var foot := Vector3(s * 0.12, ANKLE, -0.16)
		var yaw := -s * 0.10
		if i == (1 if pushes == 0 else 0): # out and back, off the ice, and forward again
			var back := smoothstep(0.0, 0.45, t) * (1.0 - smoothstep(0.55, 0.98, t)) * strong
			var lift := sin(PI * smoothstep(0.42, 0.98, t)) * strong
			foot += Vector3(s * 0.20, 0.0, 0.62) * back + Vector3.UP * 0.10 * lift
			foot.z += 0.16 * (1.0 - back) * (1.0 - smoothstep(0.55, 0.98, t))
			yaw -= s * 0.55 * back
		else:
			foot.z -= 0.10 * push
			foot.z += 0.16 * smoothstep(0.6, 1.0, t) # and next time it is this one's turn
		_stand(side, s, hip, foot, yaw)

## Both leg bones reach for the ankle, and the boot stays flat
func _stand(side: String, s: float, a: Vector3, c: Vector3, yaw: float) -> void:
	var a0 := _at("upperleg01" + side)
	var b0 := _at("lowerleg01" + side)
	var c0 := _at("foot" + side)
	var l1 := a0.distance_to(b0)
	var l2 := b0.distance_to(c0)
	c = a + (c - a).limit_length((l1 + l2) * 0.985)
	var pole := Vector3(s * 0.12, 0.2, -1.0)
	var b := _bend(a, c, l1, l2, pole)
	var pole0 := Vector3(0, 0, 1)
	_place(["upperleg"], side, _move(a0, b0 - a0, pole0, a, b - a, pole))
	_place(["lowerleg"], side, _move(b0, c0 - b0, pole0, b, c - b, pole))
	var turn := Basis(Vector3.UP, PI + yaw)
	_place(["foot", "toe"], side, Transform3D(turn, c - turn * c0))
