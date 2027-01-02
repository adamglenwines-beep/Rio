class_name ProdFacts
extends RefCounted
## UI2 (28 Dec 2026): the numbers of the production screen, read from the towns' records (records.gd) when it asks. Nothing is drawn here and nothing is kept.
## One way of counting for every good, in the good's own units:
##   made   = what its makers made and what was brought in that day (not what was still there from the day before);
##   wanted = what was taken (used at home, bought, used by workshops, sent away) and what was missed;
##   missed = what the families that went without it would have taken.
## NUM1 (31 Dec 2026): `want` is THE number for "wanted": the list, the graph, the chain and the top bar all read it here, so for the same good in the same week they cannot differ. How many families
## need it and how many of them got it (asked, without) is another thing and is never called "wanted": other families buy a good they do not need yet as soon as there is some.


## One number of a day's entry: a side ("made"), a reason ("kept_in") or a tally ("wanted"). "food" = every food together.
static func num(e: Dictionary, key: String, field: String) -> float:
	if key == "food":
		return Records._food_sum(e, field)
	var E = e.goods.get(key)
	if E == null:
		return 0.0
	return float(E[field]) if (E as Dictionary).has(field) else float((E.by as Dictionary).get(field, 0))


## So many families does one piece serve (plain cloth: 20).
static func serves(key: String) -> float:
	var G = Trades.cfg.goods.get(key)
	return maxf(1.0, float(G.get("serves", 1))) if G is Dictionary and bool(G.get("kept", false)) else 1.0


static func made(e: Dictionary, key: String) -> float:
	return num(e, key, "made") + num(e, key, "in") - num(e, key, "kept_in") - _salted(e, key, "salting_made")


static func taken(e: Dictionary, key: String) -> float:
	return num(e, key, "used") + num(e, key, "out") - num(e, key, "kept_out") - _salted(e, key, "salting")


## NUM1: of all food together: fish that becomes salted fish is neither used up nor made anew ("All food: wanted" went 125, 181, 123 from week to week).
static func _salted(e: Dictionary, key: String, how: String) -> float:
	return num(e, key, how) if key == "food" else 0.0


static func missed(e: Dictionary, key: String) -> float:
	return ceilf(without(e, key) / serves(key))


## NUM1: how much of it was wanted that day: what was taken, and what those who went without would have taken.
static func want(e: Dictionary, key: String) -> float:
	return taken(e, key) + missed(e, key)


## NUM1: families go without although there was as much of it as was wanted: it did not reach them. Of a food: of any food, as any would do.
static func barred(e: Dictionary, key: String) -> bool:
	if without(e, key) <= 0.0:
		return false
	var k := "food" if Records.is_food(key) else key
	return made(e, k) + num(e, k, "kept_in") + num(e, k, "start") >= want(e, k)


## NUM1: who wanted it: {"families", "workshops", "away", "missed"}: together that is `want`.
static func who_wants(ids: Array, key: String) -> Dictionary:
	var out := {"families": 0.0, "workshops": 0.0, "away": 0.0, "missed": 0.0}
	for e in last(ids):
		var fams := num(e, key, "eaten") + num(e, key, "bought")
		out.families += fams
		out.workshops += num(e, key, "used") - fams - _salted(e, key, "salting")
		out.away += num(e, key, "out") - num(e, key, "kept_out")
		out.missed += missed(e, key)
	return out


## How many families wanted it. Not for a stored good that has a day good of its own beside it: what families want of wood is firewood, and that is another line.
static func asked(e: Dictionary, key: String) -> float:
	return 0.0 if other(key) and e.goods.has(Records.day_key(key)) else num(e, key, "wanted")


static func other(key: String) -> bool:
	return Routes.stored(key) and Trades.cfg.goods.get(key) is Dictionary and Records.day_key(key) != key and not Records.is_food(key)


## How many families went without.
static func without(e: Dictionary, key: String) -> float:
	var a := asked(e, key)
	return 0.0 if a <= 0.0 else maxf(0.0, a - num(e, key, "got"))


## The towns' newest entries (a town founded later or gone quiet has none for the day).
static func last(ids: Array) -> Array:
	var out := []
	var day := 0
	for t in ids:
		var l: Array = Records.days.get(int(t), [])
		if not l.is_empty():
			day = maxi(day, int(l[-1].day))
	for t in ids:
		var l: Array = Records.days.get(int(t), [])
		if not l.is_empty() and int(l[-1].day) == day:
			out.append(l[-1])
	return out


