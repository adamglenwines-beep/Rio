class_name Hoist
extends RefCounted
## T3-hoist (27 Dec 2026): what goes on when a leudo loads or unloads at a pier with its own mast. Rules of the show only, no drawing and nothing the
## game's rules read: how a load is stowed in groups (one group = one lift), how many lifts there is time for, and for any moment where the ring, the
## load and the three men are. All of it is worked out from the time alone, so the show stands still with the game's clock and is the same after a
## load. A lift on to the boat is a lift off it backwards, men and all. hoist_show.gd draws it. Numbers: data/hoist.json.

const HI := 1.58                    # the ring's height over a man's feet when he takes hold of it, and when the load stands (crew/hoist.py)
const LO := 1.12
const STEP := 1.5                   # seconds of one step to his left
## how long each movement is (hoist_man.res, crew.res), seconds
const LONG := {"rest": 6.0, "to_pull": 1.083, "pull": 1.583, "take": 1.0, "steer": 1.0, "off": 0.875, "leave": 1.125, "step": 1.5,
	"to_haul": 1.25, "haul": 2.0, "from_haul": 1.25}

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/hoist.json"))


## The switch in Test tools ("--nohoist"). It needs the new leudo.
static func on() -> bool:
	return StoneRun.on("hoist") and BigBoats.on()


static func v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


# ---------------------------------------------------------------- the load

## A leudo's load as groups on boards, [{"good", "prop", "variant", "colours", "scale", "places", "box"}], at most as many as there is room for on
## the hatch: as many as the hold is full. Each holds one kind of thing, the largest part of the load first; each kind aboard gets a group while
## there are any left.
static func groups(cargo: Dictionary, most := 4) -> Array:
	ready()
	Cargo.ready()
	var left := {}
	var total := 0
	for g in cargo:
		if int(cargo[g]) > 0:
			left[g] = float(cargo[g])
			total += int(cargo[g])
	if total == 0:
		return []
	var room := mini((cfg.aboard as Array).size(), most)
	var n := clampi(ceili(float(room) * total / float(Cargo.cfg.boats.leudo.hold)), 1, room)
	var each := float(total) / n
	var names := left.keys()
	names.sort_custom(func(a, b): return left[a] > left[b] or (left[a] == left[b] and str(a) < str(b)))
	var share := {}
	for i in mini(n, names.size()):
		share[names[i]] = 1
	for i in range(share.size(), n):                          # the rest to whatever has most left over
		var best = names[0]
		for g in share:
			if float(left[g]) - share[g] * each > float(left[best]) - share[best] * each:
				best = g
		share[best] += 1
	var out := []
	for g in names:
		for i in int(share.get(g, 0)):
			var C: Dictionary = Cargo.cfg.goods.get(g, Cargo.cfg.default)
			var P: Dictionary = cfg.goods.get(str(C.prop), cfg.goods.crate)
			out.append({"good": g, "over": P.get("over", [float(P.box[1]) * 0.93, float(P.box[0]) * 0.8, float(P.box[2]) * 0.6]), "prop": str(C.prop), "variant": str(P.get("variant", C.get("variant", ""))), "colours": C.get("colours", {}), "scale": float(P.scale), "places": P.places, "box": P.box})
	return out


# ---------------------------------------------------------------- how many lifts, and when

## How many lifts there is time for in so many seconds at the berth.
static func fits(stay: float) -> int:
	ready()
	return clampi(floori((stay - float(cfg.first) - float(cfg.last) - float(cfg.least_rest)) / float(cfg.long)), 0, (cfg.aboard as Array).size())


