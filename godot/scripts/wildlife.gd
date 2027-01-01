extends Node3D
## The wild animals of the valley (docs/wildlife.md): which are there, where, and when. How they behave is critter.gd (on the ground),
## fowl.gd (birds) and bear.gd. Small ones come and go near him, never appearing or going while he can see it. The bear, the goats, the
## marmots, the deer and the elk have places of their own.
## None of them goes near the lake: its water is poisoned, and that there are no birds is something Wren notices (docs/story.md).

const Critter := preload("res://scripts/critter.gd")
const Solid := preload("res://scripts/solid.gd")
const Fowl := preload("res://scripts/fowl.gd")
const Bear := preload("res://scripts/bear.gd")
const Pelt := preload("res://scripts/pelt.gd")
# Where the dens are: SITES in den.gd. Picked with a search: hillsides of 30 to 40 degrees with a flatter foot, trees around, off the
# story's paths, and to be reached on foot.
const GOATS := Vector2(29, 161) # on the cliffs above the wreck
const MARMOTS := [Vector2(-34, 92), Vector2(44, 108)]
const DEER := Vector2(8, 70) # the open slope above the wreck: in the meadow the grass would hide them
const ELK := Vector2(525, -950) # high enough to be seen over the trees from the lookouts' camp
# Picked with a search through the real forest: these can be seen past the trees, from round the fire and from the lookouts' camp
const GOAT_LEDGES := [Vector2(27.5, 165), Vector2(31, 156), Vector2(27, 170), Vector2(30, 150), Vector2(28.5, 163)]
const DEER_AT := [Vector2(2, 72), Vector2(-4, 72), Vector2(14, 68), Vector2(8, 70), Vector2(26, 62), Vector2(0, 78)]
const ELK_AT := [Vector2(505, -968), Vector2(515, -975), Vector2(525, -972), Vector2(520, -880), Vector2(495, -920), Vector2(535, -965), Vector2(545, -975), Vector2(560, -945), Vector2(510, -962)]
const LAKE := -205.0 # north of this, on this side, the shore begins
const CLOSE := 10.0 # nothing walks nearer to the fire than this, except the fox
const MOST := 5 # small animals near him at once
var world: Node3D
var day: Node # day_one.gd
var player: CharacterBody3D
var ground: Array = [] # critters
var birds: Array = []
var groups := {} # those with places of their own: name -> [critters]
var bear: Bear # the one at the nearest den. The dens are so far apart that he never meets two
var dens: Array[Node3D] = []
var here := 0 # which of the dens the bear belongs to
var den: Node3D: # that den
	get:
		return dens[here]
var up := {} # the dens whose bear has got up this morning
var dead := {} # the bears he has killed: number of the den -> {"at", "turn", "skinned"}
var coming: Array = [] # made, but not in the world yet: one a frame
var furs := 0 # how many he wears
var look := 1.0 # seconds until it looks again who is missing
var frame := 0
var wait := {"squirrel": 3.0, "chipmunk": 6.0, "hare": 12.0, "ermine": 50.0, "fox": 40.0, "grouse": 8.0, "chickadee": 5.0, "goose": 45.0, "owl": 6.0, "scraps": 60.0}
var waited := {} # how long each has been far away
var rng := RandomNumberGenerator.new()
var sang := 0.0

func _init(d: Node) -> void:
	day = d
	world = d.world
	player = world.player

func _ready() -> void:
	rng.randomize()
	Pelt.wear(false) # another game may have been played before
	dens.assign(world.dens)
	preload("res://scripts/skinning.gd").warm(world)

func busy() -> bool:
	return day != null and (day.busy or player.held)

func night() -> float:
	return 0.0 if world.evening.morning else smoothstep(0.60, 0.80, world.evening.now)

func second_day() -> bool:
	return day.step >= day.MORNING

# ---------- places

