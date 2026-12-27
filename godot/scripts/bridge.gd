extends Node3D
## The rope bridge over the gorge (docs/exploring.md, 6). South is his side, the mine's is north. Both ropes on the west side have worn
## through at the near post, so the deck hangs from the two on the east side like a curtain. The climbing rope ties the loose ends back.
## The deck, its ropes and the net are one mesh, which shaders/bridge.gdshaderinc hangs: `mend` goes from 0 (broken) to 1.

const Timber := preload("res://scripts/timber.gd")
const FROM := Vector2(-596.0, -512.0)
const LEN := 63.7
const HALF := 0.48 # half the distance between the two ropes under the planks
const RAIL := 1.02 # how high the hand ropes are above them
const POST := 0.76 # how far the posts are from the middle
const STEP := 0.235 # from one plank to the next
const LAND := 1.05 # how far the landing reaches out over the edge
const CUT := 1.42 # where the loose ropes begin again
const SAG := 3.2
var rise := 0.0
var world: Node3D
var body := StaticBody3D.new()
var hung: Mats # everything that swings
var loose: MeshInstance3D # the frayed ends, until he ties them
var tied: MeshInstance3D # the climbing rope, afterwards
var planks: Array[float] = [] # where there is one
var coil: MeshInstance3D # what is left of it, over the post
var deck := StaticBody3D.new() # what he walks on
var edge := CollisionShape3D.new() # he does not walk off the landing while there is nothing beyond it
var work: Node3D # how he mends it (bridge_work.gd)
var mend := 0.0: # 0: the deck hangs like a curtain. 1: it is level
	set(v):
		mend = v
		_tell("mend", v)
var railed := 0.0: # the same for the west hand rope
	set(v):
		railed = v
		_tell("railed", v)
var whole := false: # he has tied it all
	set(v):
		whole = v
		mend = 1.0 if v else 0.0
		railed = mend
		loose.visible = not v
		tied.visible = v
		coil.visible = v
		edge.set_deferred("disabled", v)
# how it moves under him
const DIP := 0.30 # how far it gives in the middle
var him := Vector4(30.0, 0.0, 0.0, 0.0) # as in the shader
var speeds := Vector3.ZERO
var kicks := Vector3.ZERO
var weighs := 0.0
var foot := 0
var beat := 0.0
var shiver := 0.0

