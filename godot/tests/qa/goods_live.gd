extends RefCounted
## K3 (26 Dec 2026): how does every good of a town really move? The game's own rules are played on for some days on a saved town, and every load the rules send
## is written down: what, from where, to where, who carries it, and whether the stock went down at one place and up at the other.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/goods_live.gd [--days=4] [--foods=fish]
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField
var seen := {}                         # load id -> true
var legs := {}                         # "good | from kind > to kind" -> {"n", "loads", "who": {}}


func run(m_) -> void:
	m = m_
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 6:
		await m.get_tree().process_frame
	if QA.arg("foods") != "":
		RealCarry.cfg.live_foods.foods = Array(QA.arg("foods").split(","))
		f._live_sig = ""
	if QA.arg("marks") != "":                                          # what the places say of the fish
		for tid in Towns.ids():
			for mk in Track.marks(f.track_facts(tid, QA.arg("marks", "fish"))).marks:
				print("Goods: mark at %s: %d%s: %s" % [str(mk.at), int(mk.n), " RED" if bool(mk.red) else "", str(mk.lines)])
	if QA.has("anchovy"):                                        # a fishing house takes up anchovies, and a clothes stall their sale (the late town has neither)
		for h in f.plots.houses:
			if str(h.get("use", "")) == "fishing" and int(h.get("town", 0)) == 0 and str(h.get("kind", "")) != "annex":
				Trades.cfg.trades.anchovy.near_within = 9999.0          # (wherever its ground is)
				print("Goods: anchovies: chosen at %s: %s" % [f.house_id(h), Uses.choose(f.plots.houses, h, "anchovy")])
				break
		for sv in f.services:
			if str(sv.kind) == "clothing_stall":
				sv["kind"] = "anchovy_stall"
				break
		f.refresh(false)
	if QA.arg("route") != "":                                    # --route=lemons: a boat brings that food from the first town to the second
		var g := QA.arg("route")
		var st := ""
		for i in f.services.size():
			var sv: Dictionary = f.services[i]
			if int(sv.get("town", 0)) == 1 and Trades.cfg.stores.has(str(sv.kind)) and not sv.has("site"):
				st = str(sv.get("key", ""))
		Towns.book(0).get_or_add("caps", {})[g] = 4                            # (the first town may sell only four a day itself: the rest is for the boat)
		Routes.list.append({"id": 990, "from": 0, "to": 1, "good": g, "boat": "gozzo", "days": 0, "waiting": 0, "last": 0, "every": 1})
		print("Goods: route for %s, store %s, boats %s" % [g, st, str(Routes.cfg.boats.keys())])
	if QA.has("facts"):
		facts()
	var days := int(QA.arg("days", "4"))
	for d in days:
		var d0 := Coin.rent_days
		var t0 := Time.get_ticks_usec()
		while Coin.rent_days == d0:
			f._play_tick(float(Coin.cfg.rent.every_seconds) / 240.0)
			look()
		print("Goods: day %d: %s (%d ms)" % [Records.today, fed_line(), (Time.get_ticks_usec() - t0) / 1000])
		if QA.has("anchovy"):
			print("Goods:   anchovies: landings %s, trips %s, stalls %s, why %s, %s" % [str((LiveFish.towns[0].plan.landings as Array).filter(func(L): return str(L.get("good", "")) == "anchovies").map(func(L): return [L.house, L.n, L.own, L.to, L.park, L.hour, L.ashore])), str((f.trade_by[0].makers as Array).filter(func(q): return str(q.good) == "anchovies")), str((f.trade_by[0].stalls as Array).filter(func(q): return str(q.good) == "anchovies")), str((f.trade_by[0].why as Array).filter(func(q): return str(q.get("good", "")) == "anchovies")), str(f.trade_by[0].goods.get("anchovies"))])
		if QA.arg("route") != "":
			print("Goods:   route %s, the sum has %s" % [str(Routes.list.back()), str(f.trade_by[0].goods.get(QA.arg("route"))) + " live " + str(f.live_held(0, QA.arg("route")))])
			print("Goods:   brought %s, to the stores %s, landings of boats %s" % [str(Towns.book(1).get("brought", {})), str(Towns.book(1).get("brought_store", {})), str((LiveFish.towns[1].plan.landings as Array).filter(func(L): return str(L.house).begins_with("boat")).map(func(L): return [L.house, L.n, L.to, L.eff]))])
	var ks := legs.keys()
	ks.sort()
	for k in ks:
		print("Goods: live: %s: %d in %d loads, by %s" % [k, legs[k].n, legs[k].loads, str(legs[k].who)])
	for tid in LiveFish.towns:
		print("Goods: town %s: every crate counted: %s; %s" % [str(tid), str(LiveFish.balance(LiveFish.towns[tid]).ok), str(LiveFish.towns[tid].count)])
	print("Goods: done")
	m.get_tree().quit()


