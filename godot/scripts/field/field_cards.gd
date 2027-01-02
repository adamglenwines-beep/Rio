@abstract
extends "res://scripts/field/field_routes.gd"
## The field: the cards (S2, out of field_screens.gd). What the card of a house, a placed building, a carrier, a dock or a store house says, and the picker of functions.
## Part of PlotField: see field_base.gd.

var well_tab := 0                            # issue 17: the town card's open tab (0 town, 1 piazza and perks, 2 market (A1))
var _card_for := ""
var picker: PanelContainer                   # the function picker
var picker_box: VBoxContainer
var picker_fit: FitScroll                     # FIT1: between the two: what is longer than the screen scrolls
var market_at := 0                            # FIT1: how far down the town card's Market list was moved: a press on its + fills the card anew
var popup_at = null                          # where the pop-up's subject stands (Vector3), or null
var popup_half := 4.0                        # and half its width in metres
var _carrier_said := ""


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
		key = "docker_cart" if who == "handcart" else "docker"   # HC1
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
		var each := {}                                          # O6: a mixed load, kind by kind: "4 fish, 4 lemons, 4 salted fish"
		for b in ld.items:
			each[LiveFish.food_of(b)] = int(each.get(LiveFish.food_of(b), 0)) + int(b[0])
		if each.size() > 1:
			out.append(str(W.mixed).replace("{goods}", ", ".join(each.keys().map(func(k): return "%d %s" % [int(each[k]), Records.name_of(k)]))))
		else:
			out.append(str(W.holding).replace("{n}", str(n)).replace("{room}", str(room)).replace("{good}", Records.name_of(g)))
	else:
		out.append(str(W.empty_cart if WhoCarries.rolls(who) else W.empty))
	if who == "shopper" and n <= 0:
		out.append(str(W.market))
	elif bool(c.back):
		out.append(str(W.back))
	out.append(str(W.from).replace("{place}", _carry_place(str(ld.from), int(c.tid))))
	out.append(str(W.to).replace("{place}", _carry_place(str(ld.to), int(c.tid))))
	var before := _carry_place(str(ld.to), int(c.tid))
	for p in ld.get("then", []):                               # O6: the further stops of his round
		if _carry_place(str(p), int(c.tid)) != before:           # (two boats at one quay: said once)
			before = _carry_place(str(p), int(c.tid))
			out.append(str(W.then).replace("{place}", before))
	return out


## O12 (RC4, K3): where the player lets this house's goods go, as a place of the live rules ("store:12", "stall:7"): the nearest of those he has picked; "" = nothing of his concerns it: the nearest that can.
func deliver_key(hid: String, good: String, tid: int) -> String:
	var b := Towns.book(tid)
	var me := "land:" + hid
	if not RealCarry.on or not Choices.steers(b, me):
		return ""
	var at = live_spot("home:%s/0" % hid, {})
	if at == null:
		return ""
	var all := []
	for i in services.size():
		var sv: Dictionary = services[i]
		if int(sv.get("town", 0)) != tid or sv.has("site"):
			continue
		var kind: String = "store" if Trades.cfg.get("stores", {}).has(str(sv.kind)) else "stall" if _stall_takes(str(sv.kind), good) and not StockLive.has(good) else ""
		if kind != "":
			all.append([Choices.name_at(kind, sv.at), "%s:%d" % [kind, i], (sv.at as Vector2).distance_squared_to(at)])
	all.sort_custom(func(x, y): return [x[2], x[0]] < [y[2], y[0]])
	var may := Choices.targets(b, good, me, all)
	if may.is_empty() or (may.size() == all.size() and not all.any(func(o): return Choices.picked(b, "from", o[0], good).has(me))):
		return ""                                              # (nothing is closed to it, and nobody asks for it by name)
	return str(may[0][1])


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
		t += "\n%d settler famil%s still to come: %s round this well." % [int(b.due), "y" if int(b.due) == 1 else "ies", PlotDraw.how()]
	return t


## Mules plan C1: can a mule be locked to this placed thing? A store house, a stall of any kind, a dock.
func lockable(kind: String) -> bool:
	Trades.ready()
	return Trades.sells(kind) or Trades.cfg.get("stores", {}).has(kind)


## One mule more (or fewer) locked to the building with this key.
func mule_lock(tid: int, key: String, by: int) -> void:
	Carrying.lock(Towns.book(tid), "mule", key, by, town_mules(tid))
	refresh(false)
	live_replan(tid)                                          # RC4: the live carriers hear of it now, not at the next sunrise


