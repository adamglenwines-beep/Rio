class_name SaltTool
extends RefCounted
## O14 (28 Dec 2026): salt pans in the player's hand, for plot_field.gd and the Terraces tool, behind whose button they stand: the outline under the pointer,
## the click, paying, taking back, and the words of the card. Where they fit is scripts/salt_pans.gd. The mouse and the keys are plot_field.gd's.

var f: PlotField
var built := []                             # for Ctrl+Z, while the tool is in hand: [the work, its town, stone, coin]
var last := {}                              # for the timing notes: how long the last look took (ms), and how many it needed
var _search: SaltPans.Search = null
var _shown := {}                            # what the last search that was finished found
var _seen := {}                             # what is known of the fields of the lines in hand
var _seen_for := []                         # ... for which lines, and which town
var _spots := {}                            # square metre -> what of the town stands there
var _stop: Callable
var _stop_at := Vector2.INF
var _town_key := ""
var _later := false


func _init(field: PlotField) -> void:
	f = field
	SaltPans.ready()


static func say(what: String) -> String:
	SaltPans.ready()
	return str(SaltPans.cfg.words[what])


func in_hand() -> bool:
	return f.tool == "terrace" and f.terraces().crop == "salt"


# ---------------------------------------------------------------- where they would lie

## What of the town stands at a spot, "" = nothing. Looked up once for each square metre, as long as the town stays as it is.
func _stands(p: Vector2) -> String:
	var q := Vector2i(p.round())
	if not _spots.has(q):
		var t: String = _stop.call(p)
		if t == str(Households.cfg.services[SaltPans.KIND].name):      # (other pans in the same lines say for themselves which fields they have)
			t = "pans" if SaltPans.list.any(func(s) -> bool: return not SaltPans.Search.is_same_lines(s.frame, _search.frame) and SaltPans.covers(s, p, float(SaltPans.cfg.size.gap))) else ""
		if t == "" and f.plots.lane_dist(p) < f.plots.half_w + float(SaltPans.cfg.size.clear):
			t = "lane"
		if t == "" and not Terraces.walls_at(p).is_empty():
			t = "wall"
		_spots[q] = t
	return _spots[q]


## A search for the place under a spot, with all that is known already.
func _search_at(p: Vector2) -> SaltPans.Search:
	var i := Island.which(p.x, p.y)
	var F := SaltPans.frame_at(i, p)
	var key := "%s|%d|%d|%d" % [f._zd_key(), f.plots.houses.size(), Terraces.version, SaltPans.list.size()]
	if key != _town_key or _stop_at.distance_to(p) > 45.0:
		_stop = Terraces.town_stop(f, p, 100.0)
		_stop_at = p
		_town_key = key
		_spots = {}
		_seen_for = []
	var now := [F, _town_key]
	if now != _seen_for:
		_seen_for = now
		_seen = {}
	return SaltPans.Search.new(i, p, F, _stands, _seen)


## Why no pans can be here at all, before anything is looked for ("" = look).
func _not_here(p: Vector2) -> String:
	var i := Island.which(p.x, p.y)
	if PlotField.land != "island" or i < 0:
		return say("no")
	if not f.charted_at(p):
		return say("sea")
	return say("off") if Fertility.on_isle(i, "salt") == Fertility.NONE else ""


## The whole answer for one spot, at once (a click; a script): {ok, words, ...as Search.out}.
func find(p: Vector2) -> Dictionary:
	var no := _not_here(p)
	if no != "":
		return {"ok": false, "words": no, "fields": {}}
	_search = _search_at(p)
	_search.go()
	return _told(_search.out)


func _told(R: Dictionary) -> Dictionary:
	if not R.has("words"):
		R["words"] = say("price") % [roundi(R.area), Coin.price(SaltPans.KIND)] if R.ok else _why(str(R.why))
	return R


static func _why(why: String) -> String:
	if why in ["no", "low", "off", ""]:
		return say("no")
	return say("room") % int(SaltPans.cfg.size.least) if why in ["room", "pans"] else say("way") % Terraces.word(why).trim_prefix("a a ")


# ---------------------------------------------------------------- the click

func click() -> void:
	var why := build(f._hover)
	_say(why if why != "" else say("done"))
	f._draw_preview()
	f._status()


