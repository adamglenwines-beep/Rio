extends SceneTree
## Tests for the town's book (scripts/town_book.gd, scripts/town_book_facts.gd; BOOK1). Run from the repo root:
##   godot --headless --path godot -s tests/town_book_test.gd
## For every kind of line: the thing happens = the line comes, once, with the right week, names and numbers; it does not happen = no line.

var fails := 0
var checks := 0
var F := {}                                # how the town stands: a test changes it and lets a week pass


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func eq(got, want, what: String) -> void:
	ok(got == want, "%s: \"%s\" and not \"%s\"" % [what, str(got), str(want)])


static func name_of(id, floor: int) -> String:
	return "%s%d" % [str(id).to_upper(), floor]


func blank_town(at_week := 0) -> void:
	TownBook.reset()
	F = {"day": at_week, "name": "Porto", "at": Vector2(5, 5), "families": 0, "homes": {}, "plots": {}, "stands": {}, "spots": {}, "floors": {}, "name_of": name_of, "total": 0, "arrived": 0,
		"from": "", "moved": 0, "things": [], "made": {}, "want": {}, "purse": 50, "boat": {}, "ship": {}, "towns": [], "isle": "Capraia", "goods_known": {},
		"year": func(): return {"boats": 3, "best": ""}}


## `n` families come to house `id` (new or not).
func come(id: String, n := 1, up := true, waits := false) -> void:
	F.homes[id] = int(F.homes.get(id, 0)) + n
	F.plots[id] = true
	F.spots[id] = Vector2(F.spots.size() * 30.0, 100.0) if not F.spots.has(id) else F.spots[id]
	F.floors[id] = maxi(2, int(F.floors.get(id, 2)))
	if up:
		F.stands[id] = true
	F.families += n
	F.total += n
	F.arrived += n


## What the game notes before each arrival, and before the week's look.
func arriving(tid := 0) -> void:
	TownBook.note_first(tid, F.families, F.homes)
	F.came = TownBook.came.get(tid, {})


## A week passes: the lines it gave (the end of a year and a quiet season only where they are asked for).
var calendar := false
func week(tid := 0) -> Array:
	F.day += 1
	arriving(tid)
	return TownBook.look(tid, F).filter(func(e): return calendar or not e.kind in ["year", "quiet"]).map(func(e): return e.text)


func quiet_weeks(n: int, tid := 0) -> Array:
	var out := []
	for i in n:
		out.append_array(week(tid))
	return out


## A town of so many families in houses a0, a1 ... that is a few weeks old and has nothing left to tell.
func settled(n: int, houses := -1) -> void:
	blank_town()
	week()
	var hs := n if houses < 0 else houses
	for i in n:
		come("a%d" % (i % hs))
		if i == 0:
			week()
	quiet_weeks(3)
	TownBook.books[0].entries = []


func thing(kind: String, at: Vector2, up := true, name := "") -> Dictionary:
	var s := {"kind": kind, "at": at, "up": up, "name": name}
	F.things.append(s)
	return s


