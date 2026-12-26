extends SceneTree
## Writes the snow-covered land round the frozen waterfall for make.py (usage there): x and z of its corner, how many each way, then the heights.
func _initialize() -> void:
	_run()

func _run() -> void:
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await process_frame
	var out := PackedFloat32Array([-840.0, -340.0, 26.0, 26.0])
	for j in 26:
		for i in 26:
			out.append(w.val_h[(int((-340.0 + j * 4.0 - w.VAL_Z) / 4.0)) * w.VAL_W + int((-840.0 + i * 4.0 - w.VAL_X) / 4.0)])
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_buffer(out.to_byte_array())
	f.close()
	print("land saved")
	quit()
