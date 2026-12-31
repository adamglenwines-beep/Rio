@abstract
extends "res://scripts/field/field_placing.gd"
## The field: plots by the player's hand (S2, out of plot_field.gd). Asking for plots, changing them, painting on houses, drawn plots, country cottages.
## Part of PlotField: see field_base.gd.

var _planned := []                           # every plot of the plan, untouched (v1.34)
var blocked := 0                             # how many plots are left empty for that reason
var _press := Vector2.ZERO
var _press_button := 0


## {plot id: middle of its front} for every plot of a plan (no annexes).
func _plot_spots(plan: Array) -> Dictionary:
	var out := {}
	for h in plan:
		if str(h.get("kind", "")) != "annex":
			out[Play.plot_id(h)] = h.m
	return out


func follow_plots(moved: Dictionary) -> void:
	if moved.is_empty():
		return
	Play.follow_plots(moved)
	households.levels = Play.rekey(households.levels, moved, true)
	households.house_levels = Play.rekey(households.house_levels, moved)   # overnight 1
	_built = Play.rekey(_built, moved)
	house_town = Play.rekey(house_town, moved)
	if hh.has("house_level"):
		hh["house_level"] = Play.rekey(hh.house_level, moved)


## Plots approved for a town still being founded: nobody settles there yet (T2, F1).
func _by_site(h: Dictionary) -> bool:
	return not bool(Towns.book(Play.plot_town(h)).founded)


## Houses keep clear of placed services (v1.57): the plots without those a service stands on
## (within services.clear metres) and without the pieces added to them; "owner" numbers are
## moved to match. The list handed in is not changed.
func _keep_clear(list: Array) -> Array:
	blocked = 0
	var gone := {}
	for i in list.size():                                    # plan G1: ground left bare by hand is no plot
		if bool(list[i].get("bare", false)):
			gone[i] = true
	if services.is_empty() and gone.is_empty():
		return list
	var squares := _ramp_ground()                             # R2
	for s in services:
		squares.append_array(service_shapes(s, float(Households.cfg.services.clear)))
	for i in list.size():
		if gone.has(i):
			continue
		if bool(list[i].get("hand", false)):                    # plan G1: a hand-made plot not yet approved gives way to a building, and is forgotten
			for sq in squares:
				if Plots._overlap(list[i].poly, sq):
					gone[i] = true
					PlotEdit.hand.erase(str(list[i].get("pid", "")))
					var zid := PlotDraw.zone_of(str(list[i].get("pid", "")))   # plot drawing: a planned house gives way too
					if zid >= 0 and PlotDraw.zones.has(zid):
						PlotDraw.zones[zid].houses.erase(str(list[i].pid))
					break
			continue
		if list[i].has("pid") or list[i].has("of_pid"):         # R1: a stored plot is never dropped (placing on one asks first and takes its approval back)
			continue
		for sq in squares:
			if Plots._overlap(list[i].poly, sq):
				gone[i] = true
				break
	if gone.is_empty():
		return list
	return _drop_plots(list, gone, true)


## The list without the plots in `gone` ({index: true}); pieces added to a house that goes go too, and
## "owner" numbers are moved to match. `count`: add the plots dropped to `blocked`.
func _drop_plots(list: Array, gone: Dictionary, count: bool) -> Array:
	for i in list.size():                                    # a piece added to a house that goes, goes too
		if list[i].kind == "annex" and list[i].has("owner") and gone.has(int(list[i].owner)):
			gone[i] = true
	var place := {}
	var out := []
	for i in list.size():
		if gone.has(i):
			if list[i].kind != "annex" and count:
				blocked += 1
			continue
		place[i] = out.size()
		out.append(list[i])
	for k in out.size():
		if out[k].kind == "annex" and out[k].has("owner"):
			var c: Dictionary = (out[k] as Dictionary).duplicate(true)
			c["owner"] = place[int(c.owner)]
			out[k] = c
	return out


var replan_ms := 0                       # how long the last cheap re-plan took
var _zd_planning := []                   # plot drawing D2: the zones the planner is filling right now


## The stored plots the planner works round: approved and built ones, and (G1) hand-made ones and bare ground.
func _plan_fixed() -> Array:
	var out: Array = Play.fixed_list()
	if PlotEdit.on():
		out = out + PlotEdit.fixed_extra(Play.fixed)
	if zd_on():                                               # plot drawing: the zones' planned houses
		out = out + PlotDraw.fixed_extra(Play.fixed)
	return out


## After the planner ran: a hand-made plot that a lane now cuts goes back to the planner, and the game says so.
func _after_plan() -> void:
	if zd_on() and _zd_roads_arrive():                        # plot drawing D4: a road reached planned houses: plan round them as they are now
		plots.fixed = _plan_fixed()
		plots.generate()
	if PlotEdit.on() and not PlotEdit.hand.is_empty():
		var n := PlotEdit.drop_cut(plots.lane_dist, plots.half_w)
		if n > 0:
			plots.fixed = _plan_fixed()
			plots.generate()
			note = PlotEdit.say("cut", PlotEdit.plots_n(n) + " you had changed")
			if game_ui:
				game_ui.toast(note)
	if zd_on():                                               # plot drawing D2: the paving between a zone's planned houses
		for zid in PlotDraw.zones:
			var n0 := plots.wedges.size()
			plots.put_strips(PlotDraw.zones[zid].get("wedges", []))
			plots.strips.append_array(plots.wedges.slice(n0))      # A7: they are stored with the houses once those are approved


## P1: the lane or piazza edge nearest a spot, as {"pts", "i" (its place in plots.lines, -1 for a piazza edge)},
## or {} when none is within reach.
func ask_line(at: Vector2, to = null) -> Dictionary:
	var best := {}
	var bd := float(Suggest.cfg.reach_m) * 1.6 * (2.0 if to != null else 1.0)
	for i in plots.lines.size():
		var d := float(Suggest._near(plots.lines[i].pts, at).dist)
		if to != null:                                         # a drag: the lane nearest both its ends, not the one it starts beside
			d += float(Suggest._near(plots.lines[i].pts, to).dist)
		if d < bd:
			bd = d
			best = {"pts": plots.lines[i].pts, "i": i}
	for f in plots.fronts:
		var ring := PackedVector2Array(f.poly)
		ring.append(ring[0])
		var d := float(Suggest._near(ring, at).dist)
		if to != null:
			d += float(Suggest._near(ring, to).dist)
		if d < bd:
			bd = d
			best = {"pts": ring, "i": -1}
	return best


func ask_drag_to(at: Vector2) -> void:
	var L := ask_line(ask_from, at)
	ask_preview = Suggest.dragged(L.pts, ask_from, at) if not L.is_empty() else {}
	_draw_edit()


func ask_drop(at: Vector2) -> void:
	var from: Vector2 = ask_from
	ask_from = null
	ask_preview = {}
	var L := ask_line(from, at)
	if L.is_empty():
		_ask_say(str(Suggest.cfg.words.no_lane))
		_draw_edit()
		return
	var st := Suggest.dragged(L.pts, from, at)
	if st.is_empty():
		ask_click(at)
		return
	_ask(st)


## A plain click: that whole side of the lane between its two nearest junctions (or its ends).
func ask_click(at: Vector2) -> void:
	var L := ask_line(at)
	if L.is_empty():
		_ask_say(str(Suggest.cfg.words.no_lane))
		return
	var joins := []
	var pts: PackedVector2Array = L.pts
	var run := 0.0
	var jm := float(Suggest.cfg.join_m)
	for k in pts.size():
		if k > 0:
			run += pts[k - 1].distance_to(pts[k])
		for j in plots.lines.size():
			if j == int(L.i):
				continue
			if float(Suggest._near(plots.lines[j].pts, pts[k]).dist) <= jm:
				joins.append(run)
				break
	_ask(Suggest.clicked(pts, at, joins))


