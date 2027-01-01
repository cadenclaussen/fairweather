extends Node
## Every sound of the game except voices, which are left for later (the user, 2026-12-25).
## What is always there follows the hour, the weather and the place: wind, leaves, the fire, far-off animals. Steps follow
## the player. Everything else is asked for with play("name"), or play("name", where) if it comes from a place.
## The files are made by tools/sound/make.py, and their sources are in assets/CREDITS.md.

const Settings := preload("res://scripts/settings.gd")
const DIR := "res://assets/sound/"
# how many takes there are of each, how loud it is, and how much each playing differs in pitch
const TAKES := {
	"step_grass": [8, -16.0, 0.04], "step_snow": [8, -16.0, 0.04], "step_wood": [6, -15.0, 0.05], "cloth": [5, -14.0, 0.10],
	"thud": [3, -8.0, 0.08], "rustle": [5, -8.0, 0.10], "branch": [5, -8.0, 0.08], "snap": [3, -10.0, 0.10],
	"wood": [5, -6.0, 0.08], "flare": [2, -6.0, 0.06], "catch": [1, -4.0, 0.0], "hiss": [2, -6.0, 0.08],
	"box": [1, -10.0, 0.0], "tear": [3, -8.0, 0.06], "wrapper": [3, -10.0, 0.06], "chew": [4, -14.0, 0.05], "paper": [2, -14.0, 0.05],
	"click": [2, -12.0, 0.04], "metal": [3, -14.0, 0.06], "wire": [3, -10.0, 0.05], "knife": [2, -14.0, 0.03], "cut": [1, -10.0, 0.0],
	"raven": [3, -20.0, 0.05], "owl": [2, -22.0, 0.03], "wolf": [2, -21.0, 0.02], "creak": [3, -20.0, 0.08],
	"groan": [4, -11.0, 0.05], "ice_crack": [4, -7.0, 0.05], "ice_break": [1, -2.0, 0.0], "under": [1, -4.0, 0.0], "ice_pick": [5, -9.0, 0.05], "ice_kick": [4, -13.0, 0.06], "climb": [1, -5.0, 0.0], "rope": [5, -11.0, 0.07], "ropes": [2, -13.0, 0.05], "canvas": [4, -13.0, 0.06], "growl": [3, -7.0, 0.05], "wade": [6, -10.0, 0.07], "splash": [4, -11.0, 0.08], "soak": [1, -9.0, 0.03], "drip": [4, -20.0, 0.12], "bottle_fill": [1, -8.0, 0.02], "bottle_cap": [3, -13.0, 0.05], "bottle_tap": [3, -12.0, 0.06], "snow_wipe": [4, -9.0, 0.06], "snow_drop": [4, -14.0, 0.10],
	"yelp": [3, -9.0, 0.06], "push": [4, -11.0, 0.06], "bite": [2, -5.0, 0.05], "shot": [1, 0.0, 0.0], "flare_shot": [1, -8.0, 0.0], "match_scrape": [1, -13.0, 0.04],
	"ice_sing": [3, -17.0, 0.08], "squelch": [3, -20.0, 0.05], "aerial": [2, -15.0, 0.05], "dial": [3, -19.0, 0.06],
	# the wild animals (tools/sound/wild.py)
	"bear_huff": [3, -8.0, 0.06], "bear_growl": [3, -5.0, 0.06], "bear_roar": [3, -1.0, 0.05], "bear_clack": [2, -10.0, 0.05], "snow_throw": [3, -5.0, 0.06], "chickadee": [3, -20.0, 0.04], "goose": [3, -22.0, 0.04],
	"elk_breath": [4, -17.0, 0.04], "elk_snort": [2, -7.0, 0.04], "elk_step": [5, -8.0, 0.07], "elk_last": [1, -14.0, 0.0], "stone": [2, -9.0, 0.06], "far_ice": [2, -8.0, 0.04],
	"elk": [1, -20.0, 0.03], "marmot": [3, -17.0, 0.03], "squirrel": [3, -19.0, 0.06], "chipmunk": [2, -21.0, 0.05], "grouse": [2, -6.0, 0.06]}
