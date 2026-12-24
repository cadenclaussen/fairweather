extends SceneTree
## Godot --headless --path godot --fixed-fps 60 -s scripts/tree_check.gd -- shots
var failures := 0

func _initialize() -> void:
	_run()

func _run() -> void:
	_check_mips(preload("res://assets/made/tree_views.png"), 8, 4, 0.36)
	_check_mips(preload("res://assets/made/birch_spray.png"), 1, 1, 0.42)
	_check_mips(preload("res://assets/made/fir_spray.png"), 1, 1, 0.38)
	var w: Node3D = load("res://scenes/wreck_day.tscn").instantiate()
	root.add_child(w)
	await physics_frame
	w.set_process(false)
	w.player.set_physics_process(false)
	# Check the actual simplified scan. A coarse vertex merge used to
	# remove the lower trunk while leaving the entire crown in the air.
	var fir: Mesh = w.forest.models[0]
	var faces := fir.get_faces()
	for y in [0.4, 1.0, 2.0, 3.0]:
		var found := false
		for i in range(0, faces.size(), 3):
			var hit = Geometry3D.segment_intersects_triangle(Vector3(0.34, y, 0), Vector3(0.03, y, 0), faces[i], faces[i + 1], faces[i + 2])
			if hit != null:
				found = true
				break
		if not found:
			print("Missing fir trunk at ", y)
			failures += 1
	# Both layers of each young fern must be planted at the same point.
	var young := {}
	var fern_count := 0
	for node in w.get_children():
		if not node is MultiMeshInstance3D:
			continue
		var mm: MultiMesh = node.multimesh
		var mat := mm.mesh.surface_get_material(0) as ShaderMaterial
		if not mat or mat.shader != preload("res://shaders/plant.gdshader"):
			continue
		for t: Transform3D in mm.get_meta("planting"):
			var p := t.origin
			fern_count += 1
			if absf(w._soil(p.x, p.z) - p.y - 0.009) > 0.001:
				failures += 1
			if mm.mesh.get_aabb().size.y < 0.30:
				young[p] = young.get(p, 0) + 1
	for p: Vector3 in young:
		if young[p] != 2:
			failures += 1
	print("Fern layers: ", fern_count, ", paired young ferns: ", young.size())
	if young.size() < 50:
		failures += 1
	var bases: Node3D = w.bases
	var space := w.get_world_3d().direct_space_state
	var tips := 0
	var hits := 0
	var checked := {}
	var remote := 0
	for pos in [Vector3.ZERO, Vector3(29, 0, 16), Vector3(58, 0, 18), Vector3(95, 0, 24), Vector3(159, 0, 30), Vector3(193, 0, 38), Vector3(-70, 0, -80), Vector3(-210, 0, -120), Vector3(260, 0, 60), Vector3.ZERO]:
		# A physics cell change must never replace a nearby tree with a card.
		var forest: Node3D = w.forest
		forest.update_around(pos)
		for key: Vector2i in forest.blocks:
			var mid := (Vector2(key) + Vector2.ONE * 0.5) * float(forest.BLOCK)
			var expected := mid.distance_to(forest.center) < float(forest.RANGE)
			if forest.visible_blocks.has(key) != expected:
				failures += 1
			if mid.distance_to(Vector2(pos.x,pos.z)) > 125.0:
				continue
			for kind: int in forest.blocks[key]:
				var count := 0
				for t: Transform3D in forest.blocks[key][kind]:
					if Vector2(t.origin.x-pos.x, t.origin.z-pos.z).length() <= 100:
						count += 1
				if not count:
					continue
				var present := false
				if forest.visible_blocks.has(key):
					for batch in forest.visible_blocks[key].get_children():
						if batch.multimesh.mesh == forest.models[kind] and batch.multimesh.instance_count == forest.blocks[key][kind].size():
							present = true
				if not present:
					failures += 1
				remote += count
		bases.update_around(pos)
		await physics_frame
		await physics_frame
		for key: Vector2i in bases.active:
			var body: StaticBody3D = bases.active[key]
			if checked.has(body.get_instance_id()):
				continue
			checked[body.get_instance_id()] = true
			for child in body.get_children():
				if child.name == "RootFlares":
					var vertices: PackedVector3Array = child.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
					var colors: PackedColorArray = child.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
					for i in vertices.size():
						if colors[i].g > 0.01:
							continue
						var p: Vector3 = child.global_transform * vertices[i]
						if p.y >= w._soil(p.x, p.z):
							if failures < 3:
								print("Exposed root tip at ", p)
							failures += 1
						tips += 1
			for item: Array in bases.cells[key]:
				var t: Transform3D = item[0]
				var pts: PackedVector3Array = item[1]
				var target: float = w._soil(t.origin.x, t.origin.z) + 0.65
				for i in range(1, pts.size()):
					var a := t * pts[i - 1]
					var b := t * pts[i]
					if a.y <= target and target <= b.y:
						var center := a.lerp(b, (target - a.y) / (b.y - a.y))
						var r: float = item[2] * t.basis.x.length()
						var ray := PhysicsRayQueryParameters3D.create(center + Vector3.RIGHT * (r + 0.08), center)
						var hit := space.intersect_ray(ray)
						if hit.is_empty() or hit.collider != body or absf(hit.position.distance_to(center) - r) > 0.03:
							failures += 1
							print("Bad trunk at ", center, " ", hit)
						hits += 1
						break
	print("Detailed tree checks within 100 m: ", remote)
	if remote < 1000:
		failures += 1
	# Sweep the player's actual capsule into a mature fir, a birch and a young fir.
	for spot: Vector2 in [Vector2(-13, -11), Vector2(-10.5, -14), Vector2(-15, 5)]:
		var player: CharacterBody3D = w.player
		var contact := KinematicCollision3D.new()
		var start: Vector3 = w.at(spot.x - 1, spot.y, 0.4)
		var pose := Transform3D(Basis.IDENTITY, start)
		if not player.test_move(pose, Vector3.RIGHT, contact) or not bases.active.values().has(contact.get_collider()):
			print("Missed ", spot)
			failures += 1
		pose.origin.z += 0.72
		if player.test_move(pose, Vector3.RIGHT * 1.5, contact):
			print(contact.get_position(), contact.get_collider())
			print("Blocked beside ", spot)
			failures += 1
	# Reproduce the player's route from spawn. A pair of leaning birches
	# used to wedge the player 49 m to the right even with sprint held.
	w.set_process(true)
	var walker: CharacterBody3D = w.player
	walker.set_physics_process(true)
	var origin := walker.position
	var right := walker.global_basis.x
	for code in [KEY_D, KEY_SHIFT]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = true
		Input.parse_input_event(event)
	for frame in 3600:
		await physics_frame
		if right.dot(walker.position - origin) >= 195.0:
			break
	var progress := right.dot(walker.position - origin)
	print("Walk right from spawn: %.1f m" % progress)
	if progress < 195.0:
		failures += 1
	print("Trunk probes: ", hits, ", root tips: ", tips, ", failures: ", failures)
	quit(1 if failures or hits < 100 or tips < 1000 else 0)

# Check every model and view separately. Global coverage can look good even
# when the shortest fir has disappeared from the atlas entirely.
func _check_mips(texture: Texture2D, columns: int, rows: int, threshold: float) -> void:
	var img := texture.get_image()
	if img.is_compressed():
		img.decompress()
	if img.get_mipmap_count() < 6:
		failures += 1
		return
	var data := img.get_data()
	for level in range(2, 6):
		var mip := Image.create_from_data(img.get_width() >> level, img.get_height() >> level, false,
			img.get_format(), data.slice(img.get_mipmap_offset(level), img.get_mipmap_offset(level + 1)))
		var w := mip.get_width() / columns
		var h := mip.get_height() / rows
		for row in rows:
			for column in columns:
				var pixels := 0
				for y in h:
					for x in w:
						if mip.get_pixel(column*w + x, row*h + y).a >= threshold:
							pixels += 1
				var fraction := float(pixels) / (w*h)
				if fraction < (0.015 if columns > 1 else 0.17) or fraction > 0.34:
					print("Unexpected coverage ", texture.resource_path, " at ", level, ", ", column, ", ", row, ": ", fraction)
					failures += 1
