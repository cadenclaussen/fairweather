extends "res://scripts/scene_hands.gd"
## Wren lights a signal fire (docs/exploring.md, 15). This node has the pyre's own space: zero is its middle, on the ground, and he kneels at +Z before
## the opening. `t` is the time in the scene, and all he does comes from it: his right hand lifts the lid off and lays it down beside him, takes
## the loose match, his left takes the box, he strikes the match along its side, the second time it catches, and he holds it under the birch bark.
## He watches it catch, gets up, steps back, and looks up at it.

const Matches := preload("res://scripts/matches.gd")
const Fire := preload("res://scripts/fire.gd")
const LIFTS := 2.45
const DOWN := 4.7 # the lid lies on the ground
const TAKES := 6.65 # the match
const BOX := 7.75 # his left hand has the box
const FIRST := 9.45 # he strikes, and nothing happens
const STRIKE := 10.35
const CATCH := 12.75 # the bark burns
const DROPS := 13.95 # he leaves the match in it
const UP := 18.4
const ENDS := 27.4
const STANDS := 3.35 # how far off he looks at it
const KNEELS := Vector3(0.03, 0.95, 1.62)
const LEANS := Vector3(0.0, 0.74, 1.36)
const WORKS := Vector3(0.02, 0.84, 1.46)
const LOW := Vector3(0.02, 0.61, 1.31)
var all: Node3D # signal_fires.gd
var pyre: Node3D
var match_ := Matches.stick()
var puff: GPUParticles3D # the snow that falls off the lid
var state := ""
var t := 0.0
var said := {}
var lid_down: Transform3D

func _init(signals: Node3D, p: Node3D) -> void:
	all = signals
	pyre = p
	world = signals.world
	ways["handle"] = [0, func(h: Node3D) -> Transform3D: return h.wrap(pyre.HANDLE, 0.10)]
	ways["match"] = [0, func(h: Node3D) -> Transform3D: return h.pinch(Matches.MATCH)]
	ways["box"] = [1, func(h: Node3D) -> Transform3D: return h.pinch(Matches.LID.y * 0.5)]

func _ready() -> void:
	super()
	add_child(match_)
	match_.transform = pyre.match_lies()
	lid_down = _laid()
	puff = _puff()

## Where the lid comes to lie: flat on the snow at his right, the handle up
func _laid() -> Transform3D:
	var at := Vector2(0.84, 1.80)
	var y: float = maxf(_land(at), maxf(_land(at + Vector2(0.25, 0.2)), _land(at + Vector2(0.25, -0.2))))
	var turn := Basis(Vector3.UP, -0.38) * Basis(Vector3.RIGHT, -PI / 2.0 + 0.03)
	return Transform3D(turn, Vector3(at.x, y + 0.058, at.y))

func _land(p: Vector2) -> float:
	var q := to_global(Vector3(p.x, 0, p.y))
	return world._soil(q.x, q.z) - global_position.y

func ready_for(p: CharacterBody3D) -> bool:
	if state or pyre.age >= 0.0 or p.held or p.rolling > 0.0 or p.crouched or grips[1].is_empty():
		return false
	var at := to_local(p.global_position)
	if at.z < 1.45 or Vector2(at.x, at.z - 1.6).length() > 1.7 or absf(at.y) > 0.8:
		return false
	return (-p.cam.global_basis.z).dot((to_global(Vector3(0, 0.6, 0.7)) - p.cam.global_position).normalized()) > 0.80

func words(_p: CharacterBody3D) -> String:
	return "Light the signal fire"

func use(p: CharacterBody3D) -> void:
	take_over(p)
	from[2] = clampf(from[2], -1.2, 1.2)
	cutscene(true)
	state = "lights"
	t = 0.0
	said = {}
	pyre.led = true

func _process(dt: float) -> void:
	if not state:
		return
	t += dt
	pose(dt)
	if t >= ENDS:
		finish()

func finish() -> void:
	state = ""
	pyre.led = false
	match_.hide()
	cutscene(false)
	let_go()

func _once(what: String, when: float) -> bool:
	if t < when or said.has(what):
		return false
	said[what] = true
	return true

func _sound(when: float, n: String, louder := 0.0, at := Vector3.INF) -> void:
	if _once("%s %.2f" % [n, when], when):
		sound(n, louder, at)