## Remember the stretch, plan again, and say what came of it.
func _ask(st: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	var tid := 0
	var i := Towns.town_of((st.pts as PackedVector2Array)[0], services)
	if i >= 0:
		tid = int(services[i].get("town", 0))
	var steep0 := plots.too_steep
	Suggest.add(st, tid)
	replan_plots()
	var got := 0
	var dry := 0
	var keep_st := Suggest.stretches
	Suggest.stretches = [{"pts": st.pts, "side": st.side, "town": tid}]
	for h in _empty:                                           # the suggestions this stretch got
		if str(h.get("kind", "")) != "annex" and not Play.is_approved(h) and Suggest.covers(h.m if h.has("m") else (h.c as Vector2), tid, _own_lane(h)):
			got += 1
	for g in water_gone:                                       # the plots the water line stopped there
		if g.has("at") and Suggest.covers(g.at, tid):
			dry += 1
	Suggest.stretches = keep_st
	ask_ms = Time.get_ticks_msec() - t0
	if got > 0:
		_ask_say(str(Suggest.cfg.words.got) % got)
	else:
		_ask_say(str(Suggest.cfg.words.none) % Suggest.why_none(dry, plots.too_steep - steep0 if plots.too_steep > steep0 else plots.too_steep))
	_draw_edit()


func _ask_say(t: String) -> void:
	note = t
	if game_ui:
		game_ui.toast(t)
	_status()


## P1: Clear suggestions: every suggested plot of the shown town that is not approved goes.
func ask_clear() -> void:
	Suggest.clear(Towns.active)
	replan_plots()
	_ask_say(str(Suggest.cfg.words.cleared))


## P1 (v1.220): with "Suggest plots: when asked", lanes far from every asked stretch are not planned at all.
func _ask_lines() -> void:
	plots.want_line = Callable(Suggest, "near_line") if Suggest.asked() and not zd_on() else Callable()
	plots.zone_only = zd_on()                                 # plot drawing D2: with the switch on, plots only where a zone asks
	plots.zones = _zd_planning
	PlotDraw.ready()
	plots.zone_slack = float(PlotDraw.cfg.zone_slack_m)


## P1: the planned plots with the suggestions nobody asked for taken out. Stored (approved, built,
## hand-changed) plots, cottages and plots with a family always stay; a piece added to a house goes with it.
func asked_only(list: Array) -> Array:
	if not Suggest.asked():
		return list
	var keep := []
	var map := {}
	for i in list.size():
		var h: Dictionary = list[i]
		if str(h.get("kind", "")) == "annex":
			continue
		if bool(h.get("fixed_plot", false)) or h.has("cottage") or bool(h.get("bare", false)) or Play.is_approved(h) \
				or int(Play.homes.get(house_id(h), 0)) > 0 or Suggest.covers(h.m if h.has("m") else (h.c as Vector2), plot_town(h), _own_lane(h)):
			map[i] = keep.size()
			keep.append(h)
	for i in list.size():
		var h: Dictionary = list[i]
		if str(h.get("kind", "")) == "annex" and map.has(int(h.get("owner", -1))):
			var c := h.duplicate()
			c["owner"] = int(map[int(h.owner)])
			keep.append(c)
	return keep


## P1: the lane a planned plot fronts (empty when it has none, such as a plot round a piazza).
func _own_lane(h: Dictionary) -> PackedVector2Array:
	var i := int(h.get("path", -1))
	return plots.lines[i].pts if i >= 0 and i < plots.lines.size() else PackedVector2Array()


## P1: the town a plot belongs to (its nearest well's town; 0 if there is none).
func plot_town(h: Dictionary, wells := []) -> int:
	var at: Vector2 = h.m if h.has("m") else (h.c as Vector2)
	var i := Towns.town_of(at, services, wells)
	return int(services[i].get("town", 0)) if i >= 0 else 0


## Plan the plots again and redraw only their outlines: no house, lane or town is drawn again (what the
## speed review found slow). The built houses are untouched: they are stored plots, which the planner
## hands back as they are.
var _zd_drawn_after := false             # V3: zd_finish: the shape, its houses and the screens are drawn once, when it is all known, not twice


func replan_plots() -> void:
	var t0 := Time.get_ticks_msec()
	var built: Array = plots.houses
	_set_piazza_fronts()
	plots.fixed = _plan_fixed()
	_ask_lines()
	plots.yards_on = not zd_on()
	plots.generate()
	plots.yards_on = true
	_after_plan()
	_planned = asked_only(plots.houses)
	_plan_key_was = _plan_key()
	Play.fix_plots(_planned, plots.strips)
	var _fn := FreezeLog.now()
	_usable = _keep_watered(_keep_clear(_planned))
	_fn = FreezeLog.fine("clear and water line", _fn)
	var st := Play.settle(_usable, plots.paths[0].pts[0] if plots.paths.size() > 0 else Vector2.ZERO, func(h: Dictionary) -> int: return Households.family_floors(int(hh.get("house_level", {}).get(house_id(h), 1))))
	_empty = st.empty
	plots.houses = built
	_route_obs = null
	replan_ms = Time.get_ticks_msec() - t0
	_fn = FreezeLog.fine("settling", _fn)
	if _zd_drawn_after:                                       # V3: whoever asked draws it all himself
		return
	_draw_empty()
	_fn = FreezeLog.fine("empty plots drawn", _fn)
	_households_panel()
	_status()
	_fn = FreezeLog.fine("panel", _fn)
	if zd_fill_mi != null:
		_zd_draw_all()                                         # plot drawing: the zones' houses follow
	_fn = FreezeLog.fine("the shape drawn", _fn)
	if game_ui:
		game_ui.update()
	FreezeLog.fine("game screens", _fn)


## May this plot be picked? Only a suggested one: no house, not approved, not a piece added to a house.
func edit_can_pick(h: Dictionary) -> bool:
	return not h.has("zone") and str(h.get("kind", "")) != "annex" and not bool(h.get("bare", false)) and not Play.is_approved(h) and int(Play.homes.get(house_id(h), 0)) <= 0


## The suggested plot at this spot (null = none).
func edit_plot_at(at: Vector2):
	var best = null
	var bd := INF
	for h in _empty:
		if edit_can_pick(h) and Plots._inside(h.poly, at) and (h.c as Vector2).distance_to(at) < bd:
			bd = (h.c as Vector2).distance_to(at)
			best = h
	return best


## The picked plots, as they stand in the plan now (a pick whose plot is gone is dropped).
func edit_picked() -> Array:
	var by := {}
	for h in _empty:
		if edit_can_pick(h):
			by[house_id(h)] = h
	var out := []
	for id in PlotEdit.picked.duplicate():
		if by.has(id):
			out.append(by[id])
		else:
			PlotEdit.picked.erase(id)
	return out


## Everything a changed outline may not cross: the other plots' outlines (not these, nor pieces added to them).
func _edit_others(mine: Array) -> Array:
	var skip := {}
	for i in _usable.size():
		for h in mine:
			if house_id(_usable[i]) == house_id(h) and str(_usable[i].get("kind", "")) != "annex":
				skip[i] = true
	var out := []
	for i in _usable.size():
		var o: Dictionary = _usable[i]
		if skip.has(i) or (str(o.get("kind", "")) == "annex" and o.has("owner") and skip.has(int(o.owner))):
			continue
		out.append(o.poly)
	return out


## Why this outline may not be kept for plot `h` ("" = it may): the limits, then what it would cross.
func edit_why(h: Dictionary, poly: Array, also_mine: Array = []) -> String:
	var why := PlotEdit.limits_why(poly)
	if why != "":
		return why
	return PlotEdit.clash_why(poly, plots.lane_dist, plots.half_w, plots.keep_out, _edit_others([h] + also_mine), bool(h.get("front", false)))


func edit_click(at: Vector2) -> void:
	var h = edit_plot_at(at)
	if h != null:
		PlotEdit.toggle_pick(house_id(h))
	else:
		PlotEdit.clear_pick()
		PlotEdit.picked_bare = PlotEdit.bare_at(at)
	note = ""
	_draw_edit()
	_status()
	if game_ui:
		game_ui.update()


## A press of the mouse: with one plot picked, a corner within reach of the mouse is taken hold of.
func edit_grab(screen: Vector2) -> void:
	edit_drag = -1
	var mine := edit_picked()
	var cam3 := get_viewport().get_camera_3d()
	if mine.size() != 1 or cam3 == null:
		return
	var poly: Array = mine[0].poly
	var bd := float(PlotEdit.cfg.handle_px)
	for i in poly.size():
		var d := cam3.unproject_position(_g3(poly[i], 0.1)).distance_to(screen)
		if d <= bd:
			bd = d
			edit_drag = i
	edit_ghost = []
	edit_last_ok = []
	edit_ghost_why = ""


## The held corner follows the mouse. The shape is white while it may be kept and red past a limit or a
## clash; the last shape that may be kept stays shown, and is what a release keeps.
func edit_drag_to(at: Vector2) -> void:
	var mine := edit_picked()
	if edit_drag < 0 or mine.size() != 1:
		return
	edit_ghost = PlotEdit.moved(mine[0], edit_drag, at)
	edit_ghost_why = edit_why(mine[0], edit_ghost)
	if edit_ghost_why == "":
		edit_last_ok = edit_ghost
	_draw_edit()
	_status()


## The mouse is let go: the last shape that may be kept is kept (one undo step, one cheap re-plan).
func edit_drop() -> void:
	var mine := edit_picked()
	var why := edit_ghost_why
	var keep := edit_last_ok
	var moved := not edit_ghost.is_empty()
	edit_drag = -1
	edit_ghost = []
	edit_last_ok = []
	edit_ghost_why = ""
	if mine.size() != 1 or not moved:
		_draw_edit()
		return
	if keep.is_empty():
		note = PlotEdit.say("refused", "", {"why": why})
		_draw_edit()
		_status()
		return
	edit_reshape(mine[0], keep)


## Keep this outline for a suggested plot, if it may be kept. Returns "" or why not. (Rules a test can call.)
func edit_reshape(h: Dictionary, poly: Array) -> String:
	if not edit_can_pick(h):
		return "only a suggested plot can be changed"
	var why := edit_why(h, poly)
	if why != "":
		return why
	PlotEdit.snapshot()
	var id := PlotEdit.keep_shape(h, poly)
	replan_plots()
	PlotEdit.picked = [id]
	note = PlotEdit.say("reshaped")
	_draw_edit()
	_status()
	return ""


## Why the picked plots cannot be merged ("" = they can).
func edit_merge_why() -> String:
	var mine := edit_picked()
	var plan := PlotEdit.merge_plan(mine)
	if str(plan.why) != "":
		return str(plan.why)
	return PlotEdit.clash_why(plan.poly, plots.lane_dist, plots.half_w, plots.keep_out, _edit_others(mine), bool(mine[0].get("front", false)))


func edit_merge() -> String:
	var mine := edit_picked()
	var why := edit_merge_why()
	if why != "":
		note = PlotEdit.say("refused", "", {"why": why})
		_status()
		return why
	var plan := PlotEdit.merge_plan(mine)
	PlotEdit.snapshot()
	var id := PlotEdit.keep_merged(plan.order, plan.poly)
	replan_plots()
	PlotEdit.picked = [id]
	note = PlotEdit.say("merged", mine.size())
	_draw_edit()
	_status()
	return ""


## Plan G2: can the picked run be cut again into one plot fewer (step -1) or one more (+1)? "" = yes.
var _recut_memo := {}


func edit_recut_why(step: int) -> String:
	var key := "%s|%d|%d|%d" % [",".join(PackedStringArray(PlotEdit.picked)), PlotEdit.undo.size(), step, _empty.size()]
	if _recut_memo.get("key" + str(step), "") == key:
		return str(_recut_memo["why" + str(step)])
	var why := _edit_recut_plan(step).why as String
	_recut_memo["key" + str(step)] = key
	_recut_memo["why" + str(step)] = why
	return why


func _edit_recut_plan(step: int) -> Dictionary:
	var mine := edit_picked()
	var plan := PlotEdit.recut_plan(mine, mine.size() + step, plots.lane_dist, plots.half_w)
	if str(plan.why) != "":
		return plan
	var others := _edit_others(mine)
	for poly in plan.polys:
		var why := PlotEdit.clash_why(poly, plots.lane_dist, plots.half_w, plots.keep_out, others, bool(mine[0].get("front", false)), float(PlotEdit.cfg.recut_slack))
		if why != "":
			return {"why": why}
	return plan


func edit_recut(step: int) -> String:
	var plan := _edit_recut_plan(step)
	if str(plan.why) != "":
		note = PlotEdit.say("refused", "", {"why": str(plan.why)})
		_status()
		return str(plan.why)
	PlotEdit.snapshot()
	var ids := PlotEdit.keep_recut(plan.order, plan.polys)
	replan_plots()
	PlotEdit.picked = ids
	_recut_memo.clear()
	note = PlotEdit.say("recut", PlotEdit.plots_n(ids.size()))
	_draw_edit()
	_status()
	return ""


func edit_delete() -> int:
	var mine := edit_picked()
	if mine.is_empty():
		return 0
	PlotEdit.snapshot()
	var n := PlotEdit.keep_bare(mine)
	PlotEdit.clear_pick()
	replan_plots()
	note = PlotEdit.say("deleted", PlotEdit.plots_n(n))
	LastActs.did(note)
	_status()
	return n


func edit_undo() -> bool:
	if not PlotEdit.undo_step():
		note = PlotEdit.say("nothing_to_undo")
		_status()
		return false
	replan_plots()
	note = PlotEdit.say("undone")
	_status()
	return true


## Approve the picked plots in the shape they have, by the approve brush's road. Not undone by Undo.
func edit_approve() -> int:
	var mine := edit_picked()
	var n := 0
	for h in mine:
		if not Play.is_approved(h):
			Play.approved.append(h.c)
			Play.approved_town.append(owner_town(h.m, true))
			n += 1
	if n == 0:
		return 0
	Play.fix_plots(_planned, plots.strips)
	PlotEdit.fixed_extra(Play.fixed)                          # the approved hand-made plots are the game's stored plots now
	PlotEdit.undo = []
	PlotEdit.clear_pick()
	_route_obs = null
	note = PlotEdit.say("approved", PlotEdit.plots_n(n))
	LastActs.did(note)
	if Play.waiting > 0:
		refresh(false)
	else:
		Play.settle(_usable, plots.paths[0].pts[0] if plots.paths.size() > 0 else Vector2.ZERO, func(h: Dictionary) -> int: return Households.family_floors(int(hh.get("house_level", {}).get(house_id(h), 1))))
		_draw_empty()
		_households_panel()
		_status()
	if game_ui:
		game_ui.update()
	return n


## Let the planner suggest plots again on the bare piece that was clicked.
func edit_restore() -> bool:
	if PlotEdit.picked_bare == "" or not PlotEdit.bare.has(PlotEdit.picked_bare):
		return false
	PlotEdit.snapshot()
	PlotEdit.give_back(PlotEdit.picked_bare)
	PlotEdit.clear_pick()
	replan_plots()
	note = PlotEdit.say("restored")
	_status()
	return true


## What the tool's buttons depend on, as one string (so game_ui builds them again only when it changes).
func edit_key() -> String:
	if tool != "edit":
		return ""
	return "%s|%s|%d|%s" % [",".join(PackedStringArray(PlotEdit.picked)), PlotEdit.picked_bare, PlotEdit.undo.size(), (edit_merge_why() + edit_recut_why(-1) + edit_recut_why(1)) if PlotEdit.picked.size() > 1 else ""]


## The approve brush (v1.58): approve, or take back, the outlined plots under the mouse.
var _paint_dragging := false              # F1: the approve brush is being dragged
var _plan_key_was := ""                   # F1: what the last whole plan was made from


## F1: everything the planner reads, as one string: lanes, stored plots (approved, built, hand-made, drawn), placed
## things, asked stretches, cottages. The same string means planning again would give the same plan.
func _plan_key() -> String:
	var fk: Array = Play.fixed.keys()
	fk.sort()
	var sv := PackedStringArray()
	for sv1 in services:
		sv.append("%s@%s" % [str(sv1.kind), str(sv1.at)])
	var last := ""
	if plots.paths.size() > 0:
		last = str(plots.paths[-1].pts)
	return "%d|%s|%s|%s|%d|%d|%d|%d|%d|%s|%d" % [plots.paths.size(), last, ",".join(PackedStringArray(fk)), ",".join(sv) + (str(hash(terrace_works())) if Terraces.at_work else ""), Suggest.version, PlotEdit.next, PlotEdit.hand.size(), PlotEdit.bare.size(), PlotDraw.version, str(Cottages.to_save()).md5_text(), Play.approved.size()]


func plan_stale() -> bool:
	return _plan_key() != _plan_key_was


var _paint_pending := false               # F1: plots were approved during the drag with a family waiting: draw again when it ends


## F1: the approve brush's drag is over (the mouse let go, inside the window or not, or the tool changed).
func paint_flush() -> void:
	_paint_dragging = false
	if _paint_pending:
		_paint_pending = false
		refresh(false)


func _paint(shift: bool) -> void:
	FreezeLog.cause("a plot approved" if not shift else "a plot un-approved")
	if not _hover_ok:
		return
	var add := brush_add != shift
	var n := Play.brush(_usable, _hover, float(Play.cfg.approve.radius), add, func(h: Dictionary) -> int: return owner_town(h.m, true))
	if n == 0:
		return
	Play.fix_plots(_planned, plots.strips)                    # R1: an approved plot is stored at once
	_route_obs = null
	note = "%d plot%s %s." % [n, "" if n == 1 else "s", "approved" if add else "taken back"]
	LastActs.did(note, _hover)
	if add and Play.waiting > 0 and not _paint_dragging:
		refresh(false)                                         # a waiting family moves straight in
	else:
		if add and Play.waiting > 0:
			_paint_pending = true                              # F1: during a drag the town is drawn again once, when the mouse is let go
		Play.settle(_usable, plots.paths[0].pts[0] if plots.paths.size() > 0 else Vector2.ZERO, func(h: Dictionary) -> int: return Households.family_floors(int(hh.get("house_level", {}).get(house_id(h), 1))))
		_draw_empty()
		_households_panel()
		_status()


## The function brush (A4): houses under the brush take `brush_use` if their ground allows it.
## The town is worked out again when the stroke ends (end_stroke), not at every step.
func paint_use() -> void:
	if not _hover_ok:
		return
	var were := presses().now()                              # O2
	var r := Uses.brush(plots.houses, _hover, float(Play.cfg.approve.radius), brush_use)
	_brush_set += int(r.set)
	presses().back(were)
	if int(r.skipped) > 0:
		_brush_why = str(r.why)
		for h in plots.houses:                                 # count each skipped house once a stroke
			if h.kind != "annex" and ((h.m as Vector2).distance_to(_hover) <= float(Play.cfg.approve.radius) or Plots._inside(h.poly, _hover)) and Uses.can(h, brush_use) != "":
				_brush_skip[house_id(h)] = true
	if _brush_set > 0 or not _brush_skip.is_empty():
		note = stroke_text()
		_status()


## The stroke is over: the houses' new functions take effect. Returns what it did.
func end_stroke() -> String:
	if _brush_set == 0 and _brush_skip.is_empty():
		return ""
	var t := stroke_text()
	var changed := _brush_set > 0
	_brush_set = 0
	_brush_skip = {}
	if changed:
		refresh(plan_stale())                                  # F1: planning never looks at functions (plan again only if its inputs changed)
	note = t
	if game_ui:
		game_ui.toast(t)
	_status()
	return t


## ---- Country cottages round a cistern (v1.217; rules and numbers: cottages.gd, data/cottages.json)

var ask_from = null                         # P1: where the mouse was pressed with Suggest plots (null = not dragging)
var ask_ms := 0                             # P1: how long the last ask took to plan
var cottages_ms := 0                     # what the last look for spots cost


## The cottages (stored plots) that came up round this cistern.
func cottages_of(s: Dictionary) -> Array:
	return Play.fixed.values().filter(func(h): return h.has("cottage") and (h.get("cist", Vector2.INF) as Vector2).distance_to(s.at) < 0.5)


## Look for spots round every cistern that has room, when a lane, a building or a cistern changed. Each new cottage
## is stored and approved at once, so a family moves in as it arrives. Returns how many came up.
func _grow_cottages() -> int:
	var t0 := Time.get_ticks_msec()
	var P: Dictionary = plots.cfg.palette
	var n := 0
	for s in _cot_cisterns():
		if s.has("own_plot") and (s.own_plot as Dictionary).has("house"):      # YARD1: the cottage that was drawn with it
			_cot_stand(Cottages.plot(s.own_plot.house, (P.tints as Array).size(), (P.trims as Array).size(), (P.shutters as Array).size()), s)
			s.own_plot.erase("house")
			n += 1
		var A := _cot_ask(s)
		if A.is_empty():
			continue
		_cot_sig[str(s.at)] = A.sig
		var _f0 := FreezeLog.now()
		var ahead: Array = _cot_ahead.get(str(s.at), [])
		var L: Array = ahead[1] if not ahead.is_empty() and ahead[0] == A.key else Cottages.plan(s.at, A.room, A.pts, plots.half_w, height, A.keep, A.wet)
		FreezeLog.fine("  cottages: planned", _f0)
		for c in L:
			_cot_stand(Cottages.plot(c, (P.tints as Array).size(), (P.trims as Array).size(), (P.shutters as Array).size()), s)
			n += 1
	_cot_ahead = {}
	cottages_ms = Time.get_ticks_msec() - t0
	return n


## A cottage's plot, stored and approved, on the water of this cistern.
func _cot_stand(h: Dictionary, s: Dictionary) -> void:
	h["cist"] = s.at
	if s.has("own_plot"):
		s.own_plot["home"] = str(h.pid)
		h["own_ground"] = true
	Play.fixed[str(h.pid)] = h
	Play.approved.append(h.c)
	Play.approved_town.append(int(s.get("town", 0)))


var _cot_ahead := {}                       # cistern's spot -> [what was asked, the cottages found], for the look that comes next (_town_ahead)


## The same search a little in each picture; nothing is changed yet. (0.1 to 0.25 s in one picture in a town of 271 families)
func _cottages_ahead(breathe: Callable) -> void:
	_cot_ahead = {}
	for s in _cot_cisterns():
		var A := _cot_ask(s)
		if A.is_empty():
			continue
		if await breathe.call():
			return
		var L = await Cottages.plan_ahead(s.at, A.room, A.pts, plots.half_w, height, A.keep, A.wet, breathe)
		if L == null:
			return
		_cot_ahead[str(s.at)] = [A.key, L]


func _cot_cisterns() -> Array:
	if not Cottages.on() or not Cisterns.on() or not WaterLine.on() or not hill or not Towns.on:
		return []
	return services.filter(func(s): return str(s.kind) == Cisterns.KIND and not s.has("site"))


## What the search round this cistern has to know: {"room", "pts" (points of the lanes), "keep" (outlines to stay clear of), "wet" (which spots draw from it), "sig" (what lies round it), "key"}; {}: it is
## full, or nothing has changed round it.
func _cot_ask(s: Dictionary) -> Dictionary:
	if s.has("own_plot"):                                     # YARD1: it has a cottage of its own and feeds no other
		return {}
	var tid := int(s.get("town", 0))
	var others: int = (households.cistern_fed.get(str(s.at), []) as Array).filter(func(id): return not str(id).begins_with("cot:")).size()
	var room: int = Cisterns.serves() - cottages_of(s).size() - others
	if room <= 0:
		return {}
	var reach := float(Cottages.cfg.radius) + 30.0
	var pts := PackedVector2Array()
	for ln in plots.lines:
		var lp: PackedVector2Array = ln.pts
		for k in lp.size():
			if lp[k].distance_to(s.at) < reach:
				pts.append(lp[k])
				if k > 0 and lp[k].distance_to(lp[k - 1]) > 1.5:
					pts.append((lp[k] + lp[k - 1]) * 0.5)
	var near_svc: int = services.filter(func(o): return (o.at as Vector2).distance_to(s.at) < reach).size()
	var sum := Vector2.ZERO
	for q in pts:
		sum += q
	var sig := "%d %s %d %d" % [pts.size(), str(sum.round()), near_svc, Cottages.removed.size()]
	if str(_cot_sig.get(str(s.at), "")) == sig:                # nothing has changed round this one
		return {}
	_lane_heights()
	var keep := []
	for h in _planned:                                        # houses that stand and plots that are approved; bare suggestions give way
		if (h.has("pid") or h.has("of_pid") or Play.is_approved(h)) and (h.c as Vector2).distance_to(s.at) < reach + 12.0:
			keep.append(h.poly)
	for id in Play.fixed:
		if Play.fixed[id].has("cottage"):
			keep.append(Play.fixed[id].poly)
	for o in services:
		if (o.at as Vector2).distance_to(s.at) < reach + maxf(20.0, float(o.get("far", 0.0)) if o.has("pools") else 0.0):
			keep.append_array(service_shapes(o, float(Households.cfg.services.clear)))
			if Towns.has_piazza(str(o.kind)):
				keep.append(Towns.piazza(o.at))
	var isle := Island.which((s.at as Vector2).x, (s.at as Vector2).y) if land == "island" else 0
	var held := _water_held(_planned)
	var wet := func(at: Array) -> Array:
		var _f1 := FreezeLog.now()
		var eff := water_efforts(at.map(func(q): return {"at": q, "y": lane_y_at(q), "town": tid}), held, true)
		_f1 = FreezeLog.fine("   cottages: to water", _f1)
		var res := []
		for k in at.size():
			res.append(float(eff[k]) <= Cisterns.reach() and str(water_by[k]) == Cisterns.KIND and owner_town(at[k], true) == tid
				and (land != "island" or Island.which(at[k].x, at[k].y) == isle))
		FreezeLog.fine("   cottages: whose", _f1)
		return res
	return {"room": room, "pts": pts, "keep": keep, "wet": wet, "sig": sig, "key": hash([sig, room, pts, keep, held, walk_facts().walk_key, Levelling.pads])}


## The cistern is going: its cottages that stand empty go with it (families keep theirs).
func _drop_cottages(s: Dictionary) -> void:
	for h in cottages_of(s):
		if int(Play.homes.get(str(h.pid), 0)) <= 0:
			Play.unapprove(h.duplicate())
			Cottages.removed.pop_back()                            # the cistern went, not the spot


var _route_obs = null                       # what a lane may not cross, worked out when first asked for after a change


# ---------------------------------------------------------------- buttons and the status line


var zd_drag_zone := -1                   # whose dot: a zone's id, or -1 for the shape being drawn
var zd_drag_moved := false
var zd_hand := false                     # the pointer shows a hand
var zd_ms := {}                          # how long things took: "tick", "plus", ... (ms)
var _zd_rings_key := ""
var _zd_rings_c := []
var _zd_obst_c := []
var _zd_cam_key := ""


func zd_on() -> bool:
	return PlotDraw.on()


## Screen points per metre on the ground at a spot (so snapping and line widths feel the same at every zoom).
func _zd_ppm(at: Vector2) -> float:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return 10.0
	var p3 := _g3(at)
	if c.is_position_behind(p3):
		return 10.0
	var a := c.unproject_position(p3)
	var b := c.unproject_position(p3 + c.global_transform.basis.x)
	return maxf(a.distance_to(b), 0.001)


func _zd_key() -> String:
	return "%d|%d|%d|%d|%d|%d|%d" % [plots.lines.size(), plots.paths.size(), _usable.size(), PlotDraw.version, Play.fixed.size(), services.size(), hash(terrace_works())]


## What a point can snap to: both edges of every lane, the piazzas' plot lines, and every plot's outline.
func zd_rings() -> Array:
	var key := _zd_key()
	if key == _zd_rings_key:
		return _zd_rings_c
	_zd_rings_key = key
	var hw := plots.half_w
	var out := []
	for i in plots.lines.size():
		var ln: Dictionary = plots.lines[i]
		var pts: PackedVector2Array = ln.pts
		var nrm: PackedVector2Array = ln.nrm
		if pts.size() < 2:
			continue
		for side in [1.0, -1.0]:
			var off := PackedVector2Array()
			for k in range(0, pts.size(), 2):
				off.append(pts[k] + nrm[k] * side * hw)
			if (pts.size() - 1) % 2 != 0:
				off.append(pts[pts.size() - 1] + nrm[pts.size() - 1] * side * hw)
			var closed: bool = ln.get("closed", false)
			if closed and off.size() > 2 and off[0].distance_to(off[off.size() - 1]) < 0.05:
				off.remove_at(off.size() - 1)
			out.append({"r": off, "closed": closed, "id": "l%d%s" % [i, "+" if side > 0.0 else "-"], "kind": "lane", "bb": PlotDraw._bb(off)})
	for fi in plots.fronts.size():
		var g := Geometry2D.offset_polygon(PackedVector2Array(plots.fronts[fi].poly), plots.front_gap)
		if not g.is_empty():
			out.append({"r": g[0], "closed": true, "id": "f%d" % fi, "kind": "piazza", "bb": PlotDraw._bb(g[0])})
	for i in _usable.size():
		var q := PackedVector2Array(_usable[i].poly)
		if q.size() >= 3:
			out.append({"r": q, "closed": true, "id": "h%d" % i, "kind": "house", "bb": PlotDraw._bb(q)})
	for i in services.size():                                 # YARD1: the plots of buildings: the next plot can lie right beside one
		if services[i].has("own_plot"):
			var q := PackedVector2Array(services[i].own_plot.poly)
			out.append({"r": q, "closed": true, "id": "o%d" % i, "kind": "house", "bb": PlotDraw._bb(q)})
	_zd_rings_c = out
	_zd_obst_c = []
	return out


## What a shape is cut round: the lanes (in short pieces), the piazzas, every plot and placed building.
func zd_obstacles() -> Array:
	zd_rings()
	if not _zd_obst_c.is_empty():
		return _zd_obst_c
	var hw := plots.half_w
	var out := []
	for ln in plots.lines:
		var pts: PackedVector2Array = ln.pts
		var nrm: PackedVector2Array = ln.nrm
		var k := 0
		while k < pts.size() - 1:
			var e := mini(k + 6, pts.size() - 1)
			var left := PackedVector2Array()
			var right := PackedVector2Array()
			for j in range(k, e + 1):
				left.append(pts[j] + nrm[j] * hw)
				right.append(pts[j] - nrm[j] * hw)
			right.reverse()
			var piece := left + right
			if Geometry2D.is_polygon_clockwise(piece):
				piece.reverse()
			out.append(piece)
			k = e
	for ko in plots.keep_out:
		out.append(PackedVector2Array(ko))
	for h in _usable:
		out.append(PackedVector2Array(h.poly))
	for s in services:
		var sh := service_shape(s) if not s.has("pools") else []
		for q in (service_shapes(s) if s.has("pools") or s.has("own_plot") else []):   # O14, YARD1
			out.append(PackedVector2Array(q))
		if sh.size() >= 3:
			out.append(PackedVector2Array(sh))
	_zd_obst_c = out
	return out


## Inside a lane: the nearer lane edge under the spot (null when the spot is not on a lane).
func _zd_in_lane(p: Vector2):
	var n := plots.nearest(p)
	if int(n.path) < 0 or float(n.dist) >= plots.half_w:
		return null
	var c: Vector2 = n.point
	var d := p - c
	if d.length() < 0.01:
		return null
	return c + d.normalized() * plots.half_w


func _zd_snapped() -> Dictionary:
	var ppm := _zd_ppm(_hover)
	var s := PlotDraw.snap(_hover, zd_rings(), PlotDraw.reach(ppm), Callable(self, "_zd_in_lane"), PlotDraw.reach(ppm, true))
	return singles().corner(s) if singles().on() else s        # PLOT1


## The dots that can be pulled now: the shape being drawn, else the picked zone's.
func _zd_dots() -> Array:
	if not PlotDraw.drawing.is_empty():
		return PlotDraw.drawing
	if PlotDraw.picked >= 0 and PlotDraw.zones.has(PlotDraw.picked):
		return PlotDraw.zones[PlotDraw.picked].pts
	return []


func _zd_screen(q: Vector2) -> Vector2:
	var c := get_viewport().get_camera_3d()
	var p3 := _g3(q)
	if c == null or c.is_position_behind(p3):
		return Vector2(-1e5, -1e5)
	return c.unproject_position(p3)


## What the pointer is over: {"dot": i}, {"line": i} (between dot i and the next), or {}.
func zd_hit(sp: Vector2) -> Dictionary:
	PlotDraw.ready()
	var dots := _zd_dots()
	var hp := float(PlotDraw.cfg.handle_px)
	var best := {}
	var bd := hp
	for i in dots.size():
		var d := _zd_screen(dots[i].p).distance_to(sp)
		if d < bd:
			bd = d
			best = {"dot": i}
	if not best.is_empty():
		return best
	var closed := PlotDraw.drawing.is_empty()
	var n := dots.size()
	for i in (n if closed else n - 1):
		var a := _zd_screen(dots[i].p)
		var b := _zd_screen(dots[(i + 1) % n].p)
		var d := Geometry2D.get_closest_point_to_segment(sp, a, b).distance_to(sp)
		if d < bd and a.distance_to(b) > hp * 2.0:
			bd = d
			best = {"line": i}
	return best


func _zd_cursor(hand: bool) -> void:
	if hand != zd_hand:
		zd_hand = hand
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)


