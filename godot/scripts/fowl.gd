extends Node3D
## What a wild bird wants to do (docs/wildlife.md). How it looks and moves is bird.gd, and wildlife.gd decides which are there.
## PERCH: it sits, on a trunk, a rock or the ground, and does what birds do. FLY: to a place, where it lands. SOAR: round and round
## with still wings. PASS: straight on, to the end of what he can see. HIDE: flat among the plants, until he nearly treads on it.

const Bird := preload("res://scripts/bird.gd")
const Solid := preload("res://scripts/solid.gd")
enum {PERCH, FLY, SOAR, PASS, HIDE}
# flies: metres a second. shy: how near he may come
const WAYS := {
	"chickadee": {"flies": 6.0, "shy": 3.6}, "raven": {"flies": 9.0, "shy": 13.0}, "eagle": {"flies": 13.0, "shy": 60.0},
	"owl": {"flies": 7.0, "shy": 11.0}, "grouse": {"flies": 12.0, "shy": 4.4}, "goose": {"flies": 15.0, "shy": 60.0}}
var world: Node3D
var wild: Node
var player: CharacterBody3D
var kind := ""
var bird: Bird
var state := PERCH
var t := 0.0
var long := 3.0
var does := ""
var next_does := 0.0
var goal := Vector3.ZERO
var out := Vector3.ZERO # which way the bark it lands on faces, or zero for level ground
var v := Vector3.ZERO
var center := Vector3.ZERO
var wide := 30.0
var angle := 0.0
var turns := 1.0
var gone := false
var last := false # it goes away after this flight
var bank := 0.0
var near := 30.0
var flock: Array = []
var hop := Vector3.ZERO
var beat := 0.0
var leaves := false # an owl: it flies as soon as it is there

func _init(k: String, w: Node3D, among: Node, bigger := 1.0) -> void:
	kind = k
	world = w
	wild = among
	player = w.player
	bird = Bird.new(k, w, bigger)
	for n: String in Bird.RATES:
		bird.want[n] = 0.0
		bird.has[n] = 0.0
	bird.want.flap = 1.0
	add_child(bird)

func _go(s: int) -> void:
	state = s
	t = 0.0

## Sits there from the start
func sit(p: Vector3, facing := Vector3.ZERO) -> void:
	position = p
	out = facing
	_stand(facing)
	long = randf_range(3.0, 9.0)
	_go(PERCH)

func _stand(facing: Vector3) -> void:
	if facing:
		# on the side of a trunk it hangs on with its feet, a little tipped back
		var side := (Vector3.UP * 0.86 + facing * 0.5).normalized()
		var x := (-facing).cross(side).normalized()
		basis = Basis(x, side, x.cross(side))
	else:
		basis = Basis(Vector3.UP, rotation.y)

func fly(to: Vector3, facing := Vector3.ZERO, for_good := false) -> void:
	if state != FLY:
		v = -global_basis.z * 0.6 + Vector3.UP * 1.4 + facing * 0.2 + out * 1.5
	goal = to
	out = facing
	last = for_good
	bird.want.fly = 1.0
	_go(FLY)

func soar(c: Vector3, r: float, a: float, way := 1.0) -> void:
	center = c
	wide = r
	angle = a
	turns = way
	bird.want.fly = 1.0
	bird.has.fly = 1.0
	_go(SOAR)

func past(from: Vector3, way: Vector3) -> void:
	position = from
	v = way
	bird.want.fly = 1.0
	bird.has.fly = 1.0
	_go(PASS)

func live(dt: float) -> void:
	t += dt
	near = player.global_position.distance_to(global_position)
	if leaves:
		leaves = false
		wild._owl_flies(self)
	match state:
		PERCH:
			_perched(dt)
		HIDE:
			bird.want.crouch = 1.0
			bird.look = Vector2.ZERO
			var quick := Vector2(player.velocity.x, player.velocity.z).length()
			if near < WAYS[kind].shy + quick * 0.5 and not wild.busy():
				world.sound.play("grouse" if world.sound.TAKES.has("grouse") else "rustle", global_position + Vector3.UP * 0.5, 2.0)
				world.sound.play("rustle", global_position, 2.0)
				bird.has.fly = 0.4
				var way := (global_position - player.global_position) * Vector3(1, 0, 1)
				way = way.normalized().rotated(Vector3.UP, randf_range(-0.6, 0.6))
				rotation.y = atan2(-way.x, -way.z)
				var p := global_position + way * randf_range(38.0, 55.0)
				fly(world.at(p.x, p.z), Vector3.ZERO, true)
				v = way * 6.0 + Vector3.UP * 5.0
		FLY:
			_fly(dt)
		SOAR:
			angle += turns * WAYS[kind].flies / wide * dt
			var p := center + Vector3(cos(angle), 0, sin(angle)) * wide * (1.0 + 0.18 * sin(angle * 0.37))
			p.y += sin(angle * 0.7 + wide) * wide * 0.10
			v = (p - global_position) / maxf(dt, 0.001) if global_position.distance_to(p) < 6.0 else Vector3(-sin(angle), 0, cos(angle)) * turns * WAYS[kind].flies
			global_position = p
			beat += dt
			bird.want.flap = 1.0 if fmod(beat, 11.0 if kind == "eagle" else 5.5) < (1.8 if kind == "eagle" else 1.6) else 0.0
			_face(dt, -turns * (0.30 if kind == "eagle" else 0.38))
		PASS:
			global_position += v * dt
			bird.want.flap = 1.0
			_face(dt, 0.0)
			if t > 25.0 and near > 700.0 or t > 110.0:
				gone = true
	bird.live(dt, near)

