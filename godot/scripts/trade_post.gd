class_name TradePost
extends RefCounted
## The off-map trade post (J6). Rules only; numbers in data/trade_post.json.
##
## A town with a trade post chooses goods to export and amounts to import. Every rent day the
## unsold day goods it exports are put by at the post; every `ship.every_days` days a trading
## ship calls, buys what waits (and stored goods above the amount the town keeps), and sells
## the imports the town asked for, while the town's purse lasts. Coin and goods go to that
## town's own book: the towns stay separate.
##
## The post's own state lives in the town's book under "post":
##   {"export": {good: true}, "import": {good: units a visit}, "waiting": {good: units},
##    "days": rent days since the last visit, "last": the last visit's result}

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/trade_post.json"))


static func blank() -> Dictionary:
	return {"export": {}, "import": {}, "waiting": {}, "days": 0, "last": {}}


## The post of this town's book (made on first use).
static func of(book: Dictionary) -> Dictionary:
	if not book.has("post"):
		book["post"] = blank()
	return book.post


static func can_export(good: String) -> bool:
	ready()
	return cfg.goods.has(good) and cfg.goods[good].has("sell")


static func can_import(good: String) -> bool:
	ready()
	return cfg.goods.has(good) and cfg.goods[good].has("buy")


## SHIP1: the ship that calls at a town of so many families whose deepest berth has so much water: its place in cfg.ships.kinds. had = the one that called until now (-1: none yet): it stays until the town has clearly shrunk.
static func ship_for(families: int, deepest: float, had := -1) -> int:
	ready()
	var K: Array = cfg.ships.kinds
	var out := 0
	for i in K.size():
		var want := float(K[i].families) * (float(cfg.ships.stays) if i <= had else 1.0)
		if float(families) >= want and deepest >= Routes.depth_need(str(K[i].boat)):
			out = i
	return out


## SHIP1: the kind of the ship that calls at this post, as {"boat", "families", "goods"}. A post nobody has counted the families for yet (a test's) has the biggest.
static func ship_of(post: Dictionary) -> Dictionary:
	ready()
	var K: Array = cfg.ships.kinds
	return K[clampi(int(post.get("ship", K.size() - 1)), 0, K.size() - 1)]


## SHIP1: the smallest ship that brings this good: its place in cfg.ships.kinds (0 for one that stands in no list).
static func ship_with(good: String) -> int:
	ready()
	for i in cfg.ships.kinds.size():
		if (cfg.ships.kinds[i].goods as Array).has(good):
			return i
	return 0


## SHIP1: does the ship that calls at this post bring this good?
static func brings(post: Dictionary, good: String) -> bool:
	return can_import(good) and ship_with(good) <= int(post.get("ship", cfg.ships.kinds.size() - 1))


static func stored(good: String) -> bool:
	ready()
	return cfg.goods.has(good) and bool(cfg.goods[good].get("stored", false))


## TRADE1: the goods for the families that this town has the ship bring, for the day's sum (Trades.work asked_only): {good: true}. Not food (whoever eats it is fed) and not what lies in the town's stock.
static func asked_only(book: Dictionary) -> Dictionary:
	var out := {}
	for g in (book.get("post", {}) as Dictionary).get("import", {}):
		if brings(book.post, g) and not stored(g) and str(Trades.cfg.goods[g].get("need", "food")) != "food":
			out[g] = true
	return out


## Switch exporting of a good on or off. Returns the new setting.
static func toggle_export(post: Dictionary, good: String) -> bool:
	if not can_export(good):
		return false
	LastActs.did("trade post: export %s %s" % [good, "off" if post.export.has(good) else "on"])   # FR1
	if post.export.has(good):
		post.export.erase(good)
		post.waiting.erase(good)
		return false
	post.export[good] = true
	post.import.erase(good)                                   # TRADE1: what it sells it does not buy
	return true


