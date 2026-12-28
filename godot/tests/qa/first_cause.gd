extends RefCounted
## WHY1 (29 Dec 2026): what the finder of the first cause (scripts/first_cause.gd) says of a saved town: for each town what holds back the most families, and with what the game knows beside it, so that it
## can be judged by hand. And how long it takes.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/first_cause.gd [--days=3: played on first] [--steps=240] [--hour=11: and on to this hour of the next day]
##     [--one=osteria: some families without this need, one by one]
const QA := preload("res://tests/qa/qa.gd")
var f: PlotField


func run(m) -> void:
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 6:
		await m.get_tree().process_frame
	var step := float(Coin.cfg.rent.every_seconds) / float(QA.arg("steps", "240"))
	for d in int(QA.arg("days", "3")):
		var d0 := Coin.rent_days
		while Coin.rent_days == d0:
			f._play_tick(step)
	var guard := 0
	while QA.arg("hour", "") != "" and f.day_hour() < float(QA.arg("hour", "11")) and guard < 2000:
		guard += 1
		f._play_tick(step)
	f.refresh(false)
	for tid in Towns.ids():
		told(tid)
	speed()
	screen(m)
	if QA.arg("mend", "") != "":
		mend(step)
	m.get_tree().quit()


## Is it true? Do what the answer asks for (here: more families at the trade that is short) and play on: fewer families should go without that good, and more of them can move up.
## --mend=clothing_workshop:3 = three plain homes of town 0 with the most families take up this trade; --mend=none:0 = the same days with nothing done, to compare with.
func mend(step: float) -> void:
	var way := QA.arg("mend", "").split(":")
	count("before")
	var homes := f.plots.houses.filter(func(h): return str(h.get("use", "home")) == "home" and int(h.get("town", 0)) == 0 and (f.fams_by.get(0, []) as Array).any(func(fam): return str(fam.house) == f.house_id(h)))
	homes.sort_custom(func(a, b): return [-many(a), f.house_id(a)] < [-many(b), f.house_id(b)])
	var done := 0
	for h in homes:                                            # (the houses where the most families live, so that few houses are enough)
		if done < int(way[1]) and Uses.choose(f.plots.houses, h, way[0]) == "":
			done += 1
	f.refresh(false)
	print("Why mend %s: %d houses changed, %d families work there now" % [QA.arg("mend", ""), done, (f.fams_by.get(0, []) as Array).filter(func(fam): return use_of(str(fam.house)) == way[0]).size()])
	for d in int(QA.arg("after", "4")):
		var d0 := Coin.rent_days
		while Coin.rent_days == d0:
			f._play_tick(step)
		count("day %d" % (d + 1))
	while f.day_hour() < 11.0 or f.day_hour() > 12.0:
		f._play_tick(step)
	f.refresh(false)
	count("at the end")
	told(0)


func many(h: Dictionary) -> int:
	return (f.fams_by.get(0, []) as Array).filter(func(fam): return str(fam.house) == f.house_id(h)).size()


func use_of(id: String) -> String:
	for h in f.plots.houses:
		if f.house_id(h) == id:
			return str(h.get("use", "home"))
	return ""


func count(when: String) -> void:
	var without := {}
	var levels := {}
	for fam in f.fams_by.get(0, []):
		levels[int(fam.level)] = int(levels.get(int(fam.level), 0)) + 1
		for need in fam.needs:
			if not bool(fam.needs[need].met):
				without[need] = int(without.get(need, 0)) + 1
	print("Why mend %s, %s: %d families, by level %s, without %s" % [QA.arg("mend", ""), when, (f.fams_by.get(0, []) as Array).size(), str(levels), str(without)])