## The show at one berth: what comes off, and then what goes on, in `stay` seconds. off, on: how many groups each. row: how many places on the pier.
## opens: the work begins so many seconds after the berth does (the men come on deck first, at the day's beginning).
static func plan(stay: float, off: int, put_on: int, opens := 0.0) -> Dictionary:
	ready()
	stay -= opens
	var all := fits(stay if off == 0 or put_on == 0 else stay - float(cfg.first) - float(cfg.last))
	var a := mini(off, maxi(all - mini(put_on, 1), mini(all, 1)))
	var b := mini(put_on, all - a)
	var parts := []
	var t := opens
	for e in [[a, 1, 0], [b, -1, a]]:
		if e[0] > 0:
			var whole: float = float(cfg.first) + e[0] * float(cfg.long) + float(cfg.last)
			parts.append({"n": e[0], "way": e[1], "row": e[2], "from": t, "whole": whole})
			t += whole
	return {"parts": parts, "row": a + b, "off": a, "on": b, "whole": t}


## Where the show is, t seconds after the boat was tied up: {"part": which (-1 = there is none), "k": which lift of it, "u": how far into it as a lift
## off the boat, "phase": "before" the first of them, "lift", or "after" the last (u = seconds of that), "done": lifts that are over, "back": is it
## shown backwards}. k counts places: group k comes from its place aboard to its place in the row.
static func at(P: Dictionary, t: float) -> Dictionary:
	if P.parts.is_empty():
		return {"part": -1, "k": 0, "u": 0.0, "phase": "before", "done": 0, "back": false, "wait": 0.0}
	var i := 0
	while i < P.parts.size() - 1 and t >= P.parts[i + 1].from:
		i += 1
	var Q: Dictionary = P.parts[i]
	var x := clampf(t - Q.from, 0.0, Q.whole)
	var back: bool = Q.way < 0
	if back:
		x = Q.whole - x
	var over := maxf(0.0, t - Q.from - Q.whole)               # (the last of it is over: they rest where it left them, and their rest goes on)
	x -= float(cfg.first)
	var L := float(cfg.long)
	var k := clampi(floori(x / L), 0, Q.n - 1)
	var out := {"part": i, "k": k, "u": x - k * L, "phase": "lift", "back": back, "wait": minf(0.0, t - Q.from) + over}
	if x < 0.0:
		out.phase = "before"
		out.u = x + float(cfg.first)
	elif x >= Q.n * L:
		out.phase = "after"
		out.u = x - Q.n * L
	out["done"] = (Q.n - out.k - (1 if out.phase != "before" else 0)) if back else (k + (1 if out.phase == "after" else 0))
	if out.phase == "before" and back:
		out.done = Q.n
	return out


# ---------------------------------------------------------------- one lift

## Pulls hand over hand: how much of `rounds` rounds (two pulls each) is in after a part u of their time: it comes in jerks, never backwards.
static func pulls(u: float, rounds: int, jerk := 0.55) -> float:
	var p := clampf(u, 0.0, 1.0) * rounds * 2.0
	var n := floorf(p)
	return (n + (p - n) - jerk * sin(TAU * (p - n)) / TAU) / (rounds * 2.0)


static func _part(e: Array, u: float) -> float:
	return pulls((u - float(e[0])) / (float(e[1]) - float(e[0])), int(e[2]))