## Ask for more (step > 0) or less of an import, a visit. Returns the new amount.
static func change_import(post: Dictionary, good: String, steps: int) -> int:
	if not can_import(good):
		return 0
	var n := clampi(int(post.import.get(good, 0)) + steps * int(cfg.import_step), 0, int(cfg.import_most))
	if n == 0:
		post.import.erase(good)
	else:
		post.import[good] = n
		if post.export.has(good):                                # TRADE1: what it buys it does not sell (what lies on the quay for the ship is fetched back: BoatsLive.tidy)
			post.export.erase(good)
			post.waiting.erase(good)
	LastActs.did("trade post: import %s, %d" % [good, n])
	return n


## The end of a rent day: `left` = {good: units of the day's goods left unsold in this town}.
## What the town exports of them is put by for the ship. Returns true if the ship calls today.
static func day(post: Dictionary, left: Dictionary) -> bool:
	ready()
	post["took"] = {}                                         # P1: what was put by today, for the records
	for g in post.export:
		if not stored(g):
			var before := int(post.waiting.get(g, 0))
			post.waiting[g] = mini(int(post.waiting.get(g, 0)) + int(left.get(g, 0)), int(cfg.waiting_most))
			post.took[g] = int(post.waiting[g]) - before
	post.days = int(post.days) + 1
	return int(post.days) >= int(cfg.ship.every_days)


## TRADE1: what the ship would sell this town now: {good: units}, in import_order, up to its hold and what `purse` pays for in whole coin.
## less = {good: units} not needed of what he asked for, as they are there already or are made here (BoatsLive.not_needed).
static func basket(post: Dictionary, purse: int, less := {}) -> Dictionary:
	ready()
	var out := {}
	var room := int(cfg.ship.hold)
	for g in cfg.import_order:
		if not brings(post, str(g)):                            # SHIP1: this ship has none of it
			continue
		var price := int(cfg.goods[g].buy)
		var n := mini(maxi(0, int(post.import.get(g, 0)) - int(less.get(g, 0))), room)
		n = mini(n, purse / price if price > 0 else n)
		if n > 0:
			out[g] = n
			room -= n
			purse -= n * price
	return out


## How much of a stored good the ship never takes: `keep`, and never less than the store a town begins with (START1: a town that sells stone or wood keeps what its first homes are built of).
static func keeps(good: String) -> int:
	return maxi(int(cfg.keep.get(good, 0)), int(Founding.store().get(good, 0)))


## The ship calls. It buys the exports (day goods that wait, and stored goods above what the
## town keeps), up to its hold; then sells the imports asked for, up to its hold and while
## the purse lasts. Changes book.purse, book.stock and the post. Returns
## O11 step 7: took = {good: what it has taken off the quay} (nothing is taken from the stock then), landed(good, n): what it sells is laid on the quay.
## {"sold": {good: units}, "bought": {good: units}, "earned": coin, "spent": coin}.
## TRADE1: less = {good: units} of the order that the town does not need this time (basket). The answer also has "no_coin" = {good: units} the purse did not reach for.
static func visit(book: Dictionary, took = null, landed := Callable(), less := {}) -> Dictionary:
	ready()
	var post := of(book)
	var out := {"sold": {}, "bought": {}, "earned": 0, "spent": 0}
	var room := int(cfg.ship.hold)
	var earned := 0.0
	for g in cfg.goods:                                       # exports, in the order of the data file
		if not post.export.has(g) or room <= 0:
			continue
		var have := 0
		if stored(g):
			have = maxi(0, int(book.stock.get(g, 0)) - keeps(str(g)))
		else:
			have = int(post.waiting.get(g, 0))
		if took != null:
			have = int(took.get(g, 0))
		var n := mini(have, room)
		if n <= 0:
			continue
		if took != null:
			pass
		elif stored(g):
			Stock.take(book, g, n, "ship_out", true)
			Records.note(int(book.get("id", 0)), g, "ship_out", n)
		else:
			post.waiting[g] = int(post.waiting.get(g, 0)) - n
		room -= n
		out.sold[g] = n
		earned += n * float(cfg.goods[g].sell)                  # K1: a price may be a part of a coin; the ship pays whole coin
	out.earned = int(floor(earned + 0.0001))
	book.purse = int(book.purse) + int(out.earned)
	Records.note(int(book.get("id", 0)), "coin", "sold", int(out.earned))
	var B := basket(post, int(book.purse), less)              # imports, while the purse lasts
	var all := basket(post, 1 << 30, less)
	for g in B:
		var n := int(B[g])
		var price := int(cfg.goods[g].buy)
		book.purse = int(book.purse) - n * price
		if landed.is_valid():
			landed.call(g, n)
		elif not stored(g):                                    # (a town without carriers: the day's sum puts it on its stall tomorrow, as what a boat brings: Routes.used)
			(book.get_or_add("landed", {}) as Dictionary)[g] = int(book.get("landed", {}).get(g, 0)) + n
		else:
			Stock.put(book, g, n, "ship_in", "plain")           # M1: the ship's stone is of no known quarry
			Records.note(int(book.get("id", 0)), g, "ship_in", n)
		Records.note(int(book.get("id", 0)), "coin", "imports", n * price)
		out.bought[g] = n
		out.spent += n * price
	for g in all:
		if int(all[g]) > int(B.get(g, 0)):
			(out.get_or_add("no_coin", {}) as Dictionary)[g] = int(all[g]) - int(B.get(g, 0))
	if took == null:
		post.days = 0
	post.last = out
	return out


