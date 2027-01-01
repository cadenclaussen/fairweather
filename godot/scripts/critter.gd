extends Node3D
## What a wild animal on the ground wants to do (docs/wildlife.md). How it looks and moves is beast.gd. wildlife.gd decides which ones
## are there and calls `live()`. They go about their day until he comes near, and each has its own way of dealing with him.
## `gone` tells wildlife.gd that it may be taken away.

const Beast := preload("res://scripts/beast.gd")
const Solid := preload("res://scripts/solid.gd")
# walks, runs: metres a second. minds: how near he may come before it watches him. flees: and before it goes
const WAYS := {
	"squirrel": {"walks": 0.9, "runs": 4.2, "minds": 13.0, "flees": 7.0, "does": ["eat", "sit", "sit", "eat", "alarm"], "roams": 5.0},
	"chipmunk": {"walks": 0.8, "runs": 3.6, "minds": 10.0, "flees": 5.0, "does": ["eat", "sit", "wash", "eat"], "roams": 5.0},
	"hare": {"walks": 0.9, "runs": 9.5, "minds": 17.0, "flees": 6.0, "does": ["eat", "eat", "eat", "sit", "wash", "scratch"], "roams": 7.0},
	"ermine": {"walks": 1.7, "runs": 5.0, "minds": 11.0, "flees": 5.5, "does": ["up", "low", "up"], "roams": 14.0},
	"marmot": {"walks": 0.6, "runs": 3.4, "minds": 46.0, "flees": 19.0, "does": ["eat", "eat", "up", "lie", "sit"], "roams": 5.0},
	"fox": {"walks": 1.1, "runs": 8.0, "minds": 40.0, "flees": 15.0, "does": ["low", "sit", "stand", "scratch", "low"], "roams": 26.0},
	"goat": {"walks": 0.6, "runs": 3.0, "minds": 45.0, "flees": 16.0, "does": ["eat", "eat", "stand", "lie", "lie", "scratch"], "roams": 7.0},
	"doe": {"walks": 0.9, "runs": 11.0, "minds": 52.0, "flees": 29.0, "does": ["eat", "eat", "eat", "stand", "scratch"], "roams": 9.0},
	"buck": {"walks": 0.9, "runs": 11.0, "minds": 52.0, "flees": 29.0, "does": ["eat", "eat", "stand", "stand"], "roams": 9.0},
	"elk": {"walks": 1.0, "runs": 10.0, "minds": 90.0, "flees": 48.0, "does": ["stand", "eat", "stand", "eat", "call"], "roams": 10.0},
	"cow": {"walks": 1.0, "runs": 10.0, "minds": 90.0, "flees": 48.0, "does": ["eat", "eat", "eat", "stand", "lie"], "roams": 14.0}}
enum {ROAM, DO, WATCH, FREEZE, RUN, CLIMB, UP, DOWN, SNIFF}
var world: Node3D
var wild: Node # wildlife.gd
var player: CharacterBody3D
var kind := ""
var how: Dictionary
var beast: Beast
var state := DO
var t := 0.0
var long := 3.0
var does := ""
var home := Vector3.ZERO
var goal := Vector3.INF
var speed := 0.0
var herd: Array = [] # those it lives with: they lift their heads together, and run together
var tree: Array = [] # [t, stem, radius] of a trunk (tree_bases.gd)
var round_it := 0.0 # where it is on the trunk
var high := 0.0
var top := 3.0
var calm := 5.0 # seconds since he came too near
var gone := false
var zig := 0.0
var sound_wait := 0.0
var away_from := Vector3.INF
var hides := Vector3.INF # a marmot's hole
var near := 30.0
var steer := 0.0

func _init(k: String, w: Node3D, among: Node, bigger := 1.0) -> void:
	kind = k
	world = w
	wild = among
	player = w.player
	how = WAYS[k]
	beast = Beast.new(k, w, bigger)
	add_child(beast)
	posts = Solid.posts(beast)

func _ready() -> void:
	home = position
	rotation.y = randf() * TAU
	long = randf_range(1.0, 5.0)
	_pick()
	beast.land()

func _go(s: int) -> void:
	state = s
	t = 0.0

func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)

func _want(of: Dictionary) -> void:
	for n: String in beast.want:
		beast.want[n] = of.get(n, 0.0)

func _pick() -> void:
	does = how.does.pick_random()
	long = randf_range(3.0, 8.0) * (1.7 if beast.size > 0.4 else 1.0)
	_go(DO)

