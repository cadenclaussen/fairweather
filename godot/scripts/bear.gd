extends Node3D
## The black bear that lives in the den (scripts/den.gd), as something that thinks: what it looks like is beast.gd.
## Left alone it is no danger. It warns him first, as real bears do: it stands up to see him, then huffs and slaps the ground, and
## the first time it charges it stops short. If he backs away without running it lets him go. If he runs, comes closer or stays, it attacks.
## It fights with its paws (one to three blows in a row, and it turns quickly), its teeth (short and fast), a charge that he has to roll
## out of, and by rearing up and coming down on him. Each has its own sign beforehand. After a charge or a slam that missed it is open, and
## he cuts deep. It is not stopped by every cut like a wolf: only by a deep one, or when it has had enough of them (docs/survival.md).
## It never goes far from its den, and he can always leave it behind that way.

signal hits(harm: float, side: float, how: String)
signal beaten
signal cut(deep: bool)
signal says(what: String) # huff, growl, roar, clack, slap
const Beast := preload("res://scripts/beast.gd")
const Spill := preload("res://scripts/spill.gd")
enum {CALM = 40, LOOK, WARN, BLUFF, NEAR, SWIPE, BITE, TELL, CHARGE, REAR, SLAM, OPEN, REEL, HOME, DEAD}
const TOUGH := 14.0 # an ordinary cut counts 1, a deep one 2
const SEES := 24.0 # metres: it notices him
const WARNS := 15.0
const CLOSE := 7.5 # nearer than this and it does not wait any longer
const LEASH := 34.0 # how far from its den it follows him
const HARM := {"swipe": 0.20, "bite": 0.16, "charge": 0.30, "slam": 0.36}
# seconds of warning before each
const TELLS := {"swipe": 0.40, "again": 0.27, "bite": 0.30, "charge": 0.90, "slam": 0.95}
var world: Node3D
var player: CharacterBody3D
var beast: Beast
var den := Vector3.ZERO
var state := CALM
var t := 0.0
var wound := 0.0
var angry := false # it has decided
var bluffed := false
var patience := 0.0 # seconds he has stayed too near
var speed := 0.0
var turn_rate := 0.0
var way := Vector3.ZERO
var done := false # this blow has landed, or can no longer
var paw := 0 # 0 left, 1 right
var blows := 0
var opens := 0.0
var missed := false
var slip := Vector3.ZERO
var rest := 0.0 # seconds until it attacks again
var last := ""
var since_cut := 0.0 # what it has taken since it last staggered
var round_side := 1.0
var goal := Vector3.INF # where it ambles to
var busy_with := ""
var next := 2.0
var was_far := 99.0
var gone := 0.0
var cuts := PackedVector4Array()
var ways := PackedVector4Array()
var outs := PackedVector3Array()
var held_by := PackedInt32Array()
var flows := PackedFloat32Array()
var hurts := 0
var skin: Array[ShaderMaterial] = []
var spots := [] # [where on it, which way the skin faces, which joint]
var spill: Node3D
var drip := 0.0
var pooled := false
var mouth := 0.0
var talk := 0.0

func _init(w: Node3D, home: Vector3) -> void:
	world = w
	player = w.player
	den = home

func _ready() -> void:
	beast = Beast.new("bear", world, 1.14, true)
	add_child(beast)
	spill = Spill.of(world)
	skin = beast.fur()
	cuts.resize(8)
	ways.resize(8)
	outs.resize(8)
	held_by.resize(8)
	flows.resize(8)
	outs.fill(Vector3.UP)
	var a := beast.body.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var much: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	for i in range(0, points.size(), 3):
		var most := i * 4
		for k in range(i * 4, i * 4 + 4):
			if much[k] > much[most]:
				most = k
		if points[i].y > 0.34:
			spots.append([points[i], a[Mesh.ARRAY_NORMAL][i], joints[most]])

# ---------- for the knife

func _spine(k: float) -> Vector3:
	return beast.where("hips").lerp(beast.where("head"), k)

