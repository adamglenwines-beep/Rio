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
	var add := func(at: Vector2, role: String, text: String, stuck: bool) -> void:
		var k := str(at.snapped(Vector2(0.5, 0.5)))
		if not by.has(k):
			by[k] = {"at": at, "lines": [], "stuck": false, "roles": []}
			order.append(k)
		var m: Dictionary = by[k]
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
		add.call(w.at, "stuck", text, true)
	for q in F.get("queue", []):
		if int(q.n) > 0 and not told.has(str((q.at as Vector2).snapped(Vector2(0.5, 0.5)))):
			add.call(q.at, "stuck", _say("queue", int(q.n)), true)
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
		add.call(s.at, "holder", _say("stall_sold", int(s.get("sold", 0)), {"left": left}) if int(s.get("sold", 0)) > 0 else _say("stall", int(s.stock)), false)
	for s in F.get("stores", []):
		if int(s.n) > 0:
			add.call(s.at, "holder", _say("store", int(s.n)), false)
	for d in F.get("doors", []):
		if int(d.get("sold", 0)) > 0:
			add.call(d.at, "holder", _say("door", int(d.sold)), false)
	var pool: Dictionary = F.get("pool", {})
	if not pool.is_empty() and int(pool.n) > 0:
		add.call(pool.at, "holder", _say("pool", int(pool.n)), false)
	for s in F.get("sites", []):
		if int(s.n) > 0:
			add.call(s.at, "site", _say("site", int(s.n)), false)
	var lines := []
	for h in F.get("hauls", []):
		if int(h.n) > 0 and (h.path as PackedVector2Array).size() >= 2:
			lines.append({"path": h.path, "n": int(h.n), "sea": bool(h.get("sea", false))})
	var out := []
	for k in order:                                           # neighbours that say the same become one mark, so they do not pile up
		var m: Dictionary = by[k]
		m.erase("n_stuck")
		m["count"] = 1
		var joined := false
		for o in out:
			if o.lines == m.lines and o.stuck == m.stuck and (o.first as Vector2).distance_to(m.at) <= float(cfg.merge_m):
				o.at = ((o.at as Vector2) * float(o.count) + (m.at as Vector2)) / float(int(o.count) + 1)
				o.count = int(o.count) + 1
				for r in m.roles:
					if not (r in o.roles):
						o.roles.append(r)
				joined = true
				break
		if not joined:
			m["first"] = m.at
			out.append(m)
	for o in out:
		o.erase("first")
		if int(o.count) > 1:
			o["head"] = str(cfg.words.many).replace("{k}", str(int(o.count)))
	return {"marks": out, "lines": lines}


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
				by[k] = {"a": a, "b": b, "n": 0, "k": 0, "sea": sea}
				order.append(k)
			by[k].n = int(by[k].n) + int(ln.n)
			by[k].k = int(by[k].k) + 1
	var out := []
	for k in order:
		out.append(by[k])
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
			"mid": (a + b) * 0.5 + left * off, "dir": d, "w": w, "off": off, "sea": bool(f.sea), "a": a, "b": b})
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


## Arrow heads along every line, each at least track.json arrow_every apart from another head going the
## same way, so joined lines show one row of heads. Returns [{at, dir, w, off, sea}] (at = the way's own
## middle; draw it moved `off` to the left).
static func heads(lines: Array, rib: Array) -> Array:
	ready()
	var every := float(cfg.arrow_every)
	var wide := {}
	for r in rib:
		wide[str((r.a as Vector2).snapped(Vector2(0.25, 0.25))) + ">" + str((r.b as Vector2).snapped(Vector2(0.25, 0.25))) + str(r.sea)] = r
	var out := []
	for ln in lines:
		var path: PackedVector2Array = ln.path
		var sea := bool(ln.get("sea", false))
		var length := 0.0
		for i in path.size() - 1:
			length += path[i].distance_to(path[i + 1])
		if length < 0.5:
			continue
		var marks := []
		var t := minf(every * 0.5, length * 0.6)
		while t < length - 0.5:
			marks.append(t)
			t += every
		if marks.is_empty():
			marks.append(length * 0.6)
		var run := 0.0
		var mi := 0
		for i in path.size() - 1:
			var seg := path[i].distance_to(path[i + 1])
			while mi < marks.size() and seg > 0.01 and run + seg >= float(marks[mi]):
				var at := path[i].lerp(path[i + 1], (float(marks[mi]) - run) / seg)
				var d := (path[i + 1] - path[i]).normalized()
				var r = wide.get(str(path[i].snapped(Vector2(0.25, 0.25))) + ">" + str(path[i + 1].snapped(Vector2(0.25, 0.25))) + str(sea))
				var w: float = r.w if r != null else width_of(int(ln.n))
				var close := false
				for o in out:
					close = close or ((o.at as Vector2).distance_to(at) < every * 0.6 and (o.dir as Vector2).dot(d) > 0.7)
				if not close:
					out.append({"at": at, "dir": d, "w": w, "off": float(cfg.width.gap) * 0.5 + w * 0.5, "sea": sea})
				mi += 1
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
