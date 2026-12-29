class_name Lighthouse
extends RefCounted
## LH1 (30 Dec 2026): who keeps the light of a town's lighthouse, and is it lit? Rules only: nothing here draws.
## One grown-up of a house without a trade keeps it, one that is free: not of a family that builds boats, sells at a stall or is counted out to an outpost. He climbs up at dusk and comes down at dawn, when nobody
## carries, so nobody is taken from other work. The same family keeps it as long as it is free; when it gets a trade (or moves away) the nearest other free one does, and with nobody free the light is out.
## One lit lighthouse is enough for a town's whole harbour. What the light is for: lie_off.gd.

static var _lit := {}                       # town -> true: worked out by look(), never saved (the keeper is: s.keeper)
static var _next := -INF                     # the moment (GameClock) of the next look, and
static var _for := []                        # what the last one was made for
const EVERY := 5.0                           # seconds of the game's clock between two looks when nothing is known to have changed


static func reset() -> void:
	_lit = {}
	_next = -INF
	_for = []


static func lit(tid: int) -> bool:
	return _lit.has(tid)


## Does this lighthouse stand, and has it a keeper?
static func burns(s: Dictionary) -> bool:
	return not s.has("site") and str(s.get("keeper", "")) != ""


## At every step of the rules; `now` = seconds since dawn. Looks only when it is time, when something was built or taken away, or when `afresh`.
static func look(f, now: float, afresh := false) -> void:
	var sig := [f.services.size(), Play.homes.size(), Towns.ids().size()]
	if not afresh and sig == _for and now < _next and now >= _next - EVERY - 0.001:
		return
	_for = sig
	_next = now + EVERY
	var by := {}
	for s in f.services:
		if str(s.kind) == "lighthouse" and not s.has("site"):
			(by.get_or_add(int(s.get("town", 0)), []) as Array).append(s)
	_lit = {}
	for tid in by:
		var free := free_homes(f, tid)                          # nearest the well first
		var left: int = free.n
		var used := {}
		for s in by[tid]:                                       # first those who keep one already
			var k := str(s.get("keeper", ""))
			if k != "" and (left <= 0 or used.has(k) or not free.homes.has(k)):
				s.erase("keeper")
			elif k != "":
				used[k] = true
				left -= 1
				_lit[tid] = true
		for s in by[tid]:
			if str(s.get("keeper", "")) != "" or left <= 0:
				continue
			var best := ""
			var bd := INF
			for id in free.homes:
				var d: float = (free.homes[id] as Vector2).distance_to(s.at)
				if not used.has(id) and d < bd:
					best = id
					bd = d
			if best != "":
				s["keeper"] = best
				used[best] = true
				left -= 1
				_lit[tid] = true


## The houses of a town with a family that has no trade and is free: {"homes": {house: where}, "n": how many families of them are free}.
static func free_homes(f, tid: int) -> Dictionary:
	var none: Array = f.jobless_homes(tid)
	var wrights: Dictionary = f.boatwrights(tid)
	var sells := {}
	for st in (f.trade_by.get(tid, {}) as Dictionary).get("stalls", []):
		sells[str(st.seller)] = true
	var crews := 0
	for s in f.services:
		if s.has("outpost") and int(s.outpost.home) == tid:
			crews += int(s.outpost.get("workers", 0))
	var ids := {}
	for id in none:
		if not wrights.has(id):
			ids[id] = true
	var homes := {}
	for h in f.plots.houses:
		var id := Play.plot_id(h)
		if h.kind != "annex" and ids.has(id) and not sells.has(f.house_id(h)):
			homes[id] = h.m as Vector2
	return {"homes": homes, "n": mini(TownBar.free_families(none.size(), wrights.size(), crews), none.size())}


## Does this house keep one?
static func keeps(f, plot: String) -> bool:
	return f.services.any(func(s): return str(s.get("keeper", "")) == plot and burns(s))


## Who keeps it, for the card: the house of the family, or {}.
static func keeper(f, s: Dictionary) -> Dictionary:
	var k := str(s.get("keeper", ""))
	if k != "":
		for h in f.plots.houses:
			if h.kind != "annex" and Play.plot_id(h) == k:
				return h
	return {}