## Whether an animal can stand here: no water, not too steep, not in the camp
func fits(p: Vector3, steep := 0.9) -> bool:
	if p.z < LAKE and p.x < 260.0 or world.height(p.x, p.z) < 3.0:
		return false
	if Vector2(p.x, p.z).distance_to(world.FIRE) < CLOSE or absf(p.x) < 7.0 and p.z > -6.0 and p.z < 34.0: # the wreck, and its tail
		return false
	return world._slope(p.x, p.z) < steep and not Solid.full(world, Vector3(p.x, world._soil(p.x, p.z), p.z), 0.7, 0.15)

func _trunks(p: Vector3, far: float) -> Array:
	var out := []
	var n := ceili(far / 24.0)
	var c := Vector2i(floori(p.x / 24.0), floori(p.z / 24.0))
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			for q: Array in world.bases.cells.get(c + Vector2i(i, j), []):
				if Vector2(q[0].origin.x - p.x, q[0].origin.z - p.z).length() < far:
					out.append(q)
	return out

## The trunk to run to: [t, stem, radius in metres]. Not one that he stands nearer to.
func trunk(p: Vector3, him: Vector3, far: float, tall: bool) -> Array:
	var best := []
	var least := INF
	for q: Array in _trunks(p, far):
		var at: Vector3 = q[0].origin
		var r: float = q[2] * q[0].basis.x.length()
		if tall and r < 0.075:
			continue
		var d := Vector2(at.x - p.x, at.z - p.z).length() - 0.6 * minf(Vector2(at.x - him.x, at.z - him.z).length(), 12.0)
		if d < least:
			least = d
			best = [q[0], q[1], r]
	return best

## The same way, or past the trunks that stand in it. `but` is the one it wants to reach.
func round_trunks(p: Vector3, dir: Vector3, size: float, but := Vector3.INF) -> Vector3:
	var c := Vector2i(floori(p.x / 24.0), floori(p.z / 24.0))
	var push := Vector3.ZERO
	var look_to := 0.9 + size * 2.0
	for i in range(-1, 2):
		for j in range(-1, 2):
			var corner := Vector2(c.x + i, c.y + j) * 24.0
			if p.x < corner.x - 3.0 or p.x > corner.x + 27.0 or p.z < corner.y - 3.0 or p.z > corner.y + 27.0:
				continue
			for q: Array in world.bases.cells.get(c + Vector2i(i, j), []):
				var to: Vector3 = (q[0].origin - p) * Vector3(1, 0, 1)
				var l := to.length()
				if l > look_to + 0.4 or l < 0.01 or but != Vector3.INF and q[0].origin.distance_squared_to(but) < 1.0:
					continue
				var along := to.dot(dir)
				if along < -0.1:
					continue
				var side := to - dir * along
				var room: float = q[2] * q[0].basis.x.length() + 0.12 + size * 0.45
				if side.length() < room:
					push -= (side.normalized() if side.length() > 0.02 else dir.cross(Vector3.UP)) * (room - side.length()) / room * (1.6 - along / look_to)
	return (dir + push * 1.5).normalized() if push else dir

## Whether he can see this place, or could within a moment
func _seen(p: Vector3, wide := 0.72) -> bool:
	var to: Vector3 = p - player.cam.global_position
	var ahead: Vector3 = -player.cam.global_basis.z
	return to.normalized().dot(ahead) > cos(wide)

## A place near him that he does not see
func _spot(least: float, most: float, steep := 0.7) -> Vector3:
	for i in 14:
		var a := rng.randf() * TAU
		var r := rng.randf_range(least, most)
		var p := player.global_position + Vector3(cos(a), 0, sin(a)) * r
		if fits(p, steep) and (r > most * 0.8 and r > 40.0 or not _seen(p)):
			p.y = world.height(p.x, p.z)
			var clear := true
			for q: Array in _trunks(p, 1.0):
				clear = false
			if clear:
				return p
	return Vector3.INF

# ---------- who is there

func _add(kind: String, p: Vector3, bigger := 1.0) -> Critter:
	var c := Critter.new(kind, world, self, bigger)
	c.position = Vector3(p.x, world._soil(p.x, p.z), p.z)
	ground.append(c)
	coming.append(c)
	return c

