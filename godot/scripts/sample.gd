extends "res://scripts/scene_hands.gd"
## Wren fills Ines's bottle in the dead grove (docs/exploring.md, 5): he kneels at the edge, unscrews the cap, lets the blue water in, closes it again and
## holds it up to the light. This node is moved to the place on the shore: zero is the water's edge, as high as the water, and -Z goes out over it.

const Bottle := preload("res://scripts/bottle.gd")
const LOW := 0.052 # how high on the bottle his hand is
const FULL := 0.86
const ENDS := 18.4
const DIPS := 5.55 # the mouth goes under
const LEAVES := 8.9 # and comes out again
const DROPS := 9
var grove: Node3D
var spots: Array[Transform3D] = [] # where he can do it
var bottle: Node3D
var drops: Array[MeshInstance3D] = []
var state := ""
var t := 0.0
var said := {}
var told := false # he has said that he has nothing to put it in
var stirs := [] # rings on the water: where, and when they began

func _init(g: Node3D) -> void:
	grove = g
	world = g.world
	ways["bottle"] = [0, func(h: Node3D) -> Transform3D: return h.wrap(Bottle.WIDE, 0.10)]
	ways["cap"] = [1, func(h: Node3D) -> Transform3D: return h.crown(Bottle.LID)]

func _ready() -> void:
	super()
	bottle = Bottle.new()
	add_child(bottle)
	bottle.hide()
	bottle.dips(grove.LEVEL)
	var ball := SphereMesh.new()
	ball.radius = 0.0035
	ball.height = 0.0085
	ball.radial_segments = 10
	ball.rings = 6
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.15, 0.55, 0.80, 0.75)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	ball.material = m
	for i in DROPS:
		var mi := MeshInstance3D.new()
		mi.mesh = ball
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.hide()
		add_child(mi)
		drops.append(mi)
	_find()

## Every place on the shore where he can kneel and the water before him is deep enough
func _find() -> void:
	for k in 120:
		var way := Vector2.from_angle(TAU * k / 120.0)
		var edge := Vector2.INF
		for i in 90:
			var p: Vector2 = grove.POOL + way * (2.0 + i * 0.1)
			if grove.wet[grove._at(p)].x > 0.0:
				edge = p
				break
		if edge == Vector2.INF:
			continue
		# straight out from the edge
		var at := func(o: Vector2) -> float: return grove.wet[grove._at(edge + o)].x
		var out := -Vector2((at.call(Vector2(0.4, 0)) as float) - (at.call(Vector2(-0.4, 0)) as float), (at.call(Vector2(0, 0.4)) as float) - (at.call(Vector2(0, -0.4)) as float)).normalized()
		var side := out.orthogonal()
		var good := true
		for q: Vector2 in [Vector2(0.42, 0), Vector2(0.60, 0.1), Vector2(0.60, -0.1), Vector2(0.72, 0)]:
			var p := edge + out * q.x + side * q.y
			good = good and grove.LEVEL - grove.height(p.x, p.y) > 0.105
		for q: Vector2 in [Vector2(-0.25, 0), Vector2(-0.25, 0.25), Vector2(-0.25, -0.25), Vector2(-0.6, 0)]:
			var p := edge + out * q.x + side * q.y
			var high: float = grove.height(p.x, p.y) - grove.LEVEL
			good = good and high > -0.01 and high < 0.20
		for tree: Array in grove.trees:
			var stem: PackedVector3Array = grove.kinds[tree[0]].stem
			for i in stem.size():
				var p: Vector3 = tree[1] * stem[i]
				if p.y < grove.LEVEL + 2.0:
					good = good and Vector2(p.x, p.z).distance_to(edge - out * 0.15) > 0.85
		if good:
			spots.append(Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.y)), Vector3(edge.x, grove.LEVEL, edge.y)))

