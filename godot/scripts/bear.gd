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
# what old_bear.gd has other values for
var kind := "bear"
var big := 1.14 # a big male in autumn: 1.05 m at the shoulder, 1.9 m long, and 2.2 m when it stands up
const Beast := preload("res://scripts/beast.gd")
const Breath := preload("res://scripts/breath.gd")
const Spill := preload("res://scripts/spill.gd")
const Solid := preload("res://scripts/solid.gd")
var posts := [[0.45, 0.36, 0.40, 1.15], [-0.50, 0.36, 0.40, 1.15], [1.02, 0.17, 0.60, 1.10]] # its shoulders, its hips and its head, see solid.gd
var lying := [[0.45, 0.36, 0.25, 0.9], [-0.50, 0.36, 0.25, 0.9], [1.02, 0.2, 0.2, 0.6], [0.40, 0.3, 0.2, 0.8, 0.70], [-0.45, 0.3, 0.2, 0.8, 0.70], [0.40, 0.3, 0.2, 0.8, -0.70], [-0.45, 0.3, 0.2, 0.8, -0.70]]
enum {CALM = 40, LOOK, WARN, BLUFF, NEAR, SWIPE, BITE, TELL, CHARGE, REAR, SLAM, OPEN, REEL, HOME, DEAD, IN, SLEEP, OUT, THROW, BACK, WHEEL}
var tough := 14.0 # an ordinary cut counts 1, a deep one 2
const SEES := 24.0 # metres: it notices him
const WARNS := 15.0
const CLOSE := 7.5 # nearer than this and it does not wait any longer
const LEASH := 34.0 # how far from its den it follows him
const UP := 0.85 # the steepest it climbs, 40 degrees, and the steepest it goes down. It never goes over an edge
const DOWN := 0.80
const REST := 1.08 # how deep in the tunnel it sleeps: its nose is in the mouth of the den
var harms := {"swipe": 0.20, "bite": 0.16, "charge": 0.30, "slam": 0.36}
# seconds of warning before each
var tells := {"swipe": 0.40, "again": 0.27, "bite": 0.30, "charge": 0.90, "slam": 0.95}
var world: Node3D
var player: CharacterBody3D
var beast: Beast
var hole := Vector3.INF # the mouth of its den
var lair: Node3D # the den itself (den.gd). Without one (the practice ground) it only potters about where it is
var post := Vector3.INF # where it was when it noticed him: it does not follow him far from there
var route: Array[Vector3] = [] # the places it still goes to, one after the other
var trail: Array[Vector3] = [] # the one it is on
var stops := 1 # how many things it does in front of the den before the next walk
var todo: Array[String] = [] # what it does before anything it feels like
var depth := 0.0 # how many metres it is inside the hill, along the tunnel
var stage := 0 # of going in
var stir := 0.0 # asleep: how much it has heard. At 1 it wakes
var up_in := 0.0 # seconds until it gets up in the morning
var roused := false # it was woken, and did not wake by itself
var dodge := 0.0 # the side on which it goes round something, and for how long it keeps to it
var dodging := 0.0
var stuck := 0.0 # seconds it has tried to get to him in vain
var nearest := 0.0
var breath := Breath.new()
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
	beast = Beast.new(kind, world, big, true)
	add_child(beast)
	spill = Spill.of(world)
	skin = beast.fur()
	add_child(breath)
	breath.top_level = true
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
	# from where it stands, not from how it throws its body about: that would make its reach longer
	var thrown := beast.thrown()
	var a := beast.where("hips") - thrown
	var b := beast.where("head") - thrown
	var p := player.global_position + Vector3.UP * 1.2
	var k := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.01), 0.0, 1.0)
	var at := a.lerp(b, k)
	return at + (p - at).limit_length(0.263 * big)

func flying() -> bool:
	return state == CHARGE

func open() -> bool:
	return state == OPEN and missed or state == SLEEP

## The hour, as far as a bear cares: 0 by day, 1 by night
func _dark() -> float:
	var e: Node = world.get("evening")
	return 0.0 if e == null or e.morning else smoothstep(0.60, 0.80, e.now)

func bedtime() -> bool:
	return lair != null and _dark() > 0.3

func inside() -> bool:
	return state in [SLEEP, IN, OUT]

