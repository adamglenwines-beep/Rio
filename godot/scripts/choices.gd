class_name Choices
extends RefCounted
## O12 (28 Dec 2026): what the player has decided about carrying in a town: where goods go, where they come from, and who may carry them. ONE table, kept in the town's book (and saved with it), and only this
## file reads or writes it. The map (Deliver to, the pills on the arrows), a house's card and a store house's card all ask and set it here and keep nothing of their own. Rules only, no drawing.
##
##   book.choices = {"to":    {place: {good: [places]}},      Deliver to    (good "" = whatever it has)
##                   "from":  {place: {good: [places]}},      Supplied by
##                   "never": {place: [places]},              this store house never supplies these
##                   "who":   {good: {"from>to": {"porter" / "mule" / "cart": 1 (prefer) or -1 (forbid)}}}}
##
## Only what he has changed stands in it. No entry = as the town does it by itself: the nearest that can, and everybody may carry. Always lists: he may pick several, the nearest of them is used.
## Places go by where they stand (CarryNow.by_spot: "store:12.0,33.5"; a maker is "land:<house>"), so that nothing shifts when buildings come and go.

const KINDS := ["porter", "mule", "cart"]
const FREE := ["site", "aside", "quay"]                      # building sites, what is put by for them, and the quay are supplied whatever is picked: a pick is about stores, stalls, workshops and makers


static func of(book: Dictionary) -> Dictionary:
	return book.get("choices", {})


## Has he changed anything in this town?
static func any(book: Dictionary) -> bool:
	return not of(book).is_empty()


## The name of a store house, stall or salting house by where it stands.
static func name_at(kind: String, at: Vector2) -> String:
	return CarryNow.by_spot(kind + ":0", at)


# ---------------------------------------------------------------- where to, and where from

## The places he has picked. side: "to" (Deliver to) or "from" (Supplied by). [] = none: the nearest that can.
static func picked(book: Dictionary, side: String, place: String, good := "") -> Array:
	var P: Dictionary = of(book).get(side, {}).get(place, {})
	return P.get(good, P.get("", []))


## Picks one more place (on), or takes it off the list again.
static func pick(book: Dictionary, side: String, place: String, good: String, other: String, on := true) -> void:
	var all := _table(book, side)
	var L: Array = (all.get_or_add(place, {}) as Dictionary).get_or_add(good, [])
	if on and not L.has(other):
		L.append(other)
	elif not on:
		L.erase(other)
	_clean(book)


## This one and no other; "" = none, the nearest again.
static func only(book: Dictionary, side: String, place: String, good: String, other: String) -> void:
	clear(book, side, place, good)
	if other != "":
		pick(book, side, place, good, other)


static func clear(book: Dictionary, side: String, place: String, good := "") -> void:
	(_table(book, side).get(place, {}) as Dictionary).erase(good)
	_clean(book)


## Everything picked for this place, whatever the good.
static func clear_place(book: Dictionary, side: String, place: String) -> void:
	_table(book, side).erase(place)
	_clean(book)


## A store house that is never to supply this stall.
static func stops(book: Dictionary, place: String, other: String) -> bool:
	return (of(book).get("never", {}).get(place, []) as Array).has(other)


static func set_stop(book: Dictionary, place: String, other: String, on: bool) -> void:
	var L: Array = _table(book, "never").get_or_add(place, [])
	if on and not L.has(other):
		L.append(other)
	elif not on:
		L.erase(other)
	_clean(book)


## May this good go from here to there? Both sides must agree: what is picked at one end, and what is picked at the other.
static func allows(book: Dictionary, good: String, from: String, to: String) -> bool:
	if not any(book):
		return true
	if stops(book, from, to):
		return false
	if FREE.has(from.get_slice(":", 0)) or FREE.has(to.get_slice(":", 0)):
		return true
	var A := picked(book, "to", _maker(from), good)
	var B := picked(book, "from", to, good)
	return (A.is_empty() or A.has(to)) and (B.is_empty() or B.has(_maker(from)))


## Of the places this good could go to, those it may go to; whoever has picked this very place as his supplier comes first (a pick is stronger than "the nearest"). options: names, or lists that begin with a name.
static func targets(book: Dictionary, good: String, from: String, options: Array) -> Array:
	if not any(book):
		return options
	var out := options.filter(func(o): return allows(book, good, from, _name(o)))
	var asked := out.filter(func(o): return picked(book, "from", _name(o), good).has(_maker(from)))
	return asked + out.filter(func(o): return not asked.has(o))


## Of the places it could come from, those it may come from.
static func sources(book: Dictionary, good: String, to: String, options: Array) -> Array:
	return options if not any(book) else options.filter(func(o): return allows(book, good, _name(o), to))


