class_name TownBar
## Plan T1 (v1.201): the numbers on the top bar, worked out from plain facts. Rules only: no drawing, no
## nodes. plot_field.gd gathers the facts (bar_facts); game_ui.gd draws what comes back.
## Everything tunable is in data/ui.json "top_bar".

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/ui.json")).top_bar


## Families with no trade who are not staffing anything: the jobless, less the boatyards' families and the
## outpost crews (stall keepers are not among the jobless to begin with). Never below 0.
static func free_families(jobless: int, boatwrights: int, crews: int) -> int:
	return maxi(0, jobless - boatwrights - crews)


## Free of total, from total and busy: [free, total].
static func free_of(total: int, busy: int) -> Array:
	return [clampi(total - busy, 0, maxi(total, 0)), maxi(total, 0)]


## Boats by kind, in the order given: [{"kind", "free", "total"}]; a kind the town has none of is left out.
static func boats(order: Array, owned: Dictionary, used: Dictionary) -> Array:
	var out := []
	for k in order:
		var n := int(owned.get(k, 0))
		if n > 0:
			out.append({"kind": str(k), "free": free_of(n, int(used.get(k, 0)))[0], "total": n})
	return out


## Building materials: {good: {"held", "promised", "spare"}}; spare = held less promised, and may be below 0
## (then the town is short of it).
static func materials(goods: Array, stock: Dictionary, promised: Dictionary) -> Dictionary:
	var out := {}
	for g in goods:
		var held := int(stock.get(g, 0))
		var p := int(promised.get(g, 0))
		out[str(g)] = {"held": held, "promised": p, "spare": held - p}
	return out


## What is promised: the sum of these cost lists, each {"cost": {good: n}, "times": n}.
static func promised(lists: Array) -> Dictionary:
	var out := {}
	for l in lists:
		for g in l.cost:
			out[g] = int(out.get(g, 0)) + int(l.cost[g]) * int(l.get("times", 1))
	return out


## The stuck list: one line for each thing that cannot go on: [{"words", "at"?}]. The same words are said
## once; "soft" entries (a choice, not a fault) are left out.
static func stuck(entries: Array) -> Array:
	var out := []
	var said := {}
	for e in entries:
		var w := str(e.get("words", "")).strip_edges()
		if w == "" or bool(e.get("soft", false)) or said.has(w):
			continue
		said[w] = true
		var line := {"words": w}
		if e.get("at") is Vector2:
			line["at"] = e.at
		if e.has("go"):                                         # WHY2: what a click on it does
			line["go"] = e.go
		elif e.has("reason"):
			line["of"] = e
		out.append(line)
	return out


## A day's change as words: "+12", "-3" or "0".
static func signed(n: int) -> String:
	return ("+%d" % n) if n > 0 else str(n)


## A long number made short for the bar: 1234 -> "1.2k", 30385 -> "30k".
static func short(n: int) -> String:
	ready()
	if absi(n) < int(cfg.get("short_from", 10000)):
		return str(n)
	return "%dk" % int(round(n / 1000.0))


## The lines of an item's hover panel: [{"text", "kind": heading | text | quiet | good | short, "at"?: Vector2,
## "open"?: a good for the production screen}]. `F` = PlotField.bar_facts; `of` = " of <town>" or "".
## Live goods L1b: the food panel's lines. fams = [{"needs": {need: {"met"}}}] of the town; groups = the
## needs that are food (ui.json need_groups.food); foods = [{"key", "n", "name"}] in order; seen = {key: true}.
## A family has food when every food need its level has is met (Claude's pick). Returns [heading, has,
## need (left out at 0), {"kind": "foods", "foods": [{key, n, name}]} with only the foods seen].
static func food_lines(fams: Array, groups: Array, foods: Array, seen: Dictionary, home := [0, 0, 0]) -> Array:
	ready()
	var W: Dictionary = cfg.words
	var has := 0
	var lack := 0
	for f in fams:
		var any := false
		var all := true
		for k in groups:
			if (f.needs as Dictionary).has(k):
				any = true
				all = all and bool(f.needs[k].get("met", false))
		if not any:
			continue
		if all:
			has += 1
		else:
			lack += 1
	has += int(home[2])                                         # GOAL1: it lies in their larder (PlotField.food_at_home)
	lack -= int(home[2])
	var out := [{"text": str(W.food_head), "kind": "heading"}, {"text": str(W.food_has) % has, "kind": "text"}]
	if int(home[1]) > 0:
		out.append({"text": str(W.food_promised) % int(home[1]), "kind": "quiet"})
	if lack > 0:
		out.append({"text": str(W.food_need) % lack, "kind": "short"})
	var shown := []
	for g in foods:
		if seen.has(str(g.key)):
			shown.append(g)
	out.append({"text": "", "kind": "foods", "foods": shown})
	return out


## TB1 (28 Dec 2026): "Needed per day: 120". wanted = the number the production screen calls wanted (the field asks for it there); feeds = how much of
## it is there: marked when that is less than one day.
static func needed_line(wanted: int, feeds: int) -> Dictionary:
	ready()
	return {"text": str(cfg.words.needed) % wanted, "kind": "short" if feeds < wanted else "text", "needed": wanted}


