@abstract
extends "res://scripts/field/field_cards.gd"
## The field: screens (F3). The top bar, the panel of buttons, the hints and the words that the player reads; the questions that the game asks.
## Part of PlotField: see field_base.gd.

const LANDS := ["flat", "hill", "valley", "island"]
const LAND_NAMES := {"flat": "flat", "hill": "hillside", "valley": "valley by the sea", "island": "island (Capraia)"}
var palette_btn: Button
var panel_extra := Callable()               # supplied by main.gd: (box) adds its own buttons to the panel
var status: Label
var rows_btn: Button                          # Part B (v1.347): "Tidier rows"
var jump_to := Callable()                    # supplied by main.gd: (Vector2) moves the camera there
var forget_btn: Button
var clear_btn: Button
var old_panel: PanelContainer                # the right-hand panel of buttons: the test tools, once the game has its own screen
static var version_text := ""                # supplied by main.gd for the top bar
var water_btn: Button
var cistern_btn: Button
var route_pick := {"good": "fish", "to": -1, "boat": "gozzo", "from_store": "", "to_store": "", "every": 0, "land": false}   # what the dock's panel is about to set up (J4, K3)
var layers_btn: Button
var layer_test: LayerTest
var frame_label: Label  # K6: frames a second, for the player to read on their own machine (Test tools)
var _frame_age := 0.0
var _frame_n := 0
## B4: the question itself: a small box in the middle of the screen, asked every time.
var second_box: PanelContainer
# Adam's bug 2 (v1.152): the Test tools switches' buttons are members, so each switch's handler can update its own
# label (as locals they were captured by the handler while still empty, and the label update crashed).
var routes_btn: Button
var sroutes_btn: Button
var ft_btn: Button
var lim_btn: Button
var lux_btn: Button
var haul_btn: Button
var stone_btn: Button
var wb_btn: Button
var chart_btn: Button
var docks_btn: Button
var rec_btn: Button
var up_btn: Button
var lime_btn: Button
var works_btn: Button
var press_btn: Button
var boats_btn: Button
var psz_btn: Button
var top_btn: Button
var needs_btn: Button
var mat_btn: Button
var lr_btn: Button
var gozzo_btn: Button
var pz_btn: Button
var pzs_btn: Button
var pzt_btn: Button
var sw_btn: Button
var cr_btn: Button
var pier_btn: Button
var berth_btn: Button
var door_btn: Button
var cap_btn: Button
var pzf_btn: Button                         # piazza look run: the floor, slabs or cobbles
var pzw_btn: Button                         # piazza look run: the wall's style
var main_version := ""                  # Q1: the game's version label, for the freeze log (main.gd sets it)
var cottage_btn: Button
var suggest_btn: Button                     # P1: the Test tools setting
var live_btn: Button                        # L2: the live fish switch


## The marking along the lanes is shown while the Roads tool is picked. (COT2: with the plots in hand the ground itself is shown, well_shown.)
func water_shown() -> bool:
	return WaterLine.on() and tool == "draw"


## COT2: what the ground shows (WellGroundView): "plots" = where no well reaches, "cistern" = where one goes; "" = nothing.
func well_shown() -> String:
	if not WaterLine.on() or not Towns.on or land != "island":
		return ""
	if tool == "zone" or tool == "approve":
		return "plots"
	return "cistern" if tool == "place" and place_kind == Cisterns.KIND and Cisterns.on() else ""


## The hover line: what the nearest marked lane stretch says ("" = the mouse is not near a lane).
func water_hint(at: Vector2) -> String:
	if not water_shown():
		return ""
	var best := {}
	var bd := float(WaterLine.cfg.hover_m)
	for m in water_marks_now():
		var d: float = Geometry2D.get_closest_point_to_segment(at, m.a, m.b).distance_to(at)
		if d < bd:
			bd = d
			best = m
	if not best.is_empty() and str(best.get("by", "")) == Cisterns.KIND:   # W2: ground a cistern with room serves
		return Cisterns.say("line_in", {"n": roundi(float(best.effort)), "lim": roundi(Cisterns.reach()), "lv": Cisterns.level_most()})
	return "" if best.is_empty() else WaterLine.say(float(best.effort))


## The shown town's numbers (F1): what the top bar and the hover panels read.
func shown() -> Dictionary:
	if Towns.books.size() > 1:
		return town_sum.get(Towns.active, {})
	return hh


## The shown town's families.
func shown_fams() -> Array:
	if Towns.books.size() > 1:
		return fams_by.get(Towns.active, [])
	return last_fams


## The shown town's own day (fish, wood, stone).
func shown_trade() -> Dictionary:
	if Towns.books.size() > 1:
		return trade_by.get(Towns.active, {})
	return trade


## Make a town the one the top bar shows; `jump` also moves the camera to its well.
func show_town(tid: int, jump := false) -> void:
	if not Towns.books.has(tid):
		return
	Towns.active = tid
	if jump and deliver_view != null and deliver_view.is_open() and deliver_view.tid != tid:   # (O12: he goes to another town in the middle of choosing: the choosing is over, nothing changed)
		deliver_view.put_away(true)
	if jump and jump_to.is_valid() and bool(Towns.book(tid).placed):
		jump_to.call(Towns.book(tid).at)
		_cam_town = tid
	if game_ui and soon():                                    # (tool stops: the bar follows in the next pictures, a part in each)
		game_ui.update_parts()
	elif game_ui:
		game_ui.update()


## X5: gather the depth run's switches at the end of the Test tools, in groups under headings
## (data/ui.json test_groups). Only the order changes; every button keeps what it does.
func _group_test_switches() -> void:
	var G: Dictionary = GameUI.cfg.get("test_groups", {})
	if G.is_empty():
		G = JSON.parse_string(FileAccess.get_file_as_string("res://data/ui.json")).get("test_groups", {})
	var moved := 0
	var wanted := 0
	for grp in G.get("groups", []):
		var head := Label.new()
		head.text = str(grp.heading)
		head.name = "TestGroup_" + str(grp.heading).get_slice(" ", 0) + str(grp.heading).get_slice(" ", 1)
		GameUI.style_label(head, "heading")
		head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		head.custom_minimum_size.x = 200.0
		more_box.add_child(head)
		for st in grp.starts:
			for c in more_box.get_children():
				if c is Button and (c as Button).text.strip_edges().begins_with(str(st)) and c.get_index() < head.get_index():
					more_box.move_child(c, more_box.get_child_count() - 1)
					moved += 1
					break
			wanted += 1
	print("Test tools: %d of %d depth-run switches grouped" % [moved, wanted])


## Plan T1 (v1.201): what a town has promised to building already under way: {good: n}. Houses the player has
## approved to move up (their upgrade's goods) and the stone its founding sites still want. Everything else is
## paid at once when it is built, so it is never owed.
func bar_promised(tid: int) -> Dictionary:
	var lists := []
	for pp in promised_places(tid):
		lists.append({"cost": pp.cost})
	return TownBar.promised(lists)


func edit_hint() -> String:
	if edit_drag >= 0 and edit_ghost_why != "":
		return PlotEdit.say("refused", "", {"why": edit_ghost_why})
	var n := edit_picked().size()
	if PlotEdit.picked_bare != "":
		return str(PlotEdit.cfg.words.bare_tip)
	return PlotEdit.say("none") if n == 0 else (PlotEdit.say("one") if n == 1 else PlotEdit.say("many", n))


## Plan T3 (v1.203): where a town's promised goods are owed, as [{"at", "cost": {good: n}}]: each house
## approved to move up, and each founding site it is sending stone to. The same list bar_promised sums.
func promised_places(tid: int) -> Array:
	var out := []
	var at_of := {}
	for h in plots.houses:
		if str(h.get("kind", "")) != "annex":
			at_of[house_id(h)] = h.m
	for id in Upgrades.waiting:                                 # W1: those that were to move up and could not be paid yet
		if int(house_town.get(id, 0)) == tid and at_of.has(id):
			out.append({"at": at_of[id], "cost": Upgrades.waiting[id].cost})
	for sv in site_list(tid):                                   # W1: a quay, pier or breakwall still being built (N17: a terrace)
		out.append({"at": sv.at, "cost": HarbourSite.lacks(sv.site)})   # (O11 step 6: what is set aside for it is not owed any more)
	for sv in services:
		if Founding.is_site(sv) and int(sv.site.get("from", -1)) == tid:
			var sw := Founding.wants(sv.site)
			out.append({"at": sv.at, "cost": {"stone": maxi(0, int(sw.stone) - int(sv.site.get("coming", {}).get("stone", 0))), "wood": maxi(0, int(sw.wood) - int(sv.site.get("coming", {}).get("wood", 0)))}})
	return out


## Live goods L1b: the food panel's facts for town `tid`: its families' needs and each food with the number
## the town has now (in store, on its stalls, in its stock; goods on the old daily sum show what was left
## when the day was settled). Updates the foods seen.
func food_panel_lines(tid: int) -> Array:
	var town_of := {}
	for h in plots.houses:
		town_of[house_id(h)] = int(h.get("town", 0))
	var fams := []
	for hid in fam_by_house:
		if int(town_of.get(hid, -1)) == tid:
			fams.append_array(fam_by_house[hid])
	var now := {}
	var work: Dictionary = trade_by.get(tid, {})
	for st in work.get("stalls", []):
		var k := Records.day_key(str(st.good))
		now[k] = int(now.get(k, 0)) + maxi(0, int(st.stock) - int(st.sold))
	for so in work.get("stores", []):
		var left: Dictionary = so.get("left", so.get("stock", {}))
		for g in left:
			now[Records.day_key(str(g))] = int(now.get(Records.day_key(str(g)), 0)) + int(left[g])
	var stock: Dictionary = Towns.book(tid).get("stock", {})
	var foods := []
	for g in Trades.cfg.goods:
		if g == "about" or not Records.is_food(str(g)):
			continue
		var n := int(now.get(str(g), 0)) + (int(stock.get(g, 0)) if bool(Trades.cfg.goods[g].get("kept", false)) else 0)
		if is_live_food(str(g)) and LiveFish.towns.has(tid):     # L5: the fish in the town's stores and on its stalls now (K3: every live food)
			n = int(stock.get(g, 0)) if bool(Trades.cfg.goods[g].get("kept", false)) else 0
			var LT: Dictionary = LiveFish.towns[tid]
			for pk in LT.places:
				if str(pk).begins_with("store:") or str(pk).begins_with("stall:"):
					n += LiveFish.held_food(LT, str(pk), str(g))
		if n > 0:
			Records.foods_seen[str(g)] = true
		foods.append({"key": str(g), "n": n, "name": Records.name_of(str(g)).capitalize()})
	var L := TownBar.food_lines(fams, GameUI.cfg.need_groups.food, foods, Records.foods_seen, food_at_home(tid))
	var feeds := 0
	for d in foods:                                            # TB1: is it enough for a day? (NUM1: crates beside crates)
		feeds += int(d.n)
	var wanted := needed_a_day(tid, "food")
	if wanted > 0:
		L[-1]["under"] = TownBar.needed_line(wanted, feeds)
	return L


## GOAL1 (30 Dec 2026): the food number at the top in a town's first days. A family counts as fed from the sunrise at which it eats; in the smallest towns also from the moment its fish is promised at a fisher's door, hours
## before any is caught. So the number stood at 67% with no fish in town, and fell to 0% when the town grew and nobody bought at a door any more, although fish lay in every larder. [families that have food at home and are
## not counted yet, families that are counted and have nothing at home yet, how many of the first lack no other food]: shown with the number, and nothing else is changed by it.
func food_at_home(tid: int) -> Array:
	var out := [0, 0, 0]
	var T: Dictionary = LiveFish.towns.get(tid, {})
	if T.is_empty():
		return out
	var larder: Dictionary = T.get("larder", {})
	var fed := LiveFish.fed(T)
	for fam in fams_by.get(tid, []):
		if not (fam.needs as Dictionary).has("food"):
			continue
		var fk := "%s/%d" % [fam.house, fam.floor]
		var home := not (larder.get(fk, []) as Array).is_empty()
		if bool(fam.needs.food.met):
			out[1] += 0 if home or fed.has(fk) else 1
		elif home:
			out[0] += 1
			out[2] += 0 if GameUI.cfg.need_groups.food.any(func(k): return str(k) != "food" and fam.needs.has(k) and not bool(fam.needs[k].met)) else 1
	return out