## The part of it that is nearest to him
func middle() -> Vector3:
	var a := beast.where("hips")
	var b := beast.where("head")
	var p := player.global_position + Vector3.UP * 1.2
	var k := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.01), 0.0, 1.0)
	var at := a.lerp(b, k)
	return at + (p - at).limit_length(0.30)

func flying() -> bool:
	return state == CHARGE

func open() -> bool:
	return state == OPEN and missed

## How far his chest is from its hide, over the ground
func _gap() -> float:
	return ((middle() - player.global_position) * Vector3(1, 0, 1)).length()

func _to_him() -> Vector3:
	return (player.global_position - global_position) * Vector3(1, 0, 1)

func _ahead() -> Vector3:
	return -global_basis.z

func _off() -> float: # how far to the side of its nose he is
	var a := _ahead()
	var b := _to_him()
	return Vector2(a.x, a.z).angle_to(Vector2(b.x, b.z))

func _go(s: int) -> void:
	state = s
	t = 0.0
	done = false

func _say(what: String, every := 0.0) -> void:
	if talk <= 0.0 or every <= 0.0:
		says.emit(what)
		talk = every

# ---------- what it does

func _process(dt: float) -> void:
	t += dt
	talk -= dt
	var far := _to_him().length()
	if state == DEAD:
		speed = 0.0
		beast.fallen = minf(1.0, beast.fallen + dt * 0.85)
		beast.live(dt, far)
		_bleeding(dt)
		return
	# only near it can the knife reach it, and only then does he keep the knife out for it
	if (far < 13.0) != is_in_group("foes"):
		if far < 13.0:
			add_to_group("foes")
		else:
			remove_from_group("foes")
	if far > 160.0:
		return # nobody can see it
	rest -= dt
	for n: String in ["crouch", "sit", "eat", "scratch", "shake", "ears", "jaw", "low", "alarm", "hands"]:
		beast.want[n] = 0.0
	beast.want.lame = smoothstep(0.55, 1.0, wound / TOUGH) * 0.45
	beast.look = Vector3.INF if state == CALM else player.cam.global_position
	var closing := (was_far - far) / maxf(dt, 0.001)
	was_far = far
	var from_den := (player.global_position - den).length()
	if state in [NEAR, OPEN] and from_den > LEASH:
		gone += dt
		if gone > 1.0 or from_den > LEASH + 8.0:
			_say("huff")
			angry = false
			_go(HOME)
	else:
		gone = 0.0
	var turns := 0.0
	var wants := 0.0
	var face := _to_him()
	var move := Vector3.ZERO
	match state:
		CALM:
			move = _amble(dt)
			face = move
			turns = 1.2
			var sees := SEES * (0.55 if player.crouched else 1.0) * (1.25 if player.velocity.length() > 3.0 else 1.0)
			if far < sees and _clear_view() or far < 6.0:
				_go(LOOK)
		LOOK: # up on its hind legs, to see and smell who that is
			turns = 1.8 if t < 0.7 else 0.0
			beast.want.sit = 1.0 if t > 0.5 and t < 3.6 else 0.0
			beast.want.alarm = 0.6
			if t > 0.8:
				_say("huff", 2.6)
			if far < CLOSE:
				_warn()
			elif t > 4.4:
				if far < WARNS:
					_warn()
				elif far > SEES * 1.15 or t > 9.0:
					_go(CALM)
		WARN:
			turns = 2.2
			beast.want.ears = 1.0
			beast.want.low = 0.6
			beast.want.crouch = 0.15
			var leaves := closing < -0.3 and player.velocity.length() < 3.0
			patience += dt * (0.0 if leaves else 1.0 if far < 11.0 else 0.7)
			# it slaps the ground and clacks its teeth
			var beat := fmod(t, 2.3)
			_paw(1, Vector3(0.10, 0.55 if beat < 0.30 else 0.02, 0.55), 1.0 if beat < 0.42 else 0.0)
			if beat < dt:
				_say("huff")
			elif beat >= 0.40 and beat - dt < 0.40:
				_say("slap")
			beast.want.jaw = 0.45 if beat > 1.1 and beat < 1.2 or beat > 1.32 and beat < 1.42 else 0.0
			if beat >= 1.2 and beat - dt < 1.2:
				_say("clack")
			if far > WARNS + 3.0 or far > 11.0 and leaves and t > 3.0:
				if t > 1.0:
					patience = 0.0
					_go(LOOK if far < SEES else CALM)
			elif t > 1.2 and (far < CLOSE or player.velocity.length() > 3.2 or patience > 6.0):
				if bluffed or far < 4.0:
					_enrage()
				else:
					bluffed = true
					patience = 2.0
					_say("growl")
					_go(BLUFF)
		BLUFF: # it comes at him, and stops short
			turns = 2.0
			wants = 7.0 if far > 4.6 and t < 2.5 else 0.0
			move = _ahead() * wants
			beast.want.ears = 1.0
			if wants == 0.0 and speed < 1.0 and t > 0.5:
				_say("slap")
				_go(WARN)
		NEAR:
			_fight(dt, far)
			turns = 2.7
			beast.want.ears = 1.0
			beast.want.low = 0.55
			var gap := _gap()
			var toward := _to_him().normalized()
			if gap > 2.1:
				wants = 5.0 if far > 7.0 else 3.0 # on foot nobody outruns it. Its den holds it back
				move = toward * wants
			elif rest > 0.2:
				# it goes round him, giving a little ground and coming in again
				move = (toward.cross(Vector3.UP) * round_side - toward * clampf(1.7 - gap, -0.4, 0.8)).normalized() * 1.1
		SWIPE:
			var tell: float = TELLS.swipe if blows == 0 else TELLS.again
			tell *= 0.85 if wound > TOUGH * 0.5 else 1.0
			_swipe(tell)
			turns = 3.2 if t < tell * 0.8 else 0.3
			move = _ahead() * (2.7 if t > tell and t < tell + 0.20 and _gap() > 0.7 else 0.5 if t < tell and _gap() > 1.2 else 0.0)
			if t > tell + 0.06 and t < tell + 0.20:
				_try("swipe", 1.45, 1.15, 1.0 if paw == 0 else -1.0)
			if t > tell + 0.30:
				blows += 1
				if blows < (4 if wound > TOUGH * 0.5 else 3) and randf() < 0.8 and _gap() < 2.4:
					paw = 1 - paw
					_go(SWIPE)
				else:
					_after(0.75, false)
		BITE:
			turns = 3.4 if t < TELLS.bite else 0.4
			beast.want.jaw = 1.0 if t > 0.08 and t < TELLS.bite + 0.12 else 0.0
			beast.want.crouch = 0.4 if t < TELLS.bite else 0.0
			move = _ahead() * (5.2 if t > TELLS.bite and t < TELLS.bite + 0.22 and _gap() > 0.55 else 0.0)
			if t > TELLS.bite + 0.05 and t < TELLS.bite + 0.24:
				_try("bite", 1.05, 0.75, signf(_off()))
			if t > TELLS.bite + 0.45:
				_after(0.55, false)
		TELL: # it backs up, drops its head and blows: now is the time to be ready to roll
			turns = 2.8
			beast.want.low = 1.0
			beast.want.ears = 1.0
			beast.want.crouch = 0.5
			beast.want.jaw = 0.35
			move = -_ahead() * 0.7 if t < 0.5 else Vector3.ZERO
			if t > TELLS.charge:
				way = _to_him().normalized()
				_go(CHARGE)
		CHARGE:
			# it can bend its way a little, but not turn
			var to := _to_him()
			if to.dot(way) > 1.5:
				way = way.slerp(to.normalized(), 1.0 - exp(-dt * 1.3)).normalized()
			face = way
			turns = 9.0
			move = way * 9.2
			beast.want.ears = 1.0
			beast.want.jaw = 0.5
			if not done:
				_try("charge", 1.0, 1.0, signf(way.cross(-player.global_basis.z).y))
				if done:
					slip = way * 3.0
					_after(1.0, false)
			if to.dot(way) < -2.4 or t > 2.6 or _blocked(way * 1.6):
				slip = way * speed * 0.55
				_after(1.55, true)
		REAR:
			turns = 2.4 if t < 0.75 else 0.5
			beast.want.jaw = 1.0 if t > 0.25 and t < 0.95 else 0.2
			beast.rear = 1.45 * smoothstep(0.0, 0.55, t)
			move = _ahead() * (0.9 if t > 0.5 and _gap() > 0.8 else 0.0)
			for i in 2:
				_paw(i, Vector3((0.36 if i == 0 else -0.36), 1.72, 0.42), smoothstep(0.3, 0.7, t))
			if t > TELLS.slam:
				_go(SLAM)
		SLAM:
			var k := smoothstep(0.0, 0.24, t)
			beast.rear = 1.45 * (1.0 - k)
			for i in 2:
				_paw(i, Vector3((0.36 if i == 0 else -0.36) * (1.0 - 0.4 * k), lerpf(1.72, 0.03, k), lerpf(0.42, 1.35, k)), 1.0 - smoothstep(0.35, 0.7, t))
			move = _ahead() * (4.6 if t < 0.24 and _gap() > 0.4 else 0.0)
			if t > 0.12 and t < 0.30:
				_try("slam", 1.5, 1.0, signf(_off()))
			if t >= 0.24 and t - dt < 0.24:
				_say("slap")
				world.sound.play("thud", global_position, 6.0)
			if t > 0.45:
				_after(1.4, not done)
		OPEN:
			turns = 0.5 if missed else 1.8
			move = slip
			slip *= exp(-dt * 3.2)
			beast.want.crouch = 0.35 if missed else 0.0
			beast.want.shake = 0.7 if missed and t > opens * 0.45 and t < opens * 0.8 else 0.0
			if t > opens or not missed and rest < 0.13 and t > 0.3:
				_go(NEAR)
		REEL:
			move = slip
			slip *= exp(-dt * 3.5)
			beast.want.jaw = 0.8 if t < 0.5 else 0.0
			beast.want.crouch = 0.5
			beast.want.ears = 1.0
			if t > 0.85:
				rest = minf(rest, 0.25)
				_go(NEAR)
		HOME:
			move = (den - global_position) * Vector3(1, 0, 1)
			face = move
			turns = 2.0
			wants = move.length()
			move = move.limit_length(2.4)
			if t > 1.0 and far < 9.0 and from_den < LEASH:
				_enrage()
			elif wants < 5.0:
				bluffed = true
				patience = 0.0
				_go(CALM)
	if state != REAR and state != SLAM:
		beast.rear = move_toward(beast.rear, 0.0, dt * 4.0)
	if state not in [SWIPE, REAR, SLAM, WARN]:
		for i in 2:
			beast.paw_much[i] = move_toward(beast.paw_much[i], 0.0, dt * 5.0)
		beast.twist = lerpf(beast.twist, 0.0, 1.0 - exp(-dt * 6.0))
	_step(move, face, turns, dt)
	_push(dt)
	beast.live(dt, far)
	if hurts:
		_bleeding(dt)

