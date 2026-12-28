class_name Stock
## O11 step 2, "one door to the stock": every change of a town's stock goes through here, and nowhere else
## (tests/stock_place_test.gd reads the scripts and fails on a write outside this file). book.stock[good] stays the
## number everybody reads. For now the stock has no place: the door does what the old lines did. Step 4 of the plan
## gives the goods places (crates in store houses and the heap), and hangs them on the `why` of each call.
##
## `of` = whose stock: a town's id (-1 = the town now shown), its book, or the bare stock dictionary that the works,
## the kiln and Play.pay_goods are handed. `why` = a short word for what the change is for.


static func _held(of: Variant) -> Dictionary:
	if of is Dictionary:
		return of.stock if of.has("stock") else of              # (no good is called "stock", so a book is told from a stock)
	return Towns.book(int(of)).stock


## How much of a good lies free in the town's stock. (Not called free(): Object has one.)
static func lying(of: Variant, good: String) -> int:
	return int(_held(of).get(good, 0))


## `n` of a good comes into the stock. `from` = where stone coming in was quarried (origins.gd): a heap's parts
## {origin: pieces} or one origin's name; it needs a town or a book. null = the caller says nothing of it here.
static func put(of: Variant, good: String, n: int, why: String, from: Variant = null) -> void:
	if from != null and good == "stone":
		var b: Dictionary = of if of is Dictionary else Towns.book(int(of))
		if from is Dictionary:
			Origins.gain_parts(b, from)
		else:
			Origins.gain(b, str(from), n)
	var st := _held(of)
	st[good] = int(st.get(good, 0)) + n


## `n` of a good leaves the stock (the caller has seen that it is there: nothing is clamped). `by_origin`: stone is
## also taken off the town's heap of origins, and the parts taken are returned; it needs a town or a book.
static func take(of: Variant, good: String, n: int, why: String, by_origin := false) -> Dictionary:
	var parts := {}
	if by_origin and good == "stone":
		parts = Origins.spend(of if of is Dictionary else Towns.book(int(of)), n)
	var st := _held(of)
	st[good] = int(st.get(good, 0)) - n
	return parts


## `n` of a good is put by for something ordered (`what_for`): it leaves the free stock now. (Step 6 keeps count of
## what lies put by; today it is the same as taking it.)
static func set_aside(of: Variant, good: String, n: int, what_for: String) -> void:
	take(of, good, n, what_for)


## What was put by for `what_for` is free again: the order was called off.
static func give_back(of: Variant, good: String, n: int, what_for: String) -> void:
	put(of, good, n, what_for)


## A new game: the town holds nothing.
static func clear(of: Variant) -> void:
	set_all(of, {})


## The whole stock at once (Trades.stock = {...}: tests).
static func set_all(of: Variant, held: Dictionary) -> void:
	var b: Dictionary = of if of is Dictionary else Towns.book(int(of))
	b.stock = held
