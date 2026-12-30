class_name HarbourSite
extends RefCounted
## W1 (plots, checks and cliffs run, 24 Dec 2026): a quay, pier or breakwall begun before the town has all its stone and wood.
## Rules only: what a site wants, how the town's materials are shared out each day, how far it is. plot_field asks and pays;
## harbour_site_view.gd draws. Numbers and words in data/harbour_site.json.
##
## A begun quay, pier or breakwall is the placed thing it will be, with "site": {"price": {"stone", "wood", "coin"}, "stone", "wood",
## "coin": what was put in so far, "stone_from": where that stone is from (Origins), "days", "came": yesterday's load, "why": why
## nothing came, "why_who": what had it instead, "why_n": how much is kept}. A town being founded has a "site" too, without a "price": every rule that leaves out a site leaves out both, and
## what is meant for new towns alone asks Founding.is_site.
##
## HARB1 (30 Dec 2026, Adam: "I want it to take a long time to build the harbour and breakwall etc"): every quay, pier and breakwall is a site now, also when all its stone
## lies in store. Its "pace" = how much of the whole the masons lay in one sunrise; they go on through the daylight as long as they have stone and wood (laid()). What is
## carried to it lies in the roped yard beside it (BuildLive's crates, "yard": where), and goes in ("stone", "wood") only as the masons fetch it. "was", "t0" = so much was laid at that moment, "due", "fast" = where they would be had they never waited, and whether they hurry.

const GOODS := ["stone", "wood"]             # what may come later; coin is paid when it is begun

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/harbour_site.json"))


static func on() -> bool:
	ready()
	return bool(cfg.on)


static func is_one(s: Dictionary) -> bool:
	return s.has("site") and (s.site as Dictionary).has("price")


static func begin(price: Dictionary, pace_ := 0.0) -> Dictionary:
	var out := {"price": {"stone": int(price.get("stone", 0)), "wood": int(price.get("wood", 0)), "coin": int(price.get("coin", 0))},
		"stone": 0, "wood": 0, "coin": int(price.get("coin", 0)), "since": now(), "stone_from": {}, "days": 0, "came": {}, "why": ""}
	if pace_ > 0.0:
		out.merge({"pace": pace_, "was": 0.0, "t0": now()})
	return out


## ---- HARB1: how long the masons take

## Metres of a quay (along its edge), a pier (its deck) or a breakwall.
static func metres(s: Dictionary) -> float:
	match str(s.kind):
		"quay": return Quay.length(s.pts)
		"breakwall": return Breakwall.length(s.pts)
		"pier": return Piers.length(int(s.get("n", 1)))
	return 0.0


## How much of a whole one of so many metres they lay in one sunrise, 0 to 1. 0 = this kind has no pace (all that is brought is laid the same day, as before).
static func pace(kind: String, long: float) -> float:
	ready()
	var per := float(cfg.masons.metres.get(kind, 0.0)) if bool(cfg.masons.on) else 0.0
	return 0.0 if per <= 0.0 else minf(1.0 / float(cfg.masons.least), per / maxf(0.1, long))


## Sunrises for a whole one of so many metres, if stone and wood never run out. 0 = it has no pace.
static func sunrises(kind: String, long: float) -> int:
	var p := pace(kind, long)
	return 0 if p <= 0.0 else maxi(1, ceili(1.0 / p - 0.2))


static func paced(site: Dictionary) -> bool:
	return float(site.get("pace", 0.0)) > 0.0


## Sunrises until it is finished, if stone and wood come in time.
static func left(s: Dictionary) -> int:
	return maxi(1, ceili((1.0 - float(laid(s)[0])) / float(s.site.pace) - 0.02))


## "3 sunrises"
static func sunrise_words(n: int) -> String:
	ready()
	return str(cfg.words.sunrise) if n == 1 else str(cfg.words.sunrises) % n


## What a drawing tool says of the time ("" = it stands at once): "4 sunrises of work. "
static func time_words(kind: String, m: float) -> String:
	if pace(kind, m) <= 0.0:
		return ""
	return str(cfg.words.takes) % sunrise_words(sunrises(kind, m))


