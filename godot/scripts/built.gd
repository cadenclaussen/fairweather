extends Node3D
## What stands in the valley on the open day (docs/exploring.md): the trapper's cabin, the lookout tower, the rope bridge, the graves, the crewman, where the old bear lives, and the signal fires.

const Graves := preload("res://scripts/graves.gd")
const Crewman := preload("res://scripts/crewman.gd")
const OldLair := preload("res://scripts/old_lair.gd")
const Signals := preload("res://scripts/signal_fires.gd")
const RadioSpots := preload("res://scripts/radio_spots.gd")
const CABIN := Vector2(856, 268) # on a point of the land's grid, so that the ground round it can be made level
const CABIN_Y := 76.9 # the top of the snow there
const TOWER := Vector2(-820, -552)
const CLEAR := [Vector3(856, 268, 7.5), Vector3(853, 256, 6.0), Vector3(-820, -552, 11.0), Vector3(-794, -304, 12.0), Vector3(-794, -318, 9.0), Vector3(-792, -330, 7.0), Vector3(-800, -288, 9.0), Vector3(-596, -509, 6.0), Vector3(-596, -514, 5.0), Vector3(-596, -578, 6.0)] # no trees: x, z, how far round
var cabin: Node3D
var tower: Node3D
var bridge: Node3D
var graves: Node3D
var crewman: Node3D
var haunt: Node3D
var signals: Node3D
var relay: Node3D # the lookouts' mast, and the heap of stones above the camp
var listen: Node3D # he hears the company on the radio
var world: Node3D
var had := {} # what he has taken: "pick", "knife", "peaches", "rope"; and the "names" he has read at the graves
var soft := -1.0 # how soft the sun's shadows were before he came near the cabin

func _init(w: Node3D) -> void:
	world = w
	cabin = preload("res://scripts/cabin.gd").new(w)
	cabin.position = Vector3(CABIN.x, CABIN_Y, CABIN.y)
	add_child(cabin)
	tower = preload("res://scripts/tower.gd").new(w, TOWER)
	add_child(tower)
	bridge = preload("res://scripts/bridge.gd").new(w)
	add_child(bridge)
	graves = Graves.new(w)
	add_child(graves)
	crewman = Crewman.new(w)
	add_child(crewman)
	haunt = OldLair.new(w)
	add_child(haunt)
	signals = Signals.new(w)
	add_child(signals)
	relay = RadioSpots.new(w)
	add_child(relay)
	listen = preload("res://scripts/listen.gd").new(w)
	(func() -> void: add_child(listen)).call_deferred() # once all the land is there

## What E would use here, or null. Each has ready_for(), words() and use().
func near(p: CharacterBody3D) -> Node3D:
	for n: Node3D in [cabin.door, cabin.stove, tower.climb, bridge.work, graves.names, crewman.bench, listen] + signals.scenes + cabin.takes + ([world.fall.climb, world.fall.take] if world.fall and world.fall.climb else []) + ([world.grove.sample] if world.grove and world.grove.sample else []) + (([world.fireside.meal] if world.fireside.meal else []) + [world.fireside.talk, world.fireside.lend] + ([world.fireside.chat] if world.fireside.chat else []) + [world.fireside.bed.night] if world.get("fireside") else []):
		if n.ready_for(p):
			return n
	return null

## Whether these feet stand on boards
func wooden(p: Vector3) -> bool:
	var c := p - cabin.position
	if absf(c.x) < cabin.X and c.z > -cabin.Z - 0.55 and c.z < cabin.Z and c.y > 0.0 and c.y < 1.0:
		return absf(c.z) < cabin.Z or absf(c.x + 0.5) < 0.65
	var b := p - bridge.position
	if absf(b.x) < 0.7 and b.z < 0.45 and b.z > -bridge.LEN - 0.45:
		return bridge.on_deck(p) or absf(b.x) < 0.5 and (b.z > -bridge.LAND - 0.2 and absf(b.y) < 0.5 or b.z < -bridge.LEN + bridge.LAND + 0.2 and absf(b.y - bridge.rise) < 0.5)
	var t := p - tower.position
	return t.y > tower.DECK - 0.2 and maxf(absf(t.x), absf(t.z)) < tower.EDGE

## The soft shadows of the sun let light through walls and roofs when trees far away stand before it too, so near the cabin they are sharp
func _process(_dt: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if not eye:
		return
	var near: bool = eye.global_position.distance_to(cabin.global_position) < 16.0 or world.spring and world.spring.has(eye.global_position.x, eye.global_position.z) # and at the hot spring they drew a grain on the pale stone
	if near and soft < 0.0:
		soft = world.moon.light_angular_distance
		world.moon.light_angular_distance = 0.0
	elif not near and soft >= 0.0:
		world.moon.light_angular_distance = soft
		soft = -1.0

## Levels the ground the cabin stands on, and the top of the crest where the crewman sits
static func level(h: PackedFloat32Array) -> void:
	for j in range(-1, 2):
		for i in range(-1, 2):
			h[(int((CABIN.y + 1640.0) / 4.0) + j) * 601 + int((CABIN.x + 1200.0) / 4.0) + i] = CABIN_Y
	level_crest(h)

## The crest where the crewman sits, the path up to it, and the ground under the signal fires
static func level_crest(h: PackedFloat32Array, under := 0.0) -> void:
	Signals.level(h, under)
	for z in range(-1288, -1211, 4):
		for x in range(-72, -5, 4):
			var p := Crewman.path(x, z)
			var n := int((z + 1640) / 4) * 601 + int((x + 1200) / 4)
			if p.x < Crewman.PATH_WIDE + 1.6:
				h[n] = lerpf(h[n], minf(h[n], p.y - under) if under else p.y, 1.0 - smoothstep(Crewman.PATH_WIDE, Crewman.PATH_WIDE + 1.6, p.x))
	for p: Vector3 in Crewman.TOP:
		h[int((p.z + 1640.0) / 4.0) * 601 + int((p.x + 1200.0) / 4.0)] = p.y - under
