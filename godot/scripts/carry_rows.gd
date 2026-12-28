class_name CarryRows
extends VBoxContainer
## O11 step 8: the live lines of a card: what lies at a building, what is on its way there, what waits and why; and a town's carriers. Pictures and numbers, few words (data/real_carry.json waits). It looks
## again by itself while the card is open (waits.refresh_s) and asks CarryNow, nobody else.

var facts := Callable()                 # -> [{"head", "tip", "goods": {good: n}}, {"wait": words, "good", "red"}, {"carriers": {kind: [out, all]}}]
var fit := Callable()                   # the card's size, when the number of lines changes
var dark := false
var _said := ""
var _next := 0.0
var _rows := 0


## The lines of one building: at = where it stands, i = its number among the placed things (-1 = a house), hid = the house. sells = what a stall sells: an empty stall says 0, not nothing.
static func building(parent: Control, field, tid: int, at: Vector2, i := -1, hid := "", on_dark := false, sells := "") -> CarryRows:
	return _new(parent, func() -> Array: return _building(field, tid, at, i, hid, sells), on_dark)


## The lines of a town's carriers: who is free now, and what waits for them.
static func carriers(parent: Control, field, tid: int) -> CarryRows:
	return _new(parent, func() -> Array: return _carriers(field, tid), false)


static func _new(parent: Control, f: Callable, on_dark: bool) -> CarryRows:
	var r := CarryRows.new()
	r.name = "CarryRows"
	r.facts = f
	r.dark = on_dark
	r.add_theme_constant_override("separation", 4)
	parent.add_child(r)
	r._look()
	return r


static func cfg() -> Dictionary:
	RealCarry.ready()
	return RealCarry.cfg.waits


static func _building(field, tid: int, at: Vector2, i: int, hid: String, sells := "") -> Array:
	var F := CarryNow.card(tid, at, i, hid)
	var out := []
	if F.is_empty():
		return out
	if sells != "" and (F.here as Dictionary).is_empty():
		F.here = {sells: 0}
	var W: Dictionary = cfg().rows
	for k in ["here", "coming", "aside"]:
		if not (F[k] as Dictionary).is_empty():
			out.append({"head": str(W[k]), "tip": str(W["tip_" + k]), "goods": F[k]})
	out.append_array(_waits(F.waits))
	var T := CarryNow.town(tid)                                # step 9: who keeps a stall fetches for it, and woodcutters for the wood store
	if hid != "":
		var by := CarryNow.fetches(T, hid)
		var said := []
		for p in by:
			var i_s := int(str(p).get_slice(":", 1))
			var name := str(Households.cfg.services[field.services[i_s].kind].name) if i_s < field.services.size() and Households.cfg.services.has(field.services[i_s].kind) else ""
			if name != "" and not said.has(name):
				said.append(name)
				out.append({"wait": str(W.fetches) % name, "good": by[p], "red": false})
	elif sells != "":
		var who := CarryNow.keepers(T, F.places)
		if not who.is_empty():
			var job: String = field.job_of(str(who[0]).get_slice(":", 1)) if str(who[0]).begins_with("p") else ""
			out.append({"wait": str(W.keeper) if job == "" else str(W.keeper_job) % job.capitalize(), "good": sells, "red": false})
	return out


## One line a good and reason, the longest wait first; what waits for a full load or for its own family is no news.
static func _waits(list: Array) -> Array:
	var by := {}
	for w in list:
		if str(w.why) in ["load", "own"]:
			continue
		var e: Dictionary = by.get_or_add("%s|%s" % [w.good, w.why], {"good": w.good, "why": w.why, "n": 0, "since": 0.0})
		e.n = int(e.n) + int(w.n)
		e.since = maxf(float(e.since), float(w.since))
	var out := by.values()
	out.sort_custom(func(a, b): return [-float(a.since), str(a.good)] < [-float(b.since), str(b.good)])
	return out.slice(0, 4).map(func(e): return {"wait": str(cfg().words[e.why]) % int(e.n), "good": e.good, "red": str(e.why) in ["none", "no_way"] or (str(e.why) == "busy" and float(e.since) >= float(cfg().red_after_h))})


static func _carriers(field, tid: int) -> Array:
	var T := CarryNow.town(tid)
	if T.is_empty():
		return []
	var few := CarryNow.short_words(T)
	return [{"carriers": CarryNow.carriers(T, field.town_mules(tid))}] + ([] if few == "" else [{"wait": few, "good": "", "pic": "stuck", "red": true}]) + _waits(CarryNow.waits_of(tid).filter(func(w): return str(w.why) in ["none", "busy", "no_way"]))


func _process(delta: float) -> void:
	_next -= delta
	if _next <= 0.0 and is_visible_in_tree():
		_look()


func _look() -> void:
	_next = float(cfg().refresh_s)
	var F: Array = facts.call()
	var said := str(F)
	if said == _said:
		return
	_said = said
	for c in get_children():
		remove_child(c)
		c.queue_free()
	for f in F:
		_line(f)
	visible = not F.is_empty()
	if F.size() != _rows and fit.is_valid():
		fit.call_deferred()
	_rows = F.size()


func _line(f: Dictionary) -> void:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(row)
	if f.has("carriers"):
		var W: Dictionary = cfg().rows
		for k in CarryNow.KINDS:
			var c: Array = f.carriers[k]
			if int(c[1]) > 0:
				var free := int(c[1]) - int(c[0])
				_pic(row, {"porter": "porters", "mule": "mules", "cart": "cart"}[k], str(W.tip_free) % [str(W.names[k]), free, int(c[1])])
				_words(row, "%d/%d   " % [free, int(c[1])])
		return
	if f.has("wait"):
		if f.has("pic"):
			_pic(row, str(f.pic), "")
		else:
			_pic(row, Track.icon_of(str(f.good)), Records.name_of(str(f.good)))
		_words(row, str(f.wait), "red" if bool(f.red) else "")
		return
	var h := _words(row, str(f.head), "quiet")
	h.custom_minimum_size.x = 76
	h.tooltip_text = str(f.tip)
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	var goods: Array = (f.goods as Dictionary).keys()
	goods.sort_custom(func(a, b): return [-int(f.goods[a]), str(a)] < [-int(f.goods[b]), str(b)])
	for g in goods:
		var pic := _pic(row, Track.icon_of(str(g)), "%d %s. %s" % [int(f.goods[g]), Records.name_of(str(g)), str(f.tip)])
		_words(row, str(int(f.goods[g])) if pic else "%d %s" % [int(f.goods[g]), Records.name_of(str(g))])


func _pic(row: Control, icon: String, tip: String) -> bool:
	var t := GameUI.icon(icon)
	if t == null:
		return false
	var p := TextureRect.new()
	p.texture = t
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.custom_minimum_size = Vector2(26, 26)
	p.tooltip_text = tip
	row.add_child(p)
	return true


func _words(row: Control, text: String, tone := "") -> Label:
	var l: Label
	if dark:
		l = HouseCardNew.label(row, text, "text", HouseCardNew.col("red") if tone == "red" else HouseCardNew.col("quiet") if tone == "quiet" else null)
	else:
		l = GameUI.style_label(Label.new(), "quiet" if tone == "quiet" else "text")
		l.text = text
		if tone == "red":
			l.add_theme_color_override("font_color", Color(str(GameUI.cfg.colours.get("short", "b5351c"))) if GameUI.cfg.get("colours", {}).get("short", "") is String else Color(0.71, 0.21, 0.11))
		row.add_child(l)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l