## Timber that also says where on the bridge each point belongs
class Mats extends "res://scripts/timber.gd":
	var s := -1.0 # below 0: where the point itself is
	var net := 0.0
	var rail := 0.0
	var thick := 0.0
	func tri(key: String, p: Array, n: Array, uv: Array) -> void:
		var t := st(key)
		var g: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
		if g.length_squared() < 1e-16:
			return
		for i: int in ([0, 2, 1] if g.dot(n[0] + n[1] + n[2]) > 0.0 else [0, 1, 2]):
			var q: Vector3 = p[i]
			t.set_color(Color(mask.call(q), thick, rail))
			t.set_normal(n[i])
			t.set_uv(uv[i])
			t.set_uv2(Vector2(q.y if rail > 0.5 else net, -q.z if s < 0.0 else s))
			t.add_vertex(Vector3(q.x, 0.0, q.z) if rail > 0.5 else q)

	## A rope through these points
	func rope(ps: Array, r: float, key := "rope", sides := 8, tip := -1.0) -> void:
		thick = r * 20.0
		var way := (ps[1] - ps[0] as Vector3).normalized()
		var u := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
		var run := rng.randf() * 9.0
		var old := []
		for i in ps.size():
			var a: Vector3 = ps[maxi(i - 1, 0)]
			var b: Vector3 = ps[mini(i + 1, ps.size() - 1)]
			way = (b - a).normalized()
			u = (u - way * u.dot(way)).normalized()
			var v := way.cross(u)
			if i:
				run += (ps[i] as Vector3).distance_to(ps[i - 1])
			var rr := r if tip < 0.0 else lerpf(r, tip, i / float(ps.size() - 1))
			var ring := []
			for k in sides + 1:
				var o := u * cos(TAU * k / sides) + v * sin(TAU * k / sides)
				ring.append([ps[i] + o * rr, o, Vector2(k / float(sides), run)])
			if i:
				for k in sides:
					var q := [old[k], old[k + 1], ring[k + 1], ring[k]]
					quad(key, q.map(func(e: Array) -> Vector3: return e[0]), q.map(func(e: Array) -> Vector3: return e[1]), q.map(func(e: Array) -> Vector2: return e[2]))
			old = ring
		thick = 0.0

	## Turns of rope round a pole that runs along `axis`
	func turns(at: Vector3, axis: Vector3, r: float, rope_r: float, many: float, key := "rope", from := 0.0) -> Array:
		var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.BACK).normalized()
		var v := axis.cross(u)
		var ps := []
		var n := int(many * 18.0)
		for i in n + 1:
			var w := from + TAU * many * i / n
			ps.append(at + axis * rope_r * 2.02 * many * (i / float(n) - 0.5) + (u * cos(w) + v * sin(w)) * (r + rope_r * 0.9))
		rope(ps, rope_r, key, 7)
		return ps

	## The end of a rope that has worn through: its strands come apart
	func fray(at: Vector3, way: Vector3, r: float) -> void:
		for i in 15:
			var a := TAU * i / 15.0 + rng.randf() * 0.6
			var u := way.cross(Vector3.RIGHT if absf(way.x) < 0.8 else Vector3.UP).normalized()
			var o := u * cos(a) + way.cross(u) * sin(a)
			var far := rng.randf_range(0.05, 0.16)
			var ps := []
			for k in 5:
				var f := k / 4.0
				ps.append(at - way * 0.02 + o * r * (0.55 + 1.3 * f * f * rng.randf_range(0.6, 1.6)) + way * far * f + Vector3(0, -0.03 * f * f, 0))
			rope(ps, r * 0.26, "rope", 5, r * 0.05)

func _init(w: Node3D) -> void:
	world = w
	var base: float = w._soil(FROM.x, FROM.y) + 0.12
	position = Vector3(FROM.x, base, FROM.y)
	rise = w._soil(FROM.x, FROM.y - LEN) + 0.12 - base
	var fixed := _mats(71, false)
	hung = _mats(72, true)
	_end(fixed, 1.0)
	_end(fixed, -1.0)
	fixed.finish(self)
	_deck()
	_ropes()
	hung.mask = func(_p: Vector3) -> float: return 0.0
	_swing(hung.finish(self))
	_loose()
	loose = _swing(hung.finish(self))
	var new_ := _mats(73, false)
	_tie(new_)
	tied = new_.finish(self)
	coil = _coil()
	coil.transform = preload("res://scripts/bridge_work.gd").hung_at()
	add_child(body)
	_floor()
	add_child(deck)
	work = preload("res://scripts/bridge_work.gd").new(self)
	add_child(work)
	whole = false

func _tell(what: String, v: Variant) -> void:
	for m: Material in hung.mats.values():
		if m is ShaderMaterial:
			m.set_shader_parameter(what, v)