func _nearest(p: CharacterBody3D) -> int:
	if state or p.held or p.rolling > 0.0 or p.crouched or grips[1].is_empty() or not grove.has(p.global_position.x, p.global_position.z):
		return -1
	var best := -1
	var least := 1.5
	for i in spots.size():
		var at := spots[i].affine_inverse() * p.global_position
		var far := Vector2(at.x, at.z - 0.4).length()
		if far < least and at.z > -0.3 and absf(at.y) < 0.6 and p.global_basis.z.dot(spots[i].basis.z) > 0.35:
			least = far
			best = i
	return best

func ready_for(p: CharacterBody3D) -> bool:
	return world.built.had.has("bottle") and _nearest(p) >= 0

func words(_p: CharacterBody3D) -> String:
	return "Fill the bottle"

func use(p: CharacterBody3D) -> void:
	transform = spots[_nearest(p)]
	take_over(p)
	cutscene(true)
	state = "fills"
	t = 0.0
	said = {}
	stirs = []
	bottle.full = 0.0
	bottle.was = Vector3.INF

func _process(dt: float) -> void:
	if state:
		t += dt
		pose(dt)
		if t >= ENDS:
			state = ""
			world.built.had.erase("bottle")
			world.built.had["sample"] = true
			bottle.hide()
			for d in drops:
				d.hide()
			grove.stir([])
			cutscene(false)
			let_go()
	elif not told and world.player.play and not world.built.had.has("bottle") and not world.built.had.has("sample") and not world.built.had.has("proof") and _nearest(world.player) >= 0:
		told = true
		say("Wren", "Ines should see this. I've got nothing to put it in.")

func _once(what: String, when: float) -> bool:
	if t < when or said.has(what):
		return false
	said[what] = true
	return true

func _sound(when: float, n: String, louder := 0.0, at := Vector3.INF) -> void:
	if _once("%s %.2f" % [n, when], when):
		sound(n, louder, at)

func _ground(z: float) -> float:
	var p := to_global(Vector3(eye.x, 0, z))
	return world.height(p.x, p.z) - global_position.y

## A bottle whose upper end points this way, turned round itself by `spin`
static func _points(up: Vector3, at: Vector3, spin := 0.0) -> Transform3D:
	var y := up.normalized()
	var x := (Vector3.RIGHT - y * y.x).normalized()
	return Transform3D(Basis(x, y, x.cross(y)) * Basis(Vector3.UP, spin), at)

func pose(dt: float) -> void:
	breath += dt
	_eyes_only()
	show_eyes(maxf(_ground(maxf(eye.z, 0.1)), 0.0))
	_bottle(dt)
	_drip()
	grove.stir(stirs.map(func(s: Array) -> Vector4: return Vector4(s[0].x, s[0].z, t - s[1], s[2])))
	if _once("line", 13.9):
		say("Wren", "Nothing lives in this. Nothing at all.")
	_sound(0.9, "cloth")
	_sound(1.5, "step_snow", -4.0)
	for when: float in [2.55, 3.45, 11.15, 12.0]:
		_sound(when, "bottle_cap", 0.0, bottle.position)
	_sound(4.0, "bottle_tap", -8.0, bottle.position)
	_sound(DIPS - 0.02, "drip", 8.0, Vector3(0, 0, -0.45))
	_sound(DIPS + 0.10, "bottle_fill", 0.0, Vector3(0, 0, -0.45))
	_sound(LEAVES, "splash", -9.0, Vector3(0, 0, -0.45))
	_sound(10.85, "bottle_tap", -6.0, bottle.position)
	_sound(12.9, "cloth", -3.0)
	_sound(16.1, "cloth")
	_sound(17.0, "cloth", -3.0)

