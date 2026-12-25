class_name Track
extends RefCounted
## Plan T3 (v1.203): track a good on the map. Rules only: which good is tracked, and from a town's plain
## facts, the marks to stand over places and the lines for loads on the move. Numbers and words in
## data/track.json. track_view.gd draws what this returns; plot_field.track_facts gathers the facts
## from what the day's rules already worked out.

static var cfg := {}
static var good := ""                  # the key being tracked ("" = none), as the Production screen names goods
static var version := 0                # goes up on every change, so drawing code can follow it
static var off := false                # --notrack


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/track.json"))


static func on() -> bool:
	ready()
	return bool(cfg.on) and not off


static func can(key: String) -> bool:
	return on() and key != "" and not (key in cfg.no_track)


## Switch tracking of this good on, or off if it is the one tracked. Returns the good now tracked.
static func toggle(key: String) -> String:
	if not can(key):
		return good
	good = "" if good == key else key
	version += 1
	return good


## RC5: does what is shown on the map take in this good? "food" (the generic food picture) shows every food at once.
static func shows(key: String) -> bool:
	return key != "" and (good == key or (good == "food" and Records.is_food(key)))


## RC5: the goods shown now: one, or every food.
static func shown() -> Array:
	if good != "food":
		return [good] if good != "" else []
	Trades.ready()
	return Trades.cfg.goods.keys().filter(func(g): return Records.is_food(str(g)))


## RC5: several goods' marks as one set: one mark a place, its number the sum; red if any of them is.
static func together(results: Array) -> Dictionary:
	var by := {}
	var out := {"marks": [], "lines": []}
	for R in results:
		out.lines.append_array(R.res.lines)
		for m in R.res.marks:
			var k := str((m.at as Vector2).snapped(Vector2.ONE))
			var said: Array = (m.lines as Array).map(func(t): return "%s: %s" % [str(R.name).capitalize(), str(t)])
			if not by.has(k):
				by[k] = (m as Dictionary).duplicate()
				by[k].lines = said
				by[k]["places"] = [{"at": m.at, "lines": said}]
				out.marks.append(by[k])
				continue
			var o: Dictionary = by[k]
			o.n = int(o.n) + int(m.n)
			o.red = bool(o.red) or bool(m.red)
			o.stuck = bool(o.stuck) or bool(m.stuck)
			(o.lines as Array).append_array(said)
			for r in m.roles:
				if not (r in o.roles):
					o.roles.append(r)
	return out


static func stop() -> bool:
	if good == "":
		return false
	good = ""
	version += 1
	return true


## The picture's name (in data/icons.json) for a good.
static func icon_of(key: String) -> String:
	ready()
	return str(cfg.icons.get(key, key))


static func _say(what: String, n: int, more := {}) -> String:
	var t := str(cfg.words[what]).replace("{n}", str(n))
	for k in more:
		t = t.replace("{" + str(k) + "}", str(more[k]))
	return t