func pose(dt: float) -> void:
	breath += dt
	_look()
	var y := _land(Vector2(eye.x, maxf(eye.z, 1.6)))
	show_eyes(y)
	_lid()
	_right()
	_left()
	_flame(dt)
	if _once("line", 15.0):
		say("Wren", "Come on. Burn.")
	if _once("last", 23.0):
		say("Wren", ["If anyone's up there, look this way.", "That's two. One more.", "Three. That's a call for help. Somebody has to see it."][clampi(all.burning() - 1, 0, 2)])
	_sound(0.35, "step_snow", -3.0)
	_sound(0.95, "step_snow", -4.0)
	_sound(1.45, "cloth")
	_sound(LIFTS + 0.05, "wood", -2.0, pyre.lid_on.origin)
	_sound(LIFTS + 0.15, "snow_drop", 0.0, pyre.lid_on.origin)
	_sound(3.2, "cloth", -5.0)
	_sound(DOWN - 0.03, "wood", -5.0, lid_down.origin)
	_sound(DOWN, "step_snow", -5.0, lid_down.origin)
	_sound(5.8, "cloth", -4.0)
	_sound(BOX + 0.05, "paper", -3.0, pyre.box.position)
	_sound(FIRST, "match_scrape", 0.0, match_.position)
	_sound(STRIKE, "catch", -8.0, match_.position)
	_sound(11.0, "cloth", -5.0)
	_sound(CATCH + 0.9, "flare", -12.0, pyre.SEAT)
	_sound(14.4, "cloth", -6.0)
	_sound(UP - 0.1, "cloth")
	for k in 3:
		_sound(UP + 1.35 + k * 0.62, "step_snow", -3.0)

# ---------- his eyes

func _look() -> void:
	var lies := lid_down.origin
	var aside := KNEELS + Vector3(0.27, -0.16, 0.14)
	var back := Vector3(0.12, _land(Vector2(0.12, STANDS)) + 1.66, STANDS)
	var up := Vector3(0.05, KNEELS.y + 0.02, KNEELS.z + 0.16)
	eyes([[0.0, from[0], from[1], from[2]], [1.7, KNEELS, 0.0, -0.58], [2.85, KNEELS, 0.0, -0.58], [4.45, aside, -0.62, -0.88], [4.95, aside, -0.62, -0.88],
		[5.95, LEANS, 0.10, -0.66], [7.75, LEANS, 0.10, -0.68], [8.75, WORKS, 0.03, -0.62], [10.55, WORKS, 0.03, -0.62], [11.85, LOW, -0.02, -0.62], [16.0, LOW, -0.02, -0.58],
		[17.0, KNEELS, 0.0, -0.46], [UP, KNEELS, 0.0, -0.44], [UP + 1.5, Vector3(0.08, back.y, 2.10), 0.0, -0.46], [UP + 3.3, back, 0.0, -0.20], [UP + 5.2, back, 0.0, 0.24], [UP + 7.4, back, 0.0, 0.24], [ENDS, back, 0.0, 0.02]], t)
	assert(lies.x > 0.0 and up.y > 0.0)
	if t < 1.7: # he walks there first, and then goes down
		var down := part(t, 0.55, 1.7)
		eye.y = lerpf(from[0].y, KNEELS.y, down) + 0.018 * sin(t * 8.0) * (1.0 - down) * smoothstep(0.0, 0.3, t)
	elif t > UP + 1.2 and t < UP + 3.3:
		eye.y += 0.022 * sin((t - UP - 1.2) * 10.1) * sin(PI * (t - UP - 1.2) / 2.1)

# ---------- the lid

func _lid() -> void:
	var on: Transform3D = pyre.lid_on
	var off := on.translated(Vector3(0.0, 0.035, 0.085))
	var over := Transform3D(Basis(Vector3.UP, -0.28) * Basis(Vector3.RIGHT, -0.62), Vector3(0.42, 0.44, 1.44))
	var above := Transform3D(lid_down.basis, lid_down.origin + Vector3(-0.03, 0.10, 0.0))
	pyre.lid.transform = along([[LIFTS, on], [LIFTS + 0.50, off], [LIFTS + 1.30, over], [LIFTS + 1.88, above], [DOWN, lid_down], [99.0, lid_down]], t)
	if _once("puff", LIFTS + 0.12) and world.white:
		puff.restart()
		puff.emitting = true

func _handle() -> Transform3D:
	return pyre.lid.transform * Transform3D(lies(Vector3.LEFT, Vector3(0.30, -0.10, 0.92)), Vector3(0.012, 0, 0))

