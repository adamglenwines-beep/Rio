class_name TownBook
extends RefCounted
## BOOK1 (29 Dec 2026, Adam: "build the third into the game"): the town's book, which writes itself. Rules only: no drawing, and nothing here changes the game.
## Words and numbers: data/town_book.json. Who reads the game for it: scripts/town_book_facts.gd. The page: scripts/town_book_view.gd.
##
## Once a week (a rent day) each town's book gets FACTS, a plain Dictionary of how things stand (look), compares them with what it knew the week before, and
## writes what has happened since. ALWAYS TRUE: a line is written only when its fact is in the facts; what is not certain is left out, a name too.
##
## FACTS: {"day": the week's number (Records.today), "name", "at", "families", "homes": {house: families}, "plots": {house: true} (plots that are still there), "stands": {house: true}
##   (its walls are up), "spots": {house: Vector2}, "floors": {house: storeys}, "name_of": Callable(house, floor) -> surname, "total": families of all towns with those that wait for
##   a home, "arrived": families that ever came, "from": the town it was founded from or "", "moved": families that moved over from there,
##   "things": [{"kind", "at", "up", "name"}], "made": {good: made this week}, "want": {good: {"wanted", "got", "supply"}}, "purse", "boat": what the evening saw of the boats,
##   "came": who came first and second, as noted while they came (below), "ship": {} or {"bought": good, "sold": good}, "towns": [{"id", "name", "isle", "at", "moved"}] begun from here, "isle",
## BOOK2 (29 Dec 2026): the goods made for the first time are told together at the year's end, with what found no room in its week. And the family that came first is the
## thread of the book: whoever empties a house in the game says so at once (emptied), so it is known that they lived there without a break.
##
##   "year": Callable() -> {"boats", "best": good or ""} (asked only when a year ends)}

static var cfg := {}
static var books := {}                   # town id -> its book (saved)
static var late := {}                    # town id -> true: a town of a saved game that had no book yet
static var evening := {}                 # town id -> {"out", "beach", "other"}: how its fishing boats came home today (kept until the day's look)
static var came := {}                    # town id -> {"nobody": the well was there before anybody, "first": the house of the family that was here alone, "second": [house, floor] of the next}: noted as
										# families arrive, for in the first weeks more than one comes between two looks (saved)
static var version := 0                  # goes up when a page changes


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_book.json"))


static func on() -> bool:
	ready()
	return bool(cfg.on)


static func reset() -> void:
	books = {}
	late = {}
	evening = {}
	came = {}
	version += 1


static func to_save() -> Dictionary:
	return {"books": books, "came": came}


## d: what the save holds (null: it is from before the book). ids: the towns there are.
static func from_save(d, ids: Array) -> void:
	reset()
	if d is Dictionary:
		books = d.get("books", {})
		came = d.get("came", {})
		for id in books:                                       # (a book of the version before: what it did not know it leaves out)
			(books[id] as Dictionary).merge(_blank())
	for id in ids:
		if not books.has(int(id)):
			late[int(id)] = true


static func drop(tid: int) -> void:
	if books.erase(tid):
		version += 1
	came.erase(tid)
	late.erase(tid)


## The last family of house `id` in town `tid` is out, this moment. how: "left" (they went away, or to another town), "lost" (the plot is gone: they wait for another
## house). If it was the first family's, nothing more is said of them after the line that tells it: whoever lives there next is not known to be them.
static func emptied(tid: int, id: String, how: String) -> void:
	var B: Dictionary = books.get(tid, {})
	if not B.is_empty() and str(B.first) == id:
		B.out = how
		return
	if not B.is_empty() and B.done.has("first_family"):
		return
	var K: Dictionary = came.get_or_add(tid, {})               # (before their line was written)
	if how == "left":
		K["lost"] = true                                       # (whoever lives here later was not the first)
	if str(K.get("first", "")) == id:
		K.erase("first")
		K.erase("second")
	if not B.is_empty() and not B.seen.is_empty() and str(B.seen[0]) == id:
		B.seen = []


## Plots known by another number from now on (play.gd, follow_plots): the name of a family hangs on its plot's number, so the book lets go of them.
static func renamed(moved: Dictionary) -> void:
	for tid in books:
		var id := str(books[tid].first)
		if id != "" and (moved.has(id) or moved.values().has(id)):
			books[tid].first = ""
	for tid in came:
		var id := str(came[tid].get("first", ""))
		if id != "" and (moved.has(id) or moved.values().has(id)):
			came[tid].erase("first")
			came[tid].erase("second")