## The tool's mouse and keys. True when the event was the tool's (the camera still sees every drag).
func zone_input(e: InputEvent) -> bool:
	if tool != "zone" or not zd_on():
		return false
	if e is InputEventMouseMotion:
		_ground_under(e.position)
		if zd_drag >= 0 and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			if _hover_ok:
				_zd_move_dot(_zd_snapped())
			return true
		if e.button_mask == 0:
			zd_hover = _zd_snapped() if _hover_ok else {}
			if singles().on():                                       # PLOT1: which house fits now
				singles().look()
			_zd_cursor(not zd_hit(e.position).is_empty())
			_zd_draw_lines()
		return false
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if e.pressed:
			_press = e.position
			_press_button = e.button_index
			if e.button_index == MOUSE_BUTTON_LEFT:
				_zd_grab(e.position)
			return true
		if e.button_index == MOUSE_BUTTON_LEFT and zd_drag >= 0:
			_zd_drop()
			return true
		if e.button_index != _press_button or e.position.distance_to(_press) >= 6.0:
			return true                                          # a drag: the camera's
		_ground_under(e.position)
		if e.button_index == MOUSE_BUTTON_LEFT:
			zd_click(e.position, e.shift_pressed)
		else:
			zd_right()
		return true
	if e is InputEventKey and e.pressed and not e.echo:
		var ctrl: bool = e.ctrl_pressed or e.meta_pressed
		match e.keycode:
			KEY_ENTER, KEY_KP_ENTER:
				zd_finish()
			KEY_BACKSPACE:
				zd_right(true)
			KEY_ESCAPE:
				zd_escape()
			KEY_X:
				zd_snap_toggle()
			KEY_R, KEY_T:                                           # PLOT1: another front
				if ctrl or not singles().turn_by(1 if e.keycode == KEY_R else -1):
					return false
			KEY_Z:
				if not ctrl:
					return false
				if e.shift_pressed:
					zd_redo()
				else:
					zd_undo()
			KEY_Y:
				if not ctrl:
					return false
				zd_redo()
			_:
				return false
		get_viewport().set_input_as_handled()
		return true
	return false