func _puff() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 90
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 0.75
	p.emitting = false
	p.position = pyre.lid_on * Vector3(0, 0.30, -0.03)
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.28, 0.012, 0.02)
	m.direction = Vector3(0, 0.3, 1.0)
	m.spread = 35.0
	m.initial_velocity_min = 0.05
	m.initial_velocity_max = 0.45
	m.gravity = Vector3(0, -5.5, 0)
	m.damping_min = 0.4
	m.damping_max = 1.6
	m.scale_min = 0.3
	m.scale_max = 1.3
	m.color_ramp = Fire._ramp([[0.0, Color(0.92, 0.95, 1.0, 0.95)], [0.7, Color(0.92, 0.95, 1.0, 0.8)], [1.0, Color(0.92, 0.95, 1.0, 0.0)]])
	p.process_material = m
	var ball := SphereMesh.new()
	ball.radius = 0.0045
	ball.height = 0.008
	ball.radial_segments = 6
	ball.rings = 3
	var s := StandardMaterial3D.new()
	s.vertex_color_use_as_albedo = true
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.roughness = 0.8
	ball.material = s
	p.draw_pass_1 = ball
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

# ---------- the match and the box

static func _held(x: Vector3, y: Vector3, at: Vector3) -> Transform3D:
	y = y.normalized()
	x = (x - y * x.dot(y)).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), at)

## How he holds the box to strike on it: the label towards him, a little up and to the left, and the open end to the right
func _box_works() -> Transform3D:
	var y := Vector3(-0.26, 0.30, 0.92).normalized()
	var z := Vector3(1.0, 0.04, 0.28)
	z = (z - y * z.dot(y)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), WORKS_AT)

## The match on the upper side of the box: `along_` from its middle towards the open end, `off` above it
func _on_side(b: Transform3D, along_: float, off: float) -> Transform3D:
	var up := b.basis.x
	var d := (-up * 0.42 - b.basis.z * 0.88).normalized()
	var head := b * Vector3(Matches.LID.x * 0.5 + 0.0022 + off, Matches.LID.y * 0.5, along_)
	return _held(WRIST, d, head - d * Matches.HEAD)

const WRIST := Vector3(0.21, -0.80, 0.90) # his right wrist, from what he pinches

func _box_at() -> Transform3D:
	var lies: Transform3D = pyre.box_lies()
	var up := Transform3D(lies.basis, lies.origin + Vector3(-0.005, 0.035, 0.055))
	var works := _box_works()
	var shields := Transform3D(Basis(Vector3.UP, 0.35) * works.basis, Vector3(-0.150, 0.275, 1.015)) # beside the flame, against the wind
	var gone := seen(Transform3D(works.basis, Vector3(-0.27, -0.72, -0.16)))
	gone.basis = works.basis
	return along([[BOX, lies], [BOX + 0.35, up], [8.95, works], [10.75, works], [11.85, shields], [13.6, shields], [14.9, gone], [99.0, gone]], t)

func _match_at() -> Transform3D:
	var lies: Transform3D = pyre.match_lies()
	var up := lies.translated(Vector3(0.045, 0.060, 0.050))
	var b := _box_works()
	var waits := _held(WRIST, Vector3(-0.80, 0.55, -0.15), WORKS_AT + Vector3(0.180, 0.040, 0.035))
	var a0 := _on_side(b, -0.002, 0.026)
	var a1 := _on_side(b, 0.004, 0.0)
	var a2 := _on_side(b, 0.032, 0.0)
	var a3 := _on_side(b, 0.052, 0.030)
	var burns := _held(WRIST, Vector3(-0.72, 0.66, -0.12), WORKS_AT + Vector3(0.165, 0.020, 0.010))
	# under the bark, from the right: the head a little up, so that the flame reaches it
	var at: Vector3 = pyre.SEAT + Vector3(-0.004, -0.018, 0.062)
	var d := Vector3(-0.96, 0.16, -0.20).normalized()
	var under := _held(Vector3(0.10, 0.15, 0.97), d, at - d * Matches.HEAD)
	var near := _held(Vector3(0.18, 0.10, 0.96), Vector3(-0.85, 0.42, -0.20), at - d * Matches.HEAD + Vector3(0.02, 0.07, 0.11))
	return along([[TAKES, lies], [TAKES + 0.45, up], [8.2, waits], [8.85, waits], [FIRST - 0.12, a0], [FIRST, a1], [FIRST + 0.17, a2], [FIRST + 0.40, a3], [STRIKE - 0.16, a0], [STRIKE, a1], [STRIKE + 0.15, a2], [STRIKE + 0.42, a3],
		[STRIKE + 0.80, burns], [STRIKE + 0.90, burns], [11.75, near], [12.25, under], [99.0, under]], t)

