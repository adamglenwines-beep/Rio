class_name Market
extends RefCounted
## A1 (carrying and markets run, v1.183): a market's daily selling cap per good. Rules only; numbers
## are in data/market.json. A town's caps live in its book: book.caps = {good: the most its market
## may sell in a day}. No entry = no limit; 0 = not sold at this market at all. Trades.work() reads
## them (town.caps) when the stalls sell. Today a market is a town's piazza and its stalls.

static var cfg: Dictionary
static var on := true


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/market.json"))
		on = bool(cfg.on)


## The goods a market can sell: every good that has a kind of stall, in the order of trades.json.
static func goods() -> Array:
	Trades.ready()
	var out := []
	for k in Trades.cfg.stalls:
		if k == "about":
			continue
		var g := str(Trades.cfg.stalls[k].good)
		if not out.has(g):
			out.append(g)
	return out


## The kind of stall that sells a good ("" if none): for its picture and its name.
static func stall_of(good: String) -> String:
	Trades.ready()
	for k in Trades.cfg.stalls:
		if k != "about" and str(Trades.cfg.stalls[k].good) == good:
			return k
	return ""


## The town's cap on a good, or -1 for none (also when the rule is off).
static func cap(book: Dictionary, good: String) -> int:
	ready()
	if not on:
		return -1
	return int(book.get("caps", {}).get(good, -1))


## What a town's day needs to know: {good: cap} (empty when off).
static func of(book: Dictionary) -> Dictionary:
	ready()
	return book.get("caps", {}) if on else {}


## How many more of a good may be sold today: `caps` as of(), `sold` already sold today. A big
## number when there is no cap.
static func room(caps: Dictionary, good: String, sold := 0) -> int:
	if not caps.has(good) or int(caps[good]) < 0:
		return 1 << 30
	return maxi(0, int(caps[good]) - sold)


## Click + or - on a cap. From no limit: + gives `first`, - gives 0 (not sold). From a number: one
## step up or down, never below 0. Returns the new cap.
static func change(book: Dictionary, good: String, steps: int) -> int:
	ready()
	if not book.has("caps"):
		book["caps"] = {}
	var now := int(book.caps.get(good, -1))
	var next := (int(cfg.first) if steps > 0 else 0) if now < 0 else clampi(now + steps * int(cfg.step), 0, int(cfg.most))
	book.caps[good] = next
	LastActs.did("market: %s at most %d" % [good, next])           # FR1
	return next


## Take a cap away: the good is sold with no limit again.
static func clear(book: Dictionary, good: String) -> void:
	LastActs.did("market: %s with no limit" % good)
	if book.has("caps"):
		book.caps.erase(good)


## The cap in words, for a card.
static func words(book: Dictionary, good: String) -> String:
	var c := int(book.get("caps", {}).get(good, -1))
	return "no limit" if c < 0 else ("not sold" if c == 0 else str(c))


## B2: the place a market keeps its caps. "" = the town's main piazza (the book itself, as A1 had it);
## a piazzetta's key = its own entry in book.markets, made when first asked for. Every function above
## takes either.
static func holder(book: Dictionary, m: String) -> Dictionary:
	if m == "":
		return book
	if not book.has("markets"):
		book["markets"] = {}
	if not book.markets.has(m):
		book.markets[m] = {"caps": {}}
	return book.markets[m]


## B2: every piazzetta market's caps, for the town's day: {piazzetta's key: {good: cap}} (empty when off).
static func at_all(book: Dictionary) -> Dictionary:
	ready()
	var out := {}
	if on:
		for m in book.get("markets", {}):
			out[m] = book.markets[m].get("caps", {})
	return out
