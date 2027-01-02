class_name Angling
extends RefCounted
## N1 (28 Dec 2026): a fishing family without a boat fishes from the shore with a rod. Rules only, no drawing: where its man stands, what he brings ashore and when (one more landing of
## the live fish, "<house>#rod", so that every fish is counted as those from the boats are), and where he is at an hour. How many families he feeds: Trades (trades.json `rod`).
## The drawing: angler_show.gd. Numbers: data/rod.json.

const MARK := "#rod"

var f: PlotField
var _spots := {}                       # house and man -> {"at", "dir", "y"}, or {} = there is no such place near
var _before := {}                      # the same before something was built or a boat moved
var _for := 0


func _init(field: PlotField) -> void:
	f = field


static func is_rod(key: String) -> bool:
	return key.ends_with(MARK)


## The landings of a town's men with rods, put into its plan for the day. w: the day's sum (its `rods` and `trips`).
func plan(w: Dictionary, landings: Array, key_of: Callable, at_key: Dictionary, at_of: Dictionary, eff: Callable, tid := 0) -> void:
	var rods: Dictionary = w.get("rods", {})
	if rods.is_empty():
		return
	_look_again()
	var ids := rods.keys()
	ids.sort()                                                  # (always in the same order, so that nobody changes his place with another)
	for hid in ids:
		if not at_of.has(str(hid)):
			continue
		var R: Dictionary = rods[hid]
		var home: Vector2 = at_of[hid]
		var n := 0
		var to := ""
		for tr in w.get("trips", []):
			if str(tr.id) == str(hid) and str(tr.good) == "fish":
				n = part(R, int(tr.n))
				to = key_of.call("store" if tr.has("store") else "stall", int(tr.get("store", tr.get("stall", -1))))
				var own_choice: String = f.deliver_key(str(hid), "fish", tid)   # O12: his choice for this house counts for who fishes with a rod too
				if own_choice != "" and at_key.has(own_choice):
					to = own_choice
		var own := []
		for m in w.get("makers", []):
			if str(m.get("id", "")) == str(hid) and str(m.get("good", "")) == "fish":
				for k in range(int(m.n) - int(R.n), int(m.n)):     # (the families with boats come first)
					own.append("%s/%d" % [hid, k])
		var men := []
		for i in int(R.n):
			var s := spot(str(hid), home, i)
			if s.is_empty():
				continue
			var e: float = eff.call(home, s.at)
			if is_inf(e):
				continue
			var home_e: float = f.back_effort(home, s.at)        # DEMO-EFFORT2: home again up the way he came down: its own effort (NAN: not known, the same)
			men.append({"at": s.at, "dir": s.dir, "y": s.y, "walk": e, "walk_home": e if is_nan(home_e) or is_inf(home_e) else home_e})
		var at: Vector2 = men[0].at if not men.is_empty() else home
		landings.append({"house": str(hid) + MARK, "at": at, "n": n, "own": own, "to": to, "park": "shore", "row": 0.0,
			"eff": eff.call(at, at_key[to]) if n > 0 and at_key.has(to) else INF, "hour": LiveFish.landing_hour(str(hid)), "men": men, "crew": "rod"})
		for i in men.size():
			men[i]["hours"] = hours(landings[-1], i)


## How many of a house's fish for the town were caught with rods.
static func part(R: Dictionary, n: int) -> int:
	return mini(int(R.get("fish", 0)), n)


# ------------------------------------------------------------------ where he stands

## Buildings, piers or boats' places have changed: every place on the shore is looked at again, and kept if it is still good.
func _look_again() -> void:
	var now := hash([f.services.size(), f.plots.houses.size(), f.moorings().version if f.land == "island" else 0, Levelling.pads])
	if now != _for:
		_for = now
		_before = _spots
		_spots = {}


func spot(hid: String, home: Vector2, i: int) -> Dictionary:
	var key := "%s:%d" % [hid, i]
	if not _spots.has(key):
		var out := {}
		if f.land == "island":
			RodPose.ready()
			var boats := []
			for k in f.moorings().spots:
				boats.append(f.moorings().spots[k].get("at", Vector2.INF))
			var was: Dictionary = _before.get(key, {})
			if not was.is_empty() and was.home == home:
				out = _good(was.at, home, boats)
			if out.is_empty():
				out = _find(home, boats)
		_spots[key] = out
	return _spots[key]


