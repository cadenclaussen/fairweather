extends "res://scripts/climb_body.gd"
## What he sees of himself in the hot spring (wade.gd): his coat, legs and boots. The boots stand on the ground as it lies.

var soles: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY] # how each boot is turned, in this node's space

func _stand(side: String, a: Vector3, c: Vector3, pole: Vector3, _yaw: float, _bare: float) -> void:
	var a0 := _at("upperleg01" + side)
	var b0 := _at("lowerleg01" + side)
	var c0 := _at("foot" + side)
	var l1 := a0.distance_to(b0)
	var l2 := b0.distance_to(c0)
	c = a + (c - a).limit_length((l1 + l2) * 0.985)
	var b := _bend(a, c, l1, l2, pole)
	var pole0 := Vector3(0, 0, 1)
	_place(["upperleg"], side, _move(a0, b0 - a0, pole0, a, b - a, pole))
	_place(["lowerleg"], side, _move(b0, c0 - b0, pole0, b, c - b, pole))
	var turn := soles[0 if side == ".L" else 1] * Basis(Vector3.UP, PI)
	_place(["foot", "toe"], side, Transform3D(turn, c - turn * c0))