## How loud and quick he is makes him seem nearer
func _senses() -> float:
	var d := _flat(player.global_position - global_position).length()
	var v := Vector2(player.velocity.x, player.velocity.z).length()
	return d * (1.45 if player.crouched else 1.0) / (1.45 if v > 3.0 else 1.0 if v > 0.4 else 0.85)

func live(dt: float) -> void:
	t += dt
	calm += dt
	sound_wait -= dt
	near = player.global_position.distance_to(global_position)
	var felt := _senses()
	match state:
		CLIMB, UP, DOWN:
			_on_trunk(dt)
			beast.live(dt, near)
			return
		DO, ROAM:
			_busy(dt)
			if wild.busy():
				pass # a scene goes on: they take no notice
			elif felt < how.flees:
				startle()
			elif felt < how.minds and calm > 2.0:
				_notice()
		WATCH:
			speed = 0.0
			_want({"alarm": 1.0, "sit": 1.0 if kind in ["marmot", "ermine", "squirrel", "chipmunk"] else 0.0})
			beast.look = player.cam.global_position
			if felt < how.flees:
				startle()
			elif t > long:
				if kind == "fox" and felt < how.minds * 0.7: # it keeps its distance, without hurry
					goal = _away(14.0)
					_go(ROAM)
				else:
					calm = -6.0
					_pick()
		FREEZE: # flat on the ground, and not a hair moves
			speed = 0.0
			_want({"crouch": 1.0, "ears": 1.0})
			beast.look = Vector3.INF
			if felt < how.flees * 0.8:
				_bolt()
			elif felt > how.minds + 3.0 or t > 14.0:
				calm = -8.0
				_pick()
		RUN:
			_run(dt)
		SNIFF:
			_sniff(dt)
	_move(dt)
	beast.live(dt, near)

## He is there, but not too near yet
func _notice() -> void:
	long = randf_range(2.5, 5.0)
	match kind:
		"hare":
			_go(FREEZE)
			return
		"marmot":
			_say("marmot", 7.0)
		"chipmunk":
			_say("chipmunk", 8.0)
		"squirrel":
			if randf() < 0.5:
				_say("squirrel", 9.0)
	_go(WATCH)
	for f: Node3D in herd: # their heads come up together
		if f != self and is_instance_valid(f) and f.state in [DO, ROAM]:
			f.long = long + randf()
			f._go(WATCH)
			f.t = -randf_range(0.0, 0.35)

func startle(from := Vector3.INF) -> void:
	if state in [RUN, CLIMB, UP]:
		return
	away_from = from
	match kind:
		"hare":
			if state != FREEZE and _senses() > how.flees * 0.8 and from == Vector3.INF:
				_go(FREEZE)
				return
		"marmot":
			_say("marmot", 3.0)
	_bolt()
	for f: Node3D in herd:
		if f != self and is_instance_valid(f) and f.is_inside_tree() and not f.state in [RUN]:
			f.away_from = from
			f._bolt()

func _bolt() -> void:
	calm = 0.0
	_go(RUN)
	goal = Vector3.INF
	tree = []
	if kind in ["squirrel", "chipmunk"]:
		tree = wild.trunk(global_position, player.global_position, 13.0, kind == "squirrel")
	if kind in ["hare", "ermine"]:
		world.sound.play("rustle", global_position, -4.0)
		world.sound.mark("animal", global_position)
	if kind in ["doe", "buck", "cow", "elk"]:
		world.sound.play("rustle", global_position, 2.0)
		world.sound.mark("animal", global_position)

func _away(far: float) -> Vector3:
	var from := away_from if away_from != Vector3.INF else player.global_position
	var out := _flat(global_position - from).normalized()
	for i in 8:
		var p := global_position + out.rotated(Vector3.UP, (i + 1) / 2 * 0.45 * (1.0 if i % 2 else -1.0)) * far
		if wild.fits(p, how.get("steep", 0.9)):
			return p
	return global_position + out * far

