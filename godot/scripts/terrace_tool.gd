class_name TerraceTool
extends RefCounted
## K7 (26 Dec 2026): the Terraces tool, for plot_field.gd: what the player clicks, the preview and its words, paying, building, taking back and pulling
## down. Where a wall may run and what it does to the ground is scripts/terraces.gd; the height lines on the hill are scripts/terrace_view.gd; numbers
## and words are in data/terraces.json. The mouse and the keys are plot_field.gd's: nothing here reads them.

var f: PlotField
var draft: Terraces.Draft = null            # the wall in hand, from its first click on
var plan := {}                              # what it would be up to the pointer
var town := 0                               # the town that pays for it
var built := []                             # for Ctrl+Z, while the tool is in hand: [{wall, were: [the walls it was joined from], town, and once it is finished stone, parts (where that stone is from)}]
var crop := ""                              # what the next wall is planted with ("" = nothing): chosen in the tool's row and kept
var picked := 0                             # the wall whose card is open
var ground_due := false                     # a terrace was finished: the ground it kept is to be given free (ground_new)
var _near: Terraces.Draft = null            # the height line under the pointer
var _near_for := -1                         # ... as the walls were then
var _stop := []                             # what stands in the town: [middle, how far, Terraces.town_stop, for which town as it was]
var _flat := {}                             # the preview's flat ground: {side, long, sheet}
var _flat_at := 0
var _later := false
var _drawn: MeshBuilder = null               # the preview of the wall in hand as it was last drawn
var _ghost: MeshBuilder = null               # ... kept after the click until the wall itself stands there (some tenths of a second), so that the hill is not bare in between
var last := {}                              # for the timing notes: how long a look at the pointer took (ms)
const Plan := preload("res://scripts/terrace_plan.gd")
var plans: Plan                              # TH1: a wall that is drawn, or one that stands, as a plan on the hill while he chooses its height
var high := 0.0                             # ... how high the next walls are begun (0: the normal height): the last one he chose, while the tool is in hand
var reshape := false                        # ... the button Height: a click on a terrace makes it a plan again
var _others := {}                           # ... the line under the pointer for walls of other heights: height -> Draft


func _init(field: PlotField) -> void:
	f = field
	Terraces.ready()
	plans = Plan.new(self)


static func T() -> Dictionary:
	return Terraces.cfg.tool


static func say(what: String) -> String:
	return str(Terraces.cfg.say[what])


static func on() -> bool:
	return PlotField.land == "island"


static func metres(x: float) -> String:
	return ("%.1f" % x).trim_suffix(".0")


func in_hand() -> bool:
	return f.tool == "terrace"


func drawing() -> bool:
	return in_hand() and draft != null


## What the tool's row shows, in a word (it is laid out again when this changes).
func ui_key() -> String:
	return "%s%s%s%d.%d%s%s" % [draft != null, plans.ui_key(), reshape, built.size(), f.salts().built.size(), crop, f.fertility_view != null and f.fertility_view.layer] if in_hand() else ""


# ---------------------------------------------------------------- O13: does it grow here?

## What the ground at a spot gives of a crop, Fertility.NONE to FULL; -1 off the land.
func soil_at(kind: String, p: Vector2) -> int:
	return Fertility.level(kind, p) if Island.which(p.x, p.y) >= 0 and PlotField.height(p.x, p.y) > 0.6 else -1


## The ground of a planned wall for what it would be planted with ({} = nothing is chosen, or it goes on from a wall that is planted already).
## `S` = the wall as it would be (Terraces.shape), if that is known.
func soil_of(P: Dictionary, S := {}) -> Dictionary:
	if crop == "" or not P.get("ok", false) or not Terraces.joins(P).is_empty():
		return {}
	return Fertility.of_wall(Terraces.shape(P) if S.is_empty() else S, crop)


func soil_no(what: String, kind: String) -> String:
	return str(Fertility.cfg.say[what]) % Fertility.title(kind)


## The tool's row: what the next walls are planted with.
func choose(kind: String) -> void:
	if (kind == "salt") != (crop == "salt"):                   # O14: salt pans are placed, not drawn: no height lines
		drop()
	crop = kind
	if reshape or plans.up and not plans.old.is_empty():       # TH1: he goes on drawing
		reshape = false
		plans.drop()
	lines()
	_flat = {}
	if f.fertility_view != null:                               # O13: the land shows where it grows
		f.fertility_view.planting(crop if in_hand() else "")
	_redraw()


## TH1: the button Height: from now on a click on a terrace makes it a plan again; once more, and he draws walls again.
func reshape_now(yes: bool) -> void:
	drop()
	reshape = yes
	if crop == "salt":
		crop = ""
	if f.fertility_view != null:
		f.fertility_view.planting("" if yes else crop)
	f.note = ""
	lines()
	_redraw()


## The height lines are for drawing: away while a plan stands, while a terrace is picked for another height, and for salt pans.
func lines() -> void:
	if f.terrace_view != null:
		f.terrace_view.show_lines(in_hand() and on() and crop != "salt" and not reshape and not plans.up)


## How high the next wall is begun.
func want() -> float:
	return high if high > 0.0 else Terraces.H


func hint() -> String:
	if not on():
		return say("off")
	if crop == "salt":                                         # O14
		return SaltTool.say("tip")
	if plans.up:                                               # TH1
		return say("choose")
	if reshape:
		return say("pick")
	if draft == null and Terraces.is_crop(crop):                 # DEMO-TERR3
		return say("first") + " " + str(FlatFields.C().say.tip)
	return say("next") if draft != null else say("first")


# ---------------------------------------------------------------- where the pointer is

## What stands in the town round a spot, gathered once and kept while neither the town nor the pointer goes far.
func _stands(p: Vector2) -> Callable:
	var far := float(Terraces.cfg.limits.most_long) + 30.0
	var key := "%s|%d" % [f._zd_key(), f.plots.houses.size()]
	if _stop.is_empty() or _stop[3] != key or (_stop[0] as Vector2).distance_to(p) > 40.0:
		_stop = [p, far, Terraces.town_stop(f, p, far + 40.0), key]
		_near = null
	return _stop[2]


