class_name FishingDay
extends RefCounted
## H1 (second half): the town's side of fish_trips.gd: when each fishing boat is out, and who of its house is ashore meanwhile. It reads the
## hour at which the rules land each house's fish and changes nothing in them. plot_field.gd draws the boats by hours(), sea_traffic.gd lays
## out their ways by the same, live_view.gd and movers_view.gd ask who may be drawn ashore. Off with --oldgozzo: the hours of v1.359.

var f: PlotField
var version := 0                       # goes up when any boat's hours change (BoatWays lays the ways out again)
var _lands := {}                       # house -> the second of the day its boat arrives (Y2: its fish is ashore when it has berthed: Berthing)
var _lands_for := -1
var _looked := []
var _since := 0
var _waiting := false                  # a boat at sea keeps its old hours until it is home
var _crews := {}                       # house -> [one for each family that sails, in the order of its boats: {"man", "child": their clothes, "leave", "home"}, ..]


func _init(field: PlotField) -> void:
	f = field


static func on() -> bool:
	return GozzoNew.on()


## Once a frame, before the boats are moved: the landings of the day, and the hours of any boat that has none yet.
func look() -> void:
	if not on():
		_crews = {}
		return
	var n := f.boats_node.get_child_count()                      # only when the boats were drawn again, the day has a new plan, or a boat at sea waits for its new hours
	var when := [LiveFish.plans, LiveFish.on(), day_s(), f._boats_sig, f.night_boats_on, NewTime.on, NetThrow.on(), n, f.boats_node.get_child(-1).get_instance_id() if n > 0 else 0,
		RoughSea.boat_home(false, f.day_phase()), RoughSea.boat_home(true, f.day_phase())]
	if when == _looked:
		_since += 1
		if not _waiting or _since % 6 != 0:                      # FPS2: (whether that boat is home by now is asked every third picture, not twice in each)
			return
	_looked = when
	_waiting = false
	var today := hash([LiveFish.plans, LiveFish.on(), day_s()])
	if _lands_for != today:
		_lands_for = today
		_lands = {}
		if LiveFish.on():
			for tid in LiveFish.towns:
				for L in (LiveFish.towns[tid] as Dictionary).get("plan", {}).get("landings", []):
					if str(L.get("park", "")) == "shore":             # (N1: a man with a rod has nothing to do with the hours of its boats)
						continue
					var hid := str(L.house).get_slice("#", 0)
					var s := seconds(float(L.hour) + float(L.get("row", 0.0)))
					_lands[hid] = minf(s, float(_lands.get(hid, INF)))
	_crews = {}
	for b in f.boats_node.get_children():
		if b.is_queued_for_deletion() or not b.has_meta("home") or not bool(b.get_meta("sails", false)):
			continue
		var D := _of(b)
		var hid := str(b.get_meta("house", ""))
		if b.has_meta("crew") and not D.is_empty() and (TarNet.on() or not _crews.has(hid)):
			var place := int(b.get_meta("crew").place)
			(_crews.get_or_add(hid, []) as Array).append({"man": GozzoNew.clothes(place), "child": GozzoNew.clothes(place + 1), "leave": float(D.leave), "home": float(D.home), "boat": b, "key": BoatWays.key_of(b)})
		elif str(b.get_meta("big_boat", "")) == "tartana" and TarNet.on() and not D.is_empty():   # T3-net: two families aboard
			for p in SailingBoat.families(BoatWays.key_of(b)):
				(_crews.get_or_add(hid, []) as Array).append({"man": p.man, "child": p.child, "leave": float(D.leave), "home": float(D.home), "key": BoatWays.key_of(b)})


## The second of the day at an hour of the island's clock.
static func seconds(hour: float) -> float:
	return NewTime.real_at(hour)


static func day_s() -> float:
	return float(Coin.cfg.rent.every_seconds)


