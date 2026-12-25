extends SceneTree
## Writes the height of the land and how thick and golden the forest is, for drawing the paper map (docs/map/maps/source/paper.html):
##   Godot --headless --path godot -s tools/map_land.gd
func _initialize() -> void:
	var w: Node3D = load("res://scripts/wreck_night.gd").new()
	for n: Array in [[w.groves, 12, 0.011, 5], [w.stands, 31, 0.006, 3], [w.glades, 8, 0.03, 2]]: # as in its _ready()
		n[0].seed = n[1]
		n[0].frequency = n[2]
		n[0].fractal_octaves = n[3]
	w.near_h = FileAccess.get_file_as_bytes("res://assets/made/near.bin").to_float32_array()
	w.val_h = FileAccess.get_file_as_bytes("res://assets/made/valley.bin").to_float32_array()
	var thick := []
	var high := []
	var gold := []
	for j in 131:
		for i in 151:
			var x := -1200.0 + i * 16.0
			var z := -1640.0 + j * 16.0
			thick.append(roundi(w._woods(x, z) * 9.0))
			high.append(roundi(w.height(x, z)))
			gold.append(roundi(w._grove(x, z) * 9.0))
	var f := FileAccess.open(ProjectSettings.globalize_path("res://").path_join("../docs/map/maps/source/land.js"), FileAccess.WRITE)
	f.store_string("// Made by godot/tools/map_land.gd: the land of the game, 151 by 131 points, 8 map units apart. Height in metres, forest from 0 to 9\nconst HIGH=[%s], THICK='%s',GOLD='%s';\n" % [",".join(PackedStringArray(high.map(str))), "".join(PackedStringArray(thick.map(str))), "".join(PackedStringArray(gold.map(str)))])
	f.close()
	w.free()
	quit()