func _bird(kind: String, p: Vector3, bigger := 1.0) -> Fowl:
	var b := Fowl.new(kind, world, self, bigger)
	b.position = p
	coming.append(b)
	birds.append(b)
	return b

func _count(kind: String) -> int:
	return ground.filter(func(c: Node3D) -> bool: return c.kind == kind).size() + birds.filter(func(c: Node3D) -> bool: return c.kind == kind).size()

func _herd(called: String, at: Vector2, far: float, on: bool, make: Callable) -> void:
	var there: bool = groups.has(called)
	var d := Vector2(player.global_position.x, player.global_position.z).distance_to(at)
	if on and not there and d < far:
		var all: Array = make.call()
		for c: Node3D in all:
			c.herd = all
		groups[called] = all
	elif there and (d > far * 1.15 or not on):
		var all: Array = groups[called].filter(func(c: Variant) -> bool: return is_instance_valid(c))
		if d > far * 1.15 or not all.any(func(c: Node3D) -> bool: return _seen(c.position) and c.near < 150.0):
			for c: Node3D in all:
				ground.erase(c)
				_free(c)
			groups.erase(called)

func _due(kind: String, again: float) -> bool:
	if wait[kind] > 0.0:
		return false
	wait[kind] = again * rng.randf_range(0.7, 1.4)
	return true

func _small() -> int:
	return ground.filter(func(c: Node3D) -> bool: return c.beast.size < 0.35 and c.near < 60.0).size()

func _process(dt: float) -> void:
	if day == null:
		return
	frame += 1
	for n: String in wait:
		wait[n] -= dt
	look -= dt
	if look <= 0.0 and not day.over:
		look = 0.7
		_missing()
		_leave()
		_shine()
	if coming:
		var c: Variant = coming.pop_front()
		if is_instance_valid(c) and not c.is_queued_for_deletion():
			add_child(c)
	var i := 0
	for c: Node3D in ground:
		i += 1
		_live(c, dt, frame + i)
	for b: Node3D in birds:
		i += 1
		_live(b, dt, frame + i)
	_sing(dt)

## What is far away moves less often, because nobody can tell
func _live(c: Node3D, dt: float, n: int) -> void:
	if not is_instance_valid(c) or c.gone or not c.is_inside_tree():
		return
	var each := 1 if c.near < 26.0 else 2 if c.near < 90.0 else 4
	var late: float = waited.get(c, 0.0) + dt
	if n % each == 0:
		waited[c] = 0.0
		c.live(minf(late, 0.2))
	else:
		waited[c] = late

func _leave() -> void:
	for list: Array in [ground, birds]:
		for c: Node3D in list.duplicate():
			var lost: bool = c.gone
			if not lost and list == ground and not groups.values().any(func(g: Array) -> bool: return c in g):
				lost = c.near > 75.0 and not _seen(c.position) or c.near > 130.0
			if not lost and c.kind in ["chickadee", "grouse"]:
				lost = c.near > 70.0 and c.state != Fowl.FLY
			if lost:
				list.erase(c)
				waited.erase(c)
				_free(c)

## Also those that have not come in yet
func _free(c: Node3D) -> void:
	coming.erase(c)
	c.queue_free()