## The keys the list has lines for: all food first, then by level or A to Z.
static func keys(ids: Array, sort: String) -> Array:
	var k := Records.keys(ids)
	if RealCarry.on and not k.has("food") and k.any(func(x): return Records.is_food(str(x))):
		k.push_front("food")                                       # RC5: every food added together
	var by := {}
	for x in k:
		by[x] = [0 if str(x) == "food" else 1, level(str(x), k) if sort == "level" else 0, ProductionUI._title(str(x)).to_lower()]
	k.sort_custom(func(a, b): return by[a] < by[b])
	return k


## The housing level that first asks for it (99 = none).
static func level(key: String, among: Array) -> int:
	return 99 if other(key) and among.has(Records.day_key(key)) else ProductionUI.level_of(key)


## How many families stand idle because they have none of it to work with.
static func waiting(ids: Array, key: String) -> int:
	var n := 0
	for w in Records.latest_idle(ids):
		if str(w.get("input", "")) == key and not bool(w.get("soft", false)):
			n += maxi(1, int(w.get("n", 1)))
	return n


static var held := Callable()                                   # (town) -> {key: how much of it there is at this moment} (NUM1: also of what does not keep: last night's 0 stood beside full stalls all day); given by the game


## The lines of the list: [{"key", "level", "made", "want", "store", "missed", "short" (families), "barred" (they go without although enough was there), "trouble", "stopped"}].
static func rows(ids: Array, keys_: Array) -> Array:
	var now := last(ids)
	var stopped := {}                                             # P3: a real stoppage (not just a smaller yield) marks the good
	for e in now:
		for w in e.get("idle", []):
			if not bool(w.get("soft", false)):
				stopped[str(w.get("key", w.get("good", "")))] = true
				if str(w.get("input", "")) != "":
					stopped[str(w.input)] = true
	var there := ids.map(func(t): return held.call(int(t))) if held.is_valid() else []
	var out := []
	for k in keys_:
		var key := str(k)
		var r := {"key": key, "level": level(key, keys_), "made": 0.0, "want": 0.0, "store": 0.0, "missed": 0.0, "short": 0.0, "asked": 0.0}
		var kept_from := 0.0
		for e in now:
			r.made += made(e, key)
			r.short += without(e, key)
			r.missed += missed(e, key)
			r.want += want(e, key)
			r.asked += asked(e, key)
			kept_from += without(e, key) if barred(e, key) else 0.0
			r.store += num(e, key, "stock") if Records.is_stored(key) else num(e, key, "kept_out")
		r["barred"] = kept_from * 2.0 > r.short                    # (of several towns: for most of those who go without)
		if held.is_valid() and (Records.is_stored(key) or there.all(func(T): return bool(T["*live"]))):   # WHY2: what lies there now, as the bar at the top has it: the week's end said 0 beside its 2
			r.store = 0.0
			for T in there:
				r.store += float(T.get(key, 0))
		r["stopped"] = stopped.has(key) or key == "food" and stopped.keys().any(func(g): return Records.is_food(str(g)))
		r["trouble"] = bool(r.stopped) or r.short > 0.0 or (Records.is_stored(key) and key != "coin" and r.store <= 0.0 and a_day(ids, key, "taken", 7) > 0.0)
		out.append(r)
	return out


## The last `days` days of a good over these towns, oldest first: {"first": day, "n", and for each of "made", "want", "missed", "short", "asked", "got", "lost", "store": [numbers]}.
static func over(ids: Array, key: String, days: int) -> Dictionary:
	var out := {"first": 1, "n": 0}
	const WHAT := ["made", "want", "missed", "short", "asked", "got", "lost", "store"]
	for w in WHAT:
		out[w] = []
	var newest := 0
	var oldest := 1 << 30
	for t in ids:
		var l: Array = Records.days.get(int(t), [])
		if not l.is_empty():
			newest = maxi(newest, int(l[-1].day))
			oldest = mini(oldest, int(l[0].day))
	if newest == 0:
		return out
	var first := maxi(maxi(1, oldest), newest - days + 1)
	var n := newest - first + 1
	out.first = first
	out.n = n
	for w in WHAT:
		(out[w] as Array).resize(n)
		(out[w] as Array).fill(0.0)
	var stored := Records.is_stored(key)
	for t in ids:
		var l: Array = Records.days.get(int(t), [])
		for k in range(l.size() - 1, -1, -1):
			var e: Dictionary = l[k]
			var i := int(e.day) - first
			if i < 0:
				break
			if key != "food" and not e.goods.has(key):
				continue
			out.made[i] += made(e, key)
			out.short[i] += without(e, key)
			out.missed[i] += missed(e, key)
			out.want[i] += want(e, key)
			out.asked[i] += asked(e, key)
			out.got[i] += num(e, key, "got")
			out.lost[i] += num(e, key, "lost")
			out.store[i] += num(e, key, "stock") if stored else num(e, key, "kept_out")
	return out


