@abstract
extends "res://scripts/field/field_harbour.gd"
## The field: screens (F3). The panels, cards, buttons, hints and words that the player reads.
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
var well_tab := 0                            # issue 17: the town card's open tab (0 town, 1 piazza and perks, 2 market (A1))
var card_tab := 0                            # overnight 9: the house card's open tab (0 needs, 1 families, 2 function)
var _card_for := ""
var picker: PanelContainer                   # the function picker
var picker_box: VBoxContainer
var old_panel: PanelContainer                # the right-hand panel of buttons: the test tools, once the game has its own screen
var popup_at = null                          # where the pop-up's subject stands (Vector3), or null
var popup_half := 4.0                        # and half its width in metres
static var version_text := ""                # supplied by main.gd for the top bar
var water_btn: Button
var cistern_btn: Button
var _carrier_said := ""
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


## W2: the cistern's card: its homes, by level, and the room left.
func cistern_lines(s: Dictionary) -> String:
	if s.has("site"):
		return "A cistern is being built here."
	var ids := cistern_houses(s)
	var t := Cisterns.card(ids.size())
	if Cottages.on() and Cisterns.on():                       # v1.217
		var cots := cottages_of(s)
		if cots.is_empty() and ids.is_empty():
			t += "\n" + Cottages.say("none", {"m": roundi(float(Cottages.cfg.lane_most))})
		elif not cots.is_empty():
			t += "\n" + Cottages.say("card", {"n": cots.size(), "free": cots.filter(func(h): return int(Play.homes.get(str(h.pid), 0)) <= 0).size()}) + " " + Cottages.say("how")
	if not ids.is_empty() and Cisterns.on():
		var by_level := {}
		for id in ids:
			var lv := households.house_level_of(str(id))
			by_level[lv] = int(by_level.get(lv, 0)) + 1
		var parts := PackedStringArray()
		var lvs := by_level.keys()
		lvs.sort()
		for lv in lvs:
			parts.append("%d at level %d" % [int(by_level[lv]), int(lv)])
		t += "\nIts homes: " + ", ".join(parts) + "."
	return t


## W2: the words for a house's water when a cistern feeds it ("" = a well does, or nothing).
func cistern_words(h: Dictionary) -> String:
	var w: Dictionary = households.water_from.get(house_id(h), {})
	if str(w.get("by", "")) != Cisterns.KIND or not Cisterns.on():
		return ""
	return Cisterns.say("fed", {"m": roundi((w.at as Vector2).distance_to(h.m))})


## The marking is shown while the Roads or the Approve plots tool is picked.
func water_shown() -> bool:
	return WaterLine.on() and (tool == "draw" or tool == "approve")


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


func open_carrier(tid: int, who: String) -> void:
	carrier_open = {"tid": tid, "carrier": who}
	_carrier_said = ""
	_carrier_card()


func _carrier_card() -> void:
	if carrier_open.is_empty() or picker == null or live_view == null:
		return
	var c: Dictionary = live_view.carrier_named(int(carrier_open.tid), str(carrier_open.carrier))
	if c.is_empty() or (_carrier_said != "" and not picker.visible):   # it is home, or the player closed the card
		if picker.visible and _carrier_said != "":
			picker.visible = false
			popup_at = null
		carrier_open = {}
		return
	popup_at = (c.at as Vector3) + Vector3(0, 1.0, 0)
	popup_half = 1.0
	var lines := carrier_lines(c)
	var said := "\n".join(lines)
	if said == _carrier_said:
		return
	_carrier_said = said
	picker.add_theme_stylebox_override("panel", GameUI.panel_style(true))
	picker_box.custom_minimum_size.x = 0
	_card_for = ""
	for ch in picker_box.get_children():
		picker_box.remove_child(ch)
		ch.queue_free()
	picker.set_anchors_preset(Control.PRESET_TOP_LEFT)
	picker.grow_horizontal = Control.GROW_DIRECTION_END
	picker.grow_vertical = Control.GROW_DIRECTION_END
	for i in lines.size():
		var lb := GameUI.style_label(Label.new(), "heading" if i == 0 else "text")
		lb.name = "Carrier%d" % i
		lb.text = lines[i]
		picker_box.add_child(lb)
	picker.reset_size()
	picker.visible = true


## O11 step 5: the kilns and mills work in the morning, from what was carried to them: are these numbers today's already?
func _which_day(book: Dictionary, last: Dictionary) -> String:
	var T: Dictionary = LiveFish.towns.get(int(book.id), {})
	return "Today" if last.has("day") and int(last.day) == int(T.get("day", -1)) else "Yesterday"


## The words of a carrier's card.
func carrier_lines(c: Dictionary) -> PackedStringArray:
	var W: Dictionary = RealCarry.cfg.card
	var ld: Dictionary = c.ld
	var id := str(c.carrier)
	var who := str(ld.who)
	var key := "porter"
	if who == "shopper":
		key = "shopper"
	elif id.begins_with("s1:") or id.begins_with("s2:"):     # O7: what is left on the stall, to the salting house
		key = "seller"
	elif who == "cart":
		key = "cart"
	elif who == "mule":
		key = "town_mule" if id.begins_with("mule:town") else ("store_mule" if id.begins_with("mule:") else "job_mule")
	elif id.begins_with("mason:"):                           # O11 step 6
		key = "mason"
	elif id.begins_with("p1:") and (str(ld.to).begins_with("site:") or str(ld.from).begins_with("site:")):
		key = "family"
	elif id.begins_with("dock:"):                            # O11 step 7
		key = "docker"
	elif not id.begins_with("porter"):                       # O11 step 8: somebody of the family whose goods they are, or who needs them
		key = "job_child" if who == "child" else "job"
	var job := job_of(id.get_slice(":", 1)) if key.begins_with("job") else ""
	if key.begins_with("job") and job == "":
		key = "neighbour_child" if key == "job_child" else "neighbour" if key == "job" else "store_mule"
	var out := PackedStringArray([str(W.who[key]).replace("{A}", "An" if job.left(1) in ["a", "e", "i", "o", "u"] else "A").replace("{job}", job)])
	var n := int(ld.get("n", 0))
	if n > 0:
		var g := LiveFish.food_of(ld.items[0]) if not (ld.get("items", []) as Array).is_empty() else "fish"
		var room := maxi(n, LiveFish.load_of("person" if who == "shopper" else who, g))   # (O11: stone takes the room of two)
		if who == "shopper":
			room = n                                             # a shopper goes for one crate: 1 of 1
		out.append(str(W.holding).replace("{n}", str(n)).replace("{room}", str(room)).replace("{good}", Records.name_of(g)))
	else:
		out.append(str(W.empty_cart if who == "cart" else W.empty))
	if who == "shopper" and n <= 0:
		out.append(str(W.market))
	elif bool(c.back):
		out.append(str(W.back))
	out.append(str(W.from).replace("{place}", _carry_place(str(ld.from), int(c.tid))))
	out.append(str(W.to).replace("{place}", _carry_place(str(ld.to), int(c.tid))))
	return out


## RC4: a fishing house's chosen drop-off ("Deliver to"), as a LiveFish place key ("store:12", "stall:7"), or "" for
## the nearest (as before). Kept in LiveFish.deliver (house id -> the service's spot), saved with live fish.
## K3: the same for every food carried live (`good`: a stall takes only its own; a store house takes all).
func deliver_key(hid: String, good := "fish") -> String:
	if not RealCarry.on:
		return ""
	for h in plots.houses:
		if str(h.get("kind", "")) != "annex" and house_id(h) == hid and LiveFish.deliver.has(hid):
			var at: Vector2 = LiveFish.deliver[hid]
			for i in services.size():
				if (services[i].at as Vector2).distance_to(at) < 0.5 and not services[i].has("site"):
					var k := str(services[i].kind)
					if Trades.cfg.get("stores", {}).has(k):
						return "store:%d" % i
					if Trades.sells(k) and _stall_takes(k, good):
						return "stall:%d" % i
	return ""


## K3: does this kind of stall sell that good? (A fish stall sells tuna too.)
static func _stall_takes(kind: String, good: String) -> bool:
	good = GoodsLive.sum_name(good)                            # (O11: firewood is wood there)
	return Trades.sells(kind) and (str(Trades.cfg.stalls[kind].good) == good or (Trades.cfg.stalls[kind].get("also", []) as Array).has(good))


## K3: the food this kind of house brings that is carried live ("" = none): only then is there a choice of where to.
func live_good_of(use: String) -> String:
	var g := str((Trades.cfg.trades.get(use, {}) as Dictionary).get("good", "")) if Trades.cfg.trades.get(use, {}) is Dictionary else ""
	if g == "" and Trades.cfg.trades.get(use) is Dictionary and StockLive.has(str(Trades.cfg.trades[use].get("makes", ""))):   # O11 step 8: stone, clay, timber ...: to a store house
		return str(Trades.cfg.trades[use].makes)
	g = GoodsLive.key_of(g)                                    # (O11: firewood)
	return g if RealCarry.on and LiveFish.on() and NewTime.goods().has(g) else ""


## RC4: the drop-offs a fishing house may choose: its town's store houses and fish stalls, nearest first. (K3: every maker of a live food, and the stalls that sell it.)
func deliver_options(h: Dictionary) -> Array:
	var out := []
	var tid := int(h.get("town", 0))
	var good := live_good_of(str(h.get("use", "home")))
	if good == "":
		return out
	for i in services.size():
		var sv: Dictionary = services[i]
		if int(sv.get("town", 0)) != tid or sv.has("site"):
			continue
		var k := str(sv.kind)
		if Trades.cfg.get("stores", {}).has(k) or _stall_takes(k, good):
			var way := track_way(h.m, sv.at)                    # in reach along the lanes, as for the trade's own carrying
			var ys := PackedFloat32Array()
			for q in way:
				ys.append(maxf(0.0, height(q.x, q.y)))
			if Track.effort_of(way, ys) > float(Trades.cfg.trades[str(h.use)].get("carry_reach", 220.0)):
				continue
			out.append({"at": sv.at, "name": str(Households.cfg.services.get(k, {}).get("name", k)), "d": (sv.at as Vector2).distance_to(h.m)})
	out.sort_custom(func(a, b): return float(a.d) < float(b.d))
	return out


## RC4: the "Deliver to" row on a fishing house's card: one button that steps through nearest, then each choice.
func deliver_row(box: VBoxContainer, h: Dictionary) -> void:
	var opts := deliver_options(h)
	var now := "the nearest (as the town chooses)"
	var cur := -1
	var hid := house_id(h)
	if LiveFish.deliver.has(hid):
		for i in opts.size():
			if (opts[i].at as Vector2).distance_to(LiveFish.deliver[hid]) < 0.5:
				cur = i
				now = "%s, %d m away" % [str(opts[i].name), int(opts[i].d)]
	var b := GameUI.style_button(_button(box, " Deliver to: %s › " % now, "Where this family takes what it brings: a store house or a stall of its town that sells it. Click for the next one; after the last comes 'the nearest' again.", func():
		var nx := cur + 1
		if nx >= opts.size():
			LiveFish.deliver.erase(hid)
		else:
			LiveFish.deliver[hid] = opts[nx].at
		live_replan(int(h.get("town", 0)))
		_fill_picker()))
	b.name = "DeliverTo"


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
	if jump and jump_to.is_valid() and bool(Towns.book(tid).placed):
		jump_to.call(Towns.book(tid).at)
		_cam_town = tid
	if game_ui:
		game_ui.update()


## One town's own numbers, for its well's pop-up (T2): families and each need.
func town_lines(tid: int) -> String:
	var b := Towns.book(tid)
	var s: Dictionary = town_sum.get(tid, {})
	var n := int(s.get("families", 0))
	var t := "%s: %d famil%s. Purse %d coin, stone %d." % [str(b.name) if str(b.name) != "" else "This town", n, "y" if n == 1 else "ies", int(b.purse), int(b.stock.get("stone", 0))]
	var on_line := 0                                          # L2: four needs to a line (the list grew with levels 4 and 5)
	for need in s.get("needs", {}):
		t += "%s%s %d of %d." % ["\n" if on_line % 4 == 0 else " ", str(need_words([need])[0]).trim_prefix("a ").trim_prefix("an ").capitalize().replace(" (shellfish Or Salted Fish)", ""), int(s.needs[need][0]), int(s.needs[need][1])]
		on_line += 1
	if int(b.food) > 0:
		t += "\nFood they brought: enough for %d more family-days." % int(b.food)
	if int(b.due) > 0:
		t += "\n%d settler famil%s still to come: approve plots round this well." % [int(b.due), "y" if int(b.due) == 1 else "ies"]
	return t


## Mules plan C1: can a mule be locked to this placed thing? A store house, a stall of any kind, a dock.
func lockable(kind: String) -> bool:
	Trades.ready()
	return Trades.sells(kind) or Trades.cfg.get("stores", {}).has(kind)


## Mules plan C1: the line "Mules locked here: N" with - and +, for a building's card. `key` = the building's
## lock key; `again` redraws the card. Nothing is added when the town has no mules.
func mule_lock_row(parent: Control, tid: int, key: String, again: Callable) -> void:
	var all := town_mules(tid)
	if all <= 0:
		return
	var b := Towns.book(tid)
	var here := int(b.get("mule_locks", {}).get(key, 0))
	var free := all - Carrying.locked_count(b)
	var row := HBoxContainer.new()
	row.name = "MuleLock"
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var lb := HouseCard._label(row, "Mules locked here: %d  (%d of %d roam)" % [here, free, all], "text")
	lb.name = "MuleLockText"
	lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var less: Button = GameUI.style_button(_button(row, " - ", "Free one mule: it roams to any job again.", func():
		Carrying.lock(Towns.book(tid), key, -1, town_mules(tid))
		refresh(false)
		live_replan(tid)                                       # RC4: the live carriers hear of it now, not at the next sunrise
		again.call()))
	less.name = "MuleLess"
	less.disabled = here <= 0
	var more: Button = GameUI.style_button(_button(row, " + ", "Lock one mule to this building: it carries only goods going into or out of here, even when it has nothing to do.", func():
		Carrying.lock(Towns.book(tid), key, 1, town_mules(tid))
		refresh(false)
		live_replan(tid)
		again.call()))
	more.name = "MuleMore"
	more.disabled = free <= 0


## Mules plan C1: where a town's mules are locked, in words, for the stable's card.
func mule_lock_lines(tid: int) -> String:
	var b := Towns.book(tid)
	var parts := PackedStringArray()
	for k in b.get("mule_locks", {}):
		var what := "a building"
		for s in services:
			if Carrying.key_service(s.at) == str(k):
				what = "the " + str(Households.cfg.services[s.kind].name)
		for h in plots.houses:
			if h.has("pid") and Carrying.key_house(house_id(h)) == str(k):
				var fn := str(h.get("use", "home"))
				what = "a %s's house" % (str(Trades.cfg.trades[fn].job).to_lower() if Trades.cfg.trades.has(fn) else "family")
		parts.append("%d to %s" % [int(b.mule_locks[k]), what])
	if parts.is_empty():
		return "No mule is locked to a building: all roam. Lock one from the card of a store house, a stall or a maker's house."
	return "Locked: " + ", ".join(parts) + ". The rest roam."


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