## The height line nearest a spot, as a wall that would begin there. The same one again while the pointer goes along it: what stands in its way
## is looked up once.
func line_at(p: Vector2) -> Terraces.Draft:
	var stop := _stands(p)
	if _near_for != Terraces.version:                          # (a wall more or less)
		_near_for = Terraces.version
		_near = null
	var s := Terraces.snap(p)
	if s.is_empty():
		return null
	if _near != null and _near.from.isle == s.isle and _near.from.K == s.K and _near.high == want():
		var on_it := _near.place(s.at)
		if on_it.z < 0.05 and on_it.y < 30.0:
			return _near
	_near = Terraces.Draft.new(s.at, stop, s.K, {}, null, want())
	_others = {}                                               # (TH1: of this line)
	return _near


## TH1: the height a wall can be begun with at a spot, as [the line for it, why none can be ("")]: the one wanted, or where the hill is too gentle or too steep for that
## one, or a wall of another height stands right there on the same line, another.
func fits(p: Vector2) -> Array:
	var d := line_at(p)
	if d == null:
		return [null, "off"]
	if _others.is_empty():
		_others[d.high] = d
	var on_it := d.place(Terraces.snap(p, d.from.K).get("at", p))
	var why := _no_room(d, on_it)
	if why in ["deep", "steep", "wall", "short"]:
		for h in Terraces.heights():
			if absf(h - d.high) < 0.01 or why == "deep" and h > d.high or why == "steep" and h < d.high:
				continue
			if not _others.has(h):
				_others[h] = d.other(h)
			if _no_room(_others[h], on_it) == "":
				return [_others[h], ""]
	return [d, why]


func _no_room(d: Terraces.Draft, on_it: Vector3) -> String:
	var why := d.blocked(int(on_it.x), roundi(on_it.y))
	if why == "" and not d.has_room(int(on_it.x), roundi(on_it.y)):      # (a line that is red for want of room: said at once, not after the first click)
		why = "short"
	return why


## Why no wall can begin at a spot, in words; "" = one can.
func not_here(p: Vector2) -> String:
	if not on():
		return say("off")
	if not f.charted_at(p):
		return say("sea")
	if flat_here(p):                                           # DEMO-TERR3: flat ground: a field, no wall
		return ""
	var why: String = fits(p)[1]
	if why == "" and crop != "" and soil_at(crop, p) == Fertility.NONE:      # O13: red ground cannot be planted
		return soil_no("not_here", crop)
	return say("not_here") % Terraces.word(why) if why != "" else ""


# ---------------------------------------------------------------- DEMO-TERR3: flat fields

## Is a crop chosen, and the ground here flat enough to be sown with no wall?
func flat_here(p: Vector2) -> bool:
	return in_hand() and on() and Terraces.is_crop(crop) and not reshape and not plans.up and draft == null and f.charted_at(p) \
		and FlatFields.may_at(Island.which(p.x, p.y) if Island.n > 0 else -1, p) == ""


## Sow a flat field round a spot with the crop chosen. "" when it was, else why not (it has told what happened itself).
func sow(p: Vector2) -> String:
	var P := FlatFields.plan(p, crop, _stands(p))
	if not P.ok:
		return say("not_here") % Terraces.word(str(P.why))
	var F := FlatFields.add(P, f.owner_town(p, true))
	LastActs.did("built: flat field", p)
	var FS: Dictionary = FlatFields.C().say
	var g := Terraces.growth(crop, int(F.since))
	if f.trees != null:
		f.trees.planted()
	_changed(str(FS.sown) % [str(Terraces.crop_of(crop).what), int(P.sown), int(g.left)] + (str(FS.half) if int(P.level) == Fertility.HALF else ""))
	return ""


## Delete the flat field under a spot (the tool that deletes things). False: there is none.
func delete_field(p: Vector2) -> bool:
	var id := FlatFields.field_at(p)
	if id == 0:
		return false
	FlatFields.remove(id)
	if f.trees != null:
		f.trees.planted()
	_changed(str(FlatFields.C().say.delete))
	return true


# ---------------------------------------------------------------- clicks and keys

func click() -> void:
	if crop == "salt":                                         # O14
		f.salts().click()
		return
	if plans.up:                                               # TH1: (the ground does nothing now: the buttons do)
		return
	if reshape:
		plans.pick(f._hover)
		return
	if draft != null:
		finish()
		return
	if flat_here(f._hover):                                    # DEMO-TERR3
		var said_ := sow(f._hover)
		if said_ != "":
			_say(said_)
		_redraw()
		return
	var why := not_here(f._hover)
	if why != "":
		_say(why)
	else:
		var s := Terraces.snap(f._hover)
		draft = Terraces.Draft.new(s.at, _stands(s.at), s.K, {}, null, fits(f._hover)[0].high)
		if draft.why != "":                                    # (just beside what is in the way: the pointer's spot was all right, its metre is not)
			_say(say("not_here") % Terraces.word(draft.why))
			draft = null
		else:
			town = f.owner_town(s.at, true)
			f.note = ""
	_redraw()


## Enter, a right-click or the second click: the wall is a plan now (TH1), and he chooses its height. Enter or a right-click again builds it. False when none was begun.
func finish() -> bool:
	if in_hand() and plans.up:
		plans.build()
		return true
	if not drawing():
		return false
	draft = Terraces.Draft.new(draft.from.at, _stands(draft.from.at), draft.from.K, {}, null, draft.high)      # (looked at afresh: the town may have changed while he was drawing)
	plan = draft.to(f._hover)
	var S := Terraces.shape(plan) if plan.ok else {}
	plan["soil"] = soil_of(plan, S)                            # O13
	var why := check(plan)
	if why != "":
		if not begun(plan):                                    # (too short yet is no refusal: the row under the hint says so)
			_say(why)
	else:
		plans.open_new(draft, plan, f._hover, S)
		draft = null                                           # (Esc drops the plan: nothing is being drawn then; Backspace begins it again)
	_redraw()
	return true


## Backspace: the first click is taken back (TH1: from a plan he goes back to drawing its length).
func undo() -> bool:
	if in_hand() and plans.up:
		plans.back()
		return true
	if not drawing():
		return false
	drop()
	f.note = ""
	_redraw()
	return true


## Esc: the wall in hand is given up; false when there is none (then the tool is put away).
func again() -> bool:
	if in_hand() and plans.up:                                 # TH1
		plans.drop()
		f.note = ""
		lines()
		_redraw()
		return true
	if in_hand() and reshape:
		reshape_now(false)
		return true
	if not undo():
		return false
	f.note = say("gave")
	_redraw()
	return true