## The planks as something to walk on: level across, along the curve, with a short ramp down from each landing, and the nets at both sides
func _floor() -> void:
	var tops := [Vector2(LAND - 0.12, _boards(LAND - 0.12))]
	var s := LAND + 0.62
	while s < LEN - LAND - 0.62:
		tops.append(Vector2(s, _line1(s) + 0.052))
		s += 0.8
	tops.append(Vector2(LEN - LAND - 0.62, _line1(LEN - LAND - 0.62) + 0.052))
	tops.append(Vector2(LEN - LAND + 0.12, rise + _boards(LAND - 0.12)))
	var nets := PackedVector3Array()
	for i in tops.size() - 1:
		var a := Vector3(0, tops[i].y, -tops[i].x)
		var b := Vector3(0, tops[i + 1].y, -tops[i + 1].x)
		var way := (b - a).normalized()
		var turn := Basis(Vector3.RIGHT, Vector3.RIGHT.cross(way), -way)
		Timber.solid(deck, (a + b) * 0.5 - turn.y * 0.05, Vector3(1.10, 0.10, a.distance_to(b) + 0.02), turn)
		for x: float in [-1.0, 1.0]: # the nets: one smooth face on each side, so that he does not catch on a seam
			var g := Vector3(x * (HALF + 0.07), 0, 0)
			var low := Vector3(0, -0.3, 0)
			var high := Vector3(0, 1.8, 0)
			nets.append_array([a + g + low, b + g + low, b + g + high, a + g + low, b + g + high, a + g + high])
	var net := ConcavePolygonShape3D.new()
	net.backface_collision = true
	net.set_faces(nets)
	var both := CollisionShape3D.new()
	both.shape = net
	deck.add_child(both)
	for end: float in [1.0, -1.0]: # beside the landings, as far as the posts
		var o := Vector3.ZERO if end > 0.0 else Vector3(0, rise, -LEN)
		var low := o + Vector3(0, -0.16, end * 1.25) # up onto it from the snow
		var high := o + Vector3(0, _boards(-0.42), end * 0.42)
		var up := (high - low).normalized()
		var lies := Basis(Vector3.RIGHT, up.cross(Vector3.RIGHT) * -1.0, -up) if up.z < 0.0 else Basis(Vector3.LEFT, Vector3.LEFT.cross(up), -up)
		Timber.solid(deck, (low + high) * 0.5 - lies.y * 0.05, Vector3(0.84, 0.10, low.distance_to(high)), lies)
		for x: float in [-1.0, 1.0]:
			Timber.solid(deck, o + Vector3(x * 0.63, 0.7, -end * LAND * 0.5), Vector3(0.05, 1.7, LAND + 0.3), Basis(Vector3.UP, x * end * 0.09))
	var wall := BoxShape3D.new()
	wall.size = Vector3(1.3, 2.0, 0.08)
	edge.shape = wall
	edge.position = Vector3(0, 0.9, -LAND - 0.10)
	deck.add_child(edge)

## How high the top of the landing is, s metres out from the sill
static func _boards(s: float) -> float:
	return 0.087 - s * 0.153

## Where a point of the deck is now: s along it, x across it and y over it, as in the shader
func spot(s: float, x: float, y: float) -> Vector3:
	var f := s / LEN
	var hung_ := 1.0 - smoothstep(LEN - 9.0, LEN - 0.5, s)
	var free := hung_ * (1.0 - smoothstep(0.0, 1.0, mend * 2.3 - 1.3 * f))
	var a := 1.46 + 0.10 * sin(s * 0.83) + 0.07 * sin(s * 2.1 + 1.0)
	var over := (line(s) - snow(s)) / (2.0 * HALF)
	if over < 1.0:
		a = minf(a, asin(maxf(over, 0.0)))
	a = a * free + shiver * sin(s * 0.42 - beat) * hung_ * exp(-s * 0.03) * lerpf(0.35, 1.0, free)
	var out := Vector2(HALF, line(s)) + Vector2(-cos(a), -sin(a)) * (HALF - x) + Vector2(-sin(a), cos(a)) * y
	return Vector3(out.x, out.y, -s - 0.17 * hung_ * (1.0 - clampf(mend / 0.75 - 0.3333, 0.0, 1.0)) * clampf((HALF - x) / (2.0 * HALF), 0.0, 1.0))

## The snow on the slope under his end, as far as the cliff
static func snow(s: float) -> float:
	return -0.085 - 0.665 * s - 6.0 * maxf(0.0, s - 4.0)

## How far the deck has moved here from where it hangs at rest
func sway(s: float, x: float) -> Vector2:
	var f := clampf(s / LEN, 0.0, 1.0)
	var h := him.x / LEN
	var a := f / h
	var b := (1.0 - f) / (1.0 - h)
	var dip := maxf(0.0, (a + b - sqrt((a - b) * (a - b) + 0.006)) * 0.5)
	var free := smoothstep(0.022, 0.085, f) * smoothstep(0.022, 0.085, 1.0 - f)
	return Vector2(him.z * sin(PI * f), him.w * x * dip - him.y * dip) * free