func _eyes_only() -> void:
	var kneels := Vector3(0.0, 0.80, 0.06)
	eyes([[0.0, from[0], from[1], from[2]], [2.0, kneels, 0.0, -0.62], [4.6, kneels, 0.0, -0.62], [5.6, kneels + Vector3(0.03, -0.09, -0.15), -0.02, -0.88], [8.6, kneels + Vector3(0.03, -0.09, -0.15), -0.02, -0.88], [9.9, kneels, 0.0, -0.60], [12.7, kneels, 0.0, -0.60], [13.7, kneels + Vector3(0, 0.03, 0.03), 0.05, 0.10], [16.0, kneels + Vector3(0, 0.03, 0.03), 0.05, 0.10], [17.0, kneels + Vector3(0, 0.25, 0.10), 0.0, -0.20], [ENDS, Vector3(0, 1.66 + _ground(0.35), 0.35), 0.0, -0.12]], t)
	if t < 2.0: # he walks there first, and then goes down
		var down := part(t, 0.7, 2.0)
		eye.y = lerpf(from[0].y, kneels.y, down) + 0.018 * sin(t * 8.0) * (1.0 - down) * smoothstep(0.0, 0.3, t)

func _bottle(dt: float) -> void:
	var gone := seen(Transform3D(Basis.from_euler(Vector3(0.3, 0.3, -0.5)), Vector3(0.26, -0.80, -0.20)))
	var front := _points(Vector3(-0.05, 1, 0.10), Vector3(0.045, 0.335, -0.335), 0.25)
	var above := _points(Vector3(-0.60, -0.15, -0.66), Vector3(0.085, 0.190, -0.365), 0.25)
	var under := _points(Vector3(-0.60, -0.86, -0.66), Vector3(0.085, 0.102, -0.390), 0.25) # the mouth goes in first
	var level := _points(Vector3(-0.60, -0.46, -0.66), Vector3(0.085, 0.062, -0.400), 0.25)
	var scoops := _points(Vector3(-0.55, 0.60, -0.60), Vector3(0.080, 0.080, -0.400), 0.25)
	var light := seen(Transform3D(Basis.from_euler(Vector3(0.06, -0.15 + 0.55 * sin((t - 13.6) * 1.2), 0.05 * sin((t - 13.6) * 2.1))), Vector3(0.030, -0.085, -0.345)))
	var b := along([[1.0, gone], [2.1, front], [4.55, front], [5.25, above], [5.75, under], [7.4, under], [8.2, level], [8.9, scoops], [9.9, front], [12.7, front], [13.7, light], [16.0, light], [16.8, gone], [99.0, gone]], t)
	bottle.transform = b
	bottle.visible = t > 1.0 and t < 16.8
	bottle.full = FULL * (0.60 * smoothstep(DIPS + 0.10, 7.7, t) + 0.40 * smoothstep(7.5, 8.75, t))
	bottle.live(dt)
	if bottle.visible:
		var wrist := Vector3(0.62, -0.25, 0.72).lerp(Vector3(0.92, 0.30, 0.30), part(t, 4.6, 5.4) * (1.0 - part(t, 8.9, 9.8)))
		hold(0, "bottle", b * Transform3D(lies(Vector3.UP, b.basis.inverse() * Basis(Vector3.UP, yaw) * wrist), Vector3(0, LOW, 0)), 1.0)
	else:
		away(0)
	# the cap: two turns off, and two turns on again. `turn` is his hand, `spun` the cap
	var turn := 0.0
	var spun := 0.0
	var opens := 0.0
	const FAR := 0.95
	for q: Array in [[2.45, 1.0, 0.0], [3.35, 1.0, FAR], [11.05, -1.0, 2.0 * FAR], [11.90, -1.0, FAR]]:
		if t >= q[0]:
			var x := part(t, q[0], q[0] + 0.52)
			turn = (-0.5 + x) * FAR * q[1]
			spun = q[2] + x * FAR * q[1]
			if q[0] in [2.45, 11.05]: # he opens his fingers and goes back for the second turn
				var again := part(t, q[0] + 0.56, q[0] + 0.86)
				turn = lerpf(turn, -0.5 * FAR * q[1], again)
				opens = sin(PI * clampf((t - q[0] - 0.52) / 0.36, 0.0, 1.0))
	if t < 2.45:
		turn = -0.5 * FAR
	var off := part(t, 3.95, 4.35) * (1.0 - part(t, 10.55, 10.95))
	var aside := part(t, 4.15, 4.9) * (1.0 - part(t, 9.7, 10.65))
	var comes := part(t, 1.35, 2.15) * (1.0 - part(t, 12.70, 13.4))
	var over := 1.0 - part(t, 2.0, 2.4) + part(t, 12.42, 12.85) # first straight up off the cap
	var on := b * Transform3D(Basis(Vector3.UP, spun), Vector3(0, Bottle.CAP + 0.004 * clampf(spun / (2.0 * FAR), 0.0, 1.0) + 0.075 * off, 0))
	var side := Transform3D(Basis.from_euler(Vector3(0.45, 0.0, 0.75)) * Basis(Vector3.UP, spun), eye + Basis(Vector3.UP, yaw) * Vector3(-0.205, -0.400, -0.315))
	var cap := mix(on, side, aside)
	bottle.lid.global_transform = global_transform * cap
	if comes > 0.0:
		# on his way there and back his hand lies as his arm does
		var near_ := smoothstep(0.35, 1.0, comes)
		var up := cap.basis.y.normalized().slerp(Vector3(-0.35, 0.80, -0.50).normalized(), 1.0 - near_)
		var back := Vector3(-0.92, 0.0, 0.39).rotated(cap.basis.y.normalized(), turn).lerp(Vector3(-0.15, -0.55, 0.80), 1.0 - near_)
		var x := (back - up * back.dot(up)).normalized()
		var g := Transform3D(Basis(x, -up, x.cross(-up)), cap.origin)
		g.origin += (up * 0.012 + x * 0.004) * opens
		var gone_left := seen(Transform3D(g.basis, Vector3(-0.30, -0.72, -0.18)))
		gone_left.basis = g.basis
		g = Transform3D(g.basis, gone_left.origin.lerp(g.origin + cap.basis.y.normalized() * 0.07 * over, comes))
		var shut := (1.0 - 0.45 * opens) * lerpf(1.0, 0.45, smoothstep(0.0, 0.5, over))
		hold(1, "cap", g, shut, Vector3(0.62, -1.0, 0.25))
	else:
		away(1)