## Ctrl+Z: the first click, or the last wall that was built, all of its stone with it.
func take_back() -> bool:
	if not in_hand():
		return false
	if undo():
		return true
	if crop == "salt":                                         # O14
		return f.salts().take_back()
	while not built.is_empty():
		var b: Dictionary = built.pop_back()
		if not is_same(Terraces.wall(b.wall.id), b.wall):      # (pulled down since, or made longer)
			continue
		var works: bool = Terraces.under_way(b.wall)              # N17: what has come of its stone goes back
		if b.has("less") and not works:                        # TH1: it was made lower: the stone that came back goes into it again
			var held_ := Terraces.holds(b.wall, _stands(b.wall.line[0]))
			if held_ != "":
				_say(say("holds_high") % Terraces.word(held_))
				built.clear()
				return true
			Terraces.put_back(b.wall, b.were)
			var owner := Towns.book(b.town)
			var n_ := mini(int(b.less), int(owner.stock.get("stone", 0)))
			if n_ > 0:
				Stock.take(owner, "stone", n_, "building")
				Records.note(int(owner.id), "stone", "building", n_)
			_changed(say("as_was"))
			return true
		var stone := int(b.wall.site.stone) if HarbourSite.is_one(b.wall) else (int(b.wall.paid) if works else int(b.stone))
		var parts: Dictionary = Origins.heap(b.wall.site) if HarbourSite.is_one(b.wall) else (b.wall.get("stone_from", {}) if works else b.parts)
		var held := "" if works else (Terraces.holds(b.wall, _stands(b.wall.line[0])) if (b.were as Array).is_empty() or b.has("again") else _new_part_holds(b))
		if held != "":
			_say(say("holds") % Terraces.word(held))
			built.clear()
			return true
		if works:
			BuildLive.call_off(f, str((b.wall.get("site", {}) as Dictionary).get("key", "")))
		Terraces.put_back(b.wall, b.were)
		_ghost = null
		var book := Towns.book(b.town)
		Stock.put(book, "stone", stone, "back", parts)
		Records.note(int(book.id), "stone", "back", stone)
		_changed(say("back") % stone if not b.has("again") else say("as_was"))
		if works:
			ground_new(false)
		return true
	return true


## What stands on the part of a joined wall that would go ("" = nothing): the part that none of the walls it was joined from had raised.
func _new_part_holds(b: Dictionary) -> String:
	var rest: Dictionary = b.wall.duplicate()
	rest["w"] = {}
	for q in b.wall.w:
		if not (b.were as Array).any(func(o): return float(o.w.get(q, 0.0)) >= float(b.wall.w[q]) - 0.01):
			rest.w[q] = b.wall.w[q]
	return Terraces.holds(rest, _stands(b.wall.line[0]))


## Another tool, another game: nothing half drawn stays.
func drop() -> void:
	f.salts().drop()                                          # O14
	plans.drop()                                              # TH1
	draft = null
	plan = {}
	_near = null
	_stop = []
	_flat = {}
	_drawn = null
	_ghost = null


## TerraceView: every wall built so far is to be seen now.
func stands() -> void:
	if _ghost != null:
		_ghost = null
		f._draw_preview()


## The tool is picked up or put away.
func held(yes: bool) -> void:
	if not yes:
		built = []
		f.salts().built = []
	reshape = false                                           # TH1
	high = 0.0
	lines()
	if f.fertility_view != null:                               # O13
		f.fertility_view.planting(crop if yes else "")


# ---------------------------------------------------------------- building, paying, pulling down

func _payer() -> String:
	var n := str(Towns.book(town).name)
	return n if n != "" else say("town")


## Why this wall may not be built, in words ("" = it may).
func check(P: Dictionary) -> String:
	var L: Dictionary = Terraces.cfg.limits
	if P.is_empty():
		return say("next")
	if not P.ok:
		if float(P.get("asked", 0.0)) < float(L.least_long):
			return say("further") % int(L.least_long)
		if str(P.get("stops", "")) != "":
			return say("no_room") % [int(L.least_long), Terraces.word(P.stops)]
		return say("not_here") % Terraces.word(P.why)
	if int(P.stone) <= 0:
		return say("there")
	if P.has("soil") and not (P.soil as Dictionary).is_empty() and int(P.soil.level) == Fertility.NONE:      # O13
		return soil_no("wall", crop)
	return HarbourSite.short_words(price(P), Towns.book(town).stock, _payer()) if not HarbourSite.on() else ""      # (N17: too little stone is no reason: it is begun and the rest follows)


static func price(P: Dictionary) -> Dictionary:
	return {"stone": int(P.stone)}


## Is the pointer still too near the first click?
func begun(P: Dictionary) -> bool:
	return not P.is_empty() and not P.ok and P.has("at") and float(P.asked) < float(Terraces.cfg.limits.least_long) and str(P.get("stops", "")) == ""


## Is stone all that is missing?
func short(P: Dictionary) -> bool:
	return not P.is_empty() and P.ok and int(P.stone) > int(Towns.book(town).stock.get("stone", 0))


static func good_for(deep: float) -> String:
	var out := ""
	for u in T().uses:
		if deep >= float(u[0]):
			out = str(u[1])
	return out


static func _span(D: Array) -> String:
	var a := roundi(D[0])
	var b := roundi(D[1])
	return str(a) if a == b else "%d to %d" % [a, b]


func words(P: Dictionary) -> String:
	if P.is_empty() or not P.ok or int(P.stone) <= 0:
		return check(P)
	var cost := say("stone") % int(P.stone)
	var with := Terraces.joins(P)
	var grows := Terraces.joined_crop(with, crop)
	if not with.is_empty():
		cost += ", " + (say("joins_crop") % Terraces.crop_of(grows).what if grows != "" and grows != crop else say("joins"))
	var t := say("plan") % [P.long, _span(P.deep), cost, good_for((float(P.deep[0]) + float(P.deep[1])) * 0.5)]
	if str(P.stops) != "":
		t += " " + str(Terraces.cfg.say.stops_at.get(P.stops, say("stops") % Terraces.word(P.stops)))
	elif float(P.asked) > float(Terraces.cfg.limits.most_long):
		t += " " + say("longest") % int(Terraces.cfg.limits.most_long)
	if grows != "":
		if grows == crop:
			t += say("planted") % [Terraces.crop_of(grows).what, int(Terraces.growth(grows, Records.today).left)]
		if with.is_empty() and _flat.has("area") and float(_flat.area) < float(Terraces.cfg.crops.least_area):      # (O13: of ground on which it grows)
			t += say("small") % [Trades.cfg.trades[Terraces.crop_of(grows).trade].name.trim_suffix(" family"), roundi(_flat.area), int(Terraces.cfg.crops.least_area)]
		elif int((P.get("soil", {}) as Dictionary).get("level", Fertility.FULL)) == Fertility.HALF:      # O13
			t += str(Fertility.cfg.say.half_wall)
	if short(P):
		t += " " + HarbourSite.short_words(price(P), Towns.book(town).stock, _payer())
	return t