func _zd_changed() -> void:
	PlotDraw.version += 1
	_zd_draw_all()
	_status()
	if game_ui:
		game_ui.update()


## A left click (not on a dot): the first point again finishes the shape; on a zone picks it up again;
## anywhere else adds a point. The fourth corner finishes the shape too; with `go_on` (Shift held) it goes on, for bends and L shapes.
func zd_click(sp: Vector2, go_on := false) -> void:
	PlotDraw.ready()
	var d := PlotDraw.drawing
	if d.size() >= int(PlotDraw.cfg.min_points) and _zd_screen(d[0].p).distance_to(sp) <= float(PlotDraw.cfg.close_px):
		zd_finish()
		return
	if not _hover_ok:
		return
	if singles().on() and d.size() >= 3:                       # PLOT1: the fourth corner plans the house
		zd_hover = _zd_snapped()
		singles().finish(zd_hover)
		return
	if d.is_empty():
		var zid := zd_zone_under(_hover)
		if zid >= 0:
			if zid != PlotDraw.picked:
				PlotDraw.picked = zid
				note = ""
				_zd_changed()
			return
	var sp2 := _zd_snapped()
	if not d.is_empty() and (d[-1].p as Vector2).distance_to(sp2.p) < 0.3:
		return                                                    # a second click on the same spot
	PlotDraw.snapshot()
	PlotDraw.picked = -1
	PlotDraw.drawing.append(sp2)
	note = ""
	_zd_changed()
	if PlotDraw.drawing.size() >= 4 and not go_on:
		zd_finish()                                               # (a shape that cannot be used keeps its corners)
		if PlotDraw.drawing.is_empty() and not PlotDraw.undo.is_empty():
			(PlotDraw.undo[-1].drawing as Array).pop_back()          # Undo takes this one click back: the corners before it are in the hand again