## Build the pans whose outline is seen with the pointer there. "" or why not.
func build(p: Vector2) -> String:
	var R := find(p)
	if not R.ok:
		return R.words
	var tid := f.owner_town(p)
	var poor := Coin.cannot_afford(SaltPans.KIND, tid)
	if poor != "":
		return poor
	var s := SaltPans.build(R)
	Coin.pay(SaltPans.KIND, tid)
	if Coin.last_stone != "":
		s["stone"] = Coin.last_stone
	s["town"] = tid
	f.services.append(s)
	built.append([s, tid, Coin.cost_stone(SaltPans.KIND), Coin.cost(SaltPans.KIND)])
	_changed()
	return ""


func _changed() -> void:
	_town_key = ""
	_shown = {}
	f._save_services()
	f.refresh(false)


## Ctrl+Z: the last pans built while the tool is in hand go again, and all they cost comes back.
func take_back() -> bool:
	while not built.is_empty():
		var b: Array = built.pop_back()
		var i := f.services.find_custom(func(s) -> bool: return is_same(s, b[0]))
		if i < 0:
			continue
		f._place_gone(i)
		f.services.remove_at(i)
		var book := Towns.book(int(b[1]))
		book.purse = int(book.purse) + int(b[3])
		book.stock["stone"] = int(book.stock.get("stone", 0)) + int(b[2])
		if b[0].has("stone"):
			Origins.gain_parts(book, {str(b[0].stone): int(b[2])})
		Records.note(int(book.id), "coin", "back", int(b[3]))
		Records.note(int(book.id), "stone", "back", int(b[2]))
		_changed()
		_say(say("back"))
		return true
	return false


func drop() -> void:
	_search = null
	_shown = {}


var said := ""                              # the last thing told (for the tests)
func _say(t: String) -> void:
	f.note = "" if in_hand() else t
	said = t
	if f.game_ui:
		f.game_ui.toast(t)


# ---------------------------------------------------------------- the outline

## The pools as they would lie, under the pointer. The search gets a share of each picture only; until it is done the last outline stays.
func preview(mb: MeshBuilder) -> void:
	if not f._hover_ok:
		return
	var t0 := Time.get_ticks_usec()
	var p := f._hover
	var no := _not_here(p)
	if no != "":
		_shown = {"ok": false, "words": no, "fields": {}, "at": p}
		_search = null
	else:
		if _search == null or _search.at.distance_to(p) > 0.25 or _town_key == "":
			_search = _search_at(p)
			last["looks"] = 0
		last["looks"] = int(last.get("looks", 0)) + 1
		var t1 := Time.get_ticks_usec()
		last["find"] = (t1 - t0) / 1000.0
		if _search.go(t1 + int(float(SaltPans.cfg.search.ms) * 1000.0)):
			_shown = _told(_search.out)
			_shown["at"] = p
		elif not _later:
			_later = true
			f.get_tree().process_frame.connect(func() -> void:
				_later = false
				if is_instance_valid(f) and in_hand():
					f._draw_preview(), CONNECT_ONE_SHOT)
	var t2 := Time.get_ticks_usec()
	if not _shown.is_empty():
		_draw(mb, _shown)
		f.note = _shown.words
	last["draw"] = (Time.get_ticks_usec() - t2) / 1000.0
	last["look"] = (Time.get_ticks_usec() - t0) / 1000.0
	if f.game_ui and f.game_ui.strip_hint:
		f.game_ui.strip_hint.text = f.tool_hint()