## Build it. Returns why not, or "". N17: the masons lay it stone by stone, and where the town has too little stone it is begun with what it can spare; the rest is
## carried there day by day (field_daily.gd harbour_sites_day), as for a quay.
func build(P: Dictionary) -> String:
	var t0 := Time.get_ticks_usec()
	if not P.is_empty():
		P["soil"] = soil_of(P)                                 # O13
	var why := check(P)
	if why != "":
		return why
	var n := int(P.stone)
	var w := Terraces.begin(P, {"town": town, "next_crop": Terraces.joined_crop(Terraces.joins(P), crop), "site": HarbourSite.begin(price(P))})
	var lacks := _stone_to(w, P)
	last["built"] = (Time.get_ticks_usec() - t0) / 1000.0
	built.append({"wall": w, "were": [], "town": town})
	_begun(w, say("built") % [P.long, n], lacks)
	return ""


## Its stone: all of it if the town has it, and the masons lay it; else what the town can spare, and the rest follows (true).
func _stone_to(w: Dictionary, P: Dictionary) -> bool:
	var n := int(P.stone)
	var lacks := short(P)
	HarbourSite.lay_from(w.site, 0.0)
	var left := n
	if lacks:
		left = int(f.site_spare(town).stone)
		for o in f.site_list(town):                              # one begun before it is served first
			if not is_same(o, w):
				left -= int(HarbourSite.lacks(o.site).get("stone", 0))
		f.ask_site(w, "stone", clampi(left, 0, n))               # (O11 step 6: carried there)
	else:
		f._into_site(w, "stone", n)
	if not lacks:
		all_in(w)
	return lacks


func _begun(w: Dictionary, told: String, lacks: bool) -> void:
	draft = null
	plan = {}
	_flat = {}
	_ghost = _drawn if in_hand() else null
	_drawn = null
	f._land_ways.clear()
	ground_new(false)                                          # (no lane, plot or building may be planned there now)
	_say(told if not lacks else str(HarbourSite.cfg.words.begun) % [say("name"), HarbourSite.words({"stone": int(w.site.stone) + HarbourSite.on_way(w.site)}), HarbourSite.words(HarbourSite.lacks(w.site)), _payer()])
	_redraw()


## TH1: a wall that stands is made higher or lower (P = Terraces.at_height). The old one stays and works until the last stone lies. Returns why not, or "".
func rebuild(old: Dictionary, P: Dictionary) -> String:
	var t0 := Time.get_ticks_usec()
	town = int(old.town)
	var more := {"town": town, "less": int(P.less)}
	more["site" if int(P.stone) > 0 else "laying"] = HarbourSite.begin(price(P)) if int(P.stone) > 0 else {}      # (one or the other from the start: that says that it is being built)
	var w := Terraces.begin_again(old, P, more)
	var lacks := false
	if int(P.stone) > 0:
		lacks = _stone_to(w, P)
	else:
		w["laying"] = TerraceWork.last_part(w, 0.0)
	last["built"] = (Time.get_ticks_usec() - t0) / 1000.0
	var b := {"wall": w, "were": [], "town": town, "again": true}
	if int(P.less) > 0:
		b["less"] = back_of(int(P.less))
	built.append(b)
	_begun(w, say("higher" if float(P.high) > Terraces.high_of(old) else "lower") % metres(P.high), lacks)
	return ""


static func back_of(stone: int) -> int:
	return int(floor(stone * float(Coin.cfg.refund_share)))


## All of its stone has come: the masons lay the last of it, then it is finished (go_on).
static func all_in(w: Dictionary) -> void:
	w["paid"] = int(w.site.price.stone)
	w["stone_from"] = Origins.heap(w.site)
	w["laying"] = TerraceWork.last_part(w, float(HarbourSite.laid(w)[0]))
	w["site"] = {}


## A terrace was begun, finished or given up: what the Roads and Plots tools take for free ground is worked out anew at once, not with the next change to the town.
## `parts`: the drawing and the families' day in pictures of their own (nobody clicked: the game must not stand still for it).
func ground_new(parts: bool) -> void:
	ground_due = false
	f._set_piazza_fronts()                                     # (the ground no plot may cover)
	f.refresh(f.plan_stale() and not Suggest.asked(), parts)


## Every picture, and at the end of each day: the ground behind the masons is raised as they go on (`ground`: it may be now), and a wall whose last stone lies is finished: it
## is one with those beside it, and planted. `quiet`: in the middle of the day's work, which tells and works out the rest by itself. Returns what there is to tell then.
func go_on(quiet := false, ground := true) -> String:
	var told := PackedStringArray()
	var ended := false
	for w in Terraces.walls.filter(Terraces.under_way):
		if not TerraceWork.done(w):
			var up := TerraceWork.raised(w)
			if ground and up > float(w.built) + 1e-4:
				Terraces.grow(w, up)
			continue
		var had := picked == int(w.id)
		var D := Terraces.finish(w)
		ended = true
		for b in built:                                         # (Ctrl+Z still takes it back)
			if is_same(b.wall, w):
				b.wall = D.wall
				b.were = D.were
				b["stone"] = int(w.paid)
				b["parts"] = w.get("stone_from", {})
		if w.has("instead") and back_of(int(w.get("less", 0))) > 0:      # TH1: made lower: the stone that is left over, as when a wall is pulled down
			var book := Towns.book(int(w.town))
			var n := back_of(int(w.less))
			Stock.put(book, "stone", n, "back")
			Origins.gain(book, str(book.get("stone_origin", "plain")), n)
			Records.note(int(book.id), "stone", "back", n)
		var t := say("done_high") % metres(Terraces.high_of(D.wall)) if w.has("instead") else say("done") if str(D.wall.crop) == "" else say("done_crop") % Terraces.crop_of(str(D.wall.crop)).what
		if quiet:
			f._land_ways.clear()
			told.append(t)
		else:
			ground_due = true
			_changed(t)
		if had:                                                 # (its card is open: it shows the finished wall)
			f.open_terrace(D.wall)
	if quiet:
		ground_due = ground_due or ended                       # (the town is being worked out just now: straight after it, terrace_view.gd _process)
	elif ground_due and not f.rules_due():                     # once for all that were finished together
		ground_new(true)
	return " ".join(told)


