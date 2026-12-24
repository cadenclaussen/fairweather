extends SceneTree
## Bake one feathery twig for the reduced fir meshes. Run with Godot --headless -s tools/fir_spray.gd.
var img := Image.create_empty(512, 512, false, Image.FORMAT_RGBA8)
var r := RandomNumberGenerator.new()

func stroke(a: Vector2, b: Vector2, width: float, col: Color) -> void:
	var steps := ceili(a.distance_to(b) * 1.5)
	for i in steps + 1:
		var f := float(i) / steps
		var p := a.lerp(b, f)
		var radius := width * (1.0 - f * 0.68)
		var n := ceili(radius)
		for y in range(-n, n + 1):
			for x in range(-n, n + 1):
				var q := Vector2i(p.round()) + Vector2i(x, y)
				if q.x >= 0 and q.x < 512 and q.y >= 0 and q.y < 512 and Vector2(q).distance_to(p) < radius:
					img.set_pixelv(q, col)

func sprig(a: Vector2, b: Vector2, size: float) -> void:
	stroke(a, b, 3.8, Color("56432a"))
	var d := (b - a).normalized()
	for i in 54:
		var f := i / 54.0
		var p := a.lerp(b, f)
		var way := d.rotated(r.randf_range(0.45, 1.38) * (1 if i % 2 else -1))
		var c := Color("314027").lerp(Color("83904e"), r.randf() * 0.55 + f * 0.42)
		stroke(p, p + way * r.randf_range(22, 47) * size * (1.0 - f * 0.48), 2.7 * size, c)

func _initialize() -> void:
	r.seed = 82
	var a := Vector2(256, 511)
	var b := Vector2(262, 18)
	stroke(a, b, 6, Color("634e31"))
	for i in 23:
		var f := (i + 2.0) / 28
		var p := a.lerp(b, f)
		var spread := r.randf_range(155, 220) * (1.0 - f * f)
		var tip := p + Vector2(spread * (1 if i % 2 else -1), -r.randf_range(58, 138) * (1.0 - f * 0.42))
		sprig(p, tip, 1.0 - f * 0.22)
	sprig(a.lerp(b, 0.67), b, 0.85)
	img.fix_alpha_edges()
	quit(img.save_png("res://assets/made/fir_spray.png"))
