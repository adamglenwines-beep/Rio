class_name Piers
extends RefCounted
## Plan H1: piers drawn like paths. The rules only: how long a drawn pier is, which kit pieces make it,
## what it costs, where it may join a dock or pier already there, and which piers and docks make one
## harbour. No drawing and no ground here; plot_field.gd asks the ground and draws.
## Numbers in data/harbour.json "pier".
##
## A pier is a placed thing {"kind": "pier", "at": where it starts, "dir": the way it runs, "n": how many
## 2.4 m lengths of walkway, "from": "shore", "pier" (a dock or pier it leaves from) or "wall" (BW1: a breakwall;
## "lip" = metres along it until it is off the wall: its first boards slope from there)}. Its head (4.8 m)
## comes after the walkway. A fixed dock is read the same way: its walkway is the chain in harbour.json.

static var cfg := {}

static var on: bool:
	get:
		ready()
		return bool(cfg.get("on", true))


static func ready() -> void:
	if cfg.is_empty():
		cfg = (JSON.parse_string(FileAccess.get_file_as_string("res://data/harbour.json")) as Dictionary).get("pier", {})


static func unit() -> float:
	ready()
	return float(cfg.unit)


static func head() -> float:
	ready()
	return float(cfg.head_length)


## How many walkway lengths a pier drawn `metres` long gets: the nearest whole number, held between the
## shortest and the longest a pier may be.
static func units(metres: float) -> int:
	ready()
	return clampi(int(round((metres - head()) / unit())), int(cfg.least_units), int(cfg.most_units))


## Shore (or joint) to the end of the head, in metres.
static func length(n: int) -> float:
	return n * unit() + head()


## The walkway pieces from the start out: [2, 2, 1] means a 4.8, a 4.8 and a 2.4 m piece.
## The short piece, if there is one, is at the start, so the far end is always the same.
static func chain(n: int) -> Array:
	var out := []
	if n % 2 == 1:
		out.append(1)
	for k in n / 2:
		out.append(2)
	return out


## What a pier of `n` lengths costs: {"wood", "stone", "coin"}. Wood and stone for each length and for
## the head; a pier that starts at the shore also pays for its stone landing.
static func cost(n: int, from_shore: bool) -> Dictionary:
	ready()
	var C: Dictionary = cfg.cost
	var wood := float(C.wood_each) * n + float(C.wood_head)
	var stone := float(C.stone_each) * n + (float(C.stone_shore) if from_shore else 0.0)
	return {"wood": int(ceil(wood)), "stone": int(ceil(stone)), "coin": int(ceil(float(C.get("coin_each", 0)) * n))}


static func price(c: Dictionary) -> String:
	var parts := []
	if int(c.get("wood", 0)) > 0:
		parts.append("%d wood" % int(c.wood))
	if int(c.get("stone", 0)) > 0:
		parts.append("%d stone" % int(c.stone))
	if int(c.get("coin", 0)) > 0:
		parts.append("%d coin" % int(c.coin))
	return " + ".join(parts) if not parts.is_empty() else "free"


## What comes back when a pier is taken away (coin.json refund_share of each, rounded down).
static func back(paid: Dictionary, share: float) -> Dictionary:
	return {"wood": int(floor(int(paid.get("wood", 0)) * share)), "stone": int(floor(int(paid.get("stone", 0)) * share)), "coin": int(floor(int(paid.get("coin", 0)) * share))}


## A dock or pier as a line: {"at", "dir", "walk": metres of walkway, "len": to the end of the head}.
## `dock_walk` = the fixed dock's walkway length.
static func line_of(s: Dictionary, dock_walk: float) -> Dictionary:
	var d: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
	if str(s.kind) == "quay":                                 # Q3: from where its goods come and go to its edge
		var m := 0.0
		while m < 8.0 and Geometry2D.is_point_in_polygon((s.at as Vector2) + d * (m + 0.1), PackedVector2Array(s.poly)):
			m += 0.1
		return {"at": s.at as Vector2, "dir": d, "walk": m, "len": m}
	var walk := dock_walk if str(s.kind) != "pier" else int(s.get("n", 1)) * unit()
	var L := {"at": s.at as Vector2, "dir": d, "walk": walk, "len": walk + head()}
	if s.has("lip"):                                          # BW1: from a breakwall, which is higher than its planks
		L["lip"] = float(s.lip)
	return L


## The deck of such a line as two rectangles (walkway, head), each [4 Vector2], grown by `extra` and
## with the first `trim` metres of the walkway left off (so a pier does not count as touching the one
## it leaves from).
## D3: a quay's curved run gives one strip for each piece of its plainer copy.
static func shapes(L: Dictionary, extra := 0.0, trim := 0.0) -> Array:
	ready()
	if L.has("few"):
		var out := []
		for i in L.few.size() - 1:
			var way: Vector2 = (L.few[i] as Vector2).direction_to(L.few[i + 1]) * extra
			out.append([L.few[i] - way - way.orthogonal(), L.few[i] - way + way.orthogonal(), L.few[i + 1] + way + way.orthogonal(), L.few[i + 1] + way - way.orthogonal()])
		return out
	var a: Vector2 = L.at
	var d: Vector2 = L.dir
	var p := Vector2(-d.y, d.x)
	var hw := float(L.get("walk_w", cfg.walk_width)) * 0.5 + extra
	var hh := float(L.get("head_w", cfg.head_width)) * 0.5 + extra
	var w0 := minf(trim, float(L.walk)) - (extra if trim <= 0.0 else 0.0)
	var w1 := float(L.walk)
	var h1 := float(L.len) + extra
	return [
		[a + d * w0 - p * hw, a + d * w0 + p * hw, a + d * w1 + p * hw, a + d * w1 - p * hw],
		[a + d * w1 - p * hh, a + d * w1 + p * hh, a + d * h1 + p * hh, a + d * h1 - p * hh]]


