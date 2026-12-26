class_name HoistMan
extends RefCounted
## T3-hoist (27 Dec 2026): plays the man who guides a load on the leudo's hoist (hoist_man.res, made by tools/kit/props/big_boats/crew/hoist.py), and the
## man at the rope (crew.res) by the clock of the show instead of his own. scripts/hoist.gd says what they do; drawing only.

const FILE := "res://kit/props/bigboats/hoist_man.res"
const CrewPlay := preload("res://kit/props/bigboats/crew_play.gd")
const BLEND := 0.35                                        # seconds in which he goes over from his rest to a movement

static var data := {}
static var stuff: ShaderMaterial


static func hand() -> Dictionary:
	if data.is_empty():
		data = load(FILE).get_meta("crew")
	return data.boats.hand


## A man who can guide a load, at rest. look: his clothes, as CrewPlay.man.
static func man(look: Vector3) -> MeshInstance3D:
	hand()
	if stuff == null:
		stuff = ShaderMaterial.new()
		stuff.shader = load("res://kit/props/bigboats/crew_man.gdshader")
		for k in ["places", "turns", "points"]:
			stuff.set_shader_parameter(k, data[k])
		stuff.set_shader_parameter("colour", load("res://kit/people/man_c.webp"))
		stuff.set_shader_parameter("bumps", load("res://kit/people/man_n.webp"))
	var m := MeshInstance3D.new()
	m.mesh = data.man
	m.material_override = stuff
	m.set_instance_shader_parameter("pick", look)
	return m


## Puts him in the movement `D` (Hoist.doing). clips: hand().clips, or the rope man's.
static func show(him: MeshInstance3D, clips: Dictionary, D: Dictionary) -> void:
	var m := CrewPlay.moment(clips[D.clip], D.t)
	if D.was != "" and D["in"] < BLEND:
		var o := CrewPlay.moment(clips[D.was], D.was_t)
		var a := CrewPlay._two(o[0], o[1])
		var b := CrewPlay._two(m[0], m[1])
		var u := 1.0 - smoothstep(0.0, 1.0, float(D["in"]) / BLEND)
		m = [Vector4(a[0], a[1], b[0], b[1]), Vector4(a[2] * u, a[3] * u, b[2] * (1.0 - u), b[3] * (1.0 - u))]
	CrewPlay.set_moment(him, m[0], m[1])


## How far into "steer" he is when the ring has come down so many metres (0 to 0.46): his hands stay on it.
static func steered(down: float) -> float:
	var c: Dictionary = hand().clips.steer
	var T: Array = c.at
	var R: Array = c.run
	for i in range(1, R.size()):
		if R[i] >= down:
			return lerpf(T[i], T[i + 1], clampf((down - R[i - 1]) / maxf(0.0001, R[i] - R[i - 1]), 0.0, 1.0))
	return float(c.length)


## Where his two hands are, [left, right], in his own frame.
static func hands(D: Dictionary) -> Array:
	var c: Dictionary = hand().clips[D.clip]
	var i := 1
	while i < c.at.size() - 3 and c.at[i + 1] <= D.t:
		i += 1
	var u := clampf((D.t - c.at[i]) / (c.at[i + 1] - c.at[i]), 0.0, 1.0)
	var out := []
	for q in 2:
		out.append(Hoist.v3(c.hands[i - 1][q]).lerp(Hoist.v3(c.hands[i][q]), u))
	return out
