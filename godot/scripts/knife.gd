extends Node3D
## Wren's knife in a fight (docs/survival.md, "Fighting"). Left click slashes, always from his right to his left:
## the user did not like the swing back (2026-12-24). It hangs on
## the camera, so everything here is measured from his eyes: X right, Y up, -Z ahead.
## The knife leads, as in kill.gd: a move is a row of poses it goes through, the hand is closed round it and the arm follows.
## What it can hit is in the group "foes" (foe.gd). `struck` tells what a cut did.

signal struck(foe: Node3D, deep: bool)
signal missed
const Settings := preload("res://scripts/settings.gd")
const Hand := preload("res://scripts/hand.gd")
const Sleeve := preload("res://scripts/sleeve.gd")
const Blood := preload("res://scripts/blood.gd")
# where the handle is, which way the blade points, and which way its edge faces
const POSES := {
	"away": [Vector3(0.24, -0.62, -0.12), Vector3(0.1, -0.5, -0.9), Vector3(0, -1, 0.3)],
	"rise": [Vector3(0.25, -0.34, -0.30), Vector3(0.25, 0.55, -0.8), Vector3(-0.3, -0.7, -0.5)],
	"ready": [Vector3(0.185, -0.205, -0.43), Vector3(-0.30, 0.62, -0.72), Vector3(-0.35, -0.62, -0.60)],
	"spent": [Vector3(0.215, -0.265, -0.41), Vector3(-0.38, 0.30, -0.86), Vector3(-0.30, -0.85, -0.30)],
	# from his right to his left. The blade stands up a little all the way, or it could not be seen
	"right": [Vector3(0.325, -0.065, -0.38), Vector3(0.62, 0.66, -0.42), Vector3(-0.72, 0.30, -0.62)],
	"right_mid": [Vector3(0.070, -0.110, -0.530), Vector3(0.22, 0.66, -0.72), Vector3(-0.95, -0.05, -0.32)],
	"right_end": [Vector3(-0.165, -0.165, -0.470), Vector3(-0.72, 0.42, -0.55), Vector3(-0.60, -0.62, 0.30)],
	"right_far": [Vector3(-0.215, -0.205, -0.420), Vector3(-0.90, 0.15, -0.40), Vector3(-0.30, -0.80, 0.42)],
	# the deep one: in, and drawn down towards him
	"low": [Vector3(0.250, -0.245, -0.27), Vector3(-0.10, 0.12, -0.98), Vector3(-0.35, -0.90, -0.10)],
	"in": [Vector3(0.060, -0.125, -0.57), Vector3(-0.30, 0.20, -0.93), Vector3(-0.40, -0.91, 0.05)],
	"down": [Vector3(-0.060, -0.215, -0.45), Vector3(-0.62, 0.05, -0.78), Vector3(-0.35, -0.90, 0.20)],
	# knocked aside
	"hurt": [Vector3(0.330, -0.175, -0.40), Vector3(0.75, 0.50, -0.43), Vector3(-0.10, -0.80, -0.60)]}
# the moves: [seconds, pose]. The cut lands at LANDS. After the last pose he goes back to being ready.
const SLASH := [[0.13, "right"], [0.205, "right_mid"], [0.265, "right_end"], [0.35, "right_far"]]
const DEEP := [[0.15, "low"], [0.25, "in"], [0.33, "in"], [0.47, "down"]]
const LANDS := 0.195
const DEEP_LANDS := 0.235
const LIVE := 0.10 # seconds the edge can still catch something that comes in
const BACK := 0.26 # seconds to be ready again after a hit, and after a miss
const OPEN := 0.52
const REACH := 2.4 # metres from his eyes to the middle of what he hits, and further if it is flying at him
const FLYING := 3.1
const WIDE := 0.70 # how far to the side, in radians
const SHEATHE := 7.0 # seconds without a foe or a click until he puts it away
var world: Node3D
var player: CharacterBody3D
var hand: Node3D
var knife: Node3D
var wet_blade: ArrayMesh
var dry_blade: ArrayMesh
var blood := 0.0 # on the knife and the glove, from 0 to 1
var sleeve: Sleeve
var grip := Transform3D.IDENTITY
var out := false # in his hand
var moving: Array = [] # the move he is making: [seconds, Transform3D], the first being where it started
var clock := 0.0 # seconds into it
var slow := 1.0 # how much longer this one takes
var lands := INF
var landed := false
var free_at := 0.0 # when the next one can begin
var deep := false
var again := false # he clicked during a move
var tired := 0.0 # 0 fresh, 1 worn out
var rest := 0.0
var cold := 0.0 # 0 warm hands, 1 frozen
var stop := 0.0 # the blade is caught for a moment
var idle := 0.0
var breath := 0.0
var lag := Vector2.ZERO
var looked := Vector2.ZERO
var was_rolling := false
var now := Transform3D.IDENTITY
var jolt := Vector2.ZERO
var swings := 0
var click := Callable() # in the story, what a click does (day_one.gd)

func _init(w: Node3D) -> void:
	world = w