## Every wall whose stone is all there is finished at once (tests, pictures).
func done_now() -> void:
	for w in Terraces.walls:
		if w.has("laying"):
			w.laying.t0 = HarbourSite.now() - float(w.laying.secs) - 1.0
	go_on()


## What comes back when it is pulled down.
static func back(w: Dictionary) -> int:
	if HarbourSite.is_one(w):
		return int(HarbourSite.back(w.site, float(Coin.cfg.refund_share)).stone)
	return int(floor(float(w.paid) * float(Coin.cfg.refund_share)))


## Why a wall cannot be pulled down now, in words ("" = it can). `what`: how it is said (TH1: "holds_high": why its height cannot be changed).
func holds(w: Dictionary, what := "holds") -> String:
	if Terraces.under_way(w):                                  # (nothing stands there yet)
		return ""
	for o in Terraces.walls:
		if Terraces.under_way(o) and o.isle == w.isle and o.K == w.K and [o.line[0], o.line[o.line.size() - 1]].any(func(p) -> bool: return Terraces.near_on(w.line, Terraces.lengths(w.line), p).y < 0.05):
			return say("holds_works")
	var mid: Vector2 = w.line[w.line.size() / 2]
	var t := Terraces.holds(w, Terraces.town_stop(f, mid, float(w.len) * 0.5 + 20.0))
	return say(what) % Terraces.word(t) if t != "" else ""


## Pull it down (its card, or the tool that takes things away). False when it has to stay.
func pull_down(w: Dictionary) -> bool:
	var why := holds(w)
	if why != "":
		_say(why)
		return false
	var n := back(w)
	var book := Towns.book(int(w.town))
	BuildLive.call_off(f, str((w.get("site", {}) as Dictionary).get("key", "")))
	Terraces.remove(w.id)
	if n > 0:
		Stock.put(book, "stone", n, "back")
		Origins.gain(book, str(book.get("stone_origin", "plain")), n)
		Records.note(int(book.id), "stone", "back", n)
	picked = 0
	_changed(say("pulled") % n if not w.has("instead") else say("as_was"))
	if Terraces.under_way(w):                                  # (its ground is free again for lanes and plots)
		ground_new(false)
	return true


## Plant something else on a wall that stands (its card), or clear it ("").
func plant(w: Dictionary, kind: String) -> void:
	if not w.is_empty() and Terraces.is_crop(kind) and int(Fertility.of_wall(w, kind).level) == Fertility.NONE:      # O13
		_say(soil_no("wall", kind))
		return
	if not w.is_empty() and Terraces.under_way(w):             # N17: it is planted when it is finished
		if str(w.next_crop) != kind:
			w["next_crop"] = kind
			_say(say("works_set") % Terraces.crop_of(kind).what if kind != "" else say("works_cleared"))
		return
	if w.is_empty() or str(w.crop) == kind:
		return
	Terraces.set_crop(w.id, kind)
	var grows := grow_words(kind, Terraces.growing(w)) if kind != "" else ""      # GROW1
	_changed((say("set") % Terraces.crop_of(kind).what + (" " + grows if grows != "" else "")) if kind != "" else say("cleared"))


## A wall came, went or was planted. (The ground, its stones and its plants follow by themselves: TerraceView.) How far every house is from the nearest vines, lemons
## and olives is measured again; only where that changes what a grower does is the town's day worked out again. `said_`: what to tell the player, with who stands idle now.
func _changed(said_: String) -> void:
	measure()
	f._land_ways.clear()                                       # (and who walks to his trees goes round the walls as they are now)
	var again_ := false
	var idle := {}                                             # trade -> families that have nowhere to work now
	var small := {}                                            # trade -> there is one planted still, but nobody can work it
	var all := PlotField.near_all()
	for h in f.plots.houses:
		if h.kind == "annex" or not h.has("near"):
			continue
		var was: Dictionary = h.near
		var now := PlotField.near_dists(h.m, all)
		h["near"] = now
		var use := str(h.get("use", "home"))
		if not Trades.planted(use) or float(was.get(Trades.cfg.trades[use].near, INF)) == float(now.get(Trades.cfg.trades[use].near, INF)) \
				and Fertility.harvest(Trades.cfg.trades[use].near, was) == Fertility.harvest(Trades.cfg.trades[use].near, now):      # (O13: or other ground)
			continue
		again_ = true
		if Trades.no_ground(use, now) and not Trades.no_ground(use, was):
			idle[use] = int(idle.get(use, 0)) + int(h.get("families", 1))
			if not Trades.lack(use, now).is_empty():
				small[use] = true
	for use in idle:
		var n: int = idle[use]
		if n > 0:
			said_ += say("idle") % [n, str(Trades.cfg.trades[use].name).trim_suffix(" family"), "y" if n == 1 else "ies", "s" if n == 1 else "", str(Terraces.crop_of(str(Trades.cfg.trades[use].near)).patch) + (say("enough") if small.has(use) else ""), int(Trades.cfg.trades[use].near_within)]
	if again_ and not ground_due:                              # (due: go_on does it once for all)
		f.refresh(false, true)
	_say(said_)
	_redraw()