func _init() -> void:
	TownBook.ready()
	_dates()
	_founding()
	_families()
	_numbers()
	_works()
	_goods()
	_year_end()
	_thread()
	_thread_game()
	_short()
	_chest()
	_leaving()
	_houses()
	_ship_and_towns()
	_years()
	_limits()
	_late()
	_two_towns()
	_facts()
	_words()
	print("Town book: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _dates() -> void:
	eq(TownBook.date_words(1), "Spring, week 1, the first year", "the first week")
	eq(TownBook.date_words(0), "Spring, week 1, the first year", "the hours before the first rent day")
	eq(TownBook.date_words(7), "Summer, week 3, the first year", "a summer week")
	eq(TownBook.date_words(16), "Winter, week 4, the first year", "the last week of a year")
	eq(TownBook.date_words(17), "Spring, week 1, the second year", "and the next")
	for d in range(0, 60):                                    # the top bar's own words
		eq(TownBook.date_words(d, false), RealCarry.season_words(d), "the top bar says the same in week %d" % d)
	eq(TownBook.nth(13), "13th", "13th")
	eq(TownBook.nth(21), "21st", "21st")
	eq(TownBook.long(5), "five weeks", "weeks in words")
	eq(TownBook.long(13), "13 weeks", "over twelve in figures")
	eq(TownBook.long(16), "a year", "a whole year")
	eq(TownBook.long(40), "more than two years", "two years and a half")


func _founding() -> void:
	blank_town()
	eq(week(), ["A well was dug and the place was called Porto. There was nobody in it yet."], "a well: the first line")
	var e: Dictionary = TownBook.entries(0)[0]
	ok(e.week == 0 and e.at == Vector2(5, 5) and e.what == "town", "with its week and its place")
	eq(quiet_weeks(8), [], "and it comes once; an empty town has nothing more to tell")
	blank_town()
	come("a")
	eq(week()[0], "A well was dug and the place was called Porto.", "with people there already it does not say that nobody was")
	blank_town()
	F.name = ""
	eq(week(), ["A well was dug. There was nobody there yet."], "a town without a name is not given one")


func _families() -> void:
	blank_town()
	week()
	come("a", 1, false)
	eq(week(), [], "the walls are not up: nobody has moved in")
	F.stands["a"] = true
	eq(week(), ["The A0 family came by sea and moved into the first house. They were the only ones."], "the first family")
	eq(TownBook.entries(0)[-1].what, "house:a", "and its house")
	eq(week(), [], "once")
	come("b")
	eq(week(), ["The B0 family came. There were neighbours now."], "the second")
	come("c")
	eq(week(), [], "the third is not told")
	blank_town()
	week()
	come("a")
	week()
	come("a")
	eq(week(), ["The A1 family came. There were neighbours now."], "the second in the same house: the name of its floor")
	blank_town()
	quiet_weeks(2)
	come("a")
	come("b")
	eq(week(), [], "two at once: whose house was the first is not certain")
	blank_town()
	F.from = "Porto"
	F.name = "Cala"
	quiet_weeks(2)
	F.moved = 3
	come("a", 2)
	come("b")
	eq(week(), ["Three families came over from Porto."], "several move to a new town at once: how many, and no names")
	eq(week(), [], "once")
	blank_town()
	arriving()
	come("a")
	arriving()
	come("b")
	arriving()
	come("c")
	F.stands.erase("a")
	eq(week(), ["A well was dug and the place was called Porto. There was nobody in it yet."], "three came one after the other in the first week, and nobody was there when the well was dug")
	F.stands["a"] = true
	var kept: Dictionary = str_to_var(var_to_str(TownBook.to_save()))
	eq(week(), ["The A0 family came by sea and moved into the first house. They were the only ones.", "The B0 family came. There were neighbours now."], "the first was alone until the next came")
	TownBook.from_save(kept, [0])                             # (loaded: the week once more)
	F.day -= 1
	eq(week(), ["The A0 family came by sea and moved into the first house. They were the only ones.", "The B0 family came. There were neighbours now."], "the same after loading")
	blank_town()
	quiet_weeks(1)
	arriving()
	come("a")
	arriving()
	come("a")
	arriving()
	come("c")
	eq(week(), ["The A0 family came by sea and moved into the first house. They were the only ones.", "The A1 family came. There were neighbours now."], "the first two of three, both by name")
	eq(week(), [], "once")
	blank_town()
	week()
	come("a")
	week()
	come("b")
	come("c")
	eq(week(), [], "two at once: which was the second is not certain, so nothing is said")
	blank_town()
	F.moved = 1
	week()
	come("a")
	eq(week(), [], "from a town without a name: they did not come by sea, so nothing is said")
	blank_town()
	F.from = "Porto"
	F.moved = 1
	F.name = "Cala"
	week()
	come("a")
	eq(week(), ["The A0 family came over from Porto and moved into the first house. They were the only ones."], "in a second town they come over from the first")


func _numbers() -> void:
	settled(9)
	eq(week(), [], "nine families: no line")
	come("a9")
	eq(week(), ["Ten families. It was no longer possible to know what everybody had for supper."], "ten")
	F.homes.erase("a9")
	F.families -= 1
	F.total -= 1
	week()
	come("a9")
	ok(not week().any(func(t): return t.begins_with("Ten")), "ten again: not told again")
	settled(49)
	come("a49")
	eq(week(), ["Fifty families, where there had been one."], "fifty")
	settled(99)
	come("a99")
	eq(week(), ["A hundred families. The A00 family, who came first, still lived here."], "a hundred, the first still here")
	settled(99)
	F.homes.erase("a0")                                       # they left; others came for them elsewhere
	F.families -= 1
	F.total -= 1
	week()
	come("a0")
	week()
	come("a99")
	eq(week(), ["A hundred families."], "their house was empty in between: nothing is said of them, even with somebody in it")
	settled(99)
	for i in 60:
		come("a%d" % (99 + i))
	eq(week(), ["A hundred and fifty families."], "two numbers in one week: the higher one")


func _works() -> void:
	settled(3)
	var ch := thing("chapel", Vector2(40, 0), true, "chapel")
	eq(week(), ["The chapel was finished."], "a chapel: it stood at once, so no weeks are said")
	ok(TownBook.entries(0)[-1].what == "thing:chapel" and TownBook.entries(0)[-1].at == Vector2(40, 0), "and where it stands")
	thing("chapel", Vector2(80, 0), true, "chapel")
	eq(week(), [], "the second chapel is not told")
	thing("market_stall", Vector2(9, 9), true, "market stall")
	eq(week(), [], "nor is a stall")
	var bw := thing("breakwall", Vector2(0, 200), false, "breakwall")
	eq(quiet_weeks(3), [], "a breakwall that is being built: nothing yet")
	bw.up = true
	eq(week(), ["The breakwall was finished. It had taken three weeks."], "finished, with its weeks")
	ch.at = Vector2(44, 8)
	eq(week(), [], "a chapel that is moved is not taken down")
	F.things.erase(ch)
	eq(week(), ["A chapel was taken down. It had stood eight weeks."], "taken down, while another stands: a chapel, with the weeks since it was finished")
	F.things = F.things.filter(func(s): return s.kind != "chapel")
	eq(week(), ["The chapel was taken down. It had stood eight weeks."], "and the last one")
	thing("chapel", Vector2(40, 0), true, "chapel")
	eq(week(), [], "built again: it is not the first")
	F.things = F.things.filter(func(s): return s.kind != "market_stall")
	eq(week(), [], "a stall taken away is not told")
	F.things = F.things.filter(func(s): return s.kind != "breakwall")
	thing("breakwall", Vector2(9, 210), false)
	week()
	settled(3)
	thing("shrine", Vector2(1, 1))
	F.things.clear()
	eq(week(), [], "placed and undone within the week: never told")

	settled(3)
	F.boat = {"beach": true, "out": true}
	eq(week(), ["A boat went out for the first time and came back with fish."], "the first boat")
	eq(week(), [], "once")
	F.boat = {}
	var p := thing("pier", Vector2(0, 90), false)
	eq(week(), [], "a pier that is a building site")
	p.up = true
	eq(week(), ["Boats could tie up now. Before that they were pulled up on the beach."], "a pier, where the boats lay on the beach")
	thing("dock", Vector2(30, 90))
	eq(week(), [], "the next one is not told")
	settled(3)
	F.boat = {"other": true, "out": true}
	week()
	thing("quay", Vector2(30, 90))
	eq(week(), ["Boats could tie up now."], "where they lay at a buoy nothing is said of the beach")
	settled(3)
	thing("dock", Vector2(30, 90))
	eq(week(), ["Boats could tie up now."], "nor where none was seen")

	settled(3)
	thing("piazzetta", Vector2(30, 0))
	eq(week(), ["The ground was levelled and paved, and there was a second square."], "a square")
	var t := thing("terrace", Vector2(60, 0), false)
	eq(week(), [], "a terrace that is begun")
	t.up = true
	eq(week(), ["The first terrace was walled."], "and finished")
	thing("stairs", Vector2(60, 9))
	eq(week(), ["The first stairs were laid."], "stairs")
	thing("stairs", Vector2(60, 19))
	thing("terrace", Vector2(90, 0))
	eq(week(), [], "all once")


func _goods() -> void:
	settled(3)
	F.made = {"wine": 0, "stone": 5, "fish": 9}
	eq(week(), [], "nothing made of what the book tells of")
	F.made = {"wine": 2}
	eq(week(), ["The first wine of our own."], "wine")
	F.made = {"wine": 2, "oil": 1}
	eq(quiet_weeks(2), [], "oil, a week later: only the very first good has a line of its own")
	settled(3)
	F.made = {"tuna": 3, "anchovies": 1}
	eq(week(), [], "fish is not that first good")
	F.made = {"tuna": 3, "clothing": 1}
	eq(week(), ["The first clothes of our own."], "and does not take its place")


## BOOK2: the last entry of a year. `at`: the week that is over when the test begins is brought to that many weeks before the year's end.
func to_year_end(left := 0) -> Array:
	var out := []
	while int(F.day) % 16 != 0 or left > 0:                    # (F.day = the week that is over next)
		if int(F.day) % 16 == 16 - left:
			break
		out.append_array(week())
	return out


func last_words() -> String:
	calendar = true
	to_year_end()
	var w := week()
	calendar = false
	return str(w[-1]) if not w.is_empty() else ""


func _year_end() -> void:
	settled(3)
	F.made = {"wine": 1}
	eq(week(), ["The first wine of our own."], "the very first good")
	F.made = {"oil": 1}
	week()
	F.made = {"fibre": 1, "lemons": 1}
	week()
	var kept: Dictionary = str_to_var(var_to_str(TownBook.to_save()))
	TownBook.from_save(kept, [0])
	eq(last_words(), "The first year ended with three families and three boats. New this year: oil, lemons and cloth.", "the later ones at the year's end, after a load too")
	F.made = {"salt": 1}
	eq(last_words(), "The second year ended with three families and three boats. New this year: salt.", "one; and those of the year before are not new again")
	eq(last_words(), "The third year ended with three families and three boats.", "none: nothing")
	calendar = true
	settled(3)
	calendar = true
	F.made = {"wine": 1}
	week()
	while int(F.day) % 4 != 1:
		week()
	F.made = {"wine": 1, "oil": 1}
	week()
	F.made = {}
	var said := []
	for i in 6:
		said.append_array(week())
	ok(not said.any(func(x): return x.contains("quiet") or x.contains("nothing was")), "a season in which a good was new is not called quiet: %s" % str(said))
	calendar = false
	# what found no room
	settled(9)
	F.made = {"wine": 1}
	thing("church", Vector2(1, 1), true, "church")
	thing("osteria", Vector2(9, 1), true, "osteria")
	come("a9")
	eq(week().size(), 2, "two lines")
	F.made = {}
	F.year = func(): return {"boats": 3, "best": "oil"}
	eq(last_words(), "The first year ended with ten families and three boats. New this year: wine. The osteria was finished in summer.", "the first good and the building that found no room; nothing beside them")
	eq(last_words(), "The second year ended with ten families and three boats. More oil than in any year before.", "told once")
	settled(9)
	thing("church", Vector2(1, 1), true, "church")
	var ost := thing("osteria", Vector2(9, 1), true, "osteria")
	thing("mill", Vector2(9, 9), true, "mill")
	F.boat = {"out": true, "beach": true}
	eq(week().size(), 2, "two of four")
	eq(last_words(), "The first year ended with nine families and three boats. The osteria and the mill were finished in summer.", "two buildings in one season")
	settled(9)
	thing("church", Vector2(1, 1), true, "church")
	ost = thing("osteria", Vector2(9, 1), true, "osteria")
	F.boat = {"out": true}
	week()
	quiet_weeks(4)
	come("a9")
	F.purse = 0
	thing("mill", Vector2(9, 9), true, "mill")
	week()
	eq(last_words(), "The first year ended with ten families and three boats. The osteria was finished in summer and the mill in autumn.", "two seasons")
	settled(9)
	thing("church", Vector2(1, 1), true, "church")
	ost = thing("osteria", Vector2(9, 1), true, "osteria")
	F.boat = {"out": true}
	week()
	F.things.erase(ost)
	week()
	eq(last_words(), "The first year ended with nine families and three boats. The newest building was the church.", "gone again: not told")
	settled(9)
	thing("shrine", Vector2(1, 9), true, "shrine")
	thing("church", Vector2(1, 1), true, "church")
	F.boat = {"out": true}
	week()
	eq(last_words(), "The first year ended with nine families and three boats. In summer a boat went out for the first time and came back with fish.", "the first boat")
	for k in [["pier", "Boats could tie up from summer on."], ["piazzetta", "The second square was paved in summer."], ["terrace", "The first terrace was walled in summer."], ["stairs", "The first stairs were laid in summer."]]:
		settled(9)
		come("a9")
		thing("church", Vector2(1, 1), true, "church")
		thing(k[0], Vector2(3, 3))
		week()
		eq(last_words(), "The first year ended with ten families and three boats. " + str(k[1]), str(k[0]))
	settled(9)
	come("a9")
	thing("church", Vector2(1, 1), true, "church")
	F.ship = {"bought": "wine", "sold": ""}
	week()
	eq(last_words(), "The first year ended with ten families and three boats. In summer a ship nobody knew put in.", "a ship")
	settled(9)
	to_year_end()
	F.made = {"wine": 1}
	thing("shrine", Vector2(1, 1), true, "shrine")
	calendar = true
	eq(week(), ["The shrine was finished.", "The first year ended with nine families and three boats. New this year: wine. The newest building was the shrine."], "what found no room in the very last week")
	calendar = false


func out(id: String, how: String, plot_too := false) -> void:
	F.families -= int(F.homes[id])
	if how == "left":
		F.total -= int(F.homes[id])
	F.homes.erase(id)
	if plot_too:
		F.plots.erase(id)
		F.floors.erase(id)
	TownBook.emptied(0, id, how)


## A town whose first family is in a0 since week 1.
func first_town(n := 4) -> void:
	settled(n)
	ok(TownBook.books[0].first == "a0" and TownBook.books[0].first_name == "A00", "(the first family is known)")


func names_them() -> bool:
	return TownBook.entries(0).any(func(e): return e.text.contains("A00"))


## BOOK2: the family that came first.
func _thread() -> void:
	first_town()
	var here := []
	for i in 16 * 26:
		F.day += 1
		arriving()
		for e in TownBook.look(0, F):
			if e.kind == "first_here":
				here.append([e.week, e.text])
	eq(here, [[1 + 80, "The A00 family had been here five years. They still had the first house."], [1 + 240, "The A00 family had been here 15 years. They still had the first house."],
		[1 + 400, "The A00 family had been here 25 years. They still had the first house."]], "after five years, then every ten")
	# no room: tried again for some weeks
	first_town(9)
	while int(F.day) < 81:
		week()
	come("a9")
	thing("church", Vector2(1, 1), true, "church")
	eq(week(), ["The church was finished.", "Ten families. It was no longer possible to know what everybody had for supper."], "no room for them")
	eq(week(), ["The A00 family had been here five years. They still had the first house."], "a week later")
	eq(week(), [], "once")
	# higher
	first_town()
	F.floors.a1 = 4
	week()
	F.floors.a0 = 3
	F.stands.erase("a0")
	eq(week(), [], "their house is being made higher")
	F.stands["a0"] = true
	eq(week(), ["The A00 family, who came first, had a house three floors high now."], "and is, though another is higher")
	eq(week(), [], "once")
	F.floors.a0 = 5
	come("a0")
	eq(week(), ["The house where the A00 family, who came first, lived was five floors high now. There was none higher here."], "the highest, with others in it: one line, not two")
	F.floors.a0 = 4
	week()
	F.floors.a0 = 5
	eq(week(), [], "as high as it was: not told")
	quiet_weeks(16)
	F.floors.a1 = 6
	eq(week(), ["The A10 family had a house six floors high. There was none higher here."], "the others' line as before")
	# others leave
	first_town()
	out("a1", "left")
	eq(week(), ["The A10 family left. Their house stood empty."], "another family leaves")
	F.floors.a0 = 3
	eq(week(), ["The A00 family, who came first, had a house three floors high now. There was none higher here."], "which changes nothing for the first")
	# they leave
	first_town(9)
	quiet_weeks(3)
	out("a0", "left")
	thing("church", Vector2(1, 1), true, "church")
	F.made = {"wine": 1}
	eq(week(), ["The A00 family, who came first, left. Seven weeks."], "they leave: alone in its week")
	TownBook.books[0].entries = []
	come("a0")                                                 # (whoever comes has the same name in the game)
	week()
	F.floors.a0 = 5
	week()
	out("a0", "left")
	eq(week(), [], "whoever lives there next and leaves is not named")
	come("a0")
	week()
	out("a0", "lost", true)
	week()
	quiet_weeks(90)
	come("b")
	for i in 100:
		come("c%d" % i)
	ok("A hundred families." in week(), "a hundred: not them")
	ok(not names_them(), "never named again: %s" % TownBook.text(0))
	first_town()
	while int(F.day) < 1 + 16 * 6 + 3:
		week()
	out("a0", "left")
	eq(week(), ["The A00 family, who came first, left. More than six years."], "after six years and something")
	first_town()
	while int(F.day) < 1 + 32:
		week()
	out("a0", "left")
	eq(week(), ["The A00 family, who came first, left. Two years."], "two years to the week")
	first_town()
	to_year_end()
	out("a0", "left")
	calendar = true
	eq(week(), ["The A00 family, who came first, left. 15 weeks.", "The first year ended with three families and three boats."], "in the last week of a year: the year's entry comes all the same")
	calendar = false
	# saved between the leaving and the week's look
	first_town()
	out("a0", "left")
	TownBook.from_save(str_to_var(var_to_str(TownBook.to_save())), [0])
	eq(week(), ["The A00 family, who came first, left. Four weeks."], "saved and loaded in between")
	# somebody new in the house before the week is over
	first_town()
	out("a0", "left")
	come("a0")
	eq(week(), ["The A00 family, who came first, left. Four weeks."], "the house is lived in again in the same week: it is not them")
	# the plot
	first_town()
	out("a0", "lost", true)
	eq(week(), ["The house of the A00 family, who came first, was taken down. It had stood four weeks."], "their plot is gone: they wait for another house, so not that they left")
	come("b")
	TownBook.books[0].entries = []
	quiet_weeks(90)
	ok(not names_them(), "and nobody knows which house they got")
	first_town()
	out("a0", "lost", true)
	come("a0")
	eq(week(), [], "taken down and undone: the house stands, but who lives in it is not certain")
	F.floors.a0 = 6
	quiet_weeks(90)
	ok(not names_them(), "so they are not named again: %s" % TownBook.text(0))
	first_town()
	out("a0", "lost", true)
	F.homes["new"] = 1
	F.families += 1
	F.plots["new"] = true
	F.stands["new"] = true
	F.spots["new"] = F.spots.a0 + Vector2(2, 0)
	eq(week(), [], "the plot was cut anew: nothing was taken down, and nothing is said")
	for how in [{"a0": "x"}, {"a1": "a0"}]:
		first_town()
		TownBook.renamed(how)
		F.floors.a0 = 4
		quiet_weeks(90)
		ok(not names_them(), "a plot known by another number (%s): not named" % str(how))
	first_town()
	TownBook.renamed({"a1": "y"})
	F.floors.a0 = 3
	ok(week()[0].begins_with("The A00 family, who came first"), "another plot's number: still them")
	# another family with the same name
	first_town()
	var as_was: Callable = F.name_of
	F.name_of = func(id, fl): return "A00" if str(id) == "a2" else name_of(id, fl)
	out("a2", "left")
	eq(week(), [], "another family of that name leaves: it would read as if they had")
	F.floors.a0 = 3
	eq(week().size(), 1, "and the first are still here")
	F.name_of = as_was
	# gone before the book wrote of them
	blank_town()
	week()
	come("a", 1, false)
	week()
	out("a", "left")
	come("b")
	eq(week(), [], "the first left before their walls were up: the next were not the first")
	eq(quiet_weeks(90).filter(func(x): return x.contains("first")), [], "nor are they called so later")
	# a book of the version before, which could not know who was in between
	first_town()
	var old: Dictionary = str_to_var(var_to_str(TownBook.to_save()))
	for k in ["thread", "seen", "first_name", "first_since", "first_high", "first_rise", "out", "new", "missed"]:
		old.books[0].erase(k)
	TownBook.from_save(old, [0])
	F.floors.a0 = 3
	F.made = {"wine": 1}
	eq(week(), ["The A00 family had a house three floors high. There was none higher here.", "The first wine of our own."], "a book of v1.546 goes on as it was")
	eq(quiet_weeks(90), [], "without the thread")


## The same in the game's own books: plots, homes and who waits (play.gd).
func _thread_game() -> void:
	var G := {"plan": []}
	var start := func() -> void:
		Play.reset()
		TownBook.reset()
		G.plan = []
		for i in 4:
			var at := Vector2(i * 20.0, 0.0)
			G.plan.append({"kind": "house", "key": "k%d" % i, "pid": "p%d" % i, "m": at, "c": at, "r": 5.0, "seed": i, "floors": 2, "poly": [at + Vector2(-4, -4), at + Vector2(4, -4), at + Vector2(4, 4), at + Vector2(-4, 4)]})
			Play.approved.append(at)
			Play.approved_town.append(0)
		blank_town()
	var look := func() -> Array:                               # how the game stands, for the book
		F.homes = Play.homes.duplicate()
		F.families = Play.families()
		F.total = F.families + int(Play.waiting_by.get(0, 0))
		F.arrived = Play.arrived
		F.plots = {}
		for h in G.plan:
			F.plots[h.pid] = true
			F.spots[h.pid] = h.m
			F.floors[h.pid] = 2
			F.stands[h.pid] = true
		return week()
	var settle := func(n := 0) -> void:
		Play.settle(G.plan, Vector2.ZERO, func(_h): return 1, n)
	start.call()
	look.call()
	settle.call(1)
	var id := str(Play.homes.keys()[0])
	look.call()
	settle.call(2)
	look.call()
	ok(TownBook.books[0].first == id, "the first family of the game")
	settle.call()
	eq(look.call(), [], "families settled again and again: they stay where they are")
	ok(TownBook.books[0].first == id, "and are still the first")
	var all: Array = G.plan
	G.plan = all.filter(func(h): return h.pid != id)
	settle.call()                                              # their plot is gone: they wait, and get the free one
	ok(not Play.homes.has(id) and Play.families() == 3, "(they live somewhere else now)")
	eq(look.call(), ["The house of the %s family, who came first, was taken down. It had stood three weeks." % TownBook.books[0].first_name], "the plot of the first is gone")
	quiet_weeks(1)
	start.call()
	look.call()
	settle.call(1)
	id = str(Play.homes.keys()[0])
	look.call()
	settle.call(3)
	look.call()
	all = G.plan
	G.plan = all.filter(func(h): return h.pid != id)
	settle.call()
	G.plan = all                                                 # (undone)
	settle.call()
	ok(Play.homes.has(id), "(somebody lives there again)")
	eq(look.call(), [], "gone and back in one week: nothing is said")
	ok(TownBook.books[0].first == "", "and they are not called the first any more")
	start.call()
	look.call()
	settle.call(1)
	id = str(Play.homes.keys()[0])
	look.call()
	Play.follow_plots({id: "moved"})
	ok(TownBook.books[0].first == "", "their plot has another number: the game gives them another name")
	Play.reset()
	TownBook.reset()


func want(wanted: int, got: int, supply: int) -> void:
	F.want = {"food": {"wanted": wanted, "got": got, "supply": supply}}


func _short() -> void:
	settled(3)
	want(10, 0, 0)
	eq(quiet_weeks(3), [], "never had enough: no shortage is told")
	want(10, 10, 12)
	quiet_weeks(2)
	want(10, 9, 9)
	eq(week(), [], "one in ten without: too little to tell")
	want(10, 10, 12)
	quiet_weeks(2)
	want(10, 5, 14)
	eq(week(), [], "there was enough, but out of reach: that is no shortage")
	want(10, 10, 12)
	quiet_weeks(2)
	want(10, 6, 6)
	eq(week(), ["There was not enough food this week."], "a hungry week")
	eq(week(), [], "the second week is not told")
	eq(week(), ["Still not enough food. This was the third week."], "the third")
	eq(week(), [], "nor is the fourth")
	want(10, 8, 11)
	eq(week(), ["There was enough food again. It had been four weeks."], "over, with its weeks")
	want(10, 10, 12)
	quiet_weeks(2)
	want(10, 6, 6)
	eq(week(), [], "again so soon: not told")
	want(10, 10, 12)
	eq(week(), [], "and so its end is not told either")
	quiet_weeks(5)
	want(10, 6, 6)
	eq(week().filter(func(t): return t.contains("food")), ["This week there was too little food for everybody."], "later in the year: another wording")
	want(10, 10, 9)
	week()
	want(10, 6, 6)
	ok(not week().any(func(t): return t.to_lower().contains("third")), "somebody went without in two of three weeks only: not the third on end")
	want(0, 0, 0)
	ok(not week().any(func(t): return t.contains("food")), "when nobody wants any more, it is not called enough")


func _chest() -> void:
	settled(3)
	F.purse = 0
	eq(week(), ["The town's chest was empty."], "an empty chest")
	eq(week(), [], "once")
	F.purse = 4
	eq(week(), ["There was coin in the chest again."], "and over")
	F.purse = 0
	eq(week(), [], "again so soon: not told")
	F.purse = 9
	eq(week(), [], "nor its end")
	blank_town()
	F.purse = 0
	week()
	eq(week(), [], "a chest that never held any is not told")


func _leaving() -> void:
	settled(4, 2)                                             # a0 and a1, two families each
	F.homes.a1 = 1
	F.families -= 1
	F.total -= 1
	eq(week(), ["The A11 family left."], "the family of the upper floor left; the house is not empty")
	F.homes.erase("a1")
	F.families -= 1
	F.total -= 1
	eq(week(), ["The A10 family went away. Their house stood empty."], "the last one")
	eq(week(), [], "once")
	come("a1")
	eq(week(), ["There was somebody again in the house that had stood empty."], "somebody moves in; no name, for the house gives the same one")
	F.homes.erase("a1")                                       # one moves to a new town: all together they are as many
	F.families -= 1
	eq(week(), [], "who moves to a new town has not left")
	settled(4)
	F.homes.erase("a1")
	F.families -= 1
	F.total -= 1
	F.homes.erase("a2")
	F.families -= 1
	eq(week(), [], "one moved and one left: which is not certain, so nothing is said")
	settled(4)
	F.homes.erase("a1")
	F.families -= 1
	F.total -= 1
	come("b")
	eq(week(), ["The A10 family left. Their house stood empty."], "one leaves and one comes in the same week")


func _houses() -> void:
	settled(3)
	F.floors.a1 = 3
	F.stands.erase("a1")
	eq(week(), [], "a house that is being made higher")
	F.stands["a1"] = true
	eq(week(), ["The A10 family had a house three floors high. There was none higher here."], "the first of three floors")
	F.floors.a2 = 3
	eq(week(), [], "the second is not told")
	F.floors.a2 = 4
	come("a2")
	eq(week(), ["The house where the A20 family lived was four floors high now. There was none higher here."], "four floors, two families in it")
	F.homes.erase("a1")                                       # taken down: the family waits for another
	F.plots.erase("a1")
	F.floors.erase("a1")
	F.families -= 1
	eq(week(), ["The house of the A10 family was taken down. It had stood %s." % TownBook.long(int(F.day) - 1 - 2)], "a house taken down")
	settled(5)
	for h in ["a1", "a2"]:
		F.homes.erase(h)
		F.plots.erase(h)
	F.families -= 2
	eq(week(), ["Two houses were taken down."], "two in one week")
	settled(3)
	F.homes.erase("a1")
	F.plots.erase("a1")
	F.homes["new"] = 1
	F.plots["new"] = true
	F.stands["new"] = true
	F.floors["new"] = 2
	F.spots["new"] = F.spots.a1 + Vector2(1, 0)
	eq(week(), [], "a plot that is only known by another number: nothing was taken down")


func _ship_and_towns() -> void:
	settled(3)
	F.ship = {"bought": "olive oil", "sold": "stone"}
	eq(week(), ["A ship nobody knew put in. It bought olive oil and left."], "the first ship")
	eq(week(), [], "once")
	settled(3)
	F.ship = {"bought": "", "sold": "stone"}
	eq(week(), ["A ship nobody knew put in. It sold us stone and left."], "a ship that only sold")
	settled(3)
	F.ship = {"bought": "", "sold": ""}
	eq(week(), ["A ship nobody knew put in."], "a ship that did neither")
	settled(3)
	F.towns = [{"id": 2, "name": "Cala", "isle": "Gorgona", "at": Vector2(900, 0), "moved": 0}]
	eq(week(), [], "a new town none of us has moved to")
	F.towns[0].moved = 1
	eq(week(), ["Some of us went over to Gorgona and began Cala."], "now some have")
	eq(week(), [], "once")
	F.towns.append({"id": 3, "name": "Rio", "isle": "Capraia", "at": Vector2(300, 0), "moved": 2})
	eq(week(), ["Some of us went and began Rio."], "on the same island: no island is named")


func _years() -> void:
	calendar = true
	blank_town()
	week()
	come("a")
	week()                                                    # week 1 is over
	var all := quiet_weeks(14)                                # up to week 15
	eq(all, ["A quiet summer. Nothing to write down, which is also something."], "a season without a line; only one of them in a year")
	eq(week(), ["The first year ended with one family and three boats."], "the year's end")
	eq(TownBook.entries(0)[-1].week, 16, "in its last week")
	eq(quiet_weeks(15).filter(func(t): return t.contains("year ended")), [], "nothing more until the next")
	thing("osteria", Vector2(3, 3), true, "osteria")
	F.year = func(): return {"boats": 0, "best": ""}
	eq(week()[-1], "The second year ended with one family and no boats. The newest building was the osteria.", "with the newest building")
	F.year = func(): return {"boats": 1, "best": "wine"}
	quiet_weeks(15)
	eq(week()[-1], "The third year ended with one family and one boat. More wine than in any year before.", "or with what was made more of than ever")
	F.year = func(): return {"boats": 1, "best": ""}
	quiet_weeks(15)
	eq(week()[-1], "The fourth year ended with one family and one boat.", "an old building is no newest one")
	F.things = [F.things[0]]
	quiet_weeks(14)
	thing("mill", Vector2(3, 13), true, "mill")
	thing("cistern", Vector2(3, 23), true, "cistern")
	week()
	ok(not week()[-1].contains("newest"), "two in one week: neither is the newest")
	blank_town()
	eq(quiet_weeks(40).size(), 1, "a town without people has no years and no quiet seasons")
	calendar = false
	var list := []                                            # the best good, from the records
	for d in range(1, 34):
		list.append({"day": d, "goods": {"coin": {"made": d * 9}, "wine": {"made": 1 if d < 18 else 3}, "oil": {"made": 5}}})
	eq(TownBookFacts.best_good(list, 32), "wine", "more wine than the year before")
	eq(TownBookFacts.best_good(list.slice(0, 17), 16), "", "the first year has none before it")
	eq(TownBookFacts.best_good(list.slice(12), 32), "", "nor when the year before was only the end of one")
	for e in list:
		e.goods.wine.made = 2
	eq(TownBookFacts.best_good(list, 32), "", "as much as before is not more")


func _limits() -> void:
	settled(9)
	come("a9")
	F.made = {"wine": 1, "oil": 1}
	thing("church", Vector2(1, 1), true, "church")
	thing("osteria", Vector2(9, 1), true, "osteria")
	var w := week()
	eq(w.size(), 2, "never more than two in a week")
	ok(w.any(func(t): return t.begins_with("Ten")) and w.any(func(t): return t.contains("church")), "the rarer ones win")
	eq(week(), [], "what did not fit is not written later")
	# never the same wording within a year, over many years of trouble
	settled(3)
	var last := {}
	var twice := ""
	for i in 200:
		if i % 9 == 0:
			F.purse = 0 if int(F.purse) > 0 else 5
		if i % 7 < 3:
			want(10, 5, 5)
		else:
			want(10, 10, 10)
		F.day += 1
		arriving()
		for e in TownBook.look(0, F):
			var t: String = RegEx.create_from_string("(been|after) [a-z0-9]+ week").sub(e.text, "")
			if last.has(t) and int(e.week) - int(last[t]) < 16:
				twice = t
			last[t] = int(e.week)
	eq(twice, "", "no line twice within a year")
	ok(last.size() > 6, "though there was enough to tell (%d wordings)" % last.size())


func _late() -> void:
	blank_town(39)                                            # a save from before the book
	for i in 30:
		come("a%d" % i)
	F.floors.a3 = 4
	F.ship = {"bought": "wine", "sold": ""}
	F.goods_known = {"wine": true, "fish": true}
	F.towns = [{"id": 2, "name": "Cala", "isle": "Gorgona", "at": Vector2(900, 0), "moved": 3}]
	thing("church", Vector2(1, 1), true, "church")
	thing("dock", Vector2(30, 90))
	thing("terrace", Vector2(31, 90))
	thing("stairs", Vector2(32, 90))
	thing("piazzetta", Vector2(33, 90))
	TownBook.from_save(null, [0])
	eq(week(), ["This book was begun in Summer, week 3, the third year. The town was here before it."], "a game loaded without a book: one line")
	F.made = {"wine": 3}
	F.boat = {"out": true, "beach": true}
	eq(week(), [], "and nothing that was there before is told as a first")
	F.things = F.things.filter(func(s): return s.kind != "church")
	eq(week(), ["The church was taken down."], "how long it had stood is not known")
	come("b0")
	F.homes.erase("a5")
	F.plots.erase("a5")
	F.families -= 1
	eq(week(), ["The house of the A50 family was taken down."], "nor of a house")
	F.made = {"wine": 3, "oil": 1}
	eq(week(), [], "wine was there before: oil is not the very first good")
	calendar = true
	to_year_end()
	eq(week()[-1], "The third year ended with 30 families and three boats. New this year: oil.", "what is new is told at the year's end")
	calendar = false
	# saved and loaded with the game: nothing twice
	var kept: Dictionary = str_to_var(var_to_str(TownBook.to_save()))
	var n := TownBook.entries(0).size()
	TownBook.from_save(kept, [0])
	eq(TownBook.entries(0).size(), n, "the book comes back with a save")
	eq(week(), [], "and goes on where it was")
	TownBook.reset()
	ok(TownBook.books.is_empty() and TownBook.text(0) == "", "New game: an empty book")


func _two_towns() -> void:
	blank_town()
	var one := F
	week(0)
	blank_name("Cala")
	F.day = one.day
	var b := F
	week(3)
	F = one
	come("a")
	week(0)
	ok(TownBook.text(0).contains("Porto") and not TownBook.text(0).contains("Cala") and TownBook.text(3).contains("Cala") and TownBook.entries(3).size() == 1, "each town has its own book")
	ok(TownBook.fresh(0) and TownBook.fresh(3), "both have something new")
	TownBook.read(0)
	ok(not TownBook.fresh(0) and TownBook.fresh(3), "one of them is read")
	TownBook.drop(3)
	ok(not TownBook.books.has(3) and TownBook.books.has(0), "a town that is gone takes its book with it")
	F = b


func blank_name(n: String) -> void:
	var keep := TownBook.books
	blank_town()
	TownBook.books = keep
	F.name = n


## The reading of the game: a pretended town field, with the game's own books, homes and records.
class Town:
	extends RefCounted
	var plots := {"houses": []}
	var services := []
	var house_fn := {}
	var house_town := {}
	var households := {}
	var fleet := {"gozzo": 3}
	func isle_name_at(_at) -> String:
		return "Capraia"
	func house_id(h) -> String:
		return str(h.pid)
	func _site_for(_id):
		return null
	func boat_book(_t) -> Dictionary:
		return {"boats": fleet}
	func need_tally(_t, _g) -> Dictionary:
		return {"wanted": 2, "got": 1}


func _facts() -> void:
	TownBook.reset()
	Play.reset()
	Records.reset()
	Towns.reset_books()
	BuildLive.reset()
	Terraces.walls = []
	var f := Town.new()
	TownBookFacts.day(f)
	ok(TownBook.books.is_empty(), "no well: no book")
	Towns.open_book(Vector2(5, 5), "Porto", true)
	var end := func() -> void:
		Records.today += 1
		var b := Towns.book(0)
		Records.close(0, Records.today, b.stock, int(b.purse), {"goods": {"fish": {"caught": 1, "own": 1}}})
		TownBookFacts.day(f)
	Towns.book(0).purse = 40
	end.call()
	eq(TownBook.text(0), "The first year\n  Spring, week 1. A well was dug and the place was called Porto. There was nobody in it yet.", "a well in the game")
	Play.homes["p1"] = 1
	Play.home_town["p1"] = 0
	Play.arrived = 1
	f.plots.houses.append({"kind": "house", "pid": "p1", "m": Vector2(20, 5), "floors": 2})
	BuildLive.orders["site:1"] = {"kind": "home", "id": "p1", "stands": false, "town": 0}
	end.call()
	eq(TownBook.entries(0).size(), 1, "its house is still going up")
	BuildLive.orders = {}
	var want_ := {"day": 0, "landings": [{"house": "p1", "good": "fish", "landed": true, "n": 2, "own": [], "park": "shore"}]}
	TownBookFacts.evening(0, {"plan": want_})
	end.call()
	eq(TownBook.entries(0)[-1].text, "The %s family came by sea and moved into the first house. They were the only ones." % HomeFacts.surname("p1", 0), "the name is the one on the house's card")
	ok(not TownBook.text(0).contains("boat"), "fish caught with a rod is no boat's")
	want_.landings[0].park = "beach"
	want_.landings[0].n = 0
	TownBookFacts.evening(0, {"plan": want_})
	end.call()
	ok(not TownBook.text(0).contains("boat"), "nor is a boat that brought nothing")
	want_.landings[0].n = 2
	TownBookFacts.evening(0, {"plan": want_})
	end.call()
	eq(TownBook.entries(0)[-1].text, "A boat went out for the first time and came back with fish.", "a boat that did")
	f.services.append({"kind": "chapel", "at": Vector2(9, 9), "town": 0})
	f.services.append({"kind": "pier", "at": Vector2(9, 99), "town": 0, "site": {}})
	f.services.append({"kind": "church", "at": Vector2(900, 9), "town": 4})
	end.call()
	eq(TownBook.entries(0)[-1].text, "The chapel was finished.", "a chapel; not the church of another town, nor a pier that is only begun")
	Towns.book(0).stock = {"lime": 4}
	Records.note(0, "lime", "kiln_made", 4)
	end.call()
	eq(TownBook.entries(0)[-1].text, "The first lime of our own.", "lime, burnt here: the very first good, for fish is none")
	var now := TownBook.entries(0).size()
	Towns.book(0).stock = {"lime": 4, "salt": 5}
	Records.note(0, "salt", "ship_in", 5)
	end.call()
	eq(TownBook.entries(0).size(), now, "salt from a ship is not of our own")
	Play.homes.erase("p1")                                    # the rule for a town nobody is pleased with
	Play.home_town.erase("p1")
	TownBook.emptied(0, "p1", "left")
	Play.fixed["p1"] = {"pid": "p1", "kind": "house"}
	f.plots.houses = []
	end.call()
	ok(TownBook.entries(0)[-1].text.begins_with("The %s family, who came first, left. " % HomeFacts.surname("p1", 0)), "a family that left, and it was the first")
	var e := {"goods": {"fish": {"made": 3, "in": 1, "start": 0, "wanted": 9, "got": 3}, "lemons": {"made": 2, "in": 0, "start": 0, "wanted": 9, "got": 3}}}
	eq(TownBookFacts._want(f, 0, "food", e.goods), {"wanted": 9, "got": 3, "supply": 6}, "all foods together, and each family once")
	eq(TownBookFacts._want(f, 0, "oil", e.goods), {"wanted": 2, "got": 1, "supply": 0}, "a good nobody made this week")
	Towns.book(0).placed = false
	TownBookFacts.day(f)
	ok(TownBook.books.is_empty(), "the well is gone, and the book with it")
	Play.reset()
	Towns.reset_books()
	Records.reset()


## Every line of the data file can be filled in, and is said the way the book speaks.
func _words() -> void:
	var L: Dictionary = TownBook.cfg.lines
	var V := {}
	for k in ["town", "family", "from", "good", "building", "weeks", "n", "Number", "nth", "families", "boats", "season", "isle", "date", "Years"]:
		V[k] = "x"
	for k in L:
		for t in (L[k].texts as Array) + (L[k].get("and", {}) as Dictionary).values():
			var s: String = str(t).format(V)
			ok(not s.contains("{") and s.ends_with(".") and not s.contains("%") and not s.contains("!"), "%s: %s" % [k, t])
	for k in TownBook.cfg.late:
		var s := str(TownBook.cfg.late[k])
		ok(k in ["and", "finished_rest"] or s.ends_with("."), "%s: %s" % [k, s])
	Finds.ready()
	for k in TownBook.cfg.order:
		ok(L.has(k) or k == "find" and Finds.cfg.finds.keys().all(func(id): return L.has("find_" + str(id))), "%s has its line" % k)
