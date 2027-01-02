class_name HomeCard
extends SideCard
## UI3 (28 Dec 2026): the house card, after docs/mockups/new-cards/house-ready.png and house-not-ready.png: the kind of house and its level, a picture of the
## house itself with the work picker on it, its families and what each is doing, its needs as round pictures, the bar to upgrade it and what the next level will
## want. Everything else (who works where, the walks, the larder, tax, where goods go, mules, what it is waiting for) is in the box beside it, which is only
## worked out when it opens. What it says comes from HouseFacts (field.card_facts, card_tabs) and HomeFacts; sizes and words: data/cards.json house.
## DEMO-INFO (2 Jan 2027): the most useful of those also stand on the card itself, without pointing: people, tax and the walk to work as chips on the picture, where
## each need comes from and how far, and what the upgrade still lacks as have/need (data/cards.json house.facts).
## It lives in the field's pop-up. While it is open it looks twice a second at what changes by itself; the rest is made anew when the town was (field._fill_picker).

var h: Dictionary
var id := ""
var tid := 0
var F := {}                             # HouseFacts of this house
var fams := []
var _tight := false                     # it would be higher than the screen: everything a little smaller (data/cards.json house.tight)
var _doing := []                        # the families' labels
var _said := ""
var _next := 0.0
var _shot: SubViewport = null
var _shot_of := ""
var _photo: TextureRect = null          # where it hangs
var _not_yet := false                   # it is taken in a moment
var _why := {}                          # WHY2: need -> its line (WhyGo.line), for what its families go without; filled when the card is


static func C() -> Dictionary:
	return HomeFacts.C()


static func say(path: String) -> String:
	return HomeFacts.say(path)


## A week is a sunrise in the newer time: the words follow.
static func per(n: String) -> String:
	return say("a_week" if NewTime.on else "a_day") % n


## The card of house `house` in `parent`: a new one, or the one that is open made anew.
static func open(field, parent: Control, house: Dictionary) -> HomeCard:
	CardKit.ready()
	var c := parent.get_node_or_null("HomeCard") as HomeCard
	if c == null or c.id != field.house_id(house):
		for o in parent.get_children():
			parent.remove_child(o)
			o.queue_free()
		c = HomeCard.new()
		c.name = "HomeCard"
		parent.add_child(c)
		c.begin(field)
		c.id = field.house_id(house)
	c.h = house
	c.fill()
	return c


## Tool stops: the card is there at once; a walk whose way nobody has found yet, and the mark of a next need that hangs on it, come a moment later.
func fill() -> void:
	f.when_known("HomeCard", _fill, fill)


func _fill() -> void:
	tid = int(h.get("town", 0))
	F = f.card_facts(h)
	fams = HomeFacts.families(f, id)
	set_meta("facts", F)
	var what := HomeFacts.plain(str(Uses.cfg.uses[str(h.get("use", "home"))].one)).replace("'s workshop", "'s house")
	fresh(say("plain") if what == "home" else what, str(Towns.book(tid).name) if Towns.on else "", say("level") % int(F.level), f.close_picker)
	_place_house()
	var N := HomeFacts.needs(h, id, fams[0]) if not fams.is_empty() else {"market": [], "town": []}
	_why = _whys()
	var many: bool = (N.market as Array).size() + (N.town as Array).size() > int(C().many)
	_picture(many)
	_families(many)
	for k in ["market", "town"]:
		if not (N[k] as Array).is_empty():
			part(say(k))
			_needs(N[k], many)
	_upgrade()
	_next_needs()
	CardKit.column(column, 0).custom_minimum_size.y = 14
	_said = _changes()
	filled()
	if many and not _tight and card.size.y > get_viewport().get_visible_rect().size.y - float(S().top) - 8.0:
		_tight = true
		_fill()


## A size of data/cards.json house; where the card would be too high, the smaller one.
func _size_of(what: String) -> float:
	return float(C().tight.get(what, C().get(what, 0))) if _tight else float(C().get(what, 0))


## What of all this changes by itself between two looks: then the card is made anew. (What the families do is only written over.)
func _changes() -> String:
	var T := HomeFacts.town(h)
	var stock := []
	if not (F.upgrade as Dictionary).get("at_top", true):
		var b := Towns.book(tid)
		for c in F.upgrade.get("costs", []):
			stock.append(int(b.purse) if str(c.key) == "coin" else int(b.stock.get(str(c.key), 0)))
	var ate := []
	for fam in fams:
		ate.append(HomeFacts.kinds_of(T, "%s/%d" % [id, int(fam.floor)]))
	return str([stock, ate, Upgrades.ready.has(id), BuildingWorks.hours_left(id) if BuildingWorks.has(id) else -1, BuildingWorks.came(id) if BuildingWorks.has(id) else {}, (f.fam_by_house.get(id, []) as Array).size()])


func _process(delta: float) -> void:
	super(delta)
	_next -= delta
	if _next > 0.0 or not is_visible_in_tree():
		return
	_next = float(C().look_s)
	look()


func look() -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):        # (in the middle of a click: the button under it stays)
		return
	if _changes() != _said:
		fill()
		return
	for i in mini(_doing.size(), fams.size()):
		_say_doing(_doing[i], i)


# ---- the head and the picture ----

func _place_house() -> void:
	var y: float = f.lane_y_at(h.m)
	var high := float(maxi(1, int(h.get("floors", 2)))) * 3.0 + 1.5
	start = Vector3(h.c.x, y + high * 0.7, h.c.y) if h.has("c") else Vector3(h.m.x, y + high * 0.7, h.m.y)
	outline = PackedVector3Array()
	for p in h.get("poly", []):
		outline.append(Vector3(p.x, y, p.y))
		outline.append(Vector3(p.x, y + high, p.y))