## What the town has built on every planted terrace, looked at again: when a wall or its crop changes, and whenever the town is worked out anew (plot_field.gd
## _rest_ground), so before anybody asks how far his trees are. A plot that is only approved takes nothing yet.
## (Only where something has come or gone near a wall since it was last looked at: 4 ms for each such wall here, next to nothing for the others.)
func measure() -> void:
	if not Terraces.some:
		return
	var things := []                                            # [the box round it, what it is], of all the town
	for h in f.plots.houses:
		things.append([Rect2(h.m, Vector2.ZERO).grow(12.0), hash([h.poly, h.has("pid") or h.has("of_pid") or Play.is_approved(h)])])
	for L in f.plots.lines:
		var box := Rect2(L.pts[0], Vector2.ZERO)
		for p in L.pts:
			box = box.expand(p)
		things.append([box, hash(L.pts)])
	for s in f.services:
		var far := 30.0 if not s.has("pts") else 90.0             # (a breakwall is long)
		things.append([Rect2(s.at, Vector2.ZERO).grow(far), hash([s.kind, s.at, s.get("dir"), s.get("poly"), s.get("pts"), s.get("pad_y"), s.get("land"), Towns.rim(s.at, 0.0) if Towns.has_piazza(str(s.kind)) else 0.0])])
	for P in Levelling.pads:
		things.append([Rect2(P.get("at", P.get("c", Vector2.ZERO)), Vector2.ZERO).grow(40.0), hash(P)])
	for r in f.ramps().on_ground():
		var poly := PackedVector2Array(Ramps.shape(r, 0.0, 0.5))
		things.append([Rect2(poly[0], Vector2.ZERO).grow(20.0), hash(poly)])
	for w in Terraces.walls:
		if not Terraces.is_crop(str(w.crop)):
			continue
		var all := Rect2(w.line[0], Vector2.ZERO)
		for p in w.line:
			all = all.expand(p)
		all = all.grow(float(Terraces.cfg.limits.most_deep) + 8.0)
		var near := [f.plots.half_w]
		for t in things:
			if (t[0] as Rect2).intersects(all):
				near.append(t[1])
		var seen := hash(near)
		if w.has("seen") and w.seen == seen:
			continue
		w["seen"] = seen
		var stop := Terraces.town_stop(f, w.line[w.line.size() / 2], float(w.len) * 0.5 + 20.0)
		Terraces.measure(w, func(p: Vector2) -> String:
			var t: String = stop.call(p)
			return "" if t == "plot you approved" else t)


## What stands on a terrace, in words: "houses and a lane".
func over_words(w: Dictionary) -> String:
	var over: Dictionary = w.get("over", {})
	var kinds := over.keys()
	kinds.sort_custom(func(a, b): return over[a] > over[b])
	var out := []
	for k in kinds.slice(0, 3):
		var many: bool = str(k) == "house" and f.plots.houses.filter(func(h): return h.kind != "annex" and Terraces._gone_at(w, h.m)).size() > 1
		out.append(say("houses") if many else Terraces.word(str(k)))
	return ", ".join(out.slice(0, -1)) + (" and " if out.size() > 1 else "") + str(out[-1]) if not out.is_empty() else ""


## The families who work on this terrace: growers whose nearest planted ground it is.
func workers(w: Dictionary) -> int:
	var n := 0
	var use := str(Terraces.crop_of(str(w.crop)).get("trade", ""))
	if use == "" or Terraces.fields(w).is_empty():
		return 0
	var all := Terraces.grounds(str(w.crop))
	for h in f.plots.houses:
		if h.kind == "annex" or str(h.get("use", "home")) != use or Trades.no_ground(use, h.get("near", {})):
			continue
		var best := {}
		var bd := INF
		for r in all:
			var d := maxf(0.0, (r.at as Vector2).distance_to(h.m) - float(r.radius))
			if r.has("soil"):
				d = Fertility.rank(str(r.kind), d, r.soil)      # O13: green ground before yellow
			if d < bd:
				bd = d
				best = r
		if int(best.get("wall", 0)) == int(w.id):
			n += int(h.get("families", 1))
	return n


## GROW1: the families who wait for this terrace to bear.
func waiting(w: Dictionary) -> int:
	var n := 0
	var use := str(Terraces.crop_of(str(w.crop)).get("trade", ""))
	if use == "":
		return 0
	for h in f.plots.houses:
		if h.kind == "annex" or str(h.get("use", "home")) != use or Trades.growing(use, h.get("near", {})).is_empty():
			continue
		var best := {}
		var bd := INF
		for r in Terraces.growing_all():
			var d := (r.at as Vector2).distance_to(h.m)
			if str(r.kind) == str(w.crop) and d < bd:
				bd = d
				best = r
		if int(best.get("wall", 0)) == int(w.id):
			n += int(h.get("families", 1))
	return n


## GROW1: how long what is planted still takes, in words ("" = full grown). g = Terraces.growing or growth.
static func grow_words(_crop: String, g: Dictionary) -> String:
	if int(g.get("left", 0)) <= 0:
		return ""
	var W: Dictionary = Terraces.cfg.say.grow
	var t := str(W.more if float(g.bears) > 0.0 else W.piece if bool(g.get("part", false)) else W.first)
	return t.format({"n": str(W.one) if int(g.left) == 1 else str(W.many) % int(g.left), "part": roundi(float(g.bears) * 100.0)})


## GROW1: a crop's tip with its years in it.
static func tip(kind: String) -> String:
	var K := Terraces.crop_of(kind)
	var B := Terraces.bears_of(kind)
	return str(K.tip).format({"first": Terraces.growth(kind, Records.today).left, "years": B.size() - 1, "all": Terraces.grows_for(kind)})


## What the card says about what grows there.
func crop_words(w: Dictionary) -> String:
	if str(w.crop) == "":
		return say("bare")
	var C := Terraces.crop_of(str(w.crop))
	var T_: Dictionary = Trades.cfg.trades[C.trade]
	var who := str(T_.name).trim_suffix(" family")
	var least := int(Terraces.cfg.crops.least_area)
	var t := say("grows") % C.what
	var S := Fertility.of_wall(w, str(w.crop))                  # O13
	if int(S.level) == Fertility.HALF:
		t += str(Fertility.cfg.say.half_wall)
	if float(S.sown) < Terraces.area(w) - 0.5 and float(S.sown) >= 1.0:
		t += str(Fertility.cfg.say.part_wall) % roundi(S.sown)
	t += " "
	var lack := Terraces.lack(w)
	var g := Terraces.growing(w)                                 # GROW1
	if lack == "" and not g.is_empty():
		t += grow_words(str(w.crop), g) + " "
		if Terraces.fields(w).is_empty():
			return t + say("grow_wait") % [who, int(T_.near_within), waiting(w)]
	if lack == "":
		return t + say("serves") % [HouseFacts.cap(who), int(T_.near_within), workers(w)]
	if lack == "soil":                                            # NUM1
		return t + say("card_soil") % C.what + " " + Terraces.best_words(w)
	return t + (say("card_no_tree") % who if lack == "no_tree" else say("card_" + lack) % [who, least])