## Whether he stands on the planks
func on_deck(p: Vector3) -> bool:
	var q := p - position
	return whole and absf(q.x) < HALF + 0.2 and q.z < -LAND and q.z > -LEN + LAND and absf(q.y - _line1(-q.z)) < 0.9

## It gives under his weight, and each step sets it swinging a little. His eyes go with it.
func _physics_process(dt: float) -> void:
	var p: CharacterBody3D = world.player
	if not p or not whole or p.global_position.distance_to(position + Vector3(0, 0, -LEN * 0.5)) > 160.0:
		return
	var q := p.global_position - position
	var there := on_deck(p.global_position)
	var f := clampf(-q.z / LEN, 0.02, 0.98)
	if there and absf(q.x) > 0.23: # kept off the nets here, because along them downhill the physics shook him
		p.global_position.x = position.x + clampf(q.x, -0.23, 0.23)
		p.velocity.x = 0.0
	him.x = f * LEN
	weighs = lerpf(weighs, 1.0 if there else 0.0, 1.0 - exp(-dt * 5.0))
	var speed := Vector2(p.velocity.x, p.velocity.z).length() if there else 0.0
	var n := floori((p.bob + PI / 2.0) / TAU)
	if n != foot:
		foot = n
		if speed > 0.35:
			var hard := smoothstep(0.3, 4.2, speed)
			var mid := sin(PI * f)
			kicks += Vector3(0.10 + 0.34 * hard, (0.16 + 0.26 * hard) * (1.0 if n % 2 else -1.0), (0.10 + 0.10 * hard) * (1.0 if n % 2 else -1.0)) * mid
			if world.sound and mid > 0.15 and randf() < 0.55:
				world.sound.play("rope", position + Vector3(0.5 if n % 2 else -0.5, _line1(him.x) + 0.6, -him.x), -7.0 + 4.0 * hard)
	speeds += kicks * minf(1.0, dt * 11.0) # not all at once: that would jolt him
	kicks *= 1.0 - minf(1.0, dt * 11.0)
	var wind := 0.10 * sin(Time.get_ticks_msec() * 0.00061) * sin(Time.get_ticks_msec() * 0.00023) # never quite still
	var rest := Vector3(DIP * 4.0 * f * (1.0 - f) * weighs, wind * 0.4, 0.0)
	var now := Vector3(him.y, him.z, him.w)
	var stiff := Vector3(46.0, 9.5, 24.0) # it bounces quicker than it swings
	var slows := Vector3(4.6, 1.5, 3.4)
	speeds += (stiff * (rest - now) - slows * speeds) * dt
	now += speeds * dt
	him = Vector4(him.x, now.x, clampf(now.y, -0.16, 0.16), clampf(now.z, -0.12, 0.12))
	_tell("him", him)
	var moved := sway(him.x, q.x) * weighs
	p.rides = Vector3(moved.x, moved.y, 0) * Vector3(world_sway(), 1, 1)

static func world_sway() -> float:
	return preload("res://scripts/settings.gd").sway()

func _swing(m: MeshInstance3D) -> MeshInstance3D:
	m.custom_aabb = AABB(Vector3(-3, -9, -LEN - 1), Vector3(6, 13, LEN + 3)) # the shader moves it
	return m

