extends SceneTree
## Checks that no branch to pick up touches a rock, at the start and after hundreds have been burnt and laid again:
##   Godot --headless --path godot -s scripts/branch_check.gd -- shots
## It asks the physics engine, not the code that lays them.
var w: Node3D

func _initialize() -> void:
	_run()

func _touches(b: MeshInstance3D) -> bool:
	var box := b.mesh.get_aabb()
	var shape := BoxShape3D.new()
	shape.size = box.size * b.global_basis.get_scale()
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(b.global_basis.orthonormalized(), b.global_transform * box.get_center())
	for hit: Dictionary in w.get_world_3d().direct_space_state.intersect_shape(q, 32):
		if hit.collider.get_parent() == w.rocks:
			return true
	return false

func _run() -> void:
	w = load("res://scenes/wreck_day.tscn").instantiate()
	root.add_child(w)
	for i in 4:
		await physics_frame
	var wood: Node3D = w.wood
	wood.set_process(false)
	var failures := 0
	for b: MeshInstance3D in wood.lying:
		if _touches(b):
			failures += 1
			print("WRONG at the start one touches a rock at %.1f, %.1f" % [b.position.x, b.position.z])
	var bad := 0
	var laid := 0
	var places := {}
	for i in 400:
		for k in 7:
			wood.lying[(i * 3 + k) % wood.lying.size()].visible = false
		var before: Array = wood.lying.filter(func(b: Node3D) -> bool: return b.visible)
		w.player.rotation.y = i * 0.7 # what is out of his sight changes
		wood._more()
		for b: MeshInstance3D in wood.lying:
			if b.visible and b not in before:
				laid += 1
				places[Vector2i(b.position.x * 2.0, b.position.z * 2.0)] = true
				bad += 1 if _touches(b) else 0
	print("%d laid again in %d places, %d touching a rock" % [laid, places.size(), bad])
	failures += bad + (1 if laid < 300 or places.size() < 15 else 0)
	print("failures: ", failures)
	quit(1 if failures else 0)