## The marks and lines for one town. F (all optional):
##  makers [{at, made}], users [{at, used}], stalls [{at, stock, sold}], stores [{at, n}], doors [{at, sold}],
##  pool {at, n} (a stored good's heap), sites [{at, n}], queue [{at, n}] (lying at a maker's house),
##  idle [{at, reason, n, words, soft}], reasons {reason: short words},
##  hauls [{path: PackedVector2Array, n, sea}].
## Returns {"marks": [{at, lines: [String], count, head? ("3 side by side, each:"), stuck: bool, roles: [maker/user/holder/site/stuck]}], "lines": [{path, n, sea}]}. One mark a
## place: what happens at one spot is listed together, the stuck lines first.
static func marks(F: Dictionary) -> Dictionary:
	ready()
	var by := {}
	var order := []
	var add := func(at: Vector2, role: String, text: String, stuck: bool, n := 0) -> void:
		var k := str(at.snapped(Vector2(0.5, 0.5)))
		if not by.has(k):
			by[k] = {"at": at, "lines": [], "stuck": false, "roles": [], "n": 0, "counted": {}}
			order.append(k)
		var m: Dictionary = by[k]
		if not (m.counted as Dictionary).has(role + ":" + text):     # L1b: the goods there now, each fact counted once
			m.counted[role + ":" + text] = true
			m.n = int(m.n) + maxi(n, 0)
		if not (role in m.roles):
			m.roles.append(role)
		if text in m.lines:
			return
		if stuck:
			var first := 0
			while first < m.lines.size() and first < int(m.get("n_stuck", 0)):
				first += 1
			m.lines.insert(first, text)
			m["n_stuck"] = int(m.get("n_stuck", 0)) + 1
			m.stuck = true
		else:
			m.lines.append(text)
	var told := {}                                            # places whose waiting goods an idle line already tells
	var queued := {}
	for q in F.get("queue", []):
		if int(q.n) > 0:
			queued[str((q.at as Vector2).snapped(Vector2(0.5, 0.5)))] = true
	for w in F.get("idle", []):
		if not w.has("at"):
			continue
		if str(w.reason) in cfg.left_reasons and int(w.get("n", 0)) <= 0 and queued.has(str((w.at as Vector2).snapped(Vector2(0.5, 0.5)))):
			continue                                          # the queue's line says it with the amount
		var reason := str(F.get("reasons", {}).get(str(w.reason), str(w.reason)))
		var text := reason
		if str(w.reason) in cfg.left_reasons and int(w.get("n", 0)) > 0:
			text = _say("left", int(w.n), {"reason": reason})
			told[str((w.at as Vector2).snapped(Vector2(0.5, 0.5)))] = true
		add.call(w.at, "stuck", text, true, int(w.get("n", 0)) if str(w.reason) in cfg.left_reasons else 0)
	for q in F.get("queue", []):
		if int(q.n) > 0 and not told.has(str((q.at as Vector2).snapped(Vector2(0.5, 0.5)))):
			add.call(q.at, "stuck", _say("queue", int(q.n)), true, int(q.n))
	for m in F.get("makers", []):
		if int(m.get("made", 0)) > 0:
			add.call(m.at, "maker", _say("maker", int(m.made)), false)
	for u in F.get("users", []):
		if int(u.get("used", 0)) > 0:
			add.call(u.at, "user", _say("user", int(u.used)), false)
	for s in F.get("stalls", []):
		var left := int(s.stock) - int(s.get("sold", 0))
		if int(s.stock) <= 0:
			continue
		add.call(s.at, "holder", _say("stall_sold", int(s.get("sold", 0)), {"left": left}) if int(s.get("sold", 0)) > 0 else _say("stall", int(s.stock)), false, left)
	for s in F.get("stores", []):
		if int(s.n) > 0:
			add.call(s.at, "holder", _say("store", int(s.n)), false, int(s.n))
	for d in F.get("doors", []):
		if int(d.get("sold", 0)) > 0:
			add.call(d.at, "holder", _say("door", int(d.sold)), false)
	var pool: Dictionary = F.get("pool", {})
	if not pool.is_empty() and int(pool.n) > 0:
		add.call(pool.at, "holder", _say("pool", int(pool.n)), false, int(pool.n))
	for s in F.get("sites", []):
		if int(s.n) > 0:
			add.call(s.at, "site", _say("site", int(s.n)), false, int(s.n))
	var lines := []
	for h in F.get("hauls", []):
		if int(h.n) > 0 and (h.path as PackedVector2Array).size() >= 2:
			lines.append({"path": h.path, "n": int(h.n), "sea": bool(h.get("sea", false)), "kind": str(h.get("kind", ""))})
	var out := []
	for k in order:                                           # L1b: neighbours of one kind share one picture, their numbers added up
		var m: Dictionary = by[k]
		m.erase("n_stuck")
		m.erase("counted")
		m["count"] = 1
		m["places"] = [{"at": m.at, "lines": (m.lines as Array).duplicate()}]
		var joined := false
		for o in out:
			if o.stuck == m.stuck and _kind_of(o.roles) == _kind_of(m.roles) and (o.first as Vector2).distance_to(m.at) <= float(cfg.merge_m):
				o.at = ((o.at as Vector2) * float(o.count) + (m.at as Vector2)) / float(int(o.count) + 1)
				o.count = int(o.count) + 1
				o.n = int(o.n) + int(m.n)
				(o.places as Array).append(m.places[0])
				for r in m.roles:
					if not (r in o.roles):
						o.roles.append(r)
				for t in m.lines:
					if not (t in o.lines):
						o.lines.append(t)
				joined = true
				break
		if not joined:
			m["first"] = m.at
			out.append(m)
	for o in out:
		o.erase("first")
		o["red"] = bool(o.stuck)                              # a red number means something is wrong; a plain 0 is normal
		if int(o.count) > 1:
			o["head"] = str(cfg.words.many).replace("{k}", str(int(o.count)))
	return {"marks": out, "lines": lines}