## On average a day over the last days ("made" or "taken").
static func a_day(ids: Array, key: String, what: String, days: int) -> float:
	var sum := 0.0
	var most := 0
	for t in ids:
		var l: Array = Records.days.get(int(t), [])
		most = maxi(most, mini(days, l.size()))
		for k in range(maxi(0, l.size() - days), l.size()):
			sum += made(l[k], key) if what == "made" else taken(l[k], key)
	return sum / maxf(1.0, float(most))


## How long what is stored lasts, in days, at the last week's use (-1 = nobody uses it).
static func lasts(ids: Array, key: String, store: float) -> float:
	var use := a_day(ids, key, "taken", 7)
	return -1.0 if use <= 0.0 else store / use


## The trade that makes a good: its key in trades.json, "" if none does (it comes by boat).
static func trade_of(key: String) -> String:
	for t in Trades.cfg.trades:
		var T = Trades.cfg.trades[t]
		if T is Dictionary and (str(T.get("makes", "")) == key or str(T.get("good", "")) != "" and Records.day_key(str(T.good)) == key or (T.get("also") is Dictionary and str(T.also.good) == key)):
			return str(t)
	for w in Works.cfg.get("works", {}):
		if (Works.cfg.works[w].get("makes", {}) as Dictionary).has(key):
			return str(w)
	return "lime_kiln" if key == "lime" else ""


static func job_of(trade: String) -> String:
	return str(Trades.cfg.trades[trade].job).replace(" (placeholder)", "").to_lower()


## What would mend it, as far as the game knows: {"words", "pic", "sub", "at" (a place to look, or null), "n" (families idle, or loads waiting), "waits": bool}. {} = nothing known.
## R = the good's line of rows(). The reasons are the ones its makers and stalls gave that day; the words are in cards.json -> production -> mend.
## FOOD1: that is what the day's own reasons say (said); the finder of the first cause (FixFacts) puts it right where it knows better.
static func mend(ids: Array, R: Dictionary) -> Dictionary:
	var fix := FixFacts.better(ids, R, said(ids, R))
	if not fix.is_empty() or int(R.short) <= 0:
		return fix
	fix = FixFacts.reason(ids, R)                                # FIX1: nothing to do for the player, but why they went without is said
	return fix if not fix.is_empty() or not bool(R.get("barred", false)) else {"words": str(CardKit.cfg.production.mend_why.enough), "pic": str(R.key), "sub": "", "at": null, "n": 0, "why": "enough", "tells": true}


static func said(ids: Array, R: Dictionary) -> Dictionary:
	var key := str(R.key)
	var short := int(R.short)
	if short <= 0 and not bool(R.stopped):
		return {}
	var M: Dictionary = CardKit.cfg.production.mend
	var own := {}                                                 # reason -> what was said
	for w in Records.latest_idle(ids):
		if not Records._same(str(w.get("key", w.get("good", ""))), key):
			continue
		var why := str(w.reason)
		var own_limit := why == "store_full" and short > 0           # the player's own limit: worth saying only when families go without
		if bool(w.get("soft", false)) and not own_limit or not M.has(why):
			continue
		if str(w.get("id", "")).begins_with("route"):
			why = "route"
		if why == "no_input" and FixFacts.lies_plenty(w):             # FOOD1: hundreds of it lie in store, and what he keeps back is not in the way: it is not for want of it
			continue
		if not own.has(why):
			own[why] = {"n": 0, "at": w.get("at"), "input": str(w.get("input", "")), "town": int(w.town)}
		own[why].n += maxi(1, int(w.get("n", 1)))
	var now := last(ids)
	var spare := 0.0                                              # made, but it did not reach the families
	for e in now:
		spare += num(e, key, "lost") + (num(e, key, "kept_out") if Keeping.rests(key) else 0.0)
	var plenty := short > 0 and spare >= float(short)
	var road := ["no_way", "no_carrier", "out_of_reach", "no_workers", "route"]
	var pick := ""
	for why in own:
		if plenty and not road.has(why):
			continue
		if pick == "" or int(own[why].n) > int(own[pick].n):
			pick = str(why)
	if pick != "":
		var o: Dictionary = own[pick]
		var W: Dictionary = M[pick]
		var words := str(W.words)
		var pic := str(W.get("pic", ""))
		if pick == "no_input":
			var b := Towns.book(int(o.town))
			if Limits.reserve(b, o.input) > 0 and int(b.stock.get(o.input, 0)) > 0:   # it is there, but kept back
				words = str(W.reserve)
			words = words % Records.name_of(o.input)
			pic = str(o.input)
		return {"words": words, "pic": pic if pic != "" else key, "sub": "", "at": o.at, "n": int(o.n), "waits": pick in ["no_carrier", "no_way"], "why": pick}
	if short <= 0:
		return {}
	if plenty:
		return {"words": str(M.stalls.words), "pic": str(M.stalls.pic), "sub": str(M.stalls.sub) % int(spare), "at": null, "n": 0, "why": "stalls"}
	return {} if bool(R.get("barred", false)) else more_of(ids, R)      # (NUM1: enough is made and does not reach them: never "Add 2 potter families")