## The last lines of its card: how long still, what the masons wait for, and whether the water is calmer already.
static func left_words(s: Dictionary) -> String:
	if not paced(s.site):
		return ""
	var t := PackedStringArray([str(cfg.words.left) % sunrise_words(left(s))])
	if idle(s):
		var few := GOODS.filter(func(g): return int(s.site.get(g, 0)) < int(s.site.price.get(g, 0)))
		if not few.is_empty():
			t.append(str(cfg.words.waits) % " and ".join(few))
	if str(s.kind) == "breakwall" and ready_stretch(s) > 0:
		t.append(str(cfg.words.calm))
	return "\n".join(t)


## Have they nothing left to lay (and it is not finished)?
static func idle(s: Dictionary) -> bool:
	var L := laid(s)
	return float(L[0]) < 1.0 and float(L[0]) >= float(L[1]) - 0.0001


## {good: n} they need so that `share_` of it can be laid, less what they have.
static func need_for(site: Dictionary, share_: float) -> Dictionary:
	var out := {}
	for g in GOODS:
		var n := ceili(float(int(site.price.get(g, 0))) * minf(1.0, share_) - 0.0001) - int(site.get(g, 0))
		if n > 0:
			out[g] = n
	return out


## What is to be carried to it now: of a long work only what the masons lay in the next sunrises (`ahead`), so that the town keeps its stone and its carriers for the rest.
static func asks(s: Dictionary) -> Dictionary:
	var short_ := lacks(s.site)
	if not paced(s.site):
		return short_
	var out := {}
	var next_ := need_for(s.site, float(laid(s)[0]) + float(cfg.masons.ahead) * float(s.site.pace))
	for g in next_:
		var n := mini(int(short_.get(g, 0)), int(next_[g]) - on_way(s.site, g))
		if n > 0:
			out[g] = n
	return out


## What the masons fetch from the yard now, of what lies there: {good: n}. A little at a time, so that what is not laid is still there to be given back.
static func fetches(s: Dictionary, lies: Dictionary) -> Dictionary:
	var out := {}
	var L := laid(s)
	var a := float(cfg.masons.fetch) * float(s.site.pace)
	if float(L[1]) - float(L[0]) > a * 0.5:                    # (they have enough by them)
		return out
	var n := need_for(s.site, float(L[0]) + a)
	for g in n:
		if int(lies.get(g, 0)) > 0:
			out[g] = mini(int(n[g]), int(lies[g]))
	return out


## The share of its length that is finished from side to side, and works: 0 to 1. The last metres before that are where they are at work.
static func ready_share(s: Dictionary) -> float:
	if not is_one(s) or not paced(s.site):
		return 0.0 if s.has("site") else 1.0
	var x := float(laid(s)[0])
	match str(s.kind):
		"breakwall":
			var lead := WallLaying.lead_of(metres(s))
			return clampf((x - lead) / (1.0 - lead), 0.0, 1.0)
		"quay":
			QuayLaying.ready()
			var R: Array = QuayLaying.cfg.ready
			return clampf((x - float(R[0])) / (float(R[1]) - float(R[0])), 0.0, 1.0)
	return 0.0


## The same in stretches of some metres (masons.stretch): what the calm behind it goes by, so that this is not worked out again for every stone.
static func ready_stretch(s: Dictionary) -> float:
	ready()
	var x := ready_share(s)
	var n := maxf(1.0, roundf(metres(s) / float(cfg.masons.stretch)))
	return floorf(x * n + 0.0001) / n


## What of it calms the water: itself when finished, the finished stretch while it is being built, or {}.
static func calms(s: Dictionary) -> Dictionary:
	if not s.has("site"):
		return s
	if not is_one(s) or not paced(s.site) or not str(s.kind) in ["breakwall", "quay"]:
		return {}
	var x := ready_stretch(s)
	if x <= 0.0:
		return {}
	var out := s.duplicate()
	out.erase("site")
	if str(s.kind) == "breakwall":
		out["pts"] = cut_line(s.pts, x)
	else:
		out.merge(cut_quay(s, x, bool(s.site.get("far_end", false))), true)
	return out


## ---- N11 (28 Dec 2026, Adam: "It takes one game day from the moment its goods are there"): a boat ramp. It is paid for when it is placed, so nothing is
## carried to it: its site has "secs", how long the masons take, and is finished when they are over. Rules and carriers leave it alone (waits()).

static func begin_timed(price: Dictionary, secs: float) -> Dictionary:
	var out := begin(price)
	for g in GOODS:
		out[g] = int(out.price[g])
	out.merge({"was": 0.0, "t0": now(), "secs": maxf(1.0, secs)}, true)
	return out