## Which marks may share a picture: a maker with makers, a holder with holders, and so on.
static func _kind_of(roles: Array) -> String:
	for r in ["stuck", "holder", "site", "maker", "user"]:
		if r in roles:
			return r
	return ""


## L1b: the words for the places within `near` metres of a spot, for a building's card (the marks show only a
## number). Returns the lines, the stuck ones first.
static func words_at(res: Dictionary, at: Vector2, near := 1.5) -> Array:
	var out := []
	for m in res.get("marks", []):
		for p in m.get("places", [{"at": m.at, "lines": m.lines}]):
			if (p.at as Vector2).distance_to(at) <= near:
				for t in p.lines:
					if not (t in out):
						out.append(t)
	return out


## How many marks of each role, and how many are stuck (for tests and the report).
static func tally(res: Dictionary) -> Dictionary:
	var t := {"marks": 0, "lines": (res.lines as Array).size(), "stuck": 0, "maker": 0, "holder": 0, "site": 0, "user": 0}
	for m in res.marks:                                       # a joined mark counts as the places it stands for
		var k := int(m.get("count", 1))
		t.marks += k
		if bool(m.stuck):
			t.stuck += k
		for r in m.roles:
			if str(r) != "stuck" and t.has(str(r)):
				t[str(r)] += k
	return t


## Live goods L1: the lines for loads on the move, joined where they share a way. Lines that run along
## the same stretch in the same direction become one flow, thicker for the goods it carries (like streams
## into a river); lines going opposite ways on one stretch stay two flows. Returns
## [{a, b (Vector2 ends), n (goods along it), k (how many lines), sea}], one a directed stretch.
static func flows(lines: Array) -> Array:
	var by := {}
	var order := []
	for ln in lines:
		var path: PackedVector2Array = ln.path
		var sea := bool(ln.get("sea", false))
		for i in path.size() - 1:
			var a := path[i]
			var b := path[i + 1]
			if a.distance_to(b) < 0.05:
				continue
			var k := "%s>%s>%s" % [str(a.snapped(Vector2(0.25, 0.25))), str(b.snapped(Vector2(0.25, 0.25))), "s" if sea else "l"]
			if not by.has(k):
				by[k] = {"a": a, "b": b, "n": 0, "k": 0, "sea": sea, "ew": 0.0}
				order.append(k)
			by[k].n = int(by[k].n) + int(ln.n)
			by[k].k = int(by[k].k) + 1
			by[k].ew = float(by[k].ew) + float(ln.get("effort", 0.0)) * float(maxi(int(ln.n), 1))
	var out := []
	for k in order:
		var f: Dictionary = by[k]
		f["effort"] = float(f.ew) / float(maxi(int(f.n), 1))     # a joined stretch: the average of its trips, by how much each carries
		f.erase("ew")
		f["pace"] = pace_of(float(f.effort), bool(f.sea))
		out.append(f)
	return out


