extends RefCounted
## E3: how often do two boats pass through each other? Two whole days of a saved town are sailed without pictures (a day with the trading ship and one
## without), a tenth of a second of the slow speed at a time, and every moment is counted in which two hulls overlap: which kinds, where, how long, how deep.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/meetings.gd
## --meetlist: one line for each moment. --meetdump=<file>: every way and every moment as JSON (tools/run/meetings_map.py draws a map of them).
## --more: with three more route boats of other kinds, the other way round. --oldways: as before E3.
## It also says how often a boat's middle was over land, a pier, a quay or a breakwall (it never should be, off a beach or a ramp).
## --change: the same, but they set out in the middle of the day, so that all ways are laid out anew while boats are at sea (none may jump).
## --explore: with boats sent exploring (two of them at the same moment), some of them out over the night.
## --found: with a boat under way to found a town, from every town to the farthest other harbour. --meetstep=0.1: seconds from look to look.
## A moment = two boats overlap without a break by more than --meetdeep=0.05 metres. Boats that lie at their places all the time are not counted with each other.
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField


func run(m_) -> void:
	m = m_
	f = m.field
	for i in 8:
		await m.get_tree().process_frame
	f.set_process(false)
	f._draw_boats()
	f._moored_t = 1.0
	f._draw_moored(0.0)
	Coin.ready()
	TradePost.ready()
	Routes.ready()
	if "--found" in OS.get_cmdline_user_args():
		_found()
	if "--more" in OS.get_cmdline_user_args():
		_more()
	if "--explore" in OS.get_cmdline_user_args():
		Coin.purse = 9000
		for n in Island.isles:
			Chart.see(str(n.name))
		_sends = [[0.02, "gorgona"], [0.12, "palmaria"], [0.45, "gorgona"], [0.45, "giannutri"], [0.55, "palmaria"], [0.72, "gorgona"], [0.8, "giannutri"], [0.8, "palmaria"]]
	var step := float(QA.arg("meetstep", "0.1"))
	var deep := float(QA.arg("meetdeep", "0.05"))
	var length := float(Coin.cfg.rent.every_seconds)
	var ship_days := int(TradePost.cfg.ship.every_days)
	var all := []
	var tracks := {}
	var clock := Coin.clock
	for day in 2:
		for tid in Towns.ids():
			TradePost.of(Towns.book(tid)).days = ship_days - 1 if day == 0 else ship_days - 2
		var open := {}                                          # "a|b" -> the moment under way
		var n := int(ceil(length / step))
		for i in n:
			Coin.clock = minf(i * step, length - 0.01)
			GameClock._at = Coin.clock                             # (N34: the founding boats sail by the rules' clock)
			if Voyages.go(step if i > 0 else 0.0):
				Voyages.landed()
			if Chart.go(step if i > 0 else 0.0):
				Chart.news()
			if i == 0:                                         # LH1: who lay off the harbour comes in at first light
				LieOff.dawn(f)
				f.plan_routes()
			LieOff.look(f, Coin.clock)
			for e in _sends:
				if absf(i * step / length - float(e[0])) < step / length * 0.51 and not Chart.going(e[1]):
					Chart.seen.erase(e[1])
					print("Meetings: day %d, %s, a gozzo is sent to %s %s" % [day, _hour(i * step), e[1], f.explore(0, e[1], "gozzo")])
			if i == 0 and f.has_method("boat_ways"):
				var t0 := Time.get_ticks_usec()
				f.boat_ways().look(true)
				if f.boat_ways().plan != null:
					print("Meetings: the ways laid out in %.1f ms, %d tried, %.1f looks left" % [(Time.get_ticks_usec() - t0) / 1000.0, f.boat_ways().plan.looks, f.boat_ways().plan._least])
					for x in _left():
						print("Meetings:   ", x)
			var t1 := Time.get_ticks_usec()
			if f.has_method("boat_ways"):
				f.boat_ways().look()
			f._sail_boats()
			f._sail_route_boats()
			f._sail_outposts()
			f._sail_voyages()
			f._sail_trade_ships()
			if "--change" in OS.get_cmdline_user_args() and i in [int(n * 0.2), int(n * 0.7)]:   # in the middle of the day two founding boats set out; later they are there
				if i < n / 2:
					_found()
				else:
					Voyages.list.clear()
			_spent += Time.get_ticks_usec() - t1
			_frames += 1
			var bs := boats()
			if f.has_method("boat_ways") and f.boat_ways().plan != null:
				_same(bs, i * step / length)
			for b in bs:
				if i > 0 and _was.has(b.key) and (_was[b.key] as Vector2).distance_to(b.at) > 50.0 * step:
					print("Meetings: %s jumps %.1f m at %.3f of the day" % [b.key, (_was[b.key] as Vector2).distance_to(b.at), i * step / length])
				_was[b.key] = b.at
				var k: String = "%s day %d" % [b.key, day]
				if not tracks.has(k):
					tracks[k] = {"kind": b.kind, "what": b.what, "at": []}
				if i % maxi(1, int(round(0.5 / step))) == 0:
					tracks[k].at.append([snappedf(i * step, 0.1), snappedf(b.at.x, 0.1), snappedf(b.at.y, 0.1)])
			for b in bs:
				if not b.still and b.what != "boat at rest" and i % 2 == 0:
					var up := PlotField.height(b.at.x, b.at.y)
					if (up > -0.3 and not b.what == "fishing boat") or up > 0.3 or f.in_sea_block(b.at) or _decks().any(func(q): return Geometry2D.is_point_in_polygon(b.at, q)):
						_dry[b.key] = _dry.get(b.key, []) + ["%.3f of the day (%d, %d)" % [i * step / length, b.at.x, b.at.y]]
			var now := {}
			for a in bs.size():
				for b in range(a + 1, bs.size()):
					var p: Dictionary = bs[a]
					var q: Dictionary = bs[b]
					if (p.at as Vector2).distance_squared_to(q.at) > pow((p.ln + q.ln) * 0.5, 2.0) or (p.still and q.still):
						continue
					var d := depth(p.poly, q.poly)
					if d <= deep:
						continue
					var k: String = "%s|%s" % [p.key, q.key]
					now[k] = true
					if not open.has(k):
						open[k] = {"day": day, "a": p.key, "b": q.key, "what": _pair(p.what, q.what), "kinds": _pair(p.kind, q.kind), "from": i * step, "to": i * step, "deep": d, "at": (p.at + q.at) * 0.5, "states": "%s, %s" % [p.state, q.state]}
						all.append(open[k])
						if "--meetwhy" in OS.get_cmdline_user_args() and f.boat_ways().plan != null:   # where the two were laid out to be, beside where they are
							for r in [p, q]:
								for j in f.boat_ways().plan.boats.size():
									if f.boat_ways().plan.boats[j].key == r.key:
										var T2: Dictionary = f.boat_ways().plan._tracks[j]
										var jj := int(i * step / length * f.boat_ways().plan._n) % f.boat_ways().plan._n
										print("Meetings why: %s is at %s heading %s, laid out at %s heading %s" % [r.key, r.at, (r.poly[0] + r.poly[11]) * 0.5 - r.at, T2.at[jj], T2.dir[jj]])
					open[k].to = i * step
					if d > open[k].deep:
						open[k].deep = d
						open[k].at = (p.at + q.at) * 0.5
			for k in open.keys():
				if not now.has(k):
					open.erase(k)
			if i % 200 == 0:
				await m.get_tree().process_frame
	Coin.clock = clock
	for k in _dry:
		print("Meetings: over land or a deck: %s, %d looks, the first at %s" % [k, _dry[k].size(), _dry[k][0]])
	for k in _off:
		print("Meetings: %s sails %.1f m and %d degrees from what was laid out, %s" % [k, _off[k][0], _off[k][1], _off[k][2]])
	_tell(all, step, tracks)
	print("Meetings: moving every boat takes %.3f ms a frame" % (_spent / 1000.0 / _frames))
	if QA.arg("meetdump", "") != "":
		var fa := FileAccess.open(QA.arg("meetdump", ""), FileAccess.WRITE)
		var out := []
		for e in all:
			var c: Dictionary = e.duplicate()
			c.at = [e.at.x, e.at.y]
			out.append(c)
		var land := []                                           # where there is land, for the map: rows of squares of 3 metres
		var box := Rect2(tracks.values()[0].at[0][1], tracks.values()[0].at[0][2], 0, 0)
		for k in tracks:
			for q in tracks[k].at:
				box = box.expand(Vector2(q[1], q[2]))
		box = box.grow(60.0)
		for z in int(box.size.y / 3.0):
			var row := ""
			for x in int(box.size.x / 3.0):
				var q := box.position + Vector2(x + 0.5, z + 0.5) * 3.0
				row += "1" if PlotField.height(q.x, q.y) > 0.0 else "0"
			land.append(row)
		fa.store_string(JSON.stringify({"moments": out, "tracks": tracks, "land": land, "land_at": [box.position.x, box.position.y]}))
		fa.close()
	m.get_tree().quit()


