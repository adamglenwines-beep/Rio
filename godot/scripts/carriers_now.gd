class_name CarriersNow
extends RefCounted
## IDLE1 (31 Dec 2026): every porter, mule and cart of a town at this moment: out with what, from where to where; or standing still, and why. What Logistics shows (cards/carrier_list.gd, cards/carrier_signs.gd)
## and what CarryNow asks before it says "carriers busy". It reads the live count (LiveFish.towns[town] = T) and the plan in force; no rule reads it and nothing is changed here.
## Words, marks and sizes: data/logistics.json.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/logistics.json"))


## Who there is: [{"id", "kind" (porter / mule / cart), "of" (the place he is kept for: "store:12", "stall:7", "land:<house>"; "" = he goes wherever he is needed)}].
## Names as in WhoCarries; kept: the plan's own list (field_live: plan.kept).
static func roster(T: Dictionary) -> Array:
	var out := []
	var P: Dictionary = T.get("plan", {})
	var C: Dictionary = P.get("carriers", {})
	for k in CarryNow.KINDS:
		var name := "mule:town:%d" if k == "mule" else str(k) + ":%d"
		for i in int(C.get(k, 0)):
			out.append({"id": name % i, "kind": k, "of": ""})
		for e in P.get("kept", []):
			if str(e[0]) != k:
				continue
			for i in int(e[2]):
				out.append({"id": "m%d:%s" % [i + 1, str(e[1]).substr(5)] if str(e[1]).begins_with("land:") else "%s:%s:%d" % [k, e[1], i], "kind": k, "of": str(e[1])})
	return out


## Until when he is out (0 = he is free). A mule kept for a maker's house goes by a name for each of its goods: "m1:<house>#oil".
static func until(T: Dictionary, c: Dictionary) -> float:
	var B: Dictionary = T.get("busy", {})
	var t := float(B.get(c.id, 0.0))
	if str(c.of).begins_with("land:"):
		for k in B:
			if str(k).begins_with(str(c.id) + "#"):
				t = maxf(t, float(B[k]))
	return t


## The kinds of which somebody is free: {kind: true = one who goes anywhere, false = only such as are kept for a building}.
static func free_kinds(T: Dictionary, t: float) -> Dictionary:
	var out := {}
	for c in roster(T):
		if not out.get(c.kind, false) and until(T, c) <= t:
			out[c.kind] = str(c.of) == ""
	return out


## Everybody, as roster(), with "out" (bool). Out: "ld" (his load; {} = on his way back with empty hands). Standing: "why" (a key of logistics.json words) and "w" (the heap it is about, as CarryNow.waiting has it, or {}).
static func all(T: Dictionary, waits: Array) -> Array:
	var out := roster(T)
	var now := float(T.get("hour", 0.0))
	var night := not LiveFish.day_time(now)
	var on := {}
	for ld in T.get("loads", []):                              # (O6: a round has a load for each stop: the next one is his)
		if str(ld.who) != "shopper":
			var id := str(ld.carrier)
			if not on.has(id) or float(ld.arrive) < float(on[id].arrive):
				on[id] = ld
	var heaps := []                                             # what they could stand for: [how soon it is said, how full he would be, the heap, {kind: how many it still keeps waiting}]
	for w in waits:
		var why := "load" if str(w.why) == "fill" else str(w.why)
		if RANK.has(why):
			heaps.append([RANK.find(why), -float(w.n), str(w.at) + str(w.good), w, {}, why])
	heaps.sort_custom(func(x, y): return x[0] < y[0] if x[0] != y[0] else x[1] < y[1] if x[1] != y[1] else x[2] < y[2])
	for c in out:
		c["out"] = until(T, c) > now
		c["ld"] = {}
		if c.out:
			c.ld = on.get(c.id, {})
			if c.ld.is_empty() and str(c.of).begins_with("land:"):
				for id in on:
					if str(id).begins_with(str(c.id) + "#"):
						c.ld = on[id]
			continue
		c.merge({"why": "night", "w": {}} if night else _why(c, heaps, waits))
	return out


const RANK := ["load", "own", "full", "rest", "no_way"]          # which of several heaps he stands for: the first that is there

## A heap keeps no more of a kind waiting than could carry it: for two crates one porter waits, and the others have nothing to fetch.
static func _why(c: Dictionary, heaps: Array, waits: Array) -> Dictionary:
	for h in heaps:
		var w: Dictionary = h[3]
		if h[0] > 2 and str(c.of) == "":                         # (that a store has enough, or no way leads there, holds nobody up who goes anywhere; it is said below)
			break
		var left := int(h[4].get(c.kind, ceili(float(w.n) / room(c.kind, w.good))))
		if left > 0 and _his(w.get("groups", []), str(c.id)):
			h[4][c.kind] = left - 1
			return {"why": h[5], "w": w}
	if str(c.of) != "":
		return {"why": "kept", "w": {}}
	for w in waits:
		if str(w.why) == "barred" or str(w.why) == "steps" and c.kind == "cart" or str(w.why) == "beasts" and c.kind == "porter":
			return {"why": str(w.why), "w": w if str(w.why) == "barred" else {}}
	for h in heaps:
		if h[0] > 2 and _his(h[3].get("groups", []), str(c.id)):
			return {"why": h[5], "w": h[3]}
	return {"why": "nothing", "w": {}}


