class_name PlotEdit
extends RefCounted
## Plan G1 (v1.204): changing suggested plots by hand. Rules and state only: which plots are picked, the
## hand-made shapes, the ground left bare, the undo steps, and the checks (limits, clashes, can it be
## built). No mouse and no drawing here: plot_field.gd has the tool's input, game_ui.gd its buttons.
##
## A hand-made plot is a plot as the planner makes them, with "pid" = its id ("hand:3") and "hand": true.
## Bare ground is the deleted plot itself with "pid" = "bare:5" and "bare": true. Both are handed to the
## planner with the stored plots (plots.gd `fixed`), so every step of the planner works round them. An
## approved hand-made plot moves to Play.fixed and is then fixed for good (R1).

static var cfg := {}
static var off := false                # --noplotedit
static var hand := {}                  # id -> plot
static var bare := {}                  # id -> plot (ground left bare)
static var next := 1
static var undo := []                  # snapshots {hand, bare, next}, newest last (while the tool is open)
static var picked := []                # ids of picked plots (a suggested plot's id is its place; a hand-made one's its pid)
static var picked_bare := ""           # a bare piece that was clicked ("" = none)


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/plot_edit.json"))


static func on() -> bool:
	ready()
	return bool(cfg.on) and not off


static func reset() -> void:
	hand = {}
	bare = {}
	next = 1
	undo = []
	picked = []
	picked_bare = ""


static func say(what: String, n = "", more := {}) -> String:
	ready()
	var t := str(cfg.words[what]).replace("{n}", str(n))
	for k in more:
		t = t.replace("{" + str(k) + "}", str(more[k]))
	return t


static func plots_n(n: int) -> String:
	return "%d plot%s" % [n, "" if n == 1 else "s"]


## ---- what the planner is given

## The hand-made plots and the bare ground, in a steady order, for plots.gd `fixed`. A hand-made plot that
## has been approved since (it is in `stored`, Play.fixed) is dropped from here first.
static func fixed_extra(stored: Dictionary) -> Array:
	for id in hand.keys():
		if stored.has(id):
			hand.erase(id)
	var out := []
	for store in [hand, bare]:
		var ids: Array = store.keys()
		ids.sort()
		for id in ids:
			out.append(store[id])
	return out


## ---- checks

static func _num(x: float) -> String:
	return "%.1f" % x


## Is this outline one a plot may have? "" if so, else why not in plain words. The front is poly[0] -> poly[1].
static func limits_why(poly: Array) -> String:
	ready()
	var n := poly.size()
	if n < 3:
		return say("dent")
	var a: Vector2 = poly[0]
	var b: Vector2 = poly[1]
	if a.distance_to(b) < 0.05:
		return say("dent")
	var dir := (b - a).normalized()
	var c := Plots._centre(poly)
	var back := Vector2(-dir.y, dir.x)
	if back.dot(c - a) < 0.0:
		back = -back
	var turn := 0.0
	for i in n:                                               # no dent, no crossing: every corner turns the same way
		var p: Vector2 = poly[i]
		var q: Vector2 = poly[(i + 1) % n]
		var r: Vector2 = poly[(i + 2) % n]
		var cr := (q - p).cross(r - q)
		if absf(cr) < 0.0001:
			continue
		if turn != 0.0 and signf(cr) != turn:
			return say("dent")
		turn = signf(cr)
	if turn == 0.0:
		return say("dent")
	var lo := INF
	var hi := -INF
	var deep := 0.0
	var near := 0.0
	for q in poly:
		var u := ((q as Vector2) - a).dot(dir)
		lo = minf(lo, u)
		hi = maxf(hi, u)
		deep = maxf(deep, ((q as Vector2) - a).dot(back))
		near = minf(near, ((q as Vector2) - a).dot(back))
	if near < -0.05:
		return say("dent")
	var w := hi - lo
	if w < float(cfg.width_min) - 0.005:
		return say("narrow", _num(w), {"lim": _num(float(cfg.width_min))})
	if w > float(cfg.width_max) + 0.005:
		return say("wide", _num(w), {"lim": _num(float(cfg.width_max))})
	if deep < float(cfg.depth_min) - 0.005:
		return say("shallow", _num(deep), {"lim": _num(float(cfg.depth_min))})
	if deep > float(cfg.depth_max) + 0.005:
		return say("deep", _num(deep), {"lim": _num(float(cfg.depth_max))})
	for i in n:
		var p: Vector2 = poly[i]
		var q: Vector2 = poly[(i + 1) % n]
		var o: Vector2 = poly[(i + n - 1) % n]
		if p.distance_to(q) < float(cfg.side_min) - 0.005:
			return say("short_side", _num(p.distance_to(q)), {"lim": _num(float(cfg.side_min))})
		var ang := rad_to_deg(absf((q - p).angle_to(o - p)))
		if ang < float(cfg.corner_min) - 0.05:
			return say("sharp", str(roundi(ang)), {"lim": str(roundi(float(cfg.corner_min)))})
	return ""