func _run(dt: float) -> void:
	_want({"alarm": 0.4})
	beast.look = Vector3.INF
	speed = how.runs
	if tree:
		var foot: Vector3 = tree[0].origin
		var out := _flat(foot - global_position)
		goal = foot
		if out.length() < tree[2] + beast.size * 1.6 + 0.12:
			if kind == "chipmunk": # into its hole between the roots
				gone = true
				visible = false
				return
			round_it = atan2(-out.x, -out.z)
			high = 0.15
			top = randf_range(3.0, 5.5)
			beast.cling = true
			_go(CLIMB)
		return
	if hides != Vector3.INF:
		goal = hides
		if _flat(hides - global_position).length() < 0.25:
			visible = false # under its rock, and it comes out again when he is gone
			speed = 0.0
			if _senses() > how.flees * 1.6 and t > 14.0:
				visible = true
				beast.land()
				_go(WATCH)
				long = 6.0
		return
	if goal == Vector3.INF or _flat(goal - global_position).length() < 2.5:
		goal = _away(14.0 if beast.size < 0.4 else 26.0)
	if kind == "hare": # it throws itself from side to side
		zig -= dt
		if zig < 0.0:
			zig = randf_range(0.35, 0.8)
			steer = randf_range(0.35, 0.75) * (-1.0 if steer > 0.0 else 1.0)
	if t > 3.0 and _senses() > how.minds * 1.5:
		steer = 0.0
		home = global_position
		if near > 65.0 and not kind in ["goat", "elk", "cow", "doe", "buck"]:
			gone = true
		_go(WATCH)
		long = 5.0

func _busy(_dt: float) -> void:
	beast.look = Vector3.INF
	if state == ROAM:
		_want({"low": 0.5} if kind in ["ermine", "fox"] else {})
		speed = how.walks
		if goal == Vector3.INF or _flat(goal - global_position).length() < 0.2 + beast.size * 0.6 or t > 20.0:
			_pick()
		return
	speed = 0.0
	var w := {}
	match does:
		"sit":
			w = {"sit": 1.0, "hands": 1.0 if kind in ["squirrel", "chipmunk"] else 0.0}
		"up":
			w = {"sit": 1.0, "alarm": 0.5}
		"wash":
			w = {"sit": 1.0, "wash": 1.0}
		"scratch":
			w = {"scratch": 1.0 if fmod(t, 3.0) < 1.8 else 0.0, "sit": 0.4 if beast.size < 0.5 else 0.0}
		"alarm":
			w = {"alarm": 1.0}
			_say("squirrel", 14.0)
		"call":
			w = {"low": -0.6, "alarm": 0.4}
			if t > 0.6 and near < 420.0 and sound_wait < 0.0 and TAKES.has("elk"):
				sound_wait = 50.0
				wild.far_say("elk", global_position)
		"eat", "lie", "low":
			w = {does: 1.0}
	if does == "stand" or does == "up": # it looks round
		beast.look = global_position + Vector3(sin(floorf(t * 0.6) * 2.4 + home.x), 0.15, cos(floorf(t * 0.6) * 2.4 + home.x)) * 9.0
	if t > long:
		var a := randf() * TAU
		var r: float = how.roams * sqrt(randf())
		goal = home + Vector3(cos(a), 0, sin(a)) * r
		if how.roams > 0.0 and (wild.fits(goal, how.get("steep", 0.9)) and does != "lie" or t > long * 3.0):
			_go(ROAM)
		else:
			_pick()

## The fox at the camp, looking for what is left of the hare
func _sniff(_dt: float) -> void:
	goal = home
	var to: float = _flat(home - global_position).length()
	speed = 0.0
	if to > 1.0:
		speed = 2.0 if to > 8.0 else 0.7
		_want({"low": 0.7, "crouch": 0.25})
	else:
		_want({"eat": 1.0 if fmod(t, 7.0) < 5.0 else 0.0, "alarm": 1.0 if fmod(t, 7.0) >= 5.0 else 0.0})
	beast.look = player.cam.global_position if fmod(t, 5.0) > 3.4 else Vector3.INF
	if _senses() < 6.5 or t > 45.0:
		home = _away(30.0)
		if t > 45.0:
			goal = home
			_go(ROAM)
		else:
			_bolt()