## The dock's panel for founding a town by boat: the boat, its cargo, the settlers, and Load.
func _boat_panel(s: Dictionary) -> void:
	Voyages.ready()
	var p := boat_plan_now()
	var tid := int(s.get("town", 0))
	var B: Dictionary = Voyages.cfg.boats[p.boat]
	var head := GameUI.style_label(Label.new(), "heading")
	head.text = "Found a town by boat"
	picker_box.add_child(head)
	var how := GameUI.style_label(Label.new(), "quiet")         # overnight 4: how it goes, in one line
	how.text = str(Founding.cfg().get("how", {}).get("line", "How: choose a boat and what it carries, press Load, then Build > Well on a spring of a charted island."))
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.custom_minimum_size.x = 320
	how.name = "HowToFound"
	picker_box.add_child(how)
	Routes.ready()
	for st in town_sites():                                    # N37: what a town being built still waits for
		if bool(town_sites()[st].site.get("boat", false)) and boat_load.is_empty():
			var sl := GameUI.style_label(Label.new(), "text")
			sl.text = site_wants_line(st) + (" Load a boat here, then send it there." if site_wants(st) != "" else "")
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sl.custom_minimum_size.x = 320
			sl.name = "Wants_%d" % st
			picker_box.add_child(sl)
	var again := func(): _fill_service_popup(s)
	if not boat_load.is_empty():
		var lt := GameUI.style_label(Label.new(), "text")
		lt.text = "Loaded: %s.\nFor a new town: choose Build, then Well, and click a spring. The boat sails there." % [Voyages.words(str(boat_load.boat), boat_load.cargo, int(boat_load.settlers))]
		picker_box.add_child(lt)
		for st in town_sites():                                  # N37: a second and a third boat to a town being built
			if bool(town_sites()[st].site.get("boat", false)):
				var w := site_wants(st)
				var tb := GameUI.style_button(_button(picker_box, " Send it %s " % (str(Routes.cfg.site.words.send) % [site_name(st), w] if w != "" else "to " + site_name(st)), "The boat sails to the town that is being built there.", func():
					var why := send_boat(Towns.book(st).at)
					if why != "" and game_ui:
						game_ui.toast(why)
					again.call()))
				tb.name = "SendTo_%d" % st
				tb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		GameUI.style_button(_button(picker_box, " Unload the boat ", "Nothing has left the town yet; this only empties the boat.", func():
			boat_load = {}
			again.call())).name = "BoatUnload"
		return
	var names: Array = Voyages.cfg.boats.keys()
	var bb := GameUI.style_button(_button(picker_box, " Boat: %s (holds %d, takes %d settler famil%s) " % [str(B.name), int(B.hold), int(B.seats), "y" if int(B.seats) == 1 else "ies"], "Press for the next kind of boat.", func():
		p.boat = names[(names.find(p.boat) + 1) % names.size()]
		again.call()))
	bb.name = "BoatKind"
	bb.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var rows := []
	for g in Voyages.cfg.cargo:
		rows.append([g, str(Voyages.cfg.cargo[g].name).left(1).to_upper() + str(Voyages.cfg.cargo[g].name).substr(1), int(p.cargo.get(g, 0)), int(Voyages.cfg.step[g])])
	rows.append(["settlers", "Settler families", int(p.settlers), 1])
	for r in rows:
		var row := HBoxContainer.new()
		picker_box.add_child(row)
		var change := func(by: int):
			if str(r[0]) == "settlers":
				p.settlers = clampi(int(p.settlers) + by, 0, int(B.seats))
			else:
				p.cargo[r[0]] = maxi(0, int(p.cargo.get(r[0], 0)) + by)
			again.call()
		GameUI.style_button(_button(row, " − ", "Less.", change.bind(-int(r[3])))).name = "Less_" + str(r[0])
		GameUI.style_button(_button(row, " + ", "More.", change.bind(int(r[3])))).name = "More_" + str(r[0])
		var lab := GameUI.style_label(Label.new(), "text")
		lab.text = " %s: %d" % [str(r[1]), int(r[2])]
		row.add_child(lab)
	var why := Voyages.cannot(str(p.boat), p.cargo, int(p.settlers), Towns.book(tid), jobless_homes(tid).size())
	var F: Dictionary = Founding.cfg()
	var st := GameUI.style_label(Label.new(), "text")
	st.text = "Hold: %d of %d units (coin takes no room). Costs %d coin now.\nA new town's site wants %d stone and %d coin.%s" % [Voyages.units(p.cargo), int(B.hold), Voyages.coin_needed(p.cargo), int(F.stone), int(F.coin), "" if why == "" else "\n" + why]
	picker_box.add_child(st)
	var lb := GameUI.style_button(_button(picker_box, " Load the boat ", "Then choose where it lands: build a well on a spring, on this island or another.", func():
		var lw := load_boat(s)
		if lw != "" and game_ui:
			game_ui.toast(lw)
		elif game_ui:
			game_ui.toast("The boat is loaded. Now choose Build, then Well, and click a spring where the new town shall stand.")
		again.call()))
	lb.name = "BoatLoad"
	lb.disabled = why != ""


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
			out.append({"at": sv.at, "cost": {"stone": maxi(0, int(Founding.wants(sv.site).stone) - int(sv.site.get("coming", 0)))}})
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
	var L := TownBar.food_lines(fams, GameUI.cfg.need_groups.food, foods, Records.foods_seen)
	var feeds := 0
	for d in foods:                                            # TB1: for how many families it is enough
		feeds += int(d.n) * StockLive.serves(str(d.key))
	var wanted := needed_a_day(tid, "food")
	if wanted > 0:
		L[-1]["under"] = TownBar.needed_line(wanted, feeds)
	return L


## TB1: how much of this good (records key; "food" = all food) the town's families need in a day: the number the production screen calls wanted, from the day last written down; before there is one, what that number is made from.
func needed_a_day(tid: int, key: String) -> int:
	var v: Array = Records.series([tid], key, "wanted", 1).values
	if not v.is_empty() and float(v[-1]) > 0.0:
		return int(v[-1])
	return int(need_tally([tid], key).get("wanted", 0))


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
			out.append({"key": key, "n": n, "name": Records.name_of(key).capitalize(), "line": TownBar.needed_line(wanted, n * StockLive.serves(str(g))), "short": wanted > 0 and _short_yesterday(tid, key)})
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


func _place_name(at: Vector2) -> String:
	for sv in services:
		if (sv.at as Vector2).distance_to(at) < 1.0:
			return "the " + str(Households.cfg.services[str(sv.kind)].name).to_lower()
	return "a house"


## K3: is this good carried live, a crate at a time?
func is_live_food(key: String) -> bool:
	return CarryNow.is_live(key)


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
			if Records.day_key(str(gt.good)) == key:
				F.hauls.append({"path": track_way(gt.spot, gt.home), "n": int(gt.n), "kind": "gather"})
		for d in work.get("doors", []):
			if Records.day_key(str(d.good)) == key:
				F.doors.append({"at": d.at, "sold": int(d.sold)})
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
	for h in F.hauls:                                         # K3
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
	if not boat_load.is_empty() and int(boat_load.from) == tid:
		(doing.get_or_add(str(boat_load.boat), []) as Array).append("1 loaded for a new town")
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
	var entries := Records.latest_idle([tid])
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
	out["level"] = {"level": lv, "name": Towns.level_name(lv), "of": n_levels, "next": Towns.level_name(lv + 1) if lv < n_levels else "",
		"missing": Towns.level_missing(lv + 1, town_counts(tid), town_kinds(tid)) if lv < n_levels else [], "points": int(b.get("points", 0))}
	return out


