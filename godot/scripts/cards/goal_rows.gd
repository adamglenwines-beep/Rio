class_name GoalRows
extends VBoxContainer
## GOAL1 (30 Dec 2026): the lines under the goal at the top left: a picture, a few words, and how much there is of what is missing. A click takes the tool in hand or goes there (WhyGo.go). What they say: goal_box.gd.
## Under them, while plots are drawn or approved, the price of the homes against the town's stock. The same price stands over the big hammer (pill).

var ui                                                         # GameUI
var rows := []
var level := {}                                                # GOAL2: the town's next level (GoalBox.level)
var asked := {}                                                # GoalBox: what the finder said last of each need
var _key := ""
var _drawn := ""
var _price_was := ""
var _ms := 0
var price_box: PanelContainer
var by_hammer: PanelContainer                                  # the same, over the big hammer (game_ui.zone_buttons_place puts it there)


func _init() -> void:
	name = "GoalRows"
	add_theme_constant_override("separation", 5)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func words() -> String:
	return str(rows[0].words) if not rows.is_empty() else ""


## Twice a second, and after every click. Why something is missing is asked again only when something changed, or after a few seconds.
func tell() -> void:
	GoalBox.ready()
	var f = ui.field
	var homes: Dictionary = ui.bar_facts.get("homes", {}) if int(ui.bar_facts.get("town", -1)) == Towns.active else {}
	var facts: Dictionary = ui.bar_facts.get("level", {}) if int(ui.bar_facts.get("town", -1)) == Towns.active else {}
	var b := Towns.book()
	var counts: Array = (GoalBox.cfg.needs as Dictionary).keys().map(func(n): return ui._need_count(str(n)))
	var now := str([Towns.active, f.tool, f.place_kind, PlotDraw.version, PlotDraw.drawing.size(), PlotDraw.picked, Play.families(Towns.active), Play.room_by.get(Towns.active, 0), Play.waiting_by.get(Towns.active, 0), f.services.size(),
		f.plots.paths.size(), counts, b.purse, homes.get("need", {}), homes.get("waits", false), b.goal, f.food_at_home(Towns.active), f._steps.is_empty(), facts.get("level", 0), facts.get("wants", []), Records.today])
	if now != _key or Time.get_ticks_msec() - _ms >= int(float(GoalBox.cfg.again_s) * 1000.0):
		_key = now
		_ms = Time.get_ticks_msec()
		level = GoalBox.level(facts)
		rows = GoalBox.rows(f, homes, asked, facts)
		MapLayers.goal_says(rows)                              # RINGS1: what they speak of is marked on the ground
		var as_ := str([level, rows])
		if as_ != _drawn:
			_drawn = as_
			_fill()
	_price()


func _fill() -> void:
	for c in get_children():
		if c != price_box:
			remove_child(c)
			c.queue_free()
	if not level.is_empty():
		_level()
	var i := 0
	for r in rows:
		_row(r, i)
		i += 1
	if price_box != null:
		move_child(price_box, -1)


## Is there anything in the box? (A town at its highest level where nobody goes without has no need of it.)
func any() -> bool:
	return not GoalBox.at_top() or not level.is_empty() or not rows.is_empty() or price_box != null


## GOAL2: how high the town stands, and what its next level still wants: pictures with how many there are and how many it takes. A click opens the town's own panel.
func _level() -> void:
	var W: Dictionary = GoalBox.cfg.level
	var p := PanelContainer.new()
	p.name = "NextLevel"
	var sb := CardKit.box_style("well", "edge", 1)
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(6)
	p.add_theme_stylebox_override("panel", sb)
	add_child(p)
	var v := CardKit.column(p, 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CardKit.pips(v, int(level.level), int(level.of), int(level.of))
	var flow := HFlowContainer.new()
	flow.name = "Wants"
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flow.add_theme_constant_override("h_separation", int(W.gap))
	flow.add_theme_constant_override("v_separation", 2)
	v.add_child(flow)
	for w in level.items:
		_want(flow, w)
	if (level.items as Array).is_empty():                      # (the highest level; or all is there, and the town rises when its families are next counted)
		CardKit.label(flow, str(W.top) % Towns.level_name(int(level.level)) if str(level.name) == "" else str(W.all), int(GoalBox.cfg.text), "800", "good")
	var b := CardKit.bare(p, "Go", func() -> void:
		ui._why_go({"do": "well", "tid": Towns.active}, ""), StyleBoxEmpty.new(), CardKit.box_style("over"))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = GameUI.wrap_tip(str(level.tip)) if str(level.tip) != "" else str(W.tip)


static func _want(parent: Node, w: Dictionary) -> void:
	var W: Dictionary = GoalBox.cfg.level
	var r := CardKit.row(parent, 4)
	r.name = "W_" + str(w.id)
	var pic := CardKit.picture(r, str(w.pic), int(W.pic))
	if str(w.tint) != "":
		pic.self_modulate = Color(str(w.tint))
	if str(w.sign) != "":                                      # (houses at this level or more)
		var l := CardKit.label(pic, str(w.sign), int(W.sign), "800", "gold")
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 6)
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	if str(w.corner) != "":
		var c := CardKit.picture(pic, str(w.corner), int(W.corner))
		c.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	CardKit.label(r, "%d/%d%s" % [int(w.have), int(w.want), str(w.unit)], int(GoalBox.cfg.price_text), "800", "wait").name = "N"


