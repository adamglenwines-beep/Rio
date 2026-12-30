class_name DockCard
extends Control
## UI1 (28 Dec 2026): the dock card, after docs/mockups/new-cards/dock-routes.png: one dark card with three pages. This file is what the pages share:
## the frame, the boats along the top, the list, the big button under it, the sea chart, and the strip under the chart. The pages themselves:
## dock_routes.gd (Routes), dock_boats.gd (Boats), dock_found.gd (New town). It lives inside the field's pop-up (picker), so opening, Esc and closing are the
## pop-up's. It is made when it opens and gone when it closes: nothing is worked out in between.
## A town without a dock has it too, from its town card (`dock` is null then): it sends by gozzo from its beach.

var f                                   # the PlotField
var dock                                # the dock, pier or quay it was opened at, or null
var tid := 0
var tab := "routes"
var page: RefCounted                    # has fill() and look()
var list: VBoxContainer                 # the page's lines
var under_list: VBoxContainer           # the page's big button
var chart: SeaChart
var foot: HBoxContainer                 # under the chart
var over: Control                       # boxes over the chart ("New route"), above everything but the box that opens on pointing
var _left: VBoxContainer
var _fleet: HBoxContainer
var _fleet_said := ""
var _next := 0.0


static func open(field, parent: Control, dock_, town: int) -> DockCard:
	CardKit.ready()
	var c := DockCard.new()
	c.name = "DockCard"
	c.f = field
	c.dock = dock_
	c.tid = town
	c.tab = str(field.dock_tab)
	var D: Dictionary = CardKit.cfg.dock
	c.custom_minimum_size = Vector2(float(D.width), float(D.height))
	c.set_meta(&"hover_host", true)
	parent.add_child(c)
	c._build()
	return c


func close() -> void:
	f.close_picker()


## UI6: without the boats along the top (a page that has its own).
func bare_left() -> void:
	_fleet.visible = false
	(_left.get_child(1) as Control).visible = false


## Another page, or the same one anew. UI6: New town with no place chosen yet goes to choose one at once.
func go(to: String) -> void:
	if to == "found" and bool(Founding.cfg().on) and bool(Towns.book(tid).founded) and not FoundFacts.still_good(f, tid):
		f.dock_tab = to
		SpringPick.begin(f, tid, dock)
		return
	f.dock_tab = to
	tab = to
	f.dock_box = ""
	_build()


func title() -> String:
	var b := Towns.book(tid)
	var what: String = CardKit.say("beach") if dock == null else str(Households.cfg.services[dock.kind].name)
	return str(CardKit.say("title")) % [str(b.name) if str(b.name) != "" else "", what]


func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	page = null
	_fleet_said = ""
	var D: Dictionary = CardKit.cfg.dock
	var tabs := []
	for t in ["boats", "routes", "found"] if dock != null else ["boats", "routes"]:
		tabs.append([t, CardKit.say("tabs." + t)])
	if dock == null and tab == "found":
		tab = "routes"
	var F := CardKit.frame(Vector2(float(D.width), float(D.height)), title(), tabs, tab, go, close)
	(F.root as Control).set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(F.root)
	for t in F.tabs:
		(F.tabs[t] as Button).name = "DockTab_" + str(t)
	var body: Control = F.body
	var wide := HBoxContainer.new()
	wide.set_anchors_preset(Control.PRESET_FULL_RECT)
	wide.add_theme_constant_override("separation", 0)
	body.add_child(wide)
	var lp := PanelContainer.new()
	lp.custom_minimum_size.x = float(D.list)
	lp.add_theme_stylebox_override("panel", CardKit.box_style("list", "", 0, 20))
	wide.add_child(lp)
	_left = CardKit.column(lp, 14)
	_fleet = CardKit.row(_left, 8)
	_fleet.name = "Fleet"
	CardKit.rule(_left)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_left.add_child(sc)
	list = CardKit.column(sc, 4)
	list.name = "List"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	under_list = CardKit.column(_left, 0)
	var rp := CardKit.column(wide, 0)
	chart = SeaChart.new()
	chart.custom_minimum_size = Vector2(float(D.map[0]), float(D.map[1]))
	rp.add_child(chart)
	var fp := PanelContainer.new()
	var fs := CardKit.box_style("foot")
	fs.content_margin_left = 20
	fs.content_margin_right = 20
	fp.add_theme_stylebox_override("panel", fs)
	fp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fp.custom_minimum_size.x = float(D.map[0])
	rp.add_child(fp)
	foot = CardKit.row(fp, 14)
	foot.name = "Foot"
	over = Control.new()
	over.name = "Over"
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(over)
	match tab:
		"routes": page = DockRoutes.new(self)
		"boats": page = DockBoats.new(self)
		_: page = DockFound.new(self)
	_said_top()
	page.fill()