## Where it is when he first comes near: asleep, or somewhere on its round, but never where he would see it appear
func settle(sleeps: bool) -> void:
	if sleeps:
		state = SLEEP
		depth = REST
		up_in = randf_range(8.0, 25.0)
		_put_inside(PI)
		return
	var p := lair.front as Vector3
	if lair.trails and randf() < 0.65:
		trail.assign(lair.trails.pick_random())
		var i := randi_range(2, trail.size() - 1)
		if trail[i].distance_to(player.global_position) > 110.0:
			p = trail[i]
			_way_home()
	global_position = Vector3(p.x, _soil(p.x, p.z), p.z)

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
		breath.strength = 0.0
		if beast.fallen < 1.0 and beast.roof == INF: # beside a wall it slides down along it, and does not lie in it
			var off := Solid.stop(world, global_position, global_position, rotation.y, lying) - global_position
			var p := global_position + off.limit_length(dt * 1.4)
			if off.length() > 0.01 and _can_walk(off):
				global_position = Vector3(p.x, _soil(p.x, p.z), p.z)
		beast.fallen = minf(1.0, beast.fallen + dt * 0.62)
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
	_breathe(dt, far)
	rest -= dt
	for n: String in ["crouch", "sit", "eat", "scratch", "shake", "ears", "jaw", "low", "alarm", "hands", "sniff", "lie"]:
		beast.want[n] = 0.0
	var thrown := Vector3.ZERO # how it throws its weight
	beast.want.lame = smoothstep(0.55, 1.0, wound / tough) * 0.45
	beast.look = _looks()
	var closing := (was_far - far) / maxf(dt, 0.001)
	was_far = far
	if post == Vector3.INF:
		post = den
	var from_den := (player.global_position - post).length()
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
			if _senses(far, sees):
				_notice()
		IN:
			_go_in(dt)
			if depth < -0.9 and far < SEES * 0.6 and _clear_view():
				beast.roof = INF
				_notice()
		SLEEP:
			_sleep(dt, far)
		OUT:
			_come_out(dt, far)
		LOOK: # up on its hind legs, to see and smell who that is
			turns = 1.8 if t < 0.7 else 0.0
			beast.want.sit = 1.0 if t > 0.5 and t < 3.6 else 0.0
			beast.want.alarm = 0.6
			beast.want.sniff = 1.0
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
			var lifts := smoothstep(0.0, 0.24, beat) * (1.0 - smoothstep(0.30, 0.40, beat))
			_paw(1, Vector3(-0.20, 0.03 + 0.50 * lifts, 0.42 + 0.16 * lifts), 1.0 - smoothstep(0.42, 0.60, beat))
			thrown = Vector3(0.05 * lifts, 0.05 * lifts, -0.05 * lifts + 0.07 * smoothstep(0.30, 0.42, beat) * (1.0 - smoothstep(0.5, 0.9, beat)))
			beast.rear = 0.10 * lifts
			# between the slaps it swings its head from side to side
			beast.twist = sin(t * 2.6) * 0.10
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
			turns = 2.7 * quick
			beast.want.ears = 1.0
			beast.want.low = 0.55
			var gap := _gap()
			var toward := _to_him().normalized()
			if gap > 2.1:
				wants = 5.0 if far > 7.0 else 3.0 # on foot nobody outruns it. Its den holds it back
				move = toward * wants
				# he stands where it cannot go: it tries for a while, and then has had enough
				if far < nearest - 0.5:
					nearest = far
					stuck = 0.0
				stuck += dt * (0.4 if along != 0.0 else 1.0) # it is on its way round something
				if stuck > 7.0:
					_say("huff")
					angry = false
					_go(HOME)
			else:
				stuck = 0.0
				nearest = far
			if gap <= 2.1 and rest > 0.2:
				# it goes round him, giving a little ground and coming in again
				move = (toward.cross(Vector3.UP) * round_side - toward * clampf(1.7 - gap, -0.4, 0.8)).normalized() * 1.1
		SWIPE:
			var tell: float = tells.swipe if blows == 0 else tells.again
			tell *= 0.85 if wound > tough * 0.5 else 1.0
			_swipe(tell)
			turns = 3.2 if t < tell * 0.8 else 0.3
			move = _ahead() * (2.7 if t > tell and t < tell + 0.20 and _gap() > 0.7 else 0.5 if t < tell and _gap() > 1.2 else 0.0)
			if t > tell + 0.06 and t < tell + 0.20:
				_try("swipe", 1.45, 1.15, 1.0 if paw == 0 else -1.0)
			if t > tell + 0.30:
				blows += 1
				if blows < (4 if wound > tough * 0.5 else 3) and randf() < 0.8 and _gap() < 2.4:
					paw = 1 - paw
					_go(SWIPE)
				else:
					_after(0.75, false)
		BITE:
			turns = 3.4 if t < tells.bite else 0.4
			beast.want.jaw = 1.0 if t > 0.08 and t < tells.bite + 0.12 else 0.0
			beast.want.crouch = 0.4 if t < tells.bite else 0.0
			# it draws back, and the head shoots out and tears to the side
			var out_ := smoothstep(tells.bite, tells.bite + 0.10, t) * (1.0 - smoothstep(tells.bite + 0.18, tells.bite + 0.42, t))
			thrown = Vector3(0, 0.02 * out_, -0.13 * smoothstep(0.0, tells.bite * 0.8, t) * (1.0 - smoothstep(tells.bite, tells.bite + 0.08, t)) + 0.24 * out_)
			beast.twist = sin((t - tells.bite) * 26.0) * 0.16 * out_
			move = _ahead() * (5.2 if t > tells.bite and t < tells.bite + 0.22 and _gap() > 0.55 else 0.0)
			if t > tells.bite + 0.05 and t < tells.bite + 0.24:
				_try("bite", 1.05, 0.75, signf(_off()))
			if t > tells.bite + 0.45:
				_after(0.55, false)
		TELL: # it backs up, drops its head and blows: now is the time to be ready to roll
			turns = 2.8
			beast.want.low = 1.0
			beast.want.ears = 1.0
			beast.want.crouch = 0.5
			beast.want.jaw = 0.35
			move = -_ahead() * 0.7 if t < 0.5 else Vector3.ZERO
			thrown = Vector3(sin(t * 11.0) * 0.035, 0, -0.12 * smoothstep(0.45, 0.85, t)) # it rocks back onto its hind legs
			beast.twist = sin(t * 7.0) * 0.12 * (1.0 - smoothstep(0.5, 0.8, t))
			if t > tells.charge:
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
			if to.dot(way) < -2.4 or t > 2.6 or _blocked(way * 1.6) or not _can_walk(way * 2.6):
				_ran_past()
		REAR:
			turns = 2.4 if t < 0.75 else 0.5
			beast.want.jaw = 1.0 if t > 0.25 and t < 0.95 else 0.2
			beast.rear = 1.45 * smoothstep(0.08, 0.60, t) + sin(clampf((t - 0.6) / 0.35, 0.0, 1.0) * PI) * 0.07
			thrown = Vector3(0, -0.08 * sin(clampf(t / 0.22, 0.0, 1.0) * PI), -0.05 * smoothstep(0.55, 0.9, t)) # it dips before it goes up
			beast.twist = sin(t * 6.0) * 0.08
			move = _ahead() * (0.9 if t > 0.5 and _gap() > 0.8 else 0.0)
			for i in 2:
				_paw(i, Vector3((0.36 if i == 0 else -0.36), 1.72, 0.42), smoothstep(0.3, 0.7, t))
			if t > tells.slam:
				_go(SLAM)
		SLAM:
			var k := smoothstep(0.0, 0.24, t)
			beast.rear = 1.45 * (1.0 - k)
			for i in 2:
				_paw(i, Vector3((0.36 if i == 0 else -0.36) * (1.0 - 0.4 * k), lerpf(1.72, 0.03, k), lerpf(0.42, 1.35, k)), 1.0 - smoothstep(0.35, 0.7, t))
			move = _ahead() * (4.6 if t < 0.24 and _gap() > 0.4 else 0.0)
			thrown = Vector3(0, -0.13 * smoothstep(0.18, 0.26, t) * (1.0 - smoothstep(0.30, 0.45, t)), 0.10 * k) # all its weight comes down
			beast.want.jaw = 0.8 * (1.0 - k)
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
			beast.want.low = 0.5 if missed else 0.0
			thrown = Vector3(0, 0, -0.09 * exp(-t * 4.0) if missed else 0.0) # it skids to a stand
			beast.twist = 0.30 * round_side * smoothstep(0.1, 0.5, t) * (1.0 - smoothstep(0.7, 1.2, t)) if missed else beast.twist
			beast.want.shake = 0.7 if missed and t > opens * 0.45 and t < opens * 0.8 else 0.0
			if t > opens or not missed and rest < 0.13 and t > 0.3:
				_go(NEAR)
		REEL:
			move = slip
			slip *= exp(-dt * 3.5)
			beast.want.jaw = 0.8 if t < 0.5 else 0.0
			beast.want.crouch = 0.5
			beast.want.ears = 1.0
			var flinch := smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(0.25, 0.8, t))
			thrown = Vector3(-0.07 * signf(_off()), -0.05, -0.12) * flinch
			beast.twist = 0.45 * signf(_off()) * flinch # it wrenches itself away from the knife
			if t > 0.85:
				rest = minf(rest, 0.25)
				_go(NEAR)
		HOME:
			move = (post - global_position) * Vector3(1, 0, 1)
			face = move
			turns = 2.0
			wants = move.length()
			move = move.limit_length(2.4)
			if t > 1.0 and far < 9.0 and from_den < LEASH:
				_enrage()
			elif wants < 5.0 or t > 30.0:
				bluffed = true
				patience = 0.0
				_go(CALM)
		_:
			var does := _own(dt, far)
			move = does[0]
			face = does[1]
			turns = does[2]
			thrown = does[3]
	if state != REAR and state != SLAM:
		beast.rear = move_toward(beast.rear, 0.0, dt * 4.0)
	if state not in [SWIPE, REAR, SLAM, WARN, THROW] and not (state == CALM and busy_with == "dig"):
		for i in 2:
			beast.paw_much[i] = move_toward(beast.paw_much[i], 0.0, dt * 5.0)
		if state not in [BITE, TELL, OPEN, REEL, WHEEL]:
			beast.twist = lerpf(beast.twist, 0.0, 1.0 - exp(-dt * 6.0))
	if state == SWIPE:
		thrown = leans
	beast.lunge = beast.lunge.lerp(thrown, 1.0 - exp(-dt * 22.0))
	if not inside():
		_step(move, face, turns, dt)
	_push(dt)
	beast.live(dt, far)
	_print_paws()
	if hurts:
		_bleeding(dt)