func _find(home: Vector2, boats: Array) -> Dictionary:
	var C: Dictionary = RodPose.cfg.place
	var step := float(C.every)
	var most := float(C.search)
	var many := 4                                               # squares of so many steps are passed over at once where there is no shore
	var n := int(ceil(most / step / many))
	var mid := (home / step).round() * step
	var found := []
	for iz in range(-n, n + 1):
		for ix in range(-n, n + 1):
			var q := mid + Vector2(ix, iz) * step * many
			if absf(Island.coast(q.x, q.y)) > step * many + float(C.shore) + 1.0:
				continue
			for k in many * many:
				var p := q + Vector2(k % many, k / many) * step
				var far := p.distance_to(home)
				var c := Island.coast(p.x, p.y)
				if far > most or c < -0.5 or c > float(C.shore) + 1.0:
					continue
				var y := PlotField.height(p.x, p.y)
				if y >= float(C.low) and y <= float(C.high):
					found.append([far + y * float(C.height_counts), p])
	found.sort_custom(func(a, b): return a[0] < b[0])
	var tried := [0]
	for e in found:
		var s := _good(e[1], home, boats, tried)
		if not s.is_empty() or tried[0] > int(C.tries):
			return s
	return {}


## Can he stand and fish at `p`, and get there with dry feet? {"at", "dir", "y", "home"}, or {}.
func _good(p: Vector2, home: Vector2, boats: Array, tried := [0]) -> Dictionary:
	var C: Dictionary = RodPose.cfg.place
	var feet := f.feet()
	if feet._on_deck(p) or FootWays._in_walls(p, feet._solid, 0.6):
		return {}
	var g := Vector2(PlotField.height(p.x + 0.7, p.y) - PlotField.height(p.x - 0.7, p.y), PlotField.height(p.x, p.y + 0.7) - PlotField.height(p.x, p.y - 0.7)) / 1.4
	if g.length() > float(C.steep):
		return {}
	if boats.any(func(b): return b.distance_to(p) < float(C.boats)) or _spots.values().any(func(o): return not o.is_empty() and (o.at as Vector2).distance_to(p) < float(C.others)):
		return {}
	var d := _out(p, C, feet, boats)
	if d == Vector2.ZERO:
		return {}
	tried[0] += 1
	var way := f.track_way(p, home)
	if way.size() < 2 or way[0].distance_to(p) > 1.0:
		return {}
	for i in way.size() - 1:
		if not feet.dry(way[i], way[i + 1]):
			return {}
	return {"at": p, "dir": d, "y": PlotField.height(p.x, p.y), "home": home}


## Which way he looks from there: straight out if he can, over water deep enough all the way; ZERO = there is no such way.
func _out(p: Vector2, C: Dictionary, feet: FootWays, boats: Array) -> Vector2:
	var sea := Island.seaward(p.x, p.y)
	if sea == Vector2.ZERO:
		return sea
	for turn in [0.0, 20.0, -20.0, 40.0, -40.0, 60.0, -60.0]:
		var d := sea.rotated(deg_to_rad(turn))
		var good := true
		for r2 in [1.5, 3.0, 4.5, 6.0]:                           # no house or shed where his rod goes
			good = good and not FootWays._in_walls(p + d * r2, feet._solid, float(C.walls))
		var r := float(C.water[0])
		while good and r <= float(C.water[1]):
			var q := p + d * r
			good = PlotField.valley_height(q.x, q.y) < -float(C.deep) and not feet._on_deck(q) and not boats.any(func(b): return b.distance_to(q) < 2.6)
			r += 0.8
		if good:
			return d
	return Vector2.ZERO


# ------------------------------------------------------------------ his day

