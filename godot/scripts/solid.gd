extends Object
## Keeps the animals out of everything solid: the cabin, the tower, the wreck, rocks, logs and what stands in a camp.
## They do not walk with physics: each works out its own step, and `stop()` then moves the end of that step out of whatever it
## touches. Its body is a few upright posts from nose to tail. Trunks are not in it (`round_trunks()` in wildlife.gd and
## `_off_trunks()` in bear.gd know every one, also far from him), unless `trunks` is asked for.
const MASK := 1 | 16 # 16 is solid only for animals: the plain shape of the cabin
enum {SOLID, GROUND, STEM}
const Door := preload("res://scripts/door.gd")
static var kinds := {} # what each body is: found once
static var ground: Array[RID] = []
static var stems: Array[RID] = []
static var plain: Array[RID] = []

static func _kind(world: Node3D, c: CollisionObject3D) -> int:
	var id := c.get_instance_id()
	if kinds.has(id):
		return kinds[id]
	var up := c.get_parent()
	var k := SOLID
	if up and up == world.get("bases"):
		k = STEM
	elif not c is StaticBody3D or c.is_in_group("not_for_beasts") or up and up.get_script() == Door or up and (up == world.get("lake") or up.get_script() and (up.get_script() as Script).resource_path.ends_with("icefall.gd")):
		k = GROUND
	for s: Node in c.get_children():
		if s is CollisionShape3D and (s as CollisionShape3D).shape is HeightMapShape3D:
			k = GROUND
	if stems.size() > 300: # trunks come and go with him
		stems.clear()
		ground.clear()
		plain.clear()
		kinds.clear()
	kinds[id] = k
	if k != SOLID:
		(stems if k == STEM else ground).append(c.get_rid())
	if c.is_in_group("not_for_beasts"):
		plain.append(c.get_rid())
	return k

## What a ray of theirs goes through: him, and what a plainer shape stands for
static func beside(player: CollisionObject3D) -> Array[RID]:
	return plain + ([player.get_rid()] as Array[RID])

static func _query(shape: Shape3D, at: Vector3, trunks: bool) -> PhysicsShapeQueryParameters3D:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform.origin = at
	q.collision_mask = MASK
	q.exclude = ground if trunks else ground + stems
	return q

## Whether anything solid is this near. It also learns what is only ground.
static func near(world: Node3D, at: Vector3, far: float, trunks := false) -> bool:
	var ball := SphereShape3D.new()
	ball.radius = far
	var space := world.get_world_3d().direct_space_state
	for again in 8:
		var learned := false
		for f: Dictionary in space.intersect_shape(_query(ball, at, trunks), 16):
			var before := kinds.size()
			var k := _kind(world, f.collider)
			if k == SOLID or k == STEM and trunks:
				return true
			learned = learned or kinds.size() != before
		if not learned:
			break
	return false

## Where it comes to stand when it wants to be at `to`, turned like `turn`. `posts` are [how far ahead of its middle, how wide,
## how far over the ground it begins, how high it is, and how far to its right], in metres. `was` is where it stood.
static func stop(world: Node3D, was: Vector3, to: Vector3, turn: float, posts: Array, trunks := false) -> Vector3:
	var reach := 0.0
	var tall := 0.0
	var thin := 0.12
	for p: Array in posts:
		thin = minf(thin, (p[1] as float) * 0.8)
		reach = maxf(reach, Vector2(p[0], p[4] if p.size() > 4 else 0.0).length() + p[1])
		tall = maxf(tall, p[3])
	if not near(world, to + Vector3.UP * tall * 0.5, reach + tall * 0.5 + was.distance_to(to), trunks):
		return to
	var ahead := Vector3(-sin(turn), 0, -cos(turn))
	var far := (to - was) * Vector3(1, 0, 1)
	var steps := clampi(ceili(far.length() / thin), 1, 12) # so that it cannot jump over a wall
	var at := was
	for i in steps:
		var before := at
		at += far / steps
		var push := Vector3.ZERO
		for again in 7:
			push = _out(world, at, ahead, posts, trunks)
			if push.length() < 0.004:
				break
			at += push * 0.9
		if push.length() > 0.02 and push.length() > _out(world, before, ahead, posts, trunks).length(): # a corner: no further
			at = before
			break
	return Vector3(at.x, to.y, at.z)

## How it may be turned: as it wants to be, or as it was if its head or its hips would go into something
static func turned(world: Node3D, at: Vector3, was: float, to: float, posts: Array, trunks := false) -> float:
	if absf(angle_difference(was, to)) < 0.0005 or not near(world, at + Vector3.UP * 0.6, 1.9 * maxf(0.3, posts[0][3]), trunks):
		return to
	var deep := _out(world, at, Vector3(-sin(to), 0, -cos(to)), posts, trunks).length()
	return was if deep > 0.02 and deep > _out(world, at, Vector3(-sin(was), 0, -cos(was)), posts, trunks).length() else to

