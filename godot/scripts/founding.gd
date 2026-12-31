class_name Founding
## Founding a second town (T2). Rules only: nothing here draws.
## The first well founds its town at once (W1). A well placed when a town already exists starts
## as a construction site that wants stone and coin. Carriers bring both from the old town along
## the lanes, a little each day; with no lane between them nothing moves. When everything is in,
## the town is founded, a few families with no job move over from the old town, and they bring
## a small stock of food. Numbers in data/towns.json -> founding.
## START1 (30 Dec 2026): every new town begins with a small store of stone and wood (founding.store). The first town has it from the start; for a later one it is brought to the site with the well's own stone,
## and is the new town's stock the moment it is founded. So it always comes out of the old town's stock.

const GOODS := ["stone", "wood", "coin"]        # what a site wants, in this order

## F1: who is still to move, the food they brought and how many have moved are kept in the new
## town's own book (towns.gd): "due", "food", "moved".


static func cfg() -> Dictionary:
	Towns.ready()
	return Towns.cfg.founding


## Is this a town being founded? (W1: a quay, pier or breakwall that is still being built has a "site" too: HarbourSite.)
static func is_site(s: Dictionary) -> bool:
	return s.has("site") and not HarbourSite.is_one(s)


static func new_site() -> Dictionary:
	return {"stone": 0, "wood": 0, "coin": 0, "days": 0}


## START1: the store a new town begins with: {"stone", "wood"}.
static func store() -> Dictionary:
	var S: Dictionary = cfg().get("store", {})
	return {"stone": maxi(0, int(S.get("stone", 0))), "wood": maxi(0, int(S.get("wood", 0)))}


## START1: how many homes that store pays for, after the free ones. (`tid`: the first town's own is little, normal or double: GameStart.)
static func store_homes(tid := -1) -> int:
	Play.ready()
	var S := GameStart.store() if tid == 0 else store()
	var cost: Dictionary = Play.home_cost(int(Play.cfg.home_cost.free_families))
	var n := 1 << 30
	for g in cost:
		if int(cost[g]) > 0:
			n = mini(n, int(S.get(g, 0)) / int(cost[g]))
	return 0 if n == 1 << 30 else n


## All that a new town's site wants: the well's stone, what levelling takes, the first store and the coin.
static func needs(level_stone := 0) -> Dictionary:
	var S := store()
	return {"stone": int(cfg().stone) + level_stone + int(S.stone), "wood": int(S.wood), "coin": int(cfg().coin)}


## START1: a new game: the first town has its store from the start (nobody is there to send it).
static func first_store(b: Dictionary) -> void:
	var S := GameStart.store()                                # (settings of a new game: little, normal, double)
	for g in S:
		if int(S[g]) > 0:
			Stock.put(b, g, int(S[g]), "first_store")


## N37c: does a well of this kind, placed now, begin a new town that has to be brought its goods?
static func by_well(kind: String) -> bool:
	return Towns.is_well(kind) and Towns.books.has(0) and bool(Towns.book(0).placed) and bool(cfg().on)


## N37c: what a new town wants, in words: "16 stone + 12 wood + 50 coin", and where the ground slopes "22 stone (6 of it to level the slope) + 12 wood + 50 coin".
static func price_words(level_stone := 0) -> String:
	var W: Dictionary = cfg().words
	var n := needs(level_stone)
	var t := ("%d stone" % int(n.stone)) if level_stone <= 0 else str(W.sloped) % [int(n.stone), level_stone]
	if int(n.wood) > 0:
		t += " + %d wood" % int(n.wood)
	return str(W.goods) % [t, int(n.coin)]


## START1: what of the price is the new town's own store: ". 8 stone and 12 wood of it are its first store" ("" = it gets none).
static func store_words() -> String:
	var S := store()
	var bits := PackedStringArray()
	for g in S:
		if int(S[g]) > 0:
			bits.append("%d %s" % [int(S[g]), g])
	return "" if bits.is_empty() else str(cfg().words.store) % " and ".join(bits)