## The hours of man `i` of a landing: {"leaves", "there", "until", "home"}: he goes from home, he is there, he goes home again, he is home.
static func hours(L: Dictionary, i: int) -> Dictionary:
	if L.men[i].has("hours"):
		return L.men[i].hours                                    # (worked out once for each plan: it is asked every frame)
	RodPose.ready()
	var D: Dictionary = RodPose.cfg.day
	var own := LiveFish.own_share("%s/%d" % [str(L.house), i])
	var leaves := float(Coin.cfg.day.dawn_hour) + float(D.leaves) + float(D.spread) * 0.5 * own
	var until := float(D.until) + float(D.spread) * own
	return {"leaves": leaves, "there": leaves + NewTime.trip_hours(float(L.men[i].walk), "person", leaves), "until": until, "home": until + NewTime.trip_hours(float(L.men[i].get("walk_home", L.men[i].walk)), "person", until)}


## Where man `i` is at hour `t`: "home", "out" (on his way there), "fishing", "carrying" (gone with his fish; drawn as every carrier is) or "back", with the hours of the way he is on.
static func now(T: Dictionary, L: Dictionary, i: int, t: float) -> Dictionary:
	var H := hours(L, i)
	var free := float(T.get("busy", {}).get("p1:" + str(L.house), 0.0)) if i == 0 else 0.0
	if t < float(H.leaves):
		return {"does": "home"}
	if i == 0 and t < free:
		return {"does": "carrying", "to": free}
	if t < float(H.there):
		return {"does": "out", "from": H.leaves, "to": H.there}
	var goes := maxf(float(H.until), free)
	if t < goes:
		return {"does": "fishing", "from": maxf(float(H.there), free), "to": goes}
	var home := float(H.home) if goes == float(H.until) else goes + NewTime.trip_hours(float(L.men[i].get("walk_home", L.men[i].walk)), "person", goes)
	return {"does": "back", "from": goes, "to": home} if t < home else {"does": "home"}


## The clothes of man `i`: the same on the way, at the water and with his fish.
static func clothes(house: String, i: int) -> Vector3:
	Rowing.ready()
	return GozzoNew.clothes(absi(hash(house.get_slice("#", 0) + "/%d" % i)) % 100000)


## For the walkers of the town (LiveView): the men on their way there or home now, as where_load() reads them: [[town's state, load], ..].
func walking(hour: float) -> Array:
	var out := []
	for tid in LiveFish.towns:
		var T: Dictionary = LiveFish.towns[tid]
		for L in T.get("plan", {}).get("landings", []):
			if str(L.get("park", "")) != "shore":
				continue
			for i in (L.men as Array).size():
				var H := hours(L, i)
				if hour < float(H.leaves) or hour >= float(H.there) and hour < float(H.until):
					continue                                         # (most of the day: at home, at the water or with his fish)
				var s := now(T, L, i, hour)
				if not str(s.does) in ["out", "back"]:
					continue
				var home := "home:" + str(L.house).get_slice("#", 0)
				var there := "land:" + str(L.house) + ("" if i == 0 else "|%d" % i)
				var back: bool = s.does == "back"
				out.append([T, {"id": "rod%d" % i, "who": "person", "carrier": "p%d:%s" % [1 if i == 0 else i + 10, str(L.house)], "from": there if back else home, "to": home if back else there,
					"left": float(s.from), "arrive": float(s.to), "n": 0}])
	return out


## Where man `i` of a landing stands ("<house>#rod|i"), or null.
static func stands(T: Dictionary, rest: String):
	for L in T.get("plan", {}).get("landings", []):
		if str(L.house) == rest.get_slice("|", 0) and L.has("men"):
			var i := int(rest.get_slice("|", 1)) if rest.contains("|") else 0
			return L.men[i].at if i < (L.men as Array).size() else null
	return null


## How a carrier with this name is drawn, if he is a man with a rod: {} = he is not.
static func looks(carrier: String) -> Dictionary:
	if not is_rod(carrier):
		return {}
	var n := int(carrier.get_slice(":", 0).trim_prefix("p"))
	var c := clothes(carrier.substr(carrier.find(":") + 1), 0 if n == 1 else n - 10)      # (the whole name of the house: "zone:4:2" has colons of its own; DAY1)
	return {"look": Color(c.x, c.y, c.z, 0.0), "who": "man", "tall": 1.0}