## TB1: did some families that wanted this good go without on the day last written down (the production screen's "wanted" and "got")?
func _short_yesterday(tid: int, key: String) -> bool:
	var v: Array = Records.series([tid], key, "wanted", 1).values
	var got: Array = Records.series([tid], key, "got", 1).values
	if not v.is_empty() and float(v[-1]) > 0.0:
		return float(got[-1]) < float(v[-1])
	var t := need_tally([tid], key)
	return int(t.get("got", 0)) < int(t.get("wanted", 0))


## TB1: firewood (only_fuel) or everything else that families use up and is no food: [{"key", "n": what the town has now, "name", "line": TownBar.needed_line, "short": families went without it on the last day}]; a good nobody asks for and nobody has is left out.
func used_goods(tid: int, only_fuel := false) -> Array:
	Trades.ready()
	var out := []
	var stock: Dictionary = Towns.book(tid).get("stock", {})
	var there: Dictionary = LiveFish.there(LiveFish.towns[tid]) if LiveFish.towns.has(tid) else {}
	for g in Trades.cfg.goods:
		if not (Trades.cfg.goods[g] is Dictionary) or str(Trades.cfg.goods[g].get("need", "")) in ["", "food"]:
			continue
		var key := "fuel" if str(g) == "wood" else str(g)          # (by the names the production screen uses)
		if (key == "fuel") != only_fuel:
			continue
		var n := int(stock.get(g, 0)) if bool(Trades.cfg.goods[g].get("kept", false)) else int(there.get(key, 0))
		var wanted := needed_a_day(tid, key)
		if n > 0 or wanted > 0:
			out.append({"key": key, "n": n, "name": Records.name_of(key).capitalize(), "line": TownBar.needed_line(wanted, n), "short": wanted > 0 and _short_yesterday(tid, key)})
	return out


## Live goods L1: the card words for the tracked good's trips into and out of a place, such as "Fish to the
## store house: slow, a long walk with steps". Read from what the map shows (TrackView.last), so empty when
## no good is tracked.
func track_trip_words(at: Vector2, here: String) -> PackedStringArray:
	var out := PackedStringArray()
	if Track.good == "" or track_view == null:
		return out
	var nm := Records.name_of(Track.good).capitalize()
	for t in Track.words_at(track_view.last, at):            # L1b: the words that used to stand on the mark
		out.append(str(t))
	var lines: Array = track_view.last.get("lines", [])
	for ln in lines:
		var p: PackedVector2Array = ln.path
		if bool(ln.get("sea", false)) or not ln.has("effort"):
			continue
		if p[p.size() - 1].distance_to(at) < 1.0:
			out.append(Track.trip_words(nm, "the " + here.to_lower(), float(ln.effort), float(ln.get("climb_share", 0.0))))
		elif p[0].distance_to(at) < 1.0 or (ln.has("home") and (ln.home as Vector2).distance_to(at) < 1.0):   # (X4: a fishing house's fish starts at its boat)
			out.append(Track.trip_words(nm, _place_name(p[p.size() - 1]), float(ln.effort), float(ln.get("climb_share", 0.0)), false))
	if not out.is_empty():
		out.insert(0, str(Track.cfg.words.card_head).replace("{good}", nm))
	return out


## Plan T3: everything about one good in one town that Track.marks needs, as plain facts, read from what
## the day's rules already worked out (the latest records, the day's trade, the stock, the routes).
func track_facts(tid: int, key: String) -> Dictionary:
	Records.ready()
	var b := Towns.book(tid)
	var F := {"town": tid, "reasons": Records.cfg.idle, "makers": [], "users": [], "stalls": [], "stores": [], "doors": [], "sites": [], "queue": [], "idle": [], "hauls": []}
	var stored := Records.is_stored(key)
	var live: bool = is_live_food(key) and LiveFish.towns.has(tid)   # O11 step 8: then what lies where, what waits and what is on the road comes from the crates themselves (_live_marks)
	var idx := []
	for i in services.size():
		if int(services[i].get("town", 0)) == tid:
			idx.append(i)
	var spot: Vector2 = b.at                                  # where the town's stored goods lie: its first store house, else the heap at the well
	for i in idx:
		if Trades.cfg.get("stores", {}).has(str(services[i].kind)) and not services[i].has("site"):
			spot = services[i].at
			break
	var at_of := {}
	for h in plots.houses:
		if str(h.get("kind", "")) != "annex":
			at_of[house_id(h)] = h.m
	var days: Array = Records.days.get(tid, [])
	var made_at := {}
	if not days.is_empty():
		for m in days[-1].get("makers", []):
			if str(m.get("key", "")) == key and m.has("at"):
				F.makers.append({"at": m.at, "made": int(m.get("made", 0)), "id": str(m.get("id", ""))})
				made_at[str(m.get("id", ""))] = int(made_at.get(str(m.get("id", "")), 0)) + int(m.get("made", 0))
		for u in days[-1].get("users", []):
			if str(u.get("key", "")) == key and u.has("at"):
				F.users.append({"at": u.at, "used": int(u.get("used", 0))})
	for w in Records.latest_idle_for([tid], key):
		if live and str(w.reason) == "no_carrier":
			continue
		if w.has("at") and w.at is Vector2:
			F.idle.append({"at": w.at, "reason": str(w.reason), "n": int(w.get("left", int(w.get("n", 0)) if (str(w.get("id", "")).begins_with("route ") or str(w.get("id", "")).begins_with("service ") or str(w.get("id", "")) == "sites") else 0)), "soft": bool(w.get("soft", false))})   # n = the goods lying there, where the rules count goods (a maker's entry counts families)
	var work: Dictionary = trade_by.get(tid, {})
	var stalls: Array = work.get("stalls", [])
	if not stored:
		for st in stalls:
			if Records.day_key(str(st.good)) != key or int(st.service) >= idx.size():
				continue
			var sat: Vector2 = services[idx[int(st.service)]].at
			F.stalls.append({"at": sat, "stock": int(st.stock), "sold": int(st.sold)})
		for tr in work.get("trips", []):                     # live goods L1: each maker's trip, from the house that made the goods to the store house or stall it went to
			if Records.day_key(str(tr.good)) != key or not at_of.has(str(tr.id)):
				continue
			var si := int(tr.get("store", tr.get("stall", -1)))
			if si >= 0 and si < idx.size() and int(tr.n) > 0:      # (O8: 0 = made for its own table only)
				F.hauls.append({"path": track_way(at_of[str(tr.id)], services[idx[si]].at), "n": int(tr.n), "kind": "store" if tr.has("store") else "stall", "id": str(tr.id)})
		for so in work.get("stores", []):
			if int(so.service) >= idx.size():
				continue
			var oat: Vector2 = services[idx[int(so.service)]].at
			var n := 0
			for g in so.get("left", so.get("stock", {})):
				if Records.day_key(str(g)) == key:
					n += int(so.get("left", so.get("stock", {}))[g])
			if n > 0:
				F.stores.append({"at": oat, "n": n})
			for gk in so.get("gave", {}):
				var k := int(str(gk).get_slice("/", 1))
				if Records.day_key(str(gk).get_slice("/", 0)) == key and k < stalls.size() and int(stalls[k].service) < idx.size() and int(so.gave[gk]) > 0:
					F.hauls.append({"path": track_way(oat, services[idx[int(stalls[k].service)]].at), "n": int(so.gave[gk])})
		for gt in gatherers(tid):                              # v1.281: from the trees to the house that picked there
			if Records.day_key(str(gt.good)) == key and not (live and gt.has("ready")):   # (DEMO-LOGI: a straight good's line runs from the trees to where it goes, with the carriers')
				F.hauls.append({"path": track_way(gt.spot, gt.home), "n": int(gt.n), "kind": "gather"})
		for d in work.get("doors", []):
			if Records.day_key(str(d.good)) == key:
				F.doors.append({"at": d.at, "sold": int(d.sold), "stock": int(d.get("stock", d.sold))})
	else:
		if not live:                                          # (Real carrying off: nobody carries, all of it is simply in the store)
			F["pool"] = {"at": spot, "n": int(b.stock.get(key, 0))}
			F.hauls.append_array(Track.input_hauls(spot, F.users, track_way))   # live goods L1: the store to each workshop (clay to the potter)
			for id in made_at:                                    # what the makers' houses sent to the town's store
				if int(made_at[id]) > 0 and at_of.has(id):
					F.hauls.append({"path": track_way(at_of[id], spot), "n": int(made_at[id])})
		for pp in promised_places(tid):
			if int(pp.cost.get(key, 0)) > 0:
				F.sites.append({"at": pp.at, "n": int(pp.cost[key]), "owed": live})   # (owed: said there, but no crate of it lies there)
		for wid in BuildingWorks.list:                          # U2: houses being made bigger: what has come there so far
			var ww: Dictionary = BuildingWorks.list[wid]
			if int(ww.get("town", 0)) != tid or not at_of.has(str(wid)) or int((ww.get("need", {}) as Dictionary).get(key, 0)) <= 0:
				continue
			if str(ww.get("why", "")) != "":
				F.idle.append({"at": at_of[str(wid)], "reason": str(ww.why), "n": 0, "soft": false})
			elif not live:
				F.sites.append({"at": at_of[str(wid)], "n": int(BuildingWorks.came(str(wid)).get(key, 0))})
			if not BuildLive.on():                                  # (O11 step 6: the live carriers' ways have arrows of their own)
				F.hauls.append({"path": track_way(works_spot(tid), at_of[str(wid)]), "n": int(ww.need[key]), "kind": "site"})
		for sv in site_list(tid):                               # W1: ... and what came yesterday to a quay, pier or breakwall still being built
			if not BuildLive.on() and int((sv.site.get("came", {}) as Dictionary).get(key, 0)) > 0:
				F.hauls.append({"path": track_way(works_spot(tid), site_foot(sv)), "n": int(sv.site.came[key]), "kind": "site"})
	if live:                                                  # L5: live fish: the numbers are what is there now
		_live_marks(F, tid, key)
	Routes.ready()
	for r in Routes.list:                                     # the routes that carry it from here, by sea or by land
		if int(r.from) != tid or str(r.good) != key or (int(r.get("last", 0)) <= 0 and r.has("empty")):   # (K3: one just set up, that no boat has sailed yet, has its line too: its goods will go there)
			continue
		if Routes.is_land(r):
			if live:                                              # (O11 step 7: its carriers are among the others)
				continue
			F.hauls.append({"path": track_way(route_end(int(r.from), str(r.get("from_store", ""))), route_end(int(r.to), str(r.get("to_store", "")))), "n": maxi(1, int(r.last))})
		else:
			var da = _dock_of(int(r.from))
			var db = _dock_of(int(r.to))
			if da != null and db != null:
				var off := 5.0 + 3.0 * (int(r.id) % 3)
				F.hauls.append({"path": sea_path(sea_end_of(da, off), sea_end_of(db, off)), "n": maxi(1, int(r.last)), "sea": true, "route": int(r.id)})
	var late := {}                                            # (tool stops: ways that nobody has found yet, ways_missing: their lines come when they are there)
	if _ways_open:
		for q in _ways_wanted:
			late[[q[0], q[1]]] = true
	for h in F.hauls:                                         # K3
		if not late.is_empty() and (h.path as PackedVector2Array).size() == 2 and late.has([h.path[0], h.path[1]]):
			h["late"] = true
		h["good"] = key
		h["town"] = tid
		if not h.has("key"):                                   # O11 step 8: every line has a name that holds when buildings come and go
			h["key"] = "route:%d" % int(h.route) if h.has("route") else "%s:%.1f,%.1f>%.1f,%.1f" % [str(h.get("kind", "way")), (h.path[0] as Vector2).x, (h.path[0] as Vector2).y, (h.path[-1] as Vector2).x, (h.path[-1] as Vector2).y]
	return F