func _ready() -> void:
	player = world.player
	hand = Hand.new(true)
	add_child(hand)
	grip = hand.hold(0.0125, 0.62)
	knife = _made()
	knife.transform = grip
	hand.add_child(knife)
	sleeve = Sleeve.new(1)
	add_child(sleeve)
	for m: Node in find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	now = pose("away")
	_show(false)

var better := false # the trapper's, from his cabin: twice the damage

## Changes to the trapper's knife
func take_better() -> void:
	if better:
		return
	better = true
	var at := knife.transform
	var shown := knife.visible
	knife.free()
	knife = preload("res://scripts/finds.gd").knife()
	knife.transform = at
	knife.visible = shown
	hand.add_child(knife)
	for m: Node in knife.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dry_blade = (knife.get_node("blade") as MeshInstance3D).mesh
	wet_blade = preload("res://scripts/finds.gd").blade(true)
	bloody(blood)

func _made() -> Node3D:
	var maker: Node3D = preload("res://scripts/snare.gd").new(world, null) # only for the knife
	var bark := maker.bark as StandardMaterial3D
	bark.normal_texture = load("res://assets/textures/brown_leather/brown_leather_nor_gl.jpg")
	var made: Node3D = maker.make_knife()
	dry_blade = (made.get_node("blade") as MeshInstance3D).mesh
	wet_blade = maker._blade(true)
	maker.free()
	return made

func _show(on: bool) -> void:
	hand.visible = on
	sleeve.visible = on

func pose(n: String) -> Transform3D:
	var p: Array = POSES[n]
	var way: Vector3 = (p[1] as Vector3).normalized()
	var edge: Vector3 = p[2]
	edge = (edge - way * edge.dot(way)).normalized()
	return Transform3D(Basis(-edge, way, (-edge).cross(way)), p[0])

func _unhandled_input(e: InputEvent) -> void:
	if Settings.hit(e, "cut") and player.play and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name() == "headless"):
		if click:
			click.call()
		else:
			cut()

func foes() -> Array:
	return get_tree().get_nodes_in_group("foes")

## One click. It draws the knife first if he has not got it out.
func cut() -> void:
	if player.held or player.rolling > 0.0:
		return
	idle = 0.0
	if not out:
		draw()
		again = true
		return
	if clock < free_at:
		again = again or clock > free_at - 0.22 # a click just before he is ready still counts. Hammering does not.
		return
	_swing()

func draw() -> void:
	out = true
	_show(true)
	world.wood.drop()
	world.sound.play("knife")
	_go([[0.20, "rise"], [0.36, "ready"]], 1.0 + cold * 0.4)
	free_at = clock_end() - 0.04
	lands = INF

func put_away() -> void:
	if out and clock >= free_at:
		out = false
		_go([[0.22, "rise"], [0.50, "away"]], 1.0)
		lands = INF
		free_at = clock_end()

## Out of his hand at once: a scene begins, or he picks something up
func stow() -> void:
	out = false
	again = false
	moving = []
	now = pose("away")
	clock = 0.0
	free_at = 0.0
	lands = INF
	_show(false)

func _swing() -> void:
	again = false
	swings += 1
	deep = foes().any(func(f: Node3D) -> bool: return f.open() and _meets(f, REACH + 0.5))
	slow = 1.0 + tired * 0.55 + cold * 0.40
	_go(DEEP if deep else SLASH, slow)
	lands = (DEEP_LANDS if deep else LANDS) * slow
	landed = false
	free_at = clock_end() + OPEN * slow # unless it hits
	tired = minf(1.0, tired + 0.13)
	rest = 0.8
	world.sound.play("cloth", Vector3.INF, 4.0)

func clock_end() -> float:
	return moving[-1][0] if moving else 0.0

func _go(row: Array, times: float) -> void:
	moving = [[0.0, now]]
	for r: Array in row:
		moving.append([r[0] * times, pose(r[1])])
	clock = 0.0

## Whether this is in front of him and near enough
func _meets(f: Node3D, reach: float) -> bool:
	var to: Vector3 = f.middle() - player.cam.global_position
	var flat := Vector2(to.x, to.z)
	var ahead: Vector3 = -player.global_basis.z
	return flat.length() < reach and (flat.length() < 0.6 or absf(flat.angle_to(Vector2(ahead.x, ahead.z))) < WIDE)

func _try() -> void:
	for f: Node3D in foes():
		if _meets(f, FLYING if f.flying() else REACH):
			landed = true
			stop = 0.075 if deep else 0.045
			free_at = clock_end() + BACK * slow
			f.cut_by(maxf((1.0 - tired * 0.45) * (2.0 if deep else 1.0), 1.0) * (2.0 if better else 1.0), deep)
			world.sound.play("cut", Vector3.INF, 3.0)
			bloody(minf(1.0, maxf(blood, 0.25) + (0.4 if deep else 0.25)))
			struck.emit(f, deep)
			return

## Something got through to him. `side` is where it came from: -1 left, 1 right.
func hurt(side: float) -> void:
	jolt = Vector2(-side * 0.05, -0.06)
	again = false
	if out:
		_go([[0.10, "hurt"], [0.30, "hurt"]], 1.0)
		lands = INF
		free_at = clock_end() + 0.15