var quick := 1.0 # how fast it turns towards him in a fight
## Where it looks
func _looks() -> Vector3:
	return Vector3.INF if state in [CALM, SLEEP, IN] or state == OUT and not roused else player.cam.global_position

## Whether it has noticed him, left alone
func _senses(far: float, sees: float) -> bool:
	return far < sees and _clear_view() or far < 6.0

## A charge that missed him
func _ran_past() -> void:
	slip = way * speed * 0.55
	_after(1.55, true)

## The moves that only the old bear has: [where it moves, where it faces, how fast it turns, how it throws its weight]
func _own(_dt: float, _far: float) -> Array:
	return [Vector3.ZERO, _to_him(), 0.0, Vector3.ZERO]

## In fresh snow each paw leaves its print where it is set down
var lifted := [false, false, false, false]
func _print_paws() -> void:
	var t_: Node = world.get("tracks")
	if t_ == null or inside() or _to_him().length() > 60.0:
		return
	for i in 4:
		var up: bool = beast.stepping[i] > 0.0
		if lifted[i] and not up:
			var p: Vector3 = beast.paws[i]
			t_.paw(Vector2(p.x, p.z), Vector2(_ahead().x, _ahead().z).angle(), big, i > 1)
		lifted[i] = up

func _clear_view() -> bool:
	var q := PhysicsRayQueryParameters3D.create(beast.where("head") + Vector3.UP * 0.2, player.cam.global_position)
	q.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _warn() -> void:
	_say("growl")
	_go(WARN)

