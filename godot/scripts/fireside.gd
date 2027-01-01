extends Node3D
## Ines and Tomas at the fire on Day 5 (docs/exploring.md): she sits on a short log, near him but not very close. They look into the
## fire, at each other, and at Wren when he comes. `ines_sit.gd` is how she sits and moves, `tomas.gd` the same for him.

const Timber := preload("res://scripts/timber.gd")
const Breath := preload("res://scripts/breath.gd")
const Her := preload("res://scripts/ines.gd")
const ROUND := deg_to_rad(42.0) # how far round the fire from Tomas
const FAR := 2.70 # from the fire
const TO_HIM := deg_to_rad(27.0) # she sits turned a little towards him, and not straight to the fire
const LOG := 0.180 # its radius
var world: Node3D
var ines: Node3D
var breaths := [Breath.new(), Breath.new()]
var next_look := 5.0 # when Tomas looks at her, or stops
var talk: Node3D # she gives him the bottle, and takes it back (handover.gd)
var lend: Node3D # Tomas lends him his radio, and hears what he heard (lend.gd)
var bed: Node3D # where Wren sleeps (bed.gd), and the end of the day (night.gd)
var meal: Node3D # they share the peaches (peaches.gd)
var chat: Node3D # he tells them what he found (chat.gd)
var seen := false # Wren has come: she looks up at him once, whatever she was looking at

func _init(w: Node3D) -> void:
	world = w

func _ready() -> void:
	var f := Vector2(world.FIRE)
	var t := Vector2(world.tomas.position.x, world.tomas.position.z)
	var p: Vector2 = f + (t - f).normalized().rotated(-ROUND) * FAR
	ines = preload("res://scripts/ines_sit.gd").new(world)
	ines.position = Vector3(p.x, world.height(p.x, p.y), p.y)
	var to_fire := f - p
	var to_him := t - p
	ines.rotation.y = lerp_angle(atan2(to_fire.x, to_fire.y), atan2(to_him.x, to_him.y), TO_HIM / absf(to_fire.angle_to(to_him)))
	ines.sees = _sights
	add_child(ines)
	talk = preload("res://scripts/handover.gd").new(world, ines)
	talk.transform = ines.transform
	add_child(talk)
	lend = preload("res://scripts/lend.gd").new(world, ines)
	lend.transform = world.tomas.transform
	(func() -> void: add_child(lend)).call_deferred()
	(func() -> void:
		meal = preload("res://scripts/peaches.gd").new(world, ines)
		add_child(meal)
		chat = preload("res://scripts/chat.gd").new(world, ines)
		add_child(chat)).call_deferred()
	bed = preload("res://scripts/bed.gd").new(world)
	add_child(bed)
	_log()
	_trodden()
	world.tomas.reach = 1.30 # she sits well to his side
	for b: Node3D in breaths:
		b.strength = 0.32
		add_child(b)
	breaths[1].clock = 0.45

## The log lies a little into the ground, and she sits on its middle
func _log() -> void:
	var timber := Timber.new(world, 84)
	var way := ines.basis.x.rotated(Vector3.UP, 0.10)
	var mid := ines.position - ines.basis.z * 0.025
	var ends: Array[Vector3] = []
	for s: float in [-0.52, 0.44]:
		var e := mid + way * s
		ends.append(Vector3(e.x, world.height(e.x, e.z) + LOG - 0.028, e.z))
	# under her it is as high as she sits, whatever the ground does at its ends
	var lift: float = ines.position.y + LOG - 0.028 - ends[0].lerp(ends[1], 0.542).y
	# she swept the snow off where she sits, and a bit beside her
	timber.mask = func(q: Vector3) -> float:
		var along := (q - mid).dot(way)
		return smoothstep(0.24, 0.34, along) + smoothstep(-0.27, -0.40, along)
	timber.rod("bark", ends[0] + Vector3.UP * lift, ends[1] + Vector3.UP * lift, LOG, LOG * 0.96, 22, 0.35, "end", 14)
	timber.finish(self)
	var body := StaticBody3D.new()
	add_child(body)
	Timber.solid_rod(body, ends[0], ends[1], LOG)
	Timber.solid(body, ines.position + Vector3.UP * 0.6 + ines.basis.z * 0.12, Vector3(0.48, 1.2, 0.62), ines.basis)