## Plan T1: every number the top bar shows for a town, and the lines of its hover panels, as plain facts.
## The rules are in town_bar.gd; game_ui.gd draws this and nothing else.
func bar_facts(tid: int) -> Dictionary:
	TownBar.ready()
	var b := Towns.book(tid)
	var well: Vector2 = b.at
	var out := {"town": tid}
	# families
	var crews := 0
	var crew_at := []
	for sv in services:
		if sv.has("outpost") and int(sv.outpost.home) == tid:
			crews += int(sv.outpost.get("workers", 0))
			crew_at.append(sv.at)
	var jobless := jobless_homes(tid)
	var wrights := boatwrights(tid)
	var fam := Play.families(tid)
	var free := TownBar.free_families(jobless.size(), wrights.size(), crews)
	var by_trade := {}
	var jobs: Dictionary = trade_by.get(tid, {}).get("jobs", {})
	for id in jobs:
		by_trade[str(jobs[id])] = int(by_trade.get(str(jobs[id]), 0)) + int(Play.homes.get(id, 0))
	var free_at := []                                         # where the free families live, nearest the well first
	var free_ids := {}
	for id in jobless:
		if not wrights.has(id):
			free_ids[id] = true
	for h in plots.houses:
		if h.kind != "annex" and free_ids.has(Play.plot_id(h)):
			free_at.append(h.m as Vector2)
	free_at.sort_custom(func(p, q): return (p as Vector2).distance_to(well) < (q as Vector2).distance_to(well))
	out["families"] = {"total": fam, "free": free, "by_trade": by_trade, "boatwrights": wrights.size(), "crews": crews, "jobless": jobless.size(), "free_at": free_at}
	out["room"] = {"room": int(Play.room_by.get(tid, 0)), "waiting": int(Play.waiting_by.get(tid, 0))}
	# carriers
	var LT := CarryNow.town(tid)                              # O11 step 8: who is out at this moment, and what waits because nobody is free
	var cn := CarryNow.carriers(LT, town_mules(tid))
	out["carriers"] = {"on": not LT.is_empty(), "porters": TownBar.free_of(int(cn.porter[1]), int(cn.porter[0])), "mules": TownBar.free_of(int(cn.mule[1]), int(cn.mule[0])),
		"carts": TownBar.free_of(int(cn.cart[1]), int(cn.cart[0])), "waiting": int(CarryNow.want(tid).n)}
	# boats
	var bb := boat_book(tid)
	var used := boats_used(tid)
	var doing := {}
	var names := town_names()
	for r in Routes.from_town(tid):
		if not Routes.is_land(r):
			(doing.get_or_add(str(r.boat), []) as Array).append("1 on the %s route to %s" % [str(r.good), str(names.get(int(r.to), "?"))])
	for sv in services:
		if sv.has("outpost") and int(sv.outpost.home) == tid:
			(doing.get_or_add(str(sv.outpost.boat), []) as Array).append("1 serving an outpost camp")
	var away := Chart.boats_away(tid)
	for t in Chart.trips:                                      # N37: a boat on its way home from a route that is over
		if int(t.from) == tid and t.has("home"):
			away[str(t.boat)] = int(away[str(t.boat)]) - 1
			(doing.get_or_add(str(t.boat), []) as Array).append("1 on its way home")
	for k in away:
		if int(away[k]) > 0:
			(doing.get_or_add(str(k), []) as Array).append("%d away exploring" % int(away[k]))
	var fishing := int(trade_by.get(tid, {}).get("hulls_used", 0))
	if fishing > 0:
		(doing.get_or_add("gozzo", []) as Array).append("%d fishing" % fishing)
	var dock = _dock_of(tid)
	out["boats"] = {"list": TownBar.boats(TownBar.cfg.boats, bb.get("boats", {}), used), "doing": doing, "berths": berth_words(tid) if dock != null and berths_on else "",
		"at": (dock.at as Vector2) if dock != null else well, "has_dock": dock != null}
	# coin
	var change := int(b.get("last_rent", 0)) - int(b.get("last_upkeep", 0))
	var whole_day := false
	var days: Array = Records.days.get(tid, [])
	if not days.is_empty() and days[-1].get("goods", {}).has("coin"):
		var cg: Dictionary = days[-1].goods.coin
		change = int(cg.get("stock", 0)) - int(cg.get("start", 0))
		whole_day = true
	var by: Dictionary = days[-1].goods.coin.get("by", {}) if whole_day else {"rent": int(b.get("last_rent", 0)), "upkeep": int(b.get("last_upkeep", 0))}
	var town_part := int(b.get("last_town", -1)) if int(by.get("upkeep", 0)) == int(b.get("last_upkeep", 0)) else -1   # (another sum was paid: the purse was empty, so it is not told apart)
	out["coin"] = {"purse": int(b.purse), "change": change, "whole_day": whole_day, "sums": TownBar.sums(by, town_part)}
	# building materials
	var promised := bar_promised(tid)
	out["materials"] = TownBar.materials(TownBar.cfg.materials, b.stock, promised)
	# stuck
	# WHY2: whoever stands idle now, as the town's sum has it at this moment (the list written at the day's end said for a day what was mended long ago, and said nothing yet of what went wrong since); from the
	# day's end only what is found then: boats, routes, camps, heaps that waited at dusk
	var entries: Array = (trade_by.get(tid, {}) as Dictionary).get("why", []).duplicate()
	for e in days[-1].get("idle", []) if not days.is_empty() else []:
		var id := str(e.get("id", ""))
		if id == "outpost" or id.begins_with("route ") or id.begins_with("waits ") or id == "sites" and not BuildLive.late(tid).is_empty():
			entries.append(e)
	var lack := home_lack(tid)
	out["homes"] = {}
	if not lack.is_empty():
		var goods: Array = lack.goods
		out.homes = {"words": str(WhyGo.cfg.materials.homes) % WhyGo.names(goods, lack.cost, b.stock), "at": well, "need": {}, "waits": true}
		for g in goods:
			out.homes.need[g] = [int(b.stock.get(g, 0)), int(lack.cost[g])]
			var to := WhyGo.material(self, tid, str(g))
			if str(to.get("do", "")) in ["work", "place"] and out.homes.waits:   # (first what nobody makes yet)
				out.homes.waits = false
				out.homes["go"] = to
			elif not out.homes.has("go"):
				out.homes["go"] = to
		entries.push_front(out.homes)
	var few := CarryNow.short_words(LT)                        # O11: too few carriers for days: said once, first, instead of heap by heap
	if few != "":
		entries = [{"words": few, "at": well}] + entries.filter(func(e): return not str(e.get("id", "")).begins_with("waits "))
	out.carriers["few"] = few
	if int(Play.waiting_by.get(tid, 0)) > 0 and int(Play.room_by.get(tid, 0)) <= 0:
		entries.append({"words": str(TownBar.cfg.words.no_room) % int(Play.waiting_by.get(tid, 0)), "at": well})
	if upgrade_short.has(tid):
		entries.append({"words": str(upgrade_short[tid]), "at": well})
	for r in Routes.from_town(tid):                            # a route waiting today, said even before the day's list is written
		if bool(r.get("no_berth", false)) or bool(r.get("no_depth", false)):
			entries.append({"words": route_lines(r, names).split("\n")[-1].strip_edges(), "at": (dock.at as Vector2) if dock != null else well})
	out["stuck"] = TownBar.stuck(entries)
	# the town
	var lv := int(b.get("level", 1))
	var n_levels: int = (Towns.cfg.town_levels.levels as Array).size()
	var wants := Towns.level_wants(lv + 1, town_counts(tid), town_kinds(tid)) if lv < n_levels else []
	out["level"] = {"level": lv, "name": Towns.level_name(lv), "of": n_levels, "next": Towns.level_name(lv + 1) if lv < n_levels else "",
		"wants": wants, "missing": wants.map(func(w): return w.words), "points": int(b.get("points", 0))}
	return out


## WHY2: plots are free, but the next home of this town cannot be built: {"cost", "goods": the ones it has too little of}; {} = nothing is in the way.
func home_lack(tid: int) -> Dictionary:
	if not Towns.on or int(Play.room_by.get(tid, 0)) <= 0:
		return {}
	WhyGo.ready()
	var cost := Towns.trim(Play.home_cost(Play.families(tid) + int(Play.waiting_by.get(tid, 0))), tid)
	var goods := WhyGo.lacking(cost, Towns.book(tid).stock)
	return {} if goods.is_empty() else {"cost": cost, "goods": goods}