func _clear_view() -> bool:
	var q := PhysicsRayQueryParameters3D.create(beast.where("head") + Vector3.UP * 0.2, player.cam.global_position)
	q.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _warn() -> void:
	_say("growl")
	_go(WARN)

func _enrage() -> void:
	angry = true
	_say("roar")
	rest = 0.5
	round_side = 1.0 if randf() < 0.5 else -1.0
	_go(NEAR)

## What it does next depends on how far away he is, and it does not do the same twice in a row if it can help it
func _fight(_dt: float, far: float) -> void:
	if rest > 0.0:
		return
	var gap := _gap()
	var off := absf(_off())
	var hurt := wound / TOUGH
	var can := {}
	if gap < 1.9 and off < 1.0:
		can.swipe = 1.0
		can.bite = 0.7
	if gap < 1.9 and off >= 1.0 and off < 2.2:
		can.swipe = 1.5 # round with a paw
	if gap < 2.6 and off < 0.6:
		can.slam = 0.55 + 0.5 * hurt
	if far > 5.0 and far < 17.0 and off < 0.5:
		can.charge = 1.2
	if can.is_empty():
		return
	if can.size() > 1:
		can.erase(last)
	var all := 0.0
	for n: String in can:
		all += can[n]
	var r := randf() * all
	for n: String in can:
		r -= can[n]
		if r <= 0.0:
			attack(n)
			return

