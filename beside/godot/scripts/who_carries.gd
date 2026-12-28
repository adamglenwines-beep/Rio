class_name WhoCarries
extends RefCounted
## O11 step 1 (28 Dec 2026): the ONE place that decides who carries: for every way of every good. Rules only, no drawing. Nobody else writes T.busy (tests/who_carries_test.gd reads the scripts and
## fails on it). Numbers: data/real_carry.json carriers and loads.
##
## The carriers of a way are GROUPS: [{"ids": [names], "kind": person / child / mule / cart, "room": how much of this good one of them takes, "may"}]. Everybody in a group is alike, so the first who is
## free goes. The order of the groups counts where two would leave equally full.
## A carrier's name: "p1:<house>", "c2:<house>" the family; "m1:<house>" a mule given to it; "porter:3", "mule:town:0", "cart:0" the town's; "mule:store:12:0" a mule given to a store house;
## "s1:<house>" the family that keeps a stall; "dock:0" a man of the dockhouse (step 7).
##
## The rule (RC2; Adam): of the free carriers the one who would leave fullest goes; equally full, the bigger load. Part full only when nothing more is coming and nobody lighter who is free could take it full;
## O11: while the lighter ones are out, only from a third of a load on (live_goods part_full).
## O11: every family that works in a house carries, each with one adult and one child ("p1:<house>", "p1:<house>:1" ...). A group with "help" is the town's: it fetches from a maker only a full mule or
## cart load, or when nobody has come for help_after_h hours (pick: helped).

const ALLOW := "allow"


## O12 will ask here what the player has chosen for this way ("from>to"), this good and this kind of carrier: allow, prefer or forbid. Nothing is chosen yet: everybody may.
static func may(_T: Dictionary, _good: String, _way: String, _kind: String) -> String:
	return ALLOW


# ---------------------------------------------------------------- who there is

static func _add(out: Array, T: Dictionary, ids: Array, kind: String, good: String, way: String, help := false) -> void:
	if not ids.is_empty():
		out.append({"ids": ids, "kind": kind, "room": LiveFish.load_of(kind, good), "may": may(T, good, way, kind), "help": help})


static var _names := {}                                      # (written once: the names of all porters are asked for with every way of every plan)

static func _many(name: String, n: int) -> Array:
	var all: Array = _names.get_or_add(name, [])
	while all.size() < n:
		all.append(name % all.size())
	return all.slice(0, n)                                     # (a copy: the list itself may still grow)


## The people and mules of the town that belong to no building.
static func _town(out: Array, T: Dictionary, good: String, way: String, help := false) -> void:
	var C: Dictionary = T.plan.get("carriers", {})
	_add(out, T, _many("porter:%d", int(C.get("porter", 0))), "person", good, way, help)
	_add(out, T, _many("mule:town:%d", int(C.get("mule", 0))), "mule", good, way, help)   # K3: the town's mules that are locked to nothing roam to this job as to any other


## Who carries away what a boat (or a house) has landed: the mules given to the house, else the fisher and a child. L: a landing of the plan.
static func of_landing(T: Dictionary, L: Dictionary) -> Array:
	var out := []
	var house := str(L.house)
	var good := str(L.get("good", "fish"))
	var way := "land:%s>%s" % [house, str(L.get("to", ""))]
	var crew := str(L.get("crew", ""))
	if crew == "rod":                                          # N1: he brings it himself
		_add(out, T, ["p1:" + house], "person", good, way)
		return out
	_add(out, T, range(int(L.get("mules", 0))).map(func(i): return "m%d:%s" % [i + 1, house]), "mule", good, way)
	if crew == "works":                                        # O11 step 5: what a kiln or a mill has made: nobody lives there, so it is the town's, and the nearest family's when nobody comes
		_town(out, T, good, way)
		_add(out, T, L.get("fetch", []), "person", good, way, true)
		return out
	if crew == "porters":                                      # K3: a boat route's load: nobody's own, so the town's porters take it
		_add(out, T, _many("porter:%d", int((T.plan.get("carriers", {}) as Dictionary).get("porter", 0))), "person", good, way)
	if out.is_empty():
		var kinds: Array = RealCarry.cfg.carriers.boat_leg
		for i in kinds.size():
			var ids := []
			for f in maxi(1, int(L.get("fams", 1))):
				ids.append("%s%d:%s%s" % ["c" if str(kinds[i]) == "child" else "p", i + 1, house, "" if f == 0 else ":%d" % f])
			_add(out, T, ids, str(kinds[i]), good, way)
	if crew != "porters":                                      # O11: and the town helps
		_town(out, T, good, way, true)
		if bool(L.get("cart", false)):
			_add(out, T, _many("cart:%d", int((T.plan.get("carriers", {}) as Dictionary).get("cart", 0))), "cart", good, way, true)
	return out


