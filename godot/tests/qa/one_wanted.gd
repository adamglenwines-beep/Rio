extends "res://tests/qa/production_card.gd"
## NUM1 (31 Dec 2026): what the list, the chain, the top bar and the cards say of the same good in the same week.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=faith --qa=res://tests/qa/one_wanted.gd --parts=TABLE


func title() -> String:
	return "One wanted"


func parts() -> Array:
	return ["TABLE", "MARKS", "WORK"]


## One line a good, and that nobody says anything else.
func table(tag: String) -> void:
	for t in Towns.ids():
		var ids := [t]
		if (Records.days.get(t, []) as Array).is_empty():
			continue
		var bar := {"food": f.needed_a_day(t, "food")}
		for fuel in [true, false]:
			for g in f.used_goods(t, fuel):
				bar[str(g.key)] = int(g.line.needed)
		for r in ProdFacts.rows(ids, ProdFacts.keys(ids, "level")):
			var key := str(r.key)
			if key == "coin":
				continue
			var model := Chain.build(f, ids, key, 1) if key != "food" else {}
			var mk := {}
			for x in model.get("market", []):
				if str(x.name) == Chain.title(key):
					mk = x
			var fix := ProdFacts.mend(ids, r)
			var words := "%s / %s" % [fix.get("words", ""), fix.get("sub", "")]
			var W := ProdFacts.who_wants(ids, key)
			var said := "%s t%d %-11s made %3d want %3d store %3d need %3d short %3d %s%s| %s | %s" % [tag, t, key, r.made, r.want, r.store, r.asked, r.short, "BARRED " if r.barred else "", "idle " if r.stopped else "", words, str(model.get("sources", [{}])[0].get("who", ""))]
			print("N ", said)
			check(mk.is_empty() or roundi(float(mk.demand)) == roundi(float(r.want)), "the chain's wanted is the list's: %s" % str(mk) if not mk.is_empty() else "no market line")
			check(not bar.has(key) or int(bar[key]) == roundi(float(r.want)) or float(r.want) == 0.0, "the top bar's needed is the list's: %s" % str(bar.get(key)))
			check(roundi(float(W.families) + float(W.workshops) + float(W.away) + float(W.missed)) == roundi(float(r.want)), "who wanted it adds up: %s" % str(W))
			check(not words.contains("enough makers"), "no 'enough makers'")
			check(not (bool(r.barred) and str(fix.get("why", "")) in ["add", "nobody"]), "it does not reach them: not 'Add a family' (%s)" % words)
			check(float(r.short) <= 0.0 or not fix.is_empty(), "it says why families go without " + key)
			var idles := ProdWork.idle(ids, key)
			for s in model.get("sources", []):
				if str(s.key) == key and not idles.is_empty():
					check(str(s.who) != str(GameUI.cfg.chain.words.nobody), "the chain does not say nobody makes %s: %s, %s" % [key, s.who, s.idle])
			for x in [str(words)] + ProdFacts.people(ids, key, "in").map(func(p): return str(p.words)):
				check(not x.contains("%"), "whole words: " + x)


func _TABLE() -> void:
	table("load")
	var t: int = Towns.ids()[0]
	for u in f.function_list():
		if ProdWork.makes(str(u)).is_empty():
			continue
		print("N work %-18s makes %s uses %s here %d more %s" % [u, ProdWork.makes(str(u), {}, t), ProdWork.uses(str(u)), ProdWork.here(t, str(u)), ProdWork.more(t, str(u))])
	print("N hour ", (LiveFish.towns.get(Towns.active, {}) as Dictionary).get("hour", -1.0), " day ", Records.today)


## The weeks of a few goods, one after the other.
func _WEEKS() -> void:
	for t in Towns.ids():
		for key in ["food", "fuel", "fish", "tuna", "clothing", "pottery", "wine", "oil", "fibre", "furniture", "bread"]:
			var O := ProdFacts.over([t], key, 24)
			print("N t%d %-9s made %s\nN %14s want %s\nN %14s asked %s\nN %14s short %s\nN %14s store %s" % [t, key, str(O.made), "", str(O.want), "", str(O.asked), "", str(O.short), "", str(O.store)])
	for i in range(-5, 0):
		var e: Dictionary = Records.days[Towns.ids()[0]][i]
		print("N ", e.day, " pottery ", e.goods.get("pottery", {}), " oil ", e.goods.get("oil", {}))


## So many hours of the game go by.
func hours(n: float) -> void:
	var left := n
	while left > 0.0:
		await _secs(float(Coin.cfg.rent.every_seconds) / 24.0 * minf(left, 1.0))
		left -= 1.0


## A plain home takes up this work (as "Change work" does it). Gives its id, "" = none can.
func take_up(t: int, use: String) -> String:
	for id in f.jobless_homes(t):
		for h in f.plots.houses:
			if Play.plot_id(h) == id and str(h.get("use", "home")) == "home" and Uses.can(h, use) == "":
				if Uses.choose(f.plots.houses, h, use) == "":
					f.refresh(false)
					f.finish_steps()
					return f.house_id(h)
	return ""