## How wide a flow is drawn, in metres, from the goods it carries (track.json: width).
static func width_of(n: int) -> float:
	ready()
	var W: Dictionary = cfg.width
	return clampf(float(W.min) + float(W.per) * sqrt(float(maxi(n, 0))), float(W.min), float(W.max))


## The ribbons to draw: each flow moved to the left of its own direction of travel, so two ways on one
## lane sit side by side, and its corners mitred against the flow it comes from and the one it goes into,
## so bends and junctions stay joined. Returns [{p0, p1, p2, p3 (the four corners: start left/right... as
## a quad: start inner, start outer, end outer, end inner), mid, dir, w, off, sea}].
static func ribbons(fl: Array) -> Array:
	ready()
	var gap := float(cfg.width.gap)
	var into := {}                                            # snapped point -> flows ending there
	var from := {}                                            # snapped point -> flows starting there
	for i in fl.size():
		var ka := str((fl[i].a as Vector2).snapped(Vector2(0.25, 0.25)))
		var kb := str((fl[i].b as Vector2).snapped(Vector2(0.25, 0.25)))
		(from.get_or_add(ka + str(fl[i].sea), []) as Array).append(i)
		(into.get_or_add(kb + str(fl[i].sea), []) as Array).append(i)
	var out := []
	for i in fl.size():
		var f: Dictionary = fl[i]
		var a: Vector2 = f.a
		var b: Vector2 = f.b
		var d := (b - a).normalized()
		var left := Vector2(d.y, -d.x)
		var w := width_of(int(f.n))
		var off := gap * 0.5 + w * 0.5
		var la := _side(left, d, fl, into.get(str(a.snapped(Vector2(0.25, 0.25))) + str(f.sea), []), true)
		var lb := _side(left, d, fl, from.get(str(b.snapped(Vector2(0.25, 0.25))) + str(f.sea), []), false)
		var inner := gap * 0.5
		out.append({"p0": a + la * inner, "p1": a + la * (inner + w), "p2": b + lb * (inner + w), "p3": b + lb * inner,
			"mid": (a + b) * 0.5 + left * off, "dir": d, "w": w, "off": off, "sea": bool(f.sea), "a": a, "b": b,
			"pace": str(f.get("pace", "quick")), "n": int(f.n), "k": int(f.k)})
	return out


## The mitred side at one end of a flow: the flow straightest on from it, coming in (before) or going on
## (after), shares the corner. A sharp turn or a dead end keeps the plain side.
static func _side(left: Vector2, d: Vector2, fl: Array, near: Array, before: bool) -> Vector2:
	var best := -0.2
	var other := Vector2.ZERO
	for j in near:
		var e := ((fl[j].b as Vector2) - (fl[j].a as Vector2)).normalized()
		if e.dot(-d) > 0.98:
			continue                                          # the way back, not a bend
		if e.dot(d) > best:
			best = e.dot(d)
			other = e
	if other == Vector2.ZERO:
		return left
	var ol := Vector2(other.y, -other.x)
	var m := (left + ol).normalized()
	var c := m.dot(left)
	return m / maxf(c, 0.5)                                   # the miter, at most twice as far out on a sharp bend


## Live goods L1: the small chevrons along each drawn stretch, every track.json chevron_every metres, on
## the stretch's own middle line (moved to the left of its way), pointing the way the goods go. Returns
## [{at (already moved aside), dir, w, sea, pace}].
static func chevrons(rib: Array) -> Array:
	ready()
	var every := float(cfg.chevron_every)
	var out := []
	for r in rib:
		var a: Vector2 = r.a
		var b: Vector2 = r.b
		var length := a.distance_to(b)
		if length < every * 0.5:
			continue
		var d: Vector2 = r.dir
		var left := Vector2(d.y, -d.x)
		var steps := int(floor(length / every))
		var start := (length - float(steps - 1) * every) * 0.5 if steps > 0 else length * 0.5
		for i in maxi(steps, 1):
			var t := start + float(i) * every
			out.append({"at": a + d * t + left * float(r.off), "dir": d, "w": float(r.w), "sea": bool(r.sea), "pace": str(r.pace)})
	return out