func _picture(many: bool) -> void:
	var high := _size_of("small" if many else "picture")
	var box := CardKit.bare(column, "HousePicture", Callable(), StyleBoxEmpty.new())
	box.custom_minimum_size.y = high
	box.clip_contents = true
	var t := TextureRect.new()
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(t)
	t.texture = _take_shot(high)
	t.visible = not _not_yet
	_photo = t
	var shade := TextureRect.new()                              # darker at the foot, where the diamonds are
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(CardKit.col("glass"), 0.0), Color(CardKit.col("glass"), 0.88)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	shade.offset_top = -high * 0.5
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(shade)
	var pips := CardKit.pips(box, int(F.level), Households.top_level(), int(F.top))
	pips.position = Vector2(20, high - 38)
	_strip(box)
	point(box, "house", _house_box)
	var use := str(h.get("use", "home"))
	var w := CardKit.bare(box, "Work", Callable(), CardKit.box_style("plate", "edge", 2), CardKit.box_style("plate", "gold", 2))
	w.size = Vector2(84, 60)
	w.position = Vector2(float(S().width) - 98, high - 72)
	CardKit.picture(w, _pic(use), 50).position = Vector2(5, 5)
	CardKit.picture(w, CardKit.mark("down", "gold", 16), 16).position = Vector2(60, 22)
	point(w, "work", _work_box, 380.0, false)
	page("pick", w, _pick_box, float(C().pick_side))
	w.pressed.connect(func() -> void:
		if side_id == "pick":
			close_side()
		else:
			open_side("pick", true))


## DEMO-INFO: at the top of the picture, as small chips: how many live here, their tax, and the walk to work, coloured by its pace. Pointing at the picture tells more.
func _strip(box: Control) -> void:
	if not bool(C().facts.get("strip", false)) or fams.is_empty():
		return
	var r := CardKit.row(box, 5)
	r.name = "FactStrip"
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = Vector2(10, 8)
	_chip(r, "Fact_people", _pic("families"), say("chip_people") % int(F.people.n), "ink")
	_chip(r, "Fact_tax", _pic("coin"), say("chip_tax") % int(F.tax.n), "gold")
	var HW: Dictionary = GameUI.cfg.house_card.new.words
	for w in F.walks:
		var band := str(w.band)
		if str(w.key) != "work" or band == "late" or (not is_inf(float(w.effort)) and float(w.effort) <= 0.0):
			continue
		var said := str(HW.walk_idle) if str(w.words) == str(HW.walk_idle) else say("no_way") if band == "none" else str((HW.pace as Dictionary).get(band, band))
		_chip(r, "Fact_work", _pic(str(h.get("use", "home"))), HouseFacts.cap(said), "bad" if str(w.words) == str(HW.walk_idle) else str(BAND.get(band, "bad")))


## One chip of the strip: a picture and a short word or number.
func _chip(r: HBoxContainer, nm: String, pic: Texture2D, text: String, colour: String) -> void:
	var Q: Dictionary = C().facts
	var p := PanelContainer.new()
	p.name = nm
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := CardKit.box_style("plate", "edge_dim", 1)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 4
	sb.content_margin_right = 7
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size.y = float(Q.chip)
	r.add_child(p)
	var l := CardKit.row(p, 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CardKit.picture(l, pic, int(Q.chip_pic))
	CardKit.label(l, text, 16, "800", colour)


## A picture by any name the game has for it: the cards' own, else the icon the rest of the game shows.
static func _pic(name: String) -> Texture2D:
	var t := CardKit.pic(name)
	if t == null:
		t = GameUI.icon(str(GameUI.cfg.icons.jobs.get(name, Track.icon_of(name))))
	return t if t != null else CardKit.pic("home")


## The house itself, seen from in front and a little from the side: one picture, taken when the card opens and when the house has changed. What stands between
## (the house across the lane) is cut away by the camera's near end.
func _take_shot(high: float) -> Texture2D:
	var Q: Dictionary = C().shot
	var of := str([high, h.get("floors", 0), h.get("use", ""), F.level, h.get("c", h.m)])
	if _shot != null and _shot_of == of:
		return _shot.get_texture()
	if _shot != null:
		remove_child(_shot)
		_shot.queue_free()
	_shot_of = of
	_shot = SubViewport.new()
	_shot.name = "Shot"
	_shot.size = Vector2i(roundi(float(S().width) * float(Q.times)), roundi(high * float(Q.times)))
	_shot.msaa_3d = Viewport.MSAA_4X
	_shot.positional_shadow_atlas_size = 0
	_shot.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_shot)
	var cam := Camera3D.new()
	_shot.add_child(cam)
	var mid: Vector2 = h.get("c", h.m)
	var out := ((h.m as Vector2) - mid).normalized() if mid.distance_to(h.m) > 0.1 else Vector2.DOWN
	var tall := float(maxi(1, int(h.get("floors", 2)))) * 3.0 + 1.5
	var half := maxf(float(h.get("w", 8.0)), float(h.get("d", 8.0))) * 0.5
	var from := out.rotated(deg_to_rad(float(Q.turn)))
	var down := deg_to_rad(float(Q.down))
	var look_at := Vector3(mid.x, f.lane_y_at(h.m) + tall * 0.5, mid.y)
	var need := maxf(tall * 0.62, half * 1.25 * high / float(S().width)) * float(Q.room)
	var dist := need / tan(deg_to_rad(float(Q.lens)) * 0.5)
	var dir := Vector3(from.x * cos(down), sin(down), from.y * cos(down))
	cam.fov = float(Q.lens)
	cam.near = maxf(0.5, dist - half * 1.6)
	cam.far = dist + 260.0
	cam.look_at_from_position(look_at + dir * dist, look_at)
	cam.current = true
	if f.soon():                                                # (tool stops: the town drawn once more takes as long as the card itself: it has a picture of its own, just after)
		_shoot(_shot)
	return _shot.get_texture()


func _shoot(shot: SubViewport) -> void:
	shot.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_not_yet = true
	for i in 2:
		await get_tree().process_frame
	if is_instance_valid(shot) and shot == _shot and is_inside_tree():
		shot.render_target_update_mode = SubViewport.UPDATE_ONCE
		_not_yet = false
		if is_instance_valid(_photo):
			_photo.visible = true


# ---- the families ----

func _families(many: bool) -> void:
	_doing = []
	var m := margin(column, float(S().pad), 6.0)
	var v := CardKit.column(m, 0)
	v.name = "Families"
	var px := _size_of("small_fam" if many else "fam")
	if fams.is_empty():
		var none := CardKit.row(v, 10)
		none.custom_minimum_size.y = px
		CardKit.picture(none, "families", int(px) - 4, 0.4)
		CardKit.label(none, say("nobody"), 21, "700", "off").name = "Nobody"
		return
	for i in fams.size():
		var b := CardKit.bare(v, "Family_%d" % i, Callable(), StyleBoxEmpty.new(), CardKit.box_style("over"))
		b.custom_minimum_size.y = px
		var r := CardKit.row(b, 10)
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.offset_left = 4
		r.offset_right = -8
		CardKit.picture(r, "families", int(px) - 4)
		CardKit.label(r, HomeFacts.surname(id, int(fams[i].floor)), 21, "700").name = "Surname"
		var lacks := 0
		for need in fams[i].needs:
			lacks += 0 if bool(fams[i].needs[need].get("met", false)) else 1
		if i > 0 and lacks > 0:                                     # (the needs below are the first family's)
			var c := CardKit.row(r, 3)
			c.name = "Lacks"
			CardKit.picture(c, CardKit.mark("cross", "bad", 14), 14)
			CardKit.label(c, str(lacks), 18, "800", "bad")
		var d := CardKit.label(r, "", 20, "italic", "quiet")
		d.name = "Doing"
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		d.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_doing.append(d)
		_say_doing(d, i)
		point(b, "family_%d" % i, _family_box.bind(i), 380.0)


