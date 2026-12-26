extends RefCounted
## T1: plays a man of the crew of a tartana or leudo (crew.res, made by tools/kit/props/big_boats/crew; its README.md says what is in there).
##   const CrewPlay := preload("res://kit/props/bigboats/crew_play.gd")
## The helmsman:   var him := CrewPlay.man()              a MeshInstance3D; add it to the boat's node, then
##                 him.transform = CrewPlay.station("leudo", "tiller")
##                 CrewPlay.steer(him, angle, clock)       every frame; angle in degrees, + = the tiller's end goes to port
## The rope man:   var hand := CrewPlay.new("leudo")       he remembers what he is doing
##                 him.transform = CrewPlay.station("leudo", "rope")
##                 hand.goal = "haul"                      "rest", "haul", "lower", "gather" or "sit"
##                 hand.go(delta); hand.show(him)          he gets there by the ways between, without a jump
## Others:         CrewPlay.new("leudo", clock, "hatch")   only sits on the hatch;  CrewPlay.new("tartana", clock, "net")   goals "rest" and "net" (T3)
## Drawing only: nothing here knows the rules of the game.

const FILE := "res://kit/props/bigboats/crew.res"
const BLEND := 0.35                                  ## seconds in which he leaves a loop that has not come round yet

static var data: Dictionary
static var stuff: ShaderMaterial

var boat: String
var place := "rope"                                  ## his station: "rope", "net" or "hatch"
var goal := "rest"
var doing := "rest"                                  ## the clip he is in; "stand_up" is "sit_down" backwards, "lower" is "haul" backwards
var t := 0.0                                         ## how far into it, seconds
var _from := Vector4.ZERO                            ## the moments he comes out of, while two movements are blended
var _from_part := Vector4.ZERO
var _fade := 0.0


## clock: seconds, so that two men do not breathe together.
func _init(which := "tartana", clock := 0.0, where := "rope") -> void:
	boat = which
	place = where
	doing = {"net": "net_rest", "hatch": "sit"}.get(place, "rest")
	t = fposmod(clock, float(_clip(doing).length))


static func crew() -> Dictionary:
	if data.is_empty():
		data = load(FILE).get_meta("crew")
	return data


## A man, standing as he stands at rest. look: his clothes (as shaders/crew.gdshader: red the shirt, green the trousers, blue the cap, 0 to 1).
static func man(look := Vector3.ZERO) -> MeshInstance3D:
	if stuff == null:
		stuff = ShaderMaterial.new()
		stuff.shader = load("res://kit/props/bigboats/crew_man.gdshader")
		stuff.set_shader_parameter("places", crew().places)
		stuff.set_shader_parameter("turns", crew().turns)
		stuff.set_shader_parameter("points", crew().points)
		stuff.set_shader_parameter("colour", load("res://kit/people/man_c.webp"))
		stuff.set_shader_parameter("bumps", load("res://kit/people/man_n.webp"))
	var m := MeshInstance3D.new()
	m.mesh = crew().man
	m.material_override = stuff
	m.set_instance_shader_parameter("pick", look)
	return m


## Where a movement is made, in the boat's own frame (y up, the bow at +z): "tiller", "rope", or "hatch" (the seat of a man who only sits: use the clip "sit").
static func station(which: String, what: String) -> Transform3D:
	var s: Dictionary = crew().boats[which][what]
	var b := Transform3D(Basis(Vector3.UP, deg_to_rad(float(s.yaw))), Vector3(s.at[0], s.at[1], s.at[2]))
	if what == "hatch":                                # "sit" is made where he comes to sit from the rope: brought to the middle of his seat
		var e: Array = crew().boats[which].hatch_edge
		return b * Transform3D(Basis.IDENTITY, -Vector3(e[0], e[1], e[2]))
	return b


static func set_moment(him: MeshInstance3D, rows: Vector4, part: Vector4) -> void:
	him.set_instance_shader_parameter(&"rows", rows)
	him.set_instance_shader_parameter(&"part", part)


# ---- the helmsman

## angle: degrees, + = the tiller's end to port, at most 25 either way. clock: seconds, for the little he does by himself: he looks ahead, breathes and looks up at
## the sail, looks out over the side. eyes 0..2 instead of a clock below zero: 0 ahead, 1 up at the sail, 2 out to port.
static func steer(him: MeshInstance3D, angle: float, clock := 0.0, eyes := -1.0) -> void:
	var s: Dictionary = crew().steer
	var n: int = s.angles.size()
	var a := clampf(inverse_lerp(float(s.angles[0]), float(s.angles[-1]), angle), 0.0, 1.0) * (n - 1)
	var i := mini(int(a), n - 2)
	var u := a - i
	var e := eyes if eyes >= 0.0 else _glance(clock)
	var k := mini(int(e), int(s.looks) - 2)
	var v := e - k
	var f: int = int(s.first) + k * n + i
	set_moment(him, Vector4(f, f + 1, f + n, f + n + 1), Vector4((1 - u) * (1 - v), u * (1 - v), (1 - u) * v, u * v))


static func _glance(clock: float) -> float:
	var c := fposmod(clock, 19.0)                        # mostly ahead; now and then up at the sail and, once a round, out to port
	var up := smoothstep(5.0, 6.1, c) - smoothstep(7.6, 8.8, c)
	var out := smoothstep(11.0, 12.6, c) - smoothstep(15.0, 16.8, c)
	return clampf(0.10 * (1.0 - cos(clock * TAU / 4.2)) * 0.5 + up * 0.95 + out * 2.0, 0.0, 2.0)


# ---- the rope man

func _clip(what: String) -> Dictionary:
	return crew().boats[boat].clips[{"lower": "haul", "stand_up": "sit_down"}.get(what, what)]