## How far `q` is from the deck of a line (0 on it).
static func dist(L: Dictionary, q: Vector2) -> float:
	ready()
	if L.has("few"):
		var far := INF
		for i in L.few.size() - 1:
			far = minf(far, Geometry2D.get_closest_point_to_segment(q, L.few[i], L.few[i + 1]).distance_to(q))
		return far
	var d: Vector2 = L.dir
	var p := Vector2(-d.y, d.x)
	var along := (q - (L.at as Vector2)).dot(d)
	var side := absf((q - (L.at as Vector2)).dot(p))
	var best := INF
	for part in [[0.0, float(L.walk), float(L.get("walk_w", cfg.walk_width)) * 0.5], [float(L.walk), float(L.len), float(L.get("head_w", cfg.head_width)) * 0.5]]:
		var dx := maxf(0.0, maxf(float(part[0]) - along, along - float(part[1])))
		var dz := maxf(0.0, side - float(part[2]))
		best = minf(best, Vector2(dx, dz).length())
	return best


## Where a new pier leaves the dock or pier `L`, clicked at `click` and drawn towards `to`:
## {"at", "dir", "how": "on" (straight on from the far end) or "side"}. A pier joins straight on or at a
## right angle: the kit's pieces are square-ended and have no other joint.
static func join(L: Dictionary, click: Vector2, to: Vector2) -> Dictionary:
	ready()
	var a: Vector2 = L.at
	var d: Vector2 = L.dir
	var p := Vector2(-d.y, d.x)
	var u := unit()
	var along := clampf((click - a).dot(d), 0.0, float(L.len))
	var on_head := along >= float(L.walk)
	var foot := a + d * along
	var v := to - foot
	if on_head and v.dot(d) > absf(v.dot(p)) and (to - a).dot(d) > float(L.len):
		return {"at": a + d * float(L.len), "dir": d, "how": "on"}
	var side := 1.0 if v.dot(p) >= 0.0 else -1.0
	var j := float(L.walk) + head() * 0.5
	var half := float(cfg.head_width) * 0.5
	if not on_head:
		var bays := maxi(1, int(round(float(L.walk) / u)))
		j = (clampi(int(floor(along / u)), 0, bays - 1) + 0.5) * u
		half = float(cfg.walk_width) * 0.5
	return {"at": a + d * j + p * side * half, "dir": p * side, "how": "side"}


## Plan H2: where boats lie along a dock or pier: a spot every `every` metres on each side of the walkway and
## one off the end of the head, each `off` metres clear of the deck. `B` = harbour.json berths.
static func berth_spots(L: Dictionary, B: Dictionary) -> Array:
	ready()
	var a: Vector2 = L.at
	var d: Vector2 = L.dir
	var p := Vector2(-d.y, d.x)
	var out := []
	var every := float(B.every)
	var off := float(cfg.walk_width) * 0.5 + float(B.off)
	for k in int(floor(float(L.walk) / every + 0.001)):
		for side in [-1.0, 1.0]:
			out.append(a + d * ((k + 0.5) * every) + p * float(side) * off)
	for k in int(B.head):
		out.append(a + d * (float(L.len) + float(B.off)))
	return out


## Which of those spots are berths, and how deep each is: the depths, shallowest first. `lines` = every dock
## and pier (a spot under another one's deck is no berth), `depth_at` = (Vector2) -> metres of water there.
static func berth_depths(mine: Array, lines: Array, B: Dictionary, depth_at: Callable) -> Array:
	var out := []
	for L in mine:
		for q in berth_spots(L, B):
			var taken := false
			for o in lines:
				if o != L and dist(o, q) < float(B.off):
					taken = true
			var deep := float(depth_at.call(q))
			if not taken and deep >= float(B.least_depth):
				out.append(deep)
	out.sort()
	return out


## Plan H3: the joints of a dock or pier where a dockhouse may stand: [[spot, the way it runs], ...]: the far
## end of the head (straight on), each side of every 2.4 m bay of the walkway and each side of the head.
static func joints(L: Dictionary) -> Array:
	ready()
	var a: Vector2 = L.at
	var d: Vector2 = L.dir
	var p := Vector2(-d.y, d.x)
	var out := [[a + d * float(L.len), d]]
	var u := unit()
	for k in int(round(float(L.walk) / u)):
		for side in [1.0, -1.0]:
			out.append([a + d * ((k + 0.5) * u) + p * float(side) * float(cfg.walk_width) * 0.5, p * float(side)])
	for side in [1.0, -1.0]:
		out.append([a + d * (float(L.walk) + head() * 0.5) + p * float(side) * float(cfg.head_width) * 0.5, p * float(side)])
	return out


## Which placed things make one harbour: docks and piers joined to each other. `lines` = one line (see
## line_of) for each dock or pier. Returns a group number for each, same number = same harbour.
static func groups(lines: Array) -> Array:
	ready()
	var g := []
	for i in lines.size():
		g.append(i)
	var near := float(cfg.joined_within)
	var changed := true
	while changed:
		changed = false
		for i in lines.size():
			for j in lines.size():
				if g[i] != g[j] and (dist(lines[j], lines[i].at) <= near or dist(lines[i], lines[j].at) <= near):
					var lo := mini(int(g[i]), int(g[j]))
					var hi := maxi(int(g[i]), int(g[j]))
					for k in g.size():
						if g[k] == hi:
							g[k] = lo
					changed = true
	return g