## The card of a finished wall: [title, words, what comes back, why it must stay ("" = it may go)].
func card(w: Dictionary) -> Array:
	if Terraces.under_way(w):
		return _works_card(w)
	var long: float = maxf(1.0, w.len - 2.0 * Terraces.TAPER)
	var D := Terraces.deep_of(w)
	var t := say("card") % [long, metres(Terraces.high_of(w)), Terraces.area(w), _span(D), good_for((D[0] + D[1]) * 0.5)]
	var on_it := over_words(w)
	if on_it != "":
		var free := Terraces.area(w) - (w.get("gone", {}) as Dictionary).size()      # (NUM1: of all its flat: ground on which this crop does not grow was counted as taken, and one lane "stood on most of it")
		t += " " + say("card_over") % [HouseFacts.cap(on_it), "s" if (w.over as Dictionary).size() == 1 and on_it != say("houses") else "", say("most_of") if free < Terraces.area(w) * 0.5 else say("part_of"), free]
	return [say("title"), "%s\n%s\n%s" % [t, crop_words(w), say("paid") % [int(w.paid), back(w)]], back(w), holds(w)]


## N17: the same while it is being built.
func _works_card(w: Dictionary) -> Array:
	var name := str(Towns.book(int(w.town)).name)
	var t: String
	if HarbourSite.is_one(w):
		t = HarbourSite.card(w.site, say("name"), name if name != "" else say("town"), say("works_rest") % int(HarbourSite.cfg.a_day))
	else:
		t = say("works") % [maxf(1.0, float(w.len) - 2.0 * Terraces.TAPER), int(w.paid), floori(float(HarbourSite.laid(w)[0]) * 100.0)] if not w.has("instead") else say("works_done") % floori(float(HarbourSite.laid(w)[0]) * 100.0)
	if w.has("instead"):                                          # TH1
		return [say("title"), say("works_high") % [metres(Terraces.high_of(Terraces.old_of(w))), metres(Terraces.high_of(w))] + "\n" + t + "\n" + say("works_back") % back(w), back(w), ""]
	t += "\n" + say("works_back") % back(w) + "\n" + (say("works_crop") % Terraces.crop_of(str(w.next_crop)).what if str(w.next_crop) != "" else say("works_bare"))
	return [say("title"), t, back(w), ""]


var said := ""                              # the last thing told (for the tests)
func _say(t: String) -> void:
	f.note = "" if in_hand() else t                            # (the row under the hint is for what the pointer is on)
	said = t
	if f.game_ui:
		f.game_ui.toast(t)


func _redraw() -> void:
	f._draw_preview()
	f._status()


# ---------------------------------------------------------------- the preview

static func _col(k: String) -> Color:
	var c: Array = T()[k]
	return Color(c[0], c[1], c[2], c[3])


## Before the first click: the height line under the pointer lit up, red where nothing may stand, and a post as high as a wall. After it: the wall as a
## band, the flat ground behind it as a pale sheet where it will be, and in words how long, how deep and what it costs.
func preview(mb: MeshBuilder) -> void:
	if crop == "salt" and on():                                # O14
		f.salts().preview(mb)
		return
	if _ghost != null:
		mb.merge(_ghost)
	if plans.up or reshape:                                    # TH1
		plans.preview(mb)
		_hint_again()
		return
	if not on() or not f._hover_ok:
		if draft != null:
			_post(mb, draft.from.at, float(draft.from.K) * Terraces.H, _col("lit"), draft.high)
		return
	var t0 := Time.get_ticks_usec()
	if draft == null:
		_look(mb)
	else:
		_drawn = MeshBuilder.new()
		_wall(_drawn)
		mb.merge(_drawn)
	last["look"] = (Time.get_ticks_usec() - t0) / 1000.0
	_hint_again()


func _hint_again() -> void:
	if f.game_ui and f.game_ui.strip_hint:
		f.game_ui.strip_hint.text = f.tool_hint()


func _look(mb: MeshBuilder) -> void:
	f.note = not_here(f._hover)
	var d: Terraces.Draft = fits(f._hover)[0]
	if d == null or not f.charted_at(f._hover):
		return
	var E: float = d.from.K * Terraces.H
	var s: Vector2 = Terraces.snap(f._hover, d.from.K).get("at", d.from.at)
	var on_it := d.place(s)
	var mid := on_it.y if on_it.x < 0.5 else -on_it.y            # metres along: over 0 the one way, under 0 the other
	var ahead := float(T().ahead)
	var half := _thick(s, 4.4)
	var lit := _col("lit")
	var bad := _col("bad")
	var a := mid - ahead
	var pa := d.along_it(a)
	while a < mid + ahead - 0.01:
		var b := a + 1.0
		var pb := d.along_it(b)
		if pa.distance_to(pb) > 0.01:
			var m := (a + b) * 0.5
			var col := lit if d.blocked(0 if m >= 0.0 else 1, roundi(absf(m))) == "" else bad
			col.a *= smoothstep(0.0, 0.35, 1.0 - absf(m - mid) / ahead)
			_strip(mb, pa, pb, E + 0.12, E + 0.12, half, col)
		a = b
		pa = pb
	_post(mb, s, E, lit if f.note == "" else bad, d.high)