func _face(dt: float, tips: float) -> void:
	bank = lerpf(bank, tips, 1.0 - exp(-dt * 3.0))
	if v.length() < 0.1:
		return
	var way := v.normalized()
	way.y = clampf(way.y, -0.6, 0.6)
	var b := Basis.looking_at(way.normalized()) * Basis(Vector3.BACK, bank)
	global_basis = b if state != FLY else global_basis.orthonormalized().slerp(b, 1.0 - exp(-dt * 9.0))

func _fly(dt: float) -> void:
	var how: Dictionary = WAYS[kind]
	var to := goal - global_position
	var far := to.length()
	# up first, across, and down to it with its wings held against the air
	var aim := goal + Vector3.UP * clampf(Vector2(to.x, to.z).length() * 0.22, 0.0, 6.0)
	var fast: float = how.flies * clampf(far / (how.flies * 0.42), 0.16, 1.0)
	var want := (aim - global_position).normalized() * fast
	# it does not fly into the ground or a trunk
	var low: float = global_position.y - world._soil(global_position.x, global_position.z)
	if far > 3.0 and low < 1.2:
		want.y = maxf(want.y, 1.6)
	if far > 2.5:
		var flat := wild.round_trunks(global_position, Vector3(want.x, 0, want.z).normalized(), 0.5, goal) as Vector3
		var l := Vector2(want.x, want.z).length()
		want = Vector3(flat.x * l, want.y, flat.z * l)
	var before := atan2(v.x, v.z)
	v = v.lerp(want, 1.0 - exp(-dt * (3.2 if far > 2.0 else 9.0)))
	if far > 0.6: # nor into a wall: up and over it
		var flat_v := v * Vector3(1, 0, 1)
		if flat_v.length() > 0.5 and Solid.way(world, global_position, flat_v.normalized(), minf(flat_v.length() * 0.8, far), 0.2, 0.0, 1.0)[0] != flat_v.normalized():
			v.y = lerpf(v.y, 4.0, 1.0 - exp(-dt * 10.0))
		v = Solid.slide(world, global_position, v, dt, 0.18)
	global_position += v * dt
	var turned := angle_difference(before, atan2(v.x, v.z)) / maxf(dt, 0.001)
	bird.want.brake = 1.0 if far < how.flies * 0.30 else 0.0
	beat += dt
	# small birds bound through the air: a burst of beats, then closed wings
	bird.want.flap = 1.0 if far < how.flies or t < 1.2 or fmod(beat, 0.9 if kind == "chickadee" else 3.2) < (0.6 if kind == "chickadee" else 2.0) else 0.0
	_face(dt, clampf(turned * 0.35, -0.8, 0.8))
	if far < 0.10 + how.flies * dt or t > 20.0:
		if last and near > 26.0:
			gone = true
		global_position = goal
		bird.want.fly = 0.0
		bird.want.brake = 0.0
		if last or not out:
			rotation = Vector3(0, atan2(-v.x, -v.z), 0)
		_stand(out)
		bird.land()
		long = randf_range(3.0, 10.0)
		_go(HIDE if kind == "grouse" else PERCH)

func _perched(dt: float) -> void:
	next_does -= dt
	if next_does < 0.0:
		next_does = randf_range(0.4, 1.8)
		bird.look = Vector2(randf_range(-1.1, 1.1), randf_range(-0.3, 0.5))
		does = ["", "", "peck" if not out or kind == "chickadee" else "", "preen", "", "shake", "fluff"].pick_random()
		if kind == "owl":
			does = ["", "", "", "fluff"].pick_random()
			next_does = randf_range(1.5, 5.0)
			if near < 30.0: # it looks at him, however it sits
				var to: Vector3 = global_basis.inverse() * (player.cam.global_position - bird.where("head"))
				bird.look = Vector2(clampf(atan2(-to.x, -to.z), -2.4, 2.4), 0.0)
		if does == "preen":
			next_does = 2.5
		if does == "" and not out and kind in ["raven", "chickadee"]: # a few steps, or hops
			var a := randf() * TAU
			hop = Vector3(cos(a), 0, sin(a)) * (0.5 if kind == "raven" else 0.35)
	for n: String in ["peck", "preen", "shake", "fluff"]:
		bird.want[n] = 1.0 if n == does else 0.0
	if hop and not out:
		rotation.y = lerp_angle(rotation.y, atan2(-hop.x, -hop.z), 1.0 - exp(-dt * 10.0))
		var s := minf(hop.length(), dt * (0.45 if kind == "raven" else 0.5))
		var p := global_position + hop.normalized() * s
		p = Solid.stop(world, global_position, p, rotation.y, [[0.05, 0.09, 0.05, 0.3]])
		global_position = Vector3(p.x, world._soil(p.x, p.z), p.z)
		hop -= hop.normalized() * s
		if hop.length() < 0.02:
			hop = Vector3.ZERO
	if near < WAYS[kind].shy and not wild.busy():
		wild.flush(self)