## Where the ring is, u seconds into a lift off the boat. block: the hoist's block; from: the ring's place over its group aboard, to: over its place on
## the pier, next: where the empty hook goes; all three as the load stands. The rope from block to ring is a straight line: its length is what the
## man at the rope hauled in or let go, the way across is what the man on the pier drew in, and the height comes of the two.
## {"ring", "rope": its length, "over": 0 aboard .. 1 on the pier, "loaded": does something hang on it}
static func ring(u: float, block: Vector3, from: Vector3, to: Vector3, next: Vector3, seed_ := 0.0) -> Dictionary:
	var l0 := block.distance_to(from)
	var l2 := block.distance_to(to)
	if u < float(cfg.back[0]):
		var c := clampf((u - float(cfg.cross[0])) / (float(cfg.cross[1]) - float(cfg.cross[0])), 0.0, 1.0)
		c = pulls(lerpf(c, smoothstep(0.0, 1.0, c), 0.45), int(cfg.cross[2]), 0.2)   # (it is heavy: his pulls show in it, but it starts and stops slowly)
		var rope := lerpf(lerpf(l0, l0 - float(cfg.raise), _part(cfg.haul, u)), l2, _part(cfg.lower, u))
		var p := Vector2(lerpf(from.x, to.x, c), lerpf(from.z, to.z, c * c * (2.0 - c)))
		return {"ring": _hang(block, p, rope), "rope": rope, "over": c, "loaded": u >= float(cfg.haul[0]) and u < float(cfg.lower[1])}
	var c2 := smoothstep(float(cfg.home[0]), float(cfg.home[1]), u)
	var l3 := lerpf(l2, block.distance_to(next), _part(cfg.back, u))
	return {"ring": _hang(block, Vector2(lerpf(to.x, next.x, c2), lerpf(to.z, next.z, c2)), l3), "rope": l3, "over": 1.0 - c2, "loaded": false}


static func _hang(block: Vector3, p: Vector2, rope: float) -> Vector3:
	var d := Vector2(p.x - block.x, p.y - block.z).length_squared()
	return Vector3(p.x, block.y - sqrt(maxf(0.01, rope * rope - d)), p.y)


## The moments of this lift that come of its heights: "high": the ring has come up out of the mate's hands; "low": it has come down to the hands of the
## man on the pier.
static func marks(block: Vector3, from: Vector3, to: Vector3) -> Dictionary:
	var out := {}
	for e in [["high", cfg.haul, from.y, 1.0], ["low", cfg.lower, to.y, -1.0]]:
		var a := float(e[1][0])
		var b := float(e[1][1])
		for i in 14:
			var m := (a + b) * 0.5
			var up: bool = ring(m, block, from, to, from).ring.y > float(e[2]) + HI - LO
			if up == (e[3] > 0.0):
				b = m
			else:
				a = m
		out[e[0]] = b
	return out


## How the hanging load moves by itself: [metres fore and aft, degrees it tilts one way and the other, degrees it has turned]. Nothing of it while there
## are hands on it. own: 0 to 1, whose load it is.
static func swing(u: float, M: Dictionary, own: float) -> Array:
	var w := smoothstep(float(M.high), float(M.high) + 1.6, u) * (1.0 - smoothstep(float(M.low) - 1.4, float(M.low) - 0.1, u))
	var a := 0.75 + 0.5 * fposmod(own * 7.31, 1.0)
	var side := 1.0 if fposmod(own * 3.7, 1.0) < 0.5 else -1.0
	var x := u - float(M.high)
	return [float(cfg.sway[0]) * a * w * sin(TAU * x / float(cfg.sway[1])) * side,
		float(cfg.tilt[0]) * w * a * sin(TAU * x / float(cfg.tilt[1]) + own * 5.0) * (0.45 + 0.55 * exp(-x * 0.35)),
		float(cfg.tilt[0]) * 0.7 * w * sin(TAU * x / (float(cfg.tilt[1]) * 1.13) + own * 9.0),
		float(cfg.turn) * w * side * sin(PI * clampf(x / 9.0, 0.0, 1.0))]


# ---------------------------------------------------------------- the men

## What a man does at u: tracks are [[from, movement, 1 or -1, how fast], ...]. Gives {"clip", "t": seconds into it, "was": what he did before if he was
## resting (to go over from it without a jump), "was_t", "in": seconds since}.
static func doing(track: Array, u: float) -> Dictionary:
	var i := 0
	while i < track.size() - 1 and u >= float(track[i + 1][0]):
		i += 1
	var e: Array = track[i]
	var out := {"clip": str(e[1]), "t": _into(e, u), "was": "", "was_t": 0.0, "in": u - float(e[0])}
	if i > 0 and (str(track[i - 1][1]) == "rest"):
		out.was = "rest"
		out.was_t = _into(track[i - 1], float(e[0]))
	return out