const LOOPS := ["wind", "leaves", "air", "fire", "crackle", "static", "sizzle", "glide", "spring", "seep", "hollow"]
# what the marks on the screen show (sound_marks.gd), and as what. Birds, the wind and his own steps are left out (the user, 2027-01-01)
const KINDS := {"bear_huff": "animal", "bear_growl": "animal", "bear_roar": "animal", "bear_clack": "animal", "snow_throw": "animal", "growl": "animal", "yelp": "animal", "wolf": "animal",
	"elk": "animal", "elk_breath": "animal", "elk_snort": "animal", "elk_step": "animal", "elk_last": "animal", "marmot": "animal", "squirrel": "animal", "chipmunk": "animal",
	"groan": "ice", "ice_crack": "ice", "far_ice": "ice", "flare_shot": "men", "stone": "stone"}
const STILL := 60.0 # as quiet as nothing, in decibels
const FAR_WOLF := Vector3(-160, 60, -260)

signal marked(kind: String, at: Vector3, far_off: bool) # something was heard that has a place

var world: Node3D
var clock := 0.0
var hush := 0.0 # in a scene: the wind holds its breath, from 0 to 1
var hushed := 0.0
var still := 0.0 # in the dead grove there is nothing to hear: no birds, no leaves, hardly a wind (docs/exploring.md)
var edge := 0.0 # near a cliff in the fog every sound comes back from the open air (day_three.gd), from 0 to 1
var edge_at := Vector3.ZERO # and the air moves there
var fog := 0.0 # in the fog everything else is quiet
var gale := 0.0 # under the ridge the wind is much louder (border.gd)
var takes := {}
var last := {} # the take played last, so that it is not played twice in a row
var loops := {}
var gusts := FastNoiseLite.new()
var steps := 0 # how many he has taken
var was_low := false
var was_rolling := false
var next_far := 14.0 # seconds until something is heard far away
var fight := false
var heard := {} # how often each has been played, for the checks

func _init(w: Node3D) -> void:
	world = w

func _ready() -> void:
	Settings.buses()
	gusts.frequency = 1.0
	_edge_bus()
	gusts.seed = 5
	for n: String in TAKES:
		var all: Array[AudioStream] = []
		for i in TAKES[n][0]:
			all.append(load(DIR + "%s_%d.ogg" % [n, i + 1]))
		takes[n] = all
	for n: String in LOOPS:
		var s := load(DIR + ("spring" if n == "seep" else n) + ".ogg") as AudioStreamOggVorbis
		s.loop = true
		var p: Node
		if n in ["wind", "leaves", "air", "glide"]:
			p = AudioStreamPlayer.new()
			add_child(p)
		else:
			p = _place(7.0, 110.0) if n == "spring" else _place(2.0, 24.0) if n == "seep" else _place(9.0, 60.0) if n == "hollow" else _place(3.0, 45.0)
			world.add_child.call_deferred(p)
		p.stream = s
		p.bus = "Sound"
		p.volume_db = -STILL
		loops[n] = p
	_begin.call_deferred() # once the loops are in the world

func _begin() -> void:
	for n: String in loops:
		loops[n].play(randf() * loops[n].stream.get_length())
	loops.fire.position = world.fire.position + Vector3.UP * 0.3
	loops.crackle.position = loops.fire.position
	loops.sizzle.position = loops.fire.position