func attack(n: String) -> void:
	last = n
	blows = 0
	paw = 0 if _off() < 0.0 else 1 # the paw on his side
	match n:
		"swipe":
			_say("growl")
			_go(SWIPE)
		"bite":
			_go(BITE)
			_say("growl")
		"charge":
			_say("huff")
			_go(TELL)
		"slam":
			_say("roar")
			_go(REAR)

func _after(seconds: float, was_missed: bool) -> void:
	missed = was_missed
	opens = seconds
	rest = seconds + randf_range(0.3, 1.2) * lerpf(1.0, 0.3, wound / TOUGH)
	round_side = -round_side if randf() < 0.4 else round_side
	_go(OPEN)

func _paw(i: int, to: Vector3, much: float) -> void:
	beast.paw_to[i] = to
	beast.paw_much[i] = much

## One paw goes up and back, and comes round across him
func _swipe(tell: float) -> void:
	var s := 1.0 if paw == 0 else -1.0
	var k := smoothstep(0.0, tell * 0.8, t)
	var hit := smoothstep(tell, tell + 0.17, t)
	var up := Vector3(s * 0.62, 1.12, 0.62)
	var mid := Vector3(s * 0.22, 0.92, 1.42)
	var end := Vector3(-s * 0.48, 0.62, 1.12)
	var at := up.lerp(mid, hit).lerp(mid.lerp(end, hit), hit)
	_paw(paw, at, k * (1.0 - smoothstep(tell + 0.20, tell + 0.36, t)))
	_paw(1 - paw, Vector3.ZERO, 0.0)
	beast.twist = lerpf(-0.0, s * 0.42, k) * (1.0 - hit) - s * 0.45 * hit * (1.0 - smoothstep(tell + 0.2, tell + 0.36, t))
	beast.want.jaw = 0.6 * k
	beast.want.ears = 1.0
	beast.rear = 0.16 * k * (1.0 - hit)