## Mules plan C1: the line "Mules locked here: N" with - and +, for a building's card. `key` = the building's
## lock key; `again` redraws the card. Nothing is added when the town has no mules.
func mule_lock_row(parent: Control, tid: int, key: String, again: Callable) -> void:
	var all := town_mules(tid)
	if all <= 0:
		return
	var b := Towns.book(tid)
	var here := int(Carrying.locks(b).get(key, 0))
	var free := all - Carrying.locked_count(b)
	var row := HBoxContainer.new()
	row.name = "MuleLock"
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var lb := HouseCard._label(row, "Mules locked here: %d  (%d of %d roam)" % [here, free, all], "text")
	lb.name = "MuleLockText"
	lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var less: Button = GameUI.style_button(_button(row, " - ", "Free one mule: it roams to any job again.", func():
		mule_lock(tid, key, -1)
		again.call()))
	less.name = "MuleLess"
	less.disabled = here <= 0
	var more: Button = GameUI.style_button(_button(row, " + ", "Lock one mule to this building: it carries only goods going into or out of here, even when it has nothing to do.", func():
		mule_lock(tid, key, 1)
		again.call()))
	more.name = "MuleMore"
	more.disabled = free <= 0


## Mules plan C1: where a town's mules are locked, in words, for the stable's card.
func mule_lock_lines(tid: int) -> String:
	var b := Towns.book(tid)
	var parts := PackedStringArray()
	for k in Carrying.locks(b):
		var what := "a building"
		for s in services:
			if Carrying.key_service(s.at) == str(k):
				what = "the " + str(Households.cfg.services[s.kind].name)
		for h in plots.houses:
			if h.has("pid") and Carrying.key_house(house_id(h)) == str(k):
				var fn := str(h.get("use", "home"))
				what = "a %s's house" % (str(Trades.cfg.trades[fn].job).to_lower() if Trades.cfg.trades.has(fn) else "family")
		parts.append("%d to %s" % [int(Carrying.locks(b)[k]), what])
	if parts.is_empty():
		return "No mule is locked to a building: all roam. Lock one from the card of a store house, a stall or a maker's house."
	return "Locked: " + ", ".join(parts) + ". The rest roam."


## TB1: how much of this good (records key; "food" = all food) the town needs in a day: the number the production screen calls wanted (NUM1: ProdFacts.want, in crates as it is counted there), from the day last written down;
## before there is one, what the families that need it would take.
func needed_a_day(tid: int, key: String) -> int:
	var days: Array = Records.days.get(tid, [])
	if not days.is_empty():
		var n := roundi(ProdFacts.want(days[-1], key))
		if n > 0:
			return n
	return ceili(int(need_tally([tid], key).get("wanted", 0)) / ProdFacts.serves(key))


func _place_name(at: Vector2) -> String:
	for sv in services:
		if (sv.at as Vector2).distance_to(at) < 1.0:
			return "the " + str(Households.cfg.services[str(sv.kind)].name).to_lower()
	return "a house"


## K3: is this good carried live, a crate at a time?
func is_live_food(key: String) -> bool:
	return CarryNow.is_live(key)


## The words on the Place button: what it places and, in the game, what that costs.
func place_text() -> String:
	var t := str(Households.cfg.services[place_kind].name)
	t += " (%s)" % PlaceRules.price_words(place_kind, PlaceRules.picked(place_kind))
	return t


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
	market_at = 0
	popup_at = null
	terraces().picked = 0
	if picker:
		picker.visible = false
		for nm in ["DockCard", "HomeCard", "StoreCard", "TradeCard"]:                      # UI1, UI3, UI4: closed, nothing of the new cards is left to work anything out
			var big := picker_box.get_node_or_null(nm)
			if big != null:
				picker_box.remove_child(big)
				big.queue_free()
	_draw_preview()