static func clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0 or page == null or not is_visible_in_tree() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):   # (UI5: never made anew in the middle of a click: the button would be gone before it is let go)
		return
	_next = float(CardKit.cfg.dock.look_s)
	if (dock != null and not f.services.any(func(s): return is_same(s, dock))) or not Towns.ids().has(tid):   # it was pulled down
		close()
		return
	_said_top()
	if page.look():                                           # UI5: made anew under a mouse that lies still: what it points at says its word again
		_point_again.call_deferred()


var _mouse := Vector2(-1, -1)            # where the mouse was last

func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_mouse = e.position


func _point_again() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame                            # (the new rows are laid out first)
	if is_inside_tree() and is_visible_in_tree() and get_global_rect().has_point(_mouse):
		var e := InputEventMouseMotion.new()
		e.position = _mouse
		e.global_position = _mouse
		get_viewport().push_input(e, true)


## Free and owned boats of each kind, and the berths in use.
func _said_top() -> void:
	var F := DockFacts.fleet(f, tid)
	var B := {}
	if dock != null and f.berths_on and f.land == "island":
		B = f.berths_of(tid)
	var now := str([F, B])
	if now == _fleet_said:
		return
	_fleet_said = now
	clear(_fleet)
	for b in F:
		var c := _count(str(b.kind), "" if int(b.all) < 0 else str(int(b.free)), "" if int(b.all) < 0 else str(int(b.all)), int(b.all) != 0)
		c.name = "Fleet_" + str(b.kind)
		CardKit.tip(c, CardKit.say("free") % CardKit.say("boats." + str(b.kind)))
	if dock != null:
		var c := _count("berths", str(mini(int(B.used), int(B.total))) if not B.is_empty() else "", str(int(B.total)) if not B.is_empty() else "", true, func() -> void:
			f.dock_box = "" if str(f.dock_box) == "here" else "here"
			_here())
		c.name = "Fleet_berths"
		CardKit.tip(c, CardKit.say("berths"))
	_here()


func _count(picture: String, n: String, of: String, has: bool, action := Callable()) -> Button:
	var b := CardKit.bare(_fleet, "", action, StyleBoxEmpty.new(), CardKit.box_style("over") if action.is_valid() else null)
	b.custom_minimum_size = Vector2(124, 64)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if action.is_valid() else Control.CURSOR_ARROW
	var h := CardKit.row(b, 6)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 6
	CardKit.picture(h, picture, 56, 1.0 if has else 0.5)
	if n != "":
		var t := CardKit.row(h, 0)
		CardKit.label(t, n, 25, "800")
		CardKit.label(t, " / " + of, 18)
	return b