func _process(dt: float) -> void:
	breath += dt * (1.0 + tired * 1.6)
	rest -= dt
	if rest < 0.0:
		tired = maxf(0.0, tired - dt * 0.16)
	jolt = jolt * exp(-dt * 7.0)
	player.cam.h_offset = jolt.x * Settings.sway()
	player.cam.v_offset = jolt.y * Settings.sway()
	if player.held:
		stow()
		return
	if player.rolling > 0.0:
		_show(false)
		was_rolling = true
		again = false
		return
	if was_rolling: # up again, with the knife ahead of him
		was_rolling = false
		lands = INF
		if out:
			now = pose("rise")
			_go([[0.13, "ready"]], 1.0)
			free_at = 0.0
	_show(out or clock < clock_end())
	if not hand.visible:
		return
	if stop > 0.0:
		stop -= dt
	else:
		clock += dt
	if clock >= lands and not landed:
		_try()
		if not landed and clock > lands + LIVE:
			landed = true
			tired = minf(1.0, tired + 0.07)
			missed.emit()
	if again and clock >= free_at:
		_swing()
	idle = 0.0 if foes() else idle + dt
	if idle > SHEATHE:
		put_away()
	now = _where()
	_place(dt)

## Where the knife is in the move he is making
func _where() -> Transform3D:
	var end := clock_end()
	if clock >= end:
		var home := pose("ready").interpolate_with(pose("spent"), smoothstep(0.35, 1.0, tired)) if out else pose("away")
		if moving.is_empty():
			return home
		var t := clampf((clock - end) / maxf(free_at - end, 0.12), 0.0, 1.0)
		t = 1.0 - pow(1.0 - t, 2.2)
		var last: Transform3D = moving[-1][1]
		var at := last.interpolate_with(home, t)
		# from the far side it comes back low, under what he sees, or it would look like a second swing
		at.origin.y -= sin(t * PI) * lerpf(0.03, 0.24, smoothstep(0.26, 0.38, last.origin.distance_to(home.origin)))
		return at
	var i := 1
	while moving[i][0] <= clock:
		i += 1
	var a: Array = moving[i - 1]
	var b: Array = moving[i]
	var t: float = (clock - a[0]) / maxf(b[0] - a[0], 0.001)
	# through each pose without stopping, except where it starts
	var before: Array = moving[maxi(i - 2, 0)]
	var after: Array = moving[mini(i + 1, moving.size() - 1)]
	var span: float = b[0] - a[0]
	var va: Vector3 = Vector3.ZERO if i == 1 else (b[1].origin - before[1].origin) / maxf(b[0] - before[0], 0.001) * span
	var vb: Vector3 = Vector3.ZERO if i == moving.size() - 1 else (after[1].origin - a[1].origin) / maxf(after[0] - a[0], 0.001) * span
	var t2 := t * t
	var t3 := t2 * t
	var p: Vector3 = a[1].origin * (2 * t3 - 3 * t2 + 1) + va * (t3 - 2 * t2 + t) + b[1].origin * (3 * t2 - 2 * t3) + vb * (t3 - t2)
	var turn := smoothstep(0.0, 1.0, t) if i == 1 else t
	return Transform3D(Basis((a[1].basis as Basis).get_rotation_quaternion().slerp((b[1].basis as Basis).get_rotation_quaternion(), turn)), p)

func _place(dt: float) -> void:
	# it lags behind when he turns, rocks as he walks, rises and falls with his breath, and trembles in the cold
	var look := Vector2(player.rotation.y, player.cam.rotation.x)
	lag = (lag + Vector2(angle_difference(looked.x, look.x), look.y - looked.y) * 0.3).limit_length(0.12) * exp(-dt * 9.0)
	looked = look
	var speed := minf(Vector2(player.velocity.x, player.velocity.z).length(), 4.2)
	var step := sin(player.bob * 0.5)
	var off := Vector3(step * 0.006 * speed + lag.x * 0.22, absf(step) * 0.006 * speed - lag.y * 0.2, 0.0)
	off.y += sin(breath * 2.1) * (0.0035 + 0.013 * tired)
	off += Vector3(sin(breath * 47.0), sin(breath * 61.0 + 1.0), 0.0) * 0.0016 * cold
	var at := now
	at.origin += off
	at.basis = Basis(Vector3.RIGHT, sin(breath * 2.1 - 0.5) * 0.05 * tired - lag.y * 0.4) * Basis(Vector3.UP, lag.x * 0.5) * at.basis
	hand.transform = (at * grip.affine_inverse()).orthonormalized()
	sleeve.follow(hand, Vector3(0.23, -0.27, 0.06), Vector3(0.80, -0.75, 0.25))

## Dark blood on the glove and the blade, a little more with every cut
func bloody(much: float) -> void:
	blood = much
	(knife.get_node("blade") as MeshInstance3D).mesh = wet_blade if much > 0.0 else dry_blade
	Blood.glove(hand, grip.origin + grip.basis.y * 0.045, 0.055, much)