## O17: the height a building's card may take: the window, less what the house functions stand higher than a row.
func _card_room() -> float:
	var more: float = game_ui.menu_extra() if game_ui else 0.0
	return get_viewport().get_visible_rect().size.y - more - (float(GameUI.cfg.speed.plate) if more > 0.0 else 0.0)   # (it may have to start under the clock)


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
		if picker_box.has_node("StoreCard") or picker_box.has_node("TradeCard"):   # UI4, TRADE1
			return
		if picker_box.has_node("DockCard"):                       # UI1: so does the dock's; it looks for itself whether its dock still stands
			return
		if carrier_open.is_empty():                              # RC5: a carrier's card stays open when the town is worked out again
			picker.visible = false
		return
	terraces().picked = 0                                    # K7
	carrier_open = {}
	picker_box.custom_minimum_size.x = 0
	popup_at = Vector3(h.c.x, lane_y_at(h.m) + 3.0, h.c.y) if h.has("c") else _g3(h.m, 3.0)
	popup_half = maxf(float(h.get("w", 8.0)), float(h.get("d", 8.0))) * 0.5 + 1.0
	# UI3: at the left of the screen (GameUI puts it there and moves the view when it lies over the house)
	picker.set_anchors_preset(Control.PRESET_TOP_LEFT)
	picker.grow_horizontal = Control.GROW_DIRECTION_END
	picker.grow_vertical = Control.GROW_DIRECTION_END
	_card_for = house_id(h)
	var first := not picker_box.has_node("HomeCard")
	HomeCard.open(self, picker_box, h)
	if first:                                                # (after it: the store's or the dock's card, closed by it, puts the frame back)
		picker.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	picker.visible = true
	picker.reset_size()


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
	popup_at = Vector3(mid.x, Terraces.top_of(w) + 1.0, mid.y)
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
	var grows := {} if Terraces.under_way(w) else Terraces.growing(w)      # GROW1: how far it is, as a picture
	if not grows.is_empty():
		GrowthBar.make(picker_box, str(w.crop), grows, 300.0)
	var crops := HBoxContainer.new()                           # what grows on it: the one that does is lit, another is planted at a click
	picker_box.add_child(crops)
	for kind in Terraces.cfg.crops.order:
		var K := Terraces.crop_of(str(kind))
		var cb := _button(crops, str(K.name), GameUI.wrap_tip(TerraceTool.tip(str(kind))), func():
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


## UI1: is this the town's dock (or its first pier or quay, H2), whose card has the pages Boats, Routes and New town?
func is_dock_card(s: Dictionary) -> bool:
	return (str(s.kind) == "dock" or (str(s.kind) in ["pier", "quay"] and is_same(_dock_of(int(s.get("town", 0))), s))) and not s.has("site")


## A3: a town with no dock that may send by gozzo from its beach (s = its well).
func sends_from_beach(s: Dictionary) -> bool:
	Routes.ready()
	return not s.has("site") and bool(Routes.cfg.on) and Routes.beach_rule() and _dock_of(int(s.get("town", 0))) == null and Towns.ids().size() > 1


## UI1: the dock card, or the same card for a town without a dock (s = null).
func open_dock_card(s, tid: int) -> void:
	terraces().picked = 0                                    # K7
	carrier_open = {}
	_card_for = ""
	for c in picker_box.get_children():
		picker_box.remove_child(c)
		c.queue_free()
	picker_box.custom_minimum_size.x = 0
	dock_box = ""
	var plain := picker.get_theme_stylebox("panel")
	picker.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	Households.ready()
	Routes.ready()
	if Towns.active != tid:
		show_town(tid)                                         # the top bar shows the town of the thing clicked (F1); UI5: 12 ms, so only when it is another town
	var at: Vector2 = s.at if s != null else Towns.book(tid).at
	popup_at = Vector3(at.x, height(at.x, at.y) + 2.0, at.y)
	picker.set_anchors_preset(Control.PRESET_TOP_LEFT)
	picker.grow_horizontal = Control.GROW_DIRECTION_END
	picker.grow_vertical = Control.GROW_DIRECTION_END
	DockCard.open(self, picker_box, s, tid).tree_exiting.connect(func() -> void: picker.add_theme_stylebox_override("panel", plain))
	picker.visible = true
	picker.reset_size()


## UI6: the dock card of a town, on its New town page.
func open_new_town(tid: int, dock = null) -> void:
	if tool != "select":
		set_tool("select")
	dock_tab = "found"
	open_dock_card(dock if dock != null and services.any(func(s): return is_same(s, dock)) else _dock_of(tid), tid)


## UI4: the store house's own card (scripts/cards/store_card.gd); the dockhouse, a store too, has the same.
func open_store_card(s: Dictionary) -> void:
	picked = null                                            # (the house card, if it was open, is closed)
	terraces().picked = 0
	carrier_open = {}
	_card_for = ""
	for c in picker_box.get_children():
		picker_box.remove_child(c)
		c.queue_free()
	picker_box.custom_minimum_size.x = 0
	var plain := picker.get_theme_stylebox("panel")
	picker.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	Households.ready()
	if Towns.active != int(s.get("town", 0)):
		show_town(int(s.get("town", 0)))
	popup_at = Vector3(s.at.x, height(s.at.x, s.at.y) + 2.0, s.at.y)
	picker.set_anchors_preset(Control.PRESET_TOP_LEFT)
	picker.grow_horizontal = Control.GROW_DIRECTION_END
	picker.grow_vertical = Control.GROW_DIRECTION_END
	var card: Control = TradeCard.open(self, picker_box, s) if str(s.kind) == "trade_post" else StoreCard.open(self, picker_box, s)
	card.tree_exiting.connect(func() -> void: picker.add_theme_stylebox_override("panel", plain))
	picker.visible = true
	picker.reset_size()


## The pop-up for a placed building (U1): what it is, whom it serves, and a button to delete it.
func _fill_service_popup(s: Dictionary) -> void:
	if picker == null:
		return
	if StoreRules.on() and StoreRules.is_kind(str(s.kind)) and not s.has("site") and LiveFish.on() and LiveFish.towns.has(int(s.get("town", 0))):   # UI4
		open_store_card(s)
		return
	if str(s.kind) == "trade_post" and not s.has("site") and Towns.on:   # TRADE1: a card of its own (scripts/cards/trade_card.gd)
		open_store_card(s)
		return
	if is_dock_card(s):                                        # UI1: a card of its own (scripts/cards/dock_card.gd)
		open_dock_card(s, int(s.get("town", 0)))
		return
	if well_tab == 3 and Towns.is_well(str(s.kind)) and sends_from_beach(s):   # A3, UI1: the town card's Boats tab
		well_tab = 0
		dock_tab = "routes"
		open_dock_card(null, int(s.get("town", 0)))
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
	body.text = "Serves: %s" % Households.serves(str(s.kind)) if not Households.for_looks(str(s.kind)) else HouseFacts.cap(Households.serves(str(s.kind)))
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
		var N := Founding.needs(int(s.site.get("level_stone", 0)))
		body.text = "The site of a new town.\nStone: %d of %d brought.%s Coin: %d of %d brought." % [int(s.site.stone), int(N.stone), (" Wood: %d of %d brought." % [int(s.site.get("wood", 0)), int(N.wood)]) if int(N.wood) > 0 else "", int(s.site.coin), int(N.coin)]
		if Founding.store_words() != "":                         # START1
			body.text += "\n" + Founding.store_words().trim_prefix(". ") + "."
		if int(s.site.get("level_stone", 0)) > 0:               # L1
			body.text += "\nThe ground slopes here: levelling the piazza takes %d of that stone." % int(s.site.level_stone)
		var fbk := Towns.book(int(s.site.get("from", 0)))
		if bool(s.site.get("boat", false)):                      # J3
			var onway := Voyages.list.filter(func(v): return (v.site as Vector2).distance_to(s.at) < 0.5)
			body.text += "\nIts goods come by boat from %s." % str(fbk.name)
			for v in onway:
				body.text += "\n%s: %s. %s." % ["Loading" if Voyages.waits(v) else "On its way", Voyages.words(str(v.boat), v.cargo, int(v.settlers)), "It sails when all of it is on the quay" if Voyages.waits(v) else "There " + SeaSpeed.there(Coin.clock, float(v.secs) - float(v.gone))]
			var routed := Routes.list.filter(func(r): return int(r.to) == int(s.get("town", -1)))   # N37
			for r in routed:
				body.text += "\n" + route_lines(r, town_names())
			if onway.is_empty() and routed.is_empty():
				body.text += "\nNo boat is on its way. Send boats from %s." % str(fbk.name)
			body.text += "\nWhen it has everything the well and piazza are built, and the settler families the boats brought move here."
		elif true:
			body.text += "\nEach rent day carriers bring up to %d stone, %d wood and %d coin from %s along the lanes." % [int(F.stone_per_day), int(F.wood_per_day), int(F.coin_per_day), str(fbk.name) if str(fbk.name) != "" else "the old town"]
			if not site_connected(s):
				body.text += "\nNO LANE joins this site to that town, so nothing can be carried. Draw one with Roads."
			else:                                                 # START1: what it has none of, and who brings it
				for g in Founding.lacking(s.site, fbk.stock, int(fbk.purse)):
					body.text += "\n" + str(F.words["no_" + g])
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
			"built out from the shore" if str(s.get("from", "shore")) == "shore" else "built out from a breakwall" if str(s.from) == "wall" else "built out from a dock or pier",
			float(hb.metres), "the dock and " if docks > 0 else "", int(hb.piers), "" if int(hb.piers) == 1 else "s",
			("\nIt cost %s; deleting it gives %s back." % [Piers.price(s.paid), Piers.price(Piers.back(s.paid, float(Coin.cfg.refund_share)))]) if s.has("paid") else ""]
	if s.kind == "pier" and berths_on and land == "island":   # H2
		docks_by_town()
		body.text += "\n" + berth_words(int(s.get("town", 0)))
	if str(s.kind) == "quay" and s.has("poly"):                # Q3
		body.text = "A stone quay, %.0f m along the water, %.0f m² of paving. %s%s" % [Quay.length(s.pts), float(s.area), moorings().room_words(quays().hosts(s)),
			("\nIt cost %s; deleting it gives %s back." % [Piers.price(s.paid), Piers.price(Quay.back(s.paid, float(Coin.cfg.refund_share)))]) if s.has("paid") else ""]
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
	for gd in (Gardens.list if s.has("own_plot") else []):    # VEG1: the garden on its plot
		if gd.cottage and (gd.m.of as Vector2).distance_squared_to(s.at) < 0.01:
			_picture_lines(garden_lines(gd), "GardenLine", Gardens.words("size") % roundi(float(gd.area)))
	if str(s.kind) == Goats.KIND and s.has("own_plot") and not s.has("site"):      # GOAT1
		body.text = ""
		_picture_lines(goat_lines(s), "GoatLine", Goats.words("tip") % roundi(float(s.own_plot.area)))
	if s.has("pools"):                            # O14
		body.text = ""
		_picture_lines(salts().card(s), "SaltLine", SaltTool.say("card_tip"))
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
		body.text += "\n" + (Calm.words(calm_at(cq)) if str(s.kind) != "breakwall" else Calm.wall_words(wall_calm(s)))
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
			var sb := Towns.book(int(s.get("town", 0)))         # O12: his table, not the building's own
			var me := Choices.name_at("store", s.at)
			var other := Choices.name_at("stall", sv.at)
			Choices.set_stop(sb, me, other, not Choices.stops(sb, me, other))
			refresh(false)
			live_replan(int(s.get("town", 0)))                   # RC4: at once
			_fill_service_popup(s)), bool(l.on))
		lb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		lb.text = " %s  %s, %d m by lane%s " % ["»" if l.on else " ", str(Households.cfg.services[sv.kind].name).capitalize(), int(round(float(l.effort))), store_link_words(store_mine, l)]
		lb.name = "Supply_%d" % int(l.stall)
	if s.has("site") and bool(s.site.get("boat", false)) and not HarbourSite.is_one(s) and not site_wants_left(int(s.get("town", 0))).is_empty():   # J3, UI6: more boats for this site
		var by := int(s.site.get("from", 0))
		if _dock_of(by) != null:
			var sb := GameUI.style_button(_button(picker_box, " %s " % str(Founding.cfg().how.send), "The dock's New town page opens with this place.", func():
				for q in FoundFleet.spots(self, by):
					if int(q.site) == int(s.town):
						fleet_plan = {}
						FoundFleet.choose(self, by, q)
						open_new_town(by)
						return))
			sb.name = "SendBoat"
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
			if RealCarry.on and bool(RealCarry.cfg.handcart.on):   # HC1
				said.text += " With sack trucks %d a trip, up to %d a day; where only steps lead, %d by hand." % [LiveFish.load_of("handcart"), Haul.crane(lv) * LiveFish.load_of("handcart") / LiveFish.load_of("person"), LiveFish.load_of("person")]
		picker_box.add_child(said)
		if lv < LV.size():
			var c := int(LV[lv].coin)
			var st := int(LV[lv].stone)
			var hits := str(dockhouse_bigger(s).hits)                # FIX1
			var can := (Coin.purse >= c and int(Trades.stock.get("stone", 0)) >= st) and hits == ""
			var ub := GameUI.style_button(_button(picker_box, " Raise to level %d (%d coin + %d stone) " % [lv + 1, c, st], "A bigger dockhouse with more cranes: at level %d its own workers carry %d units a day." % [lv + 1, Haul.crane(lv + 1)] if Haul.docks_on else "A bigger dockhouse with more cranes. Only the look changes (Docks matter is off).", func():
				raise_dockhouse(s)
				_fill_service_popup(s)))
			ub.name = "RaiseLevel"
			ub.disabled = not can
			if hits != "":
				ub.tooltip_text = no_room_words(hits)
	if s.kind == "boatyard" and not s.has("site"):             # the free upgrade to the level 2 look (Z3)
		var bsaid := GameUI.style_label(Label.new(), "text")
		bsaid.text = "Level %d look." % (2 if int(s.get("level", 1)) >= 2 else 1)
		picker_box.add_child(bsaid)
		if int(s.get("level", 1)) < 2:
			var bb := GameUI.style_button(_button(picker_box, " Upgrade to level 2 (free) ", "A bigger workshop with a half-built tartana. Free, looks only (boats are built as before), and it cannot be undone.", func():
				raise_boatyard(s)
				_fill_service_popup(s)))
			bb.name = "RaiseBoatyard"
	if s.kind == "lighthouse" and not s.has("site"):           # LH1: is it lit, and by whom
		LighthouseView.ready()
		var K := Lighthouse.keeper(self, s)
		var W: Dictionary = LighthouseView.cfg.card
		body.text = str(W.lit if not K.is_empty() else W.out)
		var kr := CardKit.row(picker_box, 10)
		kr.name = "Keeper"
		CardKit.picture(kr, CardKit.mark("light", "gold" if not K.is_empty() else "quiet", 44), 44)
		CardKit.picture(kr, "families", 40, 1.0 if not K.is_empty() else 0.4)
		CardKit.label(kr, str(W.keeper) % HomeFacts.surname(house_id(K), HomeFacts.first_floor(self, house_id(K))) if not K.is_empty() else str(W.nobody), 20, "800", "ink" if not K.is_empty() else "bad")
	if s.kind == "lighthouse":                                 # the free upgrade to 19.4 m
		var lsaid := GameUI.style_label(Label.new(), "text")
		lsaid.text = "%s m tall." % ("19.4" if int(s.get("level", 1)) >= 2 else "12")
		picker_box.add_child(lsaid)
		if int(s.get("level", 1)) < 2:
			var lb := GameUI.style_button(_button(picker_box, " Upgrade to 19.4 m (free) ", "Raise the tower to its full height. Free, and it cannot be lowered again.", func():
				raise_lighthouse(s)
				_fill_service_popup(s)))
			lb.name = "RaiseLighthouse"
	var other_tab: bool = soon() and picker_box.find_child("WellCard", true, false) != null      # (tool stops: what is on a tab that is not open is not made: a press on its tab fills the card anew)
	if Towns.is_well(str(s.kind)) and not s.has("site") and not (other_tab and well_tab != 1):   # G8: spend a development point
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
		var has_part := part.get_child_count() > 0 or other_tab and well_tab != 1 and (Towns.cfg.perks.list as Array).any(func(pk) -> bool: return (Towns.book(int(s.get("town", 0))).get("perks", []) as Array).has(pk.id) or int(Towns.book(int(s.get("town", 0))).get("points", 0)) >= 1)
		parts.append(part if has_part else null)
		var mpart: VBoxContainer = null
		var market_fit: FitScroll = null
		if Market.on and not s.has("site"):            # A1: the Market tab: the most each good may sell in a day
			mpart = VBoxContainer.new()
			mpart.name = "MarketPart"
			mpart.add_theme_constant_override("separation", 6)
			if not other_tab or well_tab == 2:
				var goods := VBoxContainer.new()                  # FIT1: many goods: the list scrolls, Close stays in sight
				goods.add_theme_constant_override("separation", 6)
				market_fit = FitScroll.between(mpart, goods)
				var bar := market_fit.get_v_scroll_bar()
				var keep := [market_at]
				bar.changed.connect(func() -> void:
					if int(keep[0]) > 0 and bar.max_value > bar.page:
						bar.value = keep[0]
						keep[0] = 0)
				bar.value_changed.connect(func(v: float) -> void: market_at = int(v))
				HouseCard.market(self, int(s.get("town", 0)), goods, func():
					refresh(false)                                      # the town's day is worked out again with the new cap
					_fill_service_popup(s))
			wc.add_child(mpart)
		parts.append(mpart)
		var bpart: VBoxContainer = null
		if sends_from_beach(s):   # A3: a town with no dock sends by gozzo from its beach
			bpart = VBoxContainer.new()                           # (UI1: its tab opens the routes card, below)
			wc.add_child(bpart)
		parts.append(bpart)
		if parts[well_tab if well_tab < parts.size() else 0] == null:
			well_tab = 0
		if has_part or mpart != null or bpart != null:
			if has_part:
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
					market_at = 0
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
		if market_fit != null:
			market_fit.fit(_card_room() - float(GameUI.cfg.sizes.bar_height) - float(GameUI.cfg.speed.plate) - HouseCard.bottom_reserve() - 32.0 - picker_box.get_combined_minimum_size().y + market_fit.get_combined_minimum_size().y)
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
	body.text = HarbourSite.card(s.site, str(Households.cfg.services[s.kind].name), str(b.name) if str(b.name) != "" else "the town", HarbourSite.left_words(s))
	picker_box.add_child(body)
	_carry_rows(s)
	GameUI.style_button(_button(picker_box, " Delete (%s back) " % _back_words(s), "Gives it up; part of what was put in so far comes back.", func():
		ask_remove(s.at, s, close_picker))).name = "DeleteThis"
	GameUI.style_button(_button(picker_box, " Close  (Esc) ", "Close this.", close_picker))
	picker.visible = true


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