## What runs off the bottle when it comes out, drop by drop
func _drip() -> void:
	if _once("in", DIPS):
		stirs.append([to_global(Vector3(0.02, 0, -0.47)), t, 1.0])
	if _once("more", 6.5):
		stirs.append([to_global(Vector3(0.02, 0, -0.48)), t, 0.7])
	if _once("out", LEAVES):
		stirs.append([to_global(Vector3(0.02, 0, -0.48)), t, 1.0])
	for i in DROPS:
		var begins := LEAVES + 0.28 + 0.13 * i + 0.016 * i * i
		var falls := t - begins
		var d := drops[i]
		if falls < 0.0:
			d.set_meta("from", bottle.transform * Vector3(0.012 * sin(i * 2.4), 0.001 if i > 2 else 0.12, 0.012 * cos(i * 2.4)) + Vector3.DOWN * (WIDE_ if i <= 2 else 0.0))
			d.hide()
			continue
		var at: Vector3 = d.get_meta("from")
		at.y -= 4.9 * falls * falls
		var land := maxf(_ground_at(at), 0.0)
		d.position = at
		d.visible = at.y > land
		if at.y <= land and _once("drop %d" % i, begins):
			if land <= 0.001:
				if stirs.size() > 7:
					stirs.pop_front()
				stirs.append([to_global(at), t, 0.35])
			if i % 2 == 0:
				sound("drip", 0.0, at)

const WIDE_ := 0.030

func _ground_at(p: Vector3) -> float:
	var q := to_global(p)
	return grove.height(q.x, q.z) - global_position.y