func _tell(all: Array, step: float, tracks: Dictionary) -> void:
	var long := 0.0
	var by := {}
	var secs := 0.0
	var days := [0, 0]
	for e in all:
		var s: float = e.to - e.from + step
		long = maxf(long, s)
		secs += s
		days[e.day] += 1
		if not by.has(e.what):
			by[e.what] = [0, 0.0, 0.0]
		by[e.what][0] += 1
		by[e.what][1] = maxf(by[e.what][1], s)
		by[e.what][2] = maxf(by[e.what][2], e.deep)
		if "--meetlist" in OS.get_cmdline_user_args():
			print("Meetings: day %d, %s, %.1f s, %.1f m deep at (%d, %d): %s, %s (%s; %s)" % [e.day, _hour(e.from), s, e.deep, e.at.x, e.at.y, e.a, e.b, e.kinds, e.states])
	for k in by:
		print("Meetings: %s: %d moments, the longest %.1f s, the deepest %.1f m" % [k, by[k][0], by[k][1], by[k][2]])
	var what := {}
	for k in tracks:
		if k.ends_with("day 0"):
			what[tracks[k].what] = int(what.get(tracks[k].what, 0)) + 1
	print("Meetings: boats %s" % str(what))
	print("Meetings: a day with the trading ship %d, without %d, on the average %.1f a day; the longest %.1f s; all together %.1f s" % [days[0], days[1], (days[0] + days[1]) * 0.5, long, secs])


