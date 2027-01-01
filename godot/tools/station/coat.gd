extends SceneTree
## Makes the blue coats that still hang in the weather station (scripts/station.gd) out of Ines's own jacket: the same cloth, without anybody in it.
## It hangs by the loop in its collar: zero is the hook, its back is to the wall (-Z), and its shoulders and sleeves have sunk.
##   Godot --headless --path godot -s tools/station/coat.gd   -> assets/made/coat.res

func _init() -> void:
	var mesh: ArrayMesh = load("res://assets/characters/ines/jacket.res")
	var a := mesh.surface_get_arrays(0)
	var n := FastNoiseLite.new()
	n.seed = 4
	n.frequency = 1.0
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for k in v.size():
		var p := v[k]
		var s := signf(p.x)
		var x := absf(p.x)
		var down := clampf((1.44 - p.y) / 0.68, 0.0, 1.0)
		# with no shoulders in it the cloth slides down and in, and the sleeves hang straight beside it
		p.y -= 0.42 * maxf(0.0, x - 0.055) * (1.0 - 0.35 * down)
		x = x * lerpf(0.90, 0.72, smoothstep(0.1, 0.5, down)) if x < 0.16 else 0.16 * lerpf(0.90, 0.72, smoothstep(0.1, 0.5, down)) + (x - 0.16) * lerpf(0.75, 0.55, down)
		# and it lies flat against the wall: thin at the collar, a little fuller at the hem
		p.z = (p.z + 0.115) * lerpf(0.60, 0.50, down) + 0.012
		# long folds from the hook down
		var fold := n.get_noise_2d(x * s * 16.0 + 3.0, p.y * 1.3) * 0.030 + n.get_noise_2d(x * s * 38.0, p.y * 2.6 + 9.0) * 0.010
		p.z += fold * smoothstep(0.03, 0.35, down) * clampf(p.z / 0.05, 0.0, 1.0)
		p.x = s * x + 0.012 * sin(p.y * 5.0) * down
		p.y -= 1.418
		v[k] = p
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_BONES] = null
	a[Mesh.ARRAY_WEIGHTS] = null
	a[Mesh.ARRAY_NORMAL] = null
	a[Mesh.ARRAY_TANGENT] = null
	var raw := ArrayMesh.new()
	raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	# the same place may be there several times, for the seams of its picture: their shading has to agree
	var q: PackedVector3Array = raw.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = raw.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var sum := {}
	for k in range(0, ix.size(), 3):
		var c := (q[ix[k + 2]] - q[ix[k]]).cross(q[ix[k + 1]] - q[ix[k]])
		for j in 3:
			var key := Vector3i((q[ix[k + j]] * 20000.0).round())
			sum[key] = sum.get(key, Vector3.ZERO) + c
	var ns := PackedVector3Array()
	for p in q:
		ns.append((sum.get(Vector3i((p * 20000.0).round()), Vector3.UP) as Vector3).normalized())
	a[Mesh.ARRAY_NORMAL] = ns
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var st := SurfaceTool.new()
	st.create_from(out, 0)
	st.generate_tangents()
	out = st.commit()
	print("coat ", out.get_aabb(), " ", ix.size() / 3, " ", ResourceSaver.save(out, "res://assets/made/coat.res", ResourceSaver.FLAG_COMPRESS))
	quit()
