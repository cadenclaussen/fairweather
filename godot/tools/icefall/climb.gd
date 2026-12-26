extends SceneTree
## Plans every hold of the climb (scripts/ice_climb.gd) and keeps them in assets/made/ice_climb.bin. Run it after make.py and --import,
## and after changing how the holds are chosen:
##   Godot --headless --path godot -s tools/icefall/climb.gd
func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	for i in 5:
		await physics_frame
	var c: Node3D = w.fall.climb
	c.plan()
	c.keep()
	var most := 0.0
	for j in c.eyes.size():
		most = maxf(most, c.reach(j).max())
	print("%d strides of %.3f m, an arm reaches %.2f m at most" % [c.strides, c.step, most])
	quit()