## Does this outline keep clear of everything it may not cross? "" if so, else why not.
##  lane_dist: (Vector2) -> metres to the nearest lane's middle; half_w: a lane's half width;
##  keep_out: outlines of piazzas and placed buildings; others: the other plots' outlines (built, approved
##  and suggested, without the plot itself). The front must also have a lane to put the door on, unless
##  `piazza_front` (a plot that fronts a piazza keeps its front). `slack` = how far each corner is drawn in
##  before the test, so that walls that only touch do not count as crossing.
static func clash_why(poly: Array, lane_dist: Callable, half_w: float, keep_out: Array, others: Array, piazza_front := false, slack := 0.12) -> String:
	ready()
	var c := Plots._centre(poly)
	var small := []
	for q in poly:
		small.append((q as Vector2) + (c - q).normalized() * slack)
	var n := small.size()
	for e in n:
		var p: Vector2 = small[e]
		var q: Vector2 = small[(e + 1) % n]
		var m := maxi(2, int(ceil(p.distance_to(q) / 0.5)))
		for k in m + 1:
			if float(lane_dist.call(p.lerp(q, float(k) / m))) < half_w - 0.06:
				return say("lane")
	if float(lane_dist.call(c)) < half_w:
		return say("lane")
	for ko in keep_out:
		if Plots._overlap(small, ko):
			return say("piazza")
	for o in others:
		if Plots._overlap(small, o):
			return say("plot")
	if not piazza_front:
		var mid: Vector2 = ((poly[0] as Vector2) + (poly[1] as Vector2)) * 0.5
		if float(lane_dist.call(mid)) > half_w + float(cfg.front_reach):
			return say("door")
	return ""


## ---- making shapes

## A plot like `base` with this outline (its front is poly[0] -> poly[1]): the measures the planner keeps
## with a plot are worked out again, the looks (seed, tint, floors) are kept.
static func shape(base: Dictionary, poly: Array) -> Dictionary:
	var h: Dictionary = base.duplicate(true)
	for k in ["owner", "annexes", "of_pid", "bare", "local", "faces", "walls", "key", "yaw", "m"]:
		h.erase(k)
	var a: Vector2 = poly[0]
	var b: Vector2 = poly[1]
	var c := Plots._centre(poly)
	var dir := (b - a).normalized()
	var back := Vector2(-dir.y, dir.x)
	if back.dot(c - a) < 0.0:
		back = -back
	var r := 0.0
	var d := 0.0
	for q in poly:
		r = maxf(r, c.distance_to(q))
		d = maxf(d, ((q as Vector2) - a).dot(back))
	h["a"] = a
	h["b"] = b
	h["dir"] = dir
	h["back"] = back
	h["w"] = a.distance_to(b)
	h["d"] = d
	h["c"] = c
	h["r"] = r
	h["poly"] = poly.duplicate()
	if poly.size() == 4:
		h["na"] = ((poly[3] as Vector2) - a).normalized()
		h["nb"] = ((poly[2] as Vector2) - b).normalized()
	h["m"] = (a + b) * 0.5
	h["hand"] = true
	return h


## The outline of `h` with corner `i` moved to `to`.
static func moved(h: Dictionary, i: int, to: Vector2) -> Array:
	var poly: Array = (h.poly as Array).duplicate()
	poly[i] = to
	return poly