func _right() -> void:
	var low := seen(Transform3D(lies(Vector3(-0.75, 0.15, -0.30), Vector3(0.40, -0.45, 0.75)), Vector3(0.28, -0.70, -0.18)))
	if t < DOWN + 1.0:
		var u := clampf((t - 1.20) / 1.18, 0.0, 1.0) * (1.0 - clampf((t - DOWN - 0.08) / 0.80, 0.0, 1.0))
		if u > 0.0:
			var far := low
			if t < LIFTS: # his fingers half bent already, over the stick and down behind it
				var on := _handle()
				var k := (t - 1.20) / 1.18
				var before := Transform3D(on.basis, on.origin + pyre.lid.basis * Vector3(0.0, 0.035, 0.075))
				hold(0, "handle", along([[0.0, low], [0.72, before], [0.97, on], [9.0, on]], k), lerpf(0.65, 1.0, soft((k - 0.80) / 0.20)))
				return
			if t > DOWN: # he opens his hand and draws it back towards himself
				far = Transform3D(_handle().basis, _handle().origin + Vector3(-0.20, 0.24, 0.20))
			take(0, "handle", _handle(), far, u)
			return
		away(0)
		return
	var m := _match_at()
	match_.visible = true
	if t >= TAKES and t < DROPS:
		match_.transform = m
	elif t < TAKES:
		match_.transform = pyre.match_lies()
	elif pyre.age > 6.0:
		match_.hide() # it has burned away
	if t < TAKES:
		var u := part(t, 5.45, TAKES)
		var g := m
		var before := Transform3D(m.basis, m.origin + Vector3(0.035, 0.030, 0.045))
		var far := Transform3D(m.basis, low.origin + Vector3(0, 0.05, 0))
		g = along([[5.45, far], [TAKES - 0.42, before], [TAKES - 0.10, m], [99.0, m]], t)
		if u > 0.0:
			hold(0, "match", g, lerpf(0.55, 1.0, part(t, TAKES - 0.14, TAKES)), POLE)
			return
		away(0)
	elif t < DROPS:
		hold(0, "match", m, 1.0, POLE)
	else:
		var gone := Transform3D(m.basis, seen(Transform3D(Basis.IDENTITY, Vector3(0.27, -0.66, -0.20))).origin)
		var g := along([[DROPS + 0.05, m], [DROPS + 0.30, Transform3D(m.basis, m.origin + Vector3(0.035, 0.030, 0.050))], [DROPS + 1.35, gone], [99.0, gone]], t)
		if t < DROPS + 1.35:
			hold(0, "match", g, 1.0 - 0.45 * part(t, DROPS, DROPS + 0.16), POLE)
		else:
			away(0)

const WORKS_AT := Vector3(-0.060, 0.580, 1.140) # the box as he strikes on it
const POLE := Vector3(0.06, -0.36, 0.48) # his elbows hang down

func _left() -> void:
	var b := _box_at()
	pyre.box.transform = b
	pyre.box.visible = t < 14.9
	if t < 6.75 or t >= 14.9:
		away(1)
		return
	var g := b * _hold_box()
	if t < BOX:
		var before := Transform3D(g.basis, g.origin + Vector3(-0.045, 0.010, 0.055))
		var far := Transform3D(g.basis, seen(Transform3D(Basis.IDENTITY, Vector3(-0.27, -0.70, -0.16))).origin)
		g = along([[6.75, far], [BOX - 0.35, before], [BOX - 0.08, g], [99.0, g]], t)
	hold(1, "box", g, lerpf(0.72, 1.0, part(t, BOX - 0.12, BOX)), Vector3(0.80, -0.70, 0.30))

## His thumb on the label and his first finger under it, near the shut end
func _hold_box() -> Transform3D:
	return Transform3D(box_turn, Vector3(0.0, Matches.LID.y * 0.5, -0.021))

var box_turn := Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT)

# ---------- the flame

func _flame(dt: float) -> void:
	var lit := smoothstep(STRIKE + 0.06, STRIKE + 0.18, t) * (1.0 - smoothstep(DROPS + 0.4, DROPS + 1.4, t))
	var flash := 1.0 + 1.3 * exp(-pow((t - STRIKE - 0.20) / 0.10, 2.0))
	Matches.burn(match_, lit if match_.visible else 0.0, flash, t, world.env.tonemap_exposure)
	if t < CATCH:
		return
	if _once("lit", CATCH):
		all.lit(pyre.which)
		pyre.age = 0.0
	pyre.go_on(dt)
