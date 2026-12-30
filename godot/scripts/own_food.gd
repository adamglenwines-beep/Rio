class_name OwnFood
## FOOD1 (29 Dec 2026): a family that makes food (fishers, gatherers, lemon growers, bakers) used to put a crate of its own in its larder every day. The larder was always full of that, so it never went to a
## stall and could never have "2 or 3 kinds of food". Now a family that asks for more than one kind keeps a crate of its own only on the days that kind is good for its variety, or when its larder is empty. On
## the other days its crate goes to the town with the rest of the catch (unless old crates of it still lie there: then it makes one less) and it fetches one of another kind: one for one, so the town eats as much as before. Rules only, no drawing.
##
## In the day's plan (LiveFish): a landing's "swap" = {family: how many kinds it asks for}, a shopper's "own" = {"kinds", "goods" (what it makes itself)}. Who is not named there lives as before.

static var on := true                                          # (off: as it was before, only for comparing: tests/qa/food_days.gd --old)


## Written into a town's plan once its landings and shoppers are known. asks = {family: how many kinds of food it asks for}.
static func plan(P: Dictionary, asks: Dictionary) -> void:
	if not on:
		return
	var makes := {}                                            # family -> the foods it makes
	for L in P.landings:
		if not _sells(L):
			continue
		for f in L.own:
			if int(asks.get(f, 1)) > 1:
				(makes.get_or_add(f, []) as Array).append(str(L.get("good", "fish")))
	var may := {}
	for S in P.shoppers:
		if not makes.has(S.fam):
			continue
		var others: Array = LiveFish._options(S).filter(func(o): return not (makes[S.fam] as Array).has(str(o.get("good", ""))))
		if others.is_empty():                                    # (no other food within its reach: it goes on eating its own)
			continue
		S["options"] = others
		S["stall"] = str(others[0].stall)
		S["eff"] = float(others[0].eff)
		S["own"] = {"kinds": int(asks[S.fam]), "goods": makes[S.fam]}
		may[S.fam] = int(asks[S.fam])
	for L in P.landings:
		var swap := {}
		for f in L.get("own", []):
			if may.has(f) and _sells(L):
				swap[f] = may[f]
		if not swap.is_empty():
			L["swap"] = swap


## Does what is landed here reach a store house or a stall? (What nobody fetches the family eats itself.)
static func _sells(L: Dictionary) -> bool:
	return NewTime.foods().has(str(L.get("good", "fish"))) and str(L.get("to", "")) != "" and not is_inf(float(L.get("eff", INF)))


## Does this family keep a crate of its own food today?
static func keeps(T: Dictionary, f: String, good: String, kinds: int) -> bool:
	var n := LiveFish._larder_n(T, f)
	if n <= 0:
		return true
	if n >= LiveFish.larder_size():
		return false
	for b in T.larder[f]:
		if int(b[0]) > 0 and LiveFish.food_of(b) == good:
			return false
	var ate: Array = T.get("ate_log", {}).get(f, [])
	return not ate.slice(-(kinds - 1)).has(good)


## What is landed comes ashore: the families that do not keep theirs today send it on with the rest.
static func share(T: Dictionary, L: Dictionary) -> void:
	var gave := []
	for f in L.get("swap", {}):
		if (L.own as Array).has(f) and not keeps(T, str(f), str(L.get("good", "fish")), int(L.swap[f])):
			gave.append(f)
	if L.has("garden"):                                       # VEG1: beside its own trade a family can have more than it eats: with a full larder this crate goes on too (or, where nobody fetches it, is not picked)
		var full := (L.own as Array).filter(func(f): return not gave.has(f) and LiveFish._larder_n(T, str(f)) >= LiveFish.larder_size())
		if not full.is_empty() and str(L.get("to", "")) == "":
			L["own"] = (L.own as Array).filter(func(f): return not full.has(f))
		else:
			gave.append_array(full)
	if gave.is_empty():
		return
	L["own"] = (L.own as Array).filter(func(f): return not gave.has(f))
	L["gave"] = gave
	L["n"] = int(L.n) + mini(gave.size(), maxi(0, gave.size() - old_left(T, str(L.get("good", "fish")))))


## What it wants most of the stalls: as any family (LiveFish.wanted_foods), but a kind that lies in its larder already comes last: a second crate of that would be eaten two days running.
static func wants(T: Dictionary, S: Dictionary, want: Array) -> Array:
	if not S.has("own"):
		return want
	var has := []
	for b in T.larder.get(S.fam, []):
		if int(b[0]) > 0:
			has.append(LiveFish.food_of(b))
	return want.filter(func(g): return not has.has(g)) + want.filter(func(g): return has.has(g))


## So many crates of a food still lie about from an earlier day. With that much there the family makes that much less: it would only rot.
static func old_left(T: Dictionary, good: String) -> int:
	var n := 0
	for k in T.places:
		for b in T.places[k]:
			n += int(b[0]) if LiveFish.food_of(b) == good and int(b[1]) < int(T.day) else 0
	return n


## Does it stay at home because its own crate is still to come today, and that is the kind it needs? (Else it would fetch one, and there would be no place for its own.) n = what it has.
static func waits(T: Dictionary, S: Dictionary, n: int) -> bool:
	if n <= 0 or not S.has("own"):
		return false
	return (S.own.goods as Array).any(func(g): return keeps(T, str(S.fam), str(g), int(S.own.kinds)))