## Families are about to come to town `tid`, or its week is over: n live there now, in `homes` {house: families}, in the order they came. (Asked until the second is known.)
static func note_first(tid: int, n: int, homes: Dictionary) -> void:
	if n > 2 or books.has(tid) and books[tid].done.has("second_family"):
		return
	var K: Dictionary = came.get_or_add(tid, {})
	if n == 0:
		K["nobody"] = true
	elif n == 1:
		if not K.has("first"):
			K["first"] = homes.keys()[0]
	elif K.has("first") and not K.has("second") and homes.has(K.first):
		for h in homes:
			if h != K.first:
				K["second"] = [h, 0]
		if not K.has("second"):
			K["second"] = [K.first, 1]


static func _blank() -> Dictionary:
	return {"entries": [], "read": 0, "done": {}, "used": {}, "homes": {}, "since": {}, "things": {}, "total": 0, "arrived": 0, "first": "", "one": false, "floors": 0,
		"short": {}, "coin": {}, "empty": {}, "boat": {}, "stirred": 0, "quiet": -999, "began": 0, "late": false,
		"thread": false, "seen": [], "first_name": "", "first_since": 0, "first_high": 0, "first_rise": [], "out": "", "new": [], "missed": [], "feast": -1}


# ---- the calendar: the top bar's (RealCarry.season_words). day d is the number the bar goes by while the week passes.

static func _seasons() -> Array:
	RealCarry.ready()
	return RealCarry.cfg.seasons.names


static func per_season() -> int:
	RealCarry.ready()
	return maxi(1, int(RealCarry.cfg.seasons.per_season))


static func per_year() -> int:
	return per_season() * _seasons().size()


## {"season": its name, "week": from 1, "year": from 1}
static func date(d: int) -> Dictionary:
	var d0 := maxi(0, d - 1)
	return {"season": str(_seasons()[(d0 / per_season()) % _seasons().size()]), "week": d0 % per_season() + 1, "year": d0 / per_year() + 1}