## The zone under a spot: in its ground or on one of its houses (-1 = none).
func zd_zone_under(q: Vector2) -> int:
	for h in PlotDraw.all_houses():
		if Plots._inside(h.poly, q):
			return int(h.zone)
	return PlotDraw.zone_at(q)


## A right-click (or Backspace) takes back the last point; with one point or none the tool is put away
## (Backspace never puts it away).
func zd_right(key := false) -> void:
	var d := PlotDraw.drawing
	if d.size() >= 2 or (key and d.size() == 1):
		PlotDraw.snapshot()
		d.pop_back()
		_zd_changed()
		return
	if key:
		return
	if d.size() == 1:
		PlotDraw.snapshot()
		d.clear()
	PlotDraw.picked = -1
	set_tool("select")
	if game_ui:
		game_ui.update()


func zd_escape() -> void:
	if not PlotDraw.drawing.is_empty():
		PlotDraw.snapshot()
		PlotDraw.drawing = []
		note = PlotDraw.say("dropped")
		_zd_changed()
		return
	if PlotDraw.picked >= 0:
		PlotDraw.picked = -1
		_zd_changed()
		return
	set_tool("select")
	if game_ui:
		game_ui.update()


func zd_snap_toggle() -> void:
	PlotDraw.snap_on = not PlotDraw.snap_on
	if _hover_ok:
		zd_hover = _zd_snapped()
	_zd_changed()


func zd_undo() -> bool:
	if not PlotDraw.undo_step(zd_ground_free):
		_zd_say(PlotDraw.say("nothing_undo"))
		return false
	_zd_after_undo()
	_zd_say(PlotDraw.told())
	return true


func zd_redo() -> bool:
	if not PlotDraw.redo_step(zd_ground_free):
		_zd_say(PlotDraw.say("nothing_redo"))
		return false
	_zd_after_undo()
	if int(PlotDraw.last.took) > 0 and Play.waiting > 0:      # houses approved again while families wait: they may move in, as after the hammer
		refresh(false)
	_zd_say(PlotDraw.told(true))
	return true


func _zd_after_undo() -> void:
	_route_obs = null
	replan_plots()
	_zd_changed()


## A1 (v1.340): is the ground of a house (a piece, a strip of paving) that undo or redo would bring back still free: no lane, piazza, building
## or other house on it? A building still going up counts, and houses keep the same distance from it as when they are planned (_keep_clear).
## `knew`: what there was when that step was made: ids of the houses that stood or were planned, and the lanes and buildings as zd_stands gives
## them. The house was planned beside those, so it may stand there now. (v1.343: lanes and buildings too. The planner lets a house reach a
## hand's breadth over the edge of a lane, on a bend a little more; asked again afterwards, those houses did not come back.)
func zd_ground_free(h: Dictionary, knew: Dictionary) -> bool:
	var others := []
	for store in [Play.fixed, PlotEdit.hand]:
		for id in store:
			if knew.has(str(id)) or str(id) == str(h.get("pid", "")):
				continue
			var o: Dictionary = store[id]
			if (o.c as Vector2).distance_to(h.c) < float(o.r) + float(h.r) + 12.0:
				others.append(o.poly)
				for x in o.get("annexes", []):
					others.append(x.poly)
	var taken := plots.keep_out.duplicate()
	for s in services:
		if (s.at as Vector2).distance_to(h.c) < 80.0:            # (the largest building's half and more; a quay's outline is long)
			taken.append_array(service_shapes(s, float(Households.cfg.services.clear)))
	taken = taken.filter(func(q): return not knew.has(hash(q)))
	var news := []                                            # the lanes that have come since
	for i in mini(plots.paths.size(), plots.lines.size()):
		if not knew.has(_lane_number(i)):
			news.append(plots.lines[i].pts)
	var to_new := func(p: Vector2) -> float:
		var d := INF
		for pts: PackedVector2Array in news:
			for k in range(1, pts.size()):
				d = minf(d, Geometry2D.get_closest_point_to_segment(p, pts[k - 1], pts[k]).distance_to(p))
		return d
	return PlotEdit.clash_why(h.poly, to_new, plots.half_w, taken, others, true) == ""


## v1.343: every lane, building and piazza there is, each by a number that stays the same for as long as it lies as it does now.
func zd_stands() -> Dictionary:
	var out := {}
	for i in plots.paths.size():
		out[_lane_number(i)] = true
	for q in plots.keep_out:
		out[hash(q)] = true
	for s in services:
		for q in service_shapes(s, float(Households.cfg.services.clear)):
			out[hash(q)] = true
	return out


func _lane_number(i: int) -> int:
	return hash([plots.paths[i].id, plots.paths[i].pts])


func _zd_say(t: String) -> void:
	note = t
	if game_ui and t != "":
		game_ui.toast(t)
	_status()


## Pressing on a dot takes hold of it; pressing on a line puts a new dot there and takes hold of that.
func _zd_grab(sp: Vector2) -> void:
	var hit := zd_hit(sp)
	if hit.is_empty():
		return
	_ground_under(sp)
	if PlotDraw.drawing.is_empty() and PlotDraw.picked >= 0 and bool(PlotDraw.zones[PlotDraw.picked].get("locked", false)):
		_zd_say(PlotDraw.say("locked"))
		return
	PlotDraw.snapshot()
	zd_drag_zone = -1 if not PlotDraw.drawing.is_empty() else PlotDraw.picked
	zd_drag_moved = false
	var dots := _zd_dots()
	if hit.has("dot"):
		zd_drag = int(hit.dot)
	else:
		var i := int(hit.line)
		var at := _zd_snapped() if _hover_ok else {"p": ((dots[i].p as Vector2) + dots[(i + 1) % dots.size()].p) * 0.5, "ring": "", "s": 0.0, "corner": false, "kind": ""}
		dots.insert(i + 1, at)
		zd_drag = i + 1
		zd_drag_moved = true
	_zd_draw_lines()


func _zd_move_dot(sp: Dictionary) -> void:
	var dots := _zd_dots()
	if zd_drag < 0 or zd_drag >= dots.size():
		return
	dots[zd_drag] = sp
	zd_drag_moved = true
	zd_hover = sp
	if singles().on() or singles().pulling():                   # PLOT1
		if zd_drag_zone >= 0:
			_zd_fill_ver = -1                                      # (the house as it was planned is not drawn meanwhile)
		singles().look()
	_zd_draw_lines()


func _zd_drop() -> void:
	var zid := zd_drag_zone
	var moved := zd_drag_moved
	var which := zd_drag
	if moved and singles().pulling():                          # PLOT1: the house that is shown is the one that is planned
		singles().reshape(zid)
		return
	zd_drag = -1
	zd_drag_zone = -1
	if not moved:
		PlotDraw.undo.pop_back()                                 # a press with no pull changes nothing
		if zid < 0 and which == 0 and PlotDraw.drawing.size() >= int(PlotDraw.cfg.min_points):
			zd_finish()                                          # a click on the first point finishes the shape
		return
	if zid >= 0 and PlotDraw.zones.has(zid):
		zd_reshape(zid)
	_zd_changed()


## How much of an outline (m2) lies outside a zone's ground.
func _zd_outside(hp: PackedVector2Array, zp: PackedVector2Array) -> float:
	var inside := 0.0
	for piece in Geometry2D.intersect_polygons(hp, zp):
		inside += absf(PlotDraw._area(piece))
	return maxf(0.0, absf(PlotDraw._area(hp)) - inside)


## A ticked zone's dots were pulled: its free ground is cut again from its points (the piece where it was).
func zd_reshape(zid: int) -> void:
	var z: Dictionary = PlotDraw.zones[zid]
	var shape := PlotDraw.outline(z.pts, zd_rings())
	var obst := zd_obstacles().filter(func(o): return true)
	var mine := {}
	for pid in z.houses:
		mine[str(pid)] = true
	var others := []
	for o in obst:
		others.append(o)
	var own := []
	for h in _usable:
		if mine.has(str(h.get("pid", ""))) or mine.has(str(h.get("of_pid", ""))):
			own.append(PackedVector2Array(h.poly))
	others = others.filter(func(o): return not own.has(o))
	var pieces := PlotDraw.cut(shape, others)
	if pieces.is_empty():
		return
	var best: Dictionary = pieces[0]
	for pc in pieces:
		if PlotDraw.inside(pc.poly, pc.holes, z.at):
			best = pc
			break
	var old_poly: PackedVector2Array = z.poly
	z.poly = best.poly
	z.holes = best.holes
	z.at = best.at
	if bool(z.get("locked", false)):
		return
	var t0 := Time.get_ticks_msec()
	var saved_zones := plots.zones
	plots.zones = [{"poly": z.poly, "holes": z.holes}]
	var keep := {}
	for pid in z.houses:                                      # D3: the houses that still fit stay exactly as they are: no more of
		var hp := PackedVector2Array(z.houses[pid].poly)      # one stands outside the new outline than stood outside the old
		if plots.in_zones(z.houses[pid].poly) or _zd_outside(hp, z.poly) <= _zd_outside(hp, old_poly) + 0.05:
			keep[pid] = z.houses[pid]
	plots.zones = saved_zones
	z.wedges = (z.wedges as Array).filter(func(w):
		var c: Vector2 = ((w[0] as Vector2) + (w[1] as Vector2) + (w[2] as Vector2) + (w[3] as Vector2)) * 0.25
		return Geometry2D.is_point_in_polygon(c, z.poly))
	_zd_plan_zone(zid, keep)
	replan_plots()
	zd_ms["reshape"] = Time.get_ticks_msec() - t0