## When does a change of work show in the list? The small sign must say so, and be gone when it does.
func _WHEN() -> void:
	var t: int = Towns.ids()[0]
	await hours(float(QA_arg("at", "4")))
	print("N hour %.1f day %d" % [f.day_hour(), Records.today])
	var use := {"pottery": "potter", "clothing": "clothing_workshop", "fuel": "woodcutter", "fish": "fishing"}
	if QA_arg("more", "") != "":
		use = {"furniture": "furniture_maker", "stone": "quarry", "fibre": "fibre_gatherer", "clay": "clay_digger", "shellfish": "shellfish"}
	var was := {}
	var told := {}
	var where := {}
	for k in use.keys():
		was[k] = ProdFacts.rows([t], [k])[0].made
		var add: int = ProdWork.more(t, use[k]).n
		var id := take_up(t, use[k])
		if id == "":
			print("N no free home can be ", use[k])
			use.erase(k)
			continue
		where[k] = id
		var B := ProdWork.begun([t], k)
		told[k] = int(B.get("left", 0))
		var fams: int = (f.fam_by_house.get(id, []) as Array).size()
		print("N %s: %s, %d families: '%s'; the town could use %d more, now %d" % [use[k], id, fams, ProdWork.begun_words(B) if not B.is_empty() else "", add, ProdWork.more(t, use[k]).n])
		check(int(B.get("n", 0)) == fams, "%s: %d have begun" % [k, fams])
		check(int(ProdWork.begun([t], k, id).get("n", 0)) == fams, "%s: its own card says so too" % k)
		check(ProdWork.more(t, use[k]).n == maxi(0, add - fams), "%s: the town needs so many fewer" % k)
	for d in range(1, 4):
		await hours(24.0)
		var s := ""
		for k in use:
			var now: float = ProdFacts.rows([t], [k])[0].made
			var B := ProdWork.begun([t], k, where[k])                  # (of this house: a family that moves in elsewhere that week is new too, and rightly has the sign)
			s += " %s %d>%d %s;" % [k, was[k], now, str(B)]
			check(B.is_empty() == (d >= told[k]), "%s: after %d sunrises the sign is %s (it had said %d)" % [k, d, str(B), told[k]])
			if d == told[k] and not k in ["fibre", "stone", "clay"]:                                         # (who works for the stock may be at his limit)
				check(now > was[k], "%s: and then it shows: %d, before %d" % [k, now, was[k]])
			if d < told[k] and Records.is_stored(k):
				check(absf(now - was[k]) <= 3.0, "%s: not before that: %d, before %d" % [k, now, was[k]])
		print("N day %d hour %.1f:%s" % [Records.today, f.day_hour(), s])


func card() -> HomeCard:
	return f.picker_box.get_node_or_null("HomeCard") as HomeCard


func in_card(nm: String) -> Control:
	return f.picker_box.find_child(nm, true, false) as Control


func words_of(c: Control) -> String:
	return "" if c == null else str(c.get("text")) if c is Label else " ".join(c.find_children("*", "Label", true, false).map(func(l): return l.text))


## "Change work" with real clicks: what every work says, whether it all fits; then a change, and its small signs on the card, in the list and in the chain.
func _WORK() -> void:
	var t: int = Towns.ids()[0]
	var h := {}
	for id in f.jobless_homes(t):
		for q in f.plots.houses:
			if h.is_empty() and Play.plot_id(q) == id and str(q.get("use", "home")) == "home" and Uses.can(q, "woodcutter") == "" and not (f.fam_by_house.get(f.house_id(q), []) as Array).is_empty():
				h = q
	if h.is_empty():
		check(false, "a plain home with a family")
		return
	var id: String = f.house_id(h)
	f.picked = h.m
	f._fill_picker()
	await _frames(3)
	var t0 := Time.get_ticks_usec()
	card().open_side("pick", true)
	print("N the box opens in %.1f ms" % [(Time.get_ticks_usec() - t0) / 1000.0])
	await _frames(4)
	var view: Rect2 = m.get_viewport().get_visible_rect()
	var tall := {}
	var said := {}
	for u in f.function_list():
		var use := str(u)
		var b := in_card("Fn_" + use) as Button
		if b == null:
			check(false, "a picture for " + use)
			continue
		var c := b.get_global_rect().get_center()
		await pt._in_move(c + Vector2(2, 0))
		await pt._in_move(c)
		await _frames(3)
		var tell := in_card("Tell") as Label
		var s := tell.text
		said[use] = s
		tall[roundi((in_card("Side") as Control).size.y)] = use
		check(view.encloses(tell.get_global_rect()), "%s: its words are on the screen (%s)" % [use, tell.get_global_rect()])
		if b.disabled:
			check(s.contains(str(b.get_meta(&"why"))), "%s is grey and says why: %s" % [use, s])
		if ProdWork.makes(use).is_empty():
			continue
		check(s.contains("One family: ") and s.contains("Here: %d" % ProdWork.here(t, use)), "%s says what a family makes and how many are at it: %s" % [use, s])
		var more: int = int(b.get_meta(&"more"))
		check((more > 0) == s.contains("could use %d more" % more), "%s: +%d in the corner and in the words: %s" % [use, more, s])
	for k in said:
		print("N says %-18s %s" % [k, str(said[k]).replace("\n", " | ")])
	check(tall.size() == 1, "the box keeps its height from one work to the next: %s" % str(tall))
	if QA_arg("out", "") != "":
		await _panel("change_work")
	var was: int = ProdWork.here(t, "woodcutter")
	(in_card("Fn_woodcutter") as Button).pressed.emit()
	f.finish_steps()
	await _frames(6)
	check(ProdWork.here(t, "woodcutter") > was, "it is taken up: %d woodcutters, before %d" % [ProdWork.here(t, "woodcutter"), was])
	card().open_side("work", true)
	await _frames(3)
	check(words_of(in_card("Fact_New")).contains("next sunrise"), "its card says when it shows: '%s'" % words_of(in_card("Fact_New")))
	if QA_arg("out", "") != "":
		await _panel("work_new")
	f.picker.hide()
	await opened()
	await pick("fuel")
	await _frames(6)
	var soon := texts("Soon")
	check(soon.contains("new famil") and soon.contains("next sunrise"), "so does the Production screen: '%s'" % soon)
	print("N soon: ", soon, " | ", ProdWork.begun([t], "fuel", id))
	if QA_arg("out", "") != "":
		await _panel("soon")