static func _hour(s: float) -> String:
	var h := Coin.hour(s / float(Coin.cfg.rent.every_seconds))
	return "%02d:%02d" % [int(h), int(fmod(h, 1.0) * 60.0)]


static func _pair(a: String, b: String) -> String:
	return "%s and %s" % ([a, b] if a < b else [b, a])


## Every boat to be seen now: {"key", "what", "kind", "at", "ln", "poly", "still", "state"}.
func boats() -> Array:
	var out := []
	for c in f.boats_node.get_children():
		if not c.is_queued_for_deletion():
			_put(out, c, str(c.get_meta("place", c.name)), "fishing boat", "tartana" if BigBoats.kind_of(c) == "tartana" else "gozzo", c.get_meta("home", Vector2.INF))
	for id in f._route_boats:
		for r in Routes.list:
			if int(r.id) == int(id):
				_put(out, f._route_boats[id], "route:%d" % id, "route boat", str(r.boat), Vector2.INF)
	for k in f._outpost_boats:
		for s in f.services:
			if str(s.at) == k:
				_put(out, f._outpost_boats[k], "outpost:%s" % k, "outpost boat", str(s.outpost.boat), Vector2.INF)
	for v in Voyages.list:
		if f._voyage_boats.has(str(int(v.id))):
			_put(out, f._voyage_boats[str(int(v.id))], "voyage:%d" % int(v.id), "founding boat", str(v.boat), Vector2.INF)
	for t in Chart.trips:
		if f._voyage_boats.has("x%d" % int(t.id)):
			_put(out, f._voyage_boats["x%d" % int(t.id)], "voyage:x%d" % int(t.id), "exploring boat", str(t.boat), Vector2.INF)
	for tid in f._trade_ships:
		_put(out, f._trade_ships[tid], "ship:%d" % tid, "trading ship", "leudo", Vector2.INF)
	if f.moored_node:
		for c in f.moored_node.get_children():
			if not c.is_queued_for_deletion() and c.has_meta("moored"):
				_put(out, c, str(c.get_meta("place", c.name)), "boat at rest", str(c.get_meta("moored").kind), Vector2(c.position.x, c.position.z))
	return out


func _put(out: Array, n, key: String, what: String, kind: String, home: Vector2) -> void:
	if n == null or not is_instance_valid(n):
		return
	var t: Transform3D = n.transform
	var at := Vector2(t.origin.x, t.origin.z)
	var h := Vector2(t.basis.z.x, t.basis.z.z).normalized()
	var z := Mooring.size_of(kind)
	var s := h.orthogonal()
	var poly := PackedVector2Array()
	for q in [[0.5, 0.06], [0.3, 0.36], [0.05, 0.5], [-0.2, 0.46], [-0.42, 0.28], [-0.5, 0.1]]:      # a hull from above, bow first
		poly.append(at + h * z.x * q[0] + s * z.y * q[1])
	for i in range(5, -1, -1):
		var q: Vector2 = poly[i] - at
		poly.append(at + h * q.dot(h) - s * q.dot(s))
	out.append({"key": key, "what": what, "kind": kind, "at": at, "ln": z.x, "poly": poly, "still": home != Vector2.INF and at.distance_to(home) < 0.05, "state": "lying" if home != Vector2.INF and at.distance_to(home) < 0.05 else "sailing"})