func _mats(seed_: int, hangs: bool) -> Mats:
	var t := Mats.new(world, seed_)
	t.wood("grey", "rough_wood", Color(0.66, 0.61, 0.55))
	var rope := ShaderMaterial.new()
	rope.shader = preload("res://shaders/old_rope.gdshader")
	rope.set_shader_parameter("noise_t", world.noise_tex)
	t.mats["rope"] = rope
	t.mats["end"] = world.whiten(t.mats["end"], 1.4) # snow on top of the posts
	var climbing := ShaderMaterial.new()
	climbing.shader = preload("res://shaders/rope.gdshader")
	climbing.set_shader_parameter("noise_t", world.noise_tex)
	climbing.set_shader_parameter("frost", 0.05)
	t.mats["climbing"] = climbing
	if not hangs:
		return t
	rope.set_shader_parameter("hangs", 1.0)
	var swinging := Shader.new() # snow on made things, moved the way the bridge hangs
	var code: String = preload("res://shaders/snowcap.gdshader").code
	code = code.replace('#include "white.gdshaderinc"', '#include "res://shaders/white.gdshaderinc"\n#include "res://shaders/bridge.gdshaderinc"')
	code = code.replace("void vertex() {", "void vertex() { hang(VERTEX, NORMAL, TANGENT, BINORMAL, UV2, COLOR.b);")
	code = code.replace("SPECULAR = 0.35;", "SPECULAR = mix(0.12, 0.35, snow);").replace("ROUGHNESS = mix(orm.g,", "ROUGHNESS = mix(max(orm.g, 0.85),") # low sun along the deck
	swinging.code = code
	for key: String in ["grey", "board", "dark", "cord"]:
		if t.mats[key] is ShaderMaterial:
			t.mats[key].shader = swinging
	for m: Material in t.mats.values():
		if m is ShaderMaterial:
			for q: Array in [["len", LEN], ["rise", rise], ["sag", SAG]]:
				m.set_shader_parameter(q[0], q[1])
	return t

## The height of the ropes under the planks, s metres from his side
func line(s: float) -> float:
	var f := s / LEN
	return rise * f - 4.0 * (SAG + 0.5 * (1.0 - mend)) * f * (1.0 - f)

## One end: a sill across the edge, two posts leaning back, a landing, and what holds them. `way` is 1 on his side.
func _end(t: Mats, way: float) -> void:
	var near := way > 0.0
	var o := Vector3.ZERO if near else Vector3(0, rise, -LEN)
	var on := Vector3(0, 0, -way) # out over the gorge
	t.mask = func(_p: Vector3) -> float: return 0.9
	var sill := o + Vector3(0, -0.147, 0)
	t.mask = func(_p: Vector3) -> float: return 0.45
	t.rod("log", sill - Vector3(1.02, 0, 0), sill + Vector3(0.99, 0.01, 0), 0.125, 0.115, 14, 0.5)
	t.mask = func(_p: Vector3) -> float: return 0.9
	Timber.solid_rod(body, sill - Vector3(1.02, 0, 0), sill + Vector3(0.99, 0, 0), 0.12)
	for x: float in [-1.0, 1.0]:
		var foot := o + Vector3(x * POST, -1.1, 0) - on * 0.20
		var top := o + Vector3(x * (POST + 0.03), 1.52, 0) - on * 0.42
		t.rod("log", foot, top, 0.125, 0.100, 14, 0.6)
		Timber.solid_rod(body, foot, top, 0.12)
		# a stake behind each post, and the rope that holds it back
		var at := o + Vector3(x * (POST + 0.55), 0, 0) - on * 2.9
		var ground: float = world._soil(position.x + at.x, position.z + at.z) - position.y
		var stake := Vector3(at.x, ground, at.z)
		t.rod("log", stake + Vector3(0, -0.7, 0) + on * 0.22, stake + Vector3(0, 0.46, 0) - on * 0.12, 0.085, 0.075, 12, 0.8)
		Timber.solid_rod(body, stake + Vector3(0, -0.4, 0), stake + Vector3(0, 0.46, 0), 0.08)
		var axis := (top - foot).normalized()
		var held := foot.lerp(top, 0.895)
		t.turns(held, axis, 0.106, 0.017, 3.0)
		var low := stake + Vector3(0, 0.17, 0)
		t.turns(low, Vector3(0, 1.0, 0), 0.084, 0.015, 3.0)
		var back := []
		for i in 13:
			var f := i / 12.0
			back.append((held - on * 0.10).lerp(low + on * 0.08, f) - Vector3(0, 0.07 * 4.0 * f * (1.0 - f), 0))
		t.rope(back, 0.015)
		# the ropes under the planks go round the sill, and are tied off
		t.turns(sill + Vector3(x * HALF, 0, 0), Vector3.RIGHT, 0.122, 0.021, 3.0)
		if near and x < 0.0:
			_stubs(t, sill, held, on)
			continue
		var a := (Vector3(x * (POST - 0.03), RAIL + 0.23, 0) if near else o + Vector3(x * (POST - 0.03), RAIL + 0.23, 0)) - on * 0.30
		t.rope([a - on * 0.02, a + on * 0.10], 0.017)
	# the landing: two logs over the sill, and boards across them
	t.rod("log", o + Vector3(-0.47, -0.042, 0) - on * 0.40, o + Vector3(0.45, -0.036, 0) - on * 0.40, 0.066, 0.060, 12, 0.4) # it rests on this one, and leans out a little
	for x: float in [-0.27, 0.27]:
		t.rod("log", o + Vector3(x, 0.079, 0) - on * 0.49, o + Vector3(x, -0.156, 0) + on * LAND, 0.052, 0.047, 10, 0.4)
	for k in 8:
		var s := lerpf(-0.42, LAND - 0.09, k / 7.0)
		var y := _boards(s) - 0.029
		var m := o + Vector3(t.rng.randf_range(-0.02, 0.02), y + 0.012, 0) + on * s
		var skew := on * t.rng.randf_range(-0.012, 0.012)
		t.mask = func(_p: Vector3) -> float: return 0.62 if k % 3 else 0.9
		t.board(["grey", "board", "grey"][k % 3], m - Vector3(0.405, 0, 0) - skew, m + Vector3(0.405, 0, 0) + skew, (Vector3.UP + on * 0.153).normalized(), 0.185, 0.034, 1.8)
	var lies := Basis(Vector3.RIGHT, -way * atan(0.153)) # way: it falls outwards at both ends
	Timber.solid(body, o + on * (LAND - 0.45) * 0.5 + Vector3(0, _boards((LAND - 0.45) * 0.5) - 0.07, 0), Vector3(0.82, 0.14, LAND + 0.45), lies)