## "3 stone, 12 wood and 20 coin": only what there is of it. START1.
static func list_words(w: Dictionary) -> String:
	var bits := PackedStringArray()
	for g in GOODS:
		if int(w.get(g, 0)) > 0:
			bits.append("%d %s" % [int(w[g]), g])
	if bits.size() < 2:
		return "".join(bits)
	return ", ".join(bits.slice(0, -1)) + " and " + bits[-1]


## What the site still wants: {"stone", "wood", "coin"}.
static func wants(site: Dictionary) -> Dictionary:
	var n := needs(int(site.get("level_stone", 0)))
	for g in GOODS:
		n[g] = maxi(0, int(n[g]) - int(site.get(g, 0)))
	return n


## START1: what the site still wants (and is not on its way) and the old town has none of: ["wood"]: then nothing of it can be carried today.
static func lacking(site: Dictionary, stock: Dictionary, purse: int) -> Array:
	var w := wants(site)
	return GOODS.filter(func(g): return int(w[g]) - int(site.get("coming", {}).get(g, 0)) > 0 and (purse if g == "coin" else int(stock.get(g, 0))) <= 0)


static func done(site: Dictionary) -> bool:
	return wants(site).values().all(func(n): return int(n) == 0)


## One day's carrying: what moves to the site from a stock of `stone` and `wood` and a purse of `coin`.
## Nothing moves unless a lane joins the site to the old town. Changes `site`; returns
## {"stone", "wood", "coin"}: what to take from the old town.
static func deliver(site: Dictionary, stone: int, wood: int, coin: int, connected: bool) -> Dictionary:
	site.days = int(site.get("days", 0)) + 1
	if not connected:
		return {"stone": 0, "wood": 0, "coin": 0}
	var w := wants(site)
	var there := {"stone": stone, "wood": wood, "coin": coin}
	var out := {}
	for g in GOODS:
		out[g] = mini(mini(int(cfg()[g + "_per_day"]), maxi(0, int(there[g]))), int(w[g]))
		site[g] = int(site.get(g, 0)) + int(out[g])
	return out


## The town is founded: how many families move, given how many in the old town have no job.
static func settlers(jobless: int) -> int:
	return clampi(jobless, 0, int(cfg().settlers))


## Founded: the new town's book `b` remembers who is to move and what they bring. START1: `site` = its site, which has everything: the well is built of its stone, and the first store is the town's stock from now on
## ({} = no site was supplied: then there is none, as nobody sent it).
static func found(b: Dictionary, jobless: int, site := {}) -> void:
	var S := store()
	for g in S:
		var n := mini(int(S[g]), int(site.get(g, 0)))
		if n > 0:
			Stock.put(b, g, n, "first_store", Origins.take(Origins.heap(site), n) if g == "stone" and Origins.on else null)   # (the stone keeps its origin)
			Records.note(int(b.id), g, "first_store", n)
	b.due = settlers(jobless)
	b.food = int(cfg().food_family_days)
	b.moved = 0
	b.founded = true
	b.purse = int(b.purse) + int(cfg().get("start_purse", 0))
	Records.note(int(b.id), "coin", "founding_in", int(cfg().get("start_purse", 0)))


## One settler moves to the town of book `b`: a family leaves `from` and joins `to` (plot ids)
## in `homes` (plot id -> families). Returns false if nobody lives at `from`.
static func move(b: Dictionary, homes: Dictionary, from: String, to: String) -> bool:
	if int(b.due) <= 0 or int(homes.get(from, 0)) <= 0:
		return false
	homes[from] = int(homes[from]) - 1
	if int(homes[from]) == 0:
		homes.erase(from)
	homes[to] = int(homes.get(to, 0)) + 1
	b.due = int(b.due) - 1
	b.moved = int(b.moved) + 1
	return true


## The food they brought feeds `hungry` families today; returns how many it fed.
static func eat(b: Dictionary, hungry: int) -> int:
	var n := mini(hungry, int(b.food))
	b.food = int(b.food) - n
	return n