## Do two four-cornered plots stand side by side with a shared wall? `p` ends where `q` begins along the
## front, and q's wall runs along p's (their backs may step: one plot deeper than the other, G2).
static func side_by_side(p: Array, q: Array) -> bool:
	ready()
	var J := float(cfg.join_m)
	if (p[1] as Vector2).distance_to(q[0]) > J:
		return false
	var wall: Vector2 = ((p[2] as Vector2) - (p[1] as Vector2)).normalized()
	var off: Vector2 = (q[3] as Vector2) - (p[1] as Vector2)
	return absf(wall.cross(off)) <= J and wall.dot(off) > 0.0


## These four-cornered plots in rows, longest first: in a row, each one's right wall is the next one's left wall, from end to end. A row that
## closes round a loop begins with the first plot given. A8 (v1.345): before, a row was put in order along the front of its first house, which
## goes wrong once it has turned a quarter circle.
static func rows(plots: Array) -> Array:
	ready()
	var next := {}
	var has_left := {}
	for i in plots.size():
		for j in plots.size():
			if i == j or has_left.has(j) or (plots[i].poly[1] as Vector2).distance_to(plots[j].poly[0]) > float(cfg.join_m):
				continue
			if side_by_side(plots[i].poly, plots[j].poly):
				next[i] = j
				has_left[j] = true
				break
	var out := []
	var done := {}
	for ring in [false, true]:                                # the rows with a beginning, then those that close
		for i in plots.size():
			if done.has(i) or (has_left.has(i) and not ring):
				continue
			var row := []
			var k: int = i
			while k >= 0 and not done.has(k):
				done[k] = true
				row.append(plots[k])
				k = int(next.get(k, -1))
			out.append({"row": row, "n": out.size()})
	out.sort_custom(func(a, b): return a.row.size() > b.row.size() or (a.row.size() == b.row.size() and a.n < b.n))
	return out.map(func(r): return r.row)


## Can these plots be merged into one? {"why": "" or the reason, "poly": the joined outline, "order": the
## plots from one end of the run to the other}. They must be four-cornered and stand side by side with
## shared walls; the joined plot must keep the limits.
static func merge_plan(plots: Array) -> Dictionary:
	ready()
	if plots.size() < 2:
		return {"why": say("merge_one")}
	for h in plots:
		if (h.poly as Array).size() != 4:
			return {"why": say("merge_shape")}
	var row := rows(plots)
	if row.size() > 1:
		return {"why": say("merge_apart")}
	var list: Array = row[0]
	var poly := [list[0].poly[0], list[-1].poly[1], list[-1].poly[2], list[0].poly[3]]
	var why := limits_why(poly)
	return {"why": why, "poly": poly, "order": list}


## ---- cutting a run again (plan G2)

static func _along(line: Array, s: float) -> Array:      # [point, direction] at `s` metres along a line of points
	var run := 0.0
	for i in line.size() - 1:
		var p: Vector2 = line[i]
		var q: Vector2 = line[i + 1]
		var l := p.distance_to(q)
		if s <= run + l or i == line.size() - 2:
			return [p.lerp(q, clampf((s - run) / maxf(l, 0.0001), 0.0, 1.0)), (q - p).normalized()]
		run += l
	return [line[0], Vector2.RIGHT]


static func _length(line: Array) -> float:
	var run := 0.0
	for i in line.size() - 1:
		run += (line[i] as Vector2).distance_to(line[i + 1])
	return run


## Where a ray from `from` along `way` first meets a line of points; null if it never does.
static func _ray_hit(from: Vector2, way: Vector2, line: Array):
	var best = null
	var best_t := INF
	for i in line.size() - 1:
		var p: Vector2 = line[i]
		var e: Vector2 = (line[i + 1] as Vector2) - p
		var den := way.cross(e)
		if absf(den) < 0.00001:
			continue
		var t := (p - from).cross(e) / den
		var u := (p - from).cross(way) / den
		if t > 0.05 and u >= -0.002 and u <= 1.002 and t < best_t:
			best_t = t
			best = from + way * t
	return best


static func _front_in_lane(a: Vector2, b: Vector2, lane_dist: Callable, half_w: float) -> bool:
	var m := maxi(2, int(ceil(a.distance_to(b) / 0.5)))
	for i in range(1, m):
		if float(lane_dist.call(a.lerp(b, float(i) / m))) < half_w - 0.02:
			return true
	return false