## The signs of the list with weeks that are made up: too little made, enough made that does not arrive, makers that stand idle, nothing wrong, and no week written down yet.
func _MARKS() -> void:
	await opened()
	var t: int = P.towns()[0]
	var e: Dictionary = Records.days[t][-1]
	var kept: Dictionary = e.duplicate(true)
	var spot: Vector2 = Towns.book(t).at
	var finder := FixFacts.facts
	var held := ProdFacts.held
	FixFacts.facts = Callable()                                  # (the week is made up: the town itself is not asked)
	ProdFacts.held = Callable()
	var put := func(key: String, n: Array, why := []) -> void:   # n: wanted, got, made, spoiled
		e.goods[key] = Records._blank()
		e.goods[key].merge({"made": n[2], "used": n[1], "lost": n[3], "wanted": n[0], "got": n[1], "by": {"made": n[2], "bought": n[1], "spoiled": n[3]}}, true)
		e.idle = e.idle.filter(func(w): return str(w.key) != key) + why
	var tired := [{"key": "clothing", "good": "clothing", "reason": "no_carrier", "n": 4, "at": spot, "id": "zone:1:1"}]
	put.call("wine", [30, 10, 10, 0])
	put.call("pottery", [40, 25, 60, 0])
	put.call("clothing", [6, 6, 6, 0], tired)
	put.call("fuel", [90, 90, 95, 0])
	for w in [["wine", "short", "Short by", 30], ["pottery", "barred", "Does not reach", 40], ["clothing", "idle", "", 6], ["fuel", "", "", 90]]:
		P._sig = ""
		P.good = str(w[0])
		P.refresh()
		await _frames(3)
		var l := at("Good_" + str(w[0]))
		(P.list.get_parent() as ScrollContainer).ensure_control_visible(l)
		var said := texts("State")
		print("N mark %s: '%s'; %s" % [w[0], l.get_meta("mark"), said])
		check(str(l.get_meta("mark")) == str(w[1]), "%s has the sign '%s' (%s)" % [w[0], w[1], l.get_meta("mark")])
		check(str(w[2]) == "" and at("ShortBy") == null or str(w[2]) != "" and said.contains(str(w[2])), "%s: its box says '%s': %s" % [w[0], w[2], said])
		check(roundi(float(l.r.want)) == int(w[3]), "%s: wanted %d (%d)" % [w[0], w[3], roundi(float(l.r.want))])
		check(not said.contains("enough makers") and not said.contains("Nobody makes it here"), "%s: no reason that is not true: %s" % [w[0], said])
		check(str(w[1]) != "barred" or not said.contains("Add "), "%s: enough is made, so it does not ask for more makers: %s" % [w[0], said])
		if QA_arg("out", "") != "":
			await _panel("mark_" + str(w[0]))
	var all := Records.days
	Records.days = {}
	P._sig = ""
	P.refresh()
	await _frames(3)
	check(P.list.get_child_count() == 0 and P.chart.empty.contains("not over yet"), "before the first sunrise: '%s'" % P.chart.empty)
	Records.days = all
	Records.days[t][-1] = kept
	FixFacts.facts = finder
	ProdFacts.held = held
	P.close()


static func QA_arg(name: String, other: String) -> String:
	return (load("res://tests/qa/qa.gd")).arg(name, other)
