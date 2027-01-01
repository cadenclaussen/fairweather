extends "res://scripts/at_fire.gd"
## He tells them about something he found on the open day, in a few words (docs/exploring.md, 13). One thing at a time, the newest first.
## In built.had: "been" lists what he has found, in that order, and "chatted" what he has told.

const Her := preload("res://scripts/ines.gd")
const ABOUT := {"cabin": "the cabin", "tower": "the tower", "spring": "the hot spring", "ice": "the waterfall", "bridge": "the bridge", "fur": "the bear", "old": "the old bear"}
const TALKS := {
	"cabin": [["Wren", "There's a trapper's cabin in the south. The stove still works."], ["Tomas", "Four nights in a wreck. And there was a stove."]],
	"tower": [["Wren", "I climbed the lookout tower. You can see everything from up there."], ["Ines", "Did it look peaceful?"], ["Wren", "Yeah."], ["Ines", "It always did."]],
	"spring": [["Wren", "I found a hot spring. Warm pools, all the way down the hill."], ["Tomas", "And you came back?"]],
	"ice": [["Wren", "I climbed the frozen waterfall."], ["Ines", "You did what?"], ["Wren", "There was a rope at the top."]],
	"bridge": [["Wren", "I fixed the rope bridge. You can cross the gorge now."], ["Ines", "I stood there so many times, looking over."]],
	"fur": [["Wren", "I killed a bear."], ["Tomas", "I can see that. You're wearing it."], ["Ines", "I can smell it, too."]],
	"old": [["Wren", "There was an old bear up in the north-west. A lot bigger."], ["Tomas", "Was?"], ["Wren", "Was."]]}
var about := ""
var lines := [] # [when, who, what, until]
var next := 0.0

func _process(dt: float) -> void:
	next -= dt
	if next < 0.0 and world.built:
		next = 0.5
		_notice()
	super(dt)

## What he has found so far
func _notice() -> void:
	var b: Node3D = world.built
	var had: Dictionary = b.had
	var p: Vector3 = world.player.global_position
	var at: Vector3 = b.cabin.to_local(p)
	var deck: Vector3 = b.tower.to_local(p)
	var furs: int = world.get("furs") if world.get("furs") != null else 0
	var all := {"cabin": absf(at.x) < b.cabin.X and absf(at.z) < b.cabin.Z and absf(at.y) < 2.5, "tower": deck.y > b.tower.DECK - 0.3 and maxf(absf(deck.x), absf(deck.z)) < b.tower.EDGE,
		"spring": world.get("cold") != null and world.cold.bath > 0.3, "ice": had.has("rope") and world.fall != null and p.distance_to(world.fall.global_position) < 60.0, "bridge": b.bridge.whole,
		"fur": furs > 0 and not had.get("old_fur", false) or furs > 1, "old": had.get("old_fur", false)}
	for n: String in all:
		if all[n] and not had.get("been", []).has(n):
			if not had.has("been"):
				had["been"] = []
			had["been"].append(n)

func _next() -> String:
	var been: Array = world.built.had.get("been", [])
	for i in range(been.size() - 1, -1, -1):
		if not world.built.had.get("chatted", {}).has(been[i]):
			return been[i]
	return ""

func ready_for(p: CharacterBody3D) -> bool:
	return not state and _next() != "" and _looks(p)

func words(_p: CharacterBody3D) -> String:
	return "Tell them about " + ABOUT[_next()]

func use(p: CharacterBody3D) -> void:
	about = _next()
	begin(p, "talks")
	lines = []
	var at := 1.0
	for q: Array in TALKS[about]:
		var long := 0.8 + (q[1] as String).length() * 0.055
		lines.append([at, q[0], q[1], at + long])
		at += long + 0.35
	ends = at + 1.3

func finish() -> void:
	if not world.built.had.has("chatted"):
		world.built.had["chatted"] = {}
	world.built.had["chatted"][about] = true
	super()

func pose(dt: float) -> void:
	breath += dt
	away(0)
	away(1)
	var a := to_see(HERE, tomas_eyes())
	var b := to_see(HERE, ines.eyes_at())
	if not said.has("faces"): # where they are as he begins: they hardly move
		said["faces"] = [a, b]
	a = said["faces"][0]
	b = said["faces"][1]
	var who := "" # speaks now
	var keys := [[0.0, from[0], from[1], from[2]]]
	var on := Vector2.INF
	for i in lines.size():
		var q: Array = lines[i]
		if t >= float(q[0]) - 0.2:
			who = q[1]
		var face: String = q[1] if q[1] != "Wren" else (lines[i + 1][1] if i + 1 < lines.size() else lines[i - 1][1])
		var to := a if face == "Tomas" else b
		if on == Vector2.INF:
			keys.append([1.4, HERE, to.x, to.y])
		elif to != on:
			var when := maxf(float(q[0]) - 0.7, float(keys[-1][0]) + 0.05)
			keys.append([when, HERE, on.x, on.y])
			keys.append([when + 1.75, HERE, to.x, to.y])
		on = to
	keys.append([maxf(ends - 1.3, float(keys[-1][0]) + 0.05), HERE, on.x, on.y])
	keys.append([ends, stands_up(), on.x * 0.7, -0.12])
	eyes(keys, t)
	show_eyes(0.0)
	var him: Vector3 = man.cam.global_position
	ines.gaze = tomas_eyes() if who == "Tomas" else him
	ines.mood = Her.KIND if about != "tower" else Her.CALM
	ines.live(dt)
	world.tomas.gaze = ines.eyes_at() if who == "Ines" else him
	world.tomas.talking = t < tomas_until
	for q: Array in lines:
		line(q[0], q[1], q[2])
	heard(0.4, "cloth", -2.0)
	heard(ends - 1.2, "cloth")