func _missing() -> void:
	var p := player.global_position
	var dark := night()
	var step: int = day.step
	var by_lake: bool = p.z < LAKE + 40.0 and p.x < 330.0
	var quiet: bool = day.three.in_fog() or day.race.fighting() or (step >= day.HOWL and step <= day.FIRESIDE)
	var woods: float = world._woods(p.x, p.z)
	if dark < 0.4 and not by_lake and not quiet:
		if _small() < MOST:
			if _count("squirrel") < 2 and _due("squirrel", 22.0):
				var at := _spot(13.0, 32.0)
				if at != Vector3.INF and trunk(at, p, 7.0, true):
					_add("squirrel", at, rng.randf_range(0.9, 1.1))
			if _count("chipmunk") < 1 and _due("chipmunk", 40.0): # they sleep through the winter: from Day 4 there will be none
				var at := _spot(10.0, 26.0)
				if at != Vector3.INF and trunk(at, p, 8.0, false):
					_add("chipmunk", at)
			if _count("hare") < 1 and _due("hare", 70.0) and not (step >= day.WAIT and step <= day.COOK):
				var at := _spot(16.0, 40.0)
				if step >= day.TRACKS - 2 and step < day.WAIT: # where he will put the snare, for whoever watches
					var run: Array = preload("res://scripts/hare_tracks.gd").PATH
					var q: Vector2 = run[rng.randi() % run.size()]
					if not _seen(world.at(q.x, q.y)) and p.distance_to(world.at(q.x, q.y)) > 12.0:
						at = world.at(q.x, q.y)
				if at != Vector3.INF:
					_add("hare", at)
			if _count("ermine") < 1 and _due("ermine", 160.0):
				var at := _spot(18.0, 34.0)
				if at != Vector3.INF:
					_add("ermine", at)
		if _count("grouse") < 2 and woods > 0.12 and _due("grouse", 45.0):
			var at := _spot(14.0, 38.0)
			if at != Vector3.INF:
				var b := _bird("grouse", at)
				b.rotation.y = rng.randf() * TAU
				b._go(Fowl.HIDE)
		if _count("chickadee") == 0 and woods > 0.12 and _due("chickadee", 50.0):
			_flock()
	if not by_lake and not quiet and _count("fox") < 1:
		if step >= day.FED and day.from_fire() > 20.0 and Vector2(p.x, p.z).length() < 70.0 and _due("scraps", 200.0): # there was a hare on the fire
			var a := rng.randf() * TAU
			var at: Vector3 = world.at(world.FIRE.x + cos(a) * 26.0, world.FIRE.y + sin(a) * 26.0)
			if fits(at) and not _seen(at):
				var f := _add("fox", at)
				f.home = world.at(world.FIRE.x + 2.6, world.FIRE.y - 1.8)
				f._go(Critter.SNIFF)
		elif _due("fox", 110.0):
			var at := _spot(34.0, 55.0)
			if at != Vector3.INF:
				_add("fox", at)
	# those with places of their own
	_herd("goats", GOATS, 420.0, true, _goats)
	for i in MARMOTS.size():
		_herd("marmots%d" % i, MARMOTS[i], 95.0, dark < 0.4, _marmots.bind(MARMOTS[i]))
	_herd("deer", DEER, 260.0, dark < 0.6 and (not second_day() or world.evening.noon < 0.5), _deer)
	_herd("elk", ELK, 520.0, second_day() and dark < 0.6, _elk)
	if not day.three.hunting(): # it sleeps through the fog: nobody could see it coming
		_bear()
	elif bear:
		bear.queue_free()
		bear = null
	# the sky
	if dark < 0.4:
		if _count("raven") == 0 and not by_lake and not day.over:
			_ravens()
		if _count("eagle") == 0:
			var e := _bird("eagle", Vector3.ZERO)
			var far := Vector2(p.x, p.z).length() > 420.0
			var c: Vector3 = world.at(560, -1010) if far else world.at(120, 210) # along the ridges, on either side of the lake
			e.soar(c + Vector3.UP * 62.0, 105.0, rng.randf() * TAU)
		if _due("goose", 210.0) and p.z > LAKE:
			_geese()
	for b: Node3D in birds:
		if dark > 0.7 and b.kind in ["raven", "eagle", "chickadee"] and b.state != Fowl.PASS:
			b.past(b.global_position, (b.global_position - p).normalized() * 9.0 * Vector3(1, 0, 1) + Vector3.UP)
	if dark > 0.25 and _count("owl") == 0 and not by_lake and not quiet and _due("owl", 60.0):
		_owl()

func _goats() -> Array:
	var all := []
	for q: Vector2 in GOAT_LEDGES:
		var c := _add("goat", world.at(q.x, q.y), rng.randf_range(0.95, 1.1) if all.size() < 4 else 0.6) # and a kid
		c.how = c.how.duplicate()
		c.how.flees = 0.0 # nobody can reach them there
		c.how.roams = 0.0
		var up := Vector2(world._soil(q.x + 1.5, q.y) - world._soil(q.x - 1.5, q.y), world._soil(q.x, q.y + 1.5) - world._soil(q.x, q.y - 1.5))
		var along := up.orthogonal() * (1.0 if all.size() % 2 else -1.0)
		c.rotation.y = atan2(-along.x, -along.y) # across the slope, or half of it would be in the rock
		all.append(c)
	return all

