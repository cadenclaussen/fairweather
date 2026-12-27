extends SceneTree
## Writes the valley's ground round the dead grove into tools/grove/land.json, for make.py. Run it again if the valley changes there:
##   Godot --headless --path godot -s tools/grove/land.gd -- shots
func _initialize() -> void:
	_go()
func _go() -> void:
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await process_frame
	var out := {}
	for q: Array in [["soil", w.bare[1]], ["snow", w.snowed[1]]]:
		var rows := []
		for z in range(-636, -579, 4):
			var r := []
			for x in range(-636, -571, 4):
				r.append(q[1][int((z - w.VAL_Z) / w.VAL_STEP) * w.VAL_W + int((x - w.VAL_X) / w.VAL_STEP)])
			rows.append(r)
		out[q[0]] = rows
	DirAccess.make_dir_recursive_absolute("res://tools/grove")
	FileAccess.open("res://tools/grove/land.json", FileAccess.WRITE).store_string(JSON.stringify(out))
	quit()
