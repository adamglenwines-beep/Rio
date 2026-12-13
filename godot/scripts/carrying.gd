class_name Carrying
extends RefCounted
## C1 (depth run): carrying on land, rules only. Numbers and the plain-words account are in
## data/carrying.json. Nothing here is drawn: nobody is shown walking.
##
## A town's day starts with `start(porters, mules)`: a tally {"mule", "porter": work left,
## "want", "used": work asked for and done, "waiting": units not carried}. Each delivery asks
## `move(tally, units, good, effort, own)`, which answers how many units were carried and takes
## the work off the tally (own hands first, then mules, then porters).

static var cfg := {}
static var on: bool:
	get:
		ready()
		return bool(cfg.on)
	set(v):
		ready()
		cfg.on = v


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/carrying.json"))


static func weight(good: String) -> float:
	ready()
	return float(cfg.weights.get(good, cfg.weights.default))


## How much harder a haul of this effort is than a short one (1 = short).
static func factor(effort: float) -> float:
	ready()
	if is_inf(effort) or is_nan(effort):
		return 1.0
	return maxf(1.0, effort / maxf(1.0, float(cfg.easy_effort)))


## The same for a mule: the part over 1 counts less.
static func mule_factor(effort: float) -> float:
	return 1.0 + (factor(effort) - 1.0) * float(cfg.mule_slope_share)


static func mules(stables: int) -> int:
	ready()
	return stables * int(cfg.mules_per_stable)


static func carts(sheds: int) -> int:
	ready()
	return sheds * int(cfg.carts_per_shed)


## The same for a cart, over the effort of the way a cart can take (no steps).
static func cart_factor(cart_effort: float) -> float:
	return 1.0 + (factor(cart_effort) - 1.0) * float(cfg.cart_slope_share)


## A town's tally for one day. C2: "cart" = cart work left, "by_cart" = units that went by cart,
## "cart_blocked" = units a cart would have taken had steps not closed the way.
static func start(porters: int, mule_count: int, cart_count := 0) -> Dictionary:
	ready()
	return {"porters": porters, "mules": mule_count, "carts": cart_count, "porter": float(porters) * float(cfg.porter_work), "mule": float(mule_count) * float(cfg.mule_work),
		"cart": float(cart_count) * float(cfg.cart_work), "want": 0.0, "used": 0.0, "waiting": 0, "by_cart": 0, "cart_blocked": 0}


## Carry up to `units` of a good over `effort`. `own` = [work the maker's own hands have left]
## (a one-entry list, so it can be drawn down; [] or [0.0] for none). Returns the units carried.
## C2: `cart_effort` = the effort of the way a cart can take between the two ends (INF = steps
## close every way; -1 = not worked out, no cart).
static func move(tally: Dictionary, units: int, good: String, effort: float, own: Array = [], cart_effort := -1.0) -> int:
	if units <= 0:
		return 0
	var w := weight(good)
	var each := w * factor(effort)                              # by hand
	var each_mule := w * mule_factor(effort)
	tally.want = float(tally.want) + float(units) * each
	var left := units
	if not tally.has("goods"):                                 # issue 13: how each good moved today
		tally["goods"] = {}
	if not tally.goods.has(good):
		tally.goods[good] = {"own": 0, "cart": 0, "mule": 0, "porter": 0, "waited": 0}
	var G: Dictionary = tally.goods[good]
	if not own.is_empty() and float(own[0]) > 0.0:
		var n := mini(left, int(floor(float(own[0]) / each + 0.0001)))
		own[0] = float(own[0]) - float(n) * each
		left -= n
		G.own = int(G.own) + n
		tally.used = float(tally.used) + float(n) * each
	if left > 0 and float(tally.get("cart", 0.0)) > 0.0 and cart_effort >= 0.0:
		if is_inf(cart_effort):
			tally.cart_blocked = int(tally.cart_blocked) + left
		else:
			var each_cart := w * cart_factor(cart_effort)
			var nc := mini(left, int(floor(float(tally.cart) / each_cart + 0.0001)))
			tally.cart = float(tally.cart) - float(nc) * each_cart
			left -= nc
			G.cart = int(G.cart) + nc
			tally.by_cart = int(tally.by_cart) + nc
			tally.used = float(tally.used) + float(nc) * each
	if left > 0 and float(tally.mule) > 0.0:
		var n2 := mini(left, int(floor(float(tally.mule) / each_mule + 0.0001)))
		tally.mule = float(tally.mule) - float(n2) * each_mule
		left -= n2
		G.mule = int(G.mule) + n2
		tally.used = float(tally.used) + float(n2) * each       # counted at the hand rate, so want and used compare
	if left > 0 and float(tally.porter) > 0.0:
		var n3 := mini(left, int(floor(float(tally.porter) / each + 0.0001)))
		tally.porter = float(tally.porter) - float(n3) * each
		left -= n3
		G.porter = int(G.porter) + n3
		tally.used = float(tally.used) + float(n3) * each
	G.waited = int(G.waited) + left
	tally.waiting = int(tally.waiting) + left
	return units - left


## The work left over in a tally, by hand.
static func left(tally: Dictionary) -> float:
	if tally.is_empty():
		return INF
	return float(tally.get("porter", 0.0)) + float(tally.get("mule", 0.0)) + float(tally.get("cart", 0.0))


## How fast houses go up, as a share of the plain speed, when `sites` of them are going up and
## the day's tally has this much left over. `least` = the slowest (a family carries for itself).
static func site_speed(tally: Dictionary, sites: int, least: float) -> float:
	ready()
	if tally.is_empty() or sites <= 0:
		return 1.0
	return clampf(left(tally) / (float(sites) * float(cfg.site_work)), least, 1.0)


## How many pieces of a good can go to a founding site from what is left over (taken off the tally).
static func site_units(tally: Dictionary, units: int, good: String, effort: float = 0.0) -> int:
	ready()
	if tally.is_empty():
		return units
	return mini(units, maxi(int(cfg.site_least), move(tally, units, good, effort)))


## The most of a stored good that may wait at a maker's (`a_day` = what the house makes a day).
static func queue_most(a_day: int) -> int:
	ready()
	return a_day * int(cfg.queue_days)


## One line for a panel: who carries, and how the day went.
static func words(tally: Dictionary) -> String:
	if tally.is_empty():
		return "Carrying is free (Test tools)."
	var t := "Carriers: %d porter famil%s (no function, not selling), %d mule%s and %d cart%s." % [int(tally.porters), "y" if int(tally.porters) == 1 else "ies", int(tally.mules), "" if int(tally.mules) == 1 else "s", int(tally.get("carts", 0)), "" if int(tally.get("carts", 0)) == 1 else "s"]
	if int(tally.get("carts", 0)) > 0:
		t += "\nBy cart today: %d." % int(tally.by_cart)
		if int(tally.cart_blocked) > 0:
			t += " Steps closed the way for %d more: a cart needs a lane with no steps from end to end (draw a gentler one)." % int(tally.cart_blocked)
	t += "\nToday's carrying: %d wanted, %d done" % [roundi(float(tally.want)), roundi(float(tally.used))]
	t += "; %d left waiting." % int(tally.waiting) if int(tally.waiting) > 0 else "; nothing waits."
	return t