func _say_doing(d: Label, i: int) -> void:
	var D := HomeFacts.doing(f, h, fams[i], i)
	if d.text != str(D.say):
		d.text = str(D.say)
		d.add_theme_color_override("font_color", CardKit.col("wait" if bool(D.get("bad", false)) else "quiet"))


# ---- its needs ----

## WHY2: the first cause of every need the lowest family goes without, as one line each.
func _whys() -> Dictionary:
	var out := {}
	if fams.is_empty() or not (fams[0].needs as Dictionary).values().any(func(n): return not bool(n.get("met", false))):
		return out
	var facts := WhyFacts.of(f, tid)
	for need in fams[0].needs:
		var L := WhyGo.line(f, tid, WhyGo.cause(facts, fams[0], str(need)), str(need))
		if not L.is_empty():
			out[str(need)] = L
	return out


## The line under a need's name; a click goes to what can mend it. {} = there is none to say.
func _why_of(r: Dictionary) -> Dictionary:
	for s in r.slots:
		if str(s.state) == "not" and _why.has(str(s.need)):
			return _why[str(s.need)]
	return {}


func _why_line(parent: Control, L: Dictionary) -> void:
	WhyGo.ready()
	var to: Dictionary = L.go
	var b := CardKit.bare(parent, "Why", func() -> void: WhyGo.go(f, to), StyleBoxEmpty.new())
	b.text = str(L.words) + ("" if to.is_empty() else str(WhyGo.cfg.arrow))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 20
	b.add_theme_font_override("font", CardKit.font("500"))
	b.add_theme_font_size_override("font_size", int(WhyGo.cfg.size))
	for k in ["font_color", "font_pressed_color", "font_disabled_color", "font_focus_color"]:
		b.add_theme_color_override(k, CardKit.col("wait" if not to.is_empty() else "quiet"))
	b.add_theme_color_override("font_hover_color", CardKit.col("gold" if not to.is_empty() else "quiet"))
	b.disabled = to.is_empty()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE if to.is_empty() else Control.MOUSE_FILTER_STOP


func _needs(rows: Array, many: bool) -> void:
	var m := margin(column, float(S().pad))
	var v := CardKit.column(m, 0)
	var pair: HBoxContainer = null
	for r in rows:
		var said := _why_of(r)
		var two: bool = many and (r.slots as Array).size() == 1 and said.is_empty()     # a late house: two needs on a line (WHY2: what it goes without has a line of its own, with the cause under it)
		var line: HBoxContainer
		if two and pair != null:
			line = pair
			pair = null
		else:
			line = CardKit.row(v, 14 if two else 0)
			pair = line if two else null
		var c := MarginContainer.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_theme_constant_override("margin_left", 8)
		c.add_theme_constant_override("margin_right", 4)
		c.custom_minimum_size = Vector2((float(S().width) - float(S().pad) * 2.0 - 14.0) * 0.5 if two else 0.0, _size_of("small_row" if many else "row"))
		if not two:
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(c)
		var n := CardKit.row(c, 11)
		var far := _far(r) if said.is_empty() and not many and bool(C().facts.get("far", false)) else {}
		if said.is_empty() and far.is_empty():
			CardKit.label(n, str(r.name), 20 if many else 21, "700")
			CardKit.spacer(n)
		elif said.is_empty():                                   # DEMO-INFO: where it comes from, and how far
			var col := CardKit.column(n, -4)
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.alignment = BoxContainer.ALIGNMENT_CENTER
			CardKit.label(col, str(r.name), 21, "700")
			WhyGo.ready()
			var fl := CardKit.label(col, str(far.words), int(WhyGo.cfg.size), "500", str(far.colour))
			fl.name = "Far"
			fl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			fl.custom_minimum_size.x = 60
		else:
			var col := CardKit.column(n, -4)
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.alignment = BoxContainer.ALIGNMENT_CENTER
			CardKit.label(col, str(r.name), 20 if many else 21, "700")
			_why_line(col, said)
		for s in r.slots:
			var b := CardKit.round_pic(n, "Need_" + str(s.need), str(s.pic), str(s.state), Callable(), str(s.count), int(C().tight.pic) if _tight else 42 if many else 46)
			b.set_meta(&"state", str(s.state))
			point(b, "need_" + str(s.need), _need_box.bind(s))
			if bool(s.get("plot", false)):                        # DEMO-VEG: a vegetable plot near meets this kind: a small picture of it
				var vp := CardKit.picture(n, _pic(Gardens.good()), 22)
				vp.name = "VegPlot"
				vp.tooltip_text = Gardens.words("plot_tip")
				vp.mouse_filter = Control.MOUSE_FILTER_PASS


## DEMO-INFO: the place a need is met at, and how far it is: {"words", "colour"}; red where there is no way, or the walk is longer than the need allows. {} = nothing to say.
func _far(r: Dictionary) -> Dictionary:
	var s: Dictionary = r.slots[0]
	var need := str(s.need)
	if need in ["food2", "food3"] or (need == "water" and str(s.state) != "not" and str(f.cistern_words(h)) != ""):
		return {}
	var P := HomeFacts.place(f, h, need, str(s.good))
	if P.is_empty():
		return {}
	var far := int(P.metres)
	if far < 0:
		return {"words": say("far_none") % str(P.name), "colour": "bad"}
	var R := _row_of(need)
	var e := float(R.home.effort) if R.has("home") and R.home.has("effort") and not is_inf(float(R.home.effort)) else float(P.effort)
	return {"words": say("far") % [str(P.name), far], "colour": "bad" if float(P.most) > 0.0 and e > float(P.most) else "quiet"}


