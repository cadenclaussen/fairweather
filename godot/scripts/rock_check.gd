extends SceneTree
## Godot --headless --path godot --fixed-fps 60 -s scripts/rock_check.gd -- shots

func _initialize() -> void:
	_run()

func _run() -> void:
	var world: Node3D = load("res://scenes/wreck_day.tscn").instantiate()
	root.add_child(world)
	await physics_frame
	var player: CharacterBody3D = world.player
	player.set_physics_process(false)
	await physics_frame
	var failures := 0
	var meadow := 0
	for body: StaticBody3D in world.rocks.get_children():
		var rock: MeshInstance3D = body.get_child(0)
		var buried := false
		var exposed := false
		for vertex: Vector3 in rock.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var point := rock.to_global(vertex)
			var height: float = point.y - world.height(point.x, point.z)
			buried = buried or height < 0.0
			exposed = exposed or height > 0.04
			if buried and exposed:
				break
		if not buried or not exposed:
			push_error("Floating or buried rock at %s" % body.position)
			failures += 1
		var shape: CollisionShape3D = body.get_child(1)
		if not rock.global_transform.is_equal_approx(shape.global_transform) or not shape.shape is ConvexPolygonShape3D:
			push_error("Misaligned rock at %s" % body.position)
			failures += 1
		if Vector2(body.position.x, body.position.z).distance_to(world.MEADOW) < 100:
			meadow += 1
	if meadow == 0:
		push_error("No meadow boulders")
		failures += 1
	# Sweep the actual player capsule into the exposed east face, clear of the ground.
	player.position = world.at(15.0, 3.2, 0.2)
	var hit := player.move_and_collide(Vector3.LEFT * 5.0)
	if not hit or hit.get_collider() != world.rocks.get_child(0) or player.position.x < 12.4:
		push_error("Player did not stop at the fireside boulder")
		failures += 1
	print(world.rocks.get_child_count(), " stones, ", meadow, " in the meadow, failures: ", failures)
	quit(int(failures > 0))