static func _into(e: Array, u: float) -> float:
	var long: float = LONG[str(e[1])]
	var x := maxf(0.0, u - float(e[0])) * float(e[3])
	if str(e[1]) in ["rest", "pull", "haul"]:
		x = fposmod(x, long)
	else:
		x = minf(x, long)
	return long - x if int(e[2]) < 0 else x


## The mate at the hatch in one lift off the boat. walks: does he go on to the next group in it.
static func mate(M: Dictionary, walks: bool) -> Array:
	var h := float(M.high)
	var out: Array = (cfg.mate as Array).duplicate()
	out.append([float(cfg.haul[0]) - 0.02, "steer", -1, 1.0])     # (played by the ring's height)
	out.append([h, "take", -1, 1.0])
	out.append([h + 1.0, "to_pull", -1, 1.0])
	out.append([h + 1.0 + LONG.to_pull, "rest", 1, 1.0])
	if walks:
		var w := maxf(float(cfg.mate_walks), h + 2.6)
		out.append([w, "step", 1, 1.0])
		out.append([w + STEP, "rest", 1, 1.0])
	return out


## The man on the pier.
static func guide(M: Dictionary, walks: bool) -> Array:
	var a := float(cfg.cross[0])
	var b := float(cfg.cross[1])
	var low := float(M.low)
	var d := float(cfg.lower[1])
	var out := [[0.0, "rest", 1, 1.0], [float(cfg.guide_grips), "to_pull", 1, 1.0], [a, "pull", 1, int(cfg.cross[2]) * LONG.pull / (b - a)], [b, "pull", 1, 0.0],
		[low - 1.0, "take", 1, 1.0], [low, "steer", 1, 1.0], [d, "off", 1, 1.0], [d + LONG.off, "leave", 1, 1.0]]
	if walks:
		out.append([float(cfg.guide_walks), "step", 1, 1.0])
	else:
		out.append([d + LONG.off + LONG.leave, "rest", 1, 1.0])
	return out


## The man at the rope. first, last: there is no lift before it, or none after it (his hands stay on the rope for the hook that comes down or goes up).
static func hand(first: bool, last: bool) -> Array:
	var out := [[0.0, "haul", 1, 0.0]] if first else [[0.0, "rest", 1, 1.0], [float(cfg.haul[0]) - LONG.to_haul, "to_haul", 1, 1.0]]
	for e in [[cfg.haul, 1], [cfg.lower, -1], [cfg.back, 1]]:
		var a := float(e[0][0])
		var b := float(e[0][1])
		out.append([a, "haul", e[1], int(e[0][2]) * LONG.haul / (b - a)])
		out.append([b, "haul", 1, 0.0])
	if not last:
		out.append([float(cfg.back[1]), "from_haul", 1, LONG.from_haul / (float(cfg.long) - float(cfg.back[1]))])
	return out


## The same man before the first lift, when the empty hook comes down, and after the last, when it goes up again: [his track, metres of rope as a part, 0 to 1].
static func hand_before() -> Array:
	var f := float(cfg.first)
	return [[0.0, "rest", 1, 1.0], [0.05, "to_haul", 1, 1.4], [0.05 + LONG.to_haul / 1.4, "haul", -1, LONG.haul / (f - 0.05 - LONG.to_haul / 1.4)], [f - 0.01, "haul", 1, 0.0]]


static func hand_after() -> Array:
	var l := float(cfg.last)
	var a := l - LONG.from_haul / 1.4
	return [[0.0, "haul", 1, LONG.haul / a], [a, "from_haul", 1, 1.4], [l, "rest", 1, 1.0]]


## How far down the empty hook has come before the first lift (0 = stowed, 1 = at the first group), and how far up after the last.
static func hook_down(phase: String, u: float) -> float:
	if phase == "before":
		var t: Array = hand_before()
		return pulls((u - float(t[2][0])) / (float(t[3][0]) - float(t[2][0])), 1)
	return 1.0 - pulls(u / float(hand_after()[1][0]), 1)