func _row_of(need: String) -> Dictionary:
	for r in F.needs:
		if str(r.need) == need:
			return r
	return {}


## Pointing at a need: what of it is at home, where it comes from and how far that is, and an arc to that place; or why it is not met.
func _need_box(v: VBoxContainer, s: Dictionary) -> void:
	var need := str(s.need)
	var tone := str({"met": "ink", "low": "wait", "not": "bad"}[str(s.state)])
	var R := _row_of(need)
	var L: Dictionary = _why.get(need, {}) if str(s.state) == "not" else {}
	if str(L.get("cause", "")) == "served":                     # (nothing is wrong: it has it, and the count comes at sunrise)
		tone = "wait"
	title(v, str(s.name), tone)
	if s.good != "":
		CardKit.fact(v, str(s.pic), say("home"), str(s.count), tone if tone != "ink" else "ink")
		var T := HomeFacts.town(h)
		var ate := str((T.get("ate_food", {}) as Dictionary).get("%s/%d" % [id, int(fams[0].floor)], ""))
		if str(s.state) == "not":                                # (the day's sum may say so of a family that had no meal at sunrise)
			ate = ""
		if need == "food":
			CardKit.fact(v, ate if ate != "" else "", say("today"), HouseFacts.cap(Records.name_of(ate)) if ate != "" else say("never"))
			if str(R.get("own_catch", "")) != "":
				CardKit.fact(v, "gozzo", say("own"), HouseFacts.cap(str(R.own_catch)))
	elif need == "food" and str(s.state) == "not":
		CardKit.fact(v, "food", say("today"), say("never"), "bad")
	if bool(s.get("plot", false)):                              # DEMO-VEG
		CardKit.fact(v, Gardens.good(), Gardens.words("plot_tip"), "")
	var P := HomeFacts.place(f, h, need, str(s.good)) if s.good != "" or need != "food2" and need != "food3" else {}
	var why := str(R.get("why", ""))
	if need == "water" and bool(R.get("met", false)) and str(f.cistern_words(h)) != "":
		CardKit.fact(v, "water", say("rain"), "")
		words(v, str(f.cistern_words(h)))
	elif not P.is_empty():
		var far := int(P.metres)
		CardKit.fact(v, str(P.kind), str(P.name), say("no_way") if far < 0 else say("metres") % far, "bad" if far < 0 else "ink")
		if far >= 0 and float(P.most) > 0.0:
			var e := float(R.home.effort) if R.has("home") and R.home.has("effort") and not is_inf(float(R.home.effort)) else float(P.effort)
			words(v, say("walk") % [roundi(e), roundi(float(P.most))], "quiet" if e <= float(P.most) else "bad")
		_arc(P.at, say("metres") % far if far >= 0 else say("no_way"), str(s.state) == "not")
	if not L.is_empty():
		words(v, str(L.words), "bad" if tone == "bad" else "wait").name = "Because"
	elif why != "" and str(s.state) == "not":
		words(v, NewTime.weekly(HouseFacts.cap(why)), "bad")
	if bool((Households.cfg.needs.get(need, {}) as Dictionary).get("apart", false)):   # O16: what it is for: no poorer without it, but the rent and the next level
		var less := int((Coin.cfg.rent.get("without", {}) as Dictionary).get(need, 0))
		if less > 0:
			words(v, say("less_rent") % less, "quiet" if str(s.state) != "not" else "wait").name = "LessRent"
		if int(F.level) < int(F.top):                             # (COT2: a cottage at its top has no next level)
			words(v, say("stays") % (int(F.level) + 1), "quiet" if str(s.state) != "not" else "wait").name = "NeededFor"
	if (L.get("go", {}) as Dictionary).is_empty():
		_build_button(v, need)
	else:                                                       # WHY2: the button that belongs to the cause
		_go_button(v, L.go)


func _go_button(v: VBoxContainer, to: Dictionary) -> void:
	CardKit.bar(margin(v, 0.0, 6.0), "Build_" + str(to.kind) if str(to.do) == "place" else "GoThere", WhyGo.button(to), "gold", func() -> void: WhyGo.go(f, to), 42).add_theme_font_size_override("font_size", 19)


func _arc(at: Vector2, text: String, bad := false) -> void:
	places.append({"at": Vector3(at.x, f.lane_y_at(at) + 1.0, at.y), "words": text, "bad": bad})


## Nothing of the kind stands in the town yet: the tool to place it, at once.
func _build_button(v: VBoxContainer, need: String) -> void:
	var k := HomeFacts.to_build(f, h, need)
	if k == "":
		return
	var b := CardKit.bar(margin(v, 0.0, 6.0), "Build_" + k, say("build") % HomeFacts.plain(str(Households.cfg.services[k].name)), "gold", func() -> void:
		WhyGo.go(f, {"do": "place", "kind": k, "at": null}), 42)
	b.add_theme_font_size_override("font_size", 19)