## A boat's trip of the day, FishTrips' seconds with "way" and "spot"; {} = it stays at its place. Kept on the boat; new hours are taken
## over only where the boat is not already past them, so that none jumps.
func _of(b: Node3D) -> Dictionary:
	var way: PackedVector2Array = b.get_meta("way", PackedVector2Array())
	if way.size() < 2:
		way = PackedVector2Array([b.get_meta("home"), b.get_meta("spot")])
	var hid := str(b.get_meta("house", ""))
	var slides := b.has_meta("ramp")
	var haul := 0.0                                              # P2: seconds they need at the beach in the morning
	var up := -1.0                                               # Y2: and coming home, from its place on the water until the fish is out
	if b.has_meta("haul"):
		haul = BeachHaul.whole((b.get_meta("haul") as BeachHaulShow).P)
		up = BeachHaul.whole_home((b.get_meta("haul") as BeachHaulShow).P)
	var berth := berth_of(b)                                     # Y2: seconds from its arrival until its fish is ashore
	var tosses := b.has_meta("toss")
	var sig := hash([_lands.get(hid, -1.0), day_s(), way, b.has_meta("night"), LiveFish.on(), f.night_boats_on, NetThrow.on(), haul, up, berth, tosses, RoughSea.boat_home(b.has_meta("night"), f.day_phase())])
	var old: Dictionary = b.get_meta("trip", {})
	if int(b.get_meta("trip_for", -1)) == sig:
		return old
	var who := hash(str(b.get_meta("place", hid)))
	var metres := BoatRoutes.length(way)
	var rests := maxf(0.0, berth - (float(FishTrips.cfg().slide) if slides else 0.0)) if up < 0.0 and not tosses else 0.0   # Y2: what is left of that when nothing is drawn for it: it lies at its place
	var D := {}
	if RoughSea.boat_home(b.has_meta("night"), f.day_phase()):   # ROUGH1: it stays at its place
		pass
	elif b.has_meta("night"):
		var N := _night(b)
		var lands := float(_lands.get(hid, seconds(LiveFish.ready_hour(hid, "anchovies")) if NewTime.on else INF))
		D = FishTrips.night(N.x, (day_s() + lands if lands < day_s() * 0.2 else N.y) + berth, metres, slides, haul, up, rests)   # home when its fish lands, a little after dawn
	else:
		D = FishTrips.day((_lands[hid] if _lands.has(hid) else _usual(hid)) + berth, metres, who, _nth(b), slides, haul, up, rests)
	if tosses and not D.is_empty() and RopeToss.pace(metres * float(D.share), float(D.home) - float(D.start), float(D.gather)) <= 0.0:   # Y2: too short a way home for the slow glide in: no toss, so it lies there and they tidy up
		D.start -= berth
		D.rests = berth
	if not D.is_empty() and not slides:                        # N35: it loses its way before its place; it sets out so much sooner, and fishes that much less
		ComesIn.ready()
		var spare := float(D.start) - float(D.there) - float(ComesIn.cfg.slows.fishes)
		D.start -= clampf(ComesIn.costs(metres * float(D.share), float(D.pace), "tartana" if BigBoats.kind_of(b) == "tartana" else "gozzo"), 0.0, clampf(spare, 0.0, float(ComesIn.cfg.slows.sooner)))
	if not D.is_empty():
		D["way"] = FishTrips.cut(way, float(D.share))
		D["spot"] = D.way[-1]
	if not old.is_empty() and old.way[0] == way[0]:             # out at sea now: only what is still to come may change
		var t := _now(old)
		if t > float(old.leave) and t < float(old.home) and (D.is_empty() or t > float(old.start) or t > float(D.start)):
			_waiting = true
			return old                                            # (looked at again next frame, until it is home)
		if t > float(old.leave) and t < float(old.home):
			for k in ["leave", "there", "way", "spot", "share", "slide", "gather", "pace"]:
				D[k] = old[k]
			D.start = float(D.home) - float(D.rests) - float(D.up) - (float(old.home) - float(old.rests) - float(old.up) - float(old.start))   # (the same time at the oars; Y2: and what its berth asks for now)
			if float(D.start) < maxf(t, float(D.there)):
				_waiting = true
				return old
			if old.way != way and float(D.share) >= 1.0:              # (drawn again in the middle of its trip, with another way: that one once it is home)
				_waiting = true
				if D == old:
					return old
				b.set_meta("trip", D)
				version += 1
				return D
		elif t >= float(old.home) and not D.is_empty() and t < float(D.home):   # home already: not out again before tomorrow
			_waiting = true
			return old
	b.set_meta("trip", D)
	b.set_meta("trip_for", sig)
	version += 1
	return D


## Y2: seconds from this boat's arrival until its fish is ashore, by where it lies.
func berth_of(b: Node3D) -> float:
	if f.land != "island":
		return Berthing.seconds("ramp" if b.has_meta("ramp") else "")
	var sp: Dictionary = f.moorings().spot(BoatWays.key_of(b))
	return Berthing.seconds("ramp" if sp.is_empty() and b.has_meta("ramp") else Berthing.kind(sp))   # (the boat of a boat ramp has no place of its own at the harbour master's)