static func _cap1(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


func route_lines(r: Dictionary, names: Dictionary) -> String:
	if Routes.is_land(r):                                      # C3
		var lt := "%s: %s → %s, by land" % [str(Routes.cfg.goods[r.good].name).capitalize(), str(names.get(int(r.from), "?")), str(names.get(int(r.to), "?"))]
		if Haul.roads_on:                                        # carts plan D3
			lt += "\n%s, what they can carry each day, no upkeep" % _cap1(land_who(int(r.from), int(r.to), str(r.good), str(r.get("from_store", "")), str(r.get("to_store", ""))))
		else:
			lt += "\nPorters and mules, what they can carry each day, no upkeep"
		if int(r.last) > 0:
			lt += "; last day %d" % int(r.last)
		var road := CarryNow.on_road(CarryNow.town(int(r.from)), "#r%d" % int(r.id))   # O11 step 8: who is on the road with it at this moment
		var bits := PackedStringArray()
		for k in ["cart", "mule", "porter", "own"]:
			if road.has(k):
				bits.append("%d by %s" % [int(road[k][1]), "porter" if k == "own" else k])
		if not bits.is_empty():
			lt += "; now on the road: %s" % ", ".join(bits)
		var lie := CarryNow.want(int(r.from), "", BoatsLive.places_of_route(CarryNow.town(int(r.from)), int(r.id)))
		if int(lie.n) > 0:
			lt += "; " + str(RealCarry.cfg.waits.words[lie.why]) % int(lie.n)
		return lt
	var B: Dictionary = Routes.cfg.boats[r.boat]
	var e := Routes.every(r)
	var day_good: bool = not Routes.stored(str(r.good)) and not Routes.is_coin(str(r.good))
	var plain := "purse" if Routes.is_coin(str(r.good)) else "stock"
	var t := "%s: %s → %s, %s" % [str(Routes.cfg.goods[r.good].name).capitalize(), store_name(int(r.from), str(r.get("from_store", "")), "quay" if day_good else plain), str(names.get(int(r.to), "a town")), store_name(int(r.to), str(r.get("to_store", "")), "stalls" if day_good else plain)]
	t += "
%s, up to %d a trip, every %s, %d coin a day" % [str(B.name).capitalize(), RealCarry.hold_for(int(B.hold), str(r.good)), "day" if e == 1 else "%d days" % e, Routes.route_upkeep(r)]
	if int(r.get("aboard", 0)) > 0 and r.has("go"):           # N34: at sea just now
		t += "; %d aboard, there %s" % [int(r.aboard), SeaSpeed.there(Coin.clock, (float(r.go.ashore) + float(r.go.late)) * float(Coin.cfg.rent.every_seconds) - Coin.clock)]
	elif int(r.last) > 0:
		t += "; last trip %d" % int(r.last)
	if int(r.waiting) > 0:
		t += "; %d waiting" % int(r.waiting)
	if int(r.get("short", 0)) > 0:                             # C3
		var beach: bool = not Routes.is_land(r) and Haul.on and int(r.last) >= int(Haul.cfg.beach_most) and not docks_by_town().has(int(r.to))   # N37
		t += "; %d stayed on the quay (%s)" % [int(r.short), "only %d a day can land on a beach" % int(Haul.cfg.beach_most) if beach else "no carrier"]
	if Routes.no_dock_end(int(r.from), int(r.to), str(r.boat), docks_by_town()) >= 0:   # A3
		t += "\nSTOPPED: %s" % Routes.no_dock_words(Routes.no_dock_end(int(r.from), int(r.to), str(r.boat), docks_by_town()), names)
	elif bool(r.get("no_depth", false)):                       # H2
		t += "\nSTOPPED: %s." % Routes.no_depth_words(int(r.get("berth_town", r.from)), str(r.boat), names)
	elif bool(r.get("no_berth", false)):
		t += "\nWAITING: %s." % Routes.no_berth_words(int(r.get("berth_town", r.from)), names)
	elif bool(r.get("rough", false)):                          # ROUGH1
		t += "\nWAITING: %s." % str(RoughSea.cfg.words.route)
	return t


## Switch the frame time readout on or off; true if it is now on.
func show_frame_time() -> bool:
	if frame_label == null:
		var ft_layer := CanvasLayer.new()
		ft_layer.layer = 50
		add_child(ft_layer)
		frame_label = Label.new()
		frame_label.position = Vector2(8, 60)
		frame_label.add_theme_color_override("font_color", Color(1, 1, 0.6))
		frame_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		frame_label.add_theme_constant_override("outline_size", 4)
		frame_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame_label.visible = false
		ft_layer.add_child(frame_label)
	frame_label.visible = not frame_label.visible
	return frame_label.visible


func _frame_time(delta: float) -> void:
	if frame_label == null or not frame_label.visible:
		return
	_frame_age += delta
	_frame_n += 1
	if _frame_age >= 0.5:
		var info := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		frame_label.position = Vector2(10, get_viewport().get_visible_rect().size.y - 34)
		frame_label.text = "%d frames a second · %.1f ms a frame · %d things drawn" % [roundi(_frame_n / _frame_age), 1000.0 * _frame_age / _frame_n, info]
		_frame_age = 0.0
		_frame_n = 0


## The families' numbers changed: the top bar is told.
func _households_panel() -> void:
	if game_ui:
		game_ui.update_soon()


## B4: must the game ask "a new town, or a second well"? Only for a well, in the game proper, on a free spring
## near a founded town. {} = no question; else {"at": the spring, "town", "index", "dist", "name"}.
func second_question(kind: String, at: Vector2) -> Dictionary:
	if not Towns.is_well(kind) or not bool(Towns.book(0).placed):
		return {}
	var chk := Households.place_check(kind, at, springs(), services)
	if not chk.ok:
		return {}                                              # not a spot a well can go: the usual reason is shown
	var near := second_town(chk.at)
	if near.is_empty():
		return {}
	near["at"] = chk.at
	near["name"] = str(Towns.book(int(near.town)).name)
	return near


## B4: the answer. "town" = found a new town there, as any later well does; "second" = a second well for the
## town nearby. Returns "" or the reason it could not be built. Nothing is remembered for the next time.
func answer_second(at: Vector2, choice: String) -> String:
	var why := place_service(str(Towns.cfg.well) if choice == "town" else str(Towns.cfg.second_well.kind), at)
	return why


## UI6: a new town's well on a spring that no lane reaches (across the sea, or behind a cliff): the dock card opens on its New town page with that spring chosen. False: not such a spot.
func _over_sea(spot: Vector2) -> bool:
	if not Founding.by_well(place_kind):
		return false
	var why := place_service(place_kind, spot, true, true)
	if why != str(Founding.cfg().how.sea) and why != str(plots.cfg.lane.cliff.spring_words):
		return false
	var tid := Towns.active if bool(Towns.book(Towns.active).founded) else 0
	var q := FoundFleet.spot(self, tid, Households.place_check(place_kind, spot, springs(), services).get("at", spot))
	if q.is_empty():
		return false
	if _dock_of(tid) == null:
		note = str(Founding.cfg().how.no_dock) % str(Towns.book(tid).name)
		if game_ui:
			game_ui.toast(note)
		_status()
		return true
	FoundFleet.choose(self, tid, q)
	open_new_town(tid)
	return true


func _ask_second(spot: Vector2) -> void:
	var q := second_question(place_kind, spot)
	if q.is_empty():
		return
	_close_second()
	var Z: Dictionary = Towns.cfg.second_well
	second_box = PanelContainer.new()
	second_box.name = "SecondAsk"
	second_box.add_theme_stylebox_override("panel", GameUI.panel_style(true))
	picker.get_parent().add_child(second_box)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	second_box.add_child(box)
	HouseCard._label(box, str(Z.ask) % [int(round(float(q.dist))), str(q.name)], "heading")
	var at: Vector2 = q.at
	var done := func(choice: String) -> void:
		_close_second()
		if choice == "" or (choice == "town" and _over_sea(at)):   # UI6: boats bring a new town over the sea: the dock card's New town page
			return
		note = answer_second(at, choice)
		_ghost = {}
		if note == "":
			note = ("A new town is founded." if choice == "town" else "%s has a second well." % str(q.name))
		elif game_ui:
			game_ui.toast(note)
		_status()
	var sk := str(Z.kind)
	var b2 := GameUI.style_button(_button(box, str(Z.second) % str(q.name), str(Z.tip_second) % [str(q.name), Coin.price(sk), level_cost(at)], func(): done.call("second")), true)
	b2.name = "AskSecond"
	var b1 := GameUI.style_button(_button(box, str(Z.new_town), str(Z.tip_new) + (" " + str(Z.tip_new_price) % Founding.price_words(level_cost(at)) if Founding.by_well(str(Towns.cfg.well)) else ""), func(): done.call("town")))
	b1.name = "AskTown"
	var b0 := GameUI.style_button(_button(box, str(Z.cancel), "Build nothing here.", func(): done.call("")))
	b0.name = "AskCancel"
	second_box.reset_size()
	second_box.position = (get_viewport().get_visible_rect().size - second_box.size) * 0.5


func _close_second() -> void:
	if second_box != null and is_instance_valid(second_box):
		second_box.queue_free()
	second_box = null


## Free places and waiting families of the shown town (F1).
func shown_room() -> int:
	return int(Play.room_by.get(Towns.active, 0)) if Towns.books.size() > 1 else Play.room


func shown_waiting() -> int:
	return int(Play.waiting_by.get(Towns.active, 0)) if Towns.books.size() > 1 else Play.waiting


## What the game says about wood and stone, for the hover panels (A1).
func wood_lines() -> String:
	var trade := shown_trade()
	if trade.is_empty() or not trade.has("goods") or not wood_rules():
		return ""
	var W: Dictionary = trade.goods.get("wood", {})
	var t := "Wood: %d woodcutter famil%s, wood for %d families" % [int(W.makers), "y" if int(W.makers) == 1 else "ies", int(W.caught)]
	if int(W.makers) > 0:
		t += "\n  burnt at home %d, taken from the store %d, left over %d" % [int(W.own), int(W.sold), int(W.left) + int(W.no_stall)]
		if int(W.no_stall) > 0:
			t += "\n  wood for %d has no wood store in carrying reach" % int(W.no_stall)
	else:
		t += "\n  Choose Functions and make a house near the woods a woodcutter family; build a wood store for them to fill."
	return t


func stone_lines() -> String:
	var trade := shown_trade()
	var per := int(trade.get("made", {}).get("stone", 0))
	var t := "Stone\nIn %s stock: %d\nCut every rent day: %d" % [(str(Towns.book().name) + "'s") if Towns.books.size() > 1 else "the town's", int(Trades.stock.get("stone", 0)), per]
	if per == 0:
		t += "\nChoose Functions and make a house near a stone spot a quarry family."
	if (trade.get("stores", []) as Array).is_empty():
		t += "\nWith no store house the town keeps only a heap of %d." % int(Trades.cfg.stores.loose_stone)
	t += "\nStone is needed for " + ("bigger homes" if GameStart.heathens() else "the chapel") + " and for founding another town. Each town has its own stock."
	return t


## What the game says about fish, for the panel.
func fish_lines() -> String:
	var trade := shown_trade()
	if trade.is_empty():
		return ""
	var boats := 0
	for id in trade.boats:
		boats += int(trade.boats[id])
	var quiet := int(trade.get("goods", {}).get("fish", {}).get("own_quiet", 0))   # F1: the fishers' own families, fed first and not counted
	var t := "\nFish: %d boat%s, catch feeds %d%s" % [boats, "" if boats == 1 else "s", int(trade.caught) - quiet, "" if quiet == 0 else " besides the fishers' own %d famil%s" % [quiet, "y" if quiet == 1 else "ies"]]
	for id in trade.get("rods", {}):                             # N1
		boats += int(trade.rods[id].n)
	if boats > 0:
		t += "\n  %ssold %d, left over %d" % ["" if quiet > 0 else "eaten by the fishers %d, " % int(trade.eaten_at_home), int(trade.sold), int(trade.left) + int(trade.no_stall)]
		if int(trade.no_stall) > 0:
			t += "\n  %d has no fish stall in carrying reach" % int(trade.no_stall)
	var k := 0
	for st in trade.stalls:
		if str(st.get("good", "fish")) != "fish":
			continue
		k += 1
		t += "\n  stall %d: %s, fish for %d, sold %d" % [k, "seller from a plain home" if st.seller != "" else "NO SELLER (needs a plain home in reach)", int(st.stock), int(st.sold)]
		if int(st.get("brought", 0)) > 0:
			t += " (%d of it brought by boat from another town)" % int(st.brought)
	if boats == 0 and k == 0:
		t += "\n  Choose a function: make a house near the shore a fishing family."
	return t


## A food other than fish, for the panels (G1): who makes it, what it feeds, its stalls.
## "" when the town has neither makers nor a stall for it. Words from trades.json goods.
func good_lines(good: String) -> String:
	var trade := shown_trade()
	if trade.is_empty() or not trade.get("goods", {}).has(good):
		return ""
	var G: Dictionary = trade.goods[good]
	var W: Dictionary = Trades.cfg.goods[good]
	var stalls := []
	for st in trade.stalls:
		if str(st.get("good", "")) == good:
			stalls.append(st)
	if int(G.makers) == 0 and stalls.is_empty():
		return ""
	var t := "%s: %d %s%s, enough for %d" % [str(W.name).capitalize(), int(G.makers), str(W.maker), "y" if int(G.makers) == 1 else "ies", int(G.caught)]
	if bool(W.get("kept", false)):                            # S4: a good that keeps is sold from the town's stock
		t = "%s: sold from the town's stock (%d put out today, %d sold, %d kept back)" % [str(W.name).capitalize(), int(G.sold) + int(G.get("kept_back", 0)), int(G.sold), int(G.get("kept_back", 0))]
	if int(G.makers) > 0:
		t += "\n  %s %d, sold %d, left over %d" % [str(W.verb), int(G.own), int(G.sold), int(G.left) + int(G.no_stall)]
		if int(G.no_stall) > 0:
			t += "\n  %d has no %s in carrying reach" % [int(G.no_stall), str(W.place)]
	for k in stalls.size():
		t += "\n  stall %d: %s, %s for %d, sold %d" % [k + 1, "seller from a plain home" if stalls[k].seller != "" else "NO SELLER (needs a plain home in reach)", str(W.name), int(stalls[k].stock), int(stalls[k].sold)]
	for tr in Trades.cfg.trades:                              # G4: a workshop and what it works with
		if tr == "about" or str(Trades.cfg.trades[tr].get("good", "")) != good or not Trades.cfg.trades[tr].has("uses"):
			continue
		var U: Dictionary = Trades.cfg.trades[tr].uses
		t += "\n  uses %d %s a family each day; the town has %d" % [int(U.each), str(U.good), int(shown_stock().get(U.good, 0))]
		if int(trade.get("idle", {}).get(tr, 0)) > 0:
			t += "\n  %d famil%s idle: NO %s" % [int(trade.idle[tr]), "y" if int(trade.idle[tr]) == 1 else "ies", str(U.good).to_upper()]
	return t


## The shown town's stock of stored goods.
func shown_stock() -> Dictionary:
	return Towns.book().stock if Towns.on else Trades.stock


## Wine and the other goods that are not food (G3 on), one after another.
func other_goods_lines() -> String:
	var t := ""
	for g in Trades.cfg.goods:
		if g != "about" and str(Trades.cfg.goods[g].get("need", "")) != "food" and Trades.cfg.goods[g].has("maker") and good_lines(g) != "":
			t += ("\n" if t != "" else "") + good_lines(g)
	return t


## Every food but fish, one after another (G1 on).
func other_food_lines() -> String:
	var t := ""
	for g in Trades.cfg.goods:
		if g != "about" and g != "fish" and str(Trades.cfg.goods[g].get("need", "")) == "food" and good_lines(g) != "":
			t += ("\n" if t != "" else "") + good_lines(g)
	return t


## What a town's approval is worked out from (G6; Approval.score has the rule).
func approval_facts(tid: int) -> Dictionary:
	Approval.ready()
	var sum: Dictionary = town_sum.get(tid, {})
	var n := int(sum.get("families", 0))
	var w: Dictionary = trade_by.get(tid, {})
	var foods := 0
	for g in w.get("had", {}):
		if str(Trades.cfg.goods[g].get("need", "")) == "food" and n > 0 and (w.had[g] as Dictionary).size() >= float(Approval.cfg.variety_share) * n:
			foods += 1
	var step := 0
	for s in services:
		if int(s.get("town", 0)) != tid or s.has("site"):
			continue
		step = maxi(step, 3 if str(s.kind) in ["church", "church_rustic"] else (2 if str(s.kind) == "chapel" else (1 if str(s.kind) == "shrine" else 0)))
	var b := Towns.book(tid)
	return {"families": n, "wealth": float(sum.get("wealth", 0.0)), "foods": foods, "faith_step": -1 if GameStart.heathens() else step,
		"osteria": int(w.get("goods", {}).get("wine", {}).get("sold", 0)) > 0, "waiting": int(Play.waiting_by.get(tid, 0)),
		"broke": int(b.purse) == 0 and int(b.last_upkeep) > int(b.last_rent) and int(b.rent_days) > 0}


## The shown town's approval, 0 to 100.
func shown_approval() -> Dictionary:
	return approval_by.get(Towns.active if Towns.on else 0, {"score": 50, "parts": []})


## U1: how fast the game goes: "paused", "slow" (1x), "fast" (5x) or "fastest" (10x). From the buttons in the top bar.
var _speed_was := "slow"                   # the speed the game had before it was stopped


func set_speed(id: String) -> void:
	LastActs.did("speed: " + id)                                 # FR1
	if GameClock.paused() and id != "paused":
		_speed_was = id
	elif not GameClock.paused():
		_speed_was = Growth.speed
	Growth.speed = id
	_households_panel()
	if game_ui:
		game_ui.update()


## U1: the pause button, or its key: the game stops, or goes on.
## DEMO-TIME1 (Adam, 2 Jan 2027: "game SHOULD go to 1x speed after unpaused"): it always goes on at 1x, whatever speed it
## had before. Clicking 5x or 10x while paused still starts at that speed (set_speed).
func pause_or_go() -> void:
	set_speed("slow" if GameClock.paused() else "paused")


## What the game says about arrivals, for the panel.
func arrivals_line() -> String:
	var n := Play.families(Towns.active if Towns.books.size() > 1 else -1)
	var wealth := float(shown().get("wealth", 0.0))
	var wait := Approval.arrival_seconds(n, float(shown_approval().score), "slow") * Towns.effect("arrival_wait_factor")   # seconds of the game
	var t := ""
	WhyGo.ready()
	if shown_waiting() > 0:
		t = "%d famil%s waiting for a home: %s." % [shown_waiting(), "y is" if shown_waiting() == 1 else "ies are", PlotDraw.how()]
	elif plots.paths.is_empty():
		t = "Nobody comes yet: draw a lane first."
	elif shown_room() <= 0:
		t = str(WhyGo.cfg.words.no_plot)
	elif not home_lack(Towns.active if Towns.on else 0).is_empty():
		var lack := home_lack(Towns.active if Towns.on else 0)
		t = str(WhyGo.cfg.materials.nobody_comes) % WhyGo.names(lack.goods, lack.cost, Towns.book().stock)
	elif wait <= 0.0:
		t = "Nobody comes: approval is %d%%, under the %d%% families look for." % [int(shown_approval().score), int(Approval.cfg.stop_below)]
	elif GameClock.paused():
		t = "The game is paused: nobody comes until it goes on. (%d place%s free)" % [shown_room(), "" if shown_room() == 1 else "s"]
	else:
		t = "Next family in about %d s (%d place%s free)" % [int(ceil(maxf(0.0, wait - float(Towns.book().grow_t)) / GameClock.times())), shown_room(), "" if shown_room() == 1 else "s"]
		if n >= int(Play.cfg.arrivals.first_families):
			t += "\nThey come %s: approval %d%%." % [pace_word(Approval.rate(n, float(shown_approval().score))), int(shown_approval().score)]
	return t


static func pace_word(rate: float) -> String:
	return "quickly" if rate >= 1.5 else ("steadily" if rate >= 0.75 else "slowly")


func stroke_text() -> String:
	var t := "%d house%s changed to: %s" % [_brush_set, "" if _brush_set == 1 else "s", str(Uses.cfg.uses[brush_use].label).to_lower()]
	if not _brush_skip.is_empty():
		t += "; %d skipped (%s)" % [_brush_skip.size(), _brush_why]
	return t + "."


## The world box round everything drawn under a node (empty when nothing is).
func _drawn_box(n: Node) -> AABB:
	var out := AABB()
	var first := true
	var todo: Array = [n]
	while not todo.is_empty():
		var c: Node = todo.pop_back()
		todo.append_array(c.get_children())
		if c is VisualInstance3D and (c as Node3D).is_visible_in_tree() and not (c is Light3D):
			var b: AABB = (c as VisualInstance3D).global_transform * (c as VisualInstance3D).get_aabb()
			if first:
				out = b
				first = false
			else:
				out = out.merge(b)
	return out


func _button(parent: Control, text: String, tip: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PlotUI"
	add_child(layer)
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -272
	panel.offset_right = -12
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.offset_top = 12
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.08, 0.08, 0.72)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	layer.add_child(panel)
	old_panel = panel
	panel.anchor_bottom = 1.0                                # never taller than the screen: it scrolls (the v1.60 panel ran off a laptop screen)
	panel.offset_bottom = -12
	panel.offset_top = 56
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	Growth.ready()
	Play.ready()
	var head := Label.new()
	head.text = "Borgo: build a village"
	box.add_child(head)
	more_box = VBoxContainer.new()                           # test tools: created here, added to the panel lower down
	SeaLanes.ready()                                          # K2: the rule switches of the depth run sit in Test tools
	Routes.ready()
	routes_btn = _button(more_box, " Boat routes: %s " % ("on" if bool(Routes.cfg.on) else "off"), "J4: the player's boat routes between towns. Off = no route sails or costs anything.", func():
		Routes.cfg.on = not bool(Routes.cfg.on)
		routes_btn.text = " Boat routes: %s " % ("on" if bool(Routes.cfg.on) else "off"))
	sroutes_btn = _button(more_box, " Routes from store houses, at a set frequency: %s " % ("on" if bool(Routes.cfg.store_routes) else "off"), "K3: a route may load at one store house and land in another, and sails as often as the player set. Off = every route runs quay to stalls as often as its boat can, as before v1.97.", func():
		Routes.cfg.store_routes = not bool(Routes.cfg.store_routes)
		sroutes_btn.text = " Routes from store houses, at a set frequency: %s " % ("on" if bool(Routes.cfg.store_routes) else "off"))
	ft_btn = _button(more_box, " Frame time shown: off ", "K6: shows frames a second and milliseconds a frame in the bottom left corner, so you can see how the game runs on your machine", func():
		ft_btn.text = " Frame time shown: %s " % ("on" if show_frame_time() else "off"))
	layers_btn = _button(more_box, " Layers drawn: everything ", "v1.273: builds the picture up one layer at a time: the land, then the sea, terraces, plants, trees, roads, houses and so on, back to everything. With the frame time shown you can read what each one costs. Only the drawing changes; the town lives on.", func():
		if layer_test == null:
			layer_test = LayerTest.start(get_parent(), self)
		layers_btn.text = " Layers drawn: %s " % layer_test.more()
		if frame_label == null or not frame_label.visible:
			show_frame_time()
			ft_btn.text = " Frame time shown: on ")
	Origins.ready()
	lux_btn = _button(more_box, " Portoro for the fountain and church: %s " % ("on" if bool(Origins.cfg.luxury.on) else "off"), "X2: a town needs 3 pieces of Portoro in its stone to become a Borgo (they go into its fountain), and 3 of the grand church's stone must be Portoro. Portoro comes from its quarry spot on Palmaria. Off = neither asks for it, as before v1.127. Needs Stone origins on.", func():
		Origins.cfg.luxury.on = not bool(Origins.cfg.luxury.on)
		lux_btn.text = " Portoro for the fountain and church: %s " % ("on" if bool(Origins.cfg.luxury.on) else "off")
		refresh(false))
	water_btn = _button(more_box, " Water line: %s " % ("on" if WaterLine.on() else "off"), "W1: with this on (the game's rule), a house plot is suggested only where a family would have a well in reach. Off: plots anywhere, as before v1.207.", func():
		WaterLine.cfg.on = not bool(WaterLine.cfg.on)
		water_btn.text = " Water line: %s " % ("on" if WaterLine.on() else "off")
		refresh())
	var fz_btn := _button(more_box, " Freeze log: %s " % ("on" if FreezeLog.on else "off"), "Q1: with this on, every picture longer than a tenth of a second writes a line to a log file on this computer: when, what set it off, and what took the time. Nothing is sent anywhere. The button below opens the folder.", func(): pass)
	fz_btn.pressed.connect(func():                            # (connected here: a nameless function keeps the button as it was when the function was made)
		FreezeLog.on = not FreezeLog.on
		if FreezeLog.on:
			FreezeLog.start(main_version)
		fz_btn.text = " Freeze log: %s " % ("on" if FreezeLog.on else "off"))
	fz_btn.name = "FreezeLogSwitch"
	var fo := _button(more_box, " Open the freeze log folder ", "Q1: opens the folder the freeze logs are in, so a file can be sent. The newest file is the last one by name.", func():
		FreezeLog.flush()
		OS.shell_open(FreezeLog.folder_path()))
	fo.name = "FreezeLogFolder"
	cistern_btn = _button(more_box, " Cisterns: %s " % ("on" if Cisterns.on() else "off"), "W2: with this on (the game's rule), a cistern gives rainwater to the 8 nearest homes that no well reaches, and those homes stop at level 2. Off: a cistern feeds nobody, as before v1.208.", func():
		Cisterns.cfg.on = not bool(Cisterns.cfg.on)
		cistern_btn.text = " Cisterns: %s " % ("on" if Cisterns.on() else "off")
		refresh())
	live_btn = _button(more_box, " Live fish: %s " % ("on" if LiveFish.on() else "off"), "L2 (v1.223): with this on, fish is live: boats land it, people, mules and carts carry it in real loads, families walk it home to a small larder and eat from it; it spoils by the end of the day after it is landed. On is the game's rule. Off: fish is counted in one daily sum, as before.", func():
		LiveFish.cfg.on = not bool(LiveFish.cfg.on)
		live_btn.text = " Live fish: %s " % ("on" if LiveFish.on() else "off")
		refresh(false))
	suggest_btn = _button(more_box, " %s " % (str(Suggest.cfg.words.setting) if Suggest.asked() else str(Suggest.cfg.words.setting_every)), "P1 (v1.220): when asked (the game's rule), drawing a road suggests no plots; use Suggest plots with the plot tools to ask for one side of a stretch. Along every road = as before v1.220.", func():
		Suggest.mode = "every" if Suggest.asked() else "asked"
		suggest_btn.text = " %s " % (str(Suggest.cfg.words.setting) if Suggest.asked() else str(Suggest.cfg.words.setting_every))
		refresh(true))
	PlotDraw.ready()
	plotdraw_btn = _button(more_box, " %s " % PlotDraw.say("setting_on" if PlotDraw.on() else "setting_off"), "Plot drawing (D1 to D5): with this on, the plot tool 'Plots' draws plot zones by hand (click points round the ground, then the tick) and the game's planner fills them; Suggest plots is hidden and no plots appear by themselves. Off = the game as at v1.230. Approved and built houses stay either way; zones not yet approved are dropped when it is switched off.", func():
		zd_switch(not PlotDraw.on()))
	plotdraw_btn.name = "PlotDrawSwitch"
	var f2b := _button(more_box, " Draw only what changed: %s " % ("on" if f2_on else "off"), "Speed plan F2: after each change, each drawing step skips itself when what it is drawn from is the same as last time. Off = everything is drawn again every time, as before v1.239.", func(): pass)
	f2b.name = "RedrawSkipSwitch"
	f2b.pressed.connect(func():
		f2_on = not f2_on
		_f2_read = true
		_f2_keys = {}
		f2b.text = " Draw only what changed: %s " % ("on" if f2_on else "off"))
	cottage_btn = _button(more_box, " Cottages round cisterns: %s " % ("on" if Cottages.on() else "off"), "v1.217: with this on (the game's rule), country cottages come up by themselves round a cistern, near a lane, up to the 8 homes it feeds. Off: plots are suggested along the lane instead, as before; cottages already there stay.", func():
		Cottages.cfg.on = not bool(Cottages.cfg.on)
		cottage_btn.text = " Cottages round cisterns: %s " % ("on" if Cottages.on() else "off")
		_cot_sig = {}
		refresh())
	stone_btn = _button(more_box, " Stone origins: %s " % ("on" if Origins.on else "off"), "M1: stone remembers which quarry it came from (the island's rock, Portoro, slate), through stores, boats and building sites; buildings remember what they are made of. Off = all stone is plain stone and nothing is tracked", func():
		Origins.on = not Origins.on
		stone_btn.text = " Stone origins: %s " % ("on" if Origins.on else "off")
		repaint()
		services_changed())
	haul_btn = _button(more_box, " Boat loading free: %s " % ("off" if Haul.on else "on"), "C3: with this off (the game's rule), a boat's load is carried to and from the quay by each town's carriers, a boat with no dock is beached and loads a few units a day, and routes can go by land. On = boats load and land their whole hold, as before v1.107", func():
		Haul.on = not Haul.on
		haul_btn.text = " Boat loading free: %s " % ("off" if Haul.on else "on")
		refresh(false))
	wb_btn = _button(more_box, " Building over water: %s " % ("on" if WaterBuild.on else "off"), "X4: a store house, osteria or trade post may stand partly over shallow water (up to 3 m deep) with one side on the shore, on a stone footing that costs stone by depth. Off = they want dry ground, as before v1.129", func():
		WaterBuild.on = not WaterBuild.on
		wb_btn.text = " Building over water: %s " % ("on" if WaterBuild.on else "off"))
	chart_btn = _button(more_box, " Sea chart: %s " % ("on" if Chart.on else "off"), "X3: islands no boat has reached are an old chart (nothing marked, no well or camp can be placed) until a boat explores them from a dock. Off = every island is known, as before v1.128", func():
		Chart.on = not Chart.on
		chart_btn.text = " Sea chart: %s " % ("on" if Chart.on else "off")
		refresh(false))
	docks_btn = _button(more_box, " Docks matter: %s " % ("on" if Haul.docks_on else "off"), "X1: a dockhouse makes its town's dock load and land boats faster (more with each level), and stone and timber go by boat only between two docks. Off = a dockhouse is for looks and heavy goods land on a beach, as before v1.126", func():
		Haul.docks_on = not Haul.docks_on
		docks_btn.text = " Docks matter: %s " % ("on" if Haul.docks_on else "off")
		refresh(false))
	Routes.ready()
	gozzo_btn = _button(more_box, " Dockless towns by gozzo only: %s " % ("on" if bool(Routes.cfg.beach.on) else "off"), "A3: where either end of a boat route has no dock, the boat must be a gozzo (it is beached and porters load it); a town with no dock may also send by gozzo. Off = as before v1.185: any boat may be beached at the far end, and the sending town needs a dock", func():
		Routes.cfg.beach.on = not bool(Routes.cfg.beach.on)
		gozzo_btn.text = " Dockless towns by gozzo only: %s " % ("on" if bool(Routes.cfg.beach.on) else "off")
		refresh(false))
	Towns.ready()
	pz_btn = _button(more_box, " Piazzettas: %s " % ("on" if bool(Towns.cfg.piazzetta.on) else "off"), "B1: a small square you draw as a rectangle; it is levelled, walled and paved and plots line its edges. Off = no new piazzetta can be drawn (ones already built stay)", func():
		Towns.cfg.piazzetta.on = not bool(Towns.cfg.piazzetta.on)
		pz_btn.text = " Piazzettas: %s " % ("on" if bool(Towns.cfg.piazzetta.on) else "off"))
	pzs_btn = _button(more_box, " Markets on piazzettas: %s " % ("on" if bool(Towns.cfg.piazzetta.get("stalls", true)) else "off"), "B2: a stall may stand on a piazzetta, which is then a market of its own with its own selling caps. Off = stalls only on the main piazza; a stall already on a piazzetta counts with the main piazza", func():
		Towns.cfg.piazzetta["stalls"] = not bool(Towns.cfg.piazzetta.get("stalls", true))
		pzs_btn.text = " Markets on piazzettas: %s " % ("on" if bool(Towns.cfg.piazzetta.stalls) else "off")
		refresh(false))
	pzt_btn = _button(more_box, " Piazzettas count for town level: %s " % ("on" if bool(Towns.cfg.piazza.get("total", true)) else "off"), "B3: a town level's piazza area is the total of the main piazza and the town's piazzettas. Off = the main piazza alone, as before v1.189", func():
		Towns.cfg.piazza["total"] = not bool(Towns.cfg.piazza.get("total", true))
		pzt_btn.text = " Piazzettas count for town level: %s " % ("on" if bool(Towns.cfg.piazza.total) else "off")
		refresh(false))
	sw_btn = _button(more_box, " Second wells (asked each time): %s " % ("on" if bool(Towns.cfg.second_well.on) else "off"), "B4: a well placed on a spring near a town brings the question: a new town, or a second well for that town. Off = never asked; a later well always founds a town", func():
		Towns.cfg.second_well.on = not bool(Towns.cfg.second_well.on)
		sw_btn.text = " Second wells (asked each time): %s " % ("on" if bool(Towns.cfg.second_well.on) else "off"))
	berth_btn = _button(more_box, " Berths and water depth: %s " % ("on" if berths_on else "off"), "Plan H2: a harbour has one berth for each stretch of free deck side, and a bigger boat needs deeper water at its berth. Off = any number of boats at any dock, as before v1.199", func():
		berths_on = not berths_on
		berth_btn.text = " Berths and water depth: %s " % ("on" if berths_on else "off")
		docks_by_town()
		_draw_preview())
	pier_btn = _button(more_box, " Pier tool: %s " % ("on" if Piers.on else "off"), "Plan H1: piers drawn like paths, from the Build menu's Harbour group. Off = the tool refuses to draw; piers already built stay", func():
		Piers.cfg.on = not Piers.on
		pier_btn.text = " Pier tool: %s " % ("on" if Piers.on else "off")
		pier_pts = []
		_draw_preview())
	cr_btn = _button(more_box, " Cart road tool: %s " % ("on" if CartRoads.on else "off"), "Carts plan D1: a second road tool that draws a cart road: no steps, refused where too steep for a cart, the ground shaded green / amber / red while it is picked. Off = the tool is not in the tool bar; cart roads already drawn stay", func():
		CartRoads.cfg.on = not CartRoads.on
		cr_btn.text = " Cart road tool: %s " % ("on" if CartRoads.on else "off")
		if not CartRoads.on:
			set_cart_mode(false)
		if game_ui:
			game_ui.update())
	lr_btn = _button(more_box, " Land routes use roads and carts: %s " % ("on" if Haul.roads_on else "off"), "Carts plan D3: a route by land follows the drawn lanes and cart roads, and goes by cart where a way with no steps joins the two ends. Off = as before v1.196: open ground only, mules and porters only.", func():
		Haul.roads_on = not Haul.roads_on
		lr_btn.text = " Land routes use roads and carts: %s " % ("on" if Haul.roads_on else "off")
		_land_ways = {})
	Trades.ready()
	door_btn = _button(more_box, " Selling from the door: %s " % ("on" if bool(Trades.cfg.direct.on) else "off"), "A2: in a town at the lowest town level, families take a good straight from the house that makes it, with no stall. Off = a stall is always needed, as before v1.184", func():
		Trades.cfg.direct.on = not bool(Trades.cfg.direct.on)
		door_btn.text = " Selling from the door: %s " % ("on" if bool(Trades.cfg.direct.on) else "off")
		refresh(false))
	Market.ready()
	cap_btn = _button(more_box, " Market selling caps: %s " % ("on" if Market.on else "off"), "A1: a market sells no more of a good in a day than the cap set on the town card's Market tab; the rest stays for the boats. Off = every cap is ignored and the tab is hidden", func():
		Market.on = not Market.on
		cap_btn.text = " Market selling caps: %s " % ("on" if Market.on else "off")
		refresh(false))
	lim_btn = _button(more_box, " Production limits and reserves: %s " % ("on" if Limits.on else "off"), "P4: a town's limit on a stored good stops its makers adding to the stock above it; a reserve keeps workshops from using the last of an input. Set them on the Production screen. Off = every setting is ignored", func():
		Limits.on = not Limits.on
		lim_btn.text = " Production limits and reserves: %s " % ("on" if Limits.on else "off")
		refresh(false))
	rec_btn = _button(more_box, " Production records: %s " % ("on" if Records.on else "off"), "P1: every rent day each town writes down what it made, used and holds of each good, and why makers stood idle. Off = nothing is written (the production screen then stays empty)", func():
		Records.on = not Records.on
		rec_btn.text = " Production records: %s " % ("on" if Records.on else "off"))
	courses_btn = _button(more_box, " Show boat courses: off ", "K2: draws a pale line on the water along the course of every route, founding and outpost boat.", func():
		show_courses = not show_courses
		courses_btn.text = " Show boat courses: %s " % ("on" if show_courses else "off"))
	show_courses = flag("--showlanes")
	_button(box, " New game ", "Start again: removes every lane and placed thing, and every family.", new_game)
	status = Label.new()                                    # what to do, and the counts: at the top, where it is always in view (v1.57)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(236, 0)
	status.add_theme_font_size_override("font_size", 13)
	box.add_child(status)
	boxes_btn = _button(box, " Boxes view: off  (B) ", "v1.57: every building as a low flat box in the colour of its function (see the list under the buttons), placed things as boxes too. Nothing gets in the way of the mouse, so choosing and placing are easiest here. Press again (or B) for the houses.", func():
		set_view("houses" if view == "boxes" else "boxes"))
	draw_btn = _button(box, " » Draw paths ", "Click on the ground to add points; the lane curves gently through them", func(): set_tool("draw"))
	_button(box, " Finish path  (Enter) ", "End the path at its last point. A double-click or a right-click does the same.", finish_path)
	_button(box, " Undo last point  (Backspace) ", "Take back the last point of the path being drawn", undo_point)
	delete_btn = _button(box, " Delete a path ", "Then click a lane to remove it. The blocks beside it are planned again.", func(): set_tool("delete"))
	approve_btn = _button(box, " Approve plots (brush) ", "The game: then hold the left mouse button and drag over the outlined plots beside your lanes. Approved plots turn green; a family will build on each as they arrive. Hold Shift (or press 'Brush') to take approval back from a plot nobody lives on yet.", func(): set_tool("approve"))
	brush_btn = _button(box, " Brush: approves ", "What the brush does: approve plots, or take approval back", func():
		brush_add = not brush_add
		brush_btn.text = " Brush: approves " if brush_add else " Brush: takes back "
		_draw_preview())
	use_btn = _button(box, " Choose a function ", "Then click a house: a list opens (bottom right of the view) showing what the house is now and what else it can be. Click a line to choose. Your choices win over the automatic ones and stay with the house. Easiest in the boxes view.", func(): set_tool("use"))
	forget_btn = _button(box, " Forget my uses ", "Drop every use you chose by hand; all uses are automatic again", func():
		Uses.choices = []
		note = ""
		refresh())
	clear_btn = _button(box, " Clear everything ", "Remove every path", func():
		drawing = []
		plots.clear()
		refresh())
	view_btn = _button(box, " Showing: houses ", "Switch between the kit houses, flat plots coloured by how they were laid out, and flat plots coloured by use", func():
		set_view({"houses": "plots", "boxes": "plots", "plots": "uses", "uses": "houses"}[view]))
	palette_btn = _button(box, " Colours: %s " % Palette.cur().name, "v1.37: the town's colour palette. Steps through the palettes in data/palettes.json: house walls, shutters and trim, roofs, paving, sea and haze change together. The layout is not touched.", func():
		Palette.next()
		palette_btn.text = " Colours: %s " % Palette.cur().name
		palette_btn.tooltip_text = str(Palette.cur().note)
		repaint())
	Households.ready()
	place_btn = _button(box, " Place: %s " % place_text(), "v1.53: then click the ground to put one down. Click this button again to change what is placed: fountain (water), shrine (faith), market stall (food), wood store (fuel). A fountain can only go on a spring (the blue rings). 'Delete a path' also removes a placed thing.", func():
		var order: Array = service_order()
		if not order.has(place_kind):
			place_kind = order[0]
		elif tool == "place":
			place_kind = order[(order.find(place_kind) + 1) % order.size()]
		set_tool("place"))
	reach_btn = _button(box, " Reach: %s " % reach_view, "v1.53: shows over each house which needs have a service in reach of its door, walking along the lanes (climbing counts extra): blue water, orange food, brown fuel, white faith. Small red markers are out of reach.", func():
		var order: Array = ["off", "all"] + Array(Households.cfg.view.needs).filter(func(n): return not Households.drops(str(n)))
		reach_view = order[(order.find(reach_view) + 1) % order.size()]
		reach_btn.text = " Reach: %s " % reach_view
		_draw_reach()
		_status())
	var look_text := func() -> String:
		return " Well look: by families " if Towns.look == 0 else " Well look: %d of 5 " % Towns.look
	up_btn = _button(more_box, " Upgrades automatic: %s " % ("on" if Upgrades.auto else "off"), "M6: off (the game's rule) = a house that meets its needs is only marked ready; it moves up when you click Upgrade in its pop-up, or 'Upgrade every ready house' at the well. On = ready families move up by themselves, as before v1.113", func():
		Upgrades.auto = not Upgrades.auto
		up_btn.text = " Upgrades automatic: %s " % ("on" if Upgrades.auto else "off")
		refresh(false))
	lime_btn = _button(more_box, " Lime: %s " % ("on" if Lime.on else "off"), "M4: a home moving up to level 2 needs lime for its plaster, made in a lime kiln from stone and wood; level 1 houses are bare stone (with Stone origins on). Off = no home needs lime, kilns stand idle, every house is plastered", func():
		Lime.on = not Lime.on
		lime_btn.text = " Lime: %s " % ("on" if Lime.on else "off")
		repaint()
		refresh(false))
	works_btn = _button(more_box, " Mills and works: %s " % ("on" if Works.on else "off"), "S1: a mill grinds imported grain into flour for the bakers each rent day. Off = mills stand idle (bakers then have no flour unless it is bought ready ground)", func():
		Works.on = not Works.on
		works_btn.text = " Mills and works: %s " % ("on" if Works.on else "off")
		refresh(false))
	press_btn = _button(more_box, " Olive press needed: %s " % ("on" if bool(Trades.cfg.get("press_on", true)) else "off"), "S2: olive grower families make oil only if their town has an olive press (one press serves three families). Off = growers need no press", func():
		Trades.cfg["press_on"] = not bool(Trades.cfg.get("press_on", true))
		press_btn.text = " Olive press needed: %s " % ("on" if bool(Trades.cfg.press_on) else "off")
		refresh(false))
	boats_btn = _button(more_box, " Boats free: %s " % ("off" if Boatyard.on else "on"), "S3: off = boats are built at a boatyard and belong to their town: each fishing family needs a gozzo, each sea route, camp and founding voyage a boat of its kind. On = boats cost nothing and are never short, as before", func():
		Boatyard.on = not Boatyard.on
		boats_btn.text = " Boats free: %s " % ("off" if Boatyard.on else "on")
		refresh(false))
	psz_btn = _button(more_box, " Piazza size counts: %s " % ("on" if bool(Towns.cfg.piazza.counts) else "off"), "L2: from Village up a town level asks for a piazza of a least size with buildings round part of its edge. Off = town levels ask what they did before v1.121", func():
		Towns.cfg.piazza.counts = not bool(Towns.cfg.piazza.counts)
		psz_btn.text = " Piazza size counts: %s " % ("on" if bool(Towns.cfg.piazza.counts) else "off")
		refresh(false))
	StoneWall.ready()
	pzw_btn = _button(more_box, " Piazza wall: %s " % StoneWall.style_name(), "Piazza look run: how rough the stone walls are laid: in between (rough rows, built by a town) or dry-stone (a farmer's terrace wall). Looks only", func():
		StoneWall.next_style()
		pzw_btn.text = " Piazza wall: %s " % StoneWall.style_name()
		services_changed())
	pzf_btn = _button(more_box, " Piazza floor: %s " % StoneWall.floor_kind, "Piazza look run: what the piazza is paved with: slabs (large flat stones) or cobbles (small round ones). Step treads are cobbles either way. Looks only", func():
		StoneWall.floor_kind = "cobbles" if StoneWall.floor_kind == "slabs" else "slabs"
		pzf_btn.text = " Piazza floor: %s " % StoneWall.floor_kind
		services_changed())
	var calm_btn := _button(more_box, "", "LOOK3: the slabs of the piazzas: new = smaller, and closer to each other in colour; old = as they were. Looks only", func(): pass)
	calm_btn.name = "PiazzaStones"
	calm_btn.text = " Piazza stones: %s " % ("new" if StoneWall.calm else "old")
	calm_btn.pressed.connect(func() -> void:
		StoneWall.set_calm(not StoneWall.calm, mats)
		calm_btn.text = " Piazza stones: %s " % ("new" if StoneWall.calm else "old"))
	top_btn = _button(more_box, " House levels 4 and 5: %s " % ("on" if Households.top_level() > 3 else "off"), "H1: houses can move up to level 4 (merchant or captain) and 5. Off = level 3 is the top again; houses already higher stay as they are", func():
		Households.cfg["levels_most"] = 3 if Households.top_level() > 3 else 99
		top_btn.text = " House levels 4 and 5: %s " % ("on" if Households.top_level() > 3 else "off")
		refresh(false))
	needs_btn = _button(more_box, " Needs after Manor Lords: %s " % ("on" if Households.needs_new() else "off"), "S5: level 2 also asks for plain cloth; level 3 for cloth and clothing but not pottery, and moving up to level 3 takes roof tiles (or slate). Off = the needs as they were before v1.118", func():
		Households.set_needs_new(not Households.needs_new())
		needs_btn.text = " Needs after Manor Lords: %s " % ("on" if Households.needs_new() else "off")
		refresh(false))
	mat_btn = _button(box, look_text.call(), "W1: the look of each town's well and piazza. By families: it grows with the town (thresholds in data/towns.json). Press to step through the five looks.", func():
		Towns.look = (Towns.look + 1) % 6
		mat_btn.text = look_text.call()
		services_changed())
	more_btn = _button(box, " Test tools + ", "The switches and ready-made layouts used for testing the look of the town. Folded away at first.", func():
		more_box.visible = not more_box.visible
		more_btn.text = " Test tools - " if more_box.visible else " Test tools + ")
	_group_test_switches()
	box.add_child(more_box)
	more_box.visible = false
	box = more_box                                           # everything below goes into the fold
	for b in [view_btn, forget_btn, clear_btn]:                # (they show in the Test tools window)
		b.visible = false
	rows_btn = _button(box, " Tidier rows: off " if PlotRows.off else " Tidier rows: on ", "v1.347: houses in a row fit together better: the last house of a row takes in the scrap beside it, and small gaps close. v1.349: at a sharp junction the corner house grows until it meets the rows on both sides. v1.350: where two lanes come together slowly the row ends in one house as wide as the others, then paving. v1.351: the backs of a row stand on one straight line, and the rows of two lanes run back until they meet. v1.352: a small loop of lane keeps its ring of houses, and they take in the scraps in the middle. (data/plots.json -> rows, with one on/off line for each part.) Off = rows as in v1.346. Shapes not approved yet are planned again at once. Approved and built houses never change.", func():
		PlotRows.off = not PlotRows.off
		rows_btn.text = " Tidier rows: off " if PlotRows.off else " Tidier rows: on "
		zd_plan_again()
		refresh())
	_button(box, " Ground: %s " % LAND_NAMES[land], "Switches the land: flat, the test hillside (v1.22), or the valley by the sea (v1.30: a valley running down to a beach, with cliffs, farm terraces and wild slopes). Lanes follow the ground (steps where it is steep), each house has a level floor at the height of the lane at its door. What you drew is kept.", func():
		land = LANDS[(LANDS.find(land) + 1) % LANDS.size()]
		hill = land != "flat"
		if reload.is_valid():
			reload.call())
	if panel_extra.is_valid():
		panel_extra.call(box)
	var ex := Label.new()
	ex.text = "Ready-made layouts"
	box.add_child(ex)
	for e in plots.cfg.examples:
		_button(box, " %s " % e.short, e.label + ". Replaces what is drawn.", func(): load_example(e.name))
	picker = PanelContainer.new()                           # the function picker (v1.57): bottom middle, clear of both panels
	picker.anchor_left = 0.5
	picker.anchor_right = 0.5
	picker.anchor_top = 1.0
	picker.anchor_bottom = 1.0
	picker.offset_bottom = -64
	picker.grow_horizontal = Control.GROW_DIRECTION_BOTH
	picker.grow_vertical = Control.GROW_DIRECTION_BEGIN
	picker.add_theme_stylebox_override("panel", GameUI.panel_style(true))
	picker.visible = false
	layer.add_child(picker)
	picker_box = VBoxContainer.new()
	picker_fit = FitScroll.between(picker, picker_box)       # FIT1: a card that is longer than the room there is scrolls (GameUI._place_popup)
	_view_labels()
	game_ui = GameUI.new()
	game_ui.field = self
	game_ui.version_text = version_text
	add_child(game_ui)


## The next thing to do in the game: what the goal box says (GOAL1: goal_box.gd, goal_rows.gd).
func how_to_play() -> String:
	return game_ui.goal_rows.words() if game_ui and game_ui.goal_rows else ""


## K7, step 4: the hills start bare; what grows needs a terrace he builds. What comes next there, "" = somebody works on one.
func terraces_next() -> String:
	if land == "island" and not Island.old_terraces():       # K7, step 4: the hills start bare; what grows needs a terrace he builds
		var planted := Terraces.walls.filter(func(w) -> bool: return Terraces.is_crop(str(w.crop)))
		if planted.is_empty():
			return TerraceTool.say("next_works" if Terraces.at_work and Terraces.walls.any(func(w) -> bool: return Terraces.is_crop(str(w.get("next_crop", "")))) else "next_wall")
		var good := planted.filter(func(w) -> bool: return Terraces.lack(w) == "")
		if good.is_empty():                                    # (planted, but nobody can work there: what is wrong with it, and what to do)
			var bad: Dictionary = planted[-1]
			var B := Terraces.crop_of(str(bad.crop))
			var why := Terraces.lack(bad)
			return str(Terraces.cfg.say.next_lack[why]).format({"what": B.what, "who": Trades.cfg.trades[B.trade].name, "area": roundi(Terraces.sown_area(bad) if why == "small" else Terraces.free_area(bad)), "least": int(Terraces.cfg.crops.least_area), "best": Terraces.best_words(bad) if why == "soil" else ""})
		var G := terraces_growing()                                # GROW1: nothing to pick yet
		if not G.is_empty():
			return str(Terraces.cfg.say.next_growing).format(G)
		if not plots.houses.any(func(h) -> bool: return h.kind != "annex" and Trades.planted(str(h.get("use", "home")))):
			var C := Terraces.crop_of(str(good[-1].crop))
			return TerraceTool.say("next_grower") % [C.what, str(Trades.cfg.trades[C.trade].name), int(Trades.cfg.trades[C.trade].near_within)]
	return ""


## GROW1: his planted terraces when none of them bears anything yet: the one that will first: {"what", "n" (in words), "at", "icon"}; {} = one bears already, or none is planted.
func terraces_growing() -> Dictionary:
	var best := {}
	if land == "island" and Terraces.some and Terraces.walls.all(func(w) -> bool: return Terraces.fields(w).is_empty()):
		for r in Terraces.growing_all():
			if best.is_empty() or int(r.left) < int(best.left):
				best = r
	if best.is_empty():
		return {}
	var W: Dictionary = Terraces.cfg.say.grow
	return {"what": Terraces.crop_of(str(best.kind)).what, "n": str(W.one) if int(best.left) == 1 else str(W.many) % int(best.left), "at": best.at, "icon": Terraces.crop_of(str(best.kind)).icon}


## N42: how full the active town's plots are, for the goal box when nothing is missing.
func plots_line() -> String:
	var mine := plots_of(Towns.active)
	return "%d plot%s approved, %d with a house." % [mine[0], "" if mine[0] == 1 else "s", mine[1]]


## N42: [plots approved, those with a family in them] of one town: the goal card names one town and counts that one.
func plots_of(tid: int) -> Array:
	var ws := Towns.wells(services)       # (O15: asked for once, not for each plot)
	return [_usable.filter(func(h): return h.kind != "annex" and Play.is_approved(h) and (not Towns.on or plot_town(h, ws) == tid)).size(),
		Play.homes.keys().filter(func(id): return not Towns.on or int(Play.home_town.get(id, 0)) == tid).size()]


## The line that goes with the chosen tool, for the game's tool bar (U1).
func tool_hint() -> String:
	var t := ""
	if helm != null and helm.is_open():                       # EXPLORE1
		return helm.hint()
	if deliver_view != null and not deliver_view.job.is_empty():   # UI4
		return str(deliver_view.job.ask)
	if deliver_view != null and deliver_view.is_open():       # O12
		return DeliverView.W("ask").replace("{good}", Records.name_of(deliver_view.good).replace(" (placeholder)", "").to_lower())
	if tool == "draw" and cart_mode and drawing.is_empty():   # carts plan D1
		t = str(CartRoads.cfg.words.hint)
	elif tool == "draw":
		t = "Click the ground to start a path; click a lane to branch off it." if drawing.is_empty() else "%d point%s. Enter, a double-click or a right-click finishes; Esc gives it up." % [drawing.size(), "" if drawing.size() == 1 else "s"]
		if roads().says != "":                                 # KA3: how it joins what is under the pointer
			t = str(roads().says) + " " + t
	elif tool == "use":
		t = "Click a house or a placed building to see it. For a house, choose its function from the list."
	elif tool == "select":
		t = "Click a house or a building to see it. Choose a tool below to build; Esc comes back here."
	elif tool == "paint":
		t = "Hold the left button and drag over houses to make each %s. Houses that cannot be one are skipped." % str(Uses.cfg.uses[brush_use].now).replace("'s house", "").replace(" house", "")
	elif tool == "edit":                                      # plan G1
		t = edit_hint()
	elif tool == "spring":                                    # UI6
		t = str(Founding.cfg().how.pick)
	elif tool == "logistics":                                 # R1
		t = ramps().hint() if not stairs().on else stairs().hint()
	elif tool == "gaps":                                      # N14, N15
		t = gaps().hint()
	elif tool == "decor":                                     # DECO1
		t = decor().hint()
	elif tool == "terrace":                                   # K7
		t = terraces().hint()
	elif tool == "zone":                                      # plot drawing
		t = zd_hint()
	elif tool == "approve":
		t = "Hold the left button and drag over the outlined plots to %s. Shift does the opposite." % ("approve them" if brush_add else "take approval back")
		if brush_add and PlotDraw.on() and GoalBox._planned(-1) == 0 and not _usable.any(func(h): return str(h.kind) != "annex" and not Play.is_approved(h)):   # GOAL1: four newcomers dragged over bare ground, and nothing was said
			GoalBox.ready()
			t = str(GoalBox.cfg.none_drawn)
	elif tool == "place":
		if Towns.is_piazzetta(place_kind):                      # B5: three clicks, said in words
			t = "A piazzetta is drawn with three clicks: one corner, the other end of that side, then how deep. Right-click or Esc starts again."
		elif place_kind == "pier":                              # H1
			t = str(Piers.cfg.words.hint) if Piers.on else "The Pier tool is switched off (Test tools)."
			if Piers.on and berths_on and land == "island":       # H2
				t += " " + str(harbour_cfg().berths.shade.hint)
		elif place_kind == "quay":                              # Q1
			t = quays().hint()
		elif own_plots().on():                                  # YARD1
			t = own_plots().hint()
		elif PressYard.as_use(place_kind) != "":                # O2
			PressYard.ready()
			t = str(PressYard.cfg.words.hint) % Coin.price(place_kind)
		elif place_kind == "dockhouse" and land == "island":   # H3
			t = str(harbour_cfg().dockhouse.words.hint)
		else:
			t = "Click the ground to place a %s (serves %s)." % [place_text(), Households.serves(place_kind)]
	else:
		t = "Click a lane, a placed thing or a terrace wall to delete it."
	if water_shown():                                         # W1: what the marking along the lanes means, or what the stretch under the mouse says
		var wh := water_hint(_hover) if _hover_ok else ""
		t += "\n" + (wh if wh != "" else str(WaterLine.cfg.words.legend))
	if note != "":
		t += "\n" + note
	return t


func _status() -> void:
	if game_ui:
		game_ui.update_soon()
	var s := plots.summary()
	var t := ""
	if tool == "draw":
		if drawing.is_empty():
			t = "Click the ground to start a path. Click on a lane to branch off it."
		else:
			t = "%d point%s. Keep clicking; finish with Enter, a double-click or a right-click (Esc gives it up). Click the first point to close a loop, or an existing lane to join it." % [drawing.size(), "" if drawing.size() == 1 else "s"]
	elif tool == "use" or tool == "select":
		t = "Click a house: a list opens with what it is and what it can be. Click a line to choose."
		if note != "":
			t += "\n" + note
	elif tool == "approve":
		t = "Hold the left button and drag over the outlined plots to %s. Shift does the opposite." % ("approve them (they turn green)" if brush_add else "take approval back")
		if note != "":
			t += "\n" + note
	elif tool == "place":
		t = "Click the ground to place a %s (serves %s). Click the Place button again for the next thing." % [place_text(), Households.serves(place_kind)]
		if PressYard.as_use(place_kind) != "":                 # O2
			PressYard.ready()
			t = str(PressYard.cfg.words.hint) % Coin.price(place_kind)
		if note != "":
			t += "\n" + note
	elif tool == "terrace":                                   # K7
		t = terraces().hint() + ("\n" + note if note != "" else "")
	elif tool == "gaps":                                      # N14, N15
		t = gaps().hint() + ("\n" + note if note != "" else "")
	elif tool == "decor":                                     # DECO1
		t = decor().hint()
	elif tool == "spring":                                    # UI6
		t = str(Founding.cfg().how.pick)
	elif tool == "logistics":                                 # R1
		t = (ramps().hint() if not stairs().on else stairs().hint()) + ("\n" + note if note != "" else "")
	else:
		t = "Click a lane to delete it, or a placed thing to remove it."
	t += "\n\n" + how_to_play()
	t += "\n\n%d path%s, %d m of lane\n%d houses, %d closed block%s" % [s.paths, "" if s.paths == 1 else "s", int(round(s.length)), s.houses, s.blocks, "" if s.blocks == 1 else "s"]
	if reach_note != "":
		t += "\n" + reach_note
	if view == "boxes":
		t += "\n\nBoxes"
		for u in function_list():
			t += "\n%s: %s" % [Uses.cfg.uses[u].colour_name, (Uses.cfg.uses[u].label as String).to_lower()]
		for k in service_order():
			var sv: Dictionary = Households.cfg.services.get(k, {})
			t += "\n%s: %s" % [sv.get("box_name", "grey"), sv.get("name", k)]
		t += "\noutline: a plot with no house yet"
	elif view == "uses":
		t += "\n\nUse colours\nsand: homes\nred: shop on the ground floor\nblue: workshop on the ground floor"
	elif not show_houses:
		t += "\n\nPlot colours\ntan: along an open lane (%d)\nblue: runs through a shallow block (%d)\norange: back to back (%d)\ngreen: round a courtyard (%d)\nred: cut shallower to fit (%d)\npurple: wedge house (%d)\nteal: new plot in a gap (%d)\npale: piece added to the house beside it (%d)\n%d houses stretched back" % [s.strip, s.through, s.pair, s.edge, s.cut, s.wedge, s.infill, s.annex, s.stretched]
	status.text = t


func zd_hint() -> String:
	PlotDraw.ready()
	if singles().on() or (singles().one(PlotDraw.picked) and PlotDraw.drawing.is_empty()):      # PLOT1
		return singles().hint()
	var d := PlotDraw.drawing
	var sn := PlotDraw.say("snap_on" if PlotDraw.snap_on else "snap_off")
	if d.is_empty() and PlotDraw.picked < 0:
		return PlotDraw.say("start") + ". " + (PlotDraw.say("more_tip") % sn)
	if not d.is_empty():
		var head := PlotDraw.say("more") if d.size() >= int(PlotDraw.cfg.min_points) else "%d point%s" % [d.size(), "" if d.size() == 1 else "s"]
		return head + ". " + (PlotDraw.say("more_tip") % sn)
	var z: Dictionary = PlotDraw.zones[PlotDraw.picked]
	var n := (z.houses as Dictionary).size()
	var why := str(z.get("why", ""))
	var t := (PlotDraw.say("planned") % PlotDraw.houses_n(n)) if n > 0 else ((PlotDraw.say("none") % why) if why != "" else PlotDraw.say("drawn"))
	if bool(z.get("locked", false)):
		t += " " + PlotDraw.say("locked")
	return t + " " + (PlotDraw.say("more_tip") % sn)