## A line of words that goes on under itself.
static func words(v: Node, text: String, colour := "quiet", size := 18) -> Label:
	var l := CardKit.label(v, text, size, "500", colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 200
	return l


# ---- the upgrade ----

func _upgrade() -> void:
	var U: Dictionary = F.upgrade
	var W: Dictionary = F.works
	var m := margin(column, float(S().pad), 10.0)
	var b: Button
	if not W.is_empty():
		var lv := int(BuildingWorks.list[id].get("level", int(F.level) + 1)) if BuildingWorks.has(id) else int(F.level) + 1
		b = CardKit.bar(m, "BeingBuilt", say("building") % [lv, int(W.hours_left)] if bool(W.supplied) else say("waits") % lv, "no", Callable(), 48)
		b.disabled = false
		b.add_theme_color_override("font_color", CardKit.col("gold"))
		b.add_theme_color_override("font_hover_color", CardKit.col("gold"))
		point(b, "works", _works_box, 340.0)
		if not bool(W.supplied):
			var rows: Array = (W.get("rows", []) as Array).map(func(r): return {"pic": str(r.name).to_lower().replace(" ", "_"), "have": int(r.came), "need": int(r.need)})
			_short_row(rows, "wait")
	elif bool(U.at_top):
		b = CardKit.bar(m, "TopLevel", say("top"), "no", Callable(), 48)
		b.disabled = false
		point(b, "top", func(v: VBoxContainer) -> void:
			title(v, say("top"))
			words(v, str(U.top_words) if str(U.top_words) != "" else str(GameUI.cfg.house_card.new.words.top)))
	else:
		var ready: bool = not bool(U.blocked)
		b = CardKit.bar(m, "UpgradeHouse", say("up") % int(U.level), "go" if ready else "no", _approve, 48)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for st in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			b.get_theme_stylebox(st).content_margin_left = 52
		b.set_meta(&"ready", ready)
		var i := CardKit.picture(b, CardKit.mark("up_house", "white" if ready else "off", 28), 28)
		i.position = Vector2(12, 10)
		if not ready:
			_missing(b)
			var goods: Array = (U.get("costs", []) as Array).map(func(c): return str(c.key))
			_short_row(HomeFacts.price(f, h, F, fams).filter(func(r): return goods.has(str(r.key))), "bad")
		b.disabled = false                                          # (a dark one opens the box too)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if ready else Control.CURSOR_ARROW
		point(b, "up", _up_box, 0.0, not ready)


## DEMO-INFO: under the bar, what is still short, each as its picture and have/need (the most of data/cards.json house.facts, the rest as +n).
func _short_row(rows: Array, colour: String) -> void:
	var short := rows.filter(func(r): return int(r.have) < int(r.need))
	if short.is_empty():
		return
	var most := int(C().facts.most_missing)
	var r := CardKit.row(margin(column, float(S().pad) + 8.0, 4.0), 14)
	r.name = "ShortRow"
	for i in mini(most, short.size()):
		var e := CardKit.row(r, 3)
		e.name = "Short_" + str(short[i].pic)
		CardKit.picture(e, _pic(str(short[i].pic)), 24)
		CardKit.label(e, say("of") % [int(short[i].have), int(short[i].need)], 17, "800", colour).name = "UpNum"
	if short.size() > most:
		CardKit.label(r, say("more_missing") % (short.size() - most), 17, "800", "quiet")


## WHY2: on the dark bar, at its right: the pictures of the goods that are missing (the needs that are not met stand above, each with its cause).
func _missing(b: Button) -> void:
	var row := CardKit.row(b, 2)
	row.name = "Missing"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE, Control.PRESET_MODE_MINSIZE, 10)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.alignment = BoxContainer.ALIGNMENT_END
	var goods: Array = (F.upgrade.get("costs", []) as Array).map(func(c): return str(c.key))
	var numbers := int(C().facts.get("most_missing", 0)) > 0          # DEMO-INFO: then the pictures stand under the bar, with their numbers
	var short := 0
	for r in HomeFacts.price(f, h, F, fams):
		if int(r.have) < int(r.need) and goods.has(str(r.key)) and short < 4:
			short += 1
			if not numbers:
				CardKit.picture(row, str(r.pic), 26)
	if short > 0:
		CardKit.picture(row, CardKit.mark("cross", "bad", 18), 18)
		row.move_child(row.get_child(-1), 0)


func _approve() -> void:
	var why: String = f.approve_upgrade(id)
	if f.game_ui:
		f.game_ui.toast(Upgrades.said(id) if why == "" else why)
	f._fill_picker()


## Need and Have, what is gained, and whether such houses go up by themselves.
func _up_box(v: VBoxContainer) -> void:
	var U: Dictionary = F.upgrade
	var rows := HomeFacts.price(f, h, F, fams)
	var short := rows.any(func(r): return int(r.have) < int(r.need))
	title(v, say("level") % int(U.level), "bad" if short else "ink", [say("need"), say("have")])
	for r in rows:
		_row(v, "Cost_" + str(r.key), str(r.pic), str(r.name), int(r.need), int(r.have))
	for r in rows:
		if str(r.get("tip", "")) != "":
			words(v, str(r.tip), "bad")
	for r in rows:                                              # WHY2: a material that nobody here makes: where it is to come from
		if int(r.have) < int(r.need) and str(r.key) in ["stone", "wood", "lime", "tiles", "slate"]:
			var to := WhyGo.material(f, tid, str(r.key))
			if not to.is_empty() and str(to.do) != "at":
				words(v, str(WhyGo.cfg.materials.none).replace("{good}", Records.name_of(str(r.key))), "bad").name = "Because"
				_go_button(v, to)
				break
	if not short and bool(U.blocked):
		words(v, NewTime.weekly(str(GameUI.cfg.house_card.new.words.not_ready))).name = "NotLooked"
	var G: Dictionary = U.get("gain", {})
	var gains := []
	if int(G.get("families", 0)) > 0:
		gains.append(["families", say("families"), "+%d" % int(G.families)])
	for k in G.get("boats", {}):
		if int(G.boats[k]) != 0:
			gains.append([str(k), HouseFacts.cap(str(k)), "%+d" % int(G.boats[k])])
	for k in G.get("goods", {}):
		if int(G.goods[k]) != 0:
			gains.append([str(k).replace(" ", "_"), per(HouseFacts.cap(str(k))), "%+d" % int(G.goods[k])])
	if not gains.is_empty():
		CardKit.rule(margin(v, 0.0, 4.0, 4.0), true)
	for g in gains:
		var l := CardKit.row(v, 8)
		l.name = "Gain_" + str(g[0])
		l.custom_minimum_size.y = 42
		CardKit.spacer(l).custom_minimum_size.x = 10
		l.get_child(0).size_flags_horizontal = Control.SIZE_FILL
		CardKit.picture(l, _pic(str(g[0])), 38)
		CardKit.label(l, str(g[1]), 20, "500", "gold").size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var n := CardKit.label(l, str(g[2]), 20, "800", "gold")
		n.custom_minimum_size.x = 112
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CardKit.rule(margin(v, 0.0, 4.0, 4.0), true)
	var lvl := int(U.level) - 1                                 # N6: every house of this one's level, and every house
	CardKit.tick_line(v, "AutoLevel", say("auto_level") % lvl, Upgrades.auto_levels.has(str(lvl)), func() -> void:
		Upgrades.set_level(lvl, not Upgrades.auto_levels.has(str(lvl)))
		_auto_changed())
	CardKit.tick_line(v, "AutoUpgrade", say("auto"), Upgrades.auto, func() -> void:
		Upgrades.auto = not Upgrades.auto
		if f.up_btn:
			f.up_btn.text = " Upgrades automatic: %s " % ("on" if Upgrades.auto else "off")
		_auto_changed())


func _auto_changed() -> void:
	f.refresh(false)
	f._fill_picker()


