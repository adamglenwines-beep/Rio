class_name Founding
## Founding a second town (T2). Rules only: nothing here draws.
## The first well founds its town at once (W1). A well placed when a town already exists starts
## as a construction site that wants stone and coin. Carriers bring both from the old town along
## the lanes, a little each day; with no lane between them nothing moves. When everything is in,
## the town is founded, a few families with no job move over from the old town, and they bring
## a small stock of food. Numbers in data/towns.json -> founding.

static var due := 0                    # settlers still to move to the new town
static var due_at := Vector2.ZERO      # that town's well
static var food := 0                   # the food they brought: family-days left
static var moved := 0                  # settlers who have moved (for the pop-up and the tests)


static func cfg() -> Dictionary:
	Towns.ready()
	return Towns.cfg.founding


static func reset() -> void:
	due = 0
	food = 0
	moved = 0


static func is_site(s: Dictionary) -> bool:
	return s.has("site")


static func new_site() -> Dictionary:
	return {"stone": 0, "coin": 0, "days": 0}


## What the site still wants: {"stone", "coin"}.
static func wants(site: Dictionary) -> Dictionary:
	return {"stone": maxi(0, int(cfg().stone) - int(site.stone)), "coin": maxi(0, int(cfg().coin) - int(site.coin))}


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


## Founded: remember who is to move and what they bring.
static func found(at: Vector2, jobless: int) -> void:
	due = settlers(jobless)
	due_at = at
	food = int(cfg().food_family_days)
	moved = 0


## One settler moves: a family leaves `from` and joins `to` (plot ids) in `homes` (plot id ->
## families). Returns false if nobody lives at `from`.
static func move(homes: Dictionary, from: String, to: String) -> bool:
	if due <= 0 or int(homes.get(from, 0)) <= 0:
		return false
	homes[from] = int(homes[from]) - 1
	if int(homes[from]) == 0:
		homes.erase(from)
	homes[to] = int(homes.get(to, 0)) + 1
	due -= 1
	moved += 1
	return true


## The food they brought feeds `hungry` families today; returns how many it fed.
static func eat(hungry: int) -> int:
	var n := mini(hungry, food)
	food -= n
	return n