static func _cap1(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


## C3: the two lines of the route panel: the same load by land and by sea.
func route_compare(from_t: int, to_t: int, good: String, boat: String) -> String:
	var B: Dictionary = Routes.cfg.boats[boat]
	var units := RealCarry.hold_for(int(B.hold), good)          # RC2: stone takes 2 spaces
	var land := Haul.by_land(units, good, land_effort_between(from_t, to_t), town_has_mules(from_t))
	if Haul.roads_on:                                          # carts plan D3: along the roads, by cart where one joins the two ends
		var w := land_way_between(from_t, to_t, str(route_pick.from_store), str(route_pick.to_store))
		land = Haul.by_land(units, good, float(w.effort), town_has_mules(from_t), w, town_has_carts(from_t))
	var metres := SeaLanes.length(sea_path(haul_spot(from_t), haul_spot(to_t)))
	var sea := Haul.by_sea(units, metres, RealCarry.hold_for(int(B.hold), good), _dock_of(from_t) != null, _dock_of(to_t) != null, dockhouse_level(from_t), dockhouse_level(to_t), good)
	if not bool(land.get("can", false)) and from_t != to_t:     # N34: with nothing to weigh it against, when the boat is there, as its speed has it
		var day_s := float(Coin.cfg.rent.every_seconds)
		var go := SeaSpeed.route_day(boat, metres, day_s)
		sea["there"] = "there" + SeaSpeed.there(0.0, float(go.ashore) * day_s).trim_prefix("today").trim_prefix("tonight").trim_prefix(",")
	return "%d %s: %s" % [units, str(Routes.cfg.goods[good].name), Haul.words(land, sea)]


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
		game_ui.update.call_deferred()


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
		if choice == "":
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


## The words on the Place button: what it places and, in the game, what that costs.
func place_text() -> String:
	var t := str(Households.cfg.services[place_kind].name)
	t += " (%s)" % Coin.price(place_kind)
	return t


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
	t += "\nStone is needed for the chapel and for founding another town. Each town has its own stock."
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
	return {"families": n, "wealth": float(sum.get("wealth", 0.0)), "foods": foods, "faith_step": step,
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


## U1: the pause button, or its key: the game stops, or goes on at the speed it had.
func pause_or_go() -> void:
	set_speed(_speed_was if GameClock.paused() else "paused")


## What the game says about arrivals, for the panel.
func arrivals_line() -> String:
	var n := Play.families(Towns.active if Towns.books.size() > 1 else -1)
	var wealth := float(shown().get("wealth", 0.0))
	var wait := Approval.arrival_seconds(n, float(shown_approval().score), "slow") * Towns.effect("arrival_wait_factor")   # seconds of the game
	var t := ""
	if shown_waiting() > 0:
		t = "%d famil%s waiting for a plot: approve more." % [shown_waiting(), "y is" if shown_waiting() == 1 else "ies are"]
	elif plots.paths.is_empty():
		t = "Nobody comes yet: draw a lane first."
	elif shown_room() <= 0:
		t = "Nobody comes: no approved plot is free.\nApprove more plots with the brush."
	elif home_short.has(Towns.active if Towns.on else 0):
		t = "Nobody can be housed: %s. Quarry families cut stone and woodcutters cut wood each rent day." % str(home_short[Towns.active if Towns.on else 0])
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


## The functions offered for a house, in order.
func function_list() -> Array:
	return Play.cfg.functions


## What the Place button offers.
func service_order() -> Array:
	return Play.cfg.services


## The house being chosen for, as it stands now (null if it has gone).
func picked_house():
	if picked == null:
		return null
	return Uses.house_near(plots.houses, picked)


## Give the picked house a function (a click in the picker). Returns "" or why not.
func choose_function(use: String) -> String:
	var h = picked_house()
	if h == null:
		return "No house is chosen."
	var was: String = str(h.get("use", "home"))
	var why := Uses.choose(plots.houses, h, use)
	if why != "":
		note = "Not a %s: %s." % [Uses.cfg.uses[use].one, why]
		_fill_picker()
		_status()
		return why
	if was == PressYard.USE and use != was:                  # O2: part of what the press cost comes back
		Coin.refund(PressYard.USE, int(h.get("town", 0)))
	note = "This house is now %s." % Uses.cfg.uses[use].now
	refresh(plan_stale())                                    # F1: planning never looks at functions: plan again only if its inputs changed since the last plan
	return ""


func close_picker() -> void:
	picked = null
	popup_at = null
	terraces().picked = 0
	if picker:
		picker.visible = false
	_draw_preview()


## O17: the height the house card may take: the window, less what the house functions stand higher than a row.
func _card_room() -> float:
	var more: float = game_ui.menu_extra() if game_ui else 0.0
	return get_viewport().get_visible_rect().size.y - more - (float(GameUI.cfg.speed.plate) if more > 0.0 else 0.0)   # (it may have to start under the clock)


func _refit_card() -> void:
	if picker == null or not picker.visible or picked_house() == null:
		return
	HouseCard.fit(picker_box, _card_room())
	picker.reset_size()


## Fill the picker for the picked house: one line per function, the present one marked, those
## it cannot take greyed with the reason.
func _fill_picker() -> void:
	var h = picked_house()
	if picker == null:
		return
	if h == null:
		if terraces().picked > 0 and not Terraces.wall(terraces().picked).is_empty():   # K7: a wall's card too
			open_terrace(Terraces.wall(terraces().picked))
			return
		if carrier_open.is_empty():                              # RC5: a carrier's card stays open when the town is worked out again
			picker.visible = false
		return
	terraces().picked = 0                                    # K7
	carrier_open = {}
	for c in picker_box.get_children():
		picker_box.remove_child(c)
		c.queue_free()
	picker_box.custom_minimum_size.x = 0
	popup_at = Vector3(h.c.x, lane_y_at(h.m) + 3.0, h.c.y) if h.has("c") else _g3(h.m, 3.0)
	popup_half = maxf(float(h.get("w", 8.0)), float(h.get("d", 8.0))) * 0.5 + 1.0
	# beside the house, wherever it is on the screen (GameUI moves it)
	picker.set_anchors_preset(Control.PRESET_TOP_LEFT)
	picker.grow_horizontal = Control.GROW_DIRECTION_END
	picker.grow_vertical = Control.GROW_DIRECTION_END
	var cid := house_id(h)                                  # overnight 9: the house card, after Adam's mockup
	if cid != _card_for:
		card_tab = 0
		_card_for = cid
	picker.add_theme_stylebox_override("panel", HouseCardNew.frame_style())
	HouseCardNew.fill(self, h, picker_box, card_tab)
	if live_good_of(str(h.get("use", "home"))) != "" and h.has("pid"):   # RC4: where the catch goes (K3: every live food)
		deliver_row(picker_box, h)
	if h.has("pid") and Trades.cfg.trades.has(str(h.get("use", "home"))):   # mules plan C1: a maker's house can have a mule of its own
		mule_lock_row(picker_box, int(house_town.get(cid, 0)), Carrying.key_house(cid), func(): _fill_picker())
	if h.has("pid"):                                         # O11 step 8: what lies at his door, what is on its way to it
		CarryRows.building(picker_box, self, int(house_town.get(cid, 0)), h.m, -1, cid, true).fit = _refit_card
	HouseCard.fit(picker_box, _card_room())
	picker.visible = true
	picker.reset_size()
	_refit_card.call_deferred()                             # v1.286: once the wrapped lines know their width, fit the height again


## K7: the card of a terrace wall the player built: how long, how deep, what it cost, and a button to pull it down.
func open_terrace(w: Dictionary) -> void:
	if picker == null:
		return
	carrier_open = {}
	picker.add_theme_stylebox_override("panel", GameUI.panel_style(true))
	picker_box.custom_minimum_size.x = 0
	_card_for = ""
	for c in picker_box.get_children():
		picker_box.remove_child(c)
		c.queue_free()
	terraces().picked = w.id
	var C := terraces().card(w)
	var mid := Terraces.at_length(w.line, Terraces.lengths(w.line), float(w.len) * 0.5)
	popup_at = Vector3(mid.x, (w.K + 1) * Terraces.H + 1.0, mid.y)
	popup_half = 4.0
	picker.set_anchors_preset(Control.PRESET_TOP_LEFT)
	picker.grow_horizontal = Control.GROW_DIRECTION_END
	picker.grow_vertical = Control.GROW_DIRECTION_END
	var title := GameUI.style_label(Label.new(), "heading")
	title.text = str(C[0])
	picker_box.add_child(title)
	var body := GameUI.style_label(Label.new(), "text")
	body.name = "TerraceWords"
	body.text = str(C[1]) + ("\n" + str(C[3]) if str(C[3]) != "" else "")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(300, 0)
	picker_box.add_child(body)
	var id: int = w.id
	var crops := HBoxContainer.new()                           # what grows on it: the one that does is lit, another is planted at a click
	picker_box.add_child(crops)
	for kind in Terraces.cfg.crops.order:
		var K := Terraces.crop_of(str(kind))
		var cb := _button(crops, str(K.name), GameUI.wrap_tip(str(K.tip)), func():
			terraces().plant(Terraces.wall(id), str(kind))
			if not Terraces.wall(id).is_empty():
				open_terrace(Terraces.wall(id)))
		cb.name = "TerraceCrop_" + str(K.name)
		GameUI.style_button(cb, str(w.next_crop if Terraces.under_way(w) else w.crop) == str(kind))
		cb.icon = load(str(K.icon))
		cb.expand_icon = true
		cb.add_theme_constant_override("icon_max_width", 24)
		cb.custom_minimum_size = Vector2(100, 0)
		if Terraces.is_crop(str(kind)):                         # O13: a full or half disc on it, or a cross: then it cannot be planted here
			var lv := int(Fertility.of_wall(w, str(kind)).level)
			cb.disabled = lv == Fertility.NONE
			cb.tooltip_text = str(Fertility.cfg.say[["none", "half", "full"][lv]])
			FertilityView.badge(cb, lv)
	var row := HBoxContainer.new()
	picker_box.add_child(row)
	var down := _button(row, TerraceTool.say("down") % int(C[2]), TerraceTool.say("down_tip") if str(C[3]) == "" else str(C[3]), func():
		if terraces().pull_down(Terraces.wall(id)):
			close_picker())
	down.name = "TerraceDown"
	down.disabled = str(C[3]) != ""
	GameUI.style_button(down)
	GameUI.style_button(_button(row, " Close  (Esc) ", "Close this.", close_picker))
	picker.visible = true
	picker.reset_size()
	_draw_preview()


## The pop-up for a placed building (U1): what it is, whom it serves, and a button to delete it.
func _fill_service_popup(s: Dictionary) -> void:
	if picker == null:
		return
	terraces().picked = 0                                    # K7
	carrier_open = {}
	picker.add_theme_stylebox_override("panel", GameUI.panel_style(true))   # overnight 9: the house card has its own frame and width
	picker_box.custom_minimum_size.x = 0
	_card_for = ""
	for c in picker_box.get_children():
		picker_box.remove_child(c)
		c.queue_free()
	Households.ready()
	var sc: Dictionary = Households.cfg.services[s.kind]
	popup_at = Vector3(s.at.x, float(s.get("y", height(s.at.x, s.at.y))) + 2.0, s.at.y)
	popup_half = 2.5
	picker.set_anchors_preset(Control.PRESET_TOP_LEFT)
	picker.grow_horizontal = Control.GROW_DIRECTION_END
	picker.grow_vertical = Control.GROW_DIRECTION_END
	var title := GameUI.style_label(Label.new(), "heading")
	title.text = (sc.name as String).capitalize()
	picker_box.add_child(title)
	var body := GameUI.style_label(Label.new(), "text")
	if not s.has("site"):
		show_town(int(s.get("town", 0)))                       # the top bar shows the town of the thing clicked (F1)
	var n: Array = shown().get("needs", {}).get(str(sc.serves), [0, 0])
	body.text = "Serves: %s" % str(sc.serves)
	if int(n[1]) > 0:                                        # M4: only for a building that meets a need counted this way
		body.text += "\nIn the whole town %d of %d families have %s in reach." % [int(n[0]), int(n[1]), str(sc.serves)]
	if Towns.books.size() > 1 and not Towns.is_well(str(s.kind)):
		body.text += "\nBelongs to %s." % str(Towns.book(int(s.get("town", 0))).name)
	if HarbourSite.is_one(s):                                  # W1: a quay, pier or breakwall still being built: how far it is, and nothing else
		_fill_site_popup(s, body)
		return
	if s.has("site"):                                          # a town being founded (T2)
		var w := Founding.wants(s.site)
		var F: Dictionary = Founding.cfg()
		body.text = "The site of a new town.\nStone: %d of %d brought. Coin: %d of %d brought." % [int(s.site.stone), int(F.stone) + int(s.site.get("level_stone", 0)), int(s.site.coin), int(F.coin)]
		if int(s.site.get("level_stone", 0)) > 0:               # L1
			body.text += "\nThe ground slopes here: levelling the piazza takes %d of that stone." % int(s.site.level_stone)
		var fbk := Towns.book(int(s.site.get("from", 0)))
		if bool(s.site.get("boat", false)):                      # J3
			var onway := Voyages.list.filter(func(v): return (v.site as Vector2).distance_to(s.at) < 0.5)
			body.text += "\nIts goods come by boat from %s." % str(fbk.name)
			for v in onway:
				body.text += "\n%s: %s. %s." % ["Loading" if v.has("loading") else "On its way", Voyages.words(str(v.boat), v.cargo, int(v.settlers)), "It sails when all of it is on the quay" if v.has("loading") else "There " + SeaSpeed.there(Coin.clock, float(v.secs) - float(v.gone))]
			var routed := Routes.list.filter(func(r): return int(r.to) == int(s.get("town", -1)))   # N37
			for r in routed:
				body.text += "\n" + route_lines(r, town_names())
			if onway.is_empty() and routed.is_empty():
				body.text += "\nNo boat is on its way. Load one at a dock of %s, then click this site and send it here." % str(fbk.name)
			body.text += "\nWhen it has everything the well and piazza are built, and the settler families the boats brought move here."
		elif true:
			body.text += "\nEach rent day carriers bring up to %d stone and %d coin from %s along the lanes." % [int(F.stone_per_day), int(F.coin_per_day), str(fbk.name) if str(fbk.name) != "" else "the old town"]
			if not site_connected(s):
				body.text += "\nNO LANE joins this site to that town, so nothing can be carried. Draw one with Roads."
			elif int(w.stone) > 0 and int(fbk.stock.get("stone", 0)) == 0:
				body.text += "\nThat town has no stone to send: it needs quarry families."
			body.text += "\nWhen it has everything the well and piazza are built, and up to %d families with no job move here." % int(F.settlers)
	elif Towns.is_well(str(s.kind)) and bool(GameUI.cfg.house_card.get("well_card", true)):   # issue 17: the town card
		title.visible = false
		body.text = ""
		body.visible = false
		picker.add_theme_stylebox_override("panel", HouseCard.frame_style())
		HouseCard.well(self, int(s.get("town", 0)), picker_box)
	elif Towns.is_well(str(s.kind)):                # each town's own numbers (T2)
		body.text = town_lines(int(s.get("town", 0)))
		body.text += "\n\n" + Towns.level_lines(Towns.book(int(s.get("town", 0))), town_counts(int(s.get("town", 0))), town_kinds(int(s.get("town", 0))))
	if s.kind == "pier":                                       # H1
		var hb := harbour_of(s)
		var docks := 0
		for o in hb.things:
			docks += 1 if str(o.kind) == "dock" else 0
		body.text = "A pier%s, %.1f m long, %s. Fishing families near it land their whole catch here, as at a dock.\nIts harbour: %.0f m of deck in all (%s%d pier%s joined together).%s" % [
			(" of " + str(Towns.book(int(s.get("town", 0))).name)) if str(Towns.book(int(s.get("town", 0))).name) != "" else "", Piers.length(int(s.get("n", 1))),
			"built out from the shore" if str(s.get("from", "shore")) == "shore" else "built out from a dock or pier",
			float(hb.metres), "the dock and " if docks > 0 else "", int(hb.piers), "" if int(hb.piers) == 1 else "s",
			("\nIt cost %s; deleting it gives %s back." % [Piers.price(s.paid), Piers.price(Piers.back(s.paid, float(Coin.cfg.refund_share)))]) if s.has("paid") else ""]
	if s.kind == "pier" and berths_on and land == "island":   # H2
		docks_by_town()
		body.text += "\n" + berth_words(int(s.get("town", 0)))
	if str(s.kind) == "quay" and s.has("poly"):                # Q3
		body.text = "A stone quay, %.0f m along the water, %.0f m² of paving. %s%s" % [Quay.length(s.pts), float(s.area), moorings().room_words(quays().hosts(s)),
			("\nIt cost %s; deleting it gives %s back." % [Piers.price(s.paid), Piers.price(Quay.back(s.paid, float(Coin.cfg.refund_share)))]) if s.has("paid") else ""]
	if (s.kind == "dock" or (s.kind in ["pier", "quay"] and _dock_of(int(s.get("town", 0))) == s)) and not s.has("site"):   # J4; H2: a town's first pier is its dock
		Routes.ready()
		body.text = "The %s of %s: its boats, its routes to your other towns, and boats to found a new town." % [str(s.kind), str(Towns.book(int(s.get("town", 0))).name) if str(Towns.book(int(s.get("town", 0))).name) != "" else "this town"]
		if berths_on and land == "island":                       # H2
			docks_by_town()
			body.text += "\n" + berth_words(int(s.get("town", 0)))
	if str(s.kind) == "breakwall" and s.has("pts"):            # G5
		for e in breakwalls().all():
			if e[0] == s:
				body.text += "\n" + breakwalls().words(e[1])
	if str(s.kind) == "quay" and s.has("poly") and not quays().joined(s):   # D3
		body.text += "\n" + str(Quay.cfg.words.no_way)
	if s.has("outpost"):                           # J5
		var oo: Dictionary = s.outpost
		var ob := Towns.book(int(oo.home))
		var oab := outpost_ends(s)
		var owhy := Outposts.cannot(oo, outpost_metres(s), jobless_homes(int(oo.home)).size(), int(ob.purse))
		body.text = "%s of %s. Nobody lives here.\nEach morning a %s ferries %d worker famil%s out from the town's dock;\neach evening it brings them home with the day's %s (%d each), into %s's stock.\nThe boat costs %d coin a day.\n%s%s" % [
			str(Outposts.cfg.kinds[oo.kind].name).capitalize(), str(ob.name), str(Outposts.cfg.boats[oo.boat].name), int(oo.workers), "y" if int(oo.workers) == 1 else "ies",
			str(Outposts.cfg.kinds[oo.kind].good), int(Outposts.cfg.kinds[oo.kind].per_worker), str(ob.name), int(Outposts.cfg.boats[oo.boat].upkeep), Outposts.words(oo), "" if owhy == "" else "\nToday: " + owhy]
	if s.has("pools"):                            # O14
		body.text = ""
		_picture_lines(salts().card(s), "SaltLine", SaltTool.say("card_tip"))
	if s.kind == "trade_post":                    # J6
		body.text = "Trade with ships from beyond the islands. Coin and goods go to %s only.\n%s" % [str(Towns.book(int(s.get("town", 0))).name) if str(Towns.book(int(s.get("town", 0))).name) != "" else "this town", TradePost.lines(Towns.book(int(s.get("town", 0))))]
	var living: bool = not CarryNow.town(int(s.get("town", 0))).is_empty() and not s.has("site")   # O11 step 8: what lies here and what is coming is in the live lines below, not the day's plan in words
	if living and Trades.sells(str(s.kind)):
		body.text = seller_line(s)
	elif s.kind == "fish_stall":
		body.text += fish_lines()
	elif Trades.cfg.stalls.has(s.kind) and Trades.cfg.goods[Trades.cfg.stalls[s.kind].good].has("maker"):   # the other foods' stalls (G1)
		body.text += "\n" + good_lines(str(Trades.cfg.stalls[s.kind].good))
	if s.kind == "wood_store" and not living and wood_lines() != "":
		body.text += "\n" + wood_lines()
	if Origins.on and s.has("stone"):                          # M1
		body.text += ("\n" if body.text != "" else "") + "Built of %s." % Origins.name_of(str(s.stone))
	if str(s.kind) == "lime_kiln":                # M4
		var kb := Towns.book(owner_town(s.at))
		var kl: Dictionary = kb.get("kiln_last", {})
		body.text += "\nThe town holds %d lime. %s its kilns made %d lime from %d stone and %d wood." % [int(kb.stock.get("lime", 0)), _which_day(kb, kl), int(kl.get("made", 0)), int(kl.get("stone", 0)), int(kl.get("wood", 0))]
		if str(kl.get("why", "")).contains("it stops at"):        # N16: a game saved before this was mended still has the old words, with a limit in them
			kl["why"] = "the town held enough lime"
		if str(kl.get("why", "")) != "":
			body.text += "\n%d kiln%s stood idle: %s." % [int(kl.idle), "" if int(kl.idle) == 1 else "s", str(kl.why)]
		if not Lime.on:
			body.text += "\nLime is switched off in Test tools: the kiln does nothing."
	if str(s.kind) == "boatyard":                 # S3
		var ytid := int(s.get("town", 0))
		var yb := boat_book(ytid)
		var wrights := boatwrights(ytid).size()
		body.text = "Builds boats for %s.\nThe town's boats: %s." % [str(yb.name), Boatyard.words(yb, boats_used(ytid))]
		body.text += "\nEach fishing family needs a gozzo; each sea route, outpost camp and founding voyage needs a boat of its kind."
		if s.has("site"):
			body.text += "\nStill being built."
		elif wrights < town_boatyards(ytid).size():
			body.text += "\nNO BOATWRIGHT: every family has a job, so nothing is built. Set a house's function back to Home, or let a new family come."
		else:
			body.text += "\nBoatwright: a family from a plain home."
		var oq: Array = Boatyard.orders(yb)
		if oq.is_empty():
			body.text += "\nNothing on order."
		else:
			var ol := PackedStringArray()
			for od in oq:
				ol.append("%s (%d day%s of work left%s)" % [str(Boatyard.cfg.build[od.kind].name), int(od.left), "" if int(od.left) == 1 else "s", ", waits for its wood" if int(od.get("wood", 0)) > 0 else ""])
			body.text += "\nOn order: %s." % ", ".join(ol)
		if not Boatyard.on:
			body.text += "\nBoats free is on (Test tools): nobody needs a boat to work. The yard still builds what you order."
		if not s.has("site"):                                   # v1.279: why a boat cannot be ordered, in plain sight
			var ywhys := []
			for bk3 in Boatyard.cfg.build:
				var yw := Boatyard.cannot_order(yb, str(bk3), town_boatyards(ytid).size())
				if yw != "" and not ywhys.has(yw):
					ywhys.append(yw)
			if not ywhys.is_empty():
				body.text += "\nCANNOT ORDER: " + " ".join(ywhys)
	if str(s.kind) == "salting_house" and not s.has("site"):   # O7: last night in a few lines, each with its picture
		body.text = "" if Works.on else "Mills and works are switched off in Test tools: it does nothing."
		_salting_lines(s)
	elif Works.is_works(str(s.kind)):             # S1
		var wb := Towns.book(owner_town(s.at))
		var W: Dictionary = Works.cfg.works[str(s.kind)]
		var wl: Dictionary = wb.get("works_last", {}).get(str(s.kind), {})
		var have: Array = []
		for g in (W.takes.keys() + W.makes.keys()):
			have.append("%d %s" % [int(wb.stock.get(g, 0)), str(g).replace("_", " ")])
		body.text += "\nThe town holds %s. %s its %ss made %s from %s." % [" and ".join(have), _which_day(wb, wl), str(W.name),
			_goods_words(wl.get("made", {})) if not (wl.get("made", {}) as Dictionary).is_empty() else "nothing", _goods_words(wl.get("used", {})) if not (wl.get("used", {}) as Dictionary).is_empty() else "nothing"]
		if str(wl.get("why", "")) != "":
			body.text += "\n%d stood idle: %s." % [int(wl.idle), str(wl.why)]
		if W.takes.has("grain") and int(wb.stock.get("grain", 0)) < int(W.takes.grain):
			body.text += "\nGrain comes by the trading ship: build a trade post at the dock and ask for grain there."
		if not Works.on:
			body.text += "\nMills and works are switched off in Test tools: it does nothing."
	if str(s.kind) == "pottery_stall":            # M3
		var tc := town_clay(owner_town(s.at))
		if not tc.is_empty():
			body.text += "\nIts pots are made of clay from the %s." % str(tc.name).to_lower()
	if str(s.kind) == Cisterns.KIND:                           # W2: who draws from it, and how many more it can take
		body.text = cistern_lines(s)
	if Carrying.is_stable(str(s.kind)):                        # C1; M1: each kind of stable has its own number of mules
		var sm := Carrying.stable_mules(str(s.kind))
		body.text = "%s here. %s goods to the stores, stalls and building sites of %s before any porter has to." % ["1 mule lives" if sm == 1 else "%d mules live" % sm, "It carries" if sm == 1 else "They carry", str(Towns.book(int(s.get("town", 0))).name)]
		body.text += "\n" + mule_lock_lines(int(s.get("town", 0)))
	if s.kind == "cart_shed":                                  # C2
		body.text = "%d cart is kept here. It carries the most of all, before any mule or porter, but only along lanes with no steps: a lane steeper than %d cm a metre is built as steps. A cart road (the Cart road tool) never has steps, and steps can be made into a ramp for it (Logistics)." % [int(Carrying.cfg.carts_per_shed), roundi(float(Carrying.cfg.cart_grade) * 100.0)]
	var store_links := []
	var store_mine := {}
	if Trades.cfg.get("stores", {}).has(s.kind):                # a store house (A2): what it holds and which stalls it supplies
		body.text = "Tick the stalls it supplies."
		var mine := {}
		for st in trade.get("stores", []):
			if int(st.service) == services.find(s):
				mine = st
		if not mine.is_empty():
			store_links = mine.links
			store_mine = mine
		if store_links.is_empty():
			body.text += "\nNo stall is within its reach."
	if str(s.kind) in ["dock", "pier", "breakwall"] and not s.has("site"):   # W1
		var cq: Vector2 = s.at
		if str(s.kind) != "breakwall":
			var CL := Piers.line_of(s, dock_length() - Piers.head())
			cq = (CL.at as Vector2) + (CL.dir as Vector2) * (float(CL.len) + float(harbour_cfg().berths.off))
		body.text += "\n" + Calm.words(calm_at(cq))
	var trips := track_trip_words(s.at, str(sc.name))
	if not trips.is_empty():                                   # live goods L1: how quick each trip of the tracked good is, in words
		body.text += "\n" + "\n".join(trips)
	if str(s.kind) == "salting_house" and body.text.strip_edges() == "":   # O7: its rows say it all; no empty line below them
		body.visible = false
	if s.has("site") == false and body.text.strip_edges() == "":
		body.visible = false
	picker_box.add_child(body)
	_carry_rows(s)
	for l in store_links:                                      # one switch per stall in reach
		var sv: Dictionary = services[trade.stalls[l.stall].service]
		var lb := GameUI.style_button(_button(picker_box, "", "Press to switch this stall's supply from this store on or off.", func():
			var off: Array = s.get("off", [])
			if off.has(sv.at):
				off.erase(sv.at)
			else:
				off.append(sv.at)
			s["off"] = off
			_save_services()
			refresh(false)
			live_replan(int(s.get("town", 0)))                   # RC4: at once
			_fill_service_popup(s)), bool(l.on))
		lb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		lb.text = " %s  %s, %d m by lane%s " % ["»" if l.on else " ", str(Households.cfg.services[sv.kind].name).capitalize(), int(round(float(l.effort))), store_link_words(store_mine, l)]
		lb.name = "Supply_%d" % int(l.stall)
	if s.has("site") and bool(s.site.get("boat", false)) and not boat_load.is_empty():   # J3: another boat for this site
		var sb := GameUI.style_button(_button(picker_box, " Send the loaded %s here " % str(Voyages.cfg.boats[boat_load.boat].name), "The boat waiting at the dock sails to this site.", func():
			var swhy := send_boat(s.at)
			if swhy != "" and game_ui:
				game_ui.toast(swhy)
			_fill_service_popup(s)))
		sb.name = "SendBoat"
	var is_dock: bool = (s.kind == "dock" or (s.kind in ["pier", "quay"] and _dock_of(int(s.get("town", 0))) == s)) and not s.has("site")
	if is_dock:                                                # K3: one panel, three pages
		var tabs := HBoxContainer.new()
		picker_box.add_child(tabs)
		for tb in [["boats", " Boats "], ["routes", " Routes "], ["found", " New town "]]:
			GameUI.style_button(_button(tabs, str(tb[1]), "Show this page of the dock's panel.", func():
				dock_tab = str(tb[0])
				_fill_service_popup(s)), dock_tab == str(tb[0])).name = "DockTab_" + str(tb[0])
	if is_dock and dock_tab == "boats":
		Routes.ready()
		Voyages.ready()
		Outposts.ready()
		var bl := GameUI.style_label(Label.new(), "text")
		bl.text = town_boat_lines(int(s.get("town", 0)))
		bl.name = "DockBoats"
		picker_box.add_child(bl)
		var etid := int(s.get("town", 0))
		for t in Chart.trips:                                      # X3: boats away exploring, and more to send
			if int(t.from) == etid:
				var el := GameUI.style_label(Label.new(), "quiet")
				el.text = "A %s is on its way home: %s." % [str(t.boat), SeaSpeed.there(Coin.clock, Chart.whole(t) - float(t.gone))] if t.has("home") else "A %s is away charting %s: %s." % [str(t.boat), str(Island.isles[Island.index_of(str(t.isle))].cfg.get("name", t.isle)), ("there " + SeaSpeed.there(Coin.clock, float(t.secs) - float(t.gone))) if float(t.gone) < float(t.secs) else ("home " + SeaSpeed.there(Coin.clock, Chart.whole(t) - float(t.gone)))]
				picker_box.add_child(el)
		for isle in uncharted():
			var ename := str(Island.isles[Island.index_of(isle)].cfg.get("name", isle))
			var eboat := "gozzo"
			for k in Chart.cfg.boats:
				if not Boatyard.on or int(boat_book(etid).get("boats", {}).get(k, 0)) > 0:
					eboat = str(k)
					break
			var ewhy := Chart.cannot(isle, eboat, -1 if not Boatyard.on else int(boat_book(etid).get("boats", {}).get(eboat, 0)), int(Towns.book(etid).purse), true)
			var eb := GameUI.style_button(_button(picker_box, " Explore %s: send a %s (%d coin) " % [ename, eboat, int(Chart.cfg.provisions)], "X3: the boat sails to %s and back. Until a boat gets there the island is an old chart: nothing marked, no well or camp can be placed. The town has one %s fewer while it is away." % [ename, eboat] + ("" if ewhy == "" else " Cannot: " + ewhy), func():
				var w := explore(etid, isle, eboat)
				if w != "" and game_ui:
					game_ui.toast(w)
				refresh(false)
				_fill_service_popup(s)))
			eb.name = "Explore_" + isle
			eb.alignment = HORIZONTAL_ALIGNMENT_LEFT
			eb.disabled = ewhy != ""
			picker_box.add_child(FertilityView.grows_row(Island.index_of(isle)))      # O13: what would grow there
	if is_dock and dock_tab == "found":
		if bool(Founding.cfg().on) and bool(Towns.book(int(s.get("town", 0))).founded):
			_boat_panel(s)                                        # J3: found a town by boat
		else:
			var fl := GameUI.style_label(Label.new(), "quiet")
			fl.text = "Founding towns is switched off." if not bool(Founding.cfg().on) else "This town is not yet founded itself."
			picker_box.add_child(fl)
	if s.has("outpost"):                           # J5: the boat and the workers
		var o2: Dictionary = s.outpost
		var B2: Dictionary = Outposts.cfg.boats[o2.boat]
		var kb := GameUI.style_button(_button(picker_box, " Boat: %s (ferries %d families, brings home %d) " % [str(B2.name), int(B2.crew), RealCarry.hold_for(int(B2.hold), str(Outposts.cfg.kinds[o2.kind].good))], "Press for the next kind of boat.", func():
			Outposts.next_boat(o2)
			_outpost_ab.clear()
			_save_services()
			_fill_service_popup(s)))
		kb.name = "OutpostBoat"
		kb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var wrow := HBoxContainer.new()
		picker_box.add_child(wrow)
		for by in [-1, 1]:
			GameUI.style_button(_button(wrow, " − " if by < 0 else " + ", "Fewer workers." if by < 0 else "More workers.", func():
				Outposts.change_workers(o2, by)
				_save_services()
				_fill_service_popup(s))).name = "OutpostWorkers%s" % ("Less" if by < 0 else "More")
		var wl := GameUI.style_label(Label.new(), "text")
		wl.text = " Worker families: %d" % int(o2.workers)
		wrow.add_child(wl)
	if str(s.kind) == "boatyard" and not s.has("site"):   # S3: order a boat (v1.279: with Boats free on too)
		var ytid2 := int(s.get("town", 0))
		for bkind in Boatyard.cfg.build:
			var BB: Dictionary = Boatyard.cfg.build[bkind]
			var ywhy := Boatyard.cannot_order(boat_book(ytid2), str(bkind), town_boatyards(ytid2).size())
			var ob := GameUI.style_button(_button(picker_box, " Build a %s: %d wood, %d coin, %d days " % [str(BB.name), int(BB.wood), int(BB.coin), int(BB.days)], "Paid now from the town's stock and purse. " + ("" if ywhy == "" else "Cannot: " + ywhy), func():
				var said_o := order_boat(ytid2, str(bkind))
				if said_o != "" and game_ui:
					game_ui.toast(said_o)
				refresh(false)
				_fill_service_popup(s)))
			ob.alignment = HORIZONTAL_ALIGNMENT_LEFT
			ob.disabled = ywhy != ""
			ob.name = "BuildBoat_" + str(bkind)
	if s.kind == "dockhouse":                                  # raise it a level (B1)
		var lv := int(s.get("level", 1))
		var LV: Array = harbour_cfg().dockhouse.levels
		var said := GameUI.style_label(Label.new(), "text")
		said.text = "Level %d of %d." % [lv, LV.size()]
		if Haul.docks_on:                                          # X1: what the level does
			var men := Haul.dock_men(Haul.crane(lv))
			said.text += " %s of its own %s up to %d units a day between the quay and the town%s." % ["One worker" if men == 1 else "%d workers" % men, "carries" if men == 1 else "carry", Haul.crane(lv), "" if _dock_of(int(s.get("town", 0))) != null else " (once the town has a dock)"]
		picker_box.add_child(said)
		if lv < LV.size():
			var c := int(LV[lv].coin)
			var st := int(LV[lv].stone)
			var can := (Coin.purse >= c and int(Trades.stock.get("stone", 0)) >= st)
			var ub := GameUI.style_button(_button(picker_box, " Raise to level %d (%d coin + %d stone) " % [lv + 1, c, st], "A bigger dockhouse with more cranes: at level %d its own workers carry %d units a day." % [lv + 1, Haul.crane(lv + 1)] if Haul.docks_on else "A bigger dockhouse with more cranes. Only the look changes (Docks matter is off).", func():
				raise_dockhouse(s)
				_fill_service_popup(s)))
			ub.name = "RaiseLevel"
			ub.disabled = not can
	if s.kind == "boatyard" and not s.has("site"):             # the free upgrade to the level 2 look (Z3)
		var bsaid := GameUI.style_label(Label.new(), "text")
		bsaid.text = "Level %d look." % (2 if int(s.get("level", 1)) >= 2 else 1)
		picker_box.add_child(bsaid)
		if int(s.get("level", 1)) < 2:
			var bb := GameUI.style_button(_button(picker_box, " Upgrade to level 2 (free) ", "A bigger workshop with a half-built tartana. Free, looks only (boats are built as before), and it cannot be undone.", func():
				raise_boatyard(s)
				_fill_service_popup(s)))
			bb.name = "RaiseBoatyard"
	if s.kind == "lighthouse":                                 # the free upgrade to 19.4 m
		var lsaid := GameUI.style_label(Label.new(), "text")
		lsaid.text = "%s m tall." % ("19.4" if int(s.get("level", 1)) >= 2 else "12")
		picker_box.add_child(lsaid)
		if int(s.get("level", 1)) < 2:
			var lb := GameUI.style_button(_button(picker_box, " Upgrade to 19.4 m (free) ", "Raise the tower to its full height. Free, and it cannot be lowered again.", func():
				raise_lighthouse(s)
				_fill_service_popup(s)))
			lb.name = "RaiseLighthouse"
	if is_dock and dock_tab == "routes" and not bool(Routes.cfg.on):
		var offl := GameUI.style_label(Label.new(), "quiet")
		offl.text = "Boat routes are switched off (Test tools)."
		picker_box.add_child(offl)
	if is_dock and dock_tab == "routes" and bool(Routes.cfg.on):   # J4, K3: this town's boat routes
		_routes_ui(picker_box, s)
	if str(s.kind) == "trade_post" and not s.has("site"):   # J6: what to export, what to import
		var pbk := Towns.book(int(s.get("town", 0)))
		var post := TradePost.of(pbk)
		for g in TradePost.cfg.goods:
			var G: Dictionary = TradePost.cfg.goods[g]
			if G.has("sell"):
				var on: bool = post.export.has(g)
				var have := int(pbk.stock.get(g, 0)) if TradePost.stored(g) else int(post.waiting.get(g, 0))
				var eb := GameUI.style_button(_button(picker_box, " %s Export %s: %s coin each%s " % ["✓" if on else "  ", str(G.name), TradePost.price_words(float(G.sell)), (" (keeps %d in stock)" % int(TradePost.cfg.keep.get(g, 0))) if TradePost.stored(g) else ""], "Click to switch exporting of this good on or off. Day goods (fish, wine and the like) are what was left unsold each day; stored goods are sold down to what the town keeps.", func():
					TradePost.toggle_export(post, g)
					_fill_service_popup(s)), on)
				eb.alignment = HORIZONTAL_ALIGNMENT_LEFT
				eb.name = "Export_" + str(g)
		for g in TradePost.cfg.import_order:
			var G2: Dictionary = TradePost.cfg.goods[g]
			var row := HBoxContainer.new()
			picker_box.add_child(row)
			var il := GameUI.style_label(Label.new(), "text")
			il.text = " Import %s: %d a call, %d coin each  " % [str(G2.name), int(post.import.get(g, 0)), int(G2.buy)]
			il.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(il)
			var less := _button(row, " less ", "Ask for %d fewer each call." % int(TradePost.cfg.import_step), func():
				TradePost.change_import(post, g, -1)
				_fill_service_popup(s))
			less.name = "ImportLess_" + str(g)
			var more := _button(row, " more ", "Ask for %d more each call (at most %d). The ship brings them while the town's purse lasts." % [int(TradePost.cfg.import_step), int(TradePost.cfg.import_most)], func():
				TradePost.change_import(post, g, 1)
				_fill_service_popup(s))
			more.name = "ImportMore_" + str(g)
	if Towns.is_well(str(s.kind)) and not s.has("site"):   # G8: spend a development point
		var tb := Towns.book(int(s.get("town", 0)))
		for pk in Towns.cfg.perks.list:
			var held: bool = (tb.get("perks", []) as Array).has(pk.id)
			if not held and int(tb.get("points", 0)) < 1:
				continue
			var short_perk: bool = picker_box.find_child("WellCard", true, false) != null   # issue 17: on the town card, the name only; the rest in the tooltip
			var pb := GameUI.style_button(_button(picker_box, (" %s %s " % ["✓" if held else "Take", str(pk.name)]) if short_perk else (" %s %s: %s " % ["✓" if held else "Take", str(pk.name), str(pk.text)]), ("%s: %s\n" % [str(pk.name), str(pk.text)] if short_perk else "") + "A perk costs one development point. A town earns a point with each new level.", func():
				take_perk(int(s.get("town", 0)), str(pk.id))
				_fill_service_popup(s)), held)
			pb.alignment = HORIZONTAL_ALIGNMENT_LEFT
			pb.disabled = held
			pb.name = "Perk_" + str(pk.id)
	if Towns.is_well(str(s.kind)) and not s.has("site") and not ready_houses(int(s.get("town", 0))).is_empty():   # M6
		var rn := ready_houses(int(s.get("town", 0))).size()
		var ab := GameUI.style_button(_button(picker_box, " Upgrade every ready house (%d) " % rn, "Approve every house in this town that is ready to move up. Each family's bigger home is paid from the town's stock; houses the town cannot pay for stay ready.", func():
			var tid2 := int(s.get("town", 0))
			var done := approve_all_upgrades(tid2)
			if game_ui:
				game_ui.toast("%d house%s moved up.%s" % [done, "" if done == 1 else "s", (" " + str(upgrade_short[tid2])) if upgrade_short.has(tid2) else ""])
			_fill_service_popup(s)), true)
		ab.name = "UpgradeAll"
	if not piazza_model(s).is_empty():                        # P1: a fixed model: no raise, lower or enlarge
		body.text = (body.text + "\n" + str(piazza_model(s).card)).strip_edges()
		body.visible = true
	if hill and Towns.is_well(str(s.kind)) and s.has("pad_y") and not s.has("site") and piazza_model(s).is_empty():   # L1: the piazza's height is the player's to choose
		var lh := level_heights(s.at)
		var lsp := Levelling.spread(lh)
		body.text += "\nThe piazza is levelled at %.1f m (the ground under it runs from %.1f to %.1f m)." % [float(s.pad_y), float(lsp.lo), float(lsp.hi)]
		body.text = body.text.strip_edges()
		body.visible = true
		for up in [true, false]:
			var ny := Levelling.clamp_y(lh, float(s.pad_y) + (1.0 if up else -1.0) * float(Levelling.cfg.nudge))
			var more := maxi(0, Levelling.cost(lh, ny) - Levelling.cost(lh, float(s.pad_y)))
			var nb2 := GameUI.style_button(_button(picker_box, " %s the piazza %.1f m (%s) " % ["Raise" if up else "Lower", float(Levelling.cfg.nudge), ("%d stone" % more) if more > 0 else "no stone"], "The piazza is rebuilt at the new height; the retaining wall and steps follow. More levelling takes more stone from the town's stock; less gives none back.", func():
				var nwhy := nudge_piazza(s, up)
				if nwhy != "" and game_ui:
					game_ui.toast(nwhy)
				_fill_service_popup(s)))
			nb2.name = "PiazzaUp" if up else "PiazzaDown"
	if Market.on and Towns.is_piazzetta(str(s.kind)) and not s.has("site"):   # B2: a piazzetta is a market of its own, with its own list
		var zp := VBoxContainer.new()
		zp.name = "MarketPart"
		zp.add_theme_constant_override("separation", 6)
		picker_box.add_child(zp)
		HouseCard.market(self, int(s.get("town", 0)), zp, func():
			refresh(false)
			_fill_service_popup(s), Towns._rkey(s.at))
	if Towns.is_well(str(s.kind)) and not s.has("site") and piazza_model(s).is_empty():   # L2: a bigger piazza
		var nxs := Towns.next_size(Towns.radius_at(s.at))
		if not nxs.is_empty():
			var gb := GameUI.style_button(_button(picker_box, " Enlarge the piazza to %d m² (%d stone, %d coin) " % [Towns.area_of(float(nxs.r)), int(nxs.stone), int(nxs.coin)], "The piazza grows by one size. It can only grow over open ground and plots with no house yet, so enlarge it before houses ring it. The higher town levels ask for a bigger piazza. On a slope the extra levelling takes more stone.", func():
				var gwhy := enlarge_piazza(s)
				if gwhy != "" and game_ui:
					game_ui.toast(gwhy)
				_fill_service_popup(s)))
			gb.name = "PiazzaGrow"
	if Trades.cfg.get("stores", {}).has(str(s.kind)) or str(s.kind) in ["cart_shed", "mule_stable", "small_mule_stable"]:   # v1.191: a busy store's "Brought by ..." line is long: wrap it, or the card runs off the screen (v1.195: the stable's and shed's carrying lines too)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size.x = 560
	if str(s.kind) == "lime_kiln" and Lime.on and Limits.on:   # N16: the town's limit on lime, the same setting as on the Production screen
		_lime_limit(picker_box, s)
	if lockable(str(s.kind)) and not s.has("site"):   # mules plan C1: lock a mule to this building
		mule_lock_row(picker_box, int(s.get("town", 0)), Carrying.key_service(s.at), func(): _fill_service_popup(s))
	GameUI.style_button(_button(picker_box, " Delete (%s back) " % _back_words(s), "This building goes for good; part of its cost comes back.", func():
		ask_remove(s.at, s, close_picker))).name = "DeleteThis"
	GameUI.style_button(_button(picker_box, " Close  (Esc) ", "Close this.", close_picker))
	if picker_box.find_child("WellCard", true, false) != null:   # issue 17: the town card's needs list scrolls so it all fits
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size.x = 40
		for group in [["Perk_", 2], ["Piazza", 2]]:              # perks two to a row; raise and lower side by side
			var bs := picker_box.get_children().filter(func(c): return c is Button and str(c.name).begins_with(str(group[0])) and str(c.name) != "PiazzaGrow")
			if bs.size() < 2:
				continue
			var grid := GridContainer.new()
			grid.columns = int(group[1])
			grid.name = str(group[0]) + "Grid"
			picker_box.add_child(grid)
			picker_box.move_child(grid, (bs[0] as Node).get_index())
			for bt in bs:
				picker_box.remove_child(bt)
				grid.add_child(bt)
				(bt as Button).clip_text = true
				(bt as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
				(bt as Button).custom_minimum_size.x = (float(GameUI.cfg.house_card.width) - 8.0) * 0.5
				(bt as Button).tooltip_text = (bt as Button).text.strip_edges() + "\n" + (bt as Button).tooltip_text

		var last := picker_box.get_children().filter(func(c): return c is Button)   # Delete and Close side by side
		if last.size() >= 2 and (last[-1] as Button).text.contains("Close") and (last[-2] as Button).text.contains(" Delete ("):
			var row := HBoxContainer.new()
			picker_box.add_child(row)
			for bt in [last[-2], last[-1]]:
				picker_box.remove_child(bt)
				row.add_child(bt)
				(bt as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var wc: Node = picker_box.find_child("WellCard", true, false)   # the Piazza and perks tab: the levelling, the piazza's buttons, the perks
		var part := VBoxContainer.new()
		part.name = "PiazzaPart"
		part.add_theme_constant_override("separation", 8)
		for c in picker_box.get_children():
			if c == body and body.visible or str(c.name) in ["PiazzaGrid", "PiazzaUp", "PiazzaDown", "PiazzaGrow", "Perk_Grid"] or str(c.name).begins_with("Perk_"):
				if str(c.name) in ["Perk_Grid"] or str(c.name).begins_with("Perk_"):
					if part.find_child("PerksHead", false, false) == null:
						HouseCard._label(part, str(GameUI.cfg.house_card.well_words.get("perks_head", "Perks")), "heading").name = "PerksHead"
				picker_box.remove_child(c)
				part.add_child(c)
		var parts := [wc.get_node("TownPart")]                     # the tabs, in the order of well_words.tabs; a part that is not there has null
		parts.append(part if part.get_child_count() > 0 else null)
		var mpart: VBoxContainer = null
		if Market.on and not s.has("site"):            # A1: the Market tab: the most each good may sell in a day
			mpart = VBoxContainer.new()
			mpart.name = "MarketPart"
			mpart.add_theme_constant_override("separation", 6)
			HouseCard.market(self, int(s.get("town", 0)), mpart, func():
				refresh(false)                                      # the town's day is worked out again with the new cap
				_fill_service_popup(s))
			wc.add_child(mpart)
		parts.append(mpart)
		var bpart: VBoxContainer = null
		if not s.has("site") and bool(Routes.cfg.on) and Routes.beach_rule() and _dock_of(int(s.get("town", 0))) == null and Towns.ids().size() > 1:   # A3: a town with no dock sends by gozzo from its beach
			bpart = VBoxContainer.new()
			bpart.name = "BoatsPart"
			bpart.add_theme_constant_override("separation", 6)
			_routes_ui(bpart, s)
			wc.add_child(bpart)
		parts.append(bpart)
		if parts[well_tab if well_tab < parts.size() else 0] == null:
			well_tab = 0
		if part.get_child_count() > 0 or mpart != null or bpart != null:
			if part.get_child_count() > 0:
				wc.add_child(part)
			var tabs := HBoxContainer.new()
			tabs.name = "Tabs"
			wc.add_child(tabs)
			wc.move_child(tabs, wc.get_node("TownPart").get_index())
			var names: Array = GameUI.cfg.house_card.well_words.get("tabs", ["TOWN", "PIAZZA AND PERKS"])
			for i in names.size():
				if i >= parts.size() or parts[i] == null:
					continue
				var tb := _button(tabs, " %s " % str(names[i]), "", func():
					well_tab = i
					_fill_service_popup(s))
				tb.name = "Tab%d" % i
				tb.flat = true
				tb.add_theme_font_size_override("font_size", 13)
				tb.add_theme_color_override("font_color", GameUI.col("heading") if i == well_tab else GameUI.col("quiet"))
				if i == well_tab:
					var u := StyleBoxFlat.new()
					u.bg_color = Color(0, 0, 0, 0)
					u.border_color = HouseCard.colour("frame")
					u.border_width_bottom = 2
					u.content_margin_left = 8
					u.content_margin_right = 8
					for st in ["normal", "hover", "pressed"]:
						tb.add_theme_stylebox_override(st, u)
			for i in parts.size():
				if parts[i] != null:
					(parts[i] as Control).visible = well_tab == i
		HouseCard.fit(picker_box, _card_room())
	picker.visible = true


## N16: "The kilns stop at - 20 + lime", on the kiln's own card.
func _lime_limit(parent: Control, s: Dictionary) -> void:
	var b := Towns.book(owner_town(s.at))
	var row := HBoxContainer.new()
	row.name = "LimeLimit"
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var W: Dictionary = Lime.cfg.words
	GameUI.style_label(_label_in(row, str(W.stop)), "text")
	for by in [-1, 1]:
		if by > 0:
			var v := GameUI.style_label(_label_in(row, Limits.limit_words(b, "lime")), "heading")
			v.name = "LimitValue"
			v.custom_minimum_size.x = 44
			v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var bt := GameUI.style_button(_button(row, " − " if by < 0 else " + ", str(W.less if by < 0 else W.more) % [int(Limits.cfg.step), str(b.name)], func():
			Limits.change_limit(b, "lime", by)
			refresh(false)                                         # the town's day is worked out again with the new setting
			_fill_service_popup(s)))
		bt.name = "LimeLess" if by < 0 else "LimeMore"
	GameUI.style_label(_label_in(row, str(W.lime)), "text")


func _label_in(parent: Control, words: String) -> Label:
	var l := Label.new()
	l.text = words
	parent.add_child(l)
	return l


## O11 step 8: the live lines on a building's card: what lies there, what is coming, what waits and why; for a stable or a cart shed the town's carriers.
func _carry_rows(s: Dictionary) -> void:
	var tid := int(s.site.get("from", s.get("town", 0))) if s.has("site") and Founding.is_site(s) else int(s.get("town", 0))
	var r: CarryRows
	if Carrying.is_stable(str(s.kind)) or str(s.kind) == "cart_shed":
		r = CarryRows.carriers(picker_box, self, tid)
	else:
		var at: Vector2 = haul_spot(tid) if str(s.kind) in ["dock", "pier", "quay", "dockhouse"] and not s.has("site") and _dock_of(tid) == s else s.at
		r = CarryRows.building(picker_box, self, tid, at, services.find(s), "", false, GoodsLive.key_of(str((Trades.cfg.stalls.get(str(s.kind)) as Dictionary).good)) if Trades.cfg.stalls.get(str(s.kind)) is Dictionary and not s.has("site") else "")
	r.fit = func(): picker.reset_size()


## A stall's card: only what nobody could guess: it has no seller.
func seller_line(s: Dictionary) -> String:
	var i := services.find(s)
	for st in trade.get("stalls", []):
		if int(st.service) == i:
			return "" if bool(st.get("staffed", false)) else "NO SELLER: it needs a plain home in reach."
	return ""


## W1: the card of a quay, pier or breakwall still being built.
func _fill_site_popup(s: Dictionary, body: Label) -> void:
	var b := Towns.book(int(s.get("town", 0)))
	body.text = HarbourSite.card(s.site, str(Households.cfg.services[s.kind].name), str(b.name) if str(b.name) != "" else "the town")
	picker_box.add_child(body)
	_carry_rows(s)
	GameUI.style_button(_button(picker_box, " Delete (%s back) " % _back_words(s), "Gives it up; part of what was put in so far comes back.", func():
		ask_remove(s.at, s, close_picker))).name = "DeleteThis"
	GameUI.style_button(_button(picker_box, " Close  (Esc) ", "Close this.", close_picker))
	picker.visible = true


## J4, K3: a town's boat routes and the "new route" picker, built into `parent`: on the dock's Routes page,
## and (A3) on the town card's Boats tab of a town with no dock, which sends by gozzo from its beach.
func _routes_ui(parent: Control, s: Dictionary) -> void:
	var from_t := int(s.get("town", 0))
	var names := town_names()
	for r in Routes.from_town(from_t):
		var rrow := HBoxContainer.new()
		parent.add_child(rrow)
		GameUI.style_button(_button(rrow, " ✕ ", "Delete this route.", func():
			end_route(r)                                          # (N34: what its boat has aboard comes back)
			track_view.look_now()                                  # K3: its line goes at once
			_fill_service_popup(s))).name = "Route_%d" % int(r.id)
		for by in [-1, 1]:
			GameUI.style_button(_button(rrow, " − " if by < 0 else " + ", "Sail more often (costs more a day)." if by < 0 else "Sail less often (costs less a day).", func():
				Routes.change_every(r, by)
				_fill_service_popup(s))).name = "RouteEvery%s_%d" % ["Less" if by < 0 else "More", int(r.id)]
		var rl := GameUI.style_label(Label.new(), "text")
		rl.text = " " + route_lines(r, names).replace("\n", "\n ")
		rrow.add_child(rl)
	var building := town_sites()                               # N37: a town can be sent goods from the day its building begins
	var others: Array = Towns.ids(false).filter(func(t): return t != from_t and (Towns.ids().has(t) or building.has(t)) and (docks_by_town().has(t) or Haul.on))   # C3: a town with no dock can be reached too (the boat is beached there)
	if others.is_empty():
		var nl := GameUI.style_label(Label.new(), "quiet")
		nl.text = "Found a second town and give it a dock to send goods or coin between your towns."
		parent.add_child(nl)
	else:
		if not others.has(int(route_pick.to)):
			route_pick.to = others[0]
			route_pick.to_store = ""
		var nh := GameUI.style_label(Label.new(), "heading")
		nh.text = "A new route"
		parent.add_child(nh)
		var gk: Array = (Routes.cfg.goods as Dictionary).keys()
		if building.has(int(route_pick.to)):
			gk = gk.filter(func(g): return Routes.stored(str(g)) or Routes.is_coin(str(g)))
		var bk2: Array = (Routes.cfg.boats as Dictionary).keys()
		var to_site := building.has(int(route_pick.to))
		if to_site and not Routes.stored(str(route_pick.good)) and not Routes.is_coin(str(route_pick.good)):
			route_pick.good = "stone"                              # N37: what it wants first; nobody lives there yet to eat fish
		var beach_end := -1                                      # A3: no dock at either end: only a boat that can be beached is offered
		if Routes.beach_rule() and not bool(route_pick.land):
			beach_end = from_t if not docks_by_town().has(from_t) else (int(route_pick.to) if not docks_by_town().has(int(route_pick.to)) else -1)
		if beach_end >= 0:
			bk2 = bk2.filter(func(k): return Routes.beachable(str(k)))
			if not bk2.has(route_pick.boat) and not bk2.is_empty():
				route_pick.boat = bk2[0]
		var day_good: bool = not Routes.stored(str(route_pick.good)) and not Routes.is_coin(str(route_pick.good))
		var fs: Array = [""] + town_stores(from_t).map(func(x): return str(x.key))
		var ts: Array = [""] + town_stores(int(route_pick.to)).map(func(x): return str(x.key))
		if not day_good or not fs.has(str(route_pick.from_store)):
			route_pick.from_store = ""
		if not day_good or not ts.has(str(route_pick.to_store)):
			route_pick.to_store = ""
		var bdays := int(Routes.cfg.boats[route_pick.boat].days)
		route_pick.every = clampi(int(route_pick.every), bdays, int(Routes.cfg.every_most))
		var row2 := HBoxContainer.new()
		parent.add_child(row2)
		_button(row2, " Carry: %s › " % str(Routes.cfg.goods[route_pick.good].name), "What the new route carries. Click for the next good.", func():
			route_pick.good = gk[(gk.find(route_pick.good) + 1) % gk.size()]
			_fill_service_popup(s)).name = "RouteGood"
		_button(row2, " From: %s › " % store_name(from_t, str(route_pick.from_store), "the quay"), "Where the boat loads. The quay takes whatever the whole town left unsold; a store house sends only what that store has left. (Stone, wood and coin always come from the town's stock.)", func():
			route_pick.from_store = fs[(fs.find(str(route_pick.from_store)) + 1) % fs.size()]
			_fill_service_popup(s)).name = "RouteFrom"
		var row3 := HBoxContainer.new()
		parent.add_child(row3)
		_button(row3, " To: %s › " % str(names.get(int(route_pick.to), "?")), "Which of your towns receives it. Click for the next town.", func():
			route_pick.to = others[(others.find(int(route_pick.to)) + 1) % others.size()]
			route_pick.to_store = ""
			_fill_service_popup(s)).name = "RouteTo"
		_button(row3, " Into: %s › " % store_name(int(route_pick.to), str(route_pick.to_store), "its stalls" if day_good else "its stock"), "Where the load lands. A store house passes it on to the stalls it supplies.", func():
			route_pick.to_store = ts[(ts.find(str(route_pick.to_store)) + 1) % ts.size()]
			_fill_service_popup(s)).name = "RouteInto"
		var row4 := HBoxContainer.new()
		parent.add_child(row4)
		_button(row4, " Boat: %s (%d) › " % [str(Routes.cfg.boats[route_pick.boat].name), int(Routes.cfg.boats[route_pick.boat].hold)], "Which boat sails it; the number is how much it carries a trip. Click for the next boat.", func():
			route_pick.boat = bk2[(bk2.find(route_pick.boat) + 1) % bk2.size()]
			_fill_service_popup(s)).name = "RouteBoat"
		_button(row4, " Sails every %s › " % ("day" if int(route_pick.every) == 1 else "%d days" % int(route_pick.every)), "How often the boat sails. Less often costs less a day. Click for the next.", func():
			route_pick.every = int(route_pick.every) + 1 if int(route_pick.every) < int(Routes.cfg.every_most) else bdays
			_fill_service_popup(s)).name = "RouteEvery"
		if beach_end >= 0:
			var bl := GameUI.style_label(Label.new(), "quiet")
			bl.name = "RouteBeach"
			bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			bl.custom_minimum_size.x = 380.0
			bl.text = "%s. It loads and lands %d units a day, by porters." % [Routes.no_dock_words(beach_end, names), int(Haul.cfg.beach_most)]
			parent.add_child(bl)
		var l_eff := land_effort_between(from_t, int(route_pick.to))   # C3: the same load by land and by sea, and the choice
		if Haul.roads_on and not is_inf(l_eff):                  # carts plan D3: along the roads
			l_eff = float(land_way_between(from_t, int(route_pick.to), str(route_pick.from_store), str(route_pick.to_store)).effort)
		if is_inf(l_eff) or Routes.is_coin(str(route_pick.good)) or not Haul.on:
			route_pick.land = false
		var cmp := GameUI.style_label(Label.new(), "quiet")
		cmp.name = "RouteCompare"
		cmp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cmp.custom_minimum_size.x = 520.0 if parent == picker_box else 380.0   # the town card is narrower than the dock's panel
		cmp.text = route_compare(from_t, int(route_pick.to), str(route_pick.good), str(route_pick.boat))
		parent.add_child(cmp)
		if not is_inf(l_eff) and Haul.on and not Routes.is_coin(str(route_pick.good)):
			_button(parent, " Goes by: %s › " % (("land (%s, no boat)" % (land_who(from_t, int(route_pick.to), str(route_pick.good), str(route_pick.from_store), str(route_pick.to_store)) if Haul.roads_on else "porters and mules")) if bool(route_pick.land) else "sea"), "Choose how this route goes. By land needs no boat and costs nothing a day, but moves only what the town's carriers have left over.", func():
				route_pick.land = not bool(route_pick.land)
				_fill_service_popup(s)).name = "RouteBy"
		if to_site:
			var wl := GameUI.style_label(Label.new(), "quiet")
			wl.name = "RouteSite"
			wl.text = site_wants_line(int(route_pick.to))
			parent.add_child(wl)
		var ropts := {"every": int(route_pick.every), "names": names}
		if to_site:
			ropts["site"] = true
			if not bool(route_pick.land) and not docks_by_town().has(int(route_pick.to)) and not can_beach(int(route_pick.to)):
				ropts["no_beach"] = site_name(int(route_pick.to))
		if bool(route_pick.land):
			ropts["land"] = true
			ropts["land_effort"] = l_eff
		if str(route_pick.from_store) != "":
			ropts["from_store"] = str(route_pick.from_store)
		if str(route_pick.to_store) != "":
			ropts["to_store"] = str(route_pick.to_store)
		var why_r := Routes.cannot(from_t, int(route_pick.to), str(route_pick.good), str(route_pick.boat), docks_by_town(), ropts)
		if why_r == "" and not bool(route_pick.land):         # S3: the route needs a boat of the town's
			why_r = boat_free_why(from_t, str(route_pick.boat))
		var sb2 := _button(parent, " Set up this route " if why_r == "" else " Cannot: %s " % why_r, "Starts a boat route from this town. The sending town pays the boat each day.", func():
			Routes.add(from_t, int(route_pick.to), str(route_pick.good), str(route_pick.boat), docks_by_town(), ropts)
			track_view.look_now()                                  # K3
			_fill_service_popup(s))
		sb2.disabled = why_r != ""
		sb2.name = "RouteAdd"


## Issue 15: a store house's line for one stall: what arrived today, or why nothing did.
func store_link_words(_st: Dictionary, l: Dictionary) -> String:
	if not bool(l.on):
		return ": off"
	var i := int(trade.stalls[l.stall].service)                  # O11 step 8: how much of it lies there at this moment, and how much is on its way to it
	var g := GoodsLive.key_of(str(trade.stalls[l.stall].get("good", "")))
	var T := CarryNow.town(int(services[i].get("town", 0)))
	var on_way := int(CarryNow.coming(T, ["stall:%d" % i]).get(g, 0))
	return ": %d there%s" % [LiveFish.held_food(T, "stall:%d" % i, g) if not T.is_empty() else 0, ", %d coming" % on_way if on_way > 0 else ""]


## What the picker says about a house under its heading.
## Overnight 9: the house's facts other than its families and level (job, sea, stone, woods), for
## the house card's Families tab and the old pop-up text.
func house_facts(h: Dictionary) -> String:
	var homes: int = int(h.get("families", maxi(1, int(h.floors) - 1)))
	var id := house_id(h)
	var t := ""
	if trade.get("jobs", {}).has(id):
		t += "\nJob: %s" % trade.jobs[id]
	elif Boatyard.on and boatwrights(int(h.get("town", 0))).has(Play.plot_id(h)):   # S3
		t += "\nJob: %s (one family works at the boatyard)" % str(Boatyard.cfg.job)
		if trade.get("boats", {}).has(id):
			t += " (%d boat%s at the shore)" % [int(trade.boats[id]), "" if int(trade.boats[id]) == 1 else "s"]
	else:
		t += "\nJob: none (a plain home can give a market seller)"
	if h.get("use", "home") == "home" and not is_inf(float(h.get("shore", INF))):
		t += "\nThe sea is %d m away." % int(round(float(h.shore)))
	if Origins.on and Towns.on and land == "island":   # M1
		t += "\nBuilt of %s." % Origins.name_of(house_stone(h))
	var nr: Dictionary = h.get("near", {})
	if nr.has("woods") or nr.has("stone"):
		t += "\nWoods %d m away, stone %d m away." % [int(round(float(nr.get("woods", 0.0)))), int(round(float(nr.get("stone", 0.0))))]
	if h.get("use", "home") == "woodcutter":
		t += "\nIts wood warms %d families." % (Trades.supplies("woodcutter", nr) * homes)
	if h.get("use", "home") == "quarry":
		t += "\nIt cuts %d stone every rent day." % (int(Trades.cfg.trades.quarry.yield) * homes)
	return t.strip_edges()


## O7: a salting house's card: what it saved last night, what spoiled all the same and why, and the salt.
func _salting_lines(s: Dictionary) -> void:
	_picture_lines(Salting.card(Towns.book(owner_town(s.at)), str(s.at)), "SaltingLine", str(Works.cfg.works.salting_house.words.tip))


## Lines of a card with a small picture before each: [{icon, words, bad}].
func _picture_lines(lines: Array, called: String, tip: String) -> void:
	for ln in lines:
		var row := HBoxContainer.new()
		row.name = called
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.tooltip_text = tip
		picker_box.add_child(row)
		var pic := TextureRect.new()
		pic.texture = GameUI.icon(str(ln.icon))
		if pic.texture == null and ResourceLoader.exists("res://ui/icons/%s.png" % ln.icon):   # (salt: a good with a picture, but no place in the top bar)
			pic.texture = load("res://ui/icons/%s.png" % ln.icon)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(28, 28)
		pic.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(pic)
		var lb := GameUI.style_label(Label.new(), "text")
		lb.text = str(ln.words)
		if bool(ln.bad):
			lb.add_theme_color_override("font_color", GameUI.col("problem"))
		row.add_child(lb)


## A live-goods place key ("stall:12", "store:9": the number is the building's place in `services`) in words.
func _live_place_words(key: String) -> String:
	var i := int(key.get_slice(":", 1)) if key.contains(":") else -1
	if i >= 0 and i < services.size() and key.get_slice(":", 1).is_valid_int():
		return str(services[i].kind).replace("_", " ")
	return key.get_slice(":", 0).replace("_", " ")


## House card run HC4: what the People and Function tabs show, as plain data. Only what the game holds: a line the
## game cannot fill is left out (listed in the handoff).
func card_tabs(h: Dictionary) -> Dictionary:
	var id := house_id(h)
	var tid := int(h.get("town", 0))
	var use := str(h.get("use", "home"))
	var W: Dictionary = GameUI.cfg.house_card.new.words
	var P: Dictionary = W.people_tab
	var Fw: Dictionary = W.function_tab
	var fams: Array = (fam_by_house.get(id, []) as Array).duplicate()
	fams.sort_custom(func(a, b): return int(a.floor) < int(b.floor))
	var level := int(households.house_level_of(id))
	var wp := work_place(h)
	var eff := walk_effort(h.m, wp.at) if not wp.is_empty() else 0.0
	var job := str(trade.get("jobs", {}).get(id, ""))
	var LT: Dictionary = LiveFish.towns.get(tid, {}) if LiveFish.on() else {}
	var landing := {}
	for L in (LT.get("plan", {}) as Dictionary).get("landings", []):
		if str(L.house) == id or landing.is_empty() and str(L.house) == id + Angling.MARK:
			landing = L
	var rods: Dictionary = trade.get("rods", {}).get(id, {})     # N1: its families without a boat
	var shop_of := {}
	for S in (LT.get("plan", {}) as Dictionary).get("shoppers", []):
		shop_of[str(S.fam)] = S
	var resting := 0                                           # O8, O9: how many of its families rest because the town holds enough
	for y in trade_by.get(tid, trade).get("why", []):
		if str(y.get("id", "")) == id and str(y.get("reason", "")) == "enough" and str(y.how) in ["rest", "all", "little"]:
			resting = int(y.n)
	var people := []
	for fam in fams:
		var fk := "%s/%d" % [id, int(fam.floor)]
		var blk := {"head": str(P.family) % [int(fam.floor) + 1, int(fam.level)], "band": str(fam.band).replace("_", " "),
			"people": str(W.people) % [int(GameUI.cfg.house_card.new.people.adults), int(GameUI.cfg.house_card.new.people.children)], "lines": []}
		# person 1, the worker
		var one := ""
		if job == "":
			one = str(P.no_job)
		elif Trades.no_ground(use, h.get("near", {})):
			one = str(P.works_idle) % job
		elif resting >= fams.size() and resting > 0:                  # O8, O9
			one = str(P.works_rests) % job
		elif wp.is_empty():
			one = str(P.works_home) % job
		else:
			one = str(P.works_at) % [job, str(wp.name)]
		var one_walk := {} if wp.is_empty() or job == "" else {"effort": eff, "band": HouseFacts.walk_band(eff, -1.0)}
		var brought := ""
		if not landing.is_empty() and int(landing.get("n", 0)) > 0 and int(fam.floor) == int(fams[0].floor):
			brought = str(P.brought) % [int(landing.n), str(landing.get("good", "fish")).replace("_", " ")]
		blk.lines.append({"who": str(P.worker), "words": one, "walk": one_walk, "more": brought})
		# person 2, who shops and runs the home
		if not LT.is_empty():
			var two := ""
			var two_walk := {}
			var more := ""
			if shop_of.has(fk):
				var S: Dictionary = shop_of[fk]
				var stall := _live_place_words(str(S.get("stall", "")))
				if is_inf(float(S.eff)):
					two = str(P.shop_no_way) % stall
				else:
					two = str(P.shops_at) % stall
					two_walk = {"effort": float(S.eff), "band": HouseFacts.walk_band(float(S.eff), -1.0)}
				var n_l := LiveFish._larder_n(LT, fk)
				more = str(P.came_home) % n_l if (LT.get("shopped", {}) as Dictionary).has(fk) else str(P.not_yet)
			elif not landing.is_empty() and (landing.get("own", []) as Array).has(fk):
				two = str(P.own_catch)
			else:
				two = str(P.no_stall)
			blk.lines.append({"who": str(P.shopper), "words": two, "walk": two_walk, "more": more})
			var ate := str((LT.get("ate_food", {}) as Dictionary).get(fk, "")).replace("_", " ")
			if ate == "" and (LT.get("fed", {}) as Dictionary).has(fk):
				ate = str(Trades.cfg.trades.fishing.good)
			var per := int(NewTime.cfg.get("larder", 2)) if NewTime.on else int(LiveFish.cfg.get("larder", 1))
			blk["larder"] = {"places": per, "filled": LiveFish._larder_n(LT, fk), "ate": str(W.last_ate) % ate if ate != "" else str(W.last_ate_none)}
		var yes := PackedStringArray()
		var no := PackedStringArray()
		for need in fam.needs:
			(yes if bool(fam.needs[need].met) else no).append(str(need_words([need])[0]))
		blk["has"] = "" if yes.is_empty() else str(P.has) % ", ".join(yes)
		blk["lacks"] = "" if no.is_empty() else str(P.lacks) % ", ".join(no)
		people.append(blk)
	# --- the Function tab: what the house does now
	var fn := []
	fn.append({"label": str(Fw.now), "words": HouseFacts.cap(str(Uses.cfg.uses[use].now))})
	if not wp.is_empty():
		fn.append({"label": str(Fw.workplace), "words": HouseFacts.cap(str(wp.name)), "walk": {"effort": eff, "band": HouseFacts.walk_band(eff, -1.0)}})
	elif job != "" and not Trades.no_ground(use, h.get("near", {})):                    # (K7: a grower with nothing planted near him works nowhere: Idle, below)
		fn.append({"label": str(Fw.workplace), "words": str(Fw.at_home)})
	var fl: Dictionary = Trades.fleet_of(use, level, fams.size())
	if not fl.is_empty():
		var bw := PackedStringArray()
		for kind in ["gozzo", "tartana", "leudo"]:
			var nb := maxi(0, int(fl.gozzo_crews) - int(rods.get("n", 0))) if kind == "gozzo" else (int(fl.leudo_sail) if kind == "tartana" else 0)
			if nb > 0:
				bw.append("%d %s" % [nb, kind])
		if not bw.is_empty():
			var lie := str(Fw.lie) % str(wp.name) if not wp.is_empty() else ""
			fn.append({"label": str(Fw.boats), "words": ", ".join(bw) + lie})
	elif trade.get("boats", {}).has(id):
		fn.append({"label": str(Fw.boats), "words": str(int(trade.boats[id]))})
	if not rods.is_empty():
		fn.append({"label": str(Fw.rods), "words": str(Fw.rods_n) % int(rods.n)})
	if not landing.is_empty():
		fn.append({"label": str(Fw.made), "words": str(Fw.made_n) % [int(landing.get("n", 0)) + (0 if Angling.is_rod(str(landing.house)) else int(rods.get("fish", 0))), str(landing.get("good", "fish")).replace("_", " ")]})
		var to := str(landing.get("to", ""))
		if to != "":
			var tw := HouseFacts.cap(_live_place_words(to))
			var te := float(landing.get("eff", INF))
			fn.append({"label": str(Fw.goes), "words": tw if not is_inf(te) else str(Fw.no_way) % tw, "walk": {} if is_inf(te) else {"effort": te, "band": HouseFacts.walk_band(te, -1.0)}})
	elif use == "woodcutter":
		fn.append({"label": str(Fw.made), "words": str(Fw.warms) % (Trades.supplies("woodcutter", h.get("near", {})) * maxi(1, fams.size()))})
	elif use == "quarry":
		fn.append({"label": str(Fw.made), "words": str(Fw.stone) % (int(Trades.cfg.trades.quarry.yield) * maxi(1, fams.size()))})
	if use == PressYard.USE:                                  # O2
		var L2: Array = presses().load_of(tid)
		fn.append({"label": str(PressYard.cfg.words.presses), "words": str(PressYard.cfg.words.presses_n) % L2})
	for y in trade_by.get(tid, trade).get("why", []):          # K7: why he stands idle, if he does
		if str(y.get("id", "")) == id and str(y.get("reason", "")) == "enough":   # O8, O9: the town holds enough: they rest
			fn.append({"label": str(Fw.rests), "good": str(y.good), "words": str(Fw.rests_all) % [int(y.held), str(y.name)] if str(y.how) == "all" else (str(Fw.rests_some) % [int(y.n), int(y.of), int(y.held), str(y.name)] if str(y.how) == "rest" else str(y.words))})
			break
		if str(y.get("id", "")) == id and not bool(y.get("soft", false)) and str(y.get("words", "")) != "":
			fn.append({"label": str(Fw.idle), "words": HouseFacts.cap(str(y.words)) + "."})
			break
	return {"people": people, "function": fn, "facts": house_facts(h)}


## House card run HC1: the walking effort between two spots, along the lanes where they join them (as the tracking
## arrows measure it): metres plus climb.
func walk_effort(a: Vector2, b: Vector2) -> float:
	var p := track_way(a, b)
	return Track.effort_of(p, feet().heights(p))              # (P1: over a deck at the height of its planks)


## House card run HC1: where the people of this house work: {"name", "at"}, or {} when they work at home.
func work_place(h: Dictionary) -> Dictionary:
	var use := str(h.get("use", "home"))
	var id := house_id(h)
	var NW: Dictionary = GameUI.cfg.house_card.new.get("work_names", {})
	if trade.get("rods", {}).has(id) and not trade.get("boats", {}).has(id):   # N1: no boat: where he stands with his rod
		var stand := angling().spot(id, h.m, 0)
		if not stand.is_empty():
			return {"name": str(NW.get("shore", "the shore")), "at": stand.at}
	if live_parking.has(id):                                   # a fishing house with live fish: where its boat lies
		var pk: Dictionary = live_parking[id]
		var k := str(pk.get("kind", "anchor"))
		if not (k in ["anchor", "buoy"]) and pk.has("at"):
			return {"name": str(NW.get(k, k)), "at": pk.at}
	var T = Trades.cfg.trades.get(use, null)
	if not (T is Dictionary):
		return {}
	if T.has("shore_within"):                                  # a boat off the house: the walk to the shore
		var sp = shore_point(h.m)
		return {"name": str(NW.get("shore", "the shore")), "at": sp} if sp != null else {}
	if T.has("near"):                                          # a trade that works a resource: the nearest ground of it
		var best := {}
		var bd := INF
		if Trades.no_ground(use, h.get("near", {})):              # K7: nothing planted near enough: he works nowhere
			return {}
		for r in Terraces.grounds(str(T.near)):
			var d: float = (r.at as Vector2).distance_to(h.m) - float(r.get("radius", 0.0)) * 0.5
			if r.has("soil"):
				d = Fertility.rank(str(r.kind), maxf(0.0, d), r.soil)      # O13
			if d < bd:
				bd = d
				best = r
		if not best.is_empty():
			var at: Vector2 = best.at
			if Gather.has(str(T.get("good", T.get("makes", "")))):
				at = Gather.spot(h.m, str(T.get("good", T.get("makes", ""))), Terraces.grounds())
			else:
				at = (best.at as Vector2) + ((h.m as Vector2) - (best.at as Vector2)).normalized() * float(best.get("radius", 0.0)) * 0.5
			return {"name": str(T.get("near_name", "the " + str(T.near))), "at": at}
	return {}


## House card run HC1: everything the new house card shows for this house (HouseFacts.build), from what the game holds.
func card_facts(h: Dictionary) -> Dictionary:
	var id := house_id(h)
	var tid := int(h.get("town", 0))
	var use := str(h.get("use", "home"))
	var fams: Array = fam_by_house.get(id, [])
	var level := int(households.house_level_of(id))
	var top := Households.top_level()
	var top_words := ""
	if house_capped(id, level):
		top = level
		top_words = Cisterns.say("capped", {"n": Cisterns.level_most()})
		top_words = top_words.left(1).to_upper() + top_words.substr(1) + "."
	var trade_top: int = Trades.level_most(use)
	if trade_top > 0 and top > trade_top:
		top = trade_top
		if level >= top:
			top_words = str(Trades.cfg.trades[use].fleet.words.top) % level
	var NC: Dictionary = GameUI.cfg.house_card.new
	var inp := {"use_name": str(Uses.cfg.uses[use].now), "level": level, "top": top, "at_top_words": top_words, "new_time": NewTime.on,
		"fams": fams, "rent": Coin.cfg.rent, "people": NC.people, "stored": GameUI.cfg.house_card.market, "water_words": cistern_words(h)}
	var ctx := {}
	var names := {}
	var served := {}
	for fam in fams:
		for need in fam.needs:
			if not ctx.has(need):
				ctx[need] = need_context(need, h)
				names[need] = str(need_words([need])[0])
				served[need] = str(ctx[need].get("name", names[need]))
	inp["ctx"] = ctx
	inp["names"] = names
	inp["served"] = served
	# --- the larder (live fish): places, what is in it, the last meal
	var homes: int = maxi(1, fams.size())
	if LiveFish.on() and LiveFish.towns.has(tid):
		var LT: Dictionary = LiveFish.towns[tid]
		var filled := 0
		var ate := ""
		var spare := false
		var hungry := false
		for f in homes:
			var fk := "%s/%d" % [id, f]
			filled += LiveFish._larder_n(LT, fk)
			if NewTime.on:
				var g := str((LT.get("ate_food", {}) as Dictionary).get(fk, ""))
				if g != "" and not ate.contains(g.replace("_", " ")):
					ate += ("" if ate == "" else ", ") + g.replace("_", " ")
			elif (LT.get("fed", {}) as Dictionary).has(fk) and ate == "":
				ate = str(Trades.cfg.trades.fishing.good)
			spare = spare or (LT.get("spare", {}) as Dictionary).has(fk)
			hungry = hungry or (LT.get("hungry", {}) as Dictionary).has(fk)
		var per := int(NewTime.cfg.get("larder", 2)) if NewTime.on else int(LiveFish.cfg.get("larder", 1))
		inp["larder"] = {"places": per * homes, "filled": filled, "ate": ate, "spare_gone": NewTime.on and spare, "hungry": hungry}
		for L in LT.get("plan", {}).get("landings", []):         # N4: a fishing family eats of its own catch
			if str(L.house).get_slice("#", 0) == id and not (L.get("own", []) as Array).is_empty() and ate.split(", ").has(str(L.get("good", "fish")).replace("_", " ")):
				inp.larder["own"] = str(L.get("good", "fish")).replace("_", " ")
	# --- the walks: to work, to the piazza, to the well
	var walks := []
	var wp := work_place(h)
	if not wp.is_empty():
		walks.append({"key": "work", "name": str(wp.name), "effort": walk_effort(h.m, wp.at), "limit": -1.0})
	elif Trades.no_ground(use, h.get("near", {})):             # K7: a grower whose terrace is gone
		walks.append({"key": "work", "name": str(NC.words.lack_ground[Trades.lack(use, h.near).why]) if not Trades.lack(use, h.near).is_empty() else str(NC.words.no_ground) % [str(Households.cfg.services[SaltPans.KIND].name) if use == "salt_worker" else Terraces.crop_of(str(Trades.cfg.trades[use].near)).what, int(Trades.cfg.trades[use].near_within)], "effort": INF, "limit": -1.0, "idle": true})
	else:
		walks.append({"key": "work", "name": str(NC.words.walk_home), "effort": 0.0, "limit": -1.0})
	if Towns.on:
		walks.append({"key": "piazza", "name": "", "effort": walk_effort(h.m, Towns.book(tid).at), "limit": -1.0})
	if not fams.is_empty() and (fams[0].needs as Dictionary).has("water"):
		var wn: Dictionary = fams[0].needs.water
		walks.append({"key": "well", "name": "", "effort": float(wn.get("effort", INF)), "limit": float(wn.get("reach", -1.0))})
	inp["walks"] = walks
	# --- what the next level adds, and whether the town has it now
	if level < top:
		var now: Array = Households.cfg.levels[str(level)].needs
		var nn := []
		var work: Dictionary = trade_by.get(tid, trade)
		for need in Households.cfg.levels[str(level + 1)].needs:
			if now.has(need):
				continue
			var c := need_context(need, h)
			var N: Dictionary = Households.cfg.needs.get(need, {})
			var state := "none_reach"
			if (GameUI.cfg.house_card.market as Array).has(need):
				state = "none_market"
				if N.has("kinds"):                                    # two (three) kinds of food: how many kinds the town's stalls sold today
					var kinds := 0
					for g in work.get("goods", {}):
						if Records.is_food(str(g)) and int(work.goods[g].get("sold", 0)) + int(work.goods[g].get("own", 0)) > 0:
							kinds += 1
					if kinds >= int(N.kinds):
						state = "in_reach"
				elif bool(c.get("supplied", false)) and bool(c.get("staffed", false)) and bool(c.get("exists", true)):
					state = "in_reach"
			else:
				var best := INF
				for s in services:
					if (N.get("from", []) as Array).has(str(s.kind)) and not s.has("site") and int(s.get("town", 0)) == tid:
						best = minf(best, walk_effort(h.m, s.at))
				if best <= float(N.get("reach", 0.0)) and (not N.has("town_level") or int(c.get("town_level", 1)) >= int(N.town_level)):
					state = "in_reach"
			nn.append({"need": need, "name": str(need_words([need])[0]), "state": state})
		inp["next_needs"] = nn
		# --- the cost, with what the town holds, and the boats
		var cost: Dictionary = Towns.trim(upgrade_cost_in(tid, level + 1), tid) if Towns.on else upgrade_cost_in(tid, level + 1)
		var coin := int((Households.cfg.get("ladder", {}).get("coin", {}) as Dictionary).get(str(level + 1), 0))
		var fc: Dictionary = fleet_cost(use, level + 1)
		if int(fc.get("wood", 0)) > 0:
			cost = cost.duplicate()
			cost["wood"] = int(cost.get("wood", 0)) + int(fc.wood)
		coin += int(fc.get("coin", 0))
		var b := Towns.book(tid)
		var costs := []
		if coin > 0:
			costs.append({"key": "coin", "name": "coin", "need": coin, "have": int(b.purse)})
		for g in cost:
			costs.append({"key": str(g), "name": str(g).replace("_", " "), "need": int(cost[g]), "have": int(b.stock.get(g, 0))})
		var U: Dictionary = Trades.fleet_upgrade(use, level + 1)
		if U.has("free"):                                        # a free boat of the town's is part of the price
			var spare_n: int = Boatyard.spare(boat_book(tid), str(U.free), boats_used(tid)) if Boatyard.on else 1
			costs.append({"key": "boat", "name": "free " + str(U.free), "need": 1, "have": maxi(0, spare_n)})
		inp["costs"] = costs
		inp["fleet"] = fleet_needs(tid, use, level + 1)
		inp["ready"] = Upgrades.ready.has(id)
		# --- what it gives
		var gives := {"families": Households.family_floors(level + 1) - Households.family_floors(level), "boats": {}, "goods": {}}
		var fa: Dictionary = Trades.fleet_of(use, level).get("boats", {})
		var fb: Dictionary = Trades.fleet_of(use, level + 1).get("boats", {})
		for k in fb:
			gives.boats[k] = int(fb[k]) - int(fa.get(k, 0))
		for k in fa:
			if not fb.has(k):
				gives.boats[k] = -int(fa[k])
		var T = Trades.cfg.trades.get(use, null)
		if T is Dictionary and T.has("good") and T.has("feeds"):
			gives.goods[str(T.good).replace("_", " ")] = (Trades.supplies(use, h.near) if Trades.planted(use) and h.has("near") else int(T.feeds)) * int(gives.families)      # (O13: half of it on yellow ground)
		var ea: Dictionary = Trades.fleet_of(use, level).get("extra", {})
		var eb: Dictionary = Trades.fleet_of(use, level + 1).get("extra", {})
		for g in eb:
			gives.goods[str(g).replace("_", " ")] = int(eb[g]) - int(ea.get(g, 0))
		inp["gives"] = gives
	# --- an upgrade under way
	if BuildingWorks.has(id):
		var w: Dictionary = BuildingWorks.list[id]
		var rows := []
		var there := BuildingWorks.came(id)
		for g in w.get("need", {}):
			rows.append({"name": str(g).replace("_", " "), "came": int(there.get(g, 0)), "need": int(w.need[g])})
		inp["works"] = {"rows": rows, "hours_left": BuildingWorks.hours_left(id), "words": BuildingWorks.words(id), "level": int(w.get("level", level + 1)), "supplied": BuildingWorks.supplied(id)}
	return HouseFacts.build(inp)


func house_lines(h: Dictionary) -> String:
	var homes: int = int(h.get("families", maxi(1, int(h.floors) - 1)))
	var fl := int(h.floors)
	if h.has("cottage"):                                      # v1.217: the model's own storeys
		fl = int(Cottages.cfg.models[str(h.cottage)].floors[clampi(int(h.get("level", 1)), 1, 2) - 1])
	var t := "%d floor%s, %d famil%s" % [fl, "" if fl == 1 else "s", homes, "y" if homes == 1 else "ies"]
	var id := house_id(h)
	if h.has("cottage"):
		t += "\n" + Cottages.say("house")
	t += "\n" + house_facts(h)
	for fam in fam_by_house.get(id, []):
		var parts := PackedStringArray()
		for need in fam.needs:
			var n: Dictionary = fam.needs[need]
			var why := "" if n.met else Households.why_not(need, n, need_context(need, h))   # issue 10: why not, in plain words
			parts.append("%s %s%s%s" % [str(need_words([need])[0]), "yes" if n.met else "NO", (" (%s)" % n.from) if n.met and str(n.get("from", "")) != "" else (" (rainwater)" if n.met and str(n.get("by", "")) == Cisterns.KIND else ""), (": " + why) if why != "" else ""])
		t += "\nFamily %d, level %d, %s: %s" % [int(fam.floor) + 1, int(fam.level), (fam.band as String).replace("_", " "), ", ".join(parts)]
	var top_level := int(hh.get("house_level", {}).get(id, 1))   # G7: the house's level and what the next one takes
	t = "Level %d of %d house (%s)\n" % [top_level, Households.cfg.levels.size() - 1, str(Households.cfg.levels[str(top_level)].name).to_lower()] + t
	if house_capped(id, top_level):                            # W2
		t += "\nR" + Cisterns.say("capped", {"n": Cisterns.level_most()}).substr(1) + "."
	elif Households.trade_capped(str(h.get("use", "home")), top_level):   # F2
		t += "\n" + str(Trades.cfg.trades[str(h.get("use", "home"))].fleet.words.top) % top_level
	elif top_level < Households.top_level():
		var up := upgrade_cost_in(int(h.get("town", 0)), top_level + 1)
		var costs := PackedStringArray()
		for g in up:
			costs.append("%d %s" % [int(up[g]), g])
		if Upgrades.ready.has(id):                              # M6
			t += "\nREADY TO UPGRADE to level %d: every family meets the needs of its own level. Click Upgrade below; the house takes %s from the town's stock, once. Every family moves up a level and a new family can move into the new floor." % [int(Upgrades.ready[id].level), " and ".join(costs)]
		elif Upgrades.by_itself(top_level):
			t += "\nMoves up to level %d when every need above is met and the town has %s for the bigger home." % [top_level + 1, " and ".join(costs)]
		else:
			t += "\nCan be upgraded to level %d when every need above is met (you approve it; it takes %s)." % [top_level + 1, " and ".join(costs)]
		t += "\nLevel %d then asks for: %s." % [top_level + 1, ", ".join(PackedStringArray(need_words(Households.cfg.levels[str(top_level + 1)].needs)))]
	return t


func _goods_words(goods: Dictionary) -> String:
	var p := PackedStringArray()
	for g in goods:
		p.append("%d %s" % [int(goods[g]), str(g).replace("_", " ")])
	return " and ".join(p)


## Needs in plain words ("food2" -> "two kinds of food").
## Issue 9: for the production screen, the families of these towns who want the need a good (or
## a records key) meets, and how many of them had it today: {"wanted", "got", "need", "words"}.
func need_tally(tids: Array, key: String) -> Dictionary:
	Trades.ready()
	var need := ""
	if Trades.cfg.goods.has(key) and Trades.cfg.goods[key] is Dictionary:
		need = str(Trades.cfg.goods[key].get("need", ""))
	elif Households.cfg.needs.has(key):
		need = key
	if need == "":
		return {}
	var wanted := 0
	var got := 0
	for hid in fam_by_house:
		if not tids.has(int(house_town.get(hid, 0))):
			continue
		for fam in fam_by_house[hid]:
			if (fam.needs as Dictionary).has(need):
				wanted += 1
				got += 1 if bool(fam.needs[need].met) else 0
	if Furniture.lasts(key) > 0:                                # O16: pieces a day, not families: each family wants one only every so many days
		var all := wanted
		wanted = Furniture.a_day(key, all)
		got = wanted if got >= all else mini(wanted - 1, Furniture.a_day(key, got))
	return {"wanted": wanted, "got": got, "need": need, "words": str(need_words([need])[0])}


## Issue 10: what the house card needs to say why a need is not met (see Households.why_not).
func need_context(need: String, h: Dictionary) -> Dictionary:
	var N: Dictionary = Households.cfg.needs.get(need, {})
	var kinds: Array = N.get("from", [])
	var tid := int(h.get("town", 0))
	var names := PackedStringArray()
	for k in kinds:
		var nm := str(Households.cfg.services.get(k, {}).get("name", k))
		if not names.has(nm) and names.size() < 2:
			names.append(nm)
	var ctx := {"name": " or ".join(names) if not names.is_empty() else str(need_words([need])[0]), "exists": false, "straight": INF,
		"town_level": int(Towns.book(tid).get("level", 1)) if Towns.on else 1}
	for s in services:
		if kinds.has(str(s.kind)) and not s.has("site") and (int(s.get("town", 0)) == tid):
			ctx.exists = true
			ctx.straight = minf(float(ctx.straight), (s.at as Vector2).distance_to(h.m))
			ctx.name = str(Households.cfg.services.get(s.kind, {}).get("name", s.kind)) if float(ctx.straight) == (s.at as Vector2).distance_to(h.m) else ctx.name
	if N.has("maker"):                                         # O16: no stall: the door of a house with this function
		ctx.name = str(Uses.cfg.uses[N.maker].brush)
		for o in plots.houses:
			if str(o.get("kind", "")) != "annex" and str(o.get("use", "home")) == str(N.maker) and int(o.get("town", 0)) == tid:
				ctx.exists = true
				ctx.straight = minf(float(ctx.straight), (o.m as Vector2).distance_to(h.m))
		ctx["supplied"] = ctx.exists
		ctx["left"] = int(LiveFish.there(LiveFish.towns[tid]).get(need, 0)) if LiveFish.towns.has(tid) else 0
		return ctx
	var work: Dictionary = trade_by.get(tid, trade)
	var stalls: Array = work.get("stalls", [])
	var mine := stalls.filter(func(st): return kinds.has(str(st.get("kind", ""))))
	if not mine.is_empty() and need != "market":
		ctx["supplied"] = true
		ctx["staffed"] = mine.any(func(st): return bool(st.get("staffed", false)) or str(st.get("seller", "")) != "")
		var left := 0
		for st in mine:
			left += maxi(0, int(st.get("stock", 0)) - int(st.get("sold", 0)))
		ctx["left"] = left
	elif need == "fuel" or need == "food":
		ctx["supplied"] = true
		ctx["left"] = 0
	return ctx


static func need_words(needs: Array) -> Array:
	var W := {"oil": "olive oil", "delicacy": "a delicacy (shellfish or salted fish)", "piazza": "a piazza with a fountain", "luxury": "an imported luxury", "cloth": "plain cloth", "food2": "two kinds of food", "food3": "three kinds of food", "faith": "a shrine", "chapel": "a chapel", "church": "a church", "osteria": "wine at the osteria"}
	return needs.map(func(n): return str(W.get(n, n)))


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
	var fz_btn := _button(more_box, " Freeze log: %s " % ("on" if FreezeLog.on else "off"), "Q1: with this on, every frame longer than a quarter of a second writes a line to a log file on this computer: when, what set it off, and what took the time. Nothing is sent anywhere. The button below opens the folder.", func(): pass)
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
		var order: Array = ["off", "all"] + Array(Households.cfg.view.needs)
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
	picker.add_child(picker_box)
	_view_labels()
	game_ui = GameUI.new()
	game_ui.field = self
	game_ui.version_text = version_text
	add_child(game_ui)


## The next thing to do in the game, in a line or two.
func how_to_play() -> String:
	var approved := 0
	for h in _usable:
		if h.kind != "annex" and Play.is_approved(h):
			approved += 1
	if Towns.on and Towns.wells(services).is_empty() and plots.paths.is_empty():
		return "To start: choose Build and put the well on the blue ring by the cove (a spring). It founds your town. Then choose Roads and click a few points to draw a lane from the piazza along the shore; press Enter to finish."
	if plots.paths.is_empty():
		return "To start: with Roads chosen, click a few points on the ground near the shore, then press Enter. Plots appear beside the lane as outlines."
	if approved == 0:
		return "Next: choose Approve plots and drag over the outlines beside your lane. Families build only on approved plots."
	if Towns.on and Towns.wells(services).is_empty():
		return "Next: choose Build and put the well on the blue ring (a spring). The well founds your town: it brings water, and the piazza round it is the market place."
	if services.size() < 2:
		return "Next: Build a shrine and a wood store near the houses, and a fish stall on the piazza round the well. Each costs coin; rent comes in on rent day."
	if (trade.get("boats", {}) as Dictionary).is_empty():
		return "Next, food: choose Functions, click a house near the shore and make it a fishing family. Then Build a fish stall; a plain home in reach of it gives the seller."
	if land == "island" and not Island.old_terraces():       # K7, step 4: the hills start bare; what grows needs a terrace he builds
		var planted := Terraces.walls.filter(func(w) -> bool: return Terraces.is_crop(str(w.crop)))
		if planted.is_empty():
			return TerraceTool.say("next_works" if Terraces.at_work and Terraces.walls.any(func(w) -> bool: return Terraces.is_crop(str(w.get("next_crop", "")))) else "next_wall")
		var good := planted.filter(func(w) -> bool: return Terraces.lack(w) == "")
		if good.is_empty():                                    # (planted, but nobody can work there: what is wrong with it, and what to do)
			var bad: Dictionary = planted[-1]
			var B := Terraces.crop_of(str(bad.crop))
			var why := Terraces.lack(bad)
			return str(Terraces.cfg.say.next_lack[why]).format({"what": B.what, "who": Trades.cfg.trades[B.trade].name, "area": roundi(Terraces.sown_area(bad) if why == "small" else Terraces.free_area(bad)), "least": int(Terraces.cfg.crops.least_area)})
		if not plots.houses.any(func(h) -> bool: return h.kind != "annex" and Trades.planted(str(h.get("use", "home")))):
			var C := Terraces.crop_of(str(good[-1].crop))
			return TerraceTool.say("next_grower") % [C.what, str(Trades.cfg.trades[C.trade].name), int(Trades.cfg.trades[C.trade].near_within)]
	var mine := plots_of(Towns.active)
	return "%d plot%s approved, %d with a house. Hover over the numbers at the top to see who is served and when the next family comes." % [mine[0], "" if mine[0] == 1 else "s", mine[1]]


## N42: [plots approved, those with a family in them] of one town: the goal card names one town and counts that one.
func plots_of(tid: int) -> Array:
	return [_usable.filter(func(h): return h.kind != "annex" and Play.is_approved(h) and (not Towns.on or plot_town(h) == tid)).size(),
		Play.homes.keys().filter(func(id): return not Towns.on or int(Play.home_town.get(id, 0)) == tid).size()]


## The line that goes with the chosen tool, for the game's tool bar (U1).
func tool_hint() -> String:
	var t := ""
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
	elif tool == "logistics":                                 # R1
		t = ramps().hint() if not stairs().on else stairs().hint()
	elif tool == "gaps":                                      # N14, N15
		t = gaps().hint()
	elif tool == "terrace":                                   # K7
		t = terraces().hint()
	elif tool == "zone":                                      # plot drawing
		t = zd_hint()
	elif tool == "approve":
		t = "Hold the left button and drag over the outlined plots to %s. Shift does the opposite." % ("approve them" if brush_add else "take approval back")
	elif tool == "place":
		if Towns.is_piazzetta(place_kind):                      # B5: three clicks, said in words
			t = "A piazzetta is drawn with three clicks: one corner, the other end of that side, then how deep. Right-click or Esc starts again."
		elif place_kind == "pier":                              # H1
			t = str(Piers.cfg.words.hint) if Piers.on else "The Pier tool is switched off (Test tools)."
			if Piers.on and berths_on and land == "island":       # H2
				t += " " + str(harbour_cfg().berths.shade.hint)
		elif place_kind == "quay":                              # Q1
			t = quays().hint()
		elif PressYard.as_use(place_kind) != "":                # O2
			PressYard.ready()
			t = str(PressYard.cfg.words.hint) % Coin.price(place_kind)
		elif place_kind == "dockhouse" and land == "island":   # H3
			t = str(harbour_cfg().dockhouse.words.hint)
		else:
			t = "Click the ground to place a %s (serves %s)." % [place_text(), Households.cfg.services[place_kind].serves]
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
		game_ui.update.call_deferred()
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
		t = "Click the ground to place a %s (serves %s). Click the Place button again for the next thing." % [place_text(), Households.cfg.services[place_kind].serves]
		if PressYard.as_use(place_kind) != "":                 # O2
			PressYard.ready()
			t = str(PressYard.cfg.words.hint) % Coin.price(place_kind)
		if note != "":
			t += "\n" + note
	elif tool == "terrace":                                   # K7
		t = terraces().hint() + ("\n" + note if note != "" else "")
	elif tool == "gaps":                                      # N14, N15
		t = gaps().hint() + ("\n" + note if note != "" else "")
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
