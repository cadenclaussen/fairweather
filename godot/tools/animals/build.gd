extends SceneTree
## Turns what make.py wrote into meshes that Godot can load, with lighter copies for further away:
##   Godot --headless --path godot -s tools/animals/build.gd -- FOLDER/out [name ...]
const TO := "res://assets/models/animals/"

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TO))
	for f in DirAccess.get_files_at(a[0]):
		if f.ends_with(".bin") and (a.size() == 1 or f.get_basename() in a):
			_build(a[0].path_join(f), f.get_basename())
	quit()

func _build(path: String, called: String) -> void:
	var b := FileAccess.get_file_as_bytes(path)
	var n := b.decode_u32(0)
	var head: Dictionary = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8())
	var o := 4 + n
	var many := ImporterMesh.new()
	var rest: Array[Transform3D] = []
	for q: Array in head.bones:
		rest.append(Transform3D(Basis.IDENTITY, Vector3(q[2][0], q[2][1], q[2][2])))
	for piece: Array in head.pieces:
		var v: int = piece[0]
		var i: int = piece[1]
		var got := []
		for wide: int in [3, 3, 4, 4, 2, 2, 4]:
			got.append(b.slice(o, o + v * wide * 4).to_float32_array())
			o += v * wide * 4
		var bones := b.slice(o, o + v * 16).to_int32_array()
		o += v * 16
		var corners := b.slice(o, o + i * 4).to_int32_array()
		o += i * 4
		var s := []
		s.resize(Mesh.ARRAY_MAX)
		var at := PackedVector3Array()
		var out := PackedVector3Array()
		var colour := PackedColorArray()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		for k in v:
			at.append(Vector3(got[0][k * 3], got[0][k * 3 + 1], got[0][k * 3 + 2]))
			out.append(Vector3(got[1][k * 3], got[1][k * 3 + 1], got[1][k * 3 + 2]))
			colour.append(Color(got[3][k * 4], got[3][k * 4 + 1], got[3][k * 4 + 2], got[3][k * 4 + 3]))
			uv.append(Vector2(got[4][k * 2], got[4][k * 2 + 1]))
			uv2.append(Vector2(got[5][k * 2], got[5][k * 2 + 1]))
		s[Mesh.ARRAY_VERTEX] = at
		s[Mesh.ARRAY_NORMAL] = out
		s[Mesh.ARRAY_TANGENT] = got[2]
		s[Mesh.ARRAY_COLOR] = colour
		s[Mesh.ARRAY_TEX_UV] = uv
		s[Mesh.ARRAY_TEX_UV2] = uv2
		s[Mesh.ARRAY_BONES] = bones
		s[Mesh.ARRAY_WEIGHTS] = got[6]
		s[Mesh.ARRAY_INDEX] = corners
		s[Mesh.ARRAY_CUSTOM0] = got[0]
		many.add_surface(Mesh.PRIMITIVE_TRIANGLES, s, [], {}, null, "", Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	many.generate_lods(60.0, 25.0, rest)
	var m := many.get_mesh()
	for k: String in ["bones", "fur", "fine", "kind", "wings", "scale", "nose", "gloss", "bars", "rooted"]:
		if head.has(k):
			m.set_meta(k, head[k])
	var e := ResourceSaver.save(m, TO + called + ".res", ResourceSaver.FLAG_COMPRESS)
	print(called, " ", "saved" if e == OK else error_string(e), ", copies: ", many.get_surface_lod_count(0))