## VEG1: the card of a vegetable garden: what it gives, who tends it, where it goes.
func open_garden(g: Dictionary) -> void:
	if picker == null:
		return
	carrier_open = {}
	picker.add_theme_stylebox_override("panel", GameUI.panel_style(true))
	picker_box.custom_minimum_size.x = 0
	_card_for = ""
	for c in picker_box.get_children():
		picker_box.remove_child(c)
		c.queue_free()
	terraces().picked = 0
	popup_at = Vector3(g.at.x, float(g.y) + 1.0, g.at.y)
	popup_half = 3.0
	picker.set_anchors_preset(Control.PRESET_TOP_LEFT)
	picker.grow_horizontal = Control.GROW_DIRECTION_END
	picker.grow_vertical = Control.GROW_DIRECTION_END
	var title := GameUI.style_label(Label.new(), "heading")
	title.text = Gardens.words("title")
	picker_box.add_child(title)
	_picture_lines(garden_lines(g), "GardenLine", Gardens.words("size") % roundi(float(g.area)))
	_button(picker_box, "Close", "", close_picker)
	picker.visible = true


## The same as lines with a picture: [{"icon", "words", "bad"}].
func garden_lines(g: Dictionary) -> Array:
	var season := SaltPans.season(maxi(1, Records.today))
	var n := Gardens.rate(float(g.area), season)
	var home := str(g.home)
	var out := [{"icon": Gardens.good(), "words": "%s: %s" % [Gardens.words("rate" if NewTime.on else "rate_day"), Chain.num(n) if home != "" else "0"], "bad": home == ""}]
	if home == "":
		out.append({"icon": "families", "words": Gardens.words("empty" if g.cottage else "nobody"), "bad": true})
		return out
	out.append({"icon": "families", "words": "%s %s" % [Gardens.words("tended"), HomeFacts.surname(home, 0)], "bad": false})
	var most := Gardens.houses_of(float(g.area))
	if most > 0:                                               # DEMO-VEG: the houses near that count it as one kind of food, of how many it could
		out.append({"icon": "home", "words": Gardens.words("helps") % [(g.get("helps", []) as Array).size(), most], "bad": false, "tip": Gardens.words("helps_tip")})
	if float(Gardens.cfg.seasons[season]) < 1.0:
		out.append({"icon": "stuck", "words": Gardens.words("winter"), "bad": false})
	if n > 1.0:
		var sold := false                                      # (does any of it reach a stall or a store house?)
		for tr in trade_by.get(int(g.town), {}).get("trips", []):
			sold = sold or str(tr.id) == home and str(tr.good) == Gardens.good() and not tr.has("home")
		out.append({"icon": "lemon_stall", "words": Gardens.words("sells" if sold else "no_stall"), "bad": not sold})
	return out