## A price in words: "2", "0.5", "0.75" (K1: prices may be parts of a coin).
static func price_words(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else ("%.2f" % v).rstrip("0")


## Where the trading ship is on a visit day: `phase` runs 0 (dawn) to 1 (dusk). Returns
## {"state": "away" | "in" | "docked" | "out", "t": 0..1 along the way in or out}.
static func ship_at(phase: float) -> Dictionary:
	ready()
	var S: Dictionary = cfg.ship.sail
	if phase < float(S.in_from) or phase >= float(S.out_to):
		return {"state": "away", "t": 0.0}
	if phase < float(S.in_to):
		return {"state": "in", "t": (phase - float(S.in_from)) / maxf(0.001, float(S.in_to) - float(S.in_from))}
	if phase < float(S.out_from):
		return {"state": "docked", "t": 1.0}
	return {"state": "out", "t": (phase - float(S.out_from)) / maxf(0.001, float(S.out_to) - float(S.out_from))}


## One visit in words, for the message and the panel.
static func words(result: Dictionary) -> String:
	ready()
	var sold := []
	for g in result.get("sold", {}):
		sold.append("%d %s" % [int(result.sold[g]), str(cfg.goods[g].name)])
	var bought := []
	for g in result.get("bought", {}):
		bought.append("%d %s" % [int(result.bought[g]), str(cfg.goods[g].name)])
	var poor := (result.get("no_coin", {}) as Dictionary).keys().map(func(g): return "%d %s" % [int(result.no_coin[g]), str(cfg.goods[g].name)])   # TRADE1
	var lack := " Too little coin for %s." % ", ".join(PackedStringArray(poor)) if not poor.is_empty() else ""
	if sold.is_empty() and bought.is_empty():
		return "The trading ship called and found nothing to buy or sell." if lack == "" else "The trading ship called." + lack
	var t := "The trading ship called."
	if not sold.is_empty():
		t += " Sold %s for %d coin." % [", ".join(PackedStringArray(sold)), int(result.earned)]
	if not bought.is_empty():
		t += " Bought %s for %d coin." % [", ".join(PackedStringArray(bought)), int(result.spent)]
	return t + lack


## The panel's lines for a town's post.
static func lines(book: Dictionary) -> String:
	ready()
	var post := of(book)
	var t := "A trading ship calls every %d days and carries %d units each way. Next call in %d day%s." % [int(cfg.ship.every_days), int(cfg.ship.hold), maxi(1, int(cfg.ship.every_days) - int(post.days)), "" if int(cfg.ship.every_days) - int(post.days) == 1 else "s"]
	var w := []
	for g in post.waiting:
		if int(post.waiting[g]) > 0:
			w.append("%d %s" % [int(post.waiting[g]), str(cfg.goods[g].name)])
	if not w.is_empty():
		t += "\nWaiting for the ship: %s." % ", ".join(PackedStringArray(w))
	if not (post.last as Dictionary).is_empty():
		t += "\nLast call: " + words(post.last).trim_prefix("The trading ship called. ").trim_prefix("The trading ship called and ")
	return t
