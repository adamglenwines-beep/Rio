class_name FixFacts
## FOOD1 (28 Dec 2026): "To fix it" on the Production screen takes its cause from the finder of the first cause (first_cause.gd), in the lines the screen had already (cards.json production.mend): same place, same
## kind of line, no new words. Where the finder is not sure, the line of before stays, unless it is plainly wrong: "Add fishers" where last night food enough was left over, "Build a salting house" where one stands.
## Which line belongs to which cause: cards.json production.mend_by. A cause without a line of its own there leaves the old one.

static var grows := Callable()                                 # GROW1: (town, good) -> WhyGo.grows; given by the field
static var facts := Callable()                                 # town -> what the finder looks at (WhyFacts.of); given by the field, asked only when a good is looked at


## old = what the day's own reasons say (ProdFacts.said). R = the good's line of rows().
static func better(ids: Array, R: Dictionary, old: Dictionary) -> Dictionary:
	var key := str(R.key)
	if not facts.is_valid() or int(R.short) <= 0:
		return old
	if (key == "food" or need_of(key) == "food") and new_ones(ids, float(R.short)):   # WHY2: "Add 1 fisher family" while more fish was caught than all can eat: they came after this morning's shopping
		return {}
	if key == "food":
		return old
	var need := need_of(key)
	if need == "":
		return old
	var g := FirstCause.good_of(need) if need != "food" else GoodsLive.key_of(key)
	var A := {}
	var why := {}
	var enough := true
	var stands := false
	for tid in ids:
		var C: Dictionary = facts.call(int(tid))
		if C.is_empty():
			continue
		for fam in C.fams:
			var one := FirstCause.of(C, fam, need)
			if one.is_empty() or str(one.cause) == "served":
				continue
			var k := "%s|%s|%s" % [one.cause, one.good, one.sure]
			if not why.has(k):
				why[k] = {"n": 0, "one": one}
			why[k].n += 1
		enough = enough and has_enough(C, int(tid), key, need, g)
		var S := FirstCause.supply(C, g)
		stands = stands or float(S.could) > 0.0
	for k in why:                                                 # what holds back the most families
		if A.is_empty() or int(why[k].n) > int(A.n):
			A = why[k]
	if not A.is_empty() and bool(A.one.sure) and (A.one.chain as Array).has(g):
		var L := line(ids, R, A.one, old)
		if not L.is_empty():
			return L
	var was := str(old.get("why", ""))
	if was == "add" and enough or was == "nobody" and stands:
		return {}
	return old


## Of the families without food now, did more than half move in today? Or does nobody go without now, and last night more was left over than was missing?
static func new_ones(ids: Array, short: float) -> bool:
	var n := 0
	var came := 0
	var left := 0.0
	for tid in ids:
		var C: Dictionary = facts.call(int(tid))
		for fam in C.get("fams", []):
			var one := WhyGo.cause(C, fam, "food")
			n += 0 if one.is_empty() else 1
			came += 1 if str(one.get("cause", "")) == "new" else 0
		left += _left(int(tid), NewTime.foods())
	return came * 2 > n or n == 0 and left >= short


## Crates of these foods that were not eaten last night: they lay over, or they spoiled (NUM1: a town let 9 crates of shellfish spoil, and the screen asked for another fisher).
static func _left(tid: int, foods: Array) -> float:
	var n := 0.0
	for good in foods:
		n += _over((Records.days.get(tid, [{}]) as Array)[-1], str(good))
	return n


static func _over(day: Dictionary, good: String) -> float:
	var by: Dictionary = day.get("goods", {}).get(good, {}).get("by", {})
	return float(by.get("kept_out", 0)) + float(by.get("spoiled", 0))


## The line for a sure cause: {} = the screen has none for it.
static func line(ids: Array, R: Dictionary, A: Dictionary, old: Dictionary) -> Dictionary:
	var by: Dictionary = CardKit.cfg.production.mend_by
	var M: Dictionary = CardKit.cfg.production.mend
	var why := str(by.get(str(A.cause), ""))
	if why == "":
		return {}
	var deep: bool = (A.chain as Array).size() > 1
	if deep and why in ["add", "nobody", "bring"]:             # (what it is made from is short)
		why = "no_input"
	if str(old.get("why", "")) == why and why != "no_input":     # (it says so already, with the place it had)
		return old
	if why in ["add", "nobody", "bring"]:
		return ProdFacts.more_of(ids, R)
	if why == "growing":                                        # GROW1
		return ProdFacts.growing(ids, str(R.key))
	var W: Dictionary = M[why]
	var words := str(W.words)
	var pic := str(W.get("pic", R.key))
	var sub := ""
	if why == "no_input":
		var input := str(A.good) if str(A.cause) == "keep_back" else str(A.chain[1])
		words = str(W.reserve if str(A.cause) == "keep_back" else W.words) % Records.name_of(input)
		pic = input
		if words == str(old.get("words", "")):
			return old
	elif why == "stalls":
		sub = str(W.sub) % int(A.n)
	return {"words": words, "pic": pic, "sub": sub, "at": A.at, "n": 0, "waits": why in ["no_carrier", "no_way"], "why": why}