func _enrage() -> void:
	angry = true
	stuck = 0.0
	nearest = 999.0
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
	var hurt := wound / tough
	var can := {}
	if gap < 1.9 and off < 1.0:
		can.swipe = 1.0
		can.bite = 0.7
	if gap < 1.9 and off >= 1.0 and off < 2.2:
		can.swipe = 1.5 # round with a paw
	if gap < 2.6 and off < 0.6:
		can.slam = 0.55 + 0.5 * hurt
	if far > 5.0 and far < 17.0 and off < 0.5 and Solid.fits(world, global_position, player.global_position, 0.55): # or it gallops on the spot at a corner
		can.charge = 1.2
	_may(can, gap, off)
	if can.is_empty() or Solid.between(world, global_position, player):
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

## What else it can do from here
func _may(_can: Dictionary, _gap_: float, _side: float) -> void:
	pass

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
	rest = seconds + randf_range(0.3, 1.2) * lerpf(1.0, 0.3, wound / tough)
	round_side = -round_side if randf() < 0.4 else round_side
	_go(OPEN)

var leans := Vector3.ZERO
func _paw(i: int, to: Vector3, much: float) -> void:
	beast.paw_to[i] = to
	beast.paw_much[i] = much

## One paw goes up and back, and comes round across him
func _swipe(tell: float) -> void:
	var s := 1.0 if paw == 0 else -1.0
	var k := smoothstep(0.0, tell * 0.8, t)
	var hit := smoothstep(tell, tell + 0.17, t)
	var up := Vector3(s * 0.56, 1.02, 0.56)
	var mid := Vector3(s * 0.22, 0.86, 1.16)
	var end := Vector3(-s * 0.42, 0.42, 0.92)
	var at := up.lerp(mid, hit).lerp(mid.lerp(end, hit), hit)
	_paw(paw, at, k * (1.0 - smoothstep(tell + 0.20, tell + 0.36, t)))
	_paw(1 - paw, Vector3.ZERO, 0.0)
	beast.twist = lerpf(-0.0, s * 0.42, k) * (1.0 - hit) - s * 0.45 * hit * (1.0 - smoothstep(tell + 0.2, tell + 0.36, t))
	beast.want.jaw = 0.6 * k
	beast.want.ears = 1.0
	beast.rear = 0.30 * k * (1.0 - hit)
	# onto the other leg and up, and then its whole shoulder goes in behind the paw
	var after := 1.0 - smoothstep(tell + 0.2, tell + 0.36, t)
	leans = Vector3(-s * 0.09, 0.03, -0.07) * k * (1.0 - hit) + Vector3(s * 0.05, -0.05, 0.16) * hit * after