## It reaches him if he is near enough and in front of it, and not rolling
func _try(how: String, reach: float, wide: float, side: float) -> void:
	if done or player.rolling > 0.0 or _gap() > reach or absf(_off()) > wide:
		return
	done = true
	hits.emit(HARM[how], side, how)
	if how == "bite":
		mouth = 1.0
		for m in skin:
			m.set_shader_parameter("mouth", mouth)
			m.set_shader_parameter("lips", Vector3(0.80, 0.62, 0.17) * 212.77)
	var push := (_to_him().normalized() + (_ahead() if how == "charge" else Vector3.ZERO)).normalized()
	player.velocity += push * {"swipe": 3.5, "bite": 1.5, "charge": 9.0, "slam": 5.0}[how]

## He cannot walk through it
func _push(dt: float) -> void:
	if beast.fallen > 0.0 or player.held:
		return
	var out := (player.global_position - middle()) * Vector3(1, 0, 1)
	var a := beast.where("hips")
	var line := (beast.where("head") - a) * Vector3(1, 0, 1)
	var from := (player.global_position - a) * Vector3(1, 0, 1)
	var near := from - line * clampf(from.dot(line) / maxf(line.length_squared(), 0.01), 0.0, 1.0)
	if near.length() < 0.72 and out:
		player.move_and_collide((near.normalized() if near else _ahead()) * minf(0.72 - near.length(), dt * 6.0))