## Cut the land of a run of side-by-side plots again into `n` plots of even width (plan G2).
## {"why": "" or the reason, "polys": the new outlines from one end to the other, "order": the old plots in
## that order, "each": the new width}. The front is divided evenly along its length; each new shared wall
## runs square to the front, the way the planner's own strips are cut, and where that would make a bad
## shape (a slanted end wall close by) the back is divided in the same proportion instead. The four outer
## corners of the run stay where they are. With `lane_dist` and `half_w` given, new front corners on the
## outside of a lane's bend step back a little so no front reaches into the lane.
static func recut_plan(plots: Array, n: int, lane_dist := Callable(), half_w := 0.0) -> Dictionary:
	ready()
	var m := merge_plan(plots)
	if not m.has("order"):
		return {"why": str(m.why)}
	var order: Array = m.order
	if n < 1:
		return {"why": say("merge_one")}
	var front := [order[0].poly[0]]
	var backs := [order[0].poly[3]]
	for h in order:
		front.append(h.poly[1])
		if (backs[-1] as Vector2).distance_to(h.poly[3]) > 0.01:
			backs.append(h.poly[3])                           # the back steps here: one plot is deeper
		backs.append(h.poly[2])
	var total := _length(front)
	var each := total / float(n)
	if each > float(cfg.width_max) + 0.005:
		return {"why": say("fewer_wide", _num(each), {"lim": _num(float(cfg.width_max))}), "order": order}
	if each < float(cfg.width_min) - 0.005:
		return {"why": say("more_narrow", _num(each), {"lim": _num(float(cfg.width_min))}), "order": order}
	var inward: Vector2 = (backs[0] as Vector2) - (front[0] as Vector2)
	var why := ""
	for mode in 2:
		var gs := [backs[0]]
		var fs := [front[0]]
		var missed := false
		for k in range(1, n):
			var at := _along(front, each * k)
			fs.append(at[0])
			if mode == 0:
				var t: Vector2 = at[1]
				var sq := Vector2(-t.y, t.x)
				if sq.dot(inward) < 0.0:
					sq = -sq
				var hit = _ray_hit(at[0], sq, backs)
				if hit == null:
					missed = true
					break
				gs.append(hit)
			else:
				gs.append(_along(backs, _length(backs) * float(k) / float(n))[0])
		if missed:
			why = say("dent")
			continue
		fs.append(front[-1])
		gs.append(backs[-1])
		# on the outside of a bend a straight front between two new corners would reach into the lane:
		# the corners between step back along their walls, a little at a time, until the fronts are clear
		if lane_dist.is_valid():
			for k in range(1, n):
				var way: Vector2 = ((gs[k] as Vector2) - (fs[k] as Vector2)).normalized()
				var pulled := 0.0
				while pulled < float(cfg.get("front_pull_max", 1.5)) and (_front_in_lane(fs[k - 1], fs[k], lane_dist, half_w) or _front_in_lane(fs[k], fs[k + 1], lane_dist, half_w)):
					fs[k] = (fs[k] as Vector2) + way * 0.05
					pulled += 0.05
		var polys := []
		why = ""
		for k in n:
			var poly := [fs[k], fs[k + 1], gs[k + 1], gs[k]]
			why = limits_why(poly)
			if why != "":
				break
			polys.append(poly)
		if why == "":
			return {"why": "", "polys": polys, "order": order, "each": each}
	return {"why": why, "order": order}


## ---- changes (each keeps an undo step first)

static func snapshot() -> void:
	undo.append({"hand": hand.duplicate(true), "bare": bare.duplicate(true), "next": next})
	while undo.size() > int(cfg.undo_max):
		undo.pop_front()


## Step back one change. False when there is nothing to undo.
static func undo_step() -> bool:
	if undo.is_empty():
		return false
	var s: Dictionary = undo.pop_back()
	hand = s.hand
	bare = s.bare
	picked = []
	picked_bare = ""
	return true


static func _new_id(kind: String) -> String:
	var id := "%s:%d" % [kind, next]
	next += 1
	return id