## May he take it? (His name stands in one of the groups; a mule of a maker's house by the name for its good.)
static func _his(groups: Array, id: String) -> bool:
	for g in groups:
		if g.room > 0 and (g.ids.has(id) or id[0] == "m" and id[1].is_valid_int() and g.ids.any(func(k): return str(k).get_slice("#", 0) == id)):
			return true
	return false


## How much of this good he takes in one go.
static func room(kind: String, good: String) -> int:
	return maxi(1, LiveFish.load_of("person" if kind == "porter" else kind, good))


# ---------------------------------------------------------------- in the town

## The buildings where those stand who are kept for none: a mule at its stable, a cart in its shed, a porter at home (a family without a trade). [Vector2]; the how many-th of his kind stands at the how many-th.
static func at_home(f, tid: int, kind: String) -> Array:
	var out := []
	if kind == "porter":
		var ids := {}
		for id in f.jobless_homes(tid):
			ids[id] = int(ids.get(id, 0)) + 1
		for h in f.plots.houses:
			if str(h.kind) != "annex" and ids.has(Play.plot_id(h)):
				for i in int(ids[Play.plot_id(h)]):
					out.append(h.m)
	else:
		for s in f.services:
			if int(s.get("town", 0)) != tid or s.has("site"):
				continue
			var n: int = Carrying.stable_mules(str(s.kind)) if kind == "mule" else Carrying.carts(1) if str(s.kind) == "cart_shed" else 0
			for i in n:
				out.append(s.at)
	return out


## Where he is at this moment (Vector2, or null): who is out is looked for among all that walk in the town, so ask for one, not for all of them (18 ms).
static func where(f, tid: int, c: Dictionary) -> Variant:
	if c.kind == "boat" or not c.out or f.live_view == null:
		return c.get("at")
	var seen: Dictionary = f.live_view.carrier_named(tid, str(c.id))
	if seen.is_empty() and not (c.ld as Dictionary).is_empty():
		seen = f.live_view.carrier_named(tid, str(c.ld.carrier))
	return null if seen.is_empty() else Vector2(seen.at.x, seen.at.z)


## Where those stand who stand: adds "at" (Vector2, or null: he is out, where() knows it).
static func place(f, tid: int, T: Dictionary, list: Array) -> void:
	var homes := {}
	var nth := {}
	for c in list:
		c["at"] = null
		if c.out:
			continue
		if str(c.of) != "":
			c.at = f.live_spot(str(c.of) if not str(c.of).begins_with("land:") else "home:%s/0" % str(c.of).substr(5), T)
			continue
		if not homes.has(c.kind):
			homes[c.kind] = at_home(f, tid, c.kind)
		var H: Array = homes[c.kind]
		var i := int(nth.get(c.kind, 0))
		nth[c.kind] = i + 1
		c.at = H[i % H.size()] if not H.is_empty() else Towns.book(tid).at


# ---------------------------------------------------------------- the boats

## Every boat of the town, from the same facts as the dock's page Boats: [{"kind": "boat", "pic" (gozzo ...), "good", "n", "title" (where it goes or what it does), "out", "why", "words" (when it is home, sails ...), "at", "id"}].
static func boats(f, tid: int) -> Array:
	var out := []
	for r in DockFacts.boats(f, tid):
		if str(r.job) == "build" or (r.boats as Array).is_empty():
			continue
		for b in r.boats:
			var o := {"kind": "boat", "id": str(b.id), "of": "", "pic": str(r.pic), "good": str(r.good), "n": 0, "title": str(r.title), "words": str(r.sub), "at": b.at, "out": str(b.where) != "home", "why": "", "ld": {}, "w": {}}
			if b.has("route"):
				o.n = int(b.route.get("aboard", 0))
			if str(b.where) == "home":
				o.why = "nothing" if str(r.job) == "free" else "hour"
				if b.has("route"):
					o.why = "stuck" if str(r.ink) == "bad" else "paused" if Routes.paused(b.route) else "loads" if b.route.has("loading") else "hour"
				elif str(r.job) == "camp" and str(r.ink) in ["off", "bad"]:
					o.why = "workers" if str(r.ink) == "off" else "stuck"
				elif not LiveFish.day_time(f.live_hour()) and o.why == "hour":
					o.why = "night"
			elif str(r.get("mark", "")) == "moon":
				o.out = false
				o.why = "night"
			out.append(o)
	return out


# ---------------------------------------------------------------- the weeks

## So many crates still waited for a carrier at the end of each of the last weeks: [[day, crates]], the oldest first. (A sunrise is a week: records.gd keeps one entry for each.)
static func weeks(tid: int, n: int) -> Array:
	var out := []
	for e in (Records.days.get(tid, []) as Array).slice(-n):
		if not (e.get("carry", {}) as Dictionary).is_empty():
			out.append([int(e.day), int(e.carry.get("waiting", 0))])
	return out
