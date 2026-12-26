extends Node3D
## How something that hunts Wren behaves: the wolves (wolf.gd), and a stand-in made of sacking to practise on (practice.gd).
## This is only the mind. What it looks like reads `low`, `leap`, `lean`, `limp` and `speed`, and follows.
## It circles, and holds back while he looks at it. Then it comes in, drops low and growls, and lunges where he stood.
## Every cut that reaches it counts and stops it, whatever it is doing, and three kill it. A lunge that misses leaves its side open.
## It is slower than he is when he runs, and gives up once he has left it behind (the user, 2026-12-24: they were far too hard).
## It goes round trees, and scare() sends it away.
## It only walks the way its body points, and turns to go another way: sliding sideways looked really weird (the user, 2026-12-24).

signal bit(side: float)
signal growled
signal beaten
signal cut(deep: bool)
enum {CIRCLE, CREEP, TELL, LUNGE, OPEN, REEL, LEAVE, STALK, DEAD}
const NEAR := 3.3 # metres: where it stops to lunge
const RING := 5.4 # how far away it circles
const TELLS := 1.0 # seconds of warning
const LEAPS := 0.52 # seconds in the air
const FAST := 7.2 # metres a second in the lunge
const BITES := 0.85 # metres
const TOUGH := 3.0 # cuts that kill it
const CHASE := 3.7 # metres a second at most, when it is not in the air. He runs 4.2 (player.gd)
const TURNS := 2.6 # radians a second at most, on its feet
const LOST := 15.0 # metres: further away than this for a few seconds, and it gives up
const Solid := preload("res://scripts/solid.gd")
const POSTS := [[0.32, 0.17, 0.28, 0.85], [-0.36, 0.16, 0.28, 0.85], [0.68, 0.10, 0.45, 0.85]] # a wolf, see solid.gd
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
var follow := Vector3.ZERO # while it stalks him: where it wants to be, seen from him
var fled := 0.0 # how fast he runs from it
var turned := 0.0 # seconds since it changed the way it circles
var behind := 0.0 # seconds he has been far away
var hurry := 4.0 # metres a second when it leaves
var along := 0.0 # which side of a building it goes round by (solid.gd)
var round_it := 0.0 # which way it is going round something, in radians

func _init(w: Node3D) -> void:
	world = w
	player = w.player

func _ready() -> void:
	add_to_group("foes")
	wait = randf_range(1.6, 3.0)
	turn = 1.0 if randf() < 0.5 else -1.0

func middle() -> Vector3:
	return global_position + Vector3.UP * (0.55 + leap * 0.35)

## How high the ground is, or the ice
func ground(x: float, z: float) -> float:
	var h: float = world.height(x, z)
	return maxf(h, world.lake.TOP) if world.get("lake") else h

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
	return get_tree().get_nodes_in_group("foes").filter(func(f: Node3D) -> bool: return f != self and not f.state in [LEAVE, STALK, DEAD])

## Only one comes at a time
func _my_turn() -> bool:
	return not _others().any(func(f: Node3D) -> bool: return f.state in [CREEP, TELL, LUNGE, OPEN])

func _process(dt: float) -> void:
	t += dt
	if state == DEAD:
		speed = 0.0
		return
	var to := _to_him()
	var far := to.length()
	var ahead: Vector3 = -player.global_basis.z
	watched = far > 0.1 and (-to).angle_to(ahead) < 0.50
	var v := player.velocity * Vector3(1, 0, 1)
	var away := v.dot(to.normalized())
	fled = lerpf(fled, maxf(0.0, away), 1.0 - exp(-dt * 6.0))
	behind = behind + dt if far > LOST and state in [CIRCLE, CREEP] else 0.0
	if behind > 3.0:
		scare(3.0)
	var move := Vector3.ZERO
	var face := to
	match state:
		STALK:
			var there := player.global_position + follow - global_position
			there.y = 0.0
			move = there.limit_length(1.0) * clampf(there.length() * 0.7, 0.0, 2.2 + v.length() * 1.3)
			move = move if there.length() > 1.5 else Vector3.ZERO
			face = move if move.length() > 1.0 else to
		CIRCLE:
			var others := _others()
			turned += dt
			for f: Node3D in others: # one keeps his eyes while the other goes round behind
				var apart := (global_position - f.global_position) * Vector3(1, 0, 1)
				var best := signf(apart.dot(to.cross(Vector3.UP)))
				if apart.length() < 5.0 and best != 0.0 and best != turn and turned > 3.5:
					turn = best
					turned = 0.0
			# along the circle, drifting in or out. Its head does the watching (wolf.gd)
			var ring := RING + (0.8 if watched else 0.0)
			var side := to.cross(Vector3.UP).normalized() * turn
			var pace := lerpf(1.1 if watched and others else 1.6, CHASE, smoothstep(1.0, 4.0, absf(far - ring)))
			move = (side + to.normalized() * clampf((far - ring) * 0.6, -1.2, 2.5)).normalized() * pace
			face = move
			wait -= dt * (0.35 if watched and others else 0.8 if watched else 1.3)
			if wait <= 0.0 and _my_turn():
				_go(CREEP)
		CREEP:
			var near := NEAR
			move = to.normalized() * minf(2.4 + fled, CHASE) if far > near else Vector3.ZERO
			if far < near + 0.35 and (-global_basis.z).angle_to(to) < 0.45:
				growled.emit()
				_go(TELL)
		TELL:
			move = to.normalized() * fled * 0.35 # he can back away from it
			if t >= TELLS:
				_lunge()
		LUNGE:
			move = way * FAST
			face = way
			if not done and far < BITES:
				done = true
				if player.rolling <= 0.0:
					opens = 1.1 # it lets go, and stands within reach for a moment
					slip = -way * 2.0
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
				_back_off(randf_range(3.0, 4.5))
		REEL:
			move = slip
			slip *= exp(-dt * 3.2)
			if t > 1.0:
				_back_off(randf_range(3.0, 4.5))
		LEAVE:
			move = -to.normalized() * hurry
			face = move
			if t > 7.0 and far > 45.0 or t > 25.0:
				queue_free()
	_step(move, face, dt)