static func timed(s: Dictionary) -> bool:
	return is_one(s) and (s.site as Dictionary).has("secs")


## Is it one that still wants goods day by day?
static func waits(s: Dictionary) -> bool:
	return is_one(s) and not (s.site as Dictionary).has("secs")


static func timed_over(s: Dictionary) -> bool:
	return timed(s) and now() >= float(s.site.t0) + float(s.site.secs) - 0.001


## Seconds of daylight from the beginning of the game to a moment: the masons rest at night. (Any whole day has the same number of them.)
static func light(t: float) -> float:
	var day_ := float(Coin.cfg.rent.every_seconds)
	var share_ := float(Coin.cfg.day.night_from)
	return (floorf(t / day_) * share_ + minf(fposmod(t, day_) / day_, share_)) * day_


## How far one is as it is told to the player, 0 to 1.
static func far(site: Dictionary) -> float:
	return float(laid({"site": site})[0]) if site.has("secs") else share(site)


## The materials that are short: {good: [needed, there]}; {} = it can be built at once.
static func short(price: Dictionary, stock: Dictionary) -> Dictionary:
	var out := {}
	for g in GOODS:
		if int(price.get(g, 0)) > int(stock.get(g, 0)):
			out[g] = [int(price[g]), int(stock.get(g, 0))]
	return out


## What it still wants: {good: n}, only what is wanted.
static func wants(site: Dictionary) -> Dictionary:
	var out := {}
	for g in GOODS:
		var n := int(site.price.get(g, 0)) - int(site.get(g, 0))
		if n > 0:
			out[g] = n
	return out


## O11 step 6: how much of what it wants is set aside for it, on its way, or lies there and is built in at dawn: site.coming = {good: n}.
static func on_way(site: Dictionary, good := "") -> int:
	var n := 0
	for g in GOODS:
		n += int(site.get("coming", {}).get(g, 0)) if good == "" or good == g else 0
	return n


## What it still lacks: what it wants less what is on its way.
static func lacks(site: Dictionary) -> Dictionary:
	var out := {}
	var want := wants(site)
	for g in want:
		if int(want[g]) > on_way(site, g):
			out[g] = int(want[g]) - on_way(site, g)
	return out


static func done(site: Dictionary) -> bool:
	return wants(site).is_empty()


## How far it is, 0 to 1: a pier with all its wood and no stone cannot be begun, so the material that lags counts.
static func share(site: Dictionary) -> float:
	var least := 1.0
	for g in GOODS:
		if int(site.price.get(g, 0)) > 0:
			least = minf(least, float(int(site.get(g, 0))) / float(int(site.price[g])))
	return least


## The same in the steps it is drawn in (0 to steps).
static func step(site: Dictionary) -> int:
	ready()
	return floori(share(site) * float(cfg.steps) + 0.0001)


## The share of it that stands (a pier, a breakwall; of a quay, laid stone by stone, see laid()).
static func stands(site: Dictionary) -> float:
	return float(step(site)) / float(cfg.steps)


## ---- K-quay (26 Dec 2026): how much of a quay is to be SEEN laid. share() stays what the rules go by. What comes at dawn is laid stone by stone over
## that day: "was" = the share that stood when it came, "t0" = when that was. A finished quay whose last stones are still being laid
## has "laying": {"was", "t0", "secs", "far_end"}. Both are kept in the save; nothing changes them in between, so nothing is worked out again for them.

static var _latest := 0.0                     # time never runs backwards here (the day's number and its clock do not change in the same moment)


## Seconds at normal speed since the game began.
static func now() -> float:
	_latest = maxf(_latest, float(Records.today) * float(Coin.cfg.rent.every_seconds) + Coin.clock)
	return _latest


static func reset() -> void:
	_latest = 0.0


## So much of it stood when what is there now came.
static func lay_from(site: Dictionary, was: float) -> void:
	if paced(site):                                            # HARB1: how far they would be by now had they never waited for stone (one sunrise at the most): as long as they are behind that they work faster
		var due := float(site.get("due", 0.0)) + float(site.pace) * (light(now()) - light(float(site.t0))) / _light_day()
		site["due"] = clampf(due, was, minf(1.0, was + float(site.pace)))
		site["fast"] = float(site.due) - was > 0.02 * float(site.pace)
	site["was"] = was
	site["t0"] = now()