## A sound that comes from a place. It is `near` metres away when it is as loud as it was made.
func _place(near: float, far: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.unit_size = near
	p.max_distance = far
	p.max_db = 0.0 # never louder than it was made, however near
	p.attenuation_filter_cutoff_hz = 9000.0
	p.attenuation_filter_db = -14.0
	p.panning_strength = 0.8
	p.bus = "Sound"
	return p

## Plays one take of a sound: in his ears, or at a place. `louder` is in decibels.
func play(n: String, at := Vector3.INF, louder := 0.0, in_menu := false, pitch := 1.0) -> void:
	var how: Array = TAKES[n]
	var i: int = randi() % takes[n].size()
	if i == last.get(n, -1):
		i = (i + 1) % takes[n].size()
	last[n] = i
	heard[n] = heard.get(n, 0) + 1
	var p: Node
	if at == Vector3.INF:
		p = AudioStreamPlayer.new()
		p.bus = "Sound"
	else:
		p = _place(3.0, 60.0)
		p.position = at
	p.stream = takes[n][i]
	p.volume_db = how[1] + louder + randf_range(-1.0, 1.0)
	p.pitch_scale = pitch * (1.0 + randf_range(-how[2], how[2]))
	(self if at == Vector3.INF else world).add_child(p)
	if in_menu:
		p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.finished.connect(p.queue_free)
	p.play()
	if at != Vector3.INF and KINDS.has(n):
		mark(KINDS[n], at)
	if edge > 0.05 and not in_menu:
		_come_back(takes[n][i], p.volume_db, p.pitch_scale)

## Something is heard there: for the marks on the screen. What is too far away to be heard gets none
func mark(kind: String, at: Vector3, far_off := false) -> void:
	if far_off or at.distance_to(world.player.global_position) < 60.0:
		marked.emit(kind, at, far_off)

## The bus of what comes back from over the edge: three times, duller each time, and never the sound itself
func _edge_bus() -> void:
	if AudioServer.get_bus_index("Edge") >= 0:
		return
	AudioServer.add_bus()
	var b := AudioServer.bus_count - 1
	AudioServer.set_bus_name(b, "Edge")
	AudioServer.set_bus_send(b, "Sound")
	var e := AudioEffectDelay.new()
	e.dry = 0.0
	e.tap1_delay_ms = 290.0
	e.tap1_level_db = -3.0
	e.tap2_delay_ms = 610.0
	e.tap2_level_db = -8.0
	e.feedback_active = true
	e.feedback_delay_ms = 880.0
	e.feedback_level_db = -11.0
	e.feedback_lowpass = 1800.0
	AudioServer.add_bus_effect(b, e)
	var r := AudioEffectReverb.new()
	r.room_size = 0.75
	r.damping = 0.6
	r.hipass = 0.15
	r.dry = 0.7
	r.wet = 0.28
	AudioServer.add_bus_effect(b, r)

func _come_back(s: AudioStream, loud: float, pitch: float) -> void:
	var p := AudioStreamPlayer.new()
	p.bus = "Edge"
	p.stream = s
	p.volume_db = loud + linear_to_db(edge) + 3.0
	p.pitch_scale = pitch
	add_child(p)
	heard["echo"] = heard.get("echo", 0) + 1
	p.finished.connect(func() -> void: get_tree().create_timer(3.0).timeout.connect(p.queue_free))
	p.play()

## The same after a while, in a scene that goes on. Connected, not awaited: if he leaves the game, it goes with this node
func later(seconds: float, n: String, at := Vector3.INF, louder := 0.0) -> void:
	get_tree().create_timer(seconds, false).timeout.connect(play.bind(n, at, louder))

## Heard far off: from this direction, however far he has walked
func _far(n: String, way: Vector3, louder := 0.0) -> void:
	var p := _place(40.0, 4000.0)
	p.stream = takes[n][randi() % takes[n].size()]
	p.volume_db = TAKES[n][1] + 6.0 + louder
	p.pitch_scale = 1.0 + randf_range(-TAKES[n][2], TAKES[n][2])
	p.attenuation_filter_cutoff_hz = 3500.0
	world.add_child(p)
	p.global_position = world.player.global_position + way
	if KINDS.has(n):
		mark(KINDS[n], p.global_position, true)
	p.finished.connect(p.queue_free)
	p.play()
	heard[n] = heard.get(n, 0) + 1

## Goes softly to this loudness. 0 is nothing, 1 as it was made.
func _level(n: String, to: float, dt: float, quick := 1.5) -> void:
	var p: Node = loops[n]
	p.volume_linear = lerpf(p.volume_linear, maxf(to, 0.001), 1.0 - exp(-dt * quick))

func _process(dt: float) -> void:
	clock += dt
	hushed = move_toward(hushed, hush, dt * 0.45)
	var e: Node = world.evening
	var night: float = 0.0 if e.morning else smoothstep(0.55, 0.85, e.now)
	var calm := 1.0 - 0.8 * hushed
	var d: Node = world.day_one
	var snowing: bool = d != null and is_instance_valid(d.snow)
	if snowing:
		calm *= 0.45 # snow swallows sound
	still = 0.0
	if world.grove:
		var pool: Vector2 = world.grove.POOL
		still = smoothstep(46.0, 20.0, Vector2(world.player.position.x, world.player.position.z).distance_to(pool))
		calm *= 1.0 - 0.93 * still
	calm *= 1.0 - 0.7 * fog
	loops.hollow.position = edge_at
	_level("hollow", 0.55 * edge, dt, 2.0)
	_seep()
	# slow gusts: the leaves answer a little after the wind
	var gust := smoothstep(-0.25, 0.55, gusts.get_noise_1d(clock * 0.09))
	var after := smoothstep(-0.25, 0.55, gusts.get_noise_1d((clock - 1.2) * 0.09))
	_level("wind", (0.10 + 0.22 * gust) * lerpf(1.0, 1.5, night) * (0.6 if e.morning else 1.0) * calm * (1.0 + 2.5 * gale), dt)
	_level("leaves", (0.05 + 0.30 * after) * (0.5 if e.morning else lerpf(1.0, 0.7, night)) * calm, dt)
	_level("air", 0.16 * (1.0 - night * 0.6) * calm, dt)
	_burn(dt)
	_walk()
	_spring(dt)
	_glide(dt)
	_far_off(dt, night, snowing)
	_hare()
	var on: bool = d != null and is_instance_valid(d.radio) and d.step == d.RADIO
	if on:
		loops.static.position = d.radio.position + Vector3.UP * 0.1
	var loud := (0.34 if d.radio.voice else 0.13) if on else 0.0
	if world.built and world.built.listen and world.built.listen.is_inside_tree(): # the one Tomas lent him (listen.gd)
		var hiss: Array = world.built.listen.hiss()
		loops.static.position = hiss[1]
		loud = hiss[0]
	if d and d.three and d.three.visit and d.three.visit.hiss() > 0.0: # the company's, in the weather station
		loops.static.position = world.station.radio.global_position
		loud = d.three.visit.hiss()
	_level("static", loud, dt, 14.0)

## The flames roar and crackle as strongly as they burn
func _burn(dt: float) -> void:
	var f: Node3D = world.fire
	var heat: float = f.heat
	var d: Node = world.day_one
	var on_him: float = d.cold.burning if d and d.cold else 0.0
	_level("fire", 0.42 * smoothstep(0.1, 1.0, heat) + on_him * 0.6, dt, 4.0)
	_level("crackle", 0.60 * smoothstep(0.0, 0.6, heat), dt, 4.0)
	var cooking: bool = d != null and d.two and d.two.snare and not d.two.snare.meat.is_empty()
	_level("sizzle", 0.30 if cooking else 0.0, dt, 2.0)

func _glide(dt: float) -> void:
	var p: CharacterBody3D = world.player
	if not p.pushes.is_connected(_push):
		p.pushes.connect(_push)
	_level("glide", 0.5 * smoothstep(1.0, 9.0, p.glide) if p.sliding else 0.0, dt, 6.0)

## The water that runs over the terraces: heard from the nearest of them
func _spring(dt: float) -> void:
	if not world.spring:
		return
	var p: Vector3 = world.player.position
	var s: Vector2 = world.spring.SOURCE
	var at := Vector2(clampf(p.x, s.x + 1.0, world.spring.POOL.x - 2.5), clampf(p.z, s.y - 2.5, s.y + 2.5))
	loops.spring.position = Vector3(at.x, world.height(at.x, at.y) + 0.3, at.y)
	_level("spring", 0.55 if p.distance_to(loops.spring.position) < 110.0 else 0.0, dt)

## In the grove only the thin line of water is left to hear
func _seep() -> void:
	loops.seep.pitch_scale = 1.35
	if still > 0.0:
		loops.seep.position = Vector3(-606.0, world.grove.LEVEL + 0.8, -610.1)
	_level("seep", 0.16 * still, 0.03)

func _push() -> void:
	play("push")

## A step for each time the view dips
func _walk() -> void:
	var p: CharacterBody3D = world.player
	var n := floori((p.bob + PI / 2.0) / TAU)
	var speed := Vector2(p.velocity.x, p.velocity.z).length()
	if n != steps:
		steps = n
		if speed > 0.35 and p.is_on_floor() and p.rolling <= 0.0 and p.water < 0.03: # in the water wade.gd does it
			play(step(), Vector3.INF, -7.0 if p.crouched else lerpf(-1.0, 2.0, smoothstep(1.4, 4.2, speed)))
	var low: bool = p.crouched and p.rolling <= 0.0
	if low != was_low:
		was_low = low
		play("cloth")
	var rolls: bool = p.rolling > 0.0
	if rolls and not was_rolling:
		play("cloth", Vector3.INF, 4.0)
		later(0.18, "thud")
		later(0.30, "rustle")
		later(0.62, step(), Vector3.INF, 2.0)
	was_rolling = rolls

## One soft step for everywhere, boards in the cabin and on the tower, and thin snow on the frosty morning
func step() -> String:
	if world.built and world.built.wooden(world.player.global_position) or world.station and world.station.wooden(world.player.global_position):
		return "step_wood"
	if world.spring and world.spring.bare(world.player.global_position):
		return "step_grass"
	return "step_snow" if world.evening.morning or world.white else "step_grass"

## Now and then something far away: ravens by day, an owl at dusk, and wolves once it is dark (docs/story.md)
func _far_off(dt: float, night: float, snowing: bool) -> void:
	next_far -= dt
	if next_far > 0.0 or hush > 0.0 or snowing or still > 0.3 or fog > 0.5:
		return
	next_far = randf_range(28.0, 75.0)
	if night < 0.4 and world.lake.on and world.player.position.z < -300.0:
		return # no birds near the lake: the water is poisoned (docs/story.md)
	var round_him := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	if night > 0.9 and randf() < 0.45:
		_far("wolf", FAR_WOLF)
	elif night > 0.4:
		_far("owl" if randf() < 0.6 else "creak", round_him * 70.0 + Vector3.UP * 12.0)
	else:
		_far("raven" if randf() < 0.55 else "creak", round_him * 90.0 + Vector3.UP * 30.0)

## The hare struggles in the snare: heard as he comes near, and in the scene
func _hare() -> void:
	var d: Node = world.day_one
	var h: Node3D = d.two.snare.hare if d and d.two and d.two.snare else null
	var now: bool = h != null and h.is_visible_in_tree() and h.alive and h.dying < 0.0 and h.fight > 0.5
	if now and not fight and world.player.position.distance_to(h.global_position) < 18.0:
		play("rustle", h.global_position, -2.0 - 5.0 * h.held)
		mark("animal", h.global_position)
	fight = now

## The voice of the bear (scripts/bear.gd). The old one's is deeper: `voice` is below 1
func bear(what: String, where: Vector3, voice := 1.0) -> void:
	match what:
		"slap":
			play("thud", where, 2.0, false, voice)
			mark("animal", where)
		"snore":
			play("bear_huff", where, -9.0, false, voice)
		_:
			var n := "bear_" + what
			if TAKES.has(n):
				play(n, where, 0.0 if voice == 1.0 else 3.0, false, voice)