## Where she has walked since the snow stopped: from the log round behind Tomas to the wreck and back, more than once
func _trodden() -> void:
	var t: Vector3 = world.tomas.position
	var at := ines.position
	var start := Vector2(at.x, at.z) - Vector2(ines.basis.z.x, ines.basis.z.z) * 0.55
	var way := Curve2D.new()
	way.add_point(start, Vector2.ZERO, Vector2(-0.3, 0.35))
	way.add_point(Vector2(t.x - 0.35, t.z + 0.95), Vector2(0.7, 0.35), Vector2(-0.6, -0.3))
	way.add_point(Vector2(t.x - 1.35, t.z - 0.75), Vector2(0.15, 0.6))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for go in 4:
		var d := 0.15 * go
		var left := go % 2 == 0
		var wide := rng.randf_range(-0.16, 0.16)
		while d < way.get_baked_length():
			var p := way.sample_baked(d)
			var f := (way.sample_baked(d + 0.06) - way.sample_baked(d - 0.06)).normalized()
			if go % 2:
				f = -f
			var out := Vector2(f.y, -f.x)
			world.tracks.step(p + out * (0.10 if left else -0.10) + out * wide, f.angle() + rng.randf_range(-0.12, 0.12), rng.randf_range(0.7, 1.0))
			left = not left
			d += rng.randf_range(0.50, 0.66)

## Tomas's eyes
func _his_eyes() -> Vector3:
	var t: Node3D = world.tomas
	return t.skel.global_transform * t.skel.get_bone_global_pose(t.rest["head"][0]).origin + Vector3.UP * 0.05

## A scene goes on here
func busy() -> bool:
	return talk.state or lend.state or bed.night.state or meal and (meal.state or chat.state)

func _near() -> bool:
	var to: Vector3 = ines.global_transform.affine_inverse() * (world.player.global_position as Vector3)
	return world.player.play and to.length() < 7.0 and absf(atan2(to.x, to.z)) < 1.55

## What she can look at, and how often she does: the fire first
func _sights() -> Array:
	var out := [[Vector3(world.FIRE.x, world.height(world.FIRE.x, world.FIRE.y) + 0.30, world.FIRE.y), 5.0], [_his_eyes(), 3.0]]
	if _near():
		out.append([world.player.global_position + Vector3.UP * 1.55, 3.5])
	return out

func _process(dt: float) -> void:
	var far: bool = world.player.play and world.player.global_position.distance_to(ines.global_position) > 60.0
	var with_him: bool = meal and (meal.state or chat.state) # those move all three
	ines.set_process(not far and not talk.state and not with_him) # nobody sees her move from there
	if far:
		return
	if _near() != seen:
		seen = not seen
		if seen:
			ines.looks_at = 2
			ines.next_look = 3.2
	if not with_him:
		ines.mood = [Her.CALM, Her.KIND, Her.KIND][ines.looks_at]
	next_look -= dt
	if lend.state or bed.night.state or with_him: # lend.gd moves his eyes, and night.gd
		next_look = 3.0
	elif next_look < 0.0: # Tomas looks at her for a while, and longer when she looks at him
		var on: bool = world.tomas.gaze == Vector3.ZERO
		next_look = randf_range(2.5, 5.0) if on else randf_range(5.0, 12.0)
		world.tomas.gaze = ines.eyes_at() if on else Vector3.ZERO
	if talk.state == "tells": # he knows whose doing it was, and does not look up
		world.tomas.gaze = world.tomas.to_global(Vector3(0.25, 0.10, 1.1))
	elif talk.state == "three" or lend.state or bed.night.state or with_him:
		pass # handover.gd moves his eyes
	elif world.tomas.gaze != Vector3.ZERO:
		world.tomas.gaze = ines.eyes_at()
	breaths[0].global_transform = ines.mouth_at()
	breaths[1].global_transform = world.tomas.global_transform * world.tomas.mouth_at()