func _marmots(at: Vector2) -> Array:
	var all := []
	for i in 2:
		var c := _add("marmot", world.at(at.x + i * 2.2, at.y + 1.0 - i), 1.0 - i * 0.2)
		c.hides = world.at(at.x + i * 0.9, at.y + 0.2)
		all.append(c)
	return all

func _deer() -> Array:
	var all := []
	for i in DEER_AT.size():
		var q: Vector2 = DEER_AT[i] + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5))
		all.append(_add("buck" if i == 0 else "doe", world.at(q.x, q.y), rng.randf_range(0.92, 1.05) if i < 5 else 0.72))
	return all

func _elk() -> Array:
	var all := []
	for i in ELK_AT.size():
		var q: Vector2 = ELK_AT[i] + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3))
		all.append(_add("elk" if i == 0 else "cow", world.at(q.x, q.y), rng.randf_range(0.93, 1.05) if i < 7 else 0.7))
	return all

## A few that go together from trunk to trunk
func _flock() -> void:
	var at := _spot(16.0, 34.0, 0.9)
	if at == Vector3.INF:
		return
	var all := []
	for i in rng.randi_range(4, 6):
		var to := perch(at, 12.0, i % 3 == 0)
		for again in 6: # the trunk may stand where he is looking, even if the middle of the flock does not
			if not _seen(to[0]):
				break
			to = perch(at, 12.0, i % 3 == 0)
		if _seen(to[0]):
			continue
		var b := _bird("chickadee", to[0])
		b.sit(to[0], to[1])
		all.append(b)
	for b: Node3D in all:
		b.flock = all

## A place for a small bird: the side of a trunk, or the ground. [where, which way the bark faces]
func perch(p: Vector3, far: float, low := false) -> Array:
	var all := _trunks(p, far)
	if all.is_empty() or low:
		var q := p + Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3))
		return [world.at(q.x, q.z), Vector3.ZERO]
	var t: Array = all[rng.randi() % all.size()]
	var stem: PackedVector3Array = t[1]
	var k := rng.randf_range(0.35, 0.95) if stem.size() > 1 else 0.0
	var i := mini(int(k * (stem.size() - 1)), stem.size() - 2)
	var at: Vector3 = t[0] * stem[i].lerp(stem[i + 1], k * (stem.size() - 1) - i)
	var a := rng.randf() * TAU
	var out := Vector3(cos(a), 0, sin(a))
	return [at + out * t[2] * t[0].basis.x.length() * 0.92, out]

## He has come too near to a bird that sits
func flush(b: Node3D) -> void:
	var p := player.global_position
	match b.kind:
		"chickadee":
			var away := b.global_position + (b.global_position - p).normalized() * Vector3(1, 0, 1) * 13.0
			if not fits(away, 1.1):
				away = p + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized() * 14.0
			for f: Variant in b.flock:
				if is_instance_valid(f) and f.is_inside_tree() and f.state == Fowl.PERCH:
					var to := perch(away, 9.0)
					f.fly(to[0], to[1])
		"raven":
			b.past(b.global_position, (b.global_position - p).normalized() * Vector3(6, 0, 6) + Vector3.UP * 3.0)
			world.sound.play("raven", b.global_position, 6.0)
		"owl":
			_owl_flies(b)

## Something has died there. On Day 1 it is the wreck they have seen.
func _carrion() -> Vector3:
	if dead.has(here):
		return dead[here].at
	return world.at(2, 14) if not second_day() else world.at(58, -46) # what the wolves have left (docs/story.md)