## FIX1 (28 Dec 2026): families go without, and there is nothing the player should build or add for it: then the box said only "Short by 6 families". The reason in a few words instead, as far as it is
## certain (cards.json production.mend_why); "tells" = it is a reason, not something to do. {} = not even that is known.
static func reason(ids: Array, R: Dictionary) -> Dictionary:
	var key := str(R.key)
	var need := "food" if key == "food" else need_of(key)
	if not facts.is_valid() or need == "":
		return {}
	var W: Dictionary = CardKit.cfg.production.mend_why
	var g := GoodsLive.key_of(key) if key != "food" else ""
	var served := 0
	var came := 0                                                  # WHY2: moved in today
	var without := 0
	var lies := false
	var stalls := false
	var could := 0.0
	var fams := 0
	var left := 0.0
	var own := 0.0                                                # WHY2: of it, this very food
	var enough := true
	for tid in ids:
		var C: Dictionary = facts.call(int(tid))
		if C.is_empty():
			continue
		fams += (C.fams as Array).size()
		for fam in C.fams:
			var one := WhyGo.cause(C, fam, need)
			if not one.is_empty():
				without += 1
				served += 1 if str(one.cause) == "served" else 0
				came += 1 if str(one.cause) == "new" else 0
		for food in (NewTime.foods() if need == "food" else [g]):
			could += float(FirstCause.supply(C, food).could)
			for st in FirstCause.stalls(C, food):
				stalls = true
				lies = lies or LiveFish.held_food(C.T, st.key, food) > 0
		if need == "food":
			left += _left(int(tid), NewTime.foods())
			own += _left(int(tid), [g]) if key != "food" else 0.0
		else:
			enough = enough and has_enough(C, int(tid), key, need, g)
	var say := func(what: String, sub := "") -> Dictionary: return {"words": str(W[what]), "pic": key, "sub": sub, "at": null, "n": 0, "why": what, "tells": true}
	if without > 0 and served * 2 > without or without == 0 and fams > 0 and need == "food":                     # (bought since the day was written down)
		return say.call("served")
	if without > 0 and came * 2 > without:
		return say.call("new")
	if need == "food":
		if left >= float(R.short) and left > 0.0:
			return say.call("other_food" if key != "food" and own < left else "food_left", str(W.crates) % int(left))
		if could < fams:
			return say.call("little_food", str(W.enough_for) % [int(could), fams])
	elif float(R.made) > 0.0 and (ProdFacts.trade_of(key) == "" or ProdFacts.makers(ids, key) == 0 and ProdWork.idle(ids, key).is_empty() and float(R.made) < float(R.get("want", 0.0))):      # (NUM1: oil that came by boat: "None left on the stalls" was no reason)
		return say.call("came")
	var stall := str(W.on_stalls if lies else W.none_left) if stalls else ""
	if need != "food" and enough:
		if float(R.get("made", 0.0)) >= float(R.get("want", 0.0)):
			return say.call("enough", stall)
		var B := ProdWork.begun(ids, key)                        # NUM1: not "There are enough makers" beside "Short by 11": what really holds it up
		if not B.is_empty():
			return ProdFacts._begun(B, key)
		var S := ProdWork.idle(ids, key)
		if not S.is_empty():
			return say.call("rested" if str(S.reason) == "enough" else "idle", HouseFacts.cap(str(S.why)))
		return say.call("less", str(W.could) % [int(R.get("made", 0.0)), int(could / ProdFacts.serves(key))])
	return say.call("on_stalls" if lies else "none_left") if stalls else {}


## The need a good meets, by the name the records have for it. "" = no family asks for it (clay, stone).
static func need_of(key: String) -> String:
	if Households.cfg.needs.has(key):
		return key
	if NewTime.foods().has(key):                                # (salted fish is kept in store, but it is eaten)
		return "food"
	for g in Trades.cfg.goods:
		if Trades.cfg.goods[g] is Dictionary and Records.day_key(str(g)) == key:
			return str(Trades.cfg.goods[g].get("need", ""))
	return ""


## Is there as much of it as all the families here take, so that more makers would not help? A food: its makers can feed all, and on each of the last three nights as much food of any kind was left over as families went without.
static func has_enough(C: Dictionary, tid: int, key: String, need: String, g: String) -> bool:
	if need == "food":
		var could := 0.0
		for food in NewTime.foods():
			could += float(FirstCause.supply(C, food).could)
		if could < (C.fams as Array).size():                     # (fewer crates a day than families: more of any food helps)
			return false
		var days: Array = Records.days.get(tid, [])
		for day in days.slice(-3):
			var left := 0.0
			for food in NewTime.foods():
				left += _over(day, str(food))
			if left < ProdFacts.without(days[-1], key):
				return false
		return not days.is_empty()
	var S := FirstCause.supply(C, g)
	if not (S.faults as Array).is_empty() or bool(S.none):
		return false
	var days_: Array = Records.days.get(tid, [])                  # NUM1: enough for all that is wanted, not only for the families that need it: "There are enough makers" stood beside pots that were sold out every day
	return days_.is_empty() or float(S.could) / ProdFacts.serves(key) + maxf(0.0, ProdFacts.num(days_[-1], key, "in") - ProdFacts.num(days_[-1], key, "kept_in")) >= ProdFacts.want(days_[-1], key)


## A maker had none of what it works with, but does the town have enough of it, over what the player keeps back? w: a line of Records.latest_idle.
static func lies_plenty(w: Dictionary) -> bool:
	var b := Towns.book(int(w.get("town", 0)))
	var input := str(w.get("input", ""))
	if input == "" or not Routes.stored(input):
		return false
	FirstCause.ready()
	return Limits.usable(b.get("reserves", {}), input, int(b.get("stock", {}).get(input, 0))) >= maxi(int(FirstCause.num("plenty")), int(b.get("reserves", {}).get(input, 0)))