## Y12 (26 Dec 2026, Adam: "hover to see the sums"): a day's coin, reason by reason, what came in first: [{"n": with its sign, "words"}]. by = the day's
## entry in Records ("by"); town = the part of the upkeep that is the town's own (-1: not known, then upkeep is one line). They add up to the day's change.
static func sums(by: Dictionary, town := -1) -> Array:
	ready()
	Records.ready()
	var W: Dictionary = cfg.words.coin_by
	var out := []
	var left := by.duplicate()
	for k in W.keys() + by.keys():                            # (a reason the words do not know yet still shows, by its words in the books)
		if not left.has(k):
			continue
		var n := int(left[k])
		left.erase(k)
		if n == 0:
			continue
		var side := str(Records.cfg.reasons[k].side)
		if k == "upkeep" and town >= 0 and town <= n:
			if n > town:
				out.append({"n": town - n, "words": str(cfg.words.coin_buildings)})
			if town > 0:
				out.append({"n": -town, "words": str(cfg.words.coin_town)})
			continue
		out.append({"n": n if side in ["made", "in"] else -n, "words": str(W.get(k, Records.cfg.reasons[k].words))})
	return out


static func lines(id: String, F: Dictionary, of: String, town_name := "") -> Array:
	ready()
	var W: Dictionary = cfg.words
	var out := []
	var add := func(text: String, kind := "text", more := {}) -> void:
		var l := {"text": text, "kind": kind}
		l.merge(more)
		out.append(l)
	if id == "families" or id == "room":
		var f: Dictionary = F.families
		add.call(str(W.families) % [of, int(f.total)], "heading")
		if int(f.free) > 0:
			add.call(str(W.free) % int(f.free), "good", {"at": f.free_at[0]} if not (f.free_at as Array).is_empty() else {})
		else:
			add.call(str(W.free_none), "quiet")
		var names: Array = (f.by_trade as Dictionary).keys()
		names.sort()
		for t in names:
			add.call(str(W.trade) % [str(t), int(f.by_trade[t])], "quiet")
		if int(f.boatwrights) > 0:
			add.call(str(W.boatwrights) % int(f.boatwrights), "quiet")
		if int(f.crews) > 0:
			add.call(str(W.crews) % int(f.crews), "quiet")
		var r: Dictionary = F.room
		add.call(str(W.room) % int(r.room) if int(r.room) > 0 else str(W.room_none).replace("{how}", PlotDraw.how()), "text" if int(r.room) > 0 else "short")
		if int(r.waiting) > 0:
			add.call(str(W.waiting) % int(r.waiting), "short")
		var no: Dictionary = F.get("homes", {})                    # WHY2: plots are free, but nothing to build a home of
		if not no.is_empty():
			add.call(str(no.words), "short", {"go": no.go} if not (no.go as Dictionary).is_empty() else {})
	elif id == "porters" or id == "mules":
		var c: Dictionary = F.carriers
		if not bool(c.on):
			add.call(str(W.carry_off), "quiet")
		add.call(str(W.porters) % c.porters, "heading" if id == "porters" else "text")
		add.call(str(W.mules) % c.mules, "heading" if id == "mules" else "text")
		if int(c.carts[1]) > 0:
			add.call(str(W.carts) % c.carts)
		if int(c.waiting) > 0:
			add.call(str(W.carry_waiting) % int(c.waiting), "short")
		if str(c.get("few", "")) != "":
			add.call(str(c.few), "short")
	elif id in cfg.boats or id == "boats":
		var b: Dictionary = F.boats
		if (b.list as Array).is_empty():
			add.call(str(W.no_boats), "quiet")
		for k in b.list:
			add.call(str(W.boat) % [str(k.kind).capitalize(), int(k.free), int(k.total)], "heading", {"at": b.at})
			for d in b.doing.get(k.kind, []):
				add.call("  " + str(d), "quiet")
			if int(k.free) > 0:
				add.call(str(W.boat_free) % int(k.free), "good")
		if str(b.berths) != "":
			add.call(str(b.berths), "text", {"at": b.at})
		elif not bool(b.has_dock):
			add.call(str(W.no_dock), "quiet")
	elif id == "coin":
		var c2: Dictionary = F.coin
		add.call(str(W.coin) % [of, int(c2.purse)], "heading")
		add.call(str(W.coin_day if bool(c2.whole_day) else W.coin_rent) % signed(int(c2.change)), "good" if int(c2.change) > 0 else ("short" if int(c2.change) < 0 else "text"))
		for q in c2.get("sums", []):                           # Y12: what came in and what went out
			add.call(str(W.coin_sum) % [signed(int(q.n)), str(q.words)])
		add.call(str(W.to_production), "quiet", {"open": "coin"})
	elif id in cfg.materials:
		add.call(str(W.materials) % of, "heading")
		for g in cfg.materials:
			var m: Dictionary = F.materials[g]
			add.call(str(W.material) % [str(g).capitalize(), int(m.held), int(m.promised), int(m.spare)], "short" if int(m.spare) <= 0 else "text", {"open": str(g)})
		add.call(str(W.promised), "quiet")
		add.call(str(W.to_production), "quiet")
	elif id == "town":
		var L: Dictionary = F.level
		add.call(str(W.town) % [town_name, int(L.level), int(L.of), str(L.name)], "heading")
		if str(L.next) == "":
			add.call(str(W.top), "quiet")
		elif (L.missing as Array).is_empty():
			add.call(str(W.next_done) % str(L.next), "good")
		else:
			add.call(str(W.next) % str(L.next))
			for m2 in L.missing:
				add.call("  " + str(m2), "short")
		if int(L.points) > 0:
			add.call(str(W.points) % int(L.points), "good")
		add.call(str(W.switch), "quiet")
	elif id == "stuck":
		add.call(str(W.stuck) % (F.stuck as Array).size(), "heading")
		for s in F.stuck:
			var more := {"at": s.at} if s.has("at") else {}
			if s.has("of"):
				more["of"] = s.of
			if not (s.get("go", {}) as Dictionary).is_empty():
				more["go"] = s.go
			add.call(str(s.words), "short", more)
		add.call(str(W.click), "quiet")
	return out