func fed_line() -> String:
	var out := PackedStringArray()
	for tid in Towns.ids():
		var fed := 0
		var hungry := 0
		for fa in f.last_fams if Towns.ids().size() == 1 else f.fams_by.get(tid, []):
			if bool(fa.get("needs", {}).get("food", {}).get("met", true)):
				fed += 1
			else:
				hungry += 1
		var T: Dictionary = LiveFish.towns.get(tid, {})
		out.append("%s %d fed %d hungry, spoiled %d" % [str(Towns.book(tid).name), fed, hungry, int(T.get("count", {}).get("spoiled", 0))])
	return "; ".join(out)


func look() -> void:
	for tid in LiveFish.towns:
		for ld in LiveFish.towns[tid].get("loads", []):
			var id := "%s:%s:%s" % [str(tid), str(ld.id), str(ld.get("leg", ""))]
			if seen.has(id) or int(ld.get("n", 0)) <= 0:
				continue
			seen[id] = true
			for b in ld.items:
				var k := "%s | %s > %s" % [LiveFish.food_of(b), str(ld.from).get_slice(":", 0), str(ld.to).get_slice(":", 0)]
				var L: Dictionary = legs.get_or_add(k, {"n": 0, "loads": 0, "who": {}})
				L.n += int(b[0])
				L.loads += 1
				L.who[str(ld.who)] = int(L.who.get(str(ld.who), 0)) + 1


## What the day's sum of each town says of each good.
func facts() -> void:
	for tid in Towns.ids():
		var w: Dictionary = f.trade_by.get(tid, {})
		print("Goods: town %d %s level %s: stock %s" % [tid, str(Towns.book(tid).name), str(Towns.book(tid).get("level")), str(Towns.book(tid).stock)])
		var kinds := {}
		for s in f.services:
			if int(s.get("town", 0)) == tid:
				kinds[str(s.kind)] = int(kinds.get(str(s.kind), 0)) + 1
		print("Goods:   places ", kinds)
		for g in w.get("goods", {}):
			var G: Dictionary = w.goods[g]
			if int(G.caught) + int(G.get("sold", 0)) + int(G.get("brought", 0)) > 0:
				print("Goods:   %s made %d, own %d, carried %d, sold %d, brought %d, no stall %d" % [g, G.caught, G.own, G.carried, G.sold, int(G.get("brought", 0)), G.no_stall])
		print("Goods:   porters ", (w.get("carry", {}) as Dictionary).get("porters", -1), " deliver ", Choices.of(Towns.book(0)))
		print("Goods:   trips ", w.get("trips", []).map(func(t): return "%s %s n%d %s" % [t.id, t.good, t.n, ("store %d" % t.store) if t.has("store") else ("stall %d" % t.stall)]))
		print("Goods:   gave ", w.get("stores", []).map(func(t): return t.gave), " doors ", w.get("doors", []).size(), " brought ", Towns.book(tid).get("brought", {}), Towns.book(tid).get("brought_store", {}), " made ", w.get("made", {}))
	print("Goods: routes ", Routes.list)
