extends Node
## The edge of the valley (docs/world.md, "The border"). The ridges are too steep to climb, so nothing here holds him back.
## It warns him before he gets there: the wind rises, snow blows across, the cold bites, and Wren says that there is no way
## over. The two rivers are the only gaps in the ridge. They are too fast to freeze, so he turns back from the water.

const MIDDLE := Vector2(0, -600) # of the valley, and how far it is from there to where the ridge gets too steep
const REACH := Vector2(1130, 965)
const FROM := 0.80 # of the way there: the first gusts
const TO := 0.95
const BITES := 100.0 # seconds from warm to frozen in the full wind
const Snowfall := preload("res://scripts/snowfall.gd")

var d: Node # day_one.gd
var w: Node3D
var near := 0.0 # how near the edge he is, from 0 to 1
var untold := 0.0 # seconds until he says it again
var bank := Vector3.INF # where he last stood on dry land
var snow: GPUParticles3D

func _init(day: Node) -> void:
	d = day
	w = d.world

## From 0 in the valley to 1 below the ridge. The valley is a square with round corners.
static func edge(x: float, z: float) -> float:
	var q := (Vector2(x, z) - MIDDLE) / REACH
	return smoothstep(FROM, TO, pow(pow(q.x, 4.0) + pow(q.y, 4.0), 0.25))

## Whether this is in one of the rivers. The lake has ice to stand on.
func river(p: Vector3) -> bool:
	return p.y < -0.25 and w.height(p.x, p.z) < -0.25 and not Rect2(w.lake.FROM, w.lake.SIZE).has_point(Vector2(p.x, p.z))

func _process(dt: float) -> void:
	var p: CharacterBody3D = d.player
	near = edge(p.position.x, p.position.z)
	w.sound.gale = near
	d.cold.gale = near / BITES
	_blow()
	untold -= dt
	if d.busy or d.over:
		return
	if near > 0.45 and untold <= 0.0 and not d.lines and not d.speaking:
		untold = 60.0
		d.say("Wren", "There's no way over. Not without gear.")
	if river(p.position) and bank != Vector3.INF:
		d.turn_back("It's too fast. It never froze.", bank, w.fire.global_position)
	elif p.is_on_floor() and p.position.y > 1.0:
		bank = p.position

## Snow off the peaks, driven across in front of him
func _blow() -> void:
	if near < 0.05:
		if snow:
			snow.queue_free()
			snow = null
		return
	if not snow:
		snow = Snowfall.new(w, Vector3.ZERO)
		var pm: ParticleProcessMaterial = snow.process_material
		pm.direction = Vector3(0.87, -0.16, 0.49) # the way the grass bends (shaders/meadow.gdshaderinc)
		pm.initial_velocity_min = 6.0
		pm.initial_velocity_max = 10.0
		snow.lifetime = 2.2
		snow.set_process(false) # it does not thicken by itself
		add_child(snow)
	snow.global_position = d.player.global_position + Vector3(-8.0, 2.5, -4.5)
	snow.amount_ratio = near