func _ravens() -> void:
	var c := _carrion()
	for i in 3:
		var b := _bird("raven", Vector3.ZERO, rng.randf_range(0.95, 1.08))
		b.soar(c + Vector3.UP * (24.0 + i * 5.0), 21.0 + i * 6.0, rng.randf() * TAU, 1.0 if i < 2 else -1.0)
	if second_day(): # and two are down there already
		for i in 2:
			var q := c + Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6))
			var b := _bird("raven", q)
			b.sit(world.at(q.x, q.z))

## A long V of them, high up, on their way south past the ridges and never over the lake
func _geese() -> void:
	var from := Vector3(330, 80, -185)
	var to := Vector3(-260, 240, 300) # they climb over the ridge
	if rng.randf() < 0.4:
		from.x = -330.0
		to.x = 260.0
	var way := ((to - from) * Vector3(1, 0, 1)).normalized()
	var side := way.cross(Vector3.UP)
	var lead := rng.randi_range(4, 6) # the V is never even
	for i in 11:
		var row := absi(i - lead)
		var b := _bird("goose", Vector3.ZERO)
		b.past(from - way * row * 3.4 + side * (i - lead) * 2.9 + Vector3.UP * rng.randf_range(-0.8, 0.8), (to - from).normalized() * 15.0)
	sang = 0.0

func _owl() -> void:
	var at := perch(player.global_position + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized() * 34.0, 14.0)
	if at[1] == Vector3.ZERO or _seen(at[0], 0.6):
		wait.owl = 4.0
		return
	var b := _bird("owl", at[0])
	b.sit(at[0])
	b.leaves = true

## Past him without a sound, low between the trees, and away
func _owl_flies(b: Node3D) -> void:
	var p := player.global_position
	var way := ((p - b.global_position) * Vector3(1, 0, 1)).normalized()
	var by := way.cross(Vector3.UP) * (9.0 if rng.randf() < 0.5 else -9.0)
	var to := perch(p + way * 42.0 + by * 2.4, 16.0)
	b.fly(to[0] if to[1] else to[0] + Vector3.UP * 4.0, Vector3.ZERO, true)

# ---------- the bear

func _bear() -> void:
	var p := player.global_position
	if night() > 0.5:
		up.clear()
	if bear == null:
		for i in dens.size():
			if p.distance_to(dens[i].global_position) < p.distance_to(den.global_position):
				here = i
	var d := p.distance_to(den.global_position)
	if bear == null and d < 150.0:
		var body: Dictionary = dead.get(here, {})
		bear = Bear.new(world, den.front)
		bear.hole = den.global_position
		bear.lair = den
		bear.position = Vector3(body.at) if body else den.front
		add_child(bear)
		bear.rotation.y = body.turn if body else rng.randf() * TAU
		if not body:
			# at night it sleeps, and on a new morning it has not got up yet
			bear.settle(bear.bedtime() or world.evening.morning and world.evening.noon < 0.2 and not up.has(here))
			var number := here
			bear.rose.connect(func() -> void: up[number] = true)
		elif bear.position.y < world._soil(bear.position.x, bear.position.z) - 0.3:
			bear.beast.roof = bear.position.y # it died in its den
		bear.beast.land()
		if body:
			bear.lie_dead()
			if body.skinned:
				bear.skin_it()
			return
		bear.says.connect(func(what: String) -> void: world.sound.bear(what, bear.global_position + Vector3.UP * 1.2))
		bear.hits.connect(_hit)
		bear.beaten.connect(func() -> void:
			dead[here] = {"at": bear.global_position, "turn": bear.rotation.y, "skinned": false}
			if day.can_save():
				day.keep_now())
	elif bear and minf(d, p.distance_to(bear.global_position)) > 190.0 and not fighting():
		bear.queue_free()
		bear = null

func fighting() -> bool:
	return bear != null and is_instance_valid(bear) and bear.angry and bear.state != bear.DEAD

## Whether he may draw his knife although the story has not come to it
func bear_near() -> bool:
	return bear != null and bear.state != bear.DEAD and bear._to_him().length() < 25.0

func things() -> Array[Dictionary]:
	return [{"at": func() -> Vector3: return bear.middle() if bear else den.global_position, "reach": 3.2, "label": func() -> String: return "Take the bear's fur" if _can_skin() else "", "act": _take_fur}]