## The seconds of daylight in which they lay one sunrise's work.
static func _light_day() -> float:
	QuayLaying.ready()
	return float(QuayLaying.cfg.day_share) * float(Coin.cfg.day.night_from) * float(Coin.cfg.rent.every_seconds)


## The last stones of a quay that the rules count as finished: `was` of it stood before.
static func last_part(area: float, was: float, far_end: bool) -> Dictionary:
	QuayLaying.ready()
	var Q: Dictionary = QuayLaying.cfg
	return {"was": was, "t0": now(), "secs": clampf(area * float(Q.per_m2), float(Q.whole_secs[0]), float(Q.whole_secs[1])) * (1.0 - was), "far_end": far_end}


## Seconds (at normal speed) in which the masons lay what came at dawn: most of the daylight, whatever the length of the day.
static func day_secs() -> float:
	QuayLaying.ready()
	return float(QuayLaying.cfg.day_share) * float(Coin.cfg.day.night_from) * float(Coin.cfg.rent.every_seconds)


## [how much of it is laid by now, how much of it may be laid, how much is laid in a second, how much was laid when what came last came, 0 to 1 how far they are with that].
static func laid(s: Dictionary) -> Array:
	QuayLaying.ready()
	if timed(s):                                               # N11
		var t0 := float(s.site.t0)
		var long := maxf(1.0, light(t0 + float(s.site.secs)) - light(t0))
		var on_ := clampf((light(now()) - light(t0)) / long, 0.0, 1.0)
		return [on_, 1.0, 1.0 / long, 0.0, on_]
	if is_one(s) and paced(s.site):                            # HARB1: so much each hour of daylight, until what they have is laid
		var have := share(s.site)
		var stood := minf(float(s.site.was), have)
		var per := float(s.site.pace) / _light_day() * (float(cfg.masons.catch_up) if s.site.get("fast", false) else 1.0)
		var is_ := clampf(stood + per * (light(now()) - light(float(s.site.t0))), stood, have)
		return [is_, have, per, stood, 1.0 if have - stood < 0.000001 else (is_ - stood) / (have - stood)]
	var L: Dictionary = s.site if is_one(s) else s.get("laying", {})
	if L.is_empty():
		return [1.0, 1.0, 1.0, 1.0, 1.0]
	var to := share(s.site) if is_one(s) else 1.0
	var secs := maxf(1.0, day_secs() if is_one(s) else float(L.secs))
	var was := minf(float(L.get("was", to)), to)
	var far := clampf((now() - float(L.get("t0", 0.0))) / secs, 0.0, 1.0)
	return [lerpf(was, to, far), to, (to - was) / secs, was, far]


## Is a quay that counts as finished still being laid?
static func still_laid(s: Dictionary) -> bool:
	return s.has("laying") and now() < float(s.laying.t0) + float(s.laying.secs)


## What lies there and is not built in yet: {good: n}.
static func heap(site: Dictionary) -> Dictionary:
	var out := {}
	for g in GOODS:
		var n := int(site.get(g, 0)) - floori(float(int(site.price.get(g, 0))) * stands(site) + 0.0001)
		if n > 0:
			out[g] = n
	return out


## What a town can spare of each material: its stock less what its houses wait for or, where that is more, what the player lets it keep.
static func spare(stock: Dictionary, houses: Dictionary, keeps := {}) -> Dictionary:
	var out := {}
	for g in GOODS:
		out[g] = maxi(0, int(stock.get(g, 0)) - maxi(int(houses.get(g, 0)), int(keeps.get(g, 0))))
	return out


## The materials of which the player lets the town keep more than its houses want: {good: how many it keeps}.
static func kept(houses: Dictionary, keeps: Dictionary) -> Dictionary:
	var out := {}
	for g in GOODS:
		if int(keeps.get(g, 0)) > int(houses.get(g, 0)):
			out[g] = int(keeps[g])
	return out


