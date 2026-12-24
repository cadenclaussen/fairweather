extends Node3D
## Visual range is independent of the physics grid. The shader hides exactly
## the blocks whose original models are present, including across slopes.
const BLOCK := 32.0
const RANGE := 128.0
const STEP := 4.0
const SEARCH := 5
const FULL_SHADOW := 52.0 # metres to the middle of a block: trees further off cast their shadow from a lighter copy
var blocks := {}
var visible_blocks := {}
var models: Array[Mesh]
var casters: Array[Mesh]
var mat := ShaderMaterial.new()
var center := Vector2.INF
var trees: Array[Transform3D] = []
var info := PackedColorArray()

func _init(variants: Array[Mesh], shadow_casters: Array[Mesh]) -> void:
	models = variants
	casters = shadow_casters
	mat.shader = preload("res://shaders/distant_tree.gdshader")
	mat.set_shader_parameter("views", preload("res://assets/made/tree_views.png"))
	mat.set_shader_parameter("block_size", BLOCK)
	mat.set_shader_parameter("detail_radius", RANGE)

func plant(t: Transform3D, kind: int, snow: bool) -> void:
	var p := Vector2(t.origin.x, t.origin.z)
	var key := Vector2i((p / BLOCK).floor())
	if not blocks.has(key):
		blocks[key] = {}
	if not blocks[key].has(kind):
		blocks[key][kind] = [] as Array[Transform3D]
	blocks[key][kind].append(t)
	trees.append(t)
	var brightness := 0.84 + 0.32 * absf(sin(t.origin.x * 38.4 + t.origin.z * 10.7))
	info.append(Color(kind, brightness, 0.78 if snow else 0.0, 1.0))

func finish() -> void:
	var quad := QuadMesh.new()
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = trees.size()
	for i in trees.size():
		mm.set_instance_transform(i, trees[i])
		mm.set_instance_custom_data(i, info[i])
	var distant := MultiMeshInstance3D.new()
	distant.multimesh = mm
	distant.extra_cull_margin = 40
	distant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(distant)
	trees.clear()
	info.clear()

func update_around(eye: Vector3) -> void:
	var next := Vector2(eye.x, eye.z).snapped(Vector2.ONE * STEP)
	if next == center:
		return
	center = next
	mat.set_shader_parameter("detail_center", center)
	var origin := Vector2i((center / BLOCK).floor())
	var keep := {}
	for j in range(-SEARCH, SEARCH + 1):
		for i in range(-SEARCH, SEARCH + 1):
			var key := origin + Vector2i(i, j)
			if not blocks.has(key):
				continue
			var mid := (Vector2(key) + Vector2.ONE * 0.5) * BLOCK
			if center.distance_squared_to(mid) >= RANGE * RANGE:
				continue
			keep[key] = true
			if not visible_blocks.has(key):
				_load_block(key)
			_shadows(visible_blocks[key], center.distance_to(mid) < FULL_SHADOW)
	for key: Vector2i in visible_blocks.keys():
		if not keep.has(key):
			visible_blocks[key].hide()
			visible_blocks[key].queue_free()
			visible_blocks.erase(key)

func _shadows(group: Node3D, full: bool) -> void:
	if group.has_meta("full") and group.get_meta("full") == full:
		return
	group.set_meta("full", full)
	for node: MultiMeshInstance3D in group.get_children():
		if node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			node.visible = not full
		else:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if full else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _load_block(key: Vector2i) -> void:
	var group := Node3D.new()
	for kind: int in blocks[key]:
		var positions: Array[Transform3D] = blocks[key][kind]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = models[kind]
		mm.instance_count = positions.size()
		for i in positions.size():
			mm.set_instance_transform(i, positions[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		group.add_child(node)
		var light := MultiMesh.new()
		light.transform_format = MultiMesh.TRANSFORM_3D
		light.mesh = casters[kind]
		light.instance_count = positions.size()
		for i in positions.size():
			light.set_instance_transform(i, positions[i])
		var caster := MultiMeshInstance3D.new()
		caster.multimesh = light
		caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		group.add_child(caster)
	visible_blocks[key] = group
	add_child(group)