## The tick: the shape is cut to the free ground for good; each piece left is a zone.
func zd_finish() -> void:
	PlotDraw.ready()
	if singles().on():                                         # PLOT1
		singles().finish()
		return
	var d := PlotDraw.drawing
	if d.size() < int(PlotDraw.cfg.min_points):
		_zd_say(PlotDraw.say("need"))
		return
	var t0 := Time.get_ticks_msec()
	var _fn := FreezeLog.now()
	var rings := zd_rings()
	zd_ms["t_rings"] = Time.get_ticks_msec() - t0
	var shape := PlotDraw.outline(d, rings)
	if singles().rules._crossed(PackedVector2Array(d.map(func(c): return c.p))) and singles().rules._crossed(shape):
		_zd_say(PlotDraw.say("cross"))                            # its corners stay, to be taken back or pulled
		return
	zd_ms["t_outline"] = Time.get_ticks_msec() - t0
	var obst := zd_obstacles()
	zd_ms["t_obst"] = Time.get_ticks_msec() - t0
	var pieces := PlotDraw.cut(shape, obst)
	zd_ms["t_cut"] = Time.get_ticks_msec() - t0
	if pieces.is_empty():
		_zd_say(PlotDraw.say("no_ground"))
		return
	PlotDraw.snapshot()
	var pts := d.duplicate(true)
	PlotDraw.drawing = []
	var ids := []
	for pc in pieces:
		ids.append(PlotDraw.add_zone(pts, pc, owner_town(pc.at, true)))
		PlotDraw.zones[ids[-1]]["shape"] = ids[0]                  # A9: which parts were one shape
	PlotDraw.picked = int(ids[0])
	FreezeLog.fine("the shape cut to the free ground", _fn)
	zd_ms["t0"] = Time.get_ticks_msec()
	_zd_drawn_after = not Pace.old
	var said := zd_plan(ids)
	_zd_drawn_after = false
	if not Pace.old:
		_draw_empty()
		_households_panel()
	zd_ms["t_plan"] = Time.get_ticks_msec() - t0
	if pieces.size() > 1:
		said = (PlotDraw.say("two") % [pieces.size(), pieces.size()]) + (" " + said if said != "" else "")
	_zd_say(said)
	_zd_changed()
	zd_ms["tick"] = Time.get_ticks_msec() - t0


## D2: the planner fills the zones, then the plan is shown. Returns what to say.
func zd_plan(ids: Array) -> String:
	var n := 0
	var whys := []
	for zid in ids:
		var r := _zd_plan_zone(int(zid), {})
		n += int(r.n)
		if int(r.n) == 0:
			whys.append(str(r.why))
	zd_ms["t_zones"] = Time.get_ticks_msec() - int(zd_ms.get("t0", 0))
	replan_plots()
	zd_ms["t_replan"] = Time.get_ticks_msec() - int(zd_ms.get("t0", 0))
	if n > 0:
		return PlotDraw.say("planned") % PlotDraw.houses_n(n)
	return PlotDraw.say("none") % (str(whys[0]) if not whys.is_empty() else PlotDraw.say("no_room"))


## v1.347: Test tools "Tidier rows" was switched: the shapes that are ticked but not approved get their houses afresh.
func zd_plan_again() -> void:
	var open := PlotDraw.zones.keys().filter(func(zid): return not bool(PlotDraw.zones[zid].get("locked", false)))
	for zid in open:
		PlotDraw.zones[zid].wedges = []
	if not open.is_empty():
		zd_plan(open)
		_zd_changed()


## The sides a zone's houses can face: first every road it touches (houses at a corner face both), then each
## lane side and piazza edge along it in turn. A zone with no road faces one of its own sides (D4): its
## longest first. Each is a face for plots.gd (see Plots.zones).
func zd_faces(z: Dictionary) -> Array:
	var poly: PackedVector2Array = z.poly
	var bb := PlotDraw._bb(poly).grow(1.0)
	var hw := plots.half_w
	var along := func(line: PackedVector2Array) -> float:   # metres of this front line that run along the zone's edge
		var m := 0.0
		for k in range(1, line.size()):
			var q := (line[k] + line[k - 1]) * 0.5
			if not bb.has_point(q):
				continue
			var near := Geometry2D.is_point_in_polygon(q, poly)
			if not near:
				for e in poly.size():
					if Geometry2D.get_closest_point_to_segment(q, poly[e], poly[(e + 1) % poly.size()]).distance_to(q) < 0.6:
						near = true
						break
			if near:
				m += line[k].distance_to(line[k - 1])
		return m
	var faces := []
	for pi in plots.lines.size():
		var ln: Dictionary = plots.lines[pi]
		for side in [1.0, -1.0]:
			var f := PackedVector2Array()
			for k in (ln.pts as PackedVector2Array).size():
				f.append(ln.pts[k] + ln.nrm[k] * side * hw)
			var m: float = along.call(f)
			if m >= 4.0:
				faces.append({"lane": pi, "side": side, "m": m})
	for fi in plots.fronts.size():
		var g := Geometry2D.offset_polygon(PackedVector2Array(plots.fronts[fi].poly), plots.front_gap)
		if g.is_empty():
			continue
		var ring: PackedVector2Array = g[0].duplicate()
		ring.append(ring[0])
		var m: float = along.call(ring)
		if m >= 4.0:
			faces.append({"front": fi, "m": m})
	faces.sort_custom(func(a, b): return float(a.m) > float(b.m))
	if not faces.is_empty():
		return [{}] + faces if faces.size() > 1 else faces
	# no road: the zone's own sides, as straight runs, longest first
	var runs := []
	var n := poly.size()
	var start := 0
	for i in n:                                               # start the walk at a corner
		var d0 := (poly[i] - poly[(i - 1 + n) % n]).normalized()
		var d1 := (poly[(i + 1) % n] - poly[i]).normalized()
		if d0.dot(d1) < 0.94:
			start = i
			break
	var run := PackedVector2Array([poly[start]])
	for k in range(1, n + 1):
		var i := (start + k) % n
		run.append(poly[i])
		var d0 := (poly[i] - poly[(i - 1 + n) % n]).normalized()
		var d1 := (poly[(i + 1) % n] - poly[i]).normalized()
		if d0.dot(d1) < 0.94 or k == n:
			if PlotDraw._length(run) >= 6.0:
				runs.append({"line": run, "m": PlotDraw._length(run)})
			run = PackedVector2Array([poly[i]])
	runs.sort_custom(func(a, b): return float(a.m) > float(b.m))
	return runs


## D2: plan one zone. `keep`: its houses that stay as they are (D3, a zone changed); every other house of it
## is planned afresh round them. Returns {"n": houses planned, "why": why none fits ("" = some do)}.
func _zd_plan_zone(zid: int, keep: Dictionary) -> Dictionary:
	var z: Dictionary = PlotDraw.zones[zid]
	if bool(z.get("one", false)):                              # PLOT1
		var no := singles().fill(zid)
		return {"n": int(no == ""), "why": singles().Rules.words(no)}
	z.houses = keep
	z["planning"] = true
	var town_houses: Array = plots.houses                     # v1.310: the town's own houses, put back at the end
	var faces := zd_faces(z)
	var face: Dictionary = faces[int(z.face) % faces.size()] if not faces.is_empty() else {}
	_zd_planning = [{"poly": z.poly, "holes": z.holes, "face": face}]
	_set_piazza_fronts()
	plots.fixed = _plan_fixed()
	_ask_lines()
	plots.too_steep = 0
	plots.yards_on = false                                    # only its houses are taken from this run
	plots.generate()
	plots.yards_on = true
	_zd_planning = []
	var steep := plots.too_steep
	var fresh := []                                           # the new houses, with their added pieces after them
	var map := {}
	for i in plots.houses.size():
		var h: Dictionary = plots.houses[i]
		if h.has("pid") or h.has("of_pid") or bool(h.get("fixed_plot", false)) or str(h.get("kind", "")) == "annex" or h.has("cottage"):
			continue
		map[i] = fresh.size()
		fresh.append(h.duplicate(true))
		fresh[-1]["was_at"] = i
	for i in plots.houses.size():
		var h: Dictionary = plots.houses[i]
		if str(h.get("kind", "")) == "annex" and map.has(int(h.get("owner", -1))):
			var c: Dictionary = h.duplicate(true)
			c["owner"] = int(map[int(h.owner)])
			fresh.append(c)
	zd_ms["t_gen"] = Time.get_ticks_msec() - int(zd_ms.get("t0", 0))
	var _fn := FreezeLog.now()
	var watered := _keep_watered(fresh)
	FreezeLog.fine("the shape's houses near water", _fn)
	zd_ms["t_water"] = Time.get_ticks_msec() - int(zd_ms.get("t0", 0))
	var dry := fresh.filter(func(h): return str(h.get("kind", "")) != "annex").size() - watered.filter(func(h): return str(h.get("kind", "")) != "annex").size()
	var pid_of := {}
	var stay := {}                                             # places in the plan of the houses that are left
	var n := 0
	for i in watered.size():
		var h: Dictionary = watered[i]
		if str(h.get("kind", "")) == "annex":
			continue
		stay[int(h.was_at)] = true
		h.erase("was_at")
		var pid := PlotDraw.new_pid(zid)
		h["pid"] = pid
		h["zone"] = zid
		h["hand"] = true
		h["annexes"] = []
		if h.has("free"):
			h["road"] = false                                    # D4: no lane or piazza in front of it yet
		z.houses[pid] = h
		pid_of[i] = pid
		n += 1
	for h in watered:
		if str(h.get("kind", "")) == "annex" and pid_of.has(int(h.get("owner", -1))):
			var c: Dictionary = h.duplicate(true)
			var pid: String = pid_of[int(h.owner)]
			c.erase("owner")
			c["of_pid"] = pid
			z.houses[pid].annexes.append(c)
	for w in plots.strips:                                    # the paving between two of its houses
		var q: Array = w
		var c: Vector2 = ((q[0] as Vector2) + (q[1] as Vector2) + (q[2] as Vector2) + (q[3] as Vector2)) * 0.25
		if not Geometry2D.is_point_in_polygon(c, z.poly) or (z.wedges as Array).has(q) or plots._strips_put.has(q):   # (A7: not the ones that belong to a stored plot)
			continue
		if stay.size() < map.size() or n == 0:                     # A8 (v1.345): no paving beside a house that did not stay (too far from water)
			if not Plots.strip_by(q, plots.houses).any(func(k): return stay.has(k) or z.houses.has(str(plots.houses[k].get("pid", "")))):
				continue
		z.wedges.append(q)
	plots.houses = town_houses
	z.erase("planning")
	z["why"] = "" if n > 0 else Suggest.why_none(dry, steep)
	if not keep.is_empty() or n > 0:
		z["had"] = true
	return {"n": n, "why": z.why}


# ---- drawing


## The camera moved: line widths and the buttons follow.
func _zd_watch_camera() -> void:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	var key := str(c.global_transform) + str(c.fov) + str(get_viewport().get_visible_rect().size)
	if key != _zd_cam_key:
		_zd_cam_key = key
		_zd_draw_lines()