## It reaches him if he is near enough and in front of it, and not rolling
func _try(how: String, reach: float, wide: float, side: float) -> void:
	if done or player.rolling > 0.0 or _gap() > reach * lerpf(1.0, big / 1.14, 0.6) or absf(_off()) > wide or Solid.between(world, global_position, player):
		return
	done = true
	hits.emit(harms[how], side, how)
	if how == "bite":
		mouth = 1.0
		for m in skin:
			m.set_shader_parameter("mouth", mouth)
			m.set_shader_parameter("lips", Vector3(0.78, 0.67, 0.17) * 212.77)
	var push := (_to_him().normalized() + (_ahead() if how == "charge" else Vector3.ZERO)).normalized()
	player.velocity += push * {"swipe": 3.5, "bite": 1.5, "charge": 9.0, "slam": 5.0}.get(how, 0.0)

## He cannot walk through it
func _push(dt: float) -> void:
	if beast.fallen > 0.0 or player.held:
		return
	var out := (player.global_position - middle()) * Vector3(1, 0, 1)
	var a := beast.where("hips")
	var line := (beast.where("head") - a) * Vector3(1, 0, 1)
	var from := (player.global_position - a) * Vector3(1, 0, 1)
	var near := from - line * clampf(from.dot(line) / maxf(line.length_squared(), 0.01), 0.0, 1.0)
	var thick := 0.632 * big
	if near.length() < thick and out:
		player.move_and_collide((near.normalized() if near else _ahead()) * minf(thick - near.length(), dt * 6.0))

func _step(move: Vector3, face: Vector3, turns: float, dt: float) -> void:
	var faced := rotation.y
	if face.length() > 0.05 and turns > 0.0:
		rotation.y = rotate_toward(rotation.y, atan2(-face.x, -face.z), turns * dt)
	dodging -= dt
	if state in [CALM, HOME] and move.length() > 0.1: # it walks the way it points
		move = _ahead() * move.length() * clampf(_ahead().dot(move.normalized()), 0.15, 1.0)
	var rate := 26.0 if state in [CHARGE, SLAM, BITE, SWIPE] else 5.0 if state == WHEEL else 8.0
	var v := _ahead() * 0.0 + move
	if v.length() > 0.2 and state not in [CHARGE, SLAM, BITE, SWIPE]:
		var found := Solid.way(world, global_position, v.normalized(), 1.7 + v.length() * 0.2, 0.36, 0.8, along, clampf(_to_him().length(), 3.0, 14.0) if angry else 4.0)
		along = found[1]
		v = found[0] * v.length()
	if v.length() > 0.2 and _blocked(v.normalized() * (0.9 + v.length() * 0.15)):
		var found := false
		# round it, and on the same side until it is past
		if dodging <= 0.0:
			dodge = 0.0
		for angle: float in [0.5, 0.9, 1.3, 1.7, 2.1]:
			for s: float in ([dodge] if dodge != 0.0 else [round_side, -round_side]):
				if not found and not _blocked(v.normalized().rotated(Vector3.UP, angle * s) * 1.4):
					v = v.rotated(Vector3.UP, angle * s)
					found = true
					dodge = s
					dodging = 1.2
		if not found:
			dodge = -dodge
		if not found or state == CHARGE:
			v = Vector3.ZERO
	# slower uphill, and no faster over the ground than on the flat
	if v.length() > 0.2:
		var rise := _rise(v.normalized() * 1.0)
		v *= (1.0 - 0.45 * clampf(rise, 0.0, 1.0)) / sqrt(1.0 + rise * rise)
	slide = slide.lerp(v, 1.0 - exp(-dt * rate))
	if slide.length() > 0.05 and not _can_walk(slide.normalized() * 0.6): # whatever it was doing, not over the edge
		slide = Vector3.ZERO
	speed = slide.length()
	var p := _off_trunks(global_position + slide * dt)
	var free := Solid.stop(world, global_position, p, rotation.y, posts)
	if free != p: # and it is not pushed over an edge
		var aside := (free - global_position) * Vector3(1, 0, 1)
		p = free if aside.length() < 0.001 or _can_walk(aside.normalized() * 0.6) and _can_walk(aside) else global_position
	rotation.y = Solid.turned(world, p, faced, rotation.y, posts)
	global_position = Vector3(p.x, _soil(p.x, p.z), p.z)