## The boats were drawn again (a house got a boat, lost one, was taken away): one that is out goes on from where it is, on the way it had, with
## the same man at the same moment of his stroke. Called before those drawn before are gone.
func carry_on() -> void:
	if not on():
		return
	var out := {}
	for b in f.boats_node.get_children():
		var D: Dictionary = b.get_meta("trip", {})
		if b.is_queued_for_deletion() and not D.is_empty() and _now(D) > float(D.leave) - 40.0 and _now(D) < float(D.home):
			out[BoatWays.key_of(b)] = b
	for b in f.boats_node.get_children():
		var o: Node3D = out.get(BoatWays.key_of(b))
		if b.is_queued_for_deletion() or o == null or (b.get_meta("home") as Vector2).distance_to(o.get_meta("home")) > 0.01:
			continue
		b.set_meta("trip", o.get_meta("trip"))
		b.set_meta("sails", true)
		if b.has_meta("crew") and o.has_meta("crew"):
			(b.get_meta("crew") as GozzoNew).take_over(o.get_meta("crew"))
		if o.has_meta("sailing") and b.has_meta("big_boat"):      # T2: a tartana with the same sail, and the same men at the same work
			SailingBoat.of(b, BoatWays.key_of(b)).take_over(o.get_meta("sailing"))


## The clock in this trip's own seconds: a trip that began last evening goes on past the end of the day.
func _now(D: Dictionary) -> float:
	var t := Coin.clock
	return t + day_s() if t + day_s() <= float(D.home) + 1.0 else t


## When an anchovy boat leaves and (if its fish has no landing) is home, in seconds: the hours of trades.json night_boats as before H1 (Trades.night_phase), each a
## little after the one before it.
func _night(b: Node3D) -> Vector2:
	var N: Dictionary = Trades.cfg.night_boats
	var S := f.fish_hours()
	var e := f.boat_turn(b)
	var a := float(S.out_from) - 0.02 - e
	var z := float(S.back_to) + 0.02 + e
	return Vector2(float(N.from) + inverse_lerp(a, z, float(S.out_from)) * float(N.span), float(N.from) + inverse_lerp(a, z, float(S.back_to)) * float(N.span)) * day_s()


## A house whose fish has no landing today (or with live fish off): home between back_from and back_to of trades.json's day, or at the
## hour the rules would land it.
func _usual(hid: String) -> float:
	if LiveFish.on():
		return seconds(LiveFish.landing_hour(hid))
	var S: Dictionary = Trades.cfg.boats.sail
	return lerpf(float(S.back_from), float(S.back_to), LiveFish.own_share(hid)) * day_s()


## The hours of one boat as BoatRoutes reads them, with "way" and "spot": the same dictionary for the drawing and for the ways laid out.
## late: parts of the day it leaves later (or sooner) than usual; it is home at the same second. sooner: the same for its way home (less than
## 0; only second boats). {} = it stays at home.
func hours(b: Node3D, base: Dictionary, late := 0.0, sooner := 0.0) -> Dictionary:
	var D: Dictionary = b.get_meta("trip") if b.has_meta("trip") else _of(b)   # (look() keeps it up to date)
	if D.is_empty():
		return {}
	var had: Array = b.get_meta("trip_hours", [])               # (asked every frame: made again only when something in it changed)
	if had.size() == 5 and is_same(had[0], D) and had[1] == late and had[2] == sooner and had[3] == day_s():
		return had[4]
	var S := FishTrips.sail(D, day_s(), base)
	S.out_from += late
	S.out_to += late
	S.back_from += sooner
	S.back_to += sooner
	S["way"] = D.way
	S["spot"] = D.spot
	b.set_meta("trip_hours", [D, late, sooner, day_s(), S])
	return S


## How much sooner a second boat of a house may be home, in parts of the day; the first is home when its fish lands.
func sooner(b: Node3D) -> Array:
	var D := _of(b)
	var out := [0.0]
	if D.is_empty() or b.has_meta("night") or _nth(b) == 0:
		return out
	for w in FishTrips.cfg().sooner:
		if float(w) > 0.0 and float(D.start) - float(D.there) - float(w) >= float(FishTrips.cfg().wait_least):
			out.append(snappedf(-float(w) / day_s(), 0.0001))
	return out