## Keep a hand-made shape for plot `h` (a suggested plot, or a hand-made one changed again). Returns its id.
static func keep_shape(h: Dictionary, poly: Array) -> String:
	var p := shape(h, poly)
	var id := str(h.pid) if bool(h.get("hand", false)) and h.has("pid") else _new_id("hand")
	p["pid"] = id
	hand[id] = p
	return id


## Join these plots (in the order merge_plan gave) into one hand-made plot with this outline. Returns its id.
static func keep_merged(order: Array, poly: Array) -> String:
	for h in order:
		if bool(h.get("hand", false)) and h.has("pid"):
			hand.erase(str(h.pid))
	var base: Dictionary = (order[0] as Dictionary).duplicate(true)
	base.erase("pid")
	base.erase("hand")
	var p := shape(base, poly)
	p["kind"] = "strip"
	var id := _new_id("hand")
	p["pid"] = id
	hand[id] = p
	return id


## Put these outlines in place of the plots of a run (in the order recut_plan gave). Returns the new ids.
## Each new plot takes its looks from the old plot that stood nearest its place in the run.
static func keep_recut(order: Array, polys: Array) -> Array:
	for h in order:
		if bool(h.get("hand", false)) and h.has("pid"):
			hand.erase(str(h.pid))
	var ids := []
	for k in polys.size():
		var from := clampi(int(floor((float(k) + 0.5) * float(order.size()) / float(polys.size()))), 0, order.size() - 1)
		var base: Dictionary = (order[from] as Dictionary).duplicate(true)
		base.erase("pid")
		base.erase("hand")
		var p := shape(base, polys[k])
		p["kind"] = "strip"
		if p.has("seed"):
			p["seed"] = (int(p.seed) + k * 7919) % 100000
		var id := _new_id("hand")
		p["pid"] = id
		hand[id] = p
		ids.append(id)
	return ids


## Leave these plots' ground bare. Returns how many.
static func keep_bare(plots: Array) -> int:
	for h in plots:
		if bool(h.get("hand", false)) and h.has("pid"):
			hand.erase(str(h.pid))
		var p: Dictionary = (h as Dictionary).duplicate(true)
		for k in ["owner", "annexes", "of_pid", "hand"]:
			p.erase(k)
		var id := _new_id("bare")
		p["pid"] = id
		p["bare"] = true
		bare[id] = p
	return plots.size()


## The bare piece this spot lies in ("" = none).
static func bare_at(at: Vector2) -> String:
	for id in bare:
		if Plots._inside(bare[id].poly, at):
			return str(id)
	return ""


## Let the planner suggest plots on a bare piece again.
static func give_back(id: String) -> bool:
	if not bare.has(id):
		return false
	bare.erase(id)
	return true


## Hand-made plots that a lane now cuts are given back to the planner. Returns how many.
static func drop_cut(lane_dist: Callable, half_w: float) -> int:
	var n := 0
	for id in hand.keys():
		var poly: Array = hand[id].poly
		var c := Plots._centre(poly)
		var cut := float(lane_dist.call(c)) < half_w
		for e in poly.size():
			var p: Vector2 = (poly[e] as Vector2) + (c - poly[e]).normalized() * 0.3
			var q: Vector2 = (poly[(e + 1) % poly.size()] as Vector2) + (c - poly[(e + 1) % poly.size()]).normalized() * 0.3
			var m := maxi(2, int(ceil(p.distance_to(q) / 0.5)))
			for k in m + 1:
				if float(lane_dist.call(p.lerp(q, float(k) / m))) < half_w - 0.06:
					cut = true
		if cut:
			hand.erase(id)
			picked.erase(id)
			n += 1
	return n


## ---- picking

static func toggle_pick(id: String) -> void:
	picked_bare = ""
	if id in picked:
		picked.erase(id)
	else:
		picked.append(id)


static func clear_pick() -> bool:
	var had := not picked.is_empty() or picked_bare != ""
	picked = []
	picked_bare = ""
	return had


## ---- the save

static func to_save() -> Dictionary:
	return {"hand": hand, "bare": bare, "next": next}


static func from_save(d: Dictionary) -> void:
	reset()
	hand = d.get("hand", {})
	bare = d.get("bare", {})
	next = int(d.get("next", 1))