func _wall(mb: MeshBuilder) -> void:
	var P := draft.to(f._hover)
	P["soil"] = _flat.get("soil", {})                          # O13 (as of a moment ago, like the flat ground itself)
	plan = P
	f.note = words(P)
	var E: float = draft.from.K * Terraces.H
	var ok := check(P) == ""
	var col := (_col("amber") if short(P) else _col("band")) if ok else (_col("lit") if begun(P) else _col("bad"))
	_post(mb, draft.from.at, E, _col("lit"), draft.high)
	if not P.has("at"):
		return
	_post(mb, P.at, E, col, draft.high)
	if not P.ok:                                              # no wall: only the line to the pointer, in red
		var s: float = minf(float(P.asked), float(Terraces.cfg.limits.most_long))
		var a := 0.0
		while a < s:
			var b := minf(a + 1.0, s)
			_strip(mb, draft.along_it(a if P.side == 0 else -a), draft.along_it(b if P.side == 0 else -b), E + 0.12, E + 0.12, _thick(P.at, 2.2), col)
			a = b
		return
	# the band of the wall, and its top edge as a line
	var line: PackedVector2Array = P.line
	var acc := Terraces.lengths(line)
	var long := acc[acc.size() - 1]
	var top := func(s: float) -> float: return smoothstep(0.0, Terraces.TAPER, s) * smoothstep(0.0, Terraces.TAPER, long - s) * Terraces.high_of(P)
	var n := ceili(long / 0.75)
	var pa := line[0]
	var ya := 0.0
	var half := _thick(P.at, 1.6)
	var rim := col.lerp(Color.WHITE, 0.7)
	rim.a = 1.0
	for i in range(1, n + 1):
		var s := long * i / n
		var pb := Terraces.at_length(line, acc, s)
		var yb: float = top.call(s)
		if pa.distance_to(pb) > 1e-3:
			mb.quad("preview", Vector3(pa.x, E, pa.y), Vector3(pb.x, E, pb.y), Vector3(pb.x, E + yb, pb.y), Vector3(pa.x, E + ya, pa.y), Vector3.UP, col.darkened(0.06 * (i % 2)))
			_strip(mb, pa, pb, E + ya + 0.1, E + yb + 0.1, half, rim)
		pa = pb
		ya = yb
	# the flat behind it: worked out as the ground itself will be, so it takes a moment and follows a little later than the line
	var moved: bool = _flat.is_empty() or _flat.side != P.side or absf(_flat.long - float(P.long)) > float(T().snap)
	var pale := _col("flat") if ok else _col("bad")
	if moved and Time.get_ticks_msec() - _flat_at >= int(T().look_every):
		var S := Terraces.shape(P)
		_flat = {"side": P.side, "long": float(P.long), "sheet": MeshBuilder.new(), "area": Terraces.area(S), "soil": soil_of(P, S)}
		if not (_flat.soil as Dictionary).is_empty():             # O13: only the ground on which it grows counts
			_flat["area"] = _flat.soil.sown
		P["soil"] = _flat.soil
		f.note = words(P)
		for t in flat_of(P, S):
			var c := []
			for q in t:
				c.append(Color(pale.r, pale.g, pale.b, pale.a * q[1]))
			(_flat.sheet as MeshBuilder).tri3("preview", t[0][0], t[1][0], t[2][0], Vector3.UP, Vector3.UP, Vector3.UP, c[0], c[1], c[2])
		_flat_at = Time.get_ticks_msec()
	elif moved and not _later:
		_later = true
		f.get_tree().create_timer(float(T().look_every) / 1000.0).timeout.connect(func() -> void:
			_later = false
			if is_instance_valid(f) and drawing():
				f._draw_preview())
	if _flat.has("sheet"):
		mb.merge(_flat.sheet)


## The raised ground of a planned wall as triangles in the sea's metres, each corner [where, how full (0 to 1)], each cut to the band the wall raises.
## `over`: only where the hill is higher than this (TH1).
static func flat_of(P: Dictionary, w := {}, over := -1e9) -> Array:
	if w.is_empty():
		w = Terraces.shape(P)
	var s: Dictionary = Island.isles[P.isle]
	var h: PackedFloat32Array = s.h
	var n: int = s.n
	var off: Vector2 = (s.at as Vector2) - Vector2(s.half, s.half)
	var lo: float = maxf(over, P.K * Terraces.H)                           # (from the wall's foot on: the few centimetres its face leans back are shown as flat too)
	var hi: float = Terraces.top_of(P)
	var out := []
	for k in w.squares:
		for c in [[k, k + 1, k + n + 1], [k, k + n + 1, k + n]]:
			if not (w.w.has(c[0]) or w.w.has(c[1]) or w.w.has(c[2])):
				continue
			var poly := []                                     # (x, the hill's height, z), and how full
			for q in c:
				poly.append([Vector3(q % n + off.x, h[q], q / n + off.y), float(w.w.get(q, 0.0))])
			for edge in [[lo, 1.0], [hi, -1.0]]:
				var kept := []
				for i in poly.size():
					var a: Array = poly[i]
					var b: Array = poly[(i + 1) % poly.size()]
					var da: float = (a[0].y - edge[0]) * edge[1]
					var db: float = (b[0].y - edge[0]) * edge[1]
					if da >= 0.0:
						kept.append(a)
					if (da >= 0.0) != (db >= 0.0):
						var t := da / (da - db)
						kept.append([(a[0] as Vector3).lerp(b[0], t), lerpf(a[1], b[1], t)])
				poly = kept
				if poly.is_empty():
					break
			for i in poly.size():
				var p: Vector3 = poly[i][0]
				poly[i] = [Vector3(p.x, lerpf(p.y, hi, poly[i][1]) + 0.1, p.z), poly[i][1]]
			for i in range(1, poly.size() - 1):
				out.append([poly[0], poly[i], poly[i + 1]])
	return out


## Its outline while its card is open or the pointer would pull it down.
func mark(mb: MeshBuilder, w: Dictionary, col: Color) -> void:
	var line: PackedVector2Array = w.line
	var acc := Terraces.lengths(line)
	var long := acc[acc.size() - 1]
	var E: float = w.K * Terraces.H
	var n := ceili(long / 0.75)
	var pa := line[0]
	var ya := E + 0.15
	var half := _thick(line[line.size() / 2], 2.0)
	for i in range(1, n + 1):
		var s := long * i / n
		var pb := Terraces.at_length(line, acc, s)
		var yb: float = E + 0.15 + smoothstep(0.0, Terraces.TAPER, s) * smoothstep(0.0, Terraces.TAPER, long - s) * Terraces.high_of(w)
		if pa.distance_to(pb) > 1e-3:
			_strip(mb, pa, pb, ya, yb, half, col)
		pa = pb
		ya = yb


## Half the width of a line that is about `px` points of the screen wide each side, wherever the camera is.
func _thick(p: Vector2, px: float) -> float:
	return clampf(px / f._zd_ppm(p), 0.05, 1.2)


func _strip(mb: MeshBuilder, a: Vector2, b: Vector2, ya: float, yb: float, half: float, col: Color) -> void:
	var n := (b - a).orthogonal().normalized() * half
	mb.quad("preview", Vector3(a.x - n.x, ya, a.y - n.y), Vector3(a.x + n.x, ya, a.y + n.y), Vector3(b.x + n.x, yb, b.y + n.y), Vector3(b.x - n.x, yb, b.y - n.y), Vector3.UP, col)


## A post as high as the wall will be.
func _post(mb: MeshBuilder, p: Vector2, E: float, col: Color, high_: float) -> void:
	var c := Color(col.r, col.g, col.b, 1.0)
	var wide := clampf(4.5 / f._zd_ppm(p), 0.1, 0.8)
	mb.box("preview", Vector3(p.x, E + high_ * 0.5, p.y), Vector3(wide, high_, wide), Basis(Vector3.UP, PI / 4), c.darkened(0.25))
	mb.box("preview", Vector3(p.x, E + high_ + wide, p.y), Vector3.ONE * wide * 2.4, Basis(Vector3.UP, PI / 4), c)