static func nth(n: int) -> String:
	var W: Array = cfg.words.nth
	if n < W.size():
		return str(W[n])
	var end := "th" if n % 100 in [11, 12, 13] else str({1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th"))
	return "%d%s" % [n, end]


static func date_words(d: int, with_year := true) -> String:
	ready()
	var D := date(d)
	D["nth"] = nth(int(D.year))
	return str(cfg.words.date if with_year else cfg.words.week).format(D)


## A number: in words up to twelve.
static func num(n: int) -> String:
	var W: Array = cfg.words.numbers
	return str(W[n]) if n >= 0 and n < W.size() else str(n)


static func weeks(n: int) -> String:
	return str(cfg.words.week_one) if n == 1 else str(cfg.words.weeks).format({"n": num(n)})


## How long something stood: in weeks, from a year on in years.
static func long(n: int) -> String:
	var y := n / per_year()
	if y < 1:
		return weeks(n)
	var t := str(cfg.words.year_one) if y == 1 else str(cfg.words.years).format({"n": num(y)})
	return t if n % per_year() == 0 else str(cfg.words.more_than).format({"years": t})


static func big(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


# ---- the week's look

## One week of town `tid` is over: write down what happened. Returns the entries that were written.
static func look(tid: int, F: Dictionary) -> Array:
	if not on():
		return []
	if late.has(tid):
		return begin_late(tid, F)
	var new := not books.has(tid)
	if new:
		books[tid] = _blank()
	var B: Dictionary = books[tid]
	var t := int(F.day) - 1                                    # the week that is over, as the top bar called it
	if new:
		B.thread = true
		B.began = t
		B.stirred = t
		B.total = int(F.total)                                 # (nobody can have left a town that was not there)
		B.arrived = int(F.arrived)
	var news := []
	_beginning(B, F, new, news)
	_people(B, F, t, news)
	_first(B, F, t, news)
	_houses(B, F, news)
	_built(B, F, t, news)
	_goods(B, F, t, news)
	_chest(B, F, t, news)
	_away(B, F, news)
	_feast(B, F, t, news)
	_tuna(B, F, t, news)
	_finds(B, F, news)
	if not news.is_empty():
		B.stirred = t
	_seasons_end(B, F, t, news)
	_know(B, F, t)
	var out := _write(B, t, news, F)
	if t > 0 and t % per_year() == 0:                          # (a new year: what was not told is not new any more)
		B.new = []
		B.missed = []
	return out


## The book of a town that is older than its book: it takes all it finds as known, and says so in one line.
static func begin_late(tid: int, F: Dictionary) -> Array:
	late.erase(tid)
	var B := _blank()
	books[tid] = B
	var t := maxi(0, int(F.day) - 1) if bool(F.get("week_over", true)) else int(F.day)
	B.late = true
	B.began = t
	B.stirred = t
	var D: Dictionary = B.done
	D["founded"] = true
	if int(F.families) > 0 or int(F.get("ever", 0)) > 0:
		D["first_family"] = true
		D["second_family"] = true
	for n in cfg.numbers:
		if str(n).is_valid_int() and int(n) <= maxi(int(F.families), int(F.get("ever", 0))):
			D["number " + n] = true
	for g in F.get("goods_known", {}):
		D["good " + str(g)] = true
	if F.get("goods_known", {}).has("fish"):
		D["first_boat"] = true
	if not (F.ship as Dictionary).is_empty():
		D["ship"] = true
	for w in F.towns:
		D["town %d" % int(w.id)] = true
	for s in F.things:
		if bool(s.up):
			for k in _firsts_of(str(s.kind)):
				D[k] = true
	for h in F.floors:
		B.floors = maxi(int(B.floors), int(F.floors[h]))
	_know(B, F, t)
	for k in B.things:                                        # (nobody knows since when)
		B.things[k].since = -1
	for h in B.since:
		B.since[h][0] = -1
	B.coin = {"had": int(F.purse) > 0}
	return _write(B, t, [_n("begun", {"date": date_words(t)}, F.at)])


## What will be the first of its kind when this stands.
static func _firsts_of(kind: String) -> Array:
	if kind in cfg.piers:
		return ["pier"]
	if Towns.is_piazzetta(kind):
		return ["square"]
	if kind in ["terrace", "stairs"]:
		return [kind]
	return ["building " + kind] if cfg.churches.has(kind) or cfg.buildings.has(kind) else []


static func _n(kind: String, V := {}, at = null, and_ := [], what := "", line := "") -> Dictionary:
	return {"kind": kind, "line": line if line != "" else kind, "v": V, "at": at, "and": and_, "what": what}


# ---- the kinds of lines, one after the other

static func _beginning(B: Dictionary, F: Dictionary, new: bool, news: Array) -> void:
	if new:
		B.done["founded"] = true
		var name := str(F.name)
		news.append(_n("founded", {"town": name}, F.at, ["nobody"] if int(F.families) == 0 or bool(F.came.get("nobody", false)) else [], "town", "founded" if name != "" else "founded_unnamed"))
	for w in F.towns:                                         # a town begun from here: when the first of us have moved in
		var k := "town %d" % int(w.id)
		if B.done.has(k) or int(w.moved) <= 0 or str(w.name) == "":
			continue
		B.done[k] = true
		var near := str(w.isle) == "" or str(w.isle) == str(F.isle)
		news.append(_n("new_town", {"town": str(w.name), "isle": str(w.isle)}, w.at, [], "town:%d" % int(w.id), "new_town_near" if near else "new_town"))


static func _people(B: Dictionary, F: Dictionary, t: int, news: Array) -> void:
	var D: Dictionary = B.done
	var ids: Array = F.homes.keys()                            # (in the order in which they were moved into)
	var n := int(F.families)
	var K: Dictionary = F.came
	if n == 1 or K.has("first"):
		B.one = true
	var one = K.first if F.homes.has(K.get("first")) else (ids[0] if n > 0 else null)
	var alone: bool = n == 1 or K.has("first")
	if not D.has("first_family") and bool(K.get("lost", false)):   # the first are gone again before anything was written: whoever is here now was not the first
		F["untold"] = true                                      # (nor is it told that they left a house whose walls were not up)
		D["first_family"] = true
		D["second_family"] = true
	if one != null and (B.seen.is_empty() or str(B.seen[0]) != str(one)) and not D.has("first_family"):
		B.seen = [str(one), t]                                  # (the week they came: the walls may go up later)
	if not D.has("first_family") and n > 0 and not alone:       # several at once: whose house was the first is not certain
		D["first_family"] = true
		D["second_family"] = true
		if int(F.moved) > 1 and str(F.from) != "":
			news.append(_n("first_family", {"Number": big(num(int(F.moved))), "from": str(F.from)}, null, [], "", "families_over"))
	elif not D.has("first_family") and int(F.moved) > 0 and str(F.from) == "":
		D["first_family"] = true                                # (they came from another town, but it has no name)
	elif not D.has("first_family") and n > 0 and F.stands.has(one):
		D["first_family"] = true
		B.first = one
		B.first_name = F.name_of.call(one, 0)
		B.first_since = int(B.seen[1])
		B.first_high = int(F.floors.get(one, 0))
		B.out = ""
		var over := int(F.moved) > 0 and str(F.from) != ""
		news.append(_n("first_family", {"family": F.name_of.call(one, 0), "from": str(F.from)}, F.spots.get(one), ["only"] if n == 1 or one == K.get("first") else [], "house:" + str(one),
			"first_family_over" if over else "first_family"))
	if D.has("first_family") and not D.has("second_family") and n >= 2:
		D["second_family"] = true
		if K.has("second") and F.homes.has(K.second[0]):        # without that it is not certain which was the second
			news.append(_n("second_family", {"family": F.name_of.call(K.second[0], int(K.second[1]))}, F.spots.get(K.second[0]), [], "house:" + str(K.second[0])))
	if B.first != "" and not B.thread and (B.out != "" or int(F.homes.get(B.first, 0)) <= 0):    # (a book of the version before)
		B.first = ""
	var top := 0
	for k in cfg.numbers:
		if str(k).is_valid_int() and int(k) <= n and not D.has("number " + k):
			D["number " + k] = true
			top = maxi(top, int(k))
	if top > 0:
		var and_ := str(cfg.number_and.get(str(top), ""))
		var N := _n("number", {"Number": str(cfg.numbers[str(top)])}, null)
		if and_ == "one" and bool(B.one):
			N["whole"] = str(cfg.one_line)
		elif and_ == "supper":
			N["and"] = ["supper"]
		elif and_ == "first" and B.first != "" and B.out == "" and int(F.homes.get(B.first, 0)) > 0:
			N["thread"] = true
			N.v["family"] = F.name_of.call(B.first, 0)
			N["and"] = ["first"]
		news.append(N)


## BOOK2: the family that came first, as long as it is certain that it is still them.
static func _first(B: Dictionary, F: Dictionary, t: int, news: Array) -> void:
	if not B.thread or B.first == "":
		return
	var id = B.first
	var lives := int(F.homes.get(id, 0)) > 0
	if lives and str(F.name_of.call(id, 0)) != B.first_name:   # (not certain)
		B.first = ""
		return
	if B.out != "" or not lives:
		var v := {"family": B.first_name, "Years": big(long(maxi(1, t - int(B.first_since)))), "weeks": long(maxi(1, t - int(B.first_since)))}
		if B.out == "left":
			news.append(_n("first_left", v, F.spots.get(id), [], "plot:" + str(id)))
		elif B.out == "lost" and not F.plots.has(id) and not _near_new(B, F, id):     # (is the plot there again, it was undone: then nothing was taken down)
			news.append(_n("first_down", v))
		if not news.is_empty() and news[-1].kind in ["first_left", "first_down"]:
			news[-1]["thread"] = true
		B.first = ""
		return
	var C: Dictionary = cfg.first
	var weeks_here := t - int(B.first_since)
	var y := weeks_here / per_year()
	if y >= int(C.first) and (y - int(C.first)) % int(C.every) == 0 and weeks_here % per_year() < int(C.wait) and not B.done.has("here %d" % y):
		var N := _n("first_here", {"family": B.first_name, "n": num(y)}, F.spots.get(id), ["house"], "house:" + str(id))
		N["thread"] = true
		N["done"] = "here %d" % y
		news.append(N)
	var high := int(F.floors.get(id, 0))
	if high > int(B.first_high) and F.stands.has(id):
		if B.first_rise.is_empty() or int(B.first_rise[0]) != high:
			B.first_rise = [high, t]
		if int(B.first_high) <= 0 or t - int(B.first_rise[1]) >= int(C.wait):      # (how high it was before is not known; or it is no news any more)
			B.first_high = high
			return
		var top: bool = high >= int(cfg.high_from) and not (F.floors as Dictionary).keys().any(func(h): return str(h) != str(id) and int(F.floors[h]) >= high)
		var N := _n("first_high", {"family": B.first_name, "n": num(high)}, F.spots.get(id), ["highest"] if top else [], "house:" + str(id),
			"first_high" if int(F.homes[id]) == 1 else "first_high_shared")
		N["thread"] = true
		N["high"] = high
		news.append(N)


static func _houses(B: Dictionary, F: Dictionary, news: Array) -> void:
	# who left: the families of all towns and those that wait, now and a week ago. Whoever moved to a new town or lost a house is still among them.
	var gone := int(B.total) + int(F.arrived) - int(B.arrived) - int(F.total)
	var fell := []
	var down := []
	for h in B.homes:
		var now := int(F.homes.get(h, 0))
		if not F.plots.has(h):
			if now == 0:
				down.append(h)
		elif now < int(B.homes[h]):
			fell.append([h, now, int(B.homes[h]) - now])
	var out := 0
	for f in fell:
		out += int(f[2])
	if gone > 0 and out == gone and out == 1 and not F.has("untold"):                 # exactly this one: certain
		var h = fell[0][0]
		var empty := int(fell[0][1]) == 0
		if empty:
			B.empty[h] = true
		news.append(_n("family_left", {"family": F.name_of.call(h, int(fell[0][1]))}, F.spots.get(h), ["empty"] if empty else [], "plot:" + str(h)))
	for h in B.empty.keys():
		if not F.plots.has(h):
			B.empty.erase(h)
		elif int(F.homes.get(h, 0)) > 0:
			B.empty.erase(h)
			news.append(_n("house_again", {}, F.spots.get(h), [], "house:" + str(h)))
	if down.size() == 1 and not _near_new(B, F, down[0]):
		var h = down[0]
		var stood: int = int(F.day) - 1 - int(B.since[h][0]) if int(B.since[h][0]) >= 0 else -1
		news.append(_n("house_down", {"family": F.name_of.call(h, 0), "weeks": long(maxi(1, stood))}, null, ["stood"] if stood >= 1 else []))
	elif down.size() > 1 and not down.any(func(h): return _near_new(B, F, h)):
		news.append(_n("house_down", {"Number": big(num(down.size()))}, null, [], "", "houses_down"))
	# the highest house so far
	var most := int(B.floors)
	var hid = null
	for h in F.floors:
		if int(F.floors[h]) > most and F.stands.has(h) and int(F.homes.get(h, 0)) > 0:
			most = int(F.floors[h])
			hid = h
	if hid != null:
		B.floors = most
		if most >= int(cfg.high_from) and not (B.thread and str(hid) == str(B.first)):       # (the first family's house has its own line)
			var single := int(F.homes[hid]) == 1
			news.append(_n("high_house", {"family": F.name_of.call(hid, 0), "n": num(most)}, F.spots.get(hid), [], "house:" + str(hid), "high_house" if single else "high_house_shared"))


## A house that is gone, and one with families that was not there before right beside its place: the plot was worked out again, nothing was taken down.
static func _near_new(B: Dictionary, F: Dictionary, h) -> bool:
	var at = B.since.get(h, [0, null])[1]
	if at == null:
		return true                                            # (not certain)
	for o in F.homes:
		if not B.homes.has(o) and F.spots.has(o) and (F.spots[o] as Vector2).distance_to(at) < 8.0:
			return true
	return false


static func _key(s: Dictionary) -> String:
	return "%s@%.1f,%.1f" % [str(s.kind), (s.at as Vector2).x, (s.at as Vector2).y]


static func _built(B: Dictionary, F: Dictionary, t: int, news: Array) -> void:
	var now := {}
	var count := {}                                            # kind -> how many there are, begun ones too
	for s in F.things:
		now[_key(s)] = s
		count[str(s.kind)] = int(count.get(str(s.kind), 0)) + 1
	var lost := {}                                             # kind -> [what was there and is not]
	for k in B.things:
		if not now.has(k):
			(lost.get_or_add(str(B.things[k].kind), []) as Array).append(k)
	for k in now:
		var s: Dictionary = now[k]
		var kind := str(s.kind)
		if not B.things.has(k) and lost.has(kind) and not (lost[kind] as Array).is_empty():       # one gone and one new of the same kind: it was moved
			var was: Dictionary = B.things[lost[kind].pop_back()]
			B.things[k] = {"kind": kind, "since": was.since, "begun": was.begun, "up": was.up}
		if not B.things.has(k):
			B.things[k] = {"kind": kind, "since": -1, "begun": t, "up": false}
		var T: Dictionary = B.things[k]
		if not bool(s.up) or bool(T.up):
			continue
		T.up = true
		T.since = t
		for first in _firsts_of(kind):
			if B.done.has(first):
				continue
			B.done[first] = true
			var took := t - int(T.begun)
			if first == "pier":
				var P: Dictionary = B.boat
				news.append(_n("pier", {}, s.at, ["beach"] if bool(P.get("beach", false)) and not bool(P.get("other", false)) else [], "thing:" + kind))
			elif first.begins_with("building "):
				news.append(_n("church" if cfg.churches.has(kind) else "building", {"building": _building(kind), "weeks": weeks(took)}, s.at, ["weeks"] if took >= 1 else [], "thing:" + kind))
			else:
				news.append(_n(first, {}, s.at, [], "thing:" + kind))
	for kind in lost:
		for k in lost[kind]:
			var T: Dictionary = B.things[k]
			if bool(T.up) and _building(kind) != "":
				var stood := t - int(T.since) if int(T.since) >= 0 else -1
				news.append(_n("taken_down", {"building": _building(kind), "weeks": long(maxi(1, stood))}, null, ["stood"] if stood >= 1 else [], "", "taken_down" if int(count.get(kind, 0)) == 0 else "taken_down_one"))
			B.things.erase(k)


static func _building(kind: String) -> String:
	return str(cfg.churches.get(kind, cfg.buildings.get(kind, "")))


static func _goods(B: Dictionary, F: Dictionary, t: int, news: Array) -> void:
	for g in cfg.goods:
		if int(F.made.get(g, 0)) > 0 and not B.done.has("good " + g):
			var very_first: bool = not g in cfg.catch and not cfg.goods.keys().any(func(o): return not o in cfg.catch and B.done.has("good " + o))
			B.done["good " + g] = true
			B.stirred = t
			if very_first:
				news.append(_n("good", {"good": str(cfg.goods[g])}, null, [], "good " + str(g)))
			else:                                                 # BOOK2: told at the year's end, all together
				B.new.append(str(cfg.goods[g]))
	var S: Dictionary = cfg.short
	for g in S.goods:
		if not F.want.has(g):
			continue
		var W: Dictionary = F.want[g]
		var X: Dictionary = B.short.get_or_add(g, {"good": 0, "from": -1, "told": false, "end": -999})
		var little := int(W.wanted) > 0 and int(W.supply) < int(W.wanted)
		var without := int(W.wanted) - int(W.got)
		var v := {"good": str(S.goods[g])}
		if int(X.from) >= 0:                                    # it has been short for a while
			if not little:
				if bool(X.told) and int(W.wanted) > 0:
					v["weeks"] = weeks(t - int(X.from))
					news.append(_n("short_over", v, null, [], "needs:" + g))
				X.merge({"from": -1, "told": false, "end": t, "good": 0}, true)
			elif without <= 0:
				X["whole"] = false                               # (nobody went without this week: then it was no third week on end)
			elif t - int(X.from) == 2 and bool(X.told) and bool(X.get("whole", true)):
				news.append(_n("short_third", v))
		elif little and without > 0:
			if int(X.good) >= int(S.before) and float(without) >= float(S.from) * float(W.wanted) and t - int(X.end) > int(S.gap):
				X.merge({"from": t, "told": false, "whole": true}, true)
				news.append(_n("short", v, null, [], "needs:" + g))
			X.good = 0
		elif int(W.wanted) > 0 and without <= 0:
			X.good = int(X.good) + 1
	if not B.done.has("first_boat") and bool(F.boat.get("out", false)):
		B.done["first_boat"] = true
		news.append(_n("first_boat"))
	for k in ["beach", "other"]:
		if bool(F.boat.get(k, false)):
			B.boat[k] = true


static func _chest(B: Dictionary, F: Dictionary, t: int, news: Array) -> void:
	var C: Dictionary = B.coin
	var some := int(F.purse) > 0
	if some and bool(C.get("empty", false)):
		C["empty"] = false
		C["end"] = t
		if bool(C.get("told", false)):
			news.append(_n("coin_over"))
	elif not some and bool(C.get("had", false)) and not bool(C.get("empty", false)):
		C["empty"] = true
		C["told"] = false
		if t - int(C.get("end", -999)) > int(cfg.coin.gap):
			news.append(_n("coin"))
	if some:
		C["had"] = true


static func _away(B: Dictionary, F: Dictionary, news: Array) -> void:
	if B.done.has("ship") or (F.ship as Dictionary).is_empty():
		return
	B.done["ship"] = true
	var bought := str(F.ship.get("bought", ""))
	var sold := str(F.ship.get("sold", ""))
	news.append(_n("ship", {"good": bought if bought != "" else sold}, null, ["bought"] if bought != "" else (["sold"] if sold != "" else [])))


## A season in which nothing was written, and the end of a year.
## FEAST1: lights were set on the water that evening (feast.gd saw them): told the first time, and seldom after that.
static func _feast(B: Dictionary, F: Dictionary, t: int, news: Array) -> void:
	var E: Dictionary = F.get("feast", {})
	if E.is_empty() or (int(B.feast) >= 0 and t - int(B.feast) < int(cfg.feast_weeks)):
		return
	news.append(_n("feast", {}, null, ["rest"] if bool(E.rest) else [], "", "feast" if int(B.feast) < 0 else "feast_again"))


## TUNA1: the first week of the year in which the tuna ran and a tartana of the town brought some.
static func _tuna(B: Dictionary, F: Dictionary, t: int, news: Array) -> void:
	var n := int(F.get("tuna_run", 0))
	if n <= 0 or int(B.get("tuna", 0)) == int(date(t).year):
		return
	news.append(_n("tuna", {"Number": big(num(n))}, null, [], "", "tuna" if int(B.get("tuna", 0)) == 0 else "tuna_again"))


## EXPLORE1: what a boat of the town came upon, each once. It is done when it stands in the book: what finds no room this week comes the next.
static func _finds(B: Dictionary, F: Dictionary, news: Array) -> void:
	for e in F.get("finds", []):
		if not B.done.has("find " + str(e[0])):
			var N := _n("find", {}, e[1], [], "find:" + str(e[0]), "find_" + str(e[0]))
			N["done"] = "find " + str(e[0])
			news.append(N)


static func _seasons_end(B: Dictionary, F: Dictionary, t: int, news: Array) -> void:
	if t < 1 or t % per_season() != 0:
		return
	var from := t - per_season()                               # the last week of the season before
	var trouble: bool = bool(B.coin.get("empty", false)) or (B.short as Dictionary).values().any(func(X): return int(X.from) >= 0)
	if news.is_empty() and not trouble and int(B.stirred) <= from and int(B.began) <= from and int(F.families) > 0 and t - int(B.quiet) >= int(cfg.again_weeks):
		B.quiet = t
		news.append(_n("quiet", {"season": str(date(t).season).to_lower()}))
	if t % per_year() != 0 or int(F.families) <= 0:
		return
	var Y: Dictionary = F.year.call()
	var n := int(F.families)
	var b := int(Y.boats)
	var V := {"nth": nth(t / per_year()), "families": str(cfg.words.family) if n == 1 else str(cfg.words.families).format({"n": num(n)}),
		"boats": str(cfg.words.boat) if b == 1 else str(cfg.words.boats).format({"n": num(b)})}
	var and_ := []
	if str(Y.best) != "":
		V["good"] = str(Y.best)
		and_ = ["best"]
	else:                                                    # the newest building, if there is one of this year and only one from that week
		var last := t - per_year()
		var which := []
		for s in F.things:
			var T: Dictionary = B.things.get(_key(s), {})
			if T.is_empty() or not bool(T.up) or str(s.kind) in cfg.small or int(T.since) <= last - 1 or str(s.name) == "":
				continue
			if int(T.since) > last:
				which = []
				last = int(T.since)
			which.append(str(s.name))
		if which.size() == 1 and last > t - per_year():
			V["building"] = which[0]
			and_ = ["newest"]
	news.append(_n("year", V, null, and_))


## What is known from now on.
static func _know(B: Dictionary, F: Dictionary, t: int) -> void:
	B.total = int(F.total)
	B.arrived = int(F.arrived)
	for h in F.homes:
		if not B.since.has(h):
			B.since[h] = [t, F.spots.get(h)]
	for h in B.since.keys():
		if not F.homes.has(h) and not F.plots.has(h):
			B.since.erase(h)
	B.homes = (F.homes as Dictionary).duplicate()
	for s in F.things:
		var k := _key(s)
		if not B.things.has(k):
			B.things[k] = {"kind": str(s.kind), "since": t if bool(s.up) else -1, "begun": t, "up": bool(s.up)}


# ---- writing

static func _rank(kind: String) -> int:
	var i := (cfg.order as Array).find(kind)
	return i if i >= 0 else 99


## The wording of a line whose turn it is, "" when each was used within a year. key: lines about different things do not take each other's turn.
static func _wording(B: Dictionary, N: Dictionary, t: int) -> String:
	var L: Array = cfg.lines[N.line].texts
	var own := str(N.what) if str(N.kind) == "good" else (str(N.v.building) if str(N.kind) in ["church", "building"] else "")
	var best := -1
	var when := t
	for i in L.size():
		var u := int(B.used.get("%s %d%s" % [N.line, i, own], -999))
		if t - u >= int(cfg.again_weeks) and u < when:
			best = i
			when = u
	if best < 0:
		return ""
	B.used["%s %d%s" % [N.line, best, own]] = t
	return str(L[best])


## "wine, cloth and lemons"
static func _list(L: Array) -> String:
	if L.size() < 2:
		return "".join(PackedStringArray(L))
	return ", ".join(PackedStringArray(L.slice(0, -1))) + str(cfg.late["and"]) + str(L[-1])


## What found no room in its week: kept for the year's end, if there is a line for it.
static func _put_by(B: Dictionary, N: Dictionary, t: int) -> void:
	if str(N.kind) == "good":
		B.new.append(str(N.v.good))
	elif str(N.kind) in ["church", "building"] or cfg.late.has(N.line):
		B.missed.append({"kind": str(N.kind), "line": str(N.line), "v": {"building": str(N.v.get("building", "")), "isle": str(N.v.get("isle", "")), "town": str(N.v.get("town", ""))},
			"season": str(date(t).season).to_lower(), "what": str(N.what)})


## The one sentence about it: the rarest, and only if it is still there; all buildings in one. "" = there is none.
static func _missed(B: Dictionary, F: Dictionary) -> String:
	var up := {}
	for s in F.things:
		if bool(s.up):
			up["thing:" + str(s.kind)] = true
	var L: Array = B.missed.filter(func(m): return not str(m.what).begins_with("thing:") or up.has(str(m.what)))
	if L.is_empty():
		return ""
	L.sort_custom(func(a, b): return _rank(a.kind) < _rank(b.kind))
	var W: Dictionary = cfg.late
	if not str(L[0].kind) in ["church", "building"]:
		return str(W[L[0].line]).format((L[0].v as Dictionary).merged({"season": L[0].season}))
	var by := {}                                              # season -> its buildings, in the order they were finished
	for m in B.missed:
		if m in L and str(m.kind) in ["church", "building"]:
			(by.get_or_add(m.season, []) as Array).append(str(m.v.building))
	if by.size() == 1:
		var names: Array = by.values()[0]
		return str(W.finished if names.size() == 1 else W.finished_more).format({"what": names[0], "list": _list([names[0]] + names.slice(1).map(func(n): return "the " + n)), "season": by.keys()[0]})
	var parts := []
	for s in by:
		for n in by[s]:
			parts.append([n, s])
	var rest := parts.slice(1).map(func(p): return str(W.finished_rest).format({"what": p[0], "season": p[1]}))
	return str(W.finished_seasons).format({"what": parts[0][0], "season": parts[0][1], "rest": (", " if rest.size() > 1 else str(W["and"])) + _list(rest)})


static func _write(B: Dictionary, t: int, news: Array, F := {}) -> Array:
	# the name of the first family is theirs in this book: another house whose family is called the same is not named, nor theirs once they are gone
	if B.first_name != "":
		news = news.filter(func(N): return bool(N.get("thread", false)) or str(N.kind) == "first_family" or str(N.v.get("family", "")) != B.first_name)
	news.sort_custom(func(a, b): return _rank(a.kind) < _rank(b.kind))
	var out := []
	var had := (B.entries as Array).filter(func(e): return int(e.week) == t and not e.has("photo")).size()   # (PHOTO1: a picture he put there takes no line's room)
	var room := int(cfg.per_week) - had
	var year := news.filter(func(N): return N.kind == "year")  # (it has its place, and is written last: what finds no room this week is told in it)
	if not year.is_empty():
		news.erase(year[0])
		room -= 1
	if not news.is_empty() and str(news[0].kind) in ["first_left", "first_down"]:
		room = 1                                               # (it stands alone in its week)
	for N in news + year:
		var text := str(N.get("whole", ""))
		if str(N.kind) != "year" and out.size() >= room:
			_put_by(B, N, t)
			continue
		if text == "":
			text = _wording(B, N, t)
			if text == "":
				_put_by(B, N, t)
				continue
			if str(N.kind) == "year":
				if not B.new.is_empty():
					text += " " + str(cfg.late.new).format({"list": _list(B.new)})
				var m := _missed(B, F)
				if m != "":
					text += " " + m
					N["and"] = []
			for a in N.and:
				text += " " + str(cfg.lines[N.line]["and"][a])
		text = text.format(N.v)
		out.append({"week": t, "kind": str(N.kind), "text": text, "at": N.at, "what": str(N.what)})
		if N.has("done"):
			B.done[N.done] = true
		if N.has("high"):
			B.first_high = int(N.high)
			B.first_rise = []
		if str(N.kind) == "feast":                             # (only once it stands in the book)
			B.feast = t
		if str(N.kind) == "tuna":                              # (and this one)
			B["tuna"] = int(date(t).year)
		if str(N.kind) == "short":
			B.short[str(N.what).trim_prefix("needs:")].told = true
		elif str(N.kind) == "coin":
			B.coin["told"] = true
	var R: Array = cfg.as_read
	out.sort_custom(func(a, b): return _place(R, a.kind) < _place(R, b.kind))
	(B.entries as Array).append_array(out)
	if not out.is_empty():
		version += 1
	return out


static func _place(R: Array, kind: String) -> int:
	var i := R.find(kind)
	return i if i >= 0 and i < 4 else (50 + i if i >= 0 else 10)


# ---- reading

static func entries(tid: int) -> Array:
	return books[tid].entries if books.has(tid) else []


## Was something written that nobody has looked at?
static func fresh(tid: int) -> bool:
	return books.has(tid) and (books[tid].entries as Array).size() > int(books[tid].read)


static func read(tid: int) -> void:
	if fresh(tid):
		books[tid].read = (books[tid].entries as Array).size()
		version += 1


static func year_of(e: Dictionary) -> int:
	return int(date(int(e.week)).year)


## The years a book has something in, oldest first.
static func years(tid: int) -> Array:
	var out := []
	for e in entries(tid):
		var y := year_of(e)
		if out.is_empty() or out[-1] != y:
			out.append(y)
	return out


## The whole book as plain text (tests and the record).
static func text(tid: int) -> String:
	var o := PackedStringArray()
	var y := 0
	for e in entries(tid):
		if year_of(e) != y:
			y = year_of(e)
			o.append(str(cfg.words.year_head).format({"nth": nth(y)}))
		o.append("  %s. %s" % [date_words(int(e.week), false), e.text])
	return "\n".join(o)