## A man's place while he takes his step to the next group, u seconds into it: how far he has come (0 to 1, by his hips in crew/hoist.py).
static func stepped(u: float) -> float:
	var x := clampf(u / STEP, 0.0, 1.0)
	var K := [[0.0, 0.0], [0.30, 0.13], [0.55, 0.49], [0.80, 0.86], [1.0, 1.0]]
	for i in 4:
		if x <= K[i + 1][0]:
			return lerpf(K[i][1], K[i + 1][1], smoothstep(0.0, 1.0, (x - K[i][0]) / (K[i + 1][0] - K[i][0])) * 0.4 + 0.6 * (x - K[i][0]) / (K[i + 1][0] - K[i][0]))
	return 1.0


## The mate's place at group k, in the boat's frame: he stands behind it on the hatch, between the fore groups and the after ones.
static func mate_place(k: int) -> Transform3D:
	var e: Array = cfg.aboard[k]
	var fore := int(e[2]) == 1
	return Transform3D(Basis(Vector3.UP, 0.0 if fore else PI), Vector3(e[0], cfg.hatch, float(e[1]) - float(cfg.behind) * (1.0 if fore else -1.0)))


## ... and on his way from group k to the next, u seconds into his step. In a row he steps sideways; from a fore group to an after one he goes round in half
## a circle. His step is made STEP metres long in the figure itself, so the station takes that back where the way is another one.
static func mate_walks(k: int, u: float) -> Transform3D:
	var a := mate_place(k)
	var b := mate_place(mini(k + 1, (cfg.aboard as Array).size() - 1))
	var s := stepped(u)
	var made := float(cfg.apart) * s                              # (how far the figure has gone in its own frame)
	if a.basis.is_equal_approx(b.basis):
		return Transform3D(a.basis, a.origin.lerp(b.origin, s) - a.basis.x * made)
	var turned := Basis(Vector3.UP, PI * s) * a.basis
	var mid := (a.origin + b.origin) * 0.5
	var r := a.origin.distance_to(b.origin) * 0.5
	var out := mid + Vector3(sin(PI * s) * r * signf(a.origin.x), 0.0, cos(PI * s) * r)
	return Transform3D(turned, out - turned.x * made)


# ---------------------------------------------------------------- the man at the tiller goes ashore, and comes back

## When he is first wanted on the pier, in seconds after the show's beginning, and from when on he is wanted no more.
static func wanted(P: Dictionary) -> Array:
	var hands_off := float(cfg.lower[1]) + LONG.off + LONG.leave
	var a: Dictionary = P.parts[0]
	var z: Dictionary = P.parts[-1]
	return [a.from + (float(cfg.first) + float(cfg.guide_grips) if a.way > 0 else float(cfg.last) + float(cfg.long) - hands_off),
		z.from + (float(cfg.first) + (z.n - 1) * float(cfg.long) + hands_off if z.way > 0 else z.whole - float(cfg.first) - float(cfg.guide_grips))]


## His two walks between the plank's end on deck and his place on the pier: {"in": [from, to], "out": [from, to]}, seconds since the boat was tied up.
## metres: how long the way is to the first load and from the last. He walks as people do, and only quicker if he must; came: does he come to the pier
## at the beginning (from the tiller, or from below deck in the morning), or is he there already. The show itself begins a little later (P is changed) if there is time and he needs it.
static func walks(P: Dictionary, stay: float, came: bool, metres: Array) -> Dictionary:
	ready()
	var v := float(cfg.walk.speed)
	var W := wanted(P)
	var spare := maxf(0.0, stay - float(P.whole))
	var in_ := maxf(0.0, metres[0] / v - W[0]) if came else 0.0
	var out := maxf(0.0, metres[1] / v - (stay - W[1]))
	var lead := in_ if in_ + out <= spare else clampf(spare * in_ / (in_ + out), 0.0, spare)
	for Q in P.parts:
		Q.from += lead
	P.whole += lead
	return {"in": [0.0, minf(metres[0] / v, W[0] + lead) if came else 0.0], "out": [maxf(W[1] + lead, stay - metres[1] / v), stay]}