## The furthest any post has gone in, and the way out
static func _out(world: Node3D, at: Vector3, ahead: Vector3, posts: Array, trunks: bool) -> Vector3:
	var space := world.get_world_3d().direct_space_state
	var most := Vector3.ZERO
	for p: Array in posts:
		var c: Vector3 = at + ahead * (p[0] as float) + ahead.cross(Vector3.UP) * (p[4] if p.size() > 4 else 0.0)
		var post := CapsuleShape3D.new()
		post.radius = p[1]
		post.height = maxf((p[3] as float) - p[2], p[1] * 2.0)
		c.y = (world._soil(c.x, c.z) if world.has_method("_soil") else world.height(c.x, c.z)) + p[2] + post.height * 0.5
		var hits := space.collide_shape(_query(post, c, trunks), 12)
		for i in range(0, hits.size(), 2):
			var push := hits[i + 1] - hits[i]
			var flat := push * Vector3(1, 0, 1)
			if flat.length() < push.length() * 0.10: # it stands on it
				continue
			flat = flat.normalized() * minf(push.length_squared() / flat.length(), 0.25)
			if flat.length() > most.length():
				most = flat
	return most

## The way to go: the same, or round what stands there. `side` is the way round it that it chose before (0: none), and it keeps
## to that side, along the wall, until nothing stands between it and `goal` metres that way. Returns [way, side].
static func way(world: Node3D, at: Vector3, dir: Vector3, far: float, wide: float, high: float, side: float, goal := 6.0) -> Array:
	if not near(world, at + Vector3.UP * high, maxf(far, goal if side != 0.0 else 0.0) + wide + 0.6):
		return [dir, 0.0]
	if side == 0.0 and not _hits(world, at, dir, far, wide, high) or side != 0.0 and not _hits(world, at, dir, maxf(goal, far), wide, high):
		return [dir, 0.0]
	for angle: float in [0.0, 0.25, 0.5, 0.8, 1.1, 1.4, 1.7, 2.0, 2.4, 2.8]:
		for s: float in ([side] if side != 0.0 else [1.0, -1.0]):
			var d := dir.rotated(Vector3.UP, angle * s)
			if not _hits(world, at, d, far, wide, high):
				return [d, s]
	return [-dir, -side]

static func _hits(world: Node3D, at: Vector3, dir: Vector3, far: float, wide: float, high: float) -> bool:
	var space := world.get_world_3d().direct_space_state
	var across := dir.cross(Vector3.UP).normalized() * wide
	for s: float in [-1.0, 1.0]:
		var from := at + Vector3.UP * high + across * s
		var end := from + dir * far
		end.y = (world._soil(end.x, end.z) if world.has_method("_soil") else world.height(end.x, end.z)) + high
		var q := PhysicsRayQueryParameters3D.create(from, end, MASK, ground + stems)
		q.hit_from_inside = false
		for again in 4:
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				break
			if hit.normal.y < 0.7 or high < 0.45: # a drift is a wall to the small ones
				return true
			var on: Vector3 = hit.position + (end - from).normalized() * 0.06 # a drift, with the wall behind it
			if on.distance_to(from) >= end.distance_to(from):
				break
			q.from = on
	return false

## Whether a body this wide (to each side) has a free way from here to there
static func fits(world: Node3D, from: Vector3, to: Vector3, wide: float) -> bool:
	var way_there := (to - from) * Vector3(1, 0, 1)
	near(world, from.lerp(to, 0.5) + Vector3.UP, way_there.length() * 0.5 + wide) # what is ground here
	return not _hits(world, from, way_there.normalized(), maxf(way_there.length() - 0.6, 0.1), wide, 0.8)

## Whether something solid stands on this place
static func full(world: Node3D, at: Vector3, wide: float, high := 0.5) -> bool:
	return near(world, at + Vector3.UP * (high + wide), wide)

## The posts of an animal's body: its shoulders, its hips and its nose
static func posts(b: Node3D) -> Array:
	var tall: float = b.size * b.grow
	var half: float = b.long * b.grow * 0.5
	var r := maxf(0.05, tall * 0.26)
	return [[half, r, tall * 0.35, tall * 1.15], [-half, r, tall * 0.35, tall * 1.15], [half + tall * 0.75, r * 0.6, tall * 0.6, tall * 1.2]]

## A bird in the air: along what it would hit, not into it
static func slide(world: Node3D, at: Vector3, v: Vector3, dt: float, wide: float) -> Vector3:
	if v.length() < 0.01 or not near(world, at, wide + v.length() * dt + 0.1):
		return v
	var q := PhysicsRayQueryParameters3D.create(at, at + v * dt + v.normalized() * wide, MASK, ground + stems)
	var hit := world.get_world_3d().direct_space_state.intersect_ray(q)
	return v - hit.normal * minf(0.0, v.dot(hit.normal)) if hit else v

## Whether a wall or a rock stands between it and him: it cannot strike through that, nor see it as a way to charge
static func between(world: Node3D, from: Vector3, him: CollisionObject3D) -> bool:
	near(world, him.global_position + Vector3.UP, 4.0) # what is ground here
	var land := ground.filter(func(r: RID) -> bool: return not plain.has(r))
	var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.95, him.global_position + Vector3.UP * 0.95, 1, land + stems + [him.get_rid()])
	return not world.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
