class_name FixFacts
## FOOD1 (29 Dec 2026): "To fix it" on the Production screen takes its cause from the finder of the first cause (first_cause.gd), in the lines the screen had already (cards.json production.mend): same place, same
## kind of line, no new words. Where the finder is not sure, the line of before stays, unless it is plainly wrong: "Add fishers" where last night food enough was left over, "Build a salting house" where one stands.
## Which line belongs to which cause: cards.json production.mend_by. A cause without a line of its own there leaves the old one.

static var facts := Callable()                                 # town -> what the finder looks at (WhyFacts.of); given by the field, asked only when a good is looked at


## old = what the day's own reasons say (ProdFacts.said). R = the good's line of rows().
static func better(ids: Array, R: Dictionary, old: Dictionary) -> Dictionary:
	var key := str(R.key)
	if not facts.is_valid() or int(R.short) <= 0 or key == "food":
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
				left += float(day.get("goods", {}).get(food, {}).get("by", {}).get("kept_out", 0))
			if left < ProdFacts.without(days[-1], key):
				return false
		return not days.is_empty()
	var S := FirstCause.supply(C, g)
	return (S.faults as Array).is_empty() and not bool(S.none)


## A maker had none of what it works with, but does the town have enough of it, over what the player keeps back? w: a line of Records.latest_idle.
static func lies_plenty(w: Dictionary) -> bool:
	var b := Towns.book(int(w.get("town", 0)))
	var input := str(w.get("input", ""))
	if input == "" or not Routes.stored(input):
		return false
	FirstCause.ready()
	return Limits.usable(b.get("reserves", {}), input, int(b.get("stock", {}).get(input, 0))) >= maxi(int(FirstCause.num("plenty")), int(b.get("reserves", {}).get(input, 0)))
