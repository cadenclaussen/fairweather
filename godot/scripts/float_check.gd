extends SceneTree
## Measures how far each part of the wreck is above the ground, without a window:
##   Godot --headless --path godot -s scripts/float_check.gd -- shots
func _initialize() -> void:
	var w: Node3D = (load("res://scenes/wreck_night.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await process_frame
	var wreck: Node = w.get_children().filter(func(c: Node) -> bool: return c.get_script() == load("res://scripts/wreck.gd"))[0]
	for c: MeshInstance3D in wreck.find_children("*", "MeshInstance3D", true, false):
		var low := INF
		var high := -INF
		for v in c.mesh.get_faces():
			var p: Vector3 = c.global_transform * v
			var gap: float = p.y - w.height(p.x, p.z)
			low = minf(low, gap)
			high = maxf(high, gap)
		print("%-14s lowest %.2f m, highest %.2f m above the ground" % [c.name, low, high])
	quit()