## Who takes goods from a store house to a stall, a workshop, a building site: the mules given to the store house, else the town's; its carts too where the way has no steps. li: a link of the plan.
## keep (O11 step 9, GoodsLive.keepers): the family that keeps the stall: an adult of it fetches for this stall, so that no stall stands empty because the town has no porter.
static func of_link(T: Dictionary, li: Dictionary) -> Array:
	var out := []
	var good := str((li.get("goods", ["fish"]) as Array)[0])
	var way := "%s>%s" % [str(li.from), str(li.to)]
	_add(out, T, _many("mule:%s:%%d" % (str(li.of) if str(li.get("of", "")) != "" else str(li.from)), int(li.get("mules", 0))), "mule", good, way)   # (step 6: of = the store house in which it is set aside)
	if out.is_empty():
		_town(out, T, good, way)
		if bool(li.get("beasts", false)):                       # O11 step 7: a road to another town: mules and carts; people only where a town has neither
			var C: Dictionary = T.plan.get("carriers", {})
			if int(C.get("mule", 0)) > 0 or int(C.get("cart", 0)) > 0 and bool(li.get("cart", false)):
				out = out.filter(func(g): return str(g.kind) != "person")
	_add(out, T, li.get("keep", []), "person", good, way)      # O11 step 9: whoever keeps the stall fetches for it too, and nothing else
	if bool(li.get("dock", false)):                            # step 7: to or from the quay: the dockhouse's own men, before the town's people
		var men := []
		_add(men, T, _many("dock:%d", int(T.plan.get("dock", {}).get("men", 0))), "person", good, way)
		for g in men:
			g["dock"] = true
		out = men + out
	if str(li.get("late", "")) != "":                          # step 7: nobody comes to the quay: the family that is to sell it
		_add(out, T, ["s1:" + str(li.late)], "person", good, way, true)
	if bool(li.get("cart", false)):
		_add(out, T, _many("cart:%d", int((T.plan.get("carriers", {}) as Dictionary).get("cart", 0))), "cart", good, way)
	_add(out, T, li.get("own", []), "person", good, way, true)   # step 5: who needs it there, when nobody has come for long
	return out


## O7: who may carry fish off to a salting house, or salted fish from it: the town's porters and mules, and those of the place: the mules of the store house, the family that keeps the stall, the
## crew of the boat.
static func of_leftovers(T: Dictionary, place: String) -> Array:
	var out := []
	var way := place + ">"
	_town(out, T, "fish", way)
	for li in T.plan.get("links", []):
		if str(li.from) == place:
			_add(out, T, _many("mule:%s:%%d" % place, int(li.get("mules", 0))), "mule", "fish", way)
			break
	var seller := str(T.plan.get("salting", {}).get("sellers", {}).get(place, ""))
	if seller != "":
		var kinds: Array = Salting.rule().takes_live.stall_family
		for i in kinds.size():
			_add(out, T, ["s%d:%s" % [i + 1, seller]], str(kinds[i]), "fish", way)
	if place.begins_with("land:"):
		for L in T.plan.get("landings", []):
			if "land:" + str(L.house) == place and str(L.get("crew", "")) != "porters":
				out.append_array(of_landing(T, L).filter(func(g): return not g.help))   # (the town's are in it already)
	return out