## GOAT1: a goat pen's card: its goats, whose they are, and the cheese.
func goat_lines(s: Dictionary) -> Array:
	var tid := int(s.get("town", 0))
	var houses: Array = plots.houses.filter(func(h): return h.kind != "annex" and str(h.get("use", "home")) == Goats.TRADE and int(h.get("town", 0)) == tid).map(func(h):
		return {"id": house_id(h), "at": h.m, "function": Goats.TRADE, "home_floors": int(h.get("families", 1))})
	var id := Goats.worker(s, houses)
	var n := Goats.crates(Goats.goats_of(s))
	return [{"icon": Goats.KIND, "words": Goats.words("goats") % Goats.goats_of(s), "bad": false},
		{"icon": "families", "words": "%s %s" % [Goats.words("tended"), HomeFacts.surname(id, 0)] if id != "" else Goats.words("nobody"), "bad": id == ""},
		{"icon": Goats.TRADE, "words": "%s: %s" % [Goats.words("rate" if NewTime.on else "rate_day"), Chain.num(n) if id != "" else "0"], "bad": id == ""}]


## Lines of a card with a small picture before each: [{icon, words, bad}].
func _picture_lines(lines: Array, called: String, tip: String) -> void:
	for ln in lines:
		var row := HBoxContainer.new()
		row.name = called
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.tooltip_text = str(ln.get("tip", tip))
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
		elif not Trades.growing(use, h.get("near", {})).is_empty():      # GROW1
			one = str(P.works_waits) % job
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
				if WhyGo.new_here(LT, fk) and services.any(func(s): return int(s.get("town", 0)) == tid and HomeFacts.kinds_for("food", "").has(str(s.kind))):   # WHY2: there is one: they came after the day's shopping was planned
					WhyGo.ready()
					two = str(WhyGo.cfg.words.new)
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
	var gd := Gardens.of_home(id)                             # VEG1: the garden it tends beside its trade
	if not gd.is_empty():
		for ln in garden_lines(gd):
			if str(ln.icon) != "families" and str(ln.icon) != "home":
				fn.append({"label": Gardens.words("made") if str(ln.icon) == Gardens.good() else "", "good": str(ln.icon), "words": str(ln.words)})
	if use == PressYard.USE:                                  # O2
		var L2: Array = presses().load_of(tid)
		fn.append({"label": str(PressYard.cfg.words.presses), "words": str(PressYard.cfg.words.presses_n) % L2})
	for y in trade_by.get(tid, trade).get("why", []):          # K7: why he stands idle, if he does
		if str(y.get("id", "")) == id and str(y.get("reason", "")) == "enough":   # O8, O9: the town holds enough: they rest
			var lies := rest_words(y, tid)                         # WHY2: "14 firewood in town: enough" was not true while families froze for want of a wood store
			if not lies.is_empty():
				fn.append({"label": str(Fw.rests), "how": str(y.how), "good": str(y.good), "words": str(lies.words), "go": lies.go})
				break
			fn.append({"label": str(Fw.rests), "how": str(y.how), "good": str(y.good), "words": str(Fw.rests_all) % [int(y.held), str(y.name)] if str(y.how) == "all" else (str(Fw.rests_some) % [int(y.n), int(y.of), int(y.held), str(y.name)] if str(y.how) == "rest" else str(y.words))})
			break
		if str(y.get("id", "")) == id and str(y.get("reason", "")) in ["growing", "young"]:      # GROW1
			var near_: Dictionary = h.get("near", {})
			var kind_ := str(Trades.cfg.trades[use].near)
			var g: Dictionary = {"bears": 0.0, "left": Trades.growing(use, near_).get("left", 0)} if str(y.reason) == "growing" else (near_.get("part", {}) as Dictionary).get(kind_, {"left": 0})
			fn.append({"label": str(Fw.grows), "words": TerraceTool.grow_words(kind_, g), "growth": Terraces.growth(kind_, Records.today - Terraces.age_at(kind_, g)), "crop": kind_})
			break
		if str(y.get("id", "")) == id and not bool(y.get("soft", false)) and str(y.get("words", "")) != "":
			fn.append({"label": str(Fw.idle), "words": HouseFacts.cap(str(y.words)) + "."})
			break
	return {"people": people, "function": fn, "facts": house_facts(h)}