## A tick or a cross, the picture, the name, and two numbers under each other.
static func _row(v: VBoxContainer, name: String, pic: String, text: String, need: int, have: int) -> void:
	var ok := have >= need
	var l := CardKit.row(v, 8)
	l.name = name
	l.set_meta(&"ok", ok)
	l.custom_minimum_size.y = 42
	CardKit.picture(l, CardKit.mark("tick" if ok else "cross", "good" if ok else "bad", 20), 20)
	CardKit.picture(l, _pic(pic), 38)
	var t := CardKit.label(l, text, 20)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for n in [need, have]:
		var c := CardKit.label(l, str(n), 20, "800", "bad" if l.get_child_count() == 4 and not ok else "ink")
		c.custom_minimum_size.x = 52
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## The builders are at work, or wait: what has come and what it needs, how long still, and calling it off while something is still to come.
func _works_box(v: VBoxContainer) -> void:
	var W: Dictionary = F.works
	title(v, str(W.time), "ink", [say("need"), say("came")])
	for r in W.rows:
		_row(v, "Came_" + str(r.name).to_lower(), str(r.name).to_lower().replace(" ", "_"), str(r.name), int(r.need), int(r.came))
	if str(W.words) != "":
		words(v, NewTime.weekly(str(W.words))).name = "WorksWords"
	_carried(v)
	if BuildingWorks.has(id) and not BuildingWorks.supplied(id) and not (W.rows as Array).is_empty():
		CardKit.small(margin(v, 0.0, 6.0), "CallOff", say("call_off"), func() -> void:
			f.works_call_off(id)
			f.note = str(BuildingWorks.cfg.words.called_off)
			f.refresh(false), "bad").custom_minimum_size.y = 42


## What the next level will want besides: they do not stop the upgrade.
func _next_needs() -> void:
	if (F.next as Dictionary).is_empty() or (F.next.needs as Array).is_empty():
		return
	part(say("next") % int(F.next.level), "NextNeeds")
	var m := margin(column, 28.0, 4.0)
	var r := CardKit.row(m, 0)
	var L: Array = F.next.needs
	for i in L.size():
		if i > 0:
			CardKit.spacer(r)
		var n: Dictionary = L[i]
		var b := CardKit.round_pic(r, "Next_" + str(n.need), HomeFacts.need_pic(str(n.need)), "met" if bool(n.ok) else "plain" if str(n.state) == "late" else "not", Callable(), "", 54)
		point(b, "next_" + str(n.need), func(v: VBoxContainer) -> void:
			title(v, HomeFacts.need_name(str(n.need)), "ink" if bool(n.ok) else "bad")
			if str(n.state) == "late":
				_build_button(v, str(n.need))
				return
			words(v, str({"in_reach": say("in_reach"), "none_market": say("none_market"), "none_reach": say("none_reach")}.get(str(n.state), n.words)), "good" if bool(n.ok) else "bad")
			var P := HomeFacts.place(f, h, str(n.need)) if not str(n.need) in ["food2", "food3"] else {}
			if not P.is_empty():
				var far := int(P.metres)
				CardKit.fact(v, str(P.kind), str(P.name), say("no_way") if far < 0 else say("metres") % far)
				if far >= 0 and float(P.most) > 0.0:
					words(v, say("walk") % [roundi(float(P.effort)), roundi(float(P.most))], "quiet" if float(P.effort) <= float(P.most) else "bad")
				_arc(P.at, say("metres") % far if far >= 0 else say("no_way"), not bool(n.ok))
			_build_button(v, str(n.need)))


# ---- the box: the house, a family, its work ----

const BAND := {"quick": "good", "slow": "wait", "very_slow": "bad", "too_far": "bad"}


## A line with a quiet word before it and a walk after it.
static func _line(v: VBoxContainer, pic, head: String, text: String, walk := {}, colour := "ink") -> HBoxContainer:
	var l := CardKit.row(v, 10)
	l.custom_minimum_size.y = 36
	if pic is Texture2D or str(pic) != "":
		CardKit.picture(l, pic if pic is Texture2D else _pic(str(pic)), 34)
	if head != "":
		var hd := CardKit.label(l, head, 18, "500", "quiet")
		hd.custom_minimum_size.x = 62
	var t := words(l, text, colour, 19)
	t.custom_minimum_size.x = 60
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not walk.is_empty() and str(walk.band) != "late":
		var band := str(walk.band)
		CardKit.label(l, "%d · %s" % [roundi(float(walk.effort)), str((GameUI.cfg.house_card.new.words.pace as Dictionary).get(band, band))], 18, "800", str(BAND.get(band, "quiet"))).name = "Walk"
	return l


func _house_box(v: VBoxContainer) -> void:
	title(v, str(Households.cfg.levels[str(int(F.level))].name).trim_suffix(" (placeholder name)"))
	CardKit.fact(v, "families", say("people"), str(int(F.people.n)))
	CardKit.fact(v, "coin", say("tax_week" if NewTime.on else "tax_day"), "+%d" % int(F.tax.n), "gold")
	for w in F.walks:
		var k := str(w.key)
		var pic: String = str({"piazza": "piazzetta", "well": "well"}.get(k, str(h.get("use", "home"))))
		_line(v, pic, {"piazza": say("piazza"), "well": say("well"), "work": say("work")}.get(k, k), str(w.name) if k == "work" and str(w.name) != str(GameUI.cfg.house_card.new.words.walk_home) else (str(w.words) if str(w.band) == "none" or k == "work" else ""),
			{"effort": w.effort, "band": w.band} if not is_inf(float(w.effort)) and not (k == "work" and float(w.effort) <= 0.0) else {}, "bad" if str(w.band) in ["none", "too_far"] else "ink").name = "Walk_" + k
	if Towns.on:
		_arc(Towns.book(tid).at, say("piazza"))
	CardKit.rule(margin(v, 0.0, 4.0, 4.0), true)
	words(v, str(f.house_facts(h)) if not (F.needs as Array).is_empty() else str(f.house_lines(h)), "quiet", 17).name = "HouseNotes"