## What is left of the two ropes on his side
func _stubs(t: Mats, sill: Vector3, held: Vector3, on: Vector3) -> void:
	var a := sill + Vector3(-HALF - 0.05, 0.13, 0)
	t.rope([a, a + on * 0.10 + Vector3(0, 0.0, 0), a + on * 0.20 + Vector3(-0.01, -0.04, 0), a + on * 0.27 + Vector3(-0.015, -0.12, 0)], 0.021)
	t.fray(a + on * 0.27 + Vector3(-0.015, -0.12, 0), Vector3(-0.1, -1, 0).normalized(), 0.021)
	var b := held + Vector3(0.09, -0.02, 0) + on * 0.07
	t.rope([b - on * 0.05, b + on * 0.04 - Vector3(0, 0.03, 0), b + on * 0.07 - Vector3(-0.01, 0.13, 0), b + on * 0.075 - Vector3(-0.015, 0.27, 0)], 0.017)
	t.fray(b + on * 0.075 - Vector3(-0.015, 0.27, 0), Vector3(0.05, -1, 0).normalized(), 0.017)

func _deck() -> void:
	var t := hung
	var s := LAND + 0.17
	var missing := 0
	while s < LEN - LAND - 0.10:
		s += STEP
		if s > LEN - LAND - 0.10:
			break
		if missing == 0 and s > 3.0 and s < LEN - 3.0 and t.rng.randf() < 0.10: # never two in a row: he can step over one
			missing = 1
			continue
		missing = 0
		planks.append(s)
		t.s = s
		var kind: String = ["grey", "grey", "grey", "board", "dark"][t.rng.randi() % 5]
		var over := Vector2(t.rng.randf_range(0.05, 0.13), t.rng.randf_range(0.05, 0.13))
		if t.rng.randf() < 0.07: # a corner has broken off
			over.x = -0.02
		var skew := t.rng.randf_range(-0.014, 0.014)
		var wide := t.rng.randf_range(0.135, 0.180)
		var y := 0.021 + 0.015
		var up := Vector3(0, 1, t.rng.randf_range(-0.05, 0.05)).normalized()
		var hangs := s < LEN - 6.0
		t.mask = func(_p: Vector3) -> float: return 0.12 if hangs else 0.85
		t.board(kind, Vector3(-HALF - over.x, y, -s - skew), Vector3(HALF + over.y, y, -s + skew), up, wide, t.rng.randf_range(0.026, 0.034), 2.2)
		for x: float in [-HALF, HALF]: # tied down on both sides, crosswise
			for c: float in [-1.0, 1.0]:
				var h := wide * 0.5 + 0.008
				t.rope([Vector3(x - 0.026 * c, -0.022, -s - h), Vector3(x - 0.026 * c, 0.055, -s - h), Vector3(x + 0.026 * c, 0.057, -s + h), Vector3(x + 0.026 * c, -0.022, -s + h), Vector3(x - 0.026 * c, -0.027, -s - h)], 0.0048, "rope", 4)
	t.s = -1.0