## How far two hulls are into each other: the shortest push that would part them (metres), 0 if they do not touch.
static func depth(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var best := INF
	for s in [a, b]:
		for i in s.size():
			var n: Vector2 = (s[(i + 1) % s.size()] - s[i]).orthogonal().normalized()
			var a0 := INF
			var a1 := -INF
			var b0 := INF
			var b1 := -INF
			for p in a:
				a0 = minf(a0, p.dot(n))
				a1 = maxf(a1, p.dot(n))
			for p in b:
				b0 = minf(b0, p.dot(n))
				b1 = maxf(b1, p.dot(n))
			best = minf(best, minf(a1 - b0, b1 - a0))
			if best <= 0.0:
				return 0.0
	return best


## A founding boat from every town, on its way to the harbour farthest from it (no rule is asked: only its way counts here).
func _found() -> void:
	Voyages.ready()
	var ids := Towns.ids()
	for tid in ids:
		var a = f._dock_of(tid)
		var to = null
		for o in ids:
			var b = f._dock_of(o)
			if a != null and b != null and o != tid and (to == null or (b.at as Vector2).distance_to(a.at) > (to.at as Vector2).distance_to(a.at)):
				to = b
		if a == null or to == null:
			continue
		var p := f.sea_end_of(a, 6.0)
		var q := f.sea_end_of(to, 6.0)
		Voyages.list.append({"id": 9000 + int(tid), "from": tid, "boat": "tartana", "cargo": {}, "settlers": 1, "a": p, "b": q, "path": f.sea_path(p, q), "secs": SeaSpeed.seconds("tartana", SeaLanes.length(f.sea_path(p, q))), "gone": 0.0, "site": q})


## The boats that the ways laid out still let meet somebody (as the game reckons it).
func _left() -> Array:
	var out := []
	var c: Dictionary = f.boat_ways().plan.chosen
	for k in c:
		for leg in c[k]:
			if float(c[k][leg][2]) > 0.2:
				out.append("%s %s %s" % [k, leg, str(c[k][leg])])
	return out


## Does every boat sail as it was laid out? The farthest each is from it, if more than 2 m or 25 degrees.
var _off := {}
var _was := {}
var _spent := 0
var _frames := 0
func _same(bs: Array, phase: float) -> void:
	var p: SeaTraffic = f.boat_ways().plan
	var at := phase * p._n
	if absf(at - round(at)) > 0.01:
		return
	var by := {}
	for i in p.boats.size():
		by[p.boats[i].key] = i
	for b in bs:
		var k: String = b.key if by.has(b.key) else "?"
		if b.key.begins_with("ship") or b.key.begins_with("outpost"):
			continue                                              # (they lie another way round for a while than they came)
		if k == "?":
			_off[b.key + " unknown"] = [0.0, 0, ""]
			continue
		var node = f._route_boats.get(int(k.get_slice(":", 1))) if k.begins_with("route:") else null
		if node != null and str(node.get_meta(&"lies_off", "")) == "in" and by.has(k + ":in"):   # LH1: it comes in from off the harbour: laid out as a boat of its own
			k += ":in"
		var T: Dictionary = p._tracks[by[k]]
		var j := int(round(at)) % p._n
		var d := (T.at[j] as Vector2).distance_to(b.at)
		var h: Vector2 = (b.poly[0] + b.poly[11]) * 0.5 - b.at
		var a := rad_to_deg(absf(h.angle_to(T.dir[j])))
		if d > 2.0 or a > 25.0:
			if not _off.has(k) or d > _off[k][0]:
				_off[k] = [d, int(a), "at %.3f of the day" % phase]


var _sends := []                        # --explore: [the part of the day, the island]
var _dry := {}
var _deck_list := []
func _decks() -> Array:
	if _deck_list.is_empty():
		_deck_list.append(PackedVector2Array())
		for h in f.moorings().hosts():
			for q in Piers.shapes(h.line, 0.0):
				_deck_list.append(PackedVector2Array(q))
		for s in f.services:
			if str(s.kind) == "dockhouse" and s.has("dir") and not s.has("site"):
				_deck_list.append(PackedVector2Array(PlotField.dockhouse_rect(s, 0.0)))
	return _deck_list


## Three more routes, each a town's own route the other way round and with a bigger boat (no rule is asked: only their ways count here).
func _more() -> void:
	var was := Routes.list.duplicate()
	for i in mini(3, was.size()):
		var r: Dictionary = was[i].duplicate(true)
		r.id = 900 + i
		r.erase("go")                                           # (its day is its own)
		r.from = was[i].to
		r.to = was[i].from
		r.boat = ["tartana", "gozzo", "tartana"][i]
		Routes.list.append(r)
	f.moorings().refresh()
	f._draw_boats()
	f._moored_t = 1.0
	f._draw_moored(0.0)
