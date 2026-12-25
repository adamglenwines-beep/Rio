class_name BeachHaul
extends RefCounted
## P2 (26 Dec 2026): how a gozzo comes up a beach or a ramp in heaves, and goes down again. Rules only: nothing here draws. Numbers: data/beach_haul.json.
## The ground is a row of heights over the sea, straight down the way the boat goes: `G` = {"from": metres, "step": metres, "y": heights}, where 0 is the
## place where the boat's middle rests, + is towards the sea and - is inland. `d` = where the boat's middle is on that line. The bow points inland.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/beach_haul.json"))


## The heights along the way: at = where the boat rests, dir = out to sea, height = (Vector2) -> metres over the sea. Each is the middle of three, so that
## one stone does not make the boat jump.
static func ground(at: Vector2, dir: Vector2, height: Callable, from := -8.0, to := 18.0, step := 0.5) -> Dictionary:
	var raw := PackedFloat32Array()
	var n := int(round((to - from) / step)) + 1
	for i in n:
		raw.append(height.call(at + dir * (from + i * step)))
	var y := raw.duplicate()
	for i in range(1, n - 1):
		y[i] = (raw[i - 1] + 2.0 * raw[i] + raw[i + 1]) * 0.25
	return {"from": from, "step": step, "y": y}


static func high(G: Dictionary, d: float) -> float:
	var y: PackedFloat32Array = G.y
	var u := clampf((d - float(G.from)) / float(G.step), 0.0, y.size() - 1.001)
	return lerpf(y[int(u)], y[int(u) + 1], u - floorf(u))


## How the boat lies there: "y" = its waterline over the sea, "pitch" = radians its bow is up, "dry" = 0 afloat .. 1 the swell does not move it.
static func pose(G: Dictionary, d: float) -> Dictionary:
	ready()
	var B: Dictionary = cfg.boat
	var h := float(B.half)
	var bow := maxf(0.0, high(G, d - h) + float(B.keel))        # how far the ground lifts it there; afloat: not at all
	var stern := maxf(0.0, high(G, d + h) + float(B.keel))
	var y := (bow + stern) * 0.5
	var tilt := (bow - stern) / (2.0 * h)
	var up := 0.0
	for k in [-0.5, 0.0, 0.5]:                                  # and a hump under its middle lifts all of it
		up = maxf(up, high(G, d + k * h) + float(B.keel) - (y - tilt * k * h))
	y += up
	return {"y": y, "pitch": atan(tilt), "dry": clampf(y / float(B.dry), 0.0, 1.0)}


## The whole haul for this ground: "heaves" = how many, "touch" = where its middle is when the bow has run up, "astern" = the heave from which on the
## child can stand behind it (= heaves: never).
static func plan(G: Dictionary, ramp := false) -> Dictionary:
	ready()
	var L := float(cfg.heave.metres)
	var d := 0.0
	while d < 16.0 and high(G, d - float(cfg.boat.half)) + float(cfg.boat.keel) > float(cfg.boat.run_up):
		d += 0.1
	var n := maxi(1, int(round(d / L)))
	var astern := n
	for i in range(n - 1, -1, -1):
		if high(G, (n - i) * L + float(cfg.child.behind)) < -float(cfg.child.knee):
			break
		astern = i
	return {"heaves": n, "touch": n * L, "astern": n if ramp else astern, "ramp": ramp}


## Seconds on land, coming home; or in the morning until they row.
static func seconds(P: Dictionary, morning := false) -> float:
	var T: Dictionary = cfg.times
	var s := int(P.heaves) * _one(P)
	s += float(T.hold) + float(T.aboard) if morning else float(T.over) + float(T.end)
	return s + (float(T.rope) if P.ramp and not morning else 0.0)


static func _one(P: Dictionary) -> float:
	return float(cfg.heave.ramp if P.ramp else cfg.heave.beach)


## What they do `t` seconds after the bow touched (or, in the morning, after they came to the boat): {"part": "over" / "heave" / "end", in the morning "hold" /
## "heave" / "aboard", "t" = seconds into that part, "heave" = which one (0 = the first), "d" = where the boat's middle is, "moves" = is it moving}.
static func at(P: Dictionary, t: float, morning := false) -> Dictionary:
	var T: Dictionary = cfg.times
	var L := float(cfg.heave.metres)
	var one := _one(P)
	var n := int(P.heaves)
	var before := float(T.hold) if morning else float(T.over) + (float(T.rope) if P.ramp else 0.0)
	var start := 0.0 if morning else n * L
	var way := 1.0 if morning else -1.0
	if t < before:
		return {"part": "hold" if morning else "over", "t": maxf(0.0, t), "heave": 0, "d": start, "moves": false}
	var i := int((t - before) / one)
	if i >= n:
		return {"part": "aboard" if morning else "end", "t": t - before - n * one, "heave": n, "d": start + way * n * L, "moves": false}
	var u := (t - before) / one - i
	var g := gone(u, P.ramp)
	return {"part": "heave", "t": u * one, "heave": i, "d": start + way * (i + g) * L, "moves": g > 0.0 and g < 1.0}


## How much of a heave's way is behind the boat at `u` (0 to 1) of its time: off quickly, slowing to a stop. The movement in the workshop uses the same.
static func gone(u: float, ramp := false) -> float:
	var S: Array = cfg.heave.winch if ramp else cfg.heave.pull
	var v := clampf((u - float(S[0])) / (float(S[1]) - float(S[0])), 0.0, 1.0)
	return smoothstep(0.0, 1.0, v) if ramp else 1.0 - pow(1.0 - v * v * (3.0 - 2.0 * v), 1.6)


## Where the logs lie while the boat's middle is at `d`: under the keel a log goes half as far as the boat does. "at" = metres on the line, "turned" = radians.
static func rollers(G: Dictionary, d: float) -> Array:
	var R: Dictionary = cfg.rollers
	var h := float(cfg.boat.half)
	var edge := 0.0
	while edge < 14.0 and high(G, edge) > 0.0:
		edge += 0.1
	var out := []
	for i in int(R.count):
		var lies := edge - float(R.above) - i * float(R.apart)
		var went := clampf((lies + h - d) * 0.5, 0.0, 2.0 * h)     # (after twice the keel's length it comes free behind)
		out.append({"at": lies - went, "turned": went / float(R.thick)})
	return out