func _draw(mb: MeshBuilder, R: Dictionary) -> void:
	var C: Dictionary = SaltPans.cfg.colours
	var short: bool = R.ok and Coin.cannot_afford(SaltPans.KIND, f.owner_town(R.at)) != ""
	var c: Array = C.ok if R.ok and not short else C.short if short else C.bad
	var col := Color(c[0], c[1], c[2], c[3])
	var fill := Color(col.r, col.g, col.b, float(C.fill))
	var got: Dictionary = R.fields
	if got.is_empty():                                         # nothing to show the shape of: a red ring as large as one pool
		var half := f.terraces()._thick(R.at, 1.8)
		for k in 20:
			f.terraces()._strip(mb, R.at + Vector2.from_angle(TAU * k / 20.0) * 3.0, R.at + Vector2.from_angle(TAU * (k + 1) / 20.0) * 3.0, _y(R.at) + 0.2, _y(R.at) + 0.2, half, col)
		return
	var F: Dictionary = R.frame
	var mid := Vector2.ZERO
	for id: Vector2i in got:
		mid += SaltPans.spot(F, SaltPans.col_at(id.y, id.x), SaltPans.row_at(id.y)) / got.size()
	var thick: float = f.terraces()._thick(mid, 2.2)
	var thin := thick * 0.4
	if not R.has("lines"):                                     # (worked out once for each outline)
		R["lines"] = _lines_of(F, got)
	for q: Array in R.lines[0]:
		mb.tri("preview", q[0], q[1], q[2], Vector3.UP, fill)
	var dim := Color(col.r, col.g, col.b, col.a * 0.6)
	for q: Array in R.lines[1]:
		f.terraces()._strip(mb, q[0], q[1], q[2], q[2], thin if q[3] else thick, dim if q[3] else col)


## The outline of what was found: [the pools' areas in threes of corners, their walls [from, to, height, between two pools?]].
static func _lines_of(F: Dictionary, got: Dictionary) -> Array:
	var areas := []
	var walls := []
	for id: Vector2i in got:
		var q := SaltPans.ring(F, id.y, id.x)
		var y: float = got[id].hi + 0.25
		for t in [[0, 3, 6], [0, 6, 9]]:
			areas.append(t.map(func(k) -> Vector3: return Vector3(q[k].x, y, q[k].y)))
		for k in 12:
			var a := q[k]
			var b := q[(k + 1) % 12]
			var side := k / 3
			var by := id + (Vector2i(1, 0) if side == 1 else Vector2i(-1, 0))      # what lies beyond it
			if side == 0 or side == 2:
				var r := id.y + (1 if side == 2 else -1)
				var along := (k % 3 + 0.5) / 3.0
				by = Vector2i(SaltPans.col_of(r, lerpf(SaltPans.col_at(id.y, id.x), SaltPans.col_at(id.y, id.x + 1), along if side == 0 else 1.0 - along)), r)
			var inner := got.has(by)
			if not (inner and (side == 1 or side == 2)):           # (a wall between two pools is drawn once)
				walls.append([a, b, y + 0.05, inner])
	return [areas, walls]


func _y(p: Vector2) -> float:
	return maxf(0.0, PlotField.height(p.x, p.y))


## The outline of a work that stands (its card is open, or the pointer would delete it).
func mark(mb: MeshBuilder, s: Dictionary, col: Color) -> void:
	for one in s.pools + [s.yard]:
		var q: Array = one.ring
		for k in q.size():
			f.terraces()._strip(mb, q[k], q[(k + 1) % q.size()], float(one.y) + 0.35, float(one.y) + 0.35, f.terraces()._thick(q[k], 1.6), col)


# ---------------------------------------------------------------- the card

## The families who work at one of them: the same count as the day's work goes by.
func workers(s: Dictionary) -> int:
	var tid := int(s.get("town", 0))
	var own := SaltPans.list.filter(func(o) -> bool: return int(o.get("town", 0)) == tid)
	var houses := []
	for h in f.plots.houses:
		if h.kind != "annex" and str(h.get("use", "home")) == "salt_worker" and int(h.get("town", 0)) == tid:
			houses.append({"id": f.house_id(h), "at": h.m, "function": "salt_worker", "home_floors": int(h.get("families", 1))})
	var room: PackedInt32Array = SaltPans.share(houses, own.map(func(o) -> Array: return [o.at, float(o.far) * 0.7]))[1]
	return int(SaltPans.cfg.families) - room[own.find_custom(func(o) -> bool: return is_same(o, s))]


## The card's lines: who works there, what it makes now, and through the year.
func card(s: Dictionary) -> String:
	var n := workers(s)
	var each := int(SaltPans.cfg.families)
	var most := float(Trades.cfg.trades.salt_worker.yield) * each
	var by: Array = SaltPans.cfg.seasons
	var day := maxi(1, Records.today)
	return "%s\n%s\n%s" % [say("card_who") % [n, each], say("winter") if SaltPans.yield_of(day) == 0 else say("card_now") % (SaltPans.yield_of(day) * n),
		say("card_year") % [roundi(most * float(by[1])), roundi(most * float(by[0])), roundi(most * float(by[3]))]]