var slide := Vector3.ZERO
var along := 0.0 # which side of a building it goes round by (solid.gd)

## Its shoulders do not go through a trunk: it slides along it
func _off_trunks(p: Vector3) -> Vector3:
	var bases: Node = world.get("bases")
	if bases == null:
		return p
	var seen := {}
	for q: Vector2 in [Vector2(-0.6, -0.6), Vector2(0.6, -0.6), Vector2(-0.6, 0.6), Vector2(0.6, 0.6)]: # it may stand at the edge of a cell
		seen[Vector2i(floori((p.x + q.x) / 24.0), floori((p.z + q.y) / 24.0))] = true
	for cell: Vector2i in seen:
		for t: Array in bases.cells.get(cell, []):
			var off := Vector2(p.x - t[0].origin.x, p.z - t[0].origin.z)
			var least: float = t[2] * t[0].basis.x.length() + 0.33
			if off.length() < least and off:
				off = off.normalized() * least
				p.x = t[0].origin.x + off.x
				p.z = t[0].origin.z + off.y
	return p

## How the ground goes that way: metres up for each metre on
func _rise(to: Vector3) -> float:
	var p := global_position + to
	return (_soil(p.x, p.z) - _soil(global_position.x, global_position.z)) / maxf(to.length(), 0.01)

## Whether a bear would go there: not up a wall, not over an edge, not into the water
func _can_walk(to: Vector3) -> bool:
	var n := ceili(to.length() / 0.4)
	var from := global_position
	var was := _soil(from.x, from.z)
	for i in n:
		var p := from + to * (i + 1.0) / n
		var y := _soil(p.x, p.z)
		var k := (y - was) / (to.length() / n)
		if k > UP or k < -DOWN:
			return false
		was = y
	return not world.has_method("_soil") or was > 3.0

func _blocked(to: Vector3) -> bool:
	if not _can_walk(to):
		return true
	var from := global_position + Vector3.UP * 0.8
	var end := global_position + to
	end.y = _soil(end.x, end.z) + 0.8
	var q := PhysicsRayQueryParameters3D.create(from, end)
	q.collision_mask = Solid.MASK
	q.exclude = Solid.beside(player)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit and hit.normal.y < 0.7

func _notice() -> void:
	post = global_position
	route.clear()
	goal = Vector3.INF
	busy_with = ""
	_go(LOOK)

# ---------- its day