## WHY2: a maker rests because the town holds enough of what he makes, but nothing in the town sells it, so it only lies here: {"words", "go"}; {} = it is as it says.
func rest_words(y: Dictionary, tid: int) -> Dictionary:
	var kinds := HomeFacts.kinds_for("", str(y.good))
	if kinds.is_empty() or services.any(func(s): return int(s.get("town", 0)) == tid and kinds.has(str(s.kind)) and not s.has("site")):
		return {}
	WhyGo.ready()
	var k := WhyGo.seller(self, "", str(y.good))
	if k == "":
		return {}
	return {"words": str(WhyGo.cfg.rests.door) % [int(y.get("held", 0)), str(y.get("name", y.good)), WhyGo.place_name(k)], "go": {"do": "place", "kind": k, "at": null} if service_order().has(k) else {}}


## House card run HC1: the walking effort between two spots, along the lanes where they join them (as the tracking
## arrows measure it): metres plus climb.
## NAN: that way is not found yet; the card asks again when it is (when_known).
func walk_effort(a: Vector2, b: Vector2) -> float:
	if late(a, b):
		return NAN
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
		top_words = capped_words(id)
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
			if str(L.house).get_slice("#", 0) == id and not ((L.get("own", []) as Array).is_empty() and (L.get("gave", []) as Array).is_empty()) and ate.split(", ").has(str(L.get("good", "fish")).replace("_", " ")):
				inp.larder["own"] = str(L.get("good", "fish")).replace("_", " ")
	# --- the walks: to work, to the piazza, to the well
	var walks := []
	var wp := work_place(h)
	if not wp.is_empty():
		walks.append({"key": "work", "name": str(wp.name), "effort": walk_effort(h.m, wp.at), "limit": -1.0})
	elif Trades.no_ground(use, h.get("near", {})):             # K7: a grower whose terrace is gone
		walks.append({"key": "work", "name": str(NC.words.lack_ground.growing) if not Trades.growing(use, h.near).is_empty() else str(NC.words.lack_ground[Trades.lack(use, h.near).why]) if not Trades.lack(use, h.near).is_empty() else str(NC.words.no_ground) % [str(Households.cfg.services[SaltPans.KIND if use == "salt_worker" else Goats.KIND].name) if use in ["salt_worker", Goats.TRADE] else Terraces.crop_of(str(Trades.cfg.trades[use].near)).what, int(Trades.cfg.trades[use].near_within)], "effort": INF, "limit": -1.0, "idle": Trades.growing(use, h.near).is_empty()})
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
		var now: Array = Households.asks(level)
		var nn := []
		var work: Dictionary = trade_by.get(tid, trade)
		for need in Households.asks(level + 1):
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
					if Gardens.helps_house(house_id(h)) and int(work.get("goods", {}).get(Gardens.good(), {}).get("sold", 0)) + int(work.get("goods", {}).get(Gardens.good(), {}).get("own", 0)) <= 0:
						kinds += 1                                       # DEMO-VEG: its vegetable plot is one kind
					if kinds >= int(N.kinds):
						state = "in_reach"
				elif bool(c.get("supplied", false)) and bool(c.get("staffed", false)) and bool(c.get("exists", true)):
					state = "in_reach"
			else:
				var best := INF
				for s in services:
					if (N.get("from", []) as Array).has(str(s.kind)) and not s.has("site") and int(s.get("town", 0)) == tid:
						var e := walk_effort(h.m, s.at)
						if is_nan(e):
							state = "late"
						else:
							best = minf(best, e)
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
			if Trades.growing(use, h.get("near", {})).is_empty():     # (GROW1: nothing yet)
				gives.goods[str(T.good).replace("_", " ")] = (Trades.supplies(use, h.near) if Trades.planted(use) and h.has("near") else int(T.feeds)) * int(gives.families)      # (O13: half of it on yellow ground)
		var tuna: Dictionary = TunaRun.for_day(Records.today).get("run", {})   # TUNA1: what a tartana brings today, not the everyday 5, while the tuna run
		var ea: Dictionary = Trades.fleet_of(use, level, -1, tuna).get("extra", {})
		var eb: Dictionary = Trades.fleet_of(use, level + 1, -1, tuna).get("extra", {})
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
		t += "\n" + capped_words(id)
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
		t += "\nLevel %d then asks for: %s." % [top_level + 1, ", ".join(PackedStringArray(need_words(Households.asks(top_level + 1))))]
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