## One day at a town's sites, the first begun first. left = spare() of the town (what is taken goes off it).
## Each site's "came" and "why" are set. Returns one {good: n} for each site.
## why: "" / "no_stock" / "houses" / "keeps" / "first", for the first material it wants. names = what each is called: the card says
## which of them had the material that day. kept_ = kept(): the materials the player's own reserve holds back.
## want_ = for each what it is to have now ({} = all it lacks). HARB1: what lies in a yard and waits for the masons is no load of today's carriers.
static func day(sites: Array, stock: Dictionary, left_: Dictionary, names := [], kept_ := {}, want_ := []) -> Array:
	ready()
	var out := []
	var may := {}
	var gone := {}                                             # a material somebody before has taken some of -> their names
	for g in GOODS:
		may[g] = int(cfg.a_day)
		for site in sites:                                       # (O11 step 6: what was set aside before and is not built in yet counts)
			may[g] = maxi(0, int(may[g]) - on_way(site, g) + (int(site.get("lies", {}).get(g, 0)) if paced(site) else 0))
	for i in sites.size():
		var site: Dictionary = sites[i]
		site.days = int(site.get("days", 0)) + 1
		site["came"] = {}
		site["why"] = ""
		site.erase("why_who")
		var want: Dictionary = lacks(site) if want_.is_empty() else want_[i]
		for g in want:
			var n := mini(int(want[g]), mini(int(left_[g]), int(may[g])))
			var why := ""
			if n <= 0:
				why = "first" if gone.has(g) else ("no_stock" if int(stock.get(g, 0)) <= 0 else ("keeps" if kept_.has(g) else "houses"))
			if n > 0:
				site.came[g] = n
				left_[g] = int(left_[g]) - n
				may[g] = int(may[g]) - n
				var who: Array = gone.get(g, [])
				if i < names.size() and not who.has(names[i]):
					who.append(names[i])
				gone[g] = who
			elif str(site.why) == "":
				site["why"] = why
				site["why_good"] = g
				if why == "first":
					site["why_who"] = " and the ".join(PackedStringArray(gone[g]))
				elif why == "keeps":
					site["why_n"] = int(kept_[g])
		if not (site.came as Dictionary).is_empty():
			site["why"] = ""
		out.append((site.came as Dictionary).duplicate())
	return out


## What comes back when it is taken away unfinished: the usual share of what was put in. HARB1: what the masons have not laid yet comes back whole.
static func back(site: Dictionary, part: float) -> Dictionary:
	var out := {}
	for g in ["wood", "stone", "coin"]:
		var all := int(site.get(g, 0))
		var in_ := all
		if paced(site) and g != "coin":
			in_ = mini(all, ceili(float(int(site.price.get(g, 0))) * float(laid({"site": site})[0]) - 0.0001))
		out[g] = floori(in_ * part) + all - in_
	return out


## "120 stone and 14 wood" of {good: n}.
static func words(goods: Dictionary) -> String:
	var parts := PackedStringArray()
	for g in GOODS:
		if int(goods.get(g, 0)) > 0:
			parts.append("%d %s" % [int(goods[g]), g])
	return " and ".join(parts) if not parts.is_empty() else "nothing"


## What the tools say when only materials are short ("" = nothing is).
static func short_words(price: Dictionary, stock: Dictionary, town: String) -> String:
	if not on():
		return ""
	var S := short(price, stock)
	if S.is_empty():
		return ""
	var there := PackedStringArray()
	for g in S:
		there.append(str(S[g][1]) if S.size() == 1 else "%d %s" % [S[g][1], g])
	return str(cfg.words.short) % [words(price if S.size() > 1 else {S.keys()[0]: S.values()[0][0]}), town, " and ".join(there)]


static func colour() -> Color:
	ready()
	var c: Array = cfg.colour
	return Color(c[0], c[1], c[2], c[3])