## Left alone by day it noses about in front of its den, and now and then walks out along one of its trails and back.
## When it gets dark it goes home, and in.
var since := 0.0
func _amble(dt: float) -> Vector3:
	next -= dt
	if bedtime() and todo != ["bed"]:
		todo = ["bed"]
		busy_with = ""
		_way_home()
		route.append(lair.tunnel(-3.2))
		goal = route.pop_front()
		next = 14.0
	if goal != Vector3.INF:
		var to := (goal - global_position) * Vector3(1, 0, 1)
		if to.length() < 0.8 or next < 0.0:
			var turns_back := not trail.is_empty() and goal == trail[-1]
			if next < 0.0 and to.length() > 3.0 and not bedtime():
				_way_home() # something is in the way: it leaves it
			goal = Vector3.INF
			if route and (bedtime() or not turns_back and randf() < 0.72):
				goal = route.pop_front()
				next = 14.0
			elif bedtime():
				if lair.own(global_position.x, global_position.z).distance_to(Vector2(0, -3.2)) < 1.5:
					depth = -3.2
					stage = 0
					_go(IN)
				else: # it did not get there: once more, from the front
					todo.clear()
			else:
				_do_something()
		return to.limit_length(1.15 if route else 0.95)
	since += dt
	if busy_with == "yawn":
		beast.want.sniff = 0.7
		beast.want.jaw = smoothstep(0.3, 1.0, since) * (1.0 - smoothstep(1.7, 2.2, since))
	elif busy_with == "dig": # for roots and grubs: it rakes the ground towards itself, and then puts its nose in
		var rake := fmod(since, 1.1) / 1.1
		var digs := smoothstep(0.0, 0.6, since) * smoothstep(0.0, 0.5, next) * float(fmod(since, 6.0) < 4.4)
		beast.want.eat = 0.75 if digs > 0.0 else 1.0
		_paw(1, Vector3(-0.12, 0.03 + 0.17 * sin(PI * smoothstep(0.55, 1.0, rake)), lerpf(0.66, 0.30, smoothstep(0.0, 0.55, rake)) if rake < 0.55 else lerpf(0.30, 0.66, smoothstep(0.55, 1.0, rake))), digs)
	elif busy_with:
		beast.want[busy_with] = 1.0
		if busy_with == "scratch":
			beast.want.sit = 0.45
	if next < 0.0:
		busy_with = ""
		if todo:
			_do_something()
		elif route:
			goal = route.pop_front()
			next = 14.0
		elif stops <= 0 and lair and lair.trails:
			stops = randi_range(1, 3)
			trail.assign(lair.trails.pick_random())
			route.assign(trail)
			var back := trail.duplicate()
			back.reverse()
			route.append_array(back.slice(1))
			goal = route.pop_front()
			next = 14.0
		else:
			stops -= 1
			trail.clear()
			goal = _near_home()
			next = 14.0
	return Vector3.ZERO

func _do_something() -> void:
	busy_with = todo.pop_front() if todo else ["eat", "eat", "dig", "dig", "sniff", "sniff", "sit", "scratch", "yawn", "shake"].pick_random()
	next = 1.0 if busy_with == "shake" else 2.4 if busy_with == "yawn" else randf_range(4.0, 10.0)
	since = 0.0

## A place in front of the den that it can walk to
func _near_home() -> Vector3:
	for i in 10:
		var p := den + Vector3(randf_range(-9.0, 9.0), 0, randf_range(-9.0, 9.0))
		p.y = _soil(p.x, p.z)
		if p.distance_to(hole) > 4.5 and _easy(global_position, p):
			return p
	return den

## Whether the ground between the two is easy all the way
func _easy(a: Vector3, b: Vector3) -> bool:
	var n := maxi(1, ceili(Vector2(b.x - a.x, b.z - a.z).length()))
	var was := _soil(a.x, a.z)
	for i in n:
		var p := a.lerp(b, (i + 1.0) / n)
		var y := _soil(p.x, p.z)
		if absf(y - was) > 0.62:
			return false
		was = y
	return true

## Back along the trail, from the place on it that is nearest
func _way_home() -> void:
	route.clear()
	var best := 0
	for i in trail.size():
		if trail[i].distance_to(global_position) < trail[best].distance_to(global_position):
			best = i
	for i in range(best, -1, -1):
		if i < trail.size():
			route.append(trail[i])
	if route.is_empty() or route[-1] != den:
		route.append(den)

# ---------- in its den

func _put_inside(turn: float) -> void: # turn: 0 it looks into the hill, PI out of it
	global_position = lair.tunnel(depth)
	rotation.y = atan2(-lair.into.x, -lair.into.y) + turn
	beast.roof = lair.floor_y + 0.03 + maxf(0.0, depth) * 0.05

## How low it must make itself to fit
func _flatten() -> void:
	var low := smoothstep(-2.3, -1.3, depth)
	beast.want.crouch = low
	beast.want.lie = 0.42 * low
	beast.want.low = 0.8 * low