## FOOD1: "Add a %s family" with the word in it: "a potter", "an olive grower".
static func one_more(line: String, word: String) -> String:
	return (line.replace(" a %s", " an %s") if word.left(1).to_lower() in ["a", "e", "i", "o", "u"] else line) % word


## More of it has to be made (or brought): how many families, of which trade.
static func more_of(ids: Array, R: Dictionary) -> Dictionary:
	var key := str(R.key)
	var short := int(R.short)
	var M: Dictionary = CardKit.cfg.production.mend
	if key == "food":                                             # (any food would do: which one is his to choose)
		return {}
	var fams := 0
	var amount := 0
	for m in Records.latest_who(ids, key, "makers"):
		if int(m.n) > 0:
			fams += int(m.n)
			amount += int(m.amount)
	var trade := trade_of(key)
	var B := ProdWork.begun(ids, key)                           # NUM1: who has only just begun does not show in the numbers yet
	fams -= int(B.get("among", 0))                               # (they stand among last week's makers, but had made nothing)
	if fams <= 0 or amount <= 0:
		if not B.is_empty():
			return _begun(B, key)
		var S := ProdWork.idle(ids, key)
		if not S.is_empty():                                     # NUM1: somebody would make it, but stands idle: never "Add a potter family"
			return {"words": str(M.idle.words), "pic": maker_pic(key), "sub": HouseFacts.cap(str(S.why)), "at": S.at, "n": 0, "why": "idle", "tells": true}
		var wait := growing(ids, key)                            # GROW1
		if not wait.is_empty():
			return wait
		if float(R.made) > 0.0:                                      # (a works makes it, or it comes by boat: how much more would do is not known)
			return {}
		if key == Gardens.good():
			return {"words": Gardens.words("more"), "pic": key, "sub": "", "at": null, "n": 0, "why": "garden"}
		if trade == "":
			return {"words": str(M.bring.words), "pic": "tartana", "sub": "", "at": null, "n": 0, "why": "bring"}
		return {"words": one_more(str(M.nobody.words), job_of(trade)) if Trades.cfg.trades.has(trade) else one_more(str(M.nobody.works), trade.replace("_", " ")), "pic": maker_pic(key), "sub": "", "at": null, "n": 0, "why": "nobody"}
	if key == Gardens.good():                                    # VEG1: no trade makes it, but the filled gaps
		return {"words": Gardens.words("more"), "pic": key, "sub": "", "at": null, "n": 0, "why": "garden"}
	if trade == "" or not Trades.cfg.trades.has(trade):
		return {}
	var per := float(amount) / float(fams) * serves(key)
	var add := int(ceilf(float(short) / per)) - int(B.get("n", 0))
	if add <= 0:
		return _begun(B, key)
	return {"words": str(M.add.words) % [add, job_of(trade), "y" if add == 1 else "ies"], "pic": maker_pic(key), "sub": str(M.add.sub) % roundi(per), "at": null, "n": 0, "why": "add", "add": add}


## NUM1: enough of them have begun: when their work shows.
static func _begun(B: Dictionary, key: String) -> Dictionary:
	return {"words": str(CardKit.cfg.production.mend.begun.words), "pic": maker_pic(key), "sub": ProdWork.begun_words(B), "at": null, "n": 0, "why": "begun", "tells": true}