## Where the tool's round buttons go, on the screen: beside the shape, never on it. {} = no buttons.
func zd_button_spot() -> Dictionary:
	if tool != "zone" or not zd_on() or singles().pulling():   # (PLOT1: nothing in the way while a corner is pulled)
		return {}
	var pts := PackedVector2Array()
	var what := ""
	if not PlotDraw.drawing.is_empty():
		if singles().on() or PlotDraw.drawing.size() < int(PlotDraw.cfg.min_points):   # (PLOT1: four clicks, no tick) A9: nothing to tick yet (a right-click takes a point back, Esc drops the shape)
			_zd_spot_shown = Vector2(-1e5, -1e5)
			return {}
		for q in PlotDraw.drawing:
			pts.append(q.p)
		what = "draw"
	elif PlotDraw.picked >= 0 and PlotDraw.zones.has(PlotDraw.picked):
		pts = PlotDraw.zones[PlotDraw.picked].poly
		what = "zone"
	if pts.is_empty():
		return {}
	var sc := PackedVector2Array()
	for q in pts:
		var s := _zd_screen(q)
		if s.x > -1e4:
			sc.append(s)
	if sc.is_empty():
		return {}
	var bb := Rect2(sc[0], Vector2.ZERO)
	for s in sc:
		bb = bb.expand(s)
	var pick := _zd_spot_by(bb)
	if what == "draw":
		pick = _zd_spot_draw(sc, bb, get_viewport().get_mouse_position())
		if pick.distance_to(_zd_spot_shown) > 2.0:
			_zd_spot_ms = Time.get_ticks_msec()
	_zd_spot_shown = pick if what == "draw" else Vector2(-1e5, -1e5)
	return {"at": pick, "what": what}


var _zd_spot_ms := 0                                           # when they came there


func zd_spot_settled() -> bool:
	return Time.get_ticks_msec() - _zd_spot_ms >= int(PlotDraw.cfg.buttons_wait_ms)


func _zd_spot_by(bb: Rect2, away := Vector2(-1e5, -1e5)) -> Vector2:
	var vs := get_viewport().get_visible_rect().size
	var mx := clampf(bb.get_center().x, 110.0, vs.x - 110.0)
	var my := clampf(bb.get_center().y, 90.0, vs.y - 200.0)
	var cands := [Vector2(mx, bb.end.y + 66.0), Vector2(bb.end.x + 110.0, my), Vector2(mx, bb.position.y - 66.0), Vector2(bb.position.x - 110.0, my)]
	if away.x > -1e4:
		cands.sort_custom(func(a, b): return a.distance_to(away) > b.distance_to(away))
	for c in cands:
		if c.x >= 100.0 and c.x <= vs.x - 100.0 and c.y >= 70.0 and c.y <= vs.y - 190.0:
			return c
	return Vector2(clampf(cands[0].x, 100.0, vs.x - 100.0), clampf(cands[0].y, 70.0, vs.y - 190.0))


## The switch "Draw plots" (Test tools). Built and approved houses stay either way; switched off, the zones
## not yet approved are dropped.
func zd_switch(want_on: bool) -> void:
	PlotDraw.ready()
	PlotDraw.off = false
	PlotDraw.mode = "on" if want_on else "off"
	if not want_on:
		PlotDraw.reset()
		if tool == "zone":
			set_tool("select")
	if plotdraw_btn:
		plotdraw_btn.text = " %s " % PlotDraw.say("setting_on" if PlotDraw.on() else "setting_off")
	_route_obs = null
	refresh(true)
	_zd_draw_all()
	if game_ui:
		game_ui.update()


## What decides which round buttons are shown (game_ui builds them again when it changes).
func zd_ui_key() -> String:
	if tool != "zone":
		return ""
	return "%d|%d|%d|%s|%d|%d|%s" % [PlotDraw.version, PlotDraw.picked, PlotDraw.drawing.size(), str(PlotDraw.snap_on), PlotDraw.undo.size(), PlotDraw.redo.size(), singles().ui_key()]


## Where a planned house's small buttons go on the screen ({} = hidden: not shown, or too small on the screen).
func zd_house_spot(pid: String) -> Dictionary:
	if singles().one(PlotDraw.zone_of(pid)) and (singles().pulling() or PlotDraw.all_houses().size() < 2):   # PLOT1: the only house planned: the plot's own hammer and bin do, and the house is not covered
		return {}
	if tool != "zone" or not zd_on() or not PlotDraw.drawing.is_empty():
		return {}
	var zid := PlotDraw.zone_of(pid)
	if not PlotDraw.zones.has(zid) or not (PlotDraw.zones[zid].houses as Dictionary).has(pid):
		return {}
	var h: Dictionary = PlotDraw.zones[zid].houses[pid]
	var a := _zd_screen(h.poly[0])
	var b := _zd_screen(h.poly[1])
	var c := _zd_screen(h.c)
	var vs := get_viewport().get_visible_rect().size
	if c.x < 0.0 or c.y < 0.0 or c.x > vs.x or c.y > vs.y - 150.0:
		return {}
	PlotDraw.ready()
	if a.distance_to(b) < float(PlotDraw.cfg.small_buttons_min_px):
		return {}                                             # too small on the screen: zoomed far out
	return {"at": c}


## D3: the planned houses of a zone (or of every zone, zid -1), as a list.
func _zd_list(zid: int) -> Array:
	var out := []
	for z in PlotDraw.zones:
		if zid < 0 or int(z) == zid:
			for pid in PlotDraw.zones[z].houses:
				out.append(PlotDraw.zones[z].houses[pid])
	return out


## D4: can somebody walk to this house's front: is a lane or a piazza edge in reach of the middle of it?
func zd_reached(h: Dictionary, back := false) -> bool:
	PlotDraw.ready()
	var q: Array = h.poly
	var a: Vector2 = q[3] if back else q[0]                  # the front (or the back) wall: a door can be anywhere along it
	var b: Vector2 = q[2] if back else q[1]
	var reach := float(PlotDraw.cfg.reach_m)
	for t in [0.15, 0.32, 0.5, 0.68, 0.85]:
		var m: Vector2 = a.lerp(b, t)
		if plots.lane_dist(m) <= plots.half_w + reach:
			if not Terraces.some:
				return true
			var ns := plots.nearest_sample(m)                    # LEVELS: (not one on the other side of a terrace's wall)
			if ns[0] < 0 or not Terraces.wall_between(m, plots.lines[ns[0]].pts[ns[1]]):
				return true
		for fr in plots.fronts:
			var poly: Array = fr.poly
			for k in poly.size():
				if Geometry2D.get_closest_point_to_segment(m, poly[k], poly[(k + 1) % poly.size()]).distance_to(m) <= plots.front_gap + reach:
					return true
	return false


## D3: approve planned houses (the hammer). A house that nobody can walk to yet is skipped (D4). Returns what to say.
func zd_approve(list: Array) -> String:
	var n := 0
	var skipped := 0
	var todo := []
	for h in list:
		if zd_reached(h):
			todo.append(h)
		else:
			skipped += 1
	if not todo.is_empty():
		PlotDraw.snapshot(todo.map(func(h): return str(h.pid)))
		for h in todo:
			Play.approved.append(h.c)
			Play.approved_town.append(owner_town(h.m, true))
			n += 1
		var whole := todo.size() == list.size() and list.size() == _zd_list(-1).size()
		if not whole:
			for h in todo:                                         # one approved on its own: the rest of its zone is fixed as it stands
				if PlotDraw.zones.has(int(h.zone)) and todo.size() < (PlotDraw.zones[int(h.zone)].houses as Dictionary).size():
					PlotDraw.zones[int(h.zone)].locked = true
		Play.fix_plots(_planned, plots.strips)
		PlotDraw.fixed_extra(Play.fixed)                      # the approved ones are the game's stored plots now
		_route_obs = null
		if Play.waiting > 0:
			refresh(false)
		else:
			Play.settle(_usable, plots.paths[0].pts[0] if plots.paths.size() > 0 else Vector2.ZERO, func(hh2: Dictionary) -> int: return Households.family_floors(int(hh.get("house_level", {}).get(house_id(hh2), 1))))
			_draw_empty()
			_households_panel()
	var t := ""
	if n > 0:
		t = PlotDraw.say("approved") % PlotDraw.houses_n(n)
		var P := GoalBox.price(self, true)                            # GOAL1: and how many of the homes without a family wait for stone or wood
		if int(P.get("wait", 0)) > 0:
			t += " " + str(GoalBox.cfg.price.told) % [int(P.wait), WhyGo.names(P.need.keys().filter(func(g): return int(P.need[g][0]) < int(P.need[g][1])))]
	if skipped > 0:
		t += (" " if t != "" else "") + PlotDraw.say("skipped") % PlotDraw.houses_n(skipped)
	_zd_say(t)
	_zd_changed()
	return t


func zd_approve_all() -> String:
	return zd_approve(_zd_list(-1))


func zd_approve_one(pid: String) -> String:
	for h in _zd_list(-1):
		if str(h.pid) == pid:
			return zd_approve([h])
	return ""


## D3: take planned houses away (the bin). The ground is free again, as if no plot had been there.
## `empty_too`: shapes in which no house fits go as well (A8, v1.345; before, only Ctrl+Z took one away).
func zd_bin(pids: Array, empty_too := false) -> void:
	var gone := {}                                             # the shapes that go when no house is left in them
	if empty_too:
		for zid in PlotDraw.zones:
			if (PlotDraw.zones[zid].houses as Dictionary).is_empty():
				gone[int(zid)] = true
	if pids.is_empty() and gone.is_empty():
		return
	var shapes := gone.size()
	PlotDraw.snapshot()
	var all_n := _zd_list(-1).size()
	for pid in pids:
		var zid := PlotDraw.zone_of(str(pid))
		if not PlotDraw.zones.has(zid):
			continue
		gone[zid] = true
		var z: Dictionary = PlotDraw.zones[zid]
		if z.houses.has(str(pid)):
			Play.unpave(z.houses[str(pid)])                       # A7: also the paving that an approved neighbour keeps
		PlotDraw.drop_house(z, str(pid))
		if pids.size() < all_n:
			z.locked = true                                       # one taken away on its own: the rest of its zone is fixed as it stands
	for zid in PlotDraw.zones.keys():
		if gone.has(int(zid)) and (PlotDraw.zones[zid].houses as Dictionary).is_empty():
			PlotDraw.zones.erase(zid)
			if PlotDraw.picked == int(zid):
				PlotDraw.picked = -1
	_route_obs = null
	replan_plots()
	_zd_say(PlotDraw.say("deleted") % PlotDraw.houses_n(pids.size()) if not pids.is_empty() else PlotDraw.say("deleted_shape" if shapes == 1 else "deleted_shapes"))
	_zd_changed()


func zd_bin_all() -> void:
	zd_bin(_zd_list(-1).map(func(h): return str(h.pid)), true)


func zd_bin_one(pid: String) -> void:
	zd_bin([pid])