## In head first, round in the dark, and back until its nose is at the mouth
func _go_in(dt: float) -> void:
	var facing := atan2(-lair.into.x, -lair.into.y)
	_flatten()
	match stage:
		0:
			var to: Vector3 = (lair.tunnel(-2.7) - global_position) * Vector3(1, 0, 1)
			rotation.y = rotate_toward(rotation.y, facing, dt * 1.4)
			global_position += to.limit_length(0.6 * dt)
			global_position.y = _soil(global_position.x, global_position.z)
			depth = lair.own(global_position.x, global_position.z).y
			if to.length() < 0.05 and absf(angle_difference(rotation.y, facing)) < 0.05:
				depth = -2.7
				stage = 1
		1:
			depth = minf(2.5, depth + dt * 0.55)
			_put_inside(0.0)
			if depth >= 2.5:
				stage = 2
				t = 0.0
		2:
			_put_inside(smoothstep(0.0, 3.0, t) * PI)
			if t > 3.0:
				stage = 3
		3:
			depth = maxf(REST, depth - dt * 0.35)
			_put_inside(PI)
			if depth <= REST:
				up_in = randf_range(8.0, 25.0)
				_go(SLEEP)

## How far off he can be heard: hardly when he creeps, and through the whole wood when he runs
func _loud() -> float:
	var v: float = (player.velocity * Vector3(1, 0, 1)).length()
	if player.rolling > 0.0:
		return 11.0
	if player.crouched:
		return 1.1 + minf(v, 1.5) * 0.7
	return 2.2 + v * 2.6

func _sleep(dt: float, far: float) -> void:
	_put_inside(PI)
	beast.want.lie = 1.0
	beast.want.low = 1.0 - smoothstep(0.40, 0.60, stir)
	beast.asleep = move_toward(beast.asleep, 1.0 if stir < 0.45 else 0.0, dt * 1.5)
	var was := stir
	var loud := _loud()
	if far - REST < loud:
		stir += dt * lerpf(0.25, 1.3, clampf(1.0 - (far - REST) / loud, 0.0, 1.0))
	else:
		stir = maxf(0.0, stir - dt * 0.12)
	if stir > 0.45: # a warning: it lifts its head
		beast.want.ears = 0.6
		beast.want.alarm = 0.5
		if was <= 0.45:
			_say("huff")
	elif far < 16.0:
		if fmod(t, 5.46) < dt: # with its breath
			_say("snore")
		beast.want.ears = 1.0 if fmod(t, 9.0) < 0.15 else 0.0
	if stir >= 1.0:
		roused = true
		_say("growl")
		_go(OUT)
	elif not bedtime():
		up_in -= dt * float(far < 70.0)
		if up_in < 0.0:
			roused = false
			todo = ["yawn", "shake", "sniff"]
			rose.emit()
			_go(OUT)

signal rose # it got up by itself

func _come_out(dt: float, far: float) -> void:
	beast.asleep = move_toward(beast.asleep, 0.0, dt * 2.0)
	if t < (0.3 if angry else 0.9):
		beast.want.lie = 0.8
		return
	depth -= dt * (2.6 if angry else 1.3 if roused else 0.5)
	_flatten()
	_put_inside(PI)
	if depth > -2.7:
		return
	beast.roof = INF
	stir = 0.0
	post = global_position
	if angry:
		_enrage()
	elif roused or far < 9.0:
		roused = false
		_notice()
	else:
		busy_with = ""
		next = 0.0
		goal = Vector3.INF
		_go(CALM)

## Its breath shows when his does
func _breathe(_dt: float, far: float) -> void:
	var e: Node = world.get("evening")
	var cold := 0.0 if e == null else 0.8 if e.morning and e.noon < 0.2 else smoothstep(0.32, 0.60, e.now)
	breath.strength = cold * 0.9 if far < 40.0 else 0.0
	breath.effort = clampf(speed / 6.0, 0.0, 1.0)
	breath.global_position = beast.where("head") - global_basis.z * 0.36
	breath.global_rotation = Vector3(-0.15, global_rotation.y, 0)

# ---------- its wounds

## The knife has reached it
func cut_by(power: float, deep: bool) -> void:
	var much := maxf(power, 1.0) if deep else 2.0 if power > 1.9 else 1.0 # the better knife
	wound += much
	since_cut += much
	_bleed(deep)
	cut.emit(deep)
	if wound >= tough - 0.01:
		_die()
		return
	if not angry:
		angry = true
	if inside(): # it has to get out first
		roused = true
		_say("roar")
		if state != OUT:
			_go(OUT)
		return
	# a blow that is already on its way lands all the same
	if (deep or since_cut >= 4.0) and state not in [CHARGE, SLAM, BACK, WHEEL]:
		since_cut = 0.0
		slip = -_to_him().normalized() * 2.2
		_say("roar" if wound > tough * 0.5 else "growl")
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
	wound = tough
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