func _can_skin() -> bool:
	return bear != null and dead.has(here) and not dead[here].skinned and bear.state == bear.DEAD and bear.beast.fallen >= 1.0 and not day.race.fighting()

## He cuts it off and puts it on (skinning.gd)
func _take_fur() -> void:
	day.busy = true
	player.held = true
	world.wood.aside = true
	day.hud.cutscene(true)
	var scene: Node3D = preload("res://scripts/skinning.gd").new(world, bear, day.press, day.hud.fade, func() -> void: _wear(furs + 1))
	add_child(scene)
	await scene.run()
	scene.queue_free()
	dead[here] = {"at": bear.global_position, "turn": bear.rotation.y, "skinned": true}
	day.hud.cutscene(false)
	world.wood.aside = false
	player.held = false
	day.busy = false
	day.say("Wren", ["It's heavy. But it's warm.", "Another one. Even warmer.", "Three of them. Let it freeze."][mini(furs, 3) - 1])
	day.keep_now()

## Every fur keeps him warm for as long again as he lasts without any: he loses his warmth 1/2, 1/3 and 1/4 as fast
func _wear(many: int) -> void:
	furs = many
	day.cold.coat = day.cold.through(many)
	Pelt.wear(many > 0)

func _hit(harm: float, side: float, how: String) -> void:
	if day.over or busy():
		return
	day.cold.health = maxf(0.0, day.cold.health - harm)
	day.hud.bitten = 1.0
	day.knife.hurt(side)
	world.sound.play("bite" if how == "bite" else "tear")
	world.sound.play("thud", Vector3.INF, 4.0)
	if day.cold.health <= 0.0:
		day.killed = "The bear killed you"

# ---------- their voices, and the light on them

func _sing(dt: float) -> void:
	sang -= dt
	if sang > 0.0:
		return
	sang = rng.randf_range(2.5, 6.0)
	if world.sound.hush > 0.0 or day.race.fighting() or get_tree().get_nodes_in_group("foes").size() > 0:
		return # they fall silent when something hunts (docs/wildlife.md)
	for b: Node3D in birds:
		if b.is_inside_tree() and b.kind == "chickadee" and b.near < 40.0 and world.sound.TAKES.has("chickadee"):
			var one: Node3D = b.flock.pick_random() if is_instance_valid(b.flock.pick_random()) else b
			if is_instance_valid(one) and one.is_inside_tree():
				one.bird.want.call = 1.0
				get_tree().create_timer(0.8).timeout.connect(func() -> void:
					if is_instance_valid(one):
						one.bird.want.call = 0.0)
				world.sound.play("chickadee", one.global_position)
			break
	for b: Node3D in birds:
		if b.is_inside_tree() and b.kind == "goose" and b.near < 520.0 and world.sound.TAKES.has("goose"):
			far_say("goose", b.global_position)
			sang = rng.randf_range(4.0, 6.0)
			break

## Something big or high, heard from far away
func far_say(n: String, at: Vector3) -> void:
	world.sound._far(n, at - player.global_position)

func _shine() -> void:
	var much := smoothstep(0.62, 1.0, world.evening.now) if not world.evening.morning else 0.0
	for set_: Dictionary in [preload("res://scripts/beast.gd").coats, preload("res://scripts/bird.gd").coats]:
		for k: String in set_:
			for m: ShaderMaterial in set_[k]:
				while m:
					m.set_shader_parameter("night", much)
					m = m.next_pass

# ---------- the saved game

func keep() -> Dictionary:
	return {"dead": dead.duplicate(true)}

func resume(s: Dictionary) -> void:
	dead = s.get("dead", {}).duplicate(true)
	if s.get("bear", {}): # saved when there was only one den
		dead[0] = {"at": s.bear.at, "turn": s.bear.turn, "skinned": s.get("fur", false)}
	_wear(dead.values().filter(func(b: Dictionary) -> bool: return b.skinned).size())
	if bear: # this day has begun again, or another save was loaded
		bear.queue_free()
		bear = null