static func _nth(b: Node3D) -> int:
	var key := str(b.get_meta("place", "::0"))                  # "fish:<house>:<n>". DEMO-FISH: a drawn house is "zone:12:1", so <n> is the last part, not the third
	return int(key.get_slice(":", key.get_slice_count(":") - 1))


## How much later or sooner it may leave, in parts of the day: it still fishes long enough.
func waits(b: Node3D) -> Array:
	var D := _of(b)
	var out := [0.0]
	if D.is_empty() or b.has_meta("night"):
		return out
	var spare := float(FishTrips.cfg().sooner[-1]) if _nth(b) > 0 else 0.0   # (it may be going home sooner as well)
	for w in FishTrips.cfg().waits:
		if float(w) <= 0.0:
			continue
		if float(D.start) - float(D.there) - float(w) - spare >= float(FishTrips.cfg().fish_least) and float(D.start) - float(D.there) - float(w) >= float(FishTrips.cfg().wait_least):
			out.append(snappedf(float(w) / day_s(), 0.0001))
		if float(D.leave) >= float(w) and float(D.start) - float(D.there) + float(w) <= (NetThrow.fish() if NetThrow.on() else float(FishTrips.cfg().fish)) * 1.25:
			out.append(snappedf(-float(w) / day_s(), 0.0001))
	return out


## For whoever draws the fishing (H2): {"now": is this boat fishing, lying still at its ground, "since", "until": the seconds of the day (as
## Coin.clock; past the end of the day after midnight) between which it does, "clock": the time now in the same count}. {} = no trip.
## It has stopped by "since", and swings round for home from "until" on.
func fishing(b: Node3D) -> Dictionary:
	if not on() or not bool(b.get_meta("sails", false)):
		return {}
	var S := f.boat_hours(b, f.fish_hours())
	if not S.has("way"):
		return {}
	var t := _now(_of(b))
	var since := float(S.out_to) * day_s()
	var until := float(S.back_from) * day_s()
	until -= minf(float(FishTrips.cfg().turn), 0.4 * (until - since))
	return {"now": t >= since and t < until, "since": since, "until": until, "clock": t}


## The catch aboard one boat goes up between these hours of the island's clock (LiveFish.aboard): {"from", "to", "home"}.
func catch_hours(b: Node3D) -> Dictionary:
	var F := fishing(b)
	if F.is_empty():
		return LiveFish.fishing_hours()
	return {"from": NewTime.hour_at(F.since), "to": NewTime.hour_at(F.until), "home": NewTime.hour_at(float(_of(b).home))}


var _asked := {}
## O11 step 1: the same for the number over a boat, which is drawn in every picture: these hours seldom change, so they are asked for every 20th picture.
func catch_hours_lately(b: Node3D) -> Dictionary:
	var now := Engine.get_process_frames()
	var was: Array = _asked.get(b.get_instance_id(), [])
	if was.is_empty() or now - int(was[0]) >= 20:
		if _asked.size() > 200:                                   # (boats that are no longer drawn)
			_asked.clear()
		was = [now, catch_hours(b)]
		_asked[b.get_instance_id()] = was
	return was[1]


## The man and child of a house's boat, or {}: {"man", "child": their clothes, "leave", "home": the seconds they are out}.
func crew(hid: String) -> Dictionary:
	var all: Array = _crews.get(hid.get_slice("#", 0).get_slice("/", 0), [])
	if all.is_empty():
		return {}
	return all[int(hid.get_slice("#", 0).get_slice("/", 1)) % all.size() if hid.contains("/") else 0]   # T3-net: each family has its own boat, or its own half of a tartana's crew


## Who walks ashore for this house from `a` to `b` (seconds of the day)? "crew": the two of the boat (what they carry is their own fish);
## "others": the rest of the family, because the boat is out for some of that time; "": the house has no boat with a crew.
func who_walks(hid: String, a: float, b: float) -> String:
	var c := crew(hid)
	if c.is_empty():
		return ""
	var leave := float(c.leave) + minf(0.0, f.boat_ways().late(str(c.key), "out", 0.0)) * day_s()   # (it may leave sooner, out of another's way)
	if is_instance_valid(c.get("boat")) and c.boat.has_meta("haul"):   # P2: and before that they walk down to it
		leave -= (c.boat.get_meta("haul") as BeachHaulShow).sets_out()
	return "others" if FishTrips.out_then(leave, float(c.home), a, b, day_s()) else "crew"
