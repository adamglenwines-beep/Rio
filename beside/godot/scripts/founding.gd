class_name Founding
## Founding a second town (T2). Rules only: nothing here draws.
## The first well founds its town at once (W1). A well placed when a town already exists starts
## as a construction site that wants stone and coin. Carriers bring both from the old town along
## the lanes, a little each day; with no lane between them nothing moves. When everything is in,
## the town is founded, a few families with no job move over from the old town, and they bring
## a small stock of food. Numbers in data/towns.json -> founding.

## F1: who is still to move, the food they brought and how many have moved are kept in the new
## town's own book (towns.gd): "due", "food", "moved".


static func cfg() -> Dictionary:
	Towns.ready()
	return Towns.cfg.founding


## Is this a town being founded? (W1: a quay, pier or breakwall that is still being built has a "site" too: HarbourSite.)
static func is_site(s: Dictionary) -> bool:
	return s.has("site") and not HarbourSite.is_one(s)


static func new_site() -> Dictionary:
	return {"stone": 0, "coin": 0, "days": 0}


## N37c: does a well of this kind, placed now, begin a new town that has to be brought its goods?
static func by_well(kind: String) -> bool:
	return Towns.is_well(kind) and Towns.books.has(0) and bool(Towns.book(0).placed) and bool(cfg().on)


## N37c: what a new town wants, in words: "8 stone + 50 coin", and where the ground slopes "14 stone (6 of it to level the slope) + 50 coin".
static func price_words(level_stone := 0) -> String:
	var W: Dictionary = cfg().words
	var st := int(cfg().stone) + level_stone
	return str(W.goods) % [("%d stone" % st) if level_stone <= 0 else str(W.sloped) % [st, level_stone], int(cfg().coin)]


## What the site still wants: {"stone", "coin"}.
static func wants(site: Dictionary) -> Dictionary:
	return {"stone": maxi(0, int(cfg().stone) + int(site.get("level_stone", 0)) - int(site.stone)), "coin": maxi(0, int(cfg().coin) - int(site.coin))}


static func done(site: Dictionary) -> bool:
	var w := wants(site)
	return int(w.stone) == 0 and int(w.coin) == 0


## One day's carrying: what moves to the site from a stock of `stone` and a purse of `coin`.
## Nothing moves unless a lane joins the site to the old town. Changes `site`; returns
## {"stone", "coin"}: what to take from the old town.
static func deliver(site: Dictionary, stone: int, coin: int, connected: bool) -> Dictionary:
	site.days = int(site.get("days", 0)) + 1
	if not connected:
		return {"stone": 0, "coin": 0}
	var w := wants(site)
	var s := mini(mini(int(cfg().stone_per_day), maxi(0, stone)), int(w.stone))
	var c := mini(mini(int(cfg().coin_per_day), maxi(0, coin)), int(w.coin))
	site.stone = int(site.stone) + s
	site.coin = int(site.coin) + c
	return {"stone": s, "coin": c}


## The town is founded: how many families move, given how many in the old town have no job.
static func settlers(jobless: int) -> int:
	return clampi(jobless, 0, int(cfg().settlers))


## Founded: the new town's book `b` remembers who is to move and what they bring.
static func found(b: Dictionary, jobless: int) -> void:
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