# ---------------------------------------------------------------- who goes

static func is_free(T: Dictionary, id: String, t: float) -> bool:
	return float(T.busy.get(id, 0.0)) <= t


static func first_free(T: Dictionary, group: Dictionary, t: float) -> String:
	if group.has("dock") and dock_done(T):
		return ""
	var busy: Dictionary = T.busy
	for id in group.ids:
		if float(busy.get(id, 0.0)) <= t:
			return id
	return ""


static func any_free(T: Dictionary, groups: Array, t: float) -> bool:
	for g in groups:
		if first_free(T, g, t) != "":
			return true
	return false


## From last_call_h hours before dusk anybody may leave part full, so that nothing waits past dusk.
static func last_call(t: float) -> bool:
	return fposmod(t, 24.0) >= float(Coin.cfg.day.dusk_hour) - float(RealCarry.cfg.carriers.last_call_h)


## The one to send now: {"id", "kind", "room"}, or {} to wait. n: how much waits there; coming: more is on its way to that place; helped: the town's own may fetch less than a full load too.
static func pick(T: Dictionary, groups: Array, n: int, coming: bool, t: float, helped := true) -> Dictionary:
	var last := last_call(t)
	var can := []                                              # [group, who of it is free]
	var least := 1 << 30                                       # the least that somebody who is free takes in one go
	var lightest := 1 << 30                                    # and that anybody here takes, free or not
	for g in groups:
		if int(g.room) <= 0 or (bool(g.get("help", false)) and not helped and (n < int(g.room) or str(g.kind) == "person")):
			continue
		lightest = mini(lightest, int(g.room))
		var id := first_free(T, g, t)
		if id != "":
			can.append([g, id])
			least = mini(least, int(g.room))
	var best := {}
	var best_id := ""
	var fill := 0.0
	var part := float(GoodsLive.cfg().get("part_full", 0.3333))
	for c in can:
		var g: Dictionary = c[0]
		var room: int = g.room
		var take := mini(room, n)
		if take < room and not last:                             # part full: only when nothing more is coming, and nobody lighter who is free could take it full
			if coming or (least < room and least <= n) or (lightest < least and float(take) < float(room) * part):
				continue
		var f := float(take) / float(room)
		if best_id == "" or f > fill + 0.0001 or (absf(f - fill) <= 0.0001 and room > int(best.room)):
			best = g
			best_id = c[1]
			fill = f
	return {} if best_id == "" else {"id": best_id, "kind": best.kind, "room": best.room, "help": bool(best.get("help", false))}


# ---------------------------------------------------------------- who is out

## He sets off with n crates and is back at `until`.
static func goes(T: Dictionary, id: String, until: float, n := 0) -> void:
	T.busy[id] = until
	if id.begins_with("dock:"):
		T["dock_used"] = int(T.get("dock_used", 0)) + n


## Step 7: the dockhouse's men have carried what they carry in a day (haul.json dockhouse.crane, and more in calm water).
static func dock_done(T: Dictionary) -> bool:
	return int(T.get("dock_used", 0)) >= int(T.plan.get("dock", {}).get("most", 0))


## A new day: the hours begin again, whoever is out stays out.
static func new_day(T: Dictionary) -> void:
	T.erase("dock_used")
	for k in T.busy.keys():
		T.busy[k] = float(T.busy[k]) - 24.0


## A placed thing is taken away: the mules of a store house get its new number. no: old name of a place -> new name, "" = gone.
static func renumber(T: Dictionary, no: Callable) -> void:
	var busy := {}
	for k in T.busy:
		var p := str(k).split(":")                              # ("mule:store:12:0": the mules of a store house)
		if p.size() == 4 and p[0] == "mule" and p[1] == "store":
			var kn: String = no.call("store:" + p[2])
			if kn != "":
				busy["mule:%s:%s" % [kn, p[3]]] = T.busy[k]
		else:
			busy[k] = T.busy[k]
	T.busy = busy
