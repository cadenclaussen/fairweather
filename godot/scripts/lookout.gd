extends "res://scripts/men.gd"
## A lookout seen from close by, in the fog of Day 3 (over_ice.gd moves him). Each boot is planted in the world until its next step,
## also when he stops, turns round or stands again: nothing slides. `head_for` and `want` are where he goes and how fast, `face` which way he
## turns when he stands, `heeds` what he looks at, and `aim` brings the rifle to his shoulder (only the first man does).

const GAINS := 1.1 # metres a second, a second
const TURNS := 0.85 # radians a second, walking
const SWING := 0.62 # the moment of a stride when the boot leaves the ground (_step() in men.gd)
const FIRST := 0.40 # how far ahead of him it comes down
const APART := 0.082
const REACHES := 1.15 # how far round he can look without turning his body
var head_for := Vector2.INF
var want := 0.0
var speed := 0.0
var face := INF # as rotation.y
var heeds := Vector3.INF
var aim := 0.0
var aims_to := 0.0
var spin := 0.0 # how fast he turns
var boots: Array[Dictionary] = []
var treads := Callable() # called for each boot that comes down, with where

## Puts him here, standing
func stand(at: Vector3, yaw: float) -> void:
	position = at
	rotation.y = yaw
	face = yaw
	speed = 0.0
	want = 0.0
	walks = 0.0
	boots.clear()
	for i in 2:
		boots.append(_stance(i).merged({"y": 0.0, "toes": 0.0, "up": -1.0}))

## Already walking, as he comes out of the fog
func walk_in(at: Vector3, to: Vector2, pace: float) -> void:
	var way := (to - Vector2(at.x, at.z)).normalized()
	stand(at, atan2(way.x, way.y))
	head_for = to
	want = pace
	speed = pace
	walks = 1.0
	for i in 2:
		var t := fposmod(gait / STRIDE + 0.5 * i, 1.0)
		var s := _step(t)
		var p := _out(Vector2(_side(i) * APART, FIRST - minf(t, SWING) * STRIDE))
		boots[i] = {"x": p.x, "z": p.y, "yaw": yaw_out(i), "y": s.y, "toes": s.z, "up": -1.0}

func _side(i: int) -> float:
	return 1.0 if i == 0 else -1.0

func yaw_out(i: int) -> float:
	return rotation.y + 0.10 * _side(i)

func _out(p: Vector2) -> Vector2:
	var q := Vector3(p.x, 0, p.y).rotated(Vector3.UP, rotation.y)
	return Vector2(position.x + q.x, position.z + q.z)

## Where this boot belongs when he stands
func _stance(i: int) -> Dictionary:
	var f: Vector3 = FEET[which][i]
	var p := _out(Vector2(f.x, f.y))
	return {"x": p.x, "z": p.y, "yaw": rotation.y + f.z * _side(i)}

func moving() -> bool:
	return want > 0.0 or speed > 0.04

func _process(dt: float) -> void:
	if boots.is_empty():
		stand(position, rotation.y)
	_go(dt)
	_step_on(dt)
	aim = move_toward(aim, aims_to, dt / 0.75)
	_look_round(dt)
	super(dt)

func _go(dt: float) -> void:
	var to := rotation.y
	if want > 0.0 and head_for != Vector2.INF:
		var way := head_for - Vector2(position.x, position.z)
		if way.length() > 0.3:
			to = atan2(way.x, way.y)
	elif face != INF:
		to = face
	var off := angle_difference(rotation.y, to)
	# he stands before he turns far: first round, then off
	var goes := want if absf(off) < 0.9 or speed > 0.3 else 0.0
	if speed <= 0.0 and boots.any(func(b: Dictionary) -> bool: return b.up >= 0.0):
		goes = 0.0 # both boots are down before he sets off
	speed = move_toward(speed, goes, GAINS * dt)
	var most := TURNS if moving() else 1.15
	spin = move_toward(spin, clampf(off * 2.6, -most, most), 2.6 * dt)
	rotation.y += spin * dt
	if speed > 0.0:
		if speed <= GAINS * dt * 1.01 and goes > 0.0:
			gait = (ceilf(gait / STRIDE) + 0.78) * STRIDE # the left boot goes first, and he stands on the right one
		position += Vector3(sin(rotation.y), 0, cos(rotation.y)) * speed * dt
		gait += speed * dt
	walks = smoothstep(0.02, 0.75, speed)

func _step_on(dt: float) -> void:
	for i in 2:
		var b := boots[i]
		var t := fposmod(gait / STRIDE + 0.5 * i, 1.0)
		if moving() and speed > 0.0:
			if b.up < 0.0 and t >= SWING:
				_lift(b, "stride" if t < 0.74 else "late", t) # with too little of the stride left it takes its own time
			elif b.up >= 0.0 and b.how == "shuffle":
				_lift(b, "late", t) # he sets off while it was being put down
			if b.up >= 0.0:
				# where it comes down, or came down if it is late: one place on the ice
				var p := _out(Vector2(_side(i) * APART, FIRST + ((1.0 - t) if t >= SWING else -t) * STRIDE))
				if b.how == "late":
					_settle(b, dt, {"x": p.x, "z": p.y, "yaw": yaw_out(i)})
				elif t < SWING:
					_down(b)
				else:
					b.up = clampf((t - b.t0) / (1.0 - b.t0), 0.0, 1.0)
					_swing(b, p, yaw_out(i), _step(0.0))
			else:
				var s := _step(t)
				var k := walks
				b.y = move_toward(b.y, s.y * k, dt * 1.2)
				b.toes = move_toward(b.toes, s.z * k, dt * 7.0)
		else:
			if b.up >= 0.0 and b.how != "shuffle":
				_lift(b, "shuffle", 0.0) # he has stopped with it in the air
			if b.up >= 0.0:
				_settle(b, dt, _stance(i))
			else:
				b.y = move_toward(b.y, 0.0, dt * 0.5)
				b.toes = move_toward(b.toes, 0.0, dt * 3.0)
				var to := _stance(i)
				var much := Vector2(to.x - b.x, to.z - b.z).length() + 0.22 * absf(angle_difference(b.yaw, to.yaw))
				if much > (0.085 if absf(spin) < 0.1 else 0.13) and boots[1 - i].up < 0.0 and much >= _much(1 - i):
					_lift(b, "shuffle", 0.0)