func _move(dt: float) -> void:
	if speed <= 0.0 or goal == Vector3.INF:
		return
	var to := _flat(goal - global_position)
	if to.length() < 0.03:
		return
	var dir := to.normalized().rotated(Vector3.UP, steer if state == RUN else 0.0)
	dir = wild.round_trunks(global_position, dir, beast.size, tree[0].origin if tree else Vector3.INF)
	var free := hides != Vector3.INF and to.length() < 1.2 # a marmot goes in under its rock
	if not free:
		var found := Solid.way(world, global_position, dir, minf(0.5 + beast.size * 2.2 + speed * 0.14, to.length() + 0.1), posts[0][1], posts[0][2] + minf(posts[0][1], 0.03 if posts[0][3] < 0.6 else 1.0), round_side, minf(to.length(), 14.0))
		dir = found[0]
		round_side = found[1]
	var quick: float = clampf(speed / how.runs, 0.0, 1.0)
	var faced := rotation.y
	var turn := rotate_toward(rotation.y, atan2(-dir.x, -dir.z), dt * lerpf(3.0, 9.0, quick) / sqrt(maxf(beast.size, 0.15)))
	rotation.y = turn
	var ahead := -global_basis.z
	var pace := speed * clampf(ahead.dot(dir), 0.2, 1.0)
	speed_now = move_toward(speed_now, pace, dt * how.runs * 3.0)
	if beast.kind in ["squirrel", "chipmunk"] and state == ROAM: # in short dashes
		if fmod(beast.clock, 1.3) > 0.75:
			speed_now = 0.0
	var p := global_position + ahead * minf(speed_now * dt, to.length())
	if not free:
		p = Solid.stop(world, global_position, p, rotation.y, posts)
		rotation.y = Solid.turned(world, p, faced, rotation.y, posts)
		# something stands where it wants to go: it thinks of another place
		held = held + dt if speed_now > 0.1 and (p - global_position).length() < speed_now * dt * 0.3 else maxf(0.0, held - dt)
		if held > 0.8:
			held = 0.0
			goal = Vector3.INF
			round_side = -round_side
			if state == ROAM:
				_pick()
	global_position = Vector3(p.x, world._soil(p.x, p.z), p.z)
var speed_now := 0.0
var posts: Array
var round_side := 0.0
var held := 0.0 # seconds that it has not got on
var TAKES: Dictionary = preload("res://scripts/sound.gd").TAKES

func _say(n: String, every: float) -> void:
	if sound_wait <= 0.0 and TAKES.has(n) and near < 70.0:
		sound_wait = every
		world.sound.play(n, global_position + Vector3.UP * 0.3)

## Up the trunk, always on the side he cannot see, with a look round it now and then
func _on_trunk(dt: float) -> void:
	var stem: PackedVector3Array = tree[1]
	var at: Transform3D = tree[0]
	var him := player.global_position - at.origin
	var hidden := atan2(-him.x, -him.z)
	var peeks := state == UP and fmod(t, 6.0) > 3.2
	var goes := hidden + (1.25 if peeks else 0.15)
	var turned := clampf(angle_difference(round_it, goes), -dt * 4.5, dt * 4.5)
	round_it += turned * (1.0 if state != DOWN else 0.0)
	var climbs := 0.0
	match state:
		CLIMB:
			climbs = 2.6 if fmod(t, 0.9) < 0.62 else 0.0 # in bursts
			_want({"alarm": 0.3})
			if high >= top:
				_go(UP)
		UP:
			_want({"alarm": 1.0})
			beast.look = player.cam.global_position if peeks else Vector3.INF
			if peeks:
				_say("squirrel", 6.0)
			if near < 3.5 and high < top + 2.0:
				climbs = 1.6
			if near > 15.0:
				if t > 12.0:
					_go(DOWN)
			else:
				t = fmod(t, 6.0)
		DOWN:
			climbs = -1.3
			_want({})
			if near < 8.0:
				_go(CLIMB)
	high += climbs * dt
	# along the trunk, which leans and bends
	var low: Vector3 = at * stem[0]
	var up := Vector3.UP
	var left := high
	for i in range(1, stem.size()):
		var end: Vector3 = at * stem[i]
		up = (end - low).normalized()
		var l := low.distance_to(end)
		if left <= l or i == stem.size() - 1:
			low += up * left
			break
		left -= l
		low = end
	var out := Vector3(sin(round_it), 0, cos(round_it))
	out = (out - up * out.dot(up)).normalized()
	var r: float = tree[2] * (1.0 if high < 1.0 else 0.92)
	var nose := (up * (climbs if climbs else (1.0 if state != DOWN else -1.0)) + out.cross(up) * -turned / maxf(dt, 0.001) * r * 0.6).normalized()
	if state == DOWN and high < 0.3:
		beast.cling = false
		global_position = Vector3(at.origin.x + out.x * (r + 0.2), 0, at.origin.z + out.z * (r + 0.2))
		global_position.y = world._soil(global_position.x, global_position.z)
		global_basis = Basis(Vector3.UP, atan2(-out.x, -out.z))
		beast.land()
		calm = -3.0
		home = global_position
		_pick()
		return
	global_position = low + out * r
	var want := Basis(nose.cross(out).normalized(), out, -nose)
	global_basis = want if t < dt * 1.5 else global_basis.orthonormalized().slerp(want.orthonormalized(), 1.0 - exp(-dt * 12.0))
	if state == CLIMB and t <= dt * 1.5 and high < 0.3:
		beast.land()
