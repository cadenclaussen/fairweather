extends Node3D
## How something that hunts Wren behaves: a stand-in made of sacking for now (practice.gd), and the wolves later. This is only
## the mind. What it looks like reads `low`, `leap`, `lean`, `limp` and `speed`, and follows.
## It circles, and holds back while he looks at it. Then it comes in, drops low and growls, and lunges where he stood.
## A cut during the lunge turns it away. Too early only grazes it, and it bites. A lunge that misses leaves its side open.

signal bit(side: float)
signal growled
signal beaten
enum {CIRCLE, CREEP, TELL, LUNGE, OPEN, REEL, LEAVE}
const NEAR := 4.3 # metres: where it stops to lunge
const RING := 6.2 # how far away it circles
const TELLS := 0.80 # seconds of warning
const LEAPS := 0.52 # seconds in the air
const FAST := 9.4 # metres a second in the lunge
const BITES := 0.85 # metres
const TOUGH := 3.0 # good cuts until it has had enough
var world: Node3D
var player: CharacterBody3D
var state := CIRCLE
var t := 0.0 # seconds in this state
var wait := 2.0 # seconds until it tries
var wound := 0.0
var way := Vector3.ZERO # of the lunge
var turn := 1.0 # which way round it circles
var done := false # it has bitten, or been rolled past
var slip := Vector3.ZERO # how it slides after a lunge or a cut
var opens := 0.0
var watched := false
# for its looks, from 0 to 1
var low := 0.0
var leap := 0.0
var lean := 0.0
var limp := 0.0
var speed := 0.0

func _init(w: Node3D) -> void:
	world = w
	player = w.player

func _ready() -> void:
	add_to_group("foes")
	wait = randf_range(1.6, 3.0)
	turn = 1.0 if randf() < 0.5 else -1.0

func middle() -> Vector3:
	return global_position + Vector3.UP * (0.55 + leap * 0.35)

func flying() -> bool:
	return state == LUNGE

func open() -> bool:
	return state == OPEN and done

func _to_him() -> Vector3:
	return (player.global_position - global_position) * Vector3(1, 0, 1)

func _go(s: int) -> void:
	state = s
	t = 0.0

func _others() -> Array:
	return get_tree().get_nodes_in_group("foes").filter(func(f: Node3D) -> bool: return f != self and f.state != LEAVE)

## Only one comes at a time
func _my_turn() -> bool:
	return not _others().any(func(f: Node3D) -> bool: return f.state in [CREEP, TELL, LUNGE, OPEN])

func _process(dt: float) -> void:
	t += dt
	var to := _to_him()
	var far := to.length()
	var ahead: Vector3 = -player.global_basis.z
	watched = far > 0.1 and (-to).angle_to(ahead) < 0.50
	var move := Vector3.ZERO
	var face := to
	match state:
		CIRCLE:
			var others := _others()
			var side := to.cross(Vector3.UP).normalized() * turn
			var ring := RING + (0.8 if watched else 0.0)
			move = side * (1.0 if watched and others else 1.9) + to.normalized() * clampf((far - ring) * 1.4, -2.6, 3.4)
			for f: Node3D in others: # one keeps his eyes while the other goes round behind
				var apart := (global_position - f.global_position) * Vector3(1, 0, 1)
				if apart.length() < 5.0:
					turn = signf(apart.dot(to.cross(Vector3.UP))) if apart.dot(to.cross(Vector3.UP)) != 0.0 else turn
			face = move if not watched else to
			wait -= dt * (0.35 if watched and others else 0.8 if watched else 1.3)
			if wait <= 0.0 and _my_turn():
				_go(CREEP)
		CREEP:
			move = to.normalized() * (3.0 if far > NEAR else -1.5)
			if absf(far - NEAR) < 0.35 or t > 4.0:
				growled.emit()
				_go(TELL)
		TELL:
			if t >= TELLS:
				_lunge()
		LUNGE:
			move = way * FAST
			face = way
			if not done and far < BITES:
				done = true
				if player.rolling <= 0.0:
					opens = 0.45 # it lets go and springs back
					slip = -way * 3.0
					bit.emit(signf(way.cross(ahead).y))
					_go(OPEN)
					done = false
			elif t >= LEAPS:
				done = done or player.rolling > 0.0 or far < 2.2
				opens = 1.9 if done else 0.5
				slip = way * 3.2
				_go(OPEN)
		OPEN:
			move = slip
			slip *= exp(-dt * 5.0)
			face = -global_basis.z.rotated(Vector3.UP, 0.0)
			if t >= opens:
				_back_off(randf_range(1.8, 3.4))
		REEL:
			move = slip
			slip *= exp(-dt * 3.2)
			if t > 1.0:
				_back_off(randf_range(2.4, 4.0))
		LEAVE:
			move = -to.normalized() * 2.2
			face = move
			if t > 7.0:
				queue_free()
	_step(move, face, dt)

func _lunge() -> void:
	way = _to_him().normalized()
	done = false
	_go(LUNGE)

func _back_off(seconds: float) -> void:
	wait = seconds
	turn = -turn if randf() < 0.4 else turn
	_go(CIRCLE)

func _step(move: Vector3, face: Vector3, dt: float) -> void:
	var slower := 1.0 - 0.35 * limp if state != LUNGE else 1.0
	var p := global_position + move * slower * dt
	global_position = Vector3(p.x, world.height(p.x, p.z), p.z)
	speed = lerpf(speed, move.length() * slower, 1.0 - exp(-dt * 8.0))
	if face.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-face.x, -face.z), 1.0 - exp(-dt * (14.0 if state == LUNGE else 6.0)))
	low = move_toward(low, 1.0 if state == TELL else 0.35 if state == CREEP else 0.0, dt * (7.0 if state == LUNGE else 3.5))
	leap = sin(clampf(t / LEAPS, 0.0, 1.0) * PI) if state == LUNGE else move_toward(leap, 0.0, dt * 6.0)
	lean = move_toward(lean, 1.0 if state == REEL and t < 0.5 else 0.0, dt * (9.0 if state == REEL else 2.0))
	limp = clampf(wound / TOUGH, 0.0, 1.0)

## The knife has reached it
func cut_by(power: float, deep: bool) -> void:
	var hit := power
	match state:
		LUNGE, OPEN:
			pass
		TELL: # too early: it only grazes, and it comes
			wound += power * 0.25
			_lunge()
			return
		_:
			hit = power * 0.5
	wound += hit
	var side := _to_him().normalized().cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	slip = (-_to_him().normalized() * 0.8 + side) * (4.5 if deep else 3.6)
	if wound >= TOUGH - 0.01:
		remove_from_group("foes")
		beaten.emit()
		_go(LEAVE)
	else:
		_go(REEL)