func _ropes() -> void:
	var t := hung
	var along := func(x: float, y: float, a: float, b: float, r: float) -> void:
		var ps := []
		var n := ceili((b - a) / 0.32)
		for i in n + 1:
			ps.append(Vector3(x, y, -lerpf(a, b, i / float(n))))
		t.rope(ps, r)
	t.mask = func(_p: Vector3) -> float: return 1.0
	along.call(HALF, 0.0, 0.0, LEN, 0.021)
	# the hand ropes come up to the posts at both ends
	var rail := func(x: float, a: float, b: float) -> void:
		var ps := []
		var n := ceili((b - a) / 0.32)
		for i in n + 1:
			var s := lerpf(a, b, i / float(n))
			ps.append(_rail(x, s))
		t.rope(ps, 0.017)
	t.rail = 0.5
	rail.call(HALF, -0.20, LEN + 0.20)
	_net(HALF, 0.6)
	t.rail = 0.0
	t.mask = func(p: Vector3) -> float: return 0.15 if p.z > -LEN + 6.0 else 1.0
	along.call(-HALF, 0.0, CUT, LEN, 0.021)
	t.rail = 1.0
	rail.call(-HALF, CUT + 0.35, LEN + 0.20)
	_net(-HALF, 2.0)
	t.rail = 0.0

## Where a hand rope is, before the bridge hangs
func _rail(x: float, s: float) -> Vector3:
	var end := 1.0 - smoothstep(-0.2, 2.6, minf(s, LEN - s))
	return Vector3(signf(x) * lerpf(HALF + 0.09, POST - 0.03, end), RAIL + 0.23 * end, -s)

## The net between a hand rope and the planks: one thin rope, up and down
func _net(x: float, from: float) -> void:
	var s := from
	var up := true
	while s < LEN - 0.9:
		var e := s + 0.46
		var low := Vector3(x + signf(x) * 0.012, 0.0, -(s if up else e))
		var high := _rail(x, e if up else s)
		hung.rope([low, low.lerp(high, 0.35) + Vector3(0, -0.006, 0), low.lerp(high, 0.7) + Vector3(0, -0.004, 0), high], 0.0075, "rope", 6)
		for q: Array in [[high, 0.017], [low, 0.021]]:
			if up or q[1] < 0.02:
				hung.turns(q[0], Vector3.FORWARD, q[1], 0.0075, 1.6)
		s = e
		up = not up

## The two ends that hang down where they wore through
func _loose() -> void:
	var t := hung
	t.mask = func(_p: Vector3) -> float: return 0.15
	t.rail = 1.0
	for q: Array in [[Vector3(-HALF, 0.0, -CUT), 0.62, 0.021], [_rail(-HALF, CUT + 0.35), 0.80, 0.017]]:
		var ps := []
		t.s = -q[0].z
		for i in 9:
			var f := i / 8.0
			ps.append(q[0] + Vector3(0.05 * sin(f * 3.0), q[1] * f, 0.10 * sin(f * 2.2)))
		t.rope(ps, q[2])
		t.fray(ps[8], Vector3(0, 1, 0.1).normalized(), q[2])
	t.s = -1.0
	t.rail = 0.0

