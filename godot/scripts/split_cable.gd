extends Node3D
## A torn cable beside the cut fuel hose, there from the crash on: its black cover has split, and bare copper curls out.
## On Day 2 Wren pulls the copper out for the snare (day_two.gd), and the empty cover stays. Same space as fuel_line.gd.

const Snare := preload("res://scripts/snare.gd")
const COVER := [Vector3(-2.20, 1.24, -0.10), Vector3(-2.68, 1.38, -0.08), Vector3(-3.10, 1.42, -0.04), Vector3(-3.40, 1.35, 0.01), Vector3(-3.54, 1.22, 0.035)]
const THICK := 0.0135
const STRANDS := 4
var bare := Node3D.new() # the copper, with its middle where the cover ends

func _ready() -> void:
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.022, 0.022, 0.024)
	black.roughness = 0.55
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	var curve := _curve(COVER)
	var points := curve.get_baked_points()
	add_child(Snare.tube(points, THICK, black))
	var end := points[-1]
	var along := (end - points[-3]).normalized()
	# the cover is torn into strips at the end, bent outwards
	var side := along.cross(Vector3.BACK).normalized()
	for i in 5:
		var out := side.rotated(along, i * TAU / 5.0 + 0.3)
		var far := 0.022 + 0.012 * absf(sin(i * 2.3))
		add_child(Snare.tube(_curve([end - along * 0.012 + out * THICK * 0.8, end + along * far * 0.6 + out * THICK * 1.15, end + along * far + out * THICK * 2.1]).get_baked_points(), 0.0048, black, 0.25))
	var copper := StandardMaterial3D.new()
	copper.albedo_color = Color(0.47, 0.26, 0.14)
	copper.metallic = 0.55
	copper.roughness = 0.38
	add_child(bare)
	bare.position = end
	for i in STRANDS:
		var wire := PackedVector3Array()
		var root := side.rotated(along, i * TAU / STRANDS) * THICK * 0.4
		var fall: float = [0.27, 0.20, 0.23, 0.13][i]
		var wide: float = [0.050, 0.036, 0.022, 0.030][i]
		for k in 90:
			var t := k / 89.0
			# out of the cover in the direction it points, then down in loose curls, wider towards the end
			var loose := smoothstep(0.06, 0.55, t)
			var a: float = t * TAU * [2.2, 1.7, 1.2, 0.9][i] + i * 1.7
			var way := along * minf(t, 0.25) * 0.14 + Vector3.DOWN * fall * maxf(0.0, t - 0.10)
			wire.append(root * (1.0 - loose) - along * 0.03 * (1.0 - smoothstep(0.0, 0.08, t)) + way + Vector3(cos(a) - cos(i * 1.7), sin(a * 0.9) * 0.45, sin(a) - sin(i * 1.7)) * wide * loose)
		bare.add_child(Snare.tube(wire, 0.0029, copper))

func _curve(path: Array) -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 0.006
	for i in path.size():
		var along: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]) * 0.17
		c.add_point(path[i], -along, along)
	return c
