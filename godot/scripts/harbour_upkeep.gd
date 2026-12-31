class_name HarbourUpkeep
extends RefCounted
## MASON1: what a year wears off a town's piers, quays and breakwalls, and who mends it. Rules only (top half) and what they ask the field (below); numbers in data/harbour_upkeep.json.
## In the town's book under "mend": {"stone", "wood": still to mend, "days": sunrises since it began}. Not there = the harbour is whole.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/harbour_upkeep.json"))


## What a year wears off a harbour of so much stone and wood.
static func wear(built: Dictionary) -> Dictionary:
	ready()
	if int(built.stone) < int(cfg.from_stone):
		return {"stone": 0, "wood": 0}
	return {"stone": roundi(float(built.stone) * float(cfg.stone)), "wood": roundi(float(built.wood) * float(cfg.wood))}


## How many families of stonemasons so big a harbour wants.
static func wanted(built: Dictionary) -> int:
	ready()
	return ceili(float(built.stone) / float(cfg.per_family)) if int(built.stone) >= int(cfg.from_stone) else 0


## One sunrise. spring = the year begins; men = the families that mend. Takes stone and wood from book.stock and returns {"stone", "wood": taken, "said": "" / "slow" / "mended"}.
static func step(book: Dictionary, built: Dictionary, men: int, spring: bool) -> Dictionary:
	ready()
	var out := {"stone": 0, "wood": 0, "said": ""}
	if int(built.stone) < int(cfg.from_stone):               # taken away, or never big: nothing to mend
		book.erase("mend")
		return out
	if spring:
		var w := wear(built)
		var M: Dictionary = book.get("mend", {"stone": 0, "wood": 0, "days": 0})
		for g in ["stone", "wood"]:
			M[g] = mini(int(M[g]) + int(w[g]), 2 * int(w[g]))      # (never more than two years' worth, however long nobody came)
		book["mend"] = M
	if not book.has("mend"):
		return out
	var D: Dictionary = book.mend
	var can := men * int(cfg.a_day)
	for g in ["stone", "wood"]:
		var n := mini(mini(int(D[g]), can), maxi(0, int(book.stock.get(g, 0))))
		out[g] = n
		D[g] = int(D[g]) - n
		can -= n
	var was := slow(book)
	D.days = int(D.days) + 1
	if int(D.stone) + int(D.wood) <= 0:
		book.erase("mend")
		out.said = "mended"
	elif not was and slow(book):
		out.said = "slow"
	return out


## Is this town's harbour worn, so that boats unload slower?
static func slow(book: Dictionary) -> bool:
	ready()
	return book.has("mend") and int(book.mend.days) >= int(cfg.late)


## Unloading takes so many times as long in this town.
static func times(book: Dictionary) -> float:
	return float(cfg.slower) if slow(book) else 1.0


# ---------------------------------------------------------------- the field

## The stone and wood that stand in a town's piers, quays and breakwalls.
static func built_in(services: Array, tid: int) -> Dictionary:
	var out := {"stone": 0, "wood": 0}
	for s in services:
		if not str(s.kind) in ["pier", "quay", "breakwall"] or int(s.get("town", 0)) != tid or s.has("site"):
			continue
		var c: Dictionary = s.get("paid", {})
		if c.is_empty():
			c = Piers.cost(int(s.get("n", 1)), false) if str(s.kind) == "pier" else Breakwall.cost(Breakwall.length(s.pts)) if str(s.kind) == "breakwall" and s.has("pts") else Quay.cost(float(s.get("area", 0.0)))
		for g in out:
			out[g] += int(c.get(g, 0))
	return out


## The homes whose family mends now: {plot id: true}: those without a trade, no boatwright and no lighthouse keeper, nearest to the harbour. {} while there is nothing to mend.
static func masons(f, tid: int) -> Dictionary:
	var out := {}
	if not Towns.book(tid).has("mend"):
		return out
	var at := []
	for s in f.services:
		if str(s.kind) in ["pier", "quay", "breakwall"] and int(s.get("town", 0)) == tid and not s.has("site"):
			at.append(s.at as Vector2 if s.has("at") else s.pts[0] as Vector2)
	var F := Lighthouse.free_homes(f, tid)
	var ids: Array = F.homes.keys().filter(func(id): return not Lighthouse.keeps(f, id))
	var far := {}
	for id in ids:
		far[id] = at.map(func(p): return (F.homes[id] as Vector2).distance_to(p)).min() if not at.is_empty() else INF
	ids.sort_custom(func(a, b): return float(far[a]) < float(far[b]))
	for id in ids.slice(0, mini(int(F.n), wanted(built_in(f.services, tid)))):
		out[id] = true
	return out


## Does a new year begin with this day? (Not with the first of the game: nothing is a year old then.)
static func spring(d: int) -> bool:
	return d > 1 and (d - 1) % TownBook.per_year() == 0


## The lines for the card of a pier, a quay or a breakwall: pictures and numbers.
static func lines(f, tid: int) -> Array:
	var F := facts(f, tid)
	if F.is_empty():
		return []
	var W: Dictionary = cfg.words
	if int(F.stone) + int(F.wood) == 0:
		return [{"icon": "stone", "words": str(W.whole)}]
	var out := [{"icon": "stone", "words": str(W.due) % [int(F.stone), int(F.wood)], "bad": bool(F.slow)},
		{"icon": "families", "words": str(W.masons) % [int(F.men), int(F.want)], "bad": int(F.men) < int(F.want)}]
	if bool(F.slow):
		out.append({"icon": "pier", "words": str(W.worn), "bad": true})
	return out


## A sunrise in a town. Returns what to tell the player, or "".
static func day(f, tid: int, spring: bool) -> String:
	ready()
	var book := Towns.book(tid)
	var built := built_in(f.services, tid)
	if spring and not book.has("mend") and int(built.stone) >= int(cfg.from_stone):
		book["mend"] = {"stone": 0, "wood": 0, "days": 0}       # (so that somebody is asked for on the first morning too)
	var o := step(book, built, masons(f, tid).size(), spring)
	for g in ["stone", "wood"]:
		if int(o[g]) > 0:
			Stock.take(book, g, int(o[g]), "harbour_mend", true)
			Records.note(tid, g, "harbour_mend", int(o[g]))
	match str(o.said):
		"slow":
			return str(cfg.words.slow) % [str(book.name), int(book.mend.stone), int(book.mend.wood)]
		"mended":
			return str(cfg.words.mended) % str(book.name)
	return ""


## For the card: {"stone", "wood": still to mend, "men", "want", "slow"}; {} = this harbour is too small to need any.
static func facts(f, tid: int) -> Dictionary:
	var want := wanted(built_in(f.services, tid))
	if want == 0:
		return {}
	var M: Dictionary = Towns.book(tid).get("mend", {})
	return {"stone": int(M.get("stone", 0)), "wood": int(M.get("wood", 0)), "men": masons(f, tid).size(), "want": want, "slow": slow(Towns.book(tid))}