func _family_box(v: VBoxContainer, i: int) -> void:
	var fam: Dictionary = fams[i]
	var B: Dictionary = f.card_tabs(h).people[i]
	var P: Dictionary = GameUI.cfg.house_card.new.people
	title(v, HomeFacts.surname(id, int(fam.floor)), "ink")
	CardKit.label(v.get_node("Title"), say("level") % int(fam.level), 18, "700", "gold")
	CardKit.fact(v, "families", "%s %d,  %s %d" % [say("adults"), int(P.adults), say("children").to_lower(), int(P.children)], HouseFacts.cap(str(B.band)))
	CardKit.fact(v, "coin", say("tax_week" if NewTime.on else "tax_day"), "+%d" % Coin.of_family(fam), "gold")
	for k in (B.lines as Array).size():
		var L: Dictionary = B.lines[k]
		_line(v, str(h.get("use", "home")) if k == 0 else "food", "", HomeFacts.plain(str(L.words)).replace(" (placeholder)", ""), L.get("walk", {})).name = "Person_%d" % k
		if str(L.get("more", "")) != "":
			words(v, NewTime.weekly(str(L.more)))
	if B.has("larder"):
		var l := CardKit.row(v, 6)
		l.name = "Larder"
		l.custom_minimum_size.y = 36
		CardKit.label(l, say("larder"), 18, "500", "quiet").custom_minimum_size.x = 62
		var T := HomeFacts.town(h)
		var there := []
		for k in HomeFacts.kinds_of(T, "%s/%d" % [id, int(fam.floor)]):
			for n in int(k[1]):
				there.append(str(k[0]))
		for n in maxi(int(B.larder.places), there.size()):
			var p := Panel.new()
			p.custom_minimum_size = Vector2(34, 34)
			p.add_theme_stylebox_override("panel", CardKit.box_style("gold_wash" if n < there.size() else "", "gold" if n < there.size() else "edge_dim", 1))
			l.add_child(p)
			if n < there.size():
				CardKit.picture(p, _pic(there[n]), 30).position = Vector2(2, 2)
		CardKit.spacer(l)
		CardKit.label(l, str(B.larder.ate), 17, "italic", "quiet")
	var no := []
	for need in fam.needs:
		if not bool(fam.needs[need].get("met", false)):
			no.append(str(need))
	if not no.is_empty():
		var l := CardKit.row(margin(v, 0.0, 4.0), 8)
		l.name = "LacksRow"
		CardKit.label(l, say("lacks"), 18, "700", "bad")
		for need in no:
			CardKit.round_pic(l, "Lack_" + need, HomeFacts.need_pic(need), "not", Callable(), "", 40)
		words(v, ", ".join(PackedStringArray(no.map(func(n): return HomeFacts.need_name(n)))), "bad")
	var wp: Dictionary = f.work_place(h)
	if not wp.is_empty() and i == 0:
		_arc(wp.at, HomeFacts.plain(HouseFacts.cap(str(wp.name))))


## What the house works at: where, its boats, what it brought in today and where that goes, why it stands idle; its carriers' lines; and the ways to change it.
func _work_box(v: VBoxContainer) -> void:
	var use := str(h.get("use", "home"))
	var B: Dictionary = f.card_tabs(h)
	title(v, HomeFacts.plain(str(f.trade.get("jobs", {}).get(id, ""))) if str(f.trade.get("jobs", {}).get(id, "")) != "" else say("plain"))
	var tw: PackedStringArray = f.track_trip_words(h.m, "house") if h.has("m") else PackedStringArray()
	if not tw.is_empty():                                       # while a good is shown on the map: what this house does with it
		words(v, "\n".join(tw), "gold").name = "TrackWords"
	var Fw: Dictionary = GameUI.cfg.house_card.new.words.function_tab
	for k in range(1, (B["function"] as Array).size()):
		var ln: Dictionary = B["function"][k]
		var lb := str(ln.label)
		var pic := str(ln.good) if ln.has("good") else ""
		var bad := lb == str(Fw.idle)
		if ln.has("growth"):                                    # GROW1: how far his trees are
			_line(v, str(ln.crop) if str(ln.crop) != "vines" else "grapes", lb, str(ln.words)).name = "Fact_Growing"
			GrowthBar.make(margin(v, 44.0, 0.0), str(ln.crop), ln.growth, 250.0)
			continue
		if pic == "":
			pic = "stuck" if bad else str({str(Fw.boats): "gozzo", str(Fw.rods): "fish", str(Fw.goes): "store_house"}.get(lb, _good_of(use) if lb == str(Fw.made) else use))
		_line(v, pic, lb, HomeFacts.plain(NewTime.weekly(str(ln.words))), ln.get("walk", {}), "bad" if bad else "ink").name = "Fact_" + lb.replace(" ", "")
		if not (ln.get("go", {}) as Dictionary).is_empty():     # WHY2
			_go_button(v, ln.go)
	_carried(v)
	var made: String = f.live_good_of(use)
	if made != "" and h.has("pid"):                            # RC4: where the catch goes (K3: every live food)
		_deliver_row(v, made)
	if h.has("pid") and Trades.cfg.trades.has(use):              # mules plan C1: a maker's house can have a mule of its own
		_mules(v)
	var wp: Dictionary = f.work_place(h)
	if not wp.is_empty():
		_arc(wp.at, HomeFacts.plain(HouseFacts.cap(str(wp.name))))
	for m in ProdWork.makes(use).slice(0, 1):                   # NUM1: its first work does not show in the numbers yet
		var new := ProdWork.begun([tid], str(m[0]), id)
		if not new.is_empty():
			_line(v, CardKit.mark("clock", "quiet", 24), "", NewTime.weekly(say("work_new") % ProdWork.when(new)), {}, "quiet").name = "Fact_New"
	CardKit.bar(margin(v, 0.0, 8.0), "ChangeWork", say("change"), "gold", func() -> void: open_side("pick", true), 42)


## RC4, O12: what it brings, "Deliver to", and the place it goes to now. A click opens the choosing on the map (DeliverView).
func _deliver_row(v: VBoxContainer, good: String) -> void:
	var mine := CarryChoices.chosen(f, h)
	var goes := mine if mine != "" else CarryChoices.goes_to(f, h)
	var kind := ""
	for sv in f.services:
		if goes != "" and int(sv.get("town", 0)) == tid and Choices.name_at(goes.get_slice(":", 0), sv.at) == goes:
			kind = str(sv.kind)
			_arc(sv.at, HouseFacts.cap(HomeFacts.plain(str(Households.cfg.services[kind].name))))
	var b := CardKit.bare(margin(v, 0.0, 6.0), "DeliverTo", func() -> void: f.deliver_view.open(h), CardKit.box_style("plate", "edge", 1), CardKit.box_style("plate", "gold", 1))
	b.custom_minimum_size.y = 44
	b.set_meta(&"to", goes)
	var r := CardKit.row(b, 8)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.offset_left = 8
	r.offset_right = -10
	CardKit.picture(r, _pic(good), 32)
	CardKit.label(r, DeliverView.W("button"), 19, "700")
	CardKit.spacer(r)
	if mine == "":
		CardKit.label(r, DeliverView.W("nearest"), 18, "500", "quiet")
	if kind != "":
		CardKit.picture(r, _pic(kind), 34)
	CardKit.label(r, "›", 22, "700", "gold")