## GROW1: the good comes from trees that still grow on his terraces: how long it takes, and that it can be bought until then. {} = no, or some bear all already.
static func growing(ids: Array, key: String) -> Dictionary:
	if not FixFacts.grows.is_valid():
		return {}
	var best := {}
	var buys := false
	for tid in ids:
		var G: Dictionary = FixFacts.grows.call(int(tid), key)
		if not G.is_empty() and (best.is_empty() or bool(G.more) and not bool(best.more) or bool(G.more) == bool(best.more) and int(G.left) < int(best.left)):
			best = G
		var B := Towns.book(int(tid))
		buys = buys or TradePost.brings(TradePost.of(B), key) and not (TradePost.of(B).import as Dictionary).has(key)
	if best.is_empty():
		return {}
	var W: Dictionary = CardKit.cfg.production.mend.growing
	var words := str(W.more) % int(best.left) if bool(best.more) else str(W.one) if int(best.left) == 1 else str(W.words) % int(best.left)
	return {"words": words, "pic": key, "sub": str(W.buy) if buys and not bool(best.more) else "", "at": best.at, "n": 0, "why": "growing"}


## The picture for who makes it.
static func maker_pic(key: String) -> String:
	var t := trade_of(key)
	return t if t != "" and CardKit.pic(t) != null else key


## How many families made it on the last day.
static func makers(ids: Array, key: String) -> int:
	var n := 0
	for m in Records.latest_who(ids, key, "makers"):
		n += int(m.n)
	return n


## Issue 13 (O11: trip by trip): how a good was carried on the last day: {"own", "porter", "mule", "cart", "waited"}.
static func carried(ids: Array, key: String) -> Dictionary:
	var sum := {"own": 0, "porter": 0, "mule": 0, "cart": 0, "waited": 0}
	for tid in ids:
		var D := CarryNow.last_day(CarryNow.town(int(tid)))
		for good in D.get("good", {}):
			if Records._same(str(good), key):
				for k in D.good[good]:
					sum["porter" if k == "dock" else k] += int(D.good[good][k])
		for good in D.get("late", {}):
			if Records._same(str(good), key):
				sum.waited += int(D.late[good])
	return sum


## Why it is as it is: numbered, each with the day it began, places to go to and whether it is trouble: [{"words", "places", "hard", "day"}]. O = over().
static func causes(ids: Array, key: String, O: Dictionary) -> Array:
	var out := []
	var W: Dictionary = CardKit.cfg.words.production
	var many := ids.size() > 1
	var start := -1
	for i in int(O.n):
		if O.asked[i] > 0.0:
			start = i
			break
	if start >= 0 and O.asked[-1] > O.asked[start]:                # more families want it than did
		var rise := 0.0
		var at := start
		for i in range(start + 1, int(O.n)):
			if O.asked[i] - O.asked[i - 1] > rise:
				rise = O.asked[i] - O.asked[i - 1]
				at = i
		var more := int(O.asked[-1] - O.asked[start])
		out.append({"words": str(W.more_want) % [more, "y" if more == 1 else "ies", "s" if more == 1 else "", int(O.first) + start], "places": [], "hard": false, "day": int(O.first) + at})
	var by := {}                                                   # the same words from several houses make one line with several places
	for w in Records.latest_idle_for(ids, key):
		var text := Records.idle_words(w) + ((" (%s)" % str(Towns.book(int(w.town)).name)) if many else "")
		if not by.has(text):
			by[text] = {"words": text, "places": [], "hard": false, "day": Records.idle_since(w)}
			out.append(by[text])
		var c: Dictionary = by[text]
		if w.has("at"):
			c.places.append(w.at)
		c.hard = bool(c.hard) or not bool(w.get("soft", false))
		c.day = mini(int(c.day), Records.idle_since(w))
	return out


## Who made it ("in") or where it went ("out") on the last day: [{"words", "places"}].
static func people(ids: Array, key: String, way: String) -> Array:
	var out := []
	var many := ids.size() > 1
	for g in Records.latest_who(ids, key, "makers" if way == "in" else "users"):
		out.append({"words": str(g.words).replace(" (placeholder)", "") + ((" (%s)" % str(Towns.book(int(g.town)).name)) if many else ""), "places": g.places})
	if way == "in" and out.is_empty():                             # NUM1: not "Nobody" while somebody stands idle
		var S := ProdWork.idle(ids, key)
		if not S.is_empty():
			out.append({"words": str(S.words), "places": [S.at] if S.at is Vector2 else []})
	var n := out.size()
	var by := Records.latest_by(ids, key)
	for reason in Records.cfg.reasons:
		var side := str(Records.cfg.reasons[reason].side)
		if int(by.get(reason, 0)) <= 0 or (side in ["made", "in"]) != (way == "in") or n > 0 and reason in (["made", "outpost"] if way == "in" else ["workshops"]):
			continue
		out.append({"words": "%d %s" % [int(by[reason]), Records.why_words(str(reason), key)], "places": []})
	return out
