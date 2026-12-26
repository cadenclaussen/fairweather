extends SceneTree
## Writes the dead bear as it lies, for make.py. Run it again if its body or how it falls changes:
##   Godot --headless --path godot --fixed-fps 30 -s tools/bearskin/dead.gd -- shots /some/folder/dead.f32
## For each corner: where it lies (3), its normal (3), where it is on the standing bear (3), how long its hair is, its colour (3)
func _initialize() -> void:
	_run()

func _run() -> void:
	var w: Node3D = (load("res://scenes/open_day.tscn") as PackedScene).instantiate()
	root.add_child(w)
	await process_frame
	var b: Node3D = load("res://scripts/bear.gd").new(w, w.at(343, -850))
	b.position = w.at(343, -850)
	w.add_child(b)
	b.beast.land()
	b.lie_dead()
	for i in 60:
		await process_frame
	var beast: Node3D = b.beast
	var a: Array = beast.body.mesh.surface_get_arrays(0)
	var out := PackedFloat32Array()
	for i in a[0].size():
		var p := Vector3.ZERO
		var n := Vector3.ZERO
		for k in 4:
			var m: Transform3D = beast.now[a[Mesh.ARRAY_BONES][i * 4 + k]]
			p += m * a[0][i] * a[Mesh.ARRAY_WEIGHTS][i * 4 + k]
			n += m.basis * a[1][i] * a[Mesh.ARRAY_WEIGHTS][i * 4 + k]
		p = beast.model.transform * p
		n = (beast.model.transform.basis * n).normalized()
		var s: Vector3 = a[0][i]
		var c: Color = a[Mesh.ARRAY_COLOR][i]
		out.append_array([p.x, p.y, p.z, n.x, n.y, n.z, s.x, s.y, s.z, c.a, c.r, c.g, c.b])
	var f := FileAccess.open(OS.get_cmdline_user_args()[-1], FileAccess.WRITE)
	f.store_buffer(out.to_byte_array())
	f.close()
	var belly: Transform3D = beast.model.transform * beast.now[beast.spine[1]]
	print("BELLY ", var_to_str(belly))
	quit()