func _step(move: Vector3, face: Vector3, turns: float, dt: float) -> void:
	if face.length() > 0.05 and turns > 0.0:
		rotation.y = rotate_toward(rotation.y, atan2(-face.x, -face.z), turns * dt)
	if state in [CALM, HOME] and move.length() > 0.1: # it walks the way it points
		move = _ahead() * move.length() * clampf(_ahead().dot(move.normalized()), 0.15, 1.0)
	var rate := 26.0 if state in [CHARGE, SLAM, BITE, SWIPE] else 8.0
	var v := _ahead() * 0.0 + move
	if v.length() > 0.2 and _blocked(v.normalized() * (0.9 + v.length() * 0.15)):
		var found := false
		for angle: float in [0.6, -0.6, 1.2, -1.2, 1.9, -1.9]:
			if not _blocked(v.normalized().rotated(Vector3.UP, angle) * 1.4):
				v = v.rotated(Vector3.UP, angle)
				found = true
				break
		if not found or state == CHARGE:
			v = Vector3.ZERO
	slide = slide.lerp(v, 1.0 - exp(-dt * rate))
	speed = slide.length()
	var p := global_position + slide * dt
	global_position = Vector3(p.x, _soil(p.x, p.z), p.z)
var slide := Vector3.ZERO

func _blocked(to: Vector3) -> bool:
	var from := global_position + Vector3.UP * 0.8
	var end := global_position + to
	end.y = _soil(end.x, end.z) + 0.8
	var q := PhysicsRayQueryParameters3D.create(from, end)
	q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit and hit.normal.y < 0.7

## Left alone it noses about in front of its den: walks a little, eats, sits, scratches itself
func _amble(dt: float) -> Vector3:
	next -= dt
	if goal != Vector3.INF:
		var to := (goal - global_position) * Vector3(1, 0, 1)
		if to.length() < 0.8 or next < 0.0:
			goal = Vector3.INF
			busy_with = ["eat", "eat", "eat", "sit", "scratch", "", "shake"].pick_random()
			next = 1.0 if busy_with == "shake" else randf_range(4.0, 10.0)
		return to.limit_length(0.95)
	if busy_with:
		beast.want[busy_with] = 1.0
		if busy_with == "scratch":
			beast.want.sit = 0.45
	if next < 0.0:
		busy_with = ""
		goal = den + Vector3(randf_range(-9.0, 9.0), 0, randf_range(-9.0, 9.0))
		next = 14.0
	return Vector3.ZERO

# ---------- its wounds

## The knife has reached it
func cut_by(power: float, deep: bool) -> void:
	var much := maxf(power, 1.0) if deep else 1.0
	wound += much
	since_cut += much
	_bleed(deep)
	cut.emit(deep)
	if wound >= TOUGH - 0.01:
		_die()
		return
	if not angry:
		angry = true
	# a blow that is already on its way lands all the same
	if (deep or since_cut >= 4.0) and state not in [CHARGE, SLAM]:
		since_cut = 0.0
		slip = -_to_him().normalized() * 2.2
		_say("roar" if wound > TOUGH * 0.5 else "growl")
		missed = false
		_go(REEL)
	else:
		_say("growl", 0.8)
		rest = minf(rest, 0.12) # it hits back
		if state in [CALM, LOOK, WARN, BLUFF, HOME]:
			rest = 0.3
			_go(NEAR)

func _die() -> void:
	remove_from_group("foes")
	for i in 2:
		beast.paw_much[i] = 0.0
	beast.rear = 0.0
	beast.falls = 1.0 if _off() > 0.0 else -1.0
	for n: String in beast.want:
		beast.want[n] = 0.0
	beast.want.jaw = 0.25
	_say("growl")
	_go(DEAD)
	beaten.emit()