## The way over the deck from the tiller to the plank, in the boat's frame. side: 1 = the pier is to port.
static func deck_way(side: float) -> PackedVector3Array:
	ready()
	var out := PackedVector3Array()
	for i in cfg.walk.deck.size():
		var p := v3(cfg.walk.deck[i])
		if i > 0:
			p.x *= side
		out.append(p)
	return out


## The way up from below deck to a man's post, in the boat's frame. kind: which boat; post: "tiller", "rope", "sit", "hatch", or "plank" on the pier's side
## (side: 1 = to port). The last spot of "hatch" is the mate's place.
static func up_way(kind: String, post: String, side := 1.0) -> PackedVector3Array:
	ready()
	var out := PackedVector3Array()
	var W: Dictionary = cfg.up[kind]
	for p: Array in W[post]:
		out.append(Vector3(float(p[0]) * (side if post in ["plank", "hatch"] else 1.0), p[1], p[2]))
	return out


## The spot d metres along a way and the way he looks there: {"at", "dir"}. He goes round corners, not on the spot.
static func along(way: PackedVector3Array, d: float) -> Dictionary:
	var a := _spot(way, d - 0.3)
	var b := _spot(way, d + 0.3)
	var dir := Vector2(b.x - a.x, b.z - a.z)
	var corner := (a + b) * 0.5
	var at := _spot(way, d)
	at = Vector3(lerpf(at.x, corner.x, 0.5), at.y, lerpf(at.z, corner.z, 0.5)) if d > 0.3 and d < metres(way) - 0.3 else at
	return {"at": at, "dir": dir.normalized() if dir.length() > 0.01 else Vector2(0, 1)}


static func _spot(way: PackedVector3Array, d: float) -> Vector3:
	var left := maxf(0.0, d)
	for i in way.size() - 1:
		var l := way[i].distance_to(way[i + 1])
		if left <= l and l > 0.001:
			return way[i].lerp(way[i + 1], left / l)
		left -= l
	return way[-1]


static func metres(way: PackedVector3Array) -> float:
	var out := 0.0
	for i in way.size() - 1:
		out += way[i].distance_to(way[i + 1])
	return out


# ---------------------------------------------------------------- where on the pier

## A group's place in the row on the pier, seen from the boat: metres fore of the block. side: 1 = the pier is to port, -1 to starboard (the man there
## steps to his left, which is towards the bow on the one side and the stern on the other).
static func row(j: int, n: int, side: float, shift: float) -> float:
	ready()
	return float(cfg.block[2]) + shift + side * (j - (n - 1) * 0.5) * float(cfg.apart)


## Where the row fits: the smallest shift fore or aft with which every load and the man behind it have deck under them, or INF. deck: Callable(Vector2
## in the boat's frame) -> bool; edge: x of the pier's edge, below 0 to starboard.
static func fit(n: int, edge: float, deck: Callable) -> float:
	ready()
	var side := signf(edge)
	if absf(edge) < float(cfg.edge[0]) or absf(edge) > float(cfg.edge[1]):
		return INF
	for i in 25:
		var shift := ceilf(i * 0.5) * 0.3 * (1.0 if i % 2 == 1 else -1.0)
		var ok := true
		for j in n:
			var z := row(j, n, side, shift)
			if absf(z - float(cfg.block[2])) > float(cfg.reach):
				ok = false
				break
			for q in [[0.15, -1.0], [0.15, 1.0], [float(cfg.deck), 0.0]]:
				ok = ok and deck.call(Vector2(edge + side * float(q[0]), z + float(q[1]) * float(cfg.keep)))
		if ok:
			return shift
	return INF
