extends SceneTree
## Godot --headless --path godot -s tools/tree_views.gd
## Four projections per model, also viewed from behind. Keep the root at
## (0.5, 0.95) in each 10 x 20 metre tile, as in distant_tree.gdshader.
const WIDTH := 256
const HEIGHT := 512
const BIRCH := preload("res://scripts/birch.gd")
var atlas := Image.create_empty(WIDTH * 8, HEIGHT * 4, false, Image.FORMAT_RGBA8)

func _initialize() -> void:
	var fir := Image.load_from_file("res://assets/made/fir_spray.png")
	var gold := Image.load_from_file("res://assets/made/birch_spray.png")
	for kind in 8:
		var mesh: Mesh
		if kind < 3:
			var n: String = ["fir_big", "fir_mid", "fir_small"][kind]
			var scene := (load("res://assets/models/%s/%s_mid.gltf" % [n,n]) as PackedScene).instantiate()
			mesh = scene.find_children("*", "MeshInstance3D", true, false)[0].mesh
			scene.free()
		else:
			mesh = BIRCH.grow(kind - 2, [13.0,11.0,14.5,9.5,12.0][kind - 3], null, null, 9)
		for view in 4:
			_project(mesh, kind, view, fir if kind < 3 else gold)
	atlas.fix_alpha_edges()
	quit(atlas.save_png("res://assets/made/tree_views.png"))

func _project(mesh: Mesh, kind: int, view: int, foliage: Image) -> void:
	var depth := PackedFloat32Array()
	depth.resize(WIDTH * HEIGHT)
	depth.fill(-INF)
	var turn := Basis(Vector3.UP, -view * PI / 4.0)
	var offset := Vector2i(WIDTH * kind, HEIGHT * view)
	for surface in mesh.get_surface_count():
		var data := mesh.surface_get_arrays(surface)
		var points := PackedVector2Array()
		var distances := PackedFloat32Array()
		for pos: Vector3 in data[Mesh.ARRAY_VERTEX]:
			var p := turn * pos
			points.append(Vector2(WIDTH * 0.5, HEIGHT * 0.95) + Vector2(p.x, -p.y) * WIDTH / 10.0)
			distances.append(p.z)
		var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV] if surface == 1 else PackedVector2Array()
		var ids := PackedInt32Array()
		if data[Mesh.ARRAY_INDEX] == null:
			ids = PackedInt32Array(range(points.size()))
		else:
			ids = data[Mesh.ARRAY_INDEX]
		for i in range(0, ids.size(), 3):
			var a := ids[i]
			var b := ids[i+1]
			var c := ids[i+2]
			var t := Transform2D(points[b]-points[a], points[c]-points[a], points[a])
			if absf(t.determinant()) < 0.00001:
				continue
			var inv := t.affine_inverse()
			var rect := Rect2(points[a], Vector2.ZERO).expand(points[b]).expand(points[c])
			for y in range(maxi(0,floori(rect.position.y)), mini(HEIGHT,ceili(rect.end.y))):
				for x in range(maxi(0,floori(rect.position.x)), mini(WIDTH,ceili(rect.end.x))):
					var q := inv * Vector2(x + 0.5, y + 0.5)
					if q.x < 0 or q.y < 0 or q.x + q.y > 1:
						continue
					var z := distances[a]*(1-q.x-q.y) + distances[b]*q.x + distances[c]*q.y
					var k := y*WIDTH+x
					if z < depth[k]:
						continue
					var color := Color("59402e") if kind < 3 else Color("b2a38f")
					if surface == 1:
						var st := uv[a]*(1-q.x-q.y) + uv[b]*q.x + uv[c]*q.y
						color = foliage.get_pixelv(Vector2i(st * Vector2(foliage.get_size()-Vector2i.ONE)))
						if color.a < 0.4:
							continue
						if kind >= 3:
							color *= Color(0.88,0.80,0.67)
					color *= clampf(0.96 + 0.055*z - 0.00034*y, 0.62, 1.12)
					color.a = 1.0
					atlas.set_pixelv(offset + Vector2i(x,y), color)
					depth[k] = z