## The card of one: `name` = what it is, `town` = whose.
static func card(site: Dictionary, name: String, town: String, rest := "") -> String:      # (rest = its last lines, for what is no quay)
	ready()
	var W: Dictionary = cfg.words
	var t := PackedStringArray([str(W.head) % [name, floori(far(site) * 100.0)]])
	if site.has("secs"):                                       # N11: nothing is brought to it
		t.append(str(W.timed))
		return "\n".join(t)
	var want := wants(site)
	for g in GOODS:
		if int(site.price.get(g, 0)) > 0:
			t.append(str(W["in"]) % [str(g).capitalize(), int(site.get(g, 0)), int(site.price[g]), int(want.get(g, 0))])
	if int(site.price.get("coin", 0)) > 0:
		t.append(str(W.coin) % int(site.price.coin))
	if BuildLive.orders.has(str(site.get("key", ""))):         # O11 step 8: what is put by, on its way and lies there stands under this, crate by crate (CarryRows)
		if rest != "":
			t.append(rest)
		return "\n".join(t)
	if on_way(site) > 0:
		t.append(str(W.on_way) % words(site.coming))
	if int(site.get("days", 0)) <= 0:
		t.append(str(W.today))
	elif not (site.get("came", {}) as Dictionary).is_empty():
		t.append(str(W.came) % words(site.came))
	elif why_words(site, town) != "":                          # (O11 step 6: no reason: today's has just been set aside)
		t.append(str(W.none) % why_words(site, town))
	t.append(str(W.rest) % int(cfg.a_day) if rest == "" else rest)
	return "\n".join(t)


static func why_words(site: Dictionary, town: String) -> String:
	var W: Dictionary = cfg.words
	var g := str(site.get("why_good", "stone"))
	match str(site.get("why", "")):
		"no_stock": return str(W.why_no_stock) % [g, town]
		"houses": return str(W.why_houses) % [town, g]
		"keeps": return str(W.why_keeps) % [town, int(site.get("why_n", 0)), g]
		"first": return str(W.why_first) % str(site.get("why_who", ""))
	return ""


## ---- how much of it stands

## The first `share_` of a line, end to end.
static func cut_line(pts: Array, share_: float) -> Array:
	var go := Breakwall.length(pts) * share_
	var out := [pts[0]]
	for i in range(1, pts.size()):
		var d := (pts[i - 1] as Vector2).distance_to(pts[i])
		if d >= go:
			if go > 0.01:
				out.append((pts[i - 1] as Vector2).move_toward(pts[i], go))
			break
		out.append(pts[i])
		go -= d
	return out


## The part of a quay's paving behind the first `share_` of its edge: {"poly", "pts", "turns"}, or {}. It is cut across from the edge
## straight in to the back of the paving. far_end = it is begun from the other end of its edge.
static func cut_quay(s: Dictionary, share_: float, far_end := false) -> Dictionary:
	if share_ <= 0.0:
		return {}
	if share_ >= 1.0:
		return {"poly": s.poly, "pts": s.pts, "turns": s.get("turns", [])}
	var pts: Array = (s.pts as Array).duplicate()
	var bends: Array = s.get("turns", [])
	if far_end:
		pts.reverse()
		bends = bends.map(func(t): return pts.size() - 1 - int(t))
		bends.reverse()
	var line := cut_line(pts, share_)
	if line.size() < 2:
		return {}
	var turns: Array = bends.filter(func(t): return int(t) < line.size() - 1)
	var ring := PackedVector2Array(s.poly)
	if Geometry2D.is_polygon_clockwise(ring):
		ring.reverse()
	var a: Vector2 = line[-1]
	var along := (line[-2] as Vector2).direction_to(a)
	var into := along.orthogonal()
	if not Geometry2D.is_point_in_polygon(a + into * 0.3, ring):
		into = -into
	var far := INF
	var hit := Vector2.ZERO
	for i in ring.size():
		var h = Geometry2D.segment_intersects_segment(a + into * 0.2, a + into * 60.0, ring[i], ring[(i + 1) % ring.size()])
		if h != null and a.distance_to(h) < far:
			far = a.distance_to(h)
			hit = h
	if is_inf(far):
		return {}
	var knife := PackedVector2Array([a - into * 0.4 - along * 0.005, a - into * 0.4 + along * 0.005, hit + into * 0.02 + along * 0.005, hit + into * 0.02 - along * 0.005])
	var first := (pts[0] as Vector2).lerp(pts[1], minf(0.1, 0.02))
	var best := PackedVector2Array()
	var near := INF
	for q in Geometry2D.clip_polygons(ring, knife):              # the piece its beginning is on
		if Geometry2D.is_polygon_clockwise(q) or q.size() < 3 or Quay.size(q) < 0.5:
			continue
		var d := Quay.away(Array(q), first)
		if d < near - 0.001:
			near = d
			best = q
	if best.size() < 3:
		return {}
	if far_end:
		line.reverse()
		turns = turns.map(func(t): return line.size() - 1 - int(t))
		turns.reverse()
	return {"poly": Array(best), "pts": line, "turns": turns}