static func _good_of(use: String) -> String:
	var T = Trades.cfg.trades.get(use, {})
	return str(T.get("good", T.get("makes", use))) if T is Dictionary and T.get("good", T.get("makes", use)) != null else use


## O11 step 8: what lies at its door, what is on its way to it, what waits.
func _carried(v: VBoxContainer) -> void:
	if h.has("pid"):
		CarryRows.building(v, f, tid, h.m, -1, id, true).fit = _place_side


func _mules(v: VBoxContainer) -> void:
	var all: int = f.town_mules(tid)
	if all <= 0:
		return
	var key := Carrying.key_house(id)
	var b := Towns.book(tid)
	var here := int(Carrying.locks(b).get(key, 0))
	var free := all - Carrying.locked_count(b)
	var r := CardKit.row(margin(v, 0.0, 4.0), 8)
	r.name = "MuleLock"
	CardKit.picture(r, "mules", 38)
	var w := CardKit.column(r, -4)
	CardKit.label(w, say("mules"), 18, "500")
	CardKit.label(w, say("mules_free") % [free, all], 16, "500", "quiet").name = "MuleFree"
	CardKit.spacer(r)
	var go := func(by: int) -> void:
		f.mule_lock(tid, key, by)
		again()
	CardKit.square(r, "MuleLess", "minus", go.bind(-1), here > 0, 36)
	var n := CardKit.label(r, str(here), 22, "800")
	n.name = "MuleHere"
	n.custom_minimum_size.x = 30
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CardKit.square(r, "MuleMore", "plus", go.bind(1), free > 0, 36)


## NUM1: a trade, for the box "Change work": what one family makes and uses in a day, how many work at it here, and how many more the town could use: {"words", "here", "more"}. {} = it is no trade.
func work_facts(use: String) -> Dictionary:
	var near: Dictionary = h.get("near", {}) if Uses.can(h, use) == "" else {}
	var L := ProdWork.makes(use, near, tid)
	if L.is_empty():
		return {}
	var named := func(p: Array) -> String: return "%d %s" % [int(p[1]), Records.name_of(str(p[0])).replace(" (placeholder)", "")]
	var made := " and ".join(PackedStringArray(L.map(named)))
	var U := ProdWork.uses(use)
	var out := {"here": ProdWork.here(tid, use), "more": 0}
	var M := ProdWork.more(tid, use, near)
	out.more = int(M.n)
	var one := say("work_makes") % made if U.is_empty() else say("work_from") % [made, " and ".join(PackedStringArray(U.map(named)))]
	var town := say("work_more") % [int(out.here), int(M.n)] if int(M.n) > 0 else say("work_idle") % [int(out.here), str(M.words)] if str(M.why) == "idle" and int(out.here) > 0 else say("work_barred") % int(out.here) if str(M.why) == "barred" else say("work_none") if int(out.here) == 0 else say("work_enough") % int(out.here)
	out["words"] = NewTime.weekly(one) + "\n" + town
	return out


## In the corner of a work's picture: how many work at it here, and in gold how many more the town could use.
static func _count(b: Control, W: Dictionary) -> void:
	if W.is_empty():
		return
	b.set_meta(&"here", int(W.here))
	b.set_meta(&"more", int(W.more))
	for c in [["Here", str(int(W.here)) if int(W.here) > 0 else "", "ink", Control.PRESET_TOP_LEFT], ["More", "+%d" % int(W.more) if int(W.more) > 0 else "", "gold", Control.PRESET_TOP_RIGHT]]:
		if c[1] == "":
			continue
		var l := CardKit.label(b, c[1], 17, "800", c[2])
		l.name = c[0]
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.set_anchors_and_offsets_preset(c[3], Control.PRESET_MODE_MINSIZE, 5)


## Every work a house can have; what this one cannot is dim, and pointing at it says why.
func _pick_box(v: VBoxContainer) -> void:
	title(v, say("change"))
	var g := GridContainer.new()
	g.name = "FunctionGrid"
	g.columns = 4
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	v.add_child(g)
	var tell := words(margin(v, 0.0, 6.0), " \n ", "quiet", 18)
	tell.name = "Tell"
	tell.custom_minimum_size.y = 116                              # (NUM1: up to five lines, so that the box does not jump from one work to the next)
	tell.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var now := str(h.get("use", "home"))
	var facts := {}                                              # NUM1
	ProdWork.together(func() -> void:
		for u in f.function_list():
			facts[str(u)] = work_facts(str(u)))
	for u in f.function_list():
		var use := str(u)
		var why := Uses.can(h, use)
		var short := HouseFacts.cap(HomeFacts.plain(str(Uses.cfg.uses[use].pick).get_slice(" (", 0)).trim_prefix("A ").trim_prefix("An ").trim_suffix(" family"))
		var b := CardKit.choice(g, "Fn_" + use, use, "", use == now, func() -> void:
			close_side()
			f.choose_function(use), why == "", Vector2(94, 88), 50)
		var c := b.get_child(0) as VBoxContainer
		(c.get_child(0) as TextureRect).texture = _pic(use)
		var l := CardKit.label(c, short, 15, "700", "ink" if why == "" else "off")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", -2)
		if why != "":
			b.set_meta(&"why", why)
		var W: Dictionary = facts[use]                             # NUM1
		_count(b, W)
		b.mouse_entered.connect(func() -> void:
			tell.text = say("wrong") % [short, why] if why != "" else HomeFacts.plain(str(Uses.cfg.uses[use].pick))
			var grow: Dictionary = Trades.growing(use, h.get("near", {})) if why == "" and Trades.planted(use) else {}      # GROW1
			if not grow.is_empty():
				tell.text = short + ". " + TerraceTool.grow_words(str(Trades.cfg.trades[use].near), {"bears": 0.0, "left": grow.left})
			if not W.is_empty():
				tell.text = (tell.text if why != "" else short + ".") + "\n" + str(W.words)
			tell.add_theme_color_override("font_color", CardKit.col("wait" if why != "" else "quiet")))