func _row(R: Dictionary, nth: int) -> void:
	var C: Dictionary = GoalBox.cfg
	var go: Dictionary = R.go
	var p := PanelContainer.new()
	p.name = "Goal_" + str(R.id)
	var sb := CardKit.box_style("well", "gold" if bool(R.hand) else ("edge" if not go.is_empty() and nth == 0 else ""), 2 if bool(R.hand) else 1)
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(6)
	p.add_theme_stylebox_override("panel", sb)
	add_child(p)
	var h := CardKit.row(p, 8)
	var pic := str(R.pic)
	CardKit.picture(h, load(pic) if pic.begins_with("res://") else pic, int(C.pic))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	var l := CardKit.label(v, str(R.words) + ("" if go.is_empty() or bool(R.hand) else str(WhyGo.cfg.arrow)), int(C.text), "800" if nth == 0 else "500", "ink" if nth == 0 or not go.is_empty() else "quiet")
	l.name = "Words"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = float(GameUI.cfg.sizes.card_width) - 90.0
	if not (R.need as Dictionary).is_empty():
		goods(CardKit.row(v, 6), R.need)
	if not go.is_empty():
		var b := CardKit.bare(p, "Go", func() -> void:
			ui._why_go(go, ""), StyleBoxEmpty.new(), CardKit.box_style("over"))
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = GameUI.wrap_tip(str(R.tip)) if str(R.tip) != "" else str(WhyGo.cfg.words.tip)
	elif str(R.tip) != "":
		p.tooltip_text = GameUI.wrap_tip(str(R.tip))


## "stone 0/1  wood 0/2": how many there are, how many it takes.
static func goods(r: HBoxContainer, need: Dictionary) -> void:
	for g in need:
		var short := int(need[g][0]) < int(need[g][1])
		CardKit.picture(r, str(g), int(GoalBox.cfg.price_pic))
		CardKit.label(r, "%d/%d" % [int(need[g][0]), int(need[g][1])], int(GoalBox.cfg.price_text), "800", "wait" if short else "good").name = "N_" + str(g)


## What the homes take, as a row of pictures: a home and how many of them are free, then what the others take of what there is. {} or nothing to say: false.
static func price_row(r: HBoxContainer, P: Dictionary) -> void:
	var W: Dictionary = GoalBox.cfg.price
	var px := int(GoalBox.cfg.price_pic)
	var free := int(P.free) if int(P.homes) > 0 else int(P.left)
	if free > 0:
		CardKit.picture(r, "home", px)
		CardKit.label(r, str(W.free) % free, int(GoalBox.cfg.price_text), "800", "good").name = "Free"
	if not (P.need as Dictionary).is_empty():
		CardKit.picture(r, "home", px)
		CardKit.label(r, "%d:" % maxi(1, int(P.homes) - int(P.free)), int(GoalBox.cfg.price_text), "800", "ink").name = "Paid"
		goods(r, P.need)


## The price in the box: while the Plots tool or the approve brush is in hand.
func _price() -> void:
	var on: bool = ui.field.tool in ["zone", "approve", "edit"] and Towns.on and not Towns.wells(ui.field.services).is_empty()
	var P: Dictionary = GoalBox.price(ui.field) if on else {}
	var as_ := str(P)
	if as_ == _price_was:
		return
	_price_was = as_
	if price_box != null:
		remove_child(price_box)
		price_box.queue_free()
		price_box = null
	if by_hammer != null:
		by_hammer.queue_free()
		by_hammer = null
	if P.is_empty():
		return
	price_box = pill(P)
	add_child(price_box)
	if int(P.homes) > 0:
		by_hammer = pill(P)
		by_hammer.visible = false
		ui.add_child(by_hammer)
		ui.move_child(by_hammer, 0)


## A small box with that row; it lies on the screen by itself over the big hammer.
static func pill(P: Dictionary) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "Price"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := CardKit.box_style("plate", "edge", 1)
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(5)
	p.add_theme_stylebox_override("panel", sb)
	price_row(CardKit.row(p, 6), P)
	return p