## Live goods L1: one large arrowhead at the end of every line, where the goods arrive; lines that end at
## the same place coming the same way share one. Returns [{at (the tip, on the way's middle), dir, w, sea, pace}];
## draw it moved `off` to the left like its ribbon.
static func heads(lines: Array, rib: Array) -> Array:
	ready()
	var wide := {}
	for r in rib:
		wide[_seg_key(r.a, r.b, bool(r.sea))] = r
	var out := []
	for ln in lines:
		var path: PackedVector2Array = ln.path
		var sea := bool(ln.get("sea", false))
		var i := path.size() - 1
		while i > 0 and path[i].distance_to(path[i - 1]) < 0.05:
			i -= 1
		if i <= 0:
			continue
		var d := (path[i] - path[i - 1]).normalized()
		var r = wide.get(_seg_key(path[i - 1], path[i], sea))
		var same := false
		for o in out:
			same = same or ((o.at as Vector2).distance_to(path[i]) < 0.5 and (o.dir as Vector2).dot(d) > 0.9)
		if same:
			continue
		var w: float = r.w if r != null else width_of(int(ln.n))
		out.append({"at": path[i], "dir": d, "w": w, "off": float(r.off) if r != null else float(cfg.width.gap) * 0.5 + w * 0.5,
			"sea": sea, "pace": str(r.pace) if r != null else pace_of(float(ln.get("effort", 0.0)), sea)})
	return out


static func _seg_key(a: Vector2, b: Vector2, sea: bool) -> String:
	return str(a.snapped(Vector2(0.25, 0.25))) + ">" + str(b.snapped(Vector2(0.25, 0.25))) + str(sea)


## Live goods L1: the effort of walking a way, one way: metres along it plus the climb (households.json
## effort.climb for every metre up or down). `ys` = the ground height at each point of the path.
static func effort_of(path: PackedVector2Array, ys: PackedFloat32Array) -> float:
	Households.ready()
	var climb := float(Households.cfg.effort.climb)
	var e := 0.0
	for i in path.size() - 1:
		e += path[i].distance_to(path[i + 1])
		if i + 1 < ys.size():
			e += absf(ys[i + 1] - ys[i]) * climb
	return e


## How quick a trip is, from its effort (track.json pace: under slow is quick, under very_slow is slow, else
## very slow). Ways by sea count as quick (boats are timed by their routes).
static func pace_of(effort: float, sea := false) -> String:
	ready()
	if sea:
		return "quick"
	if effort < float(cfg.pace.slow):
		return "quick"
	if effort <= float(cfg.pace.very_slow):
		return "slow"
	return "very_slow"


## The words on a building's card for one trip, such as "Fish to the store house: slow, a long walk with steps".
## climb = the share of the effort that is climbing.
static func trip_words(good_name: String, place: String, effort: float, climb_share: float, into := true) -> String:
	ready()
	var W: Dictionary = cfg.words
	var pace := pace_of(effort)
	var why := []
	if effort >= float(cfg.pace.slow):
		why.append(str(W.far))
	if climb_share >= float(cfg.pace.steps_share):
		why.append(str(W.steps))
	var t := str(W.trip_in if into else W.trip_out).replace("{good}", good_name).replace("{place}", place).replace("{pace}", str(W.pace[pace]))
	return t if why.is_empty() else t + ", " + " ".join(why)