func _much(i: int) -> float:
	var to := _stance(i)
	return Vector2(to.x - boots[i].x, to.z - boots[i].z).length() + 0.22 * absf(angle_difference(boots[i].yaw, to.yaw))

func _lift(b: Dictionary, how: String, t: float) -> void:
	b.merge({"how": how, "t0": t, "up": 0.0, "fx": b.x, "fz": b.z, "fyaw": b.yaw, "fy": b.y, "ftoes": b.toes}, true)

func _down(b: Dictionary) -> void:
	b.up = -1.0
	if treads.is_valid():
		treads.call(Vector3(b.x, position.y, b.z))

func _swing(b: Dictionary, p: Vector2, yaw: float, land: Vector3) -> void:
	var u: float = b.up
	var e := lerpf(u, smoothstep(0.0, 1.0, u), 0.75)
	b.x = lerpf(b.fx, p.x, e)
	b.z = lerpf(b.fz, p.y, e)
	b.yaw = lerp_angle(b.fyaw, yaw, e)
	b.y = lerpf(b.fy, land.y * walks, smoothstep(0.0, 0.75, u)) + 0.035 * sin(PI * u)
	b.toes = lerpf(b.ftoes, land.z * walks, smoothstep(0.0, 0.85, u))

## A short step to where the boot belongs
func _settle(b: Dictionary, dt: float, to: Dictionary) -> void:
	b.up = minf(1.0, b.up + dt / 0.52)
	_swing(b, Vector2(to.x, to.z), to.yaw, Vector3.ZERO)
	if b.up >= 1.0:
		_down(b)

## The boots where they are in the world. Rolling over heel and ball, the ankle moves although the sole does not.
func _feet() -> Array[Transform3D]:
	if boots.is_empty():
		stand(position, rotation.y)
	var feet: Array[Transform3D] = []
	under = 0.0
	var tall: float = aims._at("foot.L").y + SOLE
	for i in 2:
		var b := boots[i]
		var p := (Vector3(b.x - position.x, 0, b.z - position.z)).rotated(Vector3.UP, -rotation.y)
		var yaw: float = b.yaw - rotation.y
		var way := Vector3(sin(yaw), 0, cos(yaw))
		if b.up < 0.0: # on the ground it turns round its heel or its ball
			var on := -0.055 if b.toes > 0.0 else 0.135
			p += way * (on - on * cos(b.toes) - tall * sin(b.toes))
			p.y = tall * cos(b.toes) - on * sin(b.toes) - tall
		else:
			p.y = b.y
		feet.append(Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -b.toes), p + Vector3.UP * tall))
	return feet

func _look_round(dt: float) -> void:
	var to := 0.0
	if heeds != Vector3.INF:
		var q := heeds - position
		to = clampf(angle_difference(rotation.y, atan2(q.x, q.z)), -REACHES, REACHES)
	turn = lerpf(turn, to * (1.0 - 0.8 * aim), 1.0 - exp(-dt * 4.0))

## The first man brings it up to his right shoulder
func _carry(m: Transform3D, down: float, beat: float, twist: float) -> void:
	if which != 0 or aim <= 0.0:
		super(m, down, beat, twist)
		return
	var k := smoothstep(0.0, 1.0, aim)
	var at := (m * Vector3(0.000, 1.255 - 0.03 * walks, 0.255 - 0.02 * walks)).lerp(m * Vector3(-0.118, 1.448, 0.225), k)
	at += m.basis * Vector3(0, -0.02, 0.07) * sin(PI * k) # out and round, not through his chest
	var way := (m.basis * Vector3(0.76, lerpf(-0.55, -0.80, walks), 0.34)).normalized().slerp((m.basis * Vector3(0.10, -0.015, 1.0)).normalized(), k)
	_rifle(at, way, Vector3(0.25, 0.55, 0.80).slerp(Vector3.UP, k), NECK)
	_hold(".R", NECK, Vector3(0.05, -0.75, -0.65).slerp(Vector3(0.85, -0.45, 0.0), k))
	_hold(".L", WOOD, Vector3(-0.15, 0.95, -0.30).slerp(Vector3(-0.25, 0.97, 0.0), k))

func _head(m: Transform3D, down: float) -> void:
	super(m, down)
	if aim > 0.0: # his cheek comes down to the stock
		var i := skel.find_bone("head")
		var at := skel.get_bone_global_pose(i)
		at.basis = Basis(Vector3.BACK, 0.20 * smoothstep(0.3, 1.0, aim)) * Basis(Vector3.UP, -0.08 * aim) * at.basis
		skel.set_bone_global_pose(i, at)