## D3: the zone's houses in runs along their fronts (a run: houses of one lane or piazza that share walls, in order). Longest first.
func _zd_runs(zid: int) -> Array:
	var by := {}                                               # lane (-1 = none) -> its houses
	for h in _zd_list(zid):
		if str(h.get("kind", "")) != "wedge" and (h.poly as Array).size() == 4:
			var p := int(h.get("path", -1))
			if not by.has(p):
				by[p] = []
			by[p].append(h)
	var runs := []
	for p in by:
		runs.append_array(PlotEdit.rows(by[p]))                   # (A8: from wall to wall)
	runs.sort_custom(func(a, b): return a.size() > b.size() or (a.size() == b.size() and str(a[0].pid) < str(b[0].pid)))
	return runs


## D3: why one house more (step 1) or fewer (-1) cannot be made in a zone ("" = it can), and how.
func _zd_recut(zid: int, step: int) -> Dictionary:
	if not PlotDraw.zones.has(zid):
		return {"why": PlotDraw.say("no_room")}
	if bool(PlotDraw.zones[zid].get("locked", false)):
		return {"why": PlotDraw.say("locked")}
	if singles().one(zid):                                     # PLOT1
		return {"why": singles().Rules.words("only_one")}
	var why := ""
	for run in _zd_runs(zid):
		if run.size() + step < 1:
			continue
		var r := PlotEdit.recut_plan(run, run.size() + step, plots.lane_dist, plots.half_w)
		if str(r.why) == "":
			return r
		if why == "":
			why = str(r.why)
	return {"why": why if why != "" else PlotDraw.say("no_room")}


func zd_more_why(step: int) -> String:
	if PlotDraw.picked < 0:
		return PlotDraw.say("no_room")
	return str(_zd_recut(PlotDraw.picked, step).why)


## D3: one house more or fewer in the picked zone: the longest run that can take it is cut again evenly
## (Change plots' limits); each new house takes its looks from the old one nearest it.
func zd_more(step: int) -> String:
	var t0 := Time.get_ticks_msec()
	var zid := PlotDraw.picked
	var r := _zd_recut(zid, step)
	if str(r.why) != "":
		_zd_say(PlotDraw.say("refused") % str(r.why) if PlotDraw.cfg.words.has("refused") else str(r.why))
		return str(r.why)
	PlotDraw.snapshot()
	var z: Dictionary = PlotDraw.zones[zid]
	var order: Array = r.order
	for h in order:
		z.houses.erase(str(h.pid))
		z.wedges = (z.wedges as Array).filter(func(w): return not PlotDraw.wedge_by(w, h))
	var polys: Array = r.polys
	for k in polys.size():
		var from := clampi(int(floor((float(k) + 0.5) * float(order.size()) / float(polys.size()))), 0, order.size() - 1)
		var base: Dictionary = (order[from] as Dictionary).duplicate(true)
		base.erase("pid")
		var p := PlotEdit.shape(base, polys[k])
		p["kind"] = "strip"
		p["annexes"] = []
		p["joined"] = k > 0
		if p.has("seed"):
			p["seed"] = (int(p.seed) + k * 7919) % 100000
		var pid := PlotDraw.new_pid(zid)
		p["pid"] = pid
		p["zone"] = zid
		p["hand"] = true
		z.houses[pid] = p
	_zd_pieces(zid)
	_route_obs = null
	replan_plots()
	zd_ms["plus" if step > 0 else "minus"] = Time.get_ticks_msec() - t0
	var here := PlotDraw.houses_n((z.houses as Dictionary).size())
	var whole := 0                                             # A9 (v1.346): a shape cut in parts by a lane: say both numbers
	var parts := 0
	for o in PlotDraw.zones:
		if int(PlotDraw.zones[o].get("shape", o)) == int(z.get("shape", zid)):
			parts += 1
			whole += (PlotDraw.zones[o].houses as Dictionary).size()
	_zd_say(PlotDraw.say("planned") % here if parts < 2 else PlotDraw.say("planned_part") % [here, whole])
	_zd_changed()
	return ""


## A9 (v1.346): the pieces added to a zone's houses, and the paving between them, worked out afresh for the houses it has now (plus and minus:
## before, plus took them away and minus did not bring them back). Its houses stay as they are.
func _zd_pieces(zid: int) -> void:
	var z: Dictionary = PlotDraw.zones[zid]
	var town_houses: Array = plots.houses
	z["planning"] = true
	z.wedges = []
	for pid in z.houses:
		z.houses[pid].annexes = []
		plots.fill_for[str(pid)] = true
	_zd_planning = [{"poly": z.poly, "holes": z.holes, "face": {}}]
	_set_piazza_fronts()
	plots.fixed = _plan_fixed()
	_ask_lines()
	plots.yards_on = false
	plots.generate()
	plots.yards_on = true
	plots.fill_for = {}
	_zd_planning = []
	for h in plots.houses:
		if str(h.get("kind", "")) == "annex" and not h.has("of_pid"):
			var pid := str(plots.houses[int(h.owner)].get("pid", ""))
			if z.houses.has(pid):
				var c: Dictionary = h.duplicate(true)
				c.erase("owner")
				c["of_pid"] = pid
				z.houses[pid].annexes.append(c)
	for w in plots.strips:
		if not plots._strips_put.has(w) and Geometry2D.is_point_in_polygon(PlotDraw.strip(w).c, z.poly):
			z.wedges.append(w)
	plots.houses = town_houses
	z.erase("planning")


## D3: the picked zone's houses face the next side (every road, then each lane side or piazza edge in turn).
func zd_rotate() -> void:
	var zid := PlotDraw.picked
	if singles().one(zid):                                     # PLOT1
		singles().turn_by(1)
		return
	if zid < 0 or not PlotDraw.zones.has(zid) or bool(PlotDraw.zones[zid].get("locked", false)):
		return
	var z: Dictionary = PlotDraw.zones[zid]
	var faces := zd_faces(z)
	if faces.size() < 2:
		return
	PlotDraw.snapshot()
	z.face = (int(z.face) + 1) % faces.size()
	z.wedges = []
	var r := _zd_plan_zone(zid, {})
	replan_plots()
	_zd_say((PlotDraw.say("planned") % PlotDraw.houses_n(int(r.n))) if int(r.n) > 0 else (PlotDraw.say("none") % str(r.why)))
	_zd_changed()


## D4: planned houses with no road yet that one now reaches: in front, they are reached; behind, the house
## turns its door to it (it stays where it is). True when any changed.
func _zd_roads_arrive() -> bool:
	var changed := false
	for zid in PlotDraw.zones:
		var z: Dictionary = PlotDraw.zones[zid]
		if bool(z.get("one", false)):                             # PLOT1: its house stays as it was shown, or turns to a lane that came along another side
			changed = singles().road_came(zid) or changed
			continue
		for pid in z.houses:
			var h: Dictionary = z.houses[pid]
			if bool(h.get("road", true)):
				continue
			if zd_reached(h):
				h["road"] = true
				changed = true
			elif (h.poly as Array).size() == 4 and zd_reached(h, true):
				var q: Array = h.poly
				var turned := PlotEdit.shape(h, [q[2], q[3], q[0], q[1]])
				turned["road"] = true
				turned["turned"] = true
				turned["annexes"] = (h.get("annexes", []) as Array).filter(func(x): return ((x.c as Vector2) - ((turned.a as Vector2) + turned.b) * 0.5).dot(turned.back) > 0.3)   # A7: a piece now in front of its door goes, the others stay
				z.houses[pid] = turned
				changed = true
	if changed:
		PlotDraw.version += 1
	return changed


func zd_can_rotate() -> bool:
	var zid := PlotDraw.picked
	if zid < 0 or not PlotDraw.zones.has(zid) or bool(PlotDraw.zones[zid].get("locked", false)):
		return false
	if singles().one(zid):                                     # PLOT1
		return int(PlotDraw.zones[zid].get("fronts", 1)) > 1
	return zd_faces(PlotDraw.zones[zid]).size() > 1


# ---------------------------------------------------------------- speed plan F4: plan again only near the change
## The easy half: when a road is finished or deleted, only the island it is on is planned again; the plots the last
## plan gave every other island are handed to the planner as they are (with their added pieces, paving and yards),
## so nothing moves there. Switch: data/play.json plan_near (on); --noplannear. Built, approved, hand-made and drawn
## plots are stored plots, as always.
static var f4_on := true
var plan_near := -1                      # the island to plan again (-1 = all of them)


func _generate_near() -> void:
	var isle := plan_near
	plan_near = -1
	Play.ready()
	var on := f4_on and bool(Play.cfg.get("plan_near", {}).get("on", true)) and not OS.get_cmdline_user_args().has("--noplannear")
	if isle < 0 or not on or _planned.is_empty() or land != "island" or Island.isles.size() <= 1:
		plots.generate()
		return
	var keep := []
	var idx := {}
	for i in _planned.size():
		var h: Dictionary = _planned[i]
		if str(h.get("kind", "")) == "annex" or h.has("pid") or h.has("of_pid") or bool(h.get("fixed_plot", false)):
			continue                                          # stored plots come in on their own
		if isle_at(h.c) == isle:
			continue
		var c: Dictionary = h.duplicate(true)
		c.erase("owner")
		c["annexes"] = []
		c["near_keep"] = true
		idx[i] = keep.size()
		keep.append(c)
	for h in _planned:
		if str(h.get("kind", "")) == "annex" and idx.has(int(h.get("owner", -1))):
			var x: Dictionary = h.duplicate(true)
			x.erase("owner")
			keep[idx[int(h.owner)]].annexes.append(x)
	var zone_w := {}                                          # a drawn zone's paving is added after every plan (_after_plan): not kept here
	for zid in PlotDraw.zones:
		for w in PlotDraw.zones[zid].get("wedges", []):
			zone_w[str(w)] = true
	var old_wedges := (plots.wedges as Array).filter(func(w): return not zone_w.has(str(w)) and isle_at(((w[0] as Vector2) + (w[1] as Vector2) + (w[2] as Vector2)) / 3.0) != isle)
	var old_strips := (plots.strips as Array).filter(func(w): return not zone_w.has(str(w)) and isle_at(((w[0] as Vector2) + (w[1] as Vector2) + (w[2] as Vector2)) / 3.0) != isle)
	plots.fixed = plots.fixed + keep
	var want_was := plots.want_line
	plots.want_line = func(pts) -> bool:
		var pp: PackedVector2Array = pts
		return pp.size() > 0 and isle_at(pp[pp.size() / 2]) == isle and (not want_was.is_valid() or bool(want_was.call(pts)))
	plots.plan_isle = isle
	plots.generate()
	plots.want_line = want_was
	plots.plan_isle = -1
	var mine_w := (plots.wedges as Array).filter(func(w): return isle_at(((w[0] as Vector2) + (w[1] as Vector2) + (w[2] as Vector2)) / 3.0) == isle)
	plots.wedges = mine_w + old_wedges                        # paving elsewhere: exactly as the last plan left them
	plots.strips = (plots.strips as Array).filter(func(w): return isle_at(((w[0] as Vector2) + (w[1] as Vector2) + (w[2] as Vector2)) / 3.0) == isle) + old_strips
	for h in plots.houses:                                    # the kept ones are not stored plots: as they were
		if bool(h.get("near_keep", false)):
			h.erase("near_keep")
			h.erase("fixed_plot")
