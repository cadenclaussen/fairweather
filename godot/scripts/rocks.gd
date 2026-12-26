extends Node3D
## The scans have different origins, some at the foot and others halfway up.
## Place by exposed height and footprint so small stones don't disappear underground.

const MODEL := "res://assets/models/%s/%s.gltf"
var world: Node3D
var kinds: Array
var hulls := {}
var detail := RandomNumberGenerator.new()

func _init(w: Node3D) -> void:
	world = w
	detail.seed = 931
	for id in ["rock_moss_set_01", "rock_moss_set_02"]:
		kinds.append_array(w.meshes(MODEL % [id, id]))
	for m: Mesh in kinds:
		w.whiten_mesh(m)

func by_fire() -> void:
	var boulder: Mesh = world.whiten_mesh(world.meshes(MODEL % ["boulder_01", "boulder_01"])[0])
	_stone(boulder, Vector2(12.4, 3.2), 0.8, 1.4)
	_stone(kinds[3], Vector2(11.35, 3.6), 1.2, 0.54)
	_stone(kinds[1], Vector2(13.3, 2.6), -0.4, 0.45)
	_stone(kinds[6], Vector2(12.0, 4.35), 2.5, 0.26)

func cluster(mesh: Mesh, p: Vector2, yaw: float, size: float) -> void:
	var width := _stone(mesh, p, yaw, size)
	if width < 1.1 or detail.randf() < 0.35:
		return
	# Fragments trail off to one side of the parent, getting smaller outwards.
	var direction := detail.randf() * TAU
	for i in detail.randi_range(1, 3):
		var chip: Mesh = kinds[detail.randi() % kinds.size()]
		var offset := Vector2.from_angle(direction + detail.randf_range(-0.55, 0.55))
		var diameter := width * detail.randf_range(0.34, 0.55) / (1.0 + i * 0.5)
		_stone(chip, p + offset * width * (0.52 + i * 0.19), yaw + detail.randf_range(-0.8, 0.8), diameter / _width(chip))

func _width(mesh: Mesh) -> float:
	var extent := mesh.get_aabb().size
	return maxf(extent.x, extent.z)

func _stone(mesh: Mesh, p: Vector2, yaw: float, size: float) -> float:
	var width := _width(mesh) * size
	var d := width * 0.4
	var slope := Vector3(world.height(p.x - d, p.y) - world.height(p.x + d, p.y),
		2.0 * d, world.height(p.x, p.y - d) - world.height(p.x, p.y + d)).normalized()
	var orientation := Basis(Quaternion(Vector3.UP, slope)) * Basis(Vector3.UP, yaw)
	orientation *= Basis(Vector3.RIGHT, detail.randf_range(-0.14, 0.14))
	var bounds := mesh.get_aabb()
	var foot := bounds.get_center()
	foot.y = bounds.position.y + bounds.size.y * detail.randf_range(0.25, 0.42)
	var body := StaticBody3D.new()
	body.transform = Transform3D(orientation, world.at(p.x, p.y) - orientation * (foot * size))
	var visible_rock := MeshInstance3D.new()
	visible_rock.mesh = mesh
	visible_rock.lod_bias = 0.55 if width < 1.0 else 0.85
	visible_rock.scale = Vector3.ONE * size
	visible_rock.visibility_range_end = clampf(width * 140.0, 65.0, 220.0)
	body.add_child(visible_rock)
	# Bake one simplified hull per scan. Both children inherit the full tilt and yaw.
	if not hulls.has(mesh):
		hulls[mesh] = mesh.create_convex_shape(true, true)
	var collision := CollisionShape3D.new()
	collision.shape = hulls[mesh]
	collision.scale = visible_rock.scale
	body.add_child(collision)
	add_child(body)
	return width