## It lies where it was killed (a saved game)
func lie_dead() -> void:
	wound = TOUGH
	state = DEAD
	pooled = true
	beast.fallen = 1.0
	beast.want.jaw = 0.25

## He has taken its fur
func skin_it() -> void:
	for m in skin:
		m.set_shader_parameter("skinned", 1.0)

## Opens the skin where the knife went: the place on it that he sees, nearest to where he aims
func _bleed(deep: bool) -> void:
	var cam: Camera3D = player.cam
	var eye := cam.global_position
	var aim: Vector3 = ((middle() - eye).normalized() - cam.global_basis.z).normalized()
	aim = (aim + cam.global_basis.x * randf_range(-0.14, 0.14) + cam.global_basis.y * randf_range(-0.10, 0.10)).normalized()
	var moved: Array[Transform3D] = []
	for m in beast.now:
		moved.append(beast.model.global_transform * m)
	var best := []
	var least := INF
	for s: Array in spots:
		var m: Transform3D = moved[s[2]]
		var to: Vector3 = m * (s[0] as Vector3) - eye
		var facing := -(m.basis * (s[1] as Vector3)).normalized().dot(to.normalized())
		if facing < 0.3:
			continue
		var score := aim.angle_to(to) + 0.35 * (1.0 - facing) + 0.15 * to.length()
		for i in mini(hurts, 8): # not twice in the same place
			score += 0.6 * smoothstep(0.30, 0.10, (s[0] as Vector3).distance_to(Vector3(cuts[i].x, cuts[i].y, cuts[i].z) / 212.77))
		if score < least:
			least = score
			best = s
	if best.is_empty():
		return
	var with: Transform3D = moved[best[2]]
	var blade := (-cam.global_basis.x * (0.5 if deep else 1.0) - cam.global_basis.y * (0.85 if deep else 0.28 + randf_range(-0.30, 0.40))).normalized()
	var out: Vector3 = best[1]
	var line := with.basis.inverse() * blade
	line = (line - out * line.dot(out)).normalized()
	var at: Vector3 = best[0]
	var n := hurts % 8
	hurts += 1
	cuts[n] = Vector4(at.x * 212.77, at.y * 212.77, at.z * 212.77, 0.12)
	ways[n] = Vector4(line.x, line.y, line.z, randf_range(23.0, 28.0) if deep else randf_range(15.0, 21.0))
	outs[n] = out
	held_by[n] = best[2]
	flows[n] = 1.0 if deep else 0.75
	drip = 0.2
	for m in skin:
		m.set_shader_parameter("ways", ways)
		m.set_shader_parameter("outs", outs)
	spill.burst(with * at, blade, (with.basis * out).normalized(), deep)

func _bleeding(dt: float) -> void:
	if hurts == 0:
		return
	for i in 8:
		cuts[i].w = lerpf(cuts[i].w, flows[i], 1.0 - exp(-dt * 0.9))
	for m in skin:
		m.set_shader_parameter("cuts", cuts)
	if state == DEAD:
		if beast.fallen >= 1.0 and not pooled:
			pooled = true
			var under := Vector3.ZERO
			for i in mini(hurts, 8):
				under += _wound(i) / minf(hurts, 8.0)
			spill.pool(under, 1.9)
		return
	drip -= dt
	if drip <= 0.0:
		drip = randf_range(0.18, 0.60) / minf(hurts, 4.0)
		spill.drip(_wound(randi() % mini(hurts, 8)), slide * 0.6)

func _wound(i: int) -> Vector3:
	return beast.model.global_transform * beast.now[held_by[i]] * (Vector3(cuts[i].x, cuts[i].y - 14.0, cuts[i].z) / 212.77 + outs[i] * 0.015)

## The ground as it is drawn: far from the wreck its triangles are 4 m wide
func _soil(x: float, z: float) -> float:
	return world._soil(x, z) if world.has_method("_soil") else world.height(x, z)