## The climbing rope: from the loose ends to the sill and the post, there and back, and what is left of it hung over the post
func _tie(t: Mats) -> void:
	var low := Vector3(-HALF, _line1(CUT), -CUT)
	var sill := Vector3(-HALF, -0.147, 0)
	t.mask = func(_p: Vector3) -> float: return 0.0
	var eye := func(at: Vector3, way: Vector3, r: float) -> void: # the old rope is turned back on itself and bound: the new one goes through
		var ps := []
		var side := way.cross(Vector3.UP).normalized()
		for i in 17:
			var a := PI * i / 16.0
			ps.append(at + way * (sin(a) * 0.085) + side * cos(a) * 0.036)
		t.rope([at - way * 0.20 + side * 0.022] + ps + [at - way * 0.14 - side * 0.024], r)
		t.turns(at - way * 0.075, way, r * 1.9, 0.0055, 6.0, "climbing")
	var turns := func(from: Vector3, to: Vector3, wide: float) -> void:
		for k in 4:
			var x := (k - 1.5) * 0.0125
			var ps := []
			for i in 9:
				var f := i / 8.0
				ps.append(from.lerp(to, f) + Vector3(x * lerpf(0.9, wide, f), (0.004 if k % 2 else -0.004), 0))
			t.rope(ps, 0.0055, "climbing", 8)
	var on := Vector3(0, 0, 1)
	eye.call(low, on, 0.021)
	turns.call(low + on * 0.075, sill + Vector3(0, 0.133, -0.03), 1.4)
	t.turns(sill + Vector3(-0.115, 0, 0), Vector3.RIGHT, 0.122, 0.0055, 7.0, "climbing")
	t.turns(sill + Vector3(0.0, 0, 0), Vector3.RIGHT, 0.160, 0.0055, 5.0, "climbing")
	var r0 := _rail(-HALF, CUT + 0.35)
	r0.y += _line1(CUT + 0.35)
	var foot := Vector3(-POST, -1.1, 0.20)
	var top := Vector3(-POST - 0.03, 1.52, 0.42)
	var held := foot.lerp(top, 0.955)
	var way := (held - r0).normalized()
	eye.call(r0, way, 0.017)
	turns.call(r0 + way * 0.075, held + Vector3(0.09, 0, -0.06), 1.0)
	t.turns(held, (top - foot).normalized(), 0.103, 0.0055, 7.0, "climbing")

const RING := 9 # how many loops the coil has
## The coil: zero is the middle of its upper side, it hangs down -Y, and Z is across it. It goes over the post like a ring over a peg.
func _coil() -> MeshInstance3D:
	var t := _mats(74, false)
	t.mask = func(_p: Vector3) -> float: return 0.0
	for k in RING:
		var ps := []
		var a0 := t.rng.randf() * TAU
		var own := Vector2(cos(k * TAU / 7.0), sin(k * TAU / 7.0)) * (0.0118 if k < 7 else 0.0) + Vector2(0.004, 0.0) * float(k - 7) * float(k > 6)
		for i in 65:
			var a := TAU * i / 64.0
			var loose_ := 1.0 + 0.8 * smoothstep(-0.2, -1.0, cos(a)) # it spreads at the bottom
			var p := ring(a)
			var out := Vector3(0, cos(a), sin(a))
			ps.append(p + out * own.x * loose_ + Vector3(1, 0, 0) * own.y * loose_ + out * 0.004 * sin(a * 3.0 + a0) * sin(a * 0.5))
		t.rope(ps, 0.0055, "climbing", 7)
	# bound with a few turns of its own end
	var p := ring(PI * 0.82)
	var way := (ring(PI * 0.82 + 0.1) - ring(PI * 0.82 - 0.1)).normalized()
	t.turns(p, way, 0.0235, 0.0055, 5.0, "climbing")
	return t.finish(self)

## The middle of the coil's bundle, round from its upper side: a drop, wide enough for the post and the old rope on it
static func ring(a: float) -> Vector3:
	return Vector3(0, (cos(a) - 1.0) * 0.300, sin(a) * (0.172 - 0.034 * smoothstep(0.2, -1.0, cos(a))))

func _line1(s: float) -> float: # the line when it is mended
	var f := s / LEN
	return rise * f - 4.0 * SAG * f * (1.0 - f)
