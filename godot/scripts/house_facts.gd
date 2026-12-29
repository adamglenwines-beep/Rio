class_name HouseFacts
extends RefCounted
## House card run HC1 (v1.285): everything the new house card shows for one house, as a plain dictionary.
## Rules only, no drawing: `build` takes plain facts (the families as Households.evaluate gives them, the larder, the
## walks, the costs and what the town holds) and returns the rows, marks and words. The field gathers those facts
## (plot_field.gd card_facts); the card (cards/home_card.gd) only draws what comes back. Every word is in
## data/ui.json house_card.new.words.

static func N() -> Dictionary:
	GameUI.ready()
	return GameUI.cfg.house_card.new


static func word(key: String) -> String:
	return str(N().words.get(key, key))


static func cap(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


## A walk's band from its effort, by the tracking arrows' own limits (data/track.json pace): "quick", "slow",
## "very_slow", and "too_far" when a limit is given and the walk is over it.
static func walk_band(effort: float, limit := -1.0) -> String:
	if is_nan(effort):                                       # (not known yet: PlotField.when_known)
		return "late"
	if is_inf(effort):
		return "none"
	if limit > 0.0 and effort > limit:
		return "too_far"
	return Track.pace_of(effort)


## One need's mark: "green" (met, with a spare at home, or a need that is never stored), "amber" (met, and the
## spare is gone), "red" (not met). Amber is only for a good kept at home whose spare has been eaten.
static func mark_of(met: bool, kept_at_home: bool, spare_gone: bool) -> String:
	if not met:
		return "red"
	return "amber" if kept_at_home and spare_gone else "green"


## inp:
##   use_name, level, top, at_top_words ("" unless the house is at its top), new_time (bool)
##   fams: this house's families, as Households.evaluate gives them ({floor, level, band, needs: {need: {met, effort, reach, from, by}}})
##   ctx: {need: the game's context for Households.why_not}        names: {need: its name in words}
##   served: {need: the name of what serves it ("well", "shrine")}   stored: the needs that are goods ([String])
##   water_words: "" or the line that says which cistern feeds the house
##   rent: {band: coin}                                              people: {adults, children} to a family
##   larder: {} or {places, filled, ate ("" = nothing), spare_gone (bool), hungry (bool)} for the whole house
##   walks: [{key, name, effort, limit}]
##   next_needs: [{need, name, state ("in_reach" / "none_market" / "none_reach")}]
##   costs: [{key, name, need, have}]   fleet: [{key, met, words}]   ready (bool)
##   gives: {families, boats: {name: n}, goods: {name: n}}
##   works: {} or {rows: [{name, came, need}], hours_left, words}
static var stage := {}                # tests only (--housecard): facts laid over the game's, to picture a state the town is not in
static func build(inp_in: Dictionary) -> Dictionary:
	var inp := inp_in
	if not stage.is_empty():
		inp = inp_in.duplicate()
		inp.merge(stage, true)
	var W: Dictionary = N().words
	var fams: Array = (inp.get("fams", []) as Array).duplicate()
	fams.sort_custom(func(a, b): return int(a.floor) < int(b.floor))
	var level := int(inp.get("level", 1))
	var top := int(inp.get("top", level))
	var out := {"title": cap(str(inp.get("use_name", "home"))), "level": level, "top": top,
		"level_words": str(W.level_of) % [level, top]}
	# --- tax and people
	var tax := 0
	for fam in fams:
		tax += Coin.of_family(fam)
	out["tax"] = {"n": tax, "words": str(W.tax_week if bool(inp.get("new_time", false)) else W.tax_day) % tax}
	var P: Dictionary = inp.get("people", {"adults": 2, "children": 2})
	var nf := fams.size()
	out["people"] = {"families": nf, "n": nf * (int(P.adults) + int(P.children)), "adults": nf * int(P.adults), "children": nf * int(P.children),
		"words": str(W.people) % [nf * int(P.adults), nf * int(P.children)]}
	# --- the walks
	var walks := []
	for w in inp.get("walks", []):
		var e := float(w.get("effort", INF))
		var band := walk_band(e, float(w.get("limit", -1.0))) if not bool(w.get("idle", false)) else "too_far"      # (K7: nowhere to work)
		walks.append({"key": str(w.key), "label": str(W.walk_to.get(str(w.key), w.key)), "name": str(w.get("name", "")), "effort": e,
			"limit": float(w.get("limit", -1.0)), "band": band,
			"words": str(W.walk_idle) if bool(w.get("idle", false)) else str(W.walk_none) if band == "none" else "" if band == "late" else "%d · %s" % [roundi(e), str(W.pace.get(band, band))]})
	out["walks"] = walks
	# --- the needs of the family the card shows in full (the lowest floor's), then the others in short
	var rows := []
	var lower := []
	var unmet := PackedStringArray()
	var stored: Array = inp.get("stored", [])
	var L: Dictionary = inp.get("larder", {})
	for i in fams.size():
		var fam: Dictionary = fams[i]
		var miss := PackedStringArray()
		for need in fam.needs:
			var n: Dictionary = fam.needs[need]
			var nm := str((inp.get("names", {}) as Dictionary).get(need, need))
			var met := bool(n.get("met", false))
			var why := "" if met else Households.why_not(need, n, (inp.get("ctx", {}) as Dictionary).get(need, {}))
			if not met:
				miss.append(nm)
				if not unmet.has(nm):
					unmet.append(nm)
			if i > 0:
				continue
			var row := {"need": need, "name": str((W.get("need_names", {}) as Dictionary).get(need, cap(nm))), "met": met, "why": why}
			var is_food: bool = str(need) == "food" and not L.is_empty()
			row["mark"] = mark_of(met, is_food, bool(L.get("spare_gone", false)))
			var e := float(n.get("effort", INF))
			var reach := float(n.get("reach", 0.0))
			if is_food:                                             # kept at home: the larder's places
				var places := int(L.get("places", 1))
				var filled := clampi(int(L.get("filled", 0)), 0, places)
				var ate := str(L.get("ate", ""))
				row["ate"] = ate
				row["own_catch"] = str(L.get("own", "")) if ate != "" else ""      # N4: a fishing family ate of its own catch
				row["sub"] = str(W.last_ate_own if row.own_catch != "" and ate == row.own_catch else W.last_ate) % ate if ate != "" else str(W.last_ate_none)
				if not met:
					row["today"] = str(W.hungry) if bool(L.get("hungry", false)) else str(W.not_met)
				elif row.mark == "amber":
					row["today"] = str(W.fed_spare_gone)
				elif places <= 1:
					row["today"] = str(W.fed_fresh)
				else:
					row["today"] = str(W.fed_spare)
				row["home"] = {"kind": "larder", "places": places, "filled": filled,
					"words": str(W.larder_fresh) if places <= 1 and filled == 0 and met else (str(W.larder_empty) if filled == 0 else str(W.larder_n) % [filled, "" if filled == 1 else "s"])}
			elif stored.has(need):                                  # a good that is not kept at home: where it came from
				row["today"] = str(W.met) if met else str(W.not_met)
				var from := str(n.get("from", ""))
				row["home"] = {"kind": "from", "words": (str(W.from) % from if from != "" else str(W.bought)) if met else cap(why) + "."}
			else:                                                   # in reach or not: how far, and the limit
				row["today"] = str(W.met) if met else str(W.not_met)
				var srv := str((inp.get("served", {}) as Dictionary).get(need, nm))
				var words := ""
				var short := ""
				if need == "water" and met and str(inp.get("water_words", "")) != "":
					words = str(inp.water_words)
				elif is_inf(e):
					words = cap(why) + "." if why != "" else str(W.reach_none) % srv
				elif met or e > reach:
					words = str(W.reach) % [srv, roundi(e), roundi(reach)]
					short = str(W.reach_short) % [cap(srv), roundi(e), roundi(reach)]
				else:
					words = cap(why) + "."
				row["home"] = {"kind": "reach", "words": words, "short": short if short != "" else words, "effort": e, "limit": reach}
			row["hover"] = _hover(row, nm, W)
			rows.append(row)
		if i > 0:
			lower.append({"floor": int(fam.floor) + 1, "level": int(fam.level), "of": fam.needs.size(), "met": fam.needs.size() - miss.size(), "missing": miss,
				"words": str(W.lower_ok) % [int(fam.floor) + 1, int(fam.level)] if miss.is_empty() else str(W.lower_miss) % [int(fam.floor) + 1, int(fam.level), ", ".join(miss)]})
	out["needs_level"] = int(fams[0].level) if not fams.is_empty() else level
	out["needs"] = rows
	out["lower"] = lower
	out["key"] = W.key
	# --- what the next level adds
	var nxt := []
	for nn in inp.get("next_needs", []):
		nxt.append({"need": str(nn.need), "name": cap(str(nn.name)), "state": str(nn.state), "ok": str(nn.state) == "in_reach", "words": str(W.next_state.get(str(nn.state), nn.state))})
	out["next"] = {"level": level + 1, "head": str(W.next_head) % (level + 1), "needs": nxt, "note": str(W.next_note)} if level < top else {}
	# --- the upgrade: its costs, what stops it, what it gives
	var up := {"at_top": level >= top, "top_words": str(inp.get("at_top_words", "")), "level": level + 1}
	if level < top:
		var costs := []
		var reasons := PackedStringArray()
		for nm in unmet:
			reasons.append(str(W.block_need) % nm)
		for c in inp.get("costs", []):
			var ok := int(c.have) >= int(c.need)
			costs.append({"key": str(c.key), "name": str(c.name), "need": int(c.need), "have": int(c.have), "ok": ok,
				"words": "%d %s" % [int(c.need), str(c.name)], "have_words": str(W.have) % int(c.have)})
			if not ok and str(c.key) != "boat":                   # the boat's reason comes from the fleet rule below
				reasons.append(str(W.block_short) % str(c.name))
		for f in inp.get("fleet", []):
			if not bool(f.met):
				reasons.append(str((W.block_fleet as Dictionary).get(str(f.key), f.words)))
		up["costs"] = costs
		up["fleet"] = inp.get("fleet", [])
		up["reasons"] = reasons
		up["ready"] = bool(inp.get("ready", false))
		up["blocked"] = not reasons.is_empty() or not bool(inp.get("ready", false))
		up["head"] = str(W.up_head) % (level + 1)
		up["button"] = str(W.up_button) % (level + 1)
		up["line"] = "" if reasons.is_empty() else str(W.blocked) % _list(reasons, str(W.and_word))
		if reasons.is_empty() and not bool(inp.get("ready", false)):
			up["line"] = str(W.not_ready)
		var G: Dictionary = inp.get("gives", {})
		var parts := PackedStringArray()
		if int(G.get("families", 0)) > 0:
			parts.append(str(W.gives_family) % [int(G.families), "y" if int(G.families) == 1 else "ies"])
		for k in G.get("boats", {}):
			if int(G.boats[k]) != 0:
				parts.append("%+d %s" % [int(G.boats[k]), str(k)])
		for k in G.get("goods", {}):
			if int(G.goods[k]) != 0:
				parts.append(str(W.gives_good) % [int(G.goods[k]), str(k)])
		up["gives"] = ", ".join(parts)
		up["gain"] = G                                          # UI3: the same as numbers
	out["upgrade"] = up
	# --- an upgrade under way: what has arrived
	var wk: Dictionary = inp.get("works", {})
	if not wk.is_empty():
		var supplied := bool(wk.get("supplied", true))
		var wr := []
		for r in wk.get("rows", []):
			wr.append({"name": cap(str(r.name)), "came": int(r.came), "need": int(r.need), "words": str(W.works_row) % [cap(str(r.name)), int(r.came), int(r.need)]})
		out["works"] = {"rows": wr, "hours_left": int(wk.get("hours_left", 0)), "words": str(wk.get("words", "")), "head": str(W.works_head) % (int(wk.get("level", level + 1))),
			"supplied": supplied, "time": str(W.works_time) % int(wk.get("hours_left", 0)) if supplied else str(W.works_wait)}
	else:
		out["works"] = {}
	return out


## "a, b and c"
static func _list(parts: PackedStringArray, and_word: String) -> String:
	if parts.size() <= 1:
		return "".join(parts)
	var head := parts.slice(0, parts.size() - 1)
	return ", ".join(head) + (", " if parts.size() > 2 else " ") + and_word + " " + parts[parts.size() - 1]


## The hover box of one need, in plain words.
static func _hover(row: Dictionary, nm: String, W: Dictionary) -> String:
	var H: Dictionary = W.hover
	var home: Dictionary = row.home
	if str(home.kind) == "larder":
		var ate := str(row.get("ate", ""))
		if str(row.mark) == "red":
			return str(H.food_red) + (" " + cap(str(row.why)) + "." if str(row.why) != "" else "")
		var own := " " + str(H.food_own) % str(row.own_catch) if str(row.get("own_catch", "")) != "" else ""
		if str(row.mark) == "amber":
			return str(H.food_amber) % ate + own
		return str(H.food_fresh if int(home.places) <= 1 else H.food_green) % ate + own
	if str(home.kind) == "from":
		if bool(row.met):
			return str(H.good_met) % [cap(nm), str(home.words).left(1).to_lower() + str(home.words).substr(1)]
		return str(H.good_red) % [cap(nm), str(row.why) if str(row.why) != "" else str(W.not_met).to_lower()]
	if bool(row.met):
		return str(H.reach_met) % [cap(nm), str(home.words)]
	return str(H.reach_red) % [cap(nm), str(home.words)]