static func backwards(what: String) -> bool:
	return what == "lower" or what == "stand_up"


## The four moments round `at` seconds of a clip, and how much each counts: a smooth curve through the kept moments.
static func moment(c: Dictionary, at: float) -> Array:
	var T: Array = c.at
	var i := 1
	while i < T.size() - 3 and T[i + 1] <= at:
		i += 1
	var h0: float = T[i] - T[i - 1]
	var h: float = T[i + 1] - T[i]
	var h2: float = T[i + 2] - T[i + 1]
	var u := clampf((at - T[i]) / h, 0.0, 1.0)
	var w := [0.0, 0.0, 0.0, 0.0]
	w[1] = 2.0 * u * u * u - 3.0 * u * u + 1.0
	w[2] = 1.0 - w[1]
	for q in [[(u * u * u - 2.0 * u * u + u) * h, 1, h0, h], [(u * u * u - u * u) * h, 2, h, h2]]:
		var a: float = q[2]
		var b: float = q[3]
		var up: float = a / (b * (a + b))
		var down: float = b / (a * (a + b))
		w[q[1] + 1] += q[0] * up
		w[q[1]] += q[0] * (down - up)
		w[q[1] - 1] -= q[0] * down
	var R: Array = c.rows
	return [Vector4(R[i - 1], R[i], R[i + 1], R[i + 2]), Vector4(w[0], w[1], w[2], w[3])]


## `delta` seconds on (faster game: more). He works towards `goal`: a round of work is always ended before he goes on to something else.
func go(delta: float) -> void:
	_fade = maxf(0.0, _fade - delta)
	t += delta
	for guard in 8:
		var long := float(_clip(doing).length)
		var next := _next()
		if doing in ["rest", "net_rest"] and next != doing:           # rest is left at once: the two poses are nearly the same
			var now := moment(_clip(doing), minf(t, long))
			_from = now[0]
			_from_part = now[1]
			_fade = BLEND
			t = 0.0
		elif t < long:
			return
		else:
			t -= long
		doing = next


## What comes after this clip on the way to the goal.
func _next() -> String:
	if place == "hatch":
		return "sit"
	if place == "net":
		match doing:
			"to_net": return "net" if goal == "net" else "from_net"
			"net": return "net" if goal == "net" else "from_net"
			"net_rest": return "to_net" if goal == "net" else "net_rest"
		return "net_rest"
	var home: String = {"to_haul": "haul", "from_haul": "rest", "to_gather": "gather", "from_gather": "rest", "sit_down": "sit", "stand_up": "rest"}.get(doing, "")
	if home == "haul" and not goal in ["haul", "lower"]:    # he has thought better of it
		return "from_haul"
	if home == "gather" and goal != "gather":
		return "from_gather"
	if home != "":
		return "lower" if home == "haul" and goal == "lower" else home
	if doing == goal:
		return doing
	match doing:
		"rest": return {"haul": "to_haul", "lower": "to_haul", "gather": "to_gather", "sit": "sit_down" if can_sit(boat) else "rest"}.get(goal, "rest")
		"haul", "lower": return goal if goal in ["haul", "lower"] else "from_haul"
		"gather": return "from_gather"
		"sit": return "stand_up"
	return "rest"


## The tartana's hatch is right behind the man at the rope; the leudo's is on the other side of the mast.
static func can_sit(which: String) -> bool:
	return is_zero_approx(float(crew().boats[which].hatch.yaw))


## The moments and their weights now.
func now() -> Array:
	var c := _clip(doing)
	var m := moment(c, float(c.length) - t if backwards(doing) else t)
	if _fade <= 0.0:
		return m
	# two movements at once: the two moments that count most of each
	var a := _two(_from, _from_part)
	var b := _two(m[0], m[1])
	var u := smoothstep(0.0, 1.0, _fade / BLEND)
	return [Vector4(a[0], a[1], b[0], b[1]), Vector4(a[2] * u, a[3] * u, b[2] * (1.0 - u), b[3] * (1.0 - u))]


static func _two(r: Vector4, w: Vector4) -> Array:
	var q := clampf(w.z / maxf(w.y + w.z, 0.001), 0.0, 1.0)
	return [r.y, r.z, 1.0 - q, q]


func show(him: MeshInstance3D) -> void:
	var m := now()
	set_moment(him, m[0], m[1])


## Metres of rope he has pulled down since the clip began (paid out: less than nothing); a round of hauling is `run[-1]` metres.
func pulled() -> float:
	var c := _clip(doing)
	var at := float(c.length) - t if doing == "lower" else t
	var i := 1
	while i < c.at.size() - 3 and c.at[i + 1] <= at:
		i += 1
	var r := lerpf(c.run[i - 1], c.run[i], clampf((at - c.at[i]) / (c.at[i + 1] - c.at[i]), 0.0, 1.0))
	return r - float(c.run[-1]) if doing == "lower" else 0.0 if doing == "stand_up" else r


## Where his two hands are now, [left, right], in the station's frame, for a rope or a cloth that has to go through them.
func hands() -> Array:
	var c := _clip(doing)
	var at := float(c.length) - t if backwards(doing) else t
	var i := 1
	while i < c.at.size() - 3 and c.at[i + 1] <= at:
		i += 1
	var u := clampf((at - c.at[i]) / (c.at[i + 1] - c.at[i]), 0.0, 1.0)
	var out := []
	for q in 2:
		var a: Array = c.hands[i - 1][q]
		var b: Array = c.hands[i][q]
		out.append(Vector3(a[0], a[1], a[2]).lerp(Vector3(b[0], b[1], b[2]), u))
	return out