func told(tid: int) -> void:
	var C := WhyFacts.of(f, tid)
	for st in C.work.get("stalls", []):                       # (the day's sum numbers the town's things as WhyFacts does)
		if str(C.services[int(st.service)].kind) != str(st.kind):
			print("Why: WRONG: stall %d is a %s" % [int(st.service), str(C.services[int(st.service)].kind)])
	var R := FirstCause.town(C)
	print("Why: town %d (%s), hour %.1f: %d families, %d miss something, %d needs missed, %d of them without a sure cause, %d different answers" % [tid, "", float(C.T.get("hour", 0.0)), R.families, R.without, R.asked, R.unsure, (R.by as Array).size()])
	for b in R.by:
		var A: Dictionary = b.one
		print("Why:   %3d × %s%s of %s for %s; chain %s, %d of %d, at %s; also %s" % [b.n, b.cause if b.cause != "" else "NOT KNOWN (%s)" % b.known, "" if b.sure else " (not sure)", b.good, str(b.needs), " < ".join(PackedStringArray(A.chain)), A.n, A.short, A.key,
			str((A.also as Array).map(func(q): return "%s %s %d" % [q.cause, q.good, q.n]))] + (" have %s" % str(A.have) if A.has("have") else ""))
	var goods := {}
	for b in R.by:
		for g in (b.one.chain as Array) + (b.one.get("have", []) as Array):
			goods[g] = true
	for g in goods:
		if g in ["food", "delicacy"]:
			continue
		var E: Dictionary = C.day.get("goods", {}).get(g, {})
		var S := FirstCause._supply(C, g)
		print("Why stalls: %s %s" % [g, str(FirstCause._stalls(C, g).map(func(st): return "%s%s holds %d" % [st.key, "" if st.staffed else " NO SELLER", LiveFish.held_food(C.T, st.key, g)]))])
		print("Why:     %s: supply %s; yesterday %s; lies %s; waits %s; why %s; makers %s" % [g, str(S), str(E.get("by", {})), str(lies(C, g)), str(C.waits.filter(func(w): return w.good == g).map(func(w): return "%s>%s %d %s %.1fh" % [w.at, w.to, w.n, w.why, w.since])),
			str(C.work.why.filter(func(y): return FirstCause._is(C, y, g)).map(func(y): return "%s %s %d" % [y.id, y.words, y.n])), str(C.work.makers.filter(func(y): return FirstCause._is(C, y, g)).map(func(y): return "%d/%d by %d" % [y.made, y.get("could", y.made), y.n]))])
	# what the production screen's "To fix it" says of the same goods (its words and look stay as they are)
	CardKit.ready()
	var ids := [tid]
	for r in ProdFacts.rows(ids, Records.keys(ids)):
		var was := ProdFacts.said(ids, r)                        # FOOD1: before the finder, and now
		var M := ProdFacts.mend(ids, r)
		if M.is_empty() and was.is_empty() or r.key == "food":
			continue
		var S := FirstCause.supply(C, str(r.key))
		print("Why screen: town %d %s: short %d; %s: %s (%s) -> %s (%s); the finder: %s" % [tid, r.key, int(r.short), "same" if str(was) == str(M) else "OTHER", was.get("words", "-"), was.get("why", ""), M.get("words", "-"), "%s, could %d" % [M.get("why", ""), S.could],
			str((S.faults as Array).map(func(q): return "%s %s %.0f" % [q.cause, q.good, q.n]))])
	var one := QA.arg("one", "")
	var shown := 0
	for fam in C.fams if one != "" else []:
		var A := FirstCause.of(C, fam, one)
		if not A.is_empty() and shown < 12:
			shown += 1
			print("Why:   %s/%d level %d: %s; need %s; ate %s larder %s bought %s" % [fam.house, fam.floor, fam.level, str(A), str(fam.needs[one]), str(C.T.get("ate_log", {}).get("%s/%d" % [fam.house, fam.floor])), str(C.T.larder.get("%s/%d" % [fam.house, fam.floor])), ""])


func lies(C: Dictionary, g: String) -> Dictionary:
	var out := {}
	for k in C.T.get("places", {}):
		var n := LiveFish.held_food(C.T, k, g)
		if n > 0:
			out[k.get_slice(":", 0)] = int(out.get(k.get_slice(":", 0), 0)) + n
	return out


## FOOD1: how long the production screen takes to open at each good, without the finder and with it (taking turns).
func screen(m) -> void:
	var ui: ProductionUI = m.game_ui.production if m.get("game_ui") != null else m.find_children("*", "ProductionUI", true, false)[0]
	var ask := FixFacts.facts
	var ms := [[], []]
	for turn in 5:
		for key in Records.keys([Towns.active]):
			for w in 2:
				FixFacts.facts = ask if w == 1 else Callable()
				var t0 := Time.get_ticks_usec()
				ui.open(str(key))
				ms[w].append((Time.get_ticks_usec() - t0) / 1000.0)
				ui.close()
	FixFacts.facts = ask
	for a in ms:
		a.sort()
	print("Why time: the screen opens in %.1f ms before, %.1f ms now (middle of %d); the longest %.1f and %.1f" % [ms[0][ms[0].size() / 2], ms[1][ms[1].size() / 2], ms[0].size(), ms[0][-1], ms[1][-1]])


func speed() -> void:
	for tid in Towns.ids():
		var a := []
		var b := []
		var c := []
		for i in 12:
			CarryNow.forget()
			var t0 := Time.get_ticks_usec()
			var C := WhyFacts.of(f, tid)
			var t1 := Time.get_ticks_usec()
			if not (C.fams as Array).is_empty():
				var fam: Dictionary = C.fams[i * 7 % (C.fams as Array).size()]
				for need in fam.needs:
					FirstCause.of(C, fam, need)
			var t2 := Time.get_ticks_usec()
			FirstCause.town(C)
			a.append(t1 - t0)
			b.append(t2 - t1)
			c.append(Time.get_ticks_usec() - t2)
		for x in [a, b, c]:
			x.sort()
		print("Why time: town %d: gathering %.2f ms, one family %.2f ms, the whole town after it %.2f ms (middle of 12)" % [tid, a[6] / 1000.0, b[6] / 1000.0, c[6] / 1000.0])