## The dock itself: its berths, how calm its water is, what lies there and comes there, and Delete. Opened at the picture of the berths.
func _here() -> void:
	var old := over.get_node_or_null("Here")
	if old != null:
		over.remove_child(old)
		old.queue_free()
	if str(f.dock_box) != "here" or dock == null:
		return
	var s: Dictionary = dock
	var v := CardKit.over_box(over, "Here", str(Households.cfg.services[s.kind].name).capitalize(), 420.0, func() -> void:
		f.dock_box = ""
		_here())
	v.add_theme_constant_override("separation", 6)
	var p := v.get_parent() as Control
	p.position = Vector2(596, 78)
	if f.berths_on and f.land == "island":
		var B: Dictionary = f.berths_of(tid)
		var h := CardKit.row(v, 6)
		CardKit.label(h, CardKit.say("here.deep"), 20, "500", "quiet")
		CardKit.spacer(h)
		for k in B.by:                                           # berths deep enough for each kind
			CardKit.picture(h, str(k), 40, 1.0 if int(B.by[k]) > 0 else 0.4)
			CardKit.label(h, str(int(B.by[k])), 20, "800", "ink" if int(B.by[k]) > 0 else "off").custom_minimum_size.x = 24
		CardKit.fact(v, "", CardKit.say("here.deepest"), CardKit.say("here.metres") % Routes._m(float(B.deepest)))
	var CL: Dictionary = Piers.line_of(s, f.dock_length() - Piers.head())
	var lines := PackedStringArray([Calm.words(f.calm_at((CL.at as Vector2) + (CL.dir as Vector2) * (float(CL.len) + float(f.harbour_cfg().berths.off))))])
	if str(s.kind) == "quay" and s.has("poly") and not f.quays().joined(s):   # D3
		lines.append(str(Quay.cfg.words.no_way))
	lines.append_array(f.track_trip_words(s.at, str(Households.cfg.services[s.kind].name)))
	for t in lines:
		var l := CardKit.label(v, str(t), 18, "500", "ink")
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 380
	var r := CarryRows.building(v, f, tid, f.haul_spot(tid), f.services.find(s), "", true)
	r.fit = func() -> void: p.reset_size()
	if f.lockable(str(s.kind)):
		f.mule_lock_row(v, tid, Carrying.key_service(s.at), _here)
	var d := CardKit.row(v, 10)
	CardKit.label(d, "%s: %s" % [CardKit.say("here.back"), f._back_words(s)], 18, "500", "quiet")
	CardKit.spacer(d)
	CardKit.small(d, "DeleteThis", CardKit.say("here.delete"), func() -> void: f.ask_remove(s.at, s, f.close_picker), "bad").custom_minimum_size.y = 42
	p.reset_size()


## The towns for the chart; `lit` = one that is picked.
func towns(more := []) -> Array:
	var names: Dictionary = f.town_names()
	var out := []
	var building: Dictionary = f.town_sites()
	for t in names:
		if int(t) == tid or Towns.ids().has(int(t)) or building.has(int(t)):
			out.append({"id": int(t), "at": DockFacts.town_at(f, int(t)), "name": CardKit.say("being_built") % names[t] if building.has(int(t)) else str(names[t]), "here": int(t) == tid, "dashed": building.has(int(t))})
	return out + more


## The part of the sea that is shown, and the islands nobody has been to.
func set_sea(points: Array) -> void:
	chart.picture = f.land == "island"
	if chart.picture:
		chart.shows = SeaChart.rect_of_sea()
		chart.dark = []
		for nm in f.uncharted():
			var S: Dictionary = Island.isles[Island.index_of(str(nm))]
			chart.dark.append({"isle": str(nm), "at": UnknownSea.sign_at(str(nm), chart.shows, 105.0) if UnknownSea.on() else S.at, "half": S.half, "name": DockFacts.isle_words(str(nm)), "lit": false})
		chart.fog = UnknownSea.on() and not chart.dark.is_empty()
		return
	var r := Rect2(points[0].at, Vector2.ZERO)                  # (a test ground: as much as holds its towns)
	for p in points:
		r = r.expand(p.at)
	r = r.grow(80.0 + maxf(r.size.x, r.size.y) * 0.15)
	var k := chart.custom_minimum_size.x / chart.custom_minimum_size.y
	var s := Vector2(maxf(r.size.x, r.size.y * k), 0.0)
	s.y = s.x / k
	chart.shows = Rect2(r.get_center() - s * 0.5, s)