func _lunge() -> void:
	way = _to_him().normalized()
	done = false
	_go(LUNGE)

func _back_off(seconds: float) -> void:
	wait = seconds
	_go(CIRCLE)

func _step(move: Vector3, face: Vector3, dt: float) -> void:
	var faced := rotation.y
	var slower := 1.0 - 0.35 * limp if state != LUNGE else 1.0
	if move.length() > 0.3:
		if state in [CIRCLE, CREEP, LEAVE, STALK]:
			var found := Solid.way(world, global_position, move.normalized(), 1.3 + move.length() * 0.2, 0.2, 0.55, along, _to_him().length() if state == CREEP else 3.0)
			along = found[1]
			move = found[0] * move.length()
		move = _round(move)
	var walks := state in [CIRCLE, CREEP, LEAVE, STALK]
	if walks and face.length() > 0.05:
		var to := atan2(-move.x, -move.z) if move.length() > 0.3 else atan2(-face.x, -face.z)
		rotation.y = rotate_toward(rotation.y, to, TURNS * (1.5 if state == LEAVE else 1.0) * dt)
		# it goes where it points, and slows down in a sharp turn
		move = -global_basis.z * Vector3(1, 0, 1) * move.length() * lerpf(0.25, 1.0, clampf(cos(angle_difference(rotation.y, to)), 0.0, 1.0)) if move.length() > 0.3 else Vector3.ZERO
	var p := Solid.stop(world, global_position, global_position + move * slower * dt, rotation.y, POSTS, true) # not its shoulders and its nose either
	global_position = Vector3(p.x, ground(p.x, p.z), p.z)
	speed = lerpf(speed, move.length() * slower, 1.0 - exp(-dt * 8.0))
	if not walks and face.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-face.x, -face.z), 1.0 - exp(-dt * (14.0 if state == LUNGE else 6.0)))
	rotation.y = Solid.turned(world, global_position, faced, rotation.y, POSTS, true)
	low = move_toward(low, 1.0 if state == TELL else 0.35 if state == CREEP else 0.0, dt * (7.0 if state == LUNGE else 3.5))
	leap = sin(clampf(t / LEAPS, 0.0, 1.0) * PI) if state == LUNGE else move_toward(leap, 0.0, dt * 6.0)
	lean = move_toward(lean, 1.0 if state == REEL and t < 0.5 else 0.0, dt * (9.0 if state == REEL else 2.0))
	limp = clampf(wound / TOUGH, 0.0, 1.0)

## The same way, or round what stands in it
func _round(move: Vector3) -> Vector3:
	var far := 0.75 + move.length() * 0.16
	if state == LUNGE: # it does not swerve in the air
		if _blocked(move.normalized() * 0.7):
			done = true
			opens = 1.6
			slip = Vector3.ZERO
			world.sound.play("thud", global_position)
			_go(OPEN)
			return Vector3.ZERO
		return move
	if not _blocked(move.normalized() * far):
		round_it = move_toward(round_it, 0.0, 0.05)
		return move if absf(round_it) < 0.2 or _blocked(move.normalized().rotated(Vector3.UP, round_it) * far) else move.rotated(Vector3.UP, round_it)
	var first := signf(round_it) if round_it != 0.0 else turn
	for angle: float in [0.5, 0.9, 1.4, 2.0]:
		for side: float in [first, -first]:
			if not _blocked(move.normalized().rotated(Vector3.UP, side * angle) * far):
				round_it = side * angle
				return move.rotated(Vector3.UP, round_it)
	return Vector3.ZERO

## Whether a trunk, a rock or the wreck stands this way
func _blocked(way_to: Vector3) -> bool:
	var from := global_position + Vector3.UP * 0.55
	var to := global_position + way_to
	to.y = ground(to.x, to.z) + 0.55
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = Solid.MASK
	q.exclude = Solid.beside(player)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit and hit.normal.y < 0.7

## It has had enough: the fire, or too many cuts
func scare(fast := 6.6) -> void:
	if state == LEAVE:
		return
	remove_from_group("foes")
	hurry = fast
	_go(LEAVE)

## The knife has reached it
func cut_by(power: float, deep: bool) -> void:
	wound += maxf(power, 1.0) # tired cuts are slower, but not worth less. (At 0.99 it took four to kill it, not three)
	cut.emit(deep)
	var side := _to_him().normalized().cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	slip = (-_to_him().normalized() + side * 0.25) * (3.6 if deep else 2.8)
	if wound >= TOUGH - 0.01:
		remove_from_group("foes")
		_go(DEAD)
		beaten.emit()
	else:
		_go(REEL)