## Live goods L1c (v1.229): round each bend of a way with a small curve, so the line has no sharp points, steps or
## overlaps. Each corner is cut at most `r` metres back along both of its stretches (never more than `share` of either,
## so the curve stays inside the lane) and filled with `steps` points of a gentle curve. The same corner always rounds
## the same way, so lines along one stretch still join.
static func round_corners(path: PackedVector2Array, r: float, steps := 4, share := 0.45) -> PackedVector2Array:
	if path.size() < 3:
		return path
	var out := PackedVector2Array([path[0]])
	for i in range(1, path.size() - 1):
		var a := path[i - 1]
		var v := path[i]
		var b := path[i + 1]
		var din := (v - a)
		var dout := (b - v)
		if din.length() < 0.01 or dout.length() < 0.01 or din.normalized().dot(dout.normalized()) > 0.985:
			out.append(v)
			continue
		var c := minf(r, minf(din.length() * share, dout.length() * share))
		var p0 := v - din.normalized() * c
		var p2 := v + dout.normalized() * c
		for k in steps + 1:
			var t := float(k) / float(steps)
			out.append(p0.lerp(v, t).lerp(v.lerp(p2, t), t))           # a quadratic curve from p0 round v to p2
	out.append(path[path.size() - 1])
	return out


## Live goods L1c: a short link from a door to the lane at either end is not drawn as its own stub; the line starts or
## ends where the way meets the lane. `most` = the longest link left out. Never shortens a way to nothing.
static func drop_door_links(path: PackedVector2Array, most: float) -> PackedVector2Array:
	var p := path
	if p.size() >= 4 and p[0].distance_to(p[1]) <= most:
		p = p.slice(1)
	if p.size() >= 4 and p[p.size() - 1].distance_to(p[p.size() - 2]) <= most:
		p = p.slice(0, p.size() - 1)
	return p


## Live goods L1c: cut a way `at` metres along it; returns the part before.
static func cut(path: PackedVector2Array, at: float) -> PackedVector2Array:
	var out := PackedVector2Array([path[0]])
	var run := 0.0
	for i in path.size() - 1:
		var seg := path[i].distance_to(path[i + 1])
		if run + seg >= at:
			out.append(path[i].lerp(path[i + 1], clampf((at - run) / maxf(seg, 0.0001), 0.0, 1.0)))
			return out
		out.append(path[i + 1])
		run += seg
	return out


static func length_of(path: PackedVector2Array) -> float:
	var n := 0.0
	for i in path.size() - 1:
		n += path[i].distance_to(path[i + 1])
	return n


## Live goods L1c: the chevrons evenly along each whole way, not restarted on each stretch: one every `every` metres,
## moved to the left of its way like its ribbon. Lines that share a stretch share its chevrons. Returns [{at, dir, w, sea, pace}].
static func chevrons_along(lines: Array, rib: Array, every: float) -> Array:
	var wide := {}
	for r in rib:
		wide[_seg_key(r.a, r.b, bool(r.sea))] = r
	var out := []
	var grid := {}
	for ln in lines:
		var path: PackedVector2Array = ln.path
		var sea := bool(ln.get("sea", false))
		var t := every * 0.5
		var run := 0.0
		for i in path.size() - 1:
			var seg := path[i].distance_to(path[i + 1])
			if seg < 0.001:
				continue
			var d := (path[i + 1] - path[i]) / seg
			var r = wide.get(_seg_key(path[i], path[i + 1], sea))
			while t <= run + seg:
				var at := path[i] + d * (t - run)
				if r != null:
					var c: Vector2 = at + Vector2(d.y, -d.x) * float(r.off)
					var gk := str(c.snapped(Vector2(every * 0.5, every * 0.5)))
					var near := false
					for o in grid.get(gk, []):
						near = near or ((o.at as Vector2).distance_to(c) < every * 0.45 and (o.dir as Vector2).dot(d) > 0.7)
					if not near:
						var ch := {"at": c, "dir": d, "w": float(r.w), "sea": sea, "pace": str(r.pace)}
						out.append(ch)
						(grid.get_or_add(gk, []) as Array).append(ch)
				t += every
			run += seg
	return out


## Live goods L1: from the town's store (or heap) to each workshop, what it used that day. `way` finds the
## path along the lanes from one point to another.
static func input_hauls(spot: Vector2, users: Array, way: Callable) -> Array:
	var out := []
	for u in users:
		if int(u.get("used", 0)) > 0:
			out.append({"path": way.call(spot, u.at), "n": int(u.used), "kind": "user"})
	return out