## Does anything he picked concern where this maker's goods go? (Else the town decides, and nobody need look.)
static func steers(book: Dictionary, place: String) -> bool:
	return of(book).get("to", {}).has(place) or not (of(book).get("from", {}) as Dictionary).is_empty()


static func _name(o: Variant) -> String:
	return str(o[0]) if o is Array else str(o)


## A maker is one place, whatever he makes: "land:<house>#wine" -> "land:<house>".
static func _maker(place: String) -> String:
	return place.get_slice("#", 0) if place.begins_with("land:") else place


# ---------------------------------------------------------------- who may carry

## The name of a way as it stands in the table, from an arrow's: without "#cart", and without the route or voyage at a quay.
static func way_key(key: String) -> String:
	var ends := key.trim_suffix("#cart").split(">")
	for i in ends.size():
		if ends[i].begins_with("quay:"):
			ends[i] = ends[i].get_slice("#", 0)
	return ">".join(ends)


## What he has set for this good on this way: {"porter": -1, "cart": 1}; {} = nothing.
static func may(book: Dictionary, good: String, key: String) -> Dictionary:
	return of(book).get("who", {}).get(good, {}).get(way_key(key), {})


## state: 1 prefer, 0 allow, -1 forbid.
static func set_may(book: Dictionary, good: String, key: String, kind: String, state: int) -> void:
	var W: Dictionary = (_table(book, "who").get_or_add(good, {}) as Dictionary).get_or_add(way_key(key), {})
	if state == 0:
		W.erase(kind)
	else:
		W[kind] = state
	_clean(book)


## Back to normal: this way, or ("") every way of this good.
static func clear_may(book: Dictionary, good: String, key := "") -> void:
	var W := _table(book, "who")
	if key == "":
		W.erase(good)
	else:
		(W.get(good, {}) as Dictionary).erase(way_key(key))
	_clean(book)


## Would somebody still go if this kind were forbidden here? can: the kinds that could go this way today, whatever he has set ({"porter": true, "mule": false, ...}). The last one cannot be forbidden.
static func is_last(set_: Dictionary, kind: String, can: Dictionary) -> bool:
	return not KINDS.any(func(k): return k != kind and bool(can.get(k, false)) and int(set_.get(k, 0)) >= 0)


## One click on a picture: allow, prefer, forbid, allow. Returns [the new state, whether it shakes: the last one cannot be forbidden and goes on to allow].
static func next(set_: Dictionary, kind: String, can: Dictionary) -> Array:
	match int(set_.get(kind, 0)):
		0:
			return [1, false]
		1:
			return [0, true] if is_last(set_, kind, can) else [-1, false]
	return [0, false]


# ---------------------------------------------------------------- buildings that go

## This building is taken away: nothing names it any more. Whoever had picked only this one has the nearest again.
static func gone(book: Dictionary, place: String) -> void:
	tidy(book, func(p: String) -> bool: return p != place)


## Everything about places that no longer stand is forgotten. stands(name) -> bool.
static func tidy(book: Dictionary, stands: Callable) -> void:
	if not any(book):
		return
	for side in ["to", "from"]:
		var S := _table(book, side)
		for p in S.keys():
			if not stands.call(str(p)):
				S.erase(p)
				continue
			for g in S[p]:
				S[p][g] = (S[p][g] as Array).filter(func(o): return stands.call(str(o)))
	var N := _table(book, "never")
	for p in N.keys():
		N[p] = (N[p] as Array).filter(func(o): return stands.call(str(o))) if stands.call(str(p)) else []
	var W := _table(book, "who")
	for g in W:
		for k in (W[g] as Dictionary).keys():
			if not stands.call(str(k).get_slice(">", 0)) or not stands.call(str(k).get_slice(">", 1)):
				(W[g] as Dictionary).erase(k)
	_clean(book)


static func _table(book: Dictionary, side: String) -> Dictionary:
	return (book.get_or_add("choices", {}) as Dictionary).get_or_add(side, {})


## Nothing empty stays in the table: no entry is what "as the town does it" looks like.
static func _clean(book: Dictionary) -> void:
	var C := of(book)
	for side in C.keys():
		for p in (C[side] as Dictionary).keys():
			if C[side][p] is Dictionary:
				for g in (C[side][p] as Dictionary).keys():
					if C[side][p][g].is_empty():
						C[side][p].erase(g)
			if C[side][p].is_empty():
				C[side].erase(p)
		if C[side].is_empty():
			C.erase(side)
	if C.is_empty():
		book.erase("choices")
