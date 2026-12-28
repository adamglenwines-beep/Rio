class_name PlotField
extends "res://scripts/field/field_drawing.gd"
## The town (at first, v1.18, a field for trying out paths): draws the lanes, yards and houses that scripts/plots.gd
## works out, and turns mouse clicks and buttons into calls on it. All the rules are in
## plots.gd and data/plots.json; this file only draws and listens.
##
## Mouse: a click (press and release without dragging) adds a point; the camera is turned with
## the middle button or Q/E (v1.21). Double-click, right-click or Enter finishes the path; Backspace takes back the last
## point; Esc gives up the path being drawn.

const LaneHeights := preload("res://scripts/lane_heights.gd")
const RoadTool := preload("res://scripts/road_tool.gd")       # KA3

var at_start := {}                          # A3 (v1.342): variable -> what it is in a game just opened (NewGame.FIELD)


## Is a spot on ground the maps cover?
static func on_maps(p: Vector2) -> bool:
	if land == "island" and Island.isles.size() > 1:
		return not is_inf(Island.to_map(p, 0).x)
	return absf(p.x) < CUT_HALF and absf(p.y) < CUT_HALF


var _click_pos := Vector2.ZERO
var _planned := []                           # every plot of the plan, untouched (v1.34)
var rebuild_hook: Callable                   # main.gd: rebuild the whole scene (L3: the terraces switch)
var blocked := 0                             # how many plots are left empty for that reason
var _take_warn := {}                         # F3: the last "that would take approved plots" warning: {"kind", "at"}
var _own_maps := {}                          # F1: town id -> walking effort from its well to every lane point
var _settler_stage := false
var _stage_came := false                     # V3: a rebuild in parts was for a family that came
static var saved_services := []              # placed things, kept while the scene is reloaded: {"land", "kind", "at"}
var _press := Vector2.ZERO
var _press_button := 0
var _double := false


func _ready() -> void:
	name = "Field"
	NewGame.remember(self)                                    # A3: what a new game puts back
	PlotDraw.stands = zd_stands
	forget_heights()
	_point_uses_here()
	if Coin.cfg.is_empty():
		NewGame.forget()                                       # the first game of this run starts with the purse (v1.60)
	base_kit.name = "BaseKit"
	add_child(base_kit)
	step_kit.name = "StepKit"
	add_child(step_kit)
	for mi in [yards_mi, lanes_mi, plots_mi, preview_mi, dress_mi, life_mi, life_props, empty_mi, services_node, stonework_mi, springs_mi, reach_mi, boats_node, sites_node]:
		add_child(mi)
	preview_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	preview_mat.vertex_color_use_as_albedo = true
	preview_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	preview_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ghost_mat = preview_mat.duplicate()
	ghost_mat.no_depth_test = true
	ghost_mat.render_priority = 10
	flat_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flat_mat.vertex_color_use_as_albedo = true
	preview_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ui()
	movers = MoversView.new()                                  # follow-on D
	movers.name = "Movers"
	movers.field = self
	movers.process_priority = 3                                # T3-hoist: after the sea and HoistShow.Late, so that a man on deck is drawn where the deck is now
	add_child(movers)
	live_view = LiveView.new()                                 # L5: live fish loads on the move
	live_view.name = "LiveLoads"
	live_view.field = self
	add_child(live_view)
	var piles := SitePiles.new()                               # O11: what has come to a building site
	piles.name = "SitePiles"
	piles.field = self
	add_child(piles)
	anglers = AnglerShow.new()                                  # N1: who fishes from the shore with a rod
	anglers.name = "Anglers"
	anglers.field = self
	add_child(anglers)
	track_view = TrackView.new()                               # plan T3
	track_view.name = "Track"
	track_view.field = self
	add_child(track_view)
	deliver_view = DeliverView.new(self)                      # O12: "Deliver to" on the map, and who may carry beside each arrow
	add_child(deliver_view)
	who_pills = WhoPills.new(self)
	add_child(who_pills)
	place_help = PlaceHelp.new(self)                          # PL1: the level beside the building in hand, and the arrows to the others of its kind
	add_child(place_help)
	Play.ready()
	for s in saved_services:
		if s.land == land and PressYard.as_use(str(s.kind)) == "":   # (O2: an olive press of before is no building any more)
			var back := {"kind": s.kind, "at": s.at, "y": height(s.at.x, s.at.y) if hill else 0.0, "off": s.get("off", [])}
			for k in s:                                       # v1.141: every saved detail (piazza height and size, footings, outposts...)
				if k != "land":
					back[k] = s[k]
			services.append(back)
	tool = "select"                                        # issue 2: the game opens on the neutral tool: a click looks, nothing is drawn
	_point_uses_here()                                        # v1.277: before the first look at the houses, not after it
	refresh()
	if SaveGame.take_pending(self):                          # v1.141: coming back from a load: the families' levels
		_households_turn()                                     # Adam's bug 3: the houses' storeys and looks come from this summary,
		refresh(false)                                         # so it is worked out with the restored levels before the redraw
		if game_ui:
			game_ui.toast.call_deferred(SaveGame.last_note)


# ---------------------------------------------------------------- drawing what plots.gd worked out

## `replan` false: the lanes have not changed, only how far the town has grown, so the plan
## is kept and only what stands on it is worked out again.
## `by_parts` (v1.278, a road finished by the player): planning, the walking distances and the families' day each in a
## picture of their own, so the game never stands still for all of them together. The town stays as it was until then.
## N5c (28 Dec 2026, Adam: "is there any way we could reduce how long the game stops when you place stairs or ramp"): the same as refresh(false, true), but in the click itself nothing
## at all is worked out: what was built is drawn by who asks for this, and the town follows over the next pictures. First everything that hangs on it and is kept by its own name (heights,
## ways, records) is worked out ahead, a little in each picture; then refresh() finds all that ready. Until then everybody goes by the town as it was: old_town(). The player's next click or
## key, a save, or anybody else's refresh() has the rest done first (_input, SaveGame.collect).
## 28 Dec 2026: a lane drawn or deleted (`replan`) and a building placed go the same way, each part of refresh() in a picture of its own: the plan, what hangs on it a little at a time, the
## cottages, who lives where. (In a town of 271 families a road took 0.6 s in the click, a shrine 0.55 s.)
func refresh_soon(replan := false) -> void:
	if not soon():
		refresh(replan, replan)
		return
	_drop_steps()
	_behind = true
	_rest_in = Engine.get_process_frames()                    # (the rest begins with the next picture)
	if replan:
		_step_runs = true                                       # (what it asks for is the town as it is now)
		_apart(_re_plan.bind(true))                             # at once, so that the lanes and what is known of them are never two different things
		_step_runs = false
	else:
		_steps = [[func(): _apart(_re_plan.bind(false)), "the families' day", "planned"]]
	_steps.append_array([[_town_ahead, "the families' day", "worked out ahead"], [func(): _apart(_re_grow), "the families' day", "cottages"],
		[func(): _re_settle(true), "the families' day", "settled"]])


## May the town follow a click a little later? (Not in a test that works everything out in one go.)
func soon() -> bool:
	return spread and _frames_up > 5 and not Pace.old and not OS.get_cmdline_user_args().has("--wholeclick")   # (--wholeclick: as before N5c, to compare the two)


## A part of refresh() in a picture of its own: afterwards the old houses are back in their places, so nobody sees the new ones half worked out.
func _apart(part: Callable) -> void:
	var was: Array = plots.houses
	if _re.has("plots"):
		plots.houses = _re.plots
	part.call()
	_re["plots"] = plots.houses
	plots.houses = was


## Is somebody asking between two pictures while the town has not followed yet? Then he gets what was known before: all of it still fits together, and the work stays spread.
func old_town() -> bool:
	return _behind and not _step_runs


## Is the town still being worked out for the last thing the player built?
func town_behind() -> bool:
	return _behind or rules_due()


## Everything that refresh() will want to know, each asked for by itself, with a pause between where the picture's time is up. Nothing is changed here; each answer is kept where it always is.
func _town_ahead() -> void:
	var me := pace.begin("ahead")
	var todo := [[func(): stairs().on_ground(), "his stairs"]]
	for s in services:                                         # (a ramp made just now asks for the steps of every piazza near it)
		if s.has("pad_y"):
			todo.append([func(): pad_flights_all(s), "a piazza's steps"])
	todo.append_array([[func(): ramps().on_ground(), "ramps"], [_lane_heights, "lane heights"], [ramp_joins, "ramps' ways"]])
	for q in quays().standing():
		todo.append([func(): quays().ways(q), "a quay's ways"])
	var breathe := func() -> bool: return pace.over() and await pace.gone("ahead", me)
	for c in todo:
		var _fn := FreezeLog.now()
		(c[0] as Callable).call()
		FreezeLog.fine("ahead: " + c[1], _fn)
		if await breathe.call():
			return
	await feet().lanes_ahead(_hh_lanes(false), breathe)
	for c: Callable in [walk_facts, walk_map, meets]:
		if await breathe.call():
			return
		c.call()
	if await breathe.call():
		return
	await _cottages_ahead(breathe)


var _owed := false                        # a new plan whose later parts (shores, courtyards) have not been worked out yet
var _re := {}                             # what the parts of refresh() still have to hand on: {"old_at": where the plots were before it, "planned": it is a new one,
	                                         # "plots": the new plan's houses while the old ones are shown, "was": the old ones, "t0"}. Dropped half-way by another refresh(), that one takes it over.
func refresh(replan := true, by_parts := false) -> void:
	_drop_steps()                                           # (drawing still waiting from the last one is out of date: this one does it)
	_re["was"] = plots.houses
	if _re.has("plots"):                                      # (the player's click before this one was still being followed)
		plots.houses = _re.plots
	_behind = false                                           # (N5c: all of it is worked out here)
	_re_plan(replan)
	_re_grow()
	_re_settle(by_parts)


## 1. The plan: which plots there are.
func _re_plan(replan: bool) -> void:
	_re["t0"] = Time.get_ticks_msec()
	_f2_no += 1
	if _walk_due or not Terraces.some:                        # K7
		_walk_due = false
		walls_walk = Terraces.mark()
	var _fz := Time.get_ticks_usec()                        # plan Q1: the freeze log's parts
	var _fn := FreezeLog.now()                              # V3: the timing script's smaller pieces
	gaps().tidy()                                             # N14, N15: what has come to stand on a filled gap takes it away, before the ground is levelled
	lanes_behind = replan or _planned.is_empty()              # R2 (try 3): until the lanes are laid anew below, the ramps are taken as they stood
	sync_pads()
	_fn = FreezeLog.fine("pads", _fn)
	_route_obs = null
	_dbg = []
	_replanned = replan or _planned.is_empty()
	var old_at: Dictionary = _re.get("old_at", {})             # (of the plan before the one that nobody has followed yet)
	FreezeLog.redraw(_replanned)
	if _replanned:
		plots.ground = (func(q: Vector2) -> float: return height(q.x, q.y)) if hill else Callable()
		if old_at.is_empty():
			old_at = _plot_spots(_planned)
		if old_at.is_empty() and not SaveGame.spots.is_empty():  # the first plan after a load: the saved plan's plots
			old_at = SaveGame.spots
			SaveGame.spots = {}
		_set_piazza_fronts()                                   # v1.169: plots round the piazzas, as along lanes
		plots.fixed = _plan_fixed()                            # R1: approved and built plots are stored, never planned again (G1: and hand-made ones, and bare ground)
		_fz = FreezeLog.part("houses", _fz)
		_ask_lines()
		_fn = FreezeLog.fine("before planning", _fn)
		_generate_near()                                       # F4: only the island that was touched, when that is known
		lanes_behind = false                                   # R2 (try 3)
		ramps_out()                                            # KA5
		_walk_frame = -1                                       # (and who asked where one walks in between asks again)
		_after_plan()
		_fz = FreezeLog.part("planning plots", _fz)
		_fn = FreezeLog.fine("planning", _fn)
		_planned = asked_only(plots.houses)
		_plan_key_was = _plan_key()
	_re["old_at"] = old_at
	_re["planned"] = _re.get("planned", false) or _replanned


## 2. The cottages round a cistern, and everything that is kept by plot follows the plots that moved.
func _re_grow() -> void:
	var _fz := Time.get_ticks_usec()
	var _fn := FreezeLog.now()
	_replanned = _re.planned
	var old_at: Dictionary = _re.old_at
	if _grow_cottages() > 0:                      # v1.217: cottages came up round a cistern: the plan goes round them
		_replanned = true
		plots.fixed = _plan_fixed()
		_ask_lines()
		plots.generate()
		_after_plan()
		_planned = asked_only(plots.houses)
		_plan_key_was = _plan_key()
		_fz = FreezeLog.part("planning plots", _fz)
	if _replanned:
		if not old_at.is_empty():                  # issue 12: families, levels and the rest follow plots that moved a little
			var mv := Play.match_ids(old_at, _plot_spots(_planned), maxf(0.01, float(Play.cfg.get("replan_match_m", 3.0))))
			last_moved = Play.match_ids(old_at, _plot_spots(_planned), 3.0).size()   # (for the level test, also with matching off)
			follow_plots(mv)
			if not SaveGame.pending.is_empty():
				SaveGame.moved = mv
	FreezeLog.fine("cottages, families follow plots", _fn)
	_owed = _owed or _replanned
	_re["old_at"] = {}
	_re["planned"] = false


## 3. Who lives where. `by_parts`: what follows from that (_refresh_rest) in the next pictures.
func _re_settle(by_parts: bool) -> void:
	by_parts = by_parts and spread and _frames_up > 5
	var houses_was: Array = _re.get("was", plots.houses)
	if _re.has("plots"):
		plots.houses = _re.plots
	var t0: int = _re.t0
	var _fz := Time.get_ticks_usec()
	var _fn := FreezeLog.now()
	_replanned = _owed
	if Stands.give_all(self):                               # N26: buildings of an older save, once the lanes and houses round them are known
		sync_pads()
		_save_services()
	Play.fix_plots(_planned, plots.strips)                  # R1: every approved plot is stored from now on (an old save's, after its first plan)
	if not gaps().Fills.made.is_empty():                      # N14, N15: plots approved just now: a filled gap under them gives way
		var gn: int = gaps().Fills.made.size()
		gaps().tidy()
		if gaps().Fills.made.size() != gn:
			sync_pads()
	_empty = []
	var _t4 := Time.get_ticks_usec()
	var usable := _keep_watered(_keep_clear(_planned))        # no house where a placed service stands (v1.57), nor beyond the water line (W1)
	_fn = FreezeLog.fine("clear and water line", _fn)
	var T4 := {"clear and water line": Time.get_ticks_usec() - _t4}
	_usable = usable
	# the game (v1.58): houses only on approved plots, as families arrive
	var pcap := func(h: Dictionary) -> int: return Households.family_floors(int(hh.get("house_level", {}).get(house_id(h), 1)))
	Play.origins = {}                                       # T2: later towns fill from their own wells; sites take nobody
	for tid in Towns.ids(false):
		if tid != 0 and bool(Towns.book(tid).placed):
			Play.origins[tid] = Towns.book(tid).at
	Play.blocked = _by_site
	var was_arrive := _arrive_refresh
	_move_settlers(usable)
	T4["settlers"] = Time.get_ticks_usec() - _t4
	var lived := Play.homes.duplicate() if not BuildLive.paid.is_empty() else {}
	var settled := Play.settle(usable, plots.paths[0].pts[0] if plots.paths.size() > 0 else Vector2.ZERO, pcap, _arrivals)
	if not BuildLive.paid.is_empty():                       # O11 step 6: where the families went whose homes were paid for: the goods are carried there
		for h in settled.houses:
			var pid := Play.plot_id(h) if h.kind != "annex" else ""
			for k in (int(Play.homes.get(pid, 0)) - int(lived.get(pid, 0)) if pid != "" else 0):
				BuildLive.housed(int(h.get("town", 0)), house_id(h), h.m, int(lived.get(pid, 0)) + k > 0)
	T4["settle"] = Time.get_ticks_usec() - _t4
	_arrivals = {}
	if _arrive_refresh and not was_arrive:                  # settlers' houses: staged, then back to normal after this pass
		_settler_stage = true
	plots.houses = settled.houses
	_stand(plots.houses)
	if not quays().standing().is_empty():
		_lane_heights()
		if quays().mend():                                     # KA4: a small gap beside a quay that stands was paved. Here, where the new lanes and all the houses are known and nobody has asked yet where one walks
			quays_changed()
			_walk_frame = -1
	_empty = settled.empty
	_level_floors()
	var t1 := Time.get_ticks_msec()
	T4["houses copied"] = Time.get_ticks_usec() - _t4
	_fn = FreezeLog.fine("settling", _fn)
	if OS.get_cmdline_user_args().has("--f3time"):
		print("Before the families' turn (ms, running): %s" % str(T4))
	_fz = FreezeLog.part("the families' day", _fz)          # (settling the families on their plots)
	_re = {}
	_behind = false
	if by_parts:
		var houses_new: Array = plots.houses
		plots.houses = houses_was
		_stage_came = _stage_came or _arrive_refresh
		# V3 (25 Dec 2026): the families' day in three parts. Between them the old houses are back in their places, so nobody sees the new ones half worked out
		_steps = [
			[_walks_ahead, "the families' day"],
			[func():
				plots.houses = houses_new
				_rest_ground()
				plots.houses = houses_was, "the families' day"],
			[_trades_ahead.bind(houses_new), "the families' day", "trades ahead"],      # O4
			# DAYEND1 (28 Dec 2026): and the families' look itself in three: the trades, the needs, what follows from them (all at once: 0.1 s in a town of 630 families)
			[_with_houses.bind(houses_new, _rest_day_trades), "the families' day", "trades"],
			[_with_houses.bind(houses_new, _households_needs), "the families' day", "needs"],
			[_with_houses.bind(houses_new, _rest_day_after), "the families' day", "after the needs"],
			[func():
				plots.houses = houses_new
				_rest_drawing(t0, t1), "the families' day"],
		]
		return
	_refresh_rest(t0, t1)


## One part of the families' day, with the new houses in their places only for as long as it lasts.
func _with_houses(houses_new: Array, part: Callable) -> void:
	var houses_was: Array = plots.houses
	plots.houses = houses_new
	part.call()
	plots.houses = houses_was


## V3: what the rules still have to work out of the last rebuild is done at once (its drawing goes on over the next frames).
func finish_rules() -> void:
	while rules_due() and not _step_runs:
		_one_step()


func rules_due() -> bool:
	return not _steps.is_empty() and str(_steps[0][1]) == "the families' day"


## v1.278: the walking distances of the new lanes, before the families' day asks for them (F1: one map, the same for every town).
func _walks_ahead() -> void:
	if households == null:
		return
	walk_map()


## The rest of refresh(): what follows from the plan. (V3: in three parts, one after the other or each in a picture of its own.)
func _refresh_rest(t0: int, t1: int) -> void:
	_rest_ground()
	_rest_day()
	_rest_drawing(t0, t1)


## 1. The ground under lanes and houses, and what each house is used for.
func _rest_ground() -> void:
	var _fz := Time.get_ticks_usec()
	var _fn := FreezeLog.now()
	_lane_heights()
	stairs().tidy()                                           # N5: what stood on ground that is gone
	ramps().tidy()                                            # R1: a ramp that no longer fits is steps again
	_fz = FreezeLog.part("lanes", _fz)
	_floors()
	_fn = FreezeLog.fine("lane heights and floors", _fn)
	_fz = FreezeLog.part("houses", _fz)
	if _replanned:
		_shore = {}
	SaltPans.know(services)                                    # O14
	_fn = FreezeLog.fine("floors", _fn)
	terraces().measure()                                       # K7: what the town has built on his planted terraces, before the growers ask for them
	_fn = FreezeLog.fine("terraces measured", _fn)
	# the game: functions first, the families' day depends on them
	var near := near_all()                                     # (the same for all of them)
	for h in plots.houses:
		if h.kind != "annex":
			h["shore"] = shore_dist(h)
			h["near"] = near_dists(h.m, near)
	_fn = FreezeLog.fine("how near all is", _fn)
	use_counts = Uses.assign(plots.houses)
	_fz = FreezeLog.part("houses", _fz)
	_fn = FreezeLog.fine("trades given", _fn)


## 2. The towns' trades and the families' needs.
func _rest_day() -> void:
	_rest_day_trades()
	_households_needs()
	_rest_day_after()


var _levels_were := ""
func _rest_day_trades() -> void:
	var _fz := Time.get_ticks_usec()
	_levels_were = str(households.house_levels) if households != null else ""
	if _sites_due:                                          # W1
		_clicked_before()
	_households_trades()
	FreezeLog.part("the families' day", _fz)


func _rest_day_after() -> void:
	var _fz := Time.get_ticks_usec()
	_households_after()
	if households != null and str(households.house_levels) != _levels_were:   # U1: a house moved up in this look
		_level_floors()
		_floors()
	if _sites_due:                                          # W1: the houses have had theirs
		_sites_due = false
		harbour_sites_day()
	_fz = FreezeLog.part("the families' day", _fz)


## 3. What there is to draw.
func _rest_drawing(t0: int, t1: int) -> void:
	var _fn := FreezeLog.now()
	_f2_begin()                                              # F2: each drawing step below skips itself when what it is drawn from is the same
	_fn = FreezeLog.fine("marks", _fn)
	_stage_new = _stage_new or _arrive_refresh or _stage_came    # v1.275: the houses are drawn a moment later: remember that a family came
	_stage_came = false                                      # (V3)
	if _settler_stage:
		_settler_stage = false
		_arrive_refresh = false
	if not _step_runs:
		_rest_in = Engine.get_process_frames()
	_steps = [
		[func(): await _place_ground(), "buildings", "ground round buildings"],     # FS1
		[func():
			_replanned = _owed
			if not _f2_skip("uphill", _f2_key_uphill()):
				var since := pace.drops()
				await _uphill()
				if since != pace.drops():                       # V3: given up half-way: the town has changed again
					return
				_f2_keep_uphill()
			else:
				_f2_restore_uphill()
			_owed = false
			_draw_preview(), "the uphill map"],
		[func(): _draw_empty(), "houses", "empty plots"],
		[func():
			if not _f2_skip("lanes", _f2_key_lanes()):
				var since := pace.drops()
				await _draw_lanes()
				if since != pace.drops():
					return
			if not _laid.is_empty():                              # (the lane stands now, so its first look goes)
				_laid = []
				_draw_preview()
			if give_way.is_valid() and not Pace.old and give_way.call():   # V3: no bush stands in a new lane until the plants are done
				_f2_keys.erase("ground"), "lanes"],
		[func(): stairs().draw(), "lanes", "own stairs"],                # N5
		[func(): gaps().view.draw(), "lanes", "filled gaps"],            # N14, N15
		[func():
			if not _f2_skip("yards", _f2_key_yards()):
				await _draw_yards(), "yards"],
		[func():
			if hill and show_houses and _bases_sig != _bases_key():     # V3: a step of its own, so that it can wait too (H2)
				await _draw_bases(), "houses", "bases"],
		[func():
			var _fh := FreezeLog.now()
			_draw_plots()
			_fh = FreezeLog.fine("  slabs", _fh)
			await _sync_houses()
			FreezeLog.fine("  houses", _fh), "houses"],
		[fit_fronts, "the uphill map", "houses at a piazza"],            # KA7
		[func(): _draw_steps(), "houses", "door steps"],
		[func(): await _draw_house_feet(), "houses", "grass at the walls"],
		[func(): _draw_dressing(), "houses", "shop fronts"],
		[func():
			if not _f2_skip("life", _f2_key_life()):
				await _draw_life(), "town life", "yard things"],
		[func(): await _draw_works(), "buildings", "works"],                  # U1
		[func():
			if not _f2_skip("buildings", _f2_key_buildings()):
				await services_changed()
			else:                                                 # F2: what services_changed also does each time, which follows the day
				kiln_smoke_update()
				_draw_reach()
				_status()
			_boats_aside(), "buildings"],
		[_boats_step, "buildings", "boats"],                            # V3: after the buildings: a new quay is there at once, the boats find their places while it stands
		[_ground_steps, "town life"],
		[func():
			_f2_check()                                           # F2: --redrawcheck
			_fill_picker()
			_status(), "houses", "status"],
		[func(): gaps().round.after(), "buildings", "doors at the ground round buildings"],     # FS1
	]
	if movers:
		movers.dirty = true                                   # follow-on D: the day's trips follow the town
	track_tick += 1                                         # plan T3
	if not (spread and _frames_up > 5):
		finish_steps()
	keep_heights = true
	if OS.get_cmdline_user_args().has("--timing"):
		print("Plots: where ", " | ".join(_dbg))
		print("Plots: rules %d ms, the rest %d ms; " % [t1 - t0, Time.get_ticks_msec() - t1], plots.summary())


func _drop_steps() -> void:
	for st in _steps:
		if after_parts.has(st[0]):                            # the ground half done: not to be taken as done
			_f2_keys.erase("ground")
	_steps.clear()
	if not _step_on.is_empty():                             # V3: and a step cut off in the middle: it has to be drawn next time
		_step_on = []
		_f2_keys.erase(_f2_doing)
		pace.drop()


func finish_steps() -> void:
	while not _steps.is_empty():
		if _step_runs and not _step_on.is_empty():            # asked by a step itself: the rest comes after it
			return
		_one_step()


## The next step, or V3 the next part of a long one, until `until` (0: to its end).
func _one_step(until := 0) -> void:
	var st: Array = _steps[0] if _step_on.is_empty() else _step_on
	var since := Time.get_ticks_usec()
	var _fn := FreezeLog.now()
	var inside := _step_runs
	_step_runs = true
	if _step_on.is_empty():
		_step_on = st
		pace.share(until, _run_step.bind(st))
	else:
		pace.share(until)
	_step_runs = inside
	FreezeLog.part(str(st[1]), since)
	FreezeLog.fine("step " + (str(st[2]) if st.size() > 2 else str(st[1])), _fn)


func _run_step(st: Array) -> void:
	await (st[0] as Callable).call()
	if is_same(_step_on, st):                               # (not when a new rebuild has dropped it)
		_f2_doing = ""
		_step_on = []
		for i in _steps.size():
			if is_same(_steps[i], st):
				_steps.remove_at(i)
				break


var _rest_in := -1                       # V3: the frame in which the last change was worked out
func _some_steps() -> void:
	_frames_up += 1
	if _steps.is_empty():
		if _marks_on or _marks_late:
			var share := Time.get_ticks_usec() + int(float(Play.cfg.get("spread", {}).get("frame_ms", 12.0)) * 1000.0)
			if not water_shown():
				_marks_late = false
				if _marks_on:
					_marks_on = false
					_marks_pace.drop()
			elif _marks_on:
				_marks_pace.share(share)
			else:
				_marks_late = false
				_marks_pace.share(share, _marks_ahead)
		return
	if _rest_in == Engine.get_process_frames() and not Pace.old:      # V3: the change itself was worked out in this very frame: the drawing begins with the next
		return
	var until := Time.get_ticks_usec() + int(float(Play.cfg.get("spread", {}).get("frame_ms", 12.0)) * 1000.0)
	while not _steps.is_empty():
		_one_step(until)
		if Time.get_ticks_usec() >= until:
			return


## The trodden ground, the plants, rocks and trees: each its own step (after_parts), or all in one (after_refresh).
func _ground_steps() -> void:
	if not after_refresh.is_valid() or _f2_skip("ground", _f2_key_ground()):
		return
	if after_parts.is_empty():
		after_refresh.call()
		return
	for i in range(after_parts.size() - 1, -1, -1):
		_steps.insert(1, [after_parts[i], "town life", "ground %d" % i])   # (behind this step itself, which is still first)




# ---------------------------------------------------------------- F1: one walking map

## The walking map: every lane with its heights, the ways of ramps and quays, every piazza and quay as open ground round what stands on it, and
## their flights of steps. Whoever asks how far something is on foot, what is in reach, which way a load goes or which town a spot belongs to
## asks this one map: walk_facts() is what it is made of, walk_map() the map itself (on `households`, or on an object of the asker's own).
## _walk_marks() is the one list of what makes it out of date. It is looked at before every answer, so nobody has to say that something changed.
var _walk := {}                             # {"lanes", "piazzas", "services" (as _hh_services gives them), "walk_key"}
var _standing := []                         # the houses that stand (plots nobody has built on yet are in nobody's way)
var _standing_no := 0                       # goes up whenever they are not the same ones

func _walk_marks() -> int:
	return hash([plots.lines, plots.paths, plots.half_w, services_still(), pads_still(), hill, well_looks, _standing_no,
		StoneRun.on("walk"), StoneRun.on("stone"), Quay.on(), Ramps.version, Households.cfg.get("effort", {}), walls_walk])


## The placed things as they matter for the walking map and the drawing: what comes to a quay, pier or breakwall still being built changes
## neither (W1), only how much of it stands does.
func services_still() -> Array:
	if not services.any(HarbourSite.is_one):
		return services
	return services.map(func(s): return s if not HarbourSite.is_one(s) else [s.kind, s.at, s.get("land")])


## The levelled ground without what is laid of a quay still being built (W1), which changes with every step of it.
func pads_still() -> Array:
	return Levelling.pads if not services.any(HarbourSite.is_one) else Levelling.pads.filter(func(P): return not P.has("begun"))


var _harbour_sites: HarbourSiteView
func harbour_sites() -> HarbourSiteView:
	if _harbour_sites == null:
		_harbour_sites = HarbourSiteView.new(self)
	return _harbour_sites


func _stand(list: Array) -> void:
	_standing = list
	_standing_no += 1



func walk_facts() -> Dictionary:
	if (_walk_held > 0 or old_town()) and not _walk.is_empty():
		return _walk
	var marks := _walk_marks()
	if marks != _walk_seen or _walk.is_empty():
		var _fn := FreezeLog.now()
		_walk_seen = marks
		_point_uses_here()
		feet().look()                                          # P1: what is dry, before anybody asks
		_lane_heights()
		_fn = FreezeLog.fine("map: dry, lane heights", _fn)
		var lanes := _hh_lanes()
		_fn = FreezeLog.fine("map: lanes", _fn)
		var svs := _hh_services()
		_fn = FreezeLog.fine("map: piazzas and quays", _fn)
		var pz := Households.piazzas_of(svs)
		feet().look_walls()                                    # P1: and which houses by the sea it goes round
		_fn = FreezeLog.fine("map: walls", _fn)
		var key := hash([Households.map_key(lanes, pz), feet().solid_key] + ([walls_walk] if walls_walk > 0 else []))
		FreezeLog.fine("map: key", _fn)
		if _walk.is_empty() or key != int(_walk.walk_key):     # another map: what was worked out on the last one goes
			_own_maps = {}
			_land_ways = {}
			_cart_ways = {}
			_way_cache = {}
			_led_near = {}
			_way_ends = {}
			_way_unsure = {}
		_forget_ways(feet().look_blocks())
		var another: bool = _walk.is_empty() or key != int(_walk.walk_key)
		_walk = {"lanes": lanes, "piazzas": pz, "services": svs, "walk_key": key}
		if another or not KeptWays.land.is_empty():
			KeptWays.give_land(self)                            # LD1: just loaded: the ways the save brought along
	return _walk


## O11: these houses and buildings have come or gone: the ways that led round there, or go through one now, are looked for afresh.
func _forget_ways(blocks: Array) -> void:
	if blocks.is_empty() or _land_ways.is_empty():
		return
	for key in _land_ways.keys():
		var near = _led_near.get(key)
		var box := FootWays._box(_land_ways[key])
		if blocks.any(func(S): return near != null and (near as Rect2).intersects(S[0]) or box.intersects(S[0]) and not Geometry2D.intersect_polyline_with_polygon(_land_ways[key], S[1]).is_empty()):
			_land_ways.erase(key)
			_led_near.erase(key)
			_way_cache = {}


func walk_map(on: Households = null) -> Households:
	var W := walk_facts()
	var hh_: Households = on if on != null else households
	hh_.set_lanes(W.lanes, W.piazzas, int(W.walk_key))
	return hh_


## The lanes with their heights, as the household rules want them.
func _hh_lanes(piers := true) -> Array:
	var lanes := []
	var _fn := FreezeLog.now()
	for li in plots.lines.size():
		var ys := []
		if hill and li < lane_ys.size():
			ys = Array(lane_ys[li])
		lanes.append({"pts": Array(plots.lines[li].pts), "ys": ys, "closed": plots.paths[li].closed, "cart": bool(plots.paths[li].get("cart", false))})
		var made := ramps().lane_ramp(li)                        # R1: the pieces of it that are a ramp: a cart takes them however steep they are
		if not made.is_empty():
			lanes[-1]["ramp"] = made
		var cut := ramps().under_ramps(li)                       # R2: what of it lies under a ramp to open ground
		if not cut.is_empty():
			lanes[-1]["cut"] = cut
		var led := ramps().led_by(li)                            # R2 (try 3): this near the ramp's foot people take the ramp
		if not led.is_empty():
			lanes[-1]["led"] = led
	_fn = FreezeLog.fine("L: plain", _fn)
	for r in ramps().on_ground():                             # R2: a ramp from a piazza down to the ground: entered at its head or its foot only
		lanes.append({"pts": r.pts, "ys": r.ys, "closed": false, "cart": false, "ramp": _all_ramp((r.pts as Array).size()), "only_ends": true, "ground": true, "both_ends": bool(r.get("both_ends", false)), "shape": Ramps.walled(r)})
	if StoneRun.on("walk"):                                   # W2: a ramp's way to its piazza or lane is walked as a short lane
		_fn = FreezeLog.fine("L: ramps on ground", _fn)
		var J := ramp_joins()
		_fn = FreezeLog.fine("L: joins", _fn)
		for at in J:
			if J[at].is_empty():
				continue
			var pts := Array(J[at].line)
			var ys := Array(J[at].ys)
			var e: Dictionary = J[at].end
			pts.append((e.at as Vector2) + (e["in"] as Vector2) * (1.0 if str(e.kind) == "piazza" else plots.half_w))
			ys.append(float(e.y))
			lanes.append({"pts": pts, "ys": ys, "closed": false, "cart": false})
			if J[at].has("was"):                                    # R1
				lanes[-1]["ramp"] = _all_ramp(pts.size())
			elif int(J[at].steps) > 0:
				lanes[-1]["steps"] = true
		lanes.append_array(stairs().lanes())                    # N5: the player's own steps from a road or a terrace
		_fn = FreezeLog.fine("L: stairs", _fn)
		if Quay.on():                                         # Q2: where a quay meets lanes, piazzas, piers and ramps
			for q in quays().standing():
				for w in quays().ways(q):
					lanes.append({"pts": w.pts, "ys": w.ys, "closed": false, "cart": false})
					if str(w.kind) == "slope":                         # R1: ... and it is entered at its head or its foot only
						lanes[-1]["ramp"] = _all_ramp((w.pts as Array).size())
						lanes[-1]["only_ends"] = true
					elif str(w.kind) in ["steps", "stairs"]:
						lanes[-1]["steps"] = true
						if w.has("own"):                                    # N5: down to open ground, from which people come on to it
							lanes[-1].merge({"only_ends": true, "ground": true})
		_fn = FreezeLog.fine("L: quays", _fn)
		lanes.append_array(breakwalls().lanes())                # G5: the way out along each breakwall
		_fn = FreezeLog.fine("L: breakwalls", _fn)
		if piers:
			lanes.append_array(feet().lanes(lanes))                 # P1: along every pier and dock, and from its foot over the beach
	_fn = FreezeLog.fine("L: feet", _fn)
	return lanes


static func _all_ramp(n: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(maxi(0, n - 1))
	out.fill(1)
	return out


## What opens a lane's edge: the stone ways of ramps and quays, (G5) the slopes of breakwalls and (P1) the ways from piers' feet.
func _lanes_open() -> int:
	walk_facts()                                              # (P1: those ways are worked out with the walking map)
	return hash([ramps().drawn_key(), ramp_joins(), breakwalls().all().map(func(e): return e[0].get("land", [])), feet().gaps()])


var _feet: FootWays = null
func feet() -> FootWays:
	if _feet == null:
		_feet = FootWays.new(self)
	return _feet


## W2: do ramps join what is behind them? With the new stonework or open ground walking on.
static func ramp_joins_on() -> bool:
	return StoneRun.on("stone") or StoneRun.on("walk")


## W2: the stone way behind each boat ramp: ramp's spot -> as RampJoin.find gives ({} = it stands on its own). Found again when
## a piazza, lane, house or building changes.
var _joins := {}
var _joins_for := 0
var _joins_quick := 0                       # D3: the same in short, looked at first
var _joins_asked := false                   # O15: just looked at, and nothing changes meanwhile (_walk_look)
var _joins_kept := {}                       # ... and the last few answers: key -> [joins, runs]
func ramp_joins() -> Dictionary:
	if not ramp_joins_on() or not hill:
		return {}
	if old_town() or _joins_asked:
		return _joins
	var sig := [StoneRun.on("walk")]
	var any := false
	for s in services:
		any = any or str(s.kind) == "slipway" or str(s.kind) == "quay"
		sig.append([s.at, s.kind, s.get("pad_y", 0.0), s.get("dir", 0), s.has("site"), Towns.shape_of(s.at) if Towns.has_piazza(str(s.kind)) else 0])
	if not any:
		_joins = {}
		_joins_for = 0
		_joins_quick = 0
		_joins_kept = {}
		return {}
	sig.append([plots.lines.size(), plots.lane_length(), hash(lane_ys), hash([Ramps.made, stairs().Own.made.filter(func(m): return m.has("ramp"))])])   # (N5c: not Ramps.version: his stairs change none of these ways, only his ramps)
	var quick := hash([sig, _standing_no])
	if quick == _joins_quick:
		return _joins
	_joins_quick = quick
	for s in services:
		if str(s.kind) in ["slipway", "quay"]:
			sig.append(houses_near(s.at, float(s.get("far", 0.0)) + float(RampJoin.cfg().within) + 30.0))
	var key := hash(sig)
	if _joins_kept.has(key):                                  # D3: every look at the plan puts plots nobody asked for beside the houses and takes them away again: both answers are kept
		_joins_for = key
		_joins = _joins_kept[key][0]
		_runs = _joins_kept[key][1]
	elif key != _joins_for:
		_joins_for = key
		_joins = {}
		_runs = {}
		if _joins_kept.size() > 3:
			_joins_kept = {}
		_joins_kept[key] = [_joins, _runs]
		for s in services:
			if str(s.kind) == "slipway" and not s.has("site"):
				_joins[s.at] = ramps().boat_way(s.at, ramp_join_at(s.at, s.dir))   # (R1: as the player made it)
			if str(s.kind) == "quay" and s.has("poly") and Quay.on() and not s.has("site"):   # Q2: and a quay's way to a lane that runs close by
				var qw := ramps().quay_way(s, quays().lane_way(s))      # R1
				if not qw.is_empty():
					_joins[qw.at] = qw.r
	return _joins


## D3: a number that stands for the houses that stand (F1) within `far` metres of a spot, whatever their order.
func houses_near(at: Vector2, far: float) -> int:
	var n := 0
	for h in _standing:
		if (h.poly[0] as Vector2).distance_squared_to(at) < far * far:
			n = n ^ hash(h.poly)
	return n


## W2: what a ramp at this spot would join (own = that ramp, if it stands somewhere else now; only_flat = only with room for its winch) (a quay's own way to a lane: QuayTool.lane_way).
func ramp_join_at(at: Vector2, dir: Vector2, own := {}, only_flat := false) -> Dictionary:
	if not quays().at(at - dir * 0.9, 0.3).is_empty():         # Q1: it starts from a quay: nothing to join
		return {}
	var C := RampJoin.cfg()
	var out := ramp_out(at, dir)                               # KA5: what it stands out from the shore does not count
	var within := float(C.within) + out
	var targets := []
	for s in services:
		if not s.has("pad_y") or s.has("site") or (s.at as Vector2).distance_to(at) > within + 30.0:
			continue
		var m := float(Levelling.cfg.margin)
		for k in 48:
			var a := TAU * k / 48.0
			var q: Vector2 = (s.at as Vector2) + Vector2.from_angle(a) * (Towns.rim(s.at, a) + m)
			if q.distance_to(at) <= within:
				var q0: Vector2 = (s.at as Vector2) + Vector2.from_angle(a - TAU / 48.0) * (Towns.rim(s.at, a - TAU / 48.0) + m)
				var q1: Vector2 = (s.at as Vector2) + Vector2.from_angle(a + TAU / 48.0) * (Towns.rim(s.at, a + TAU / 48.0) + m)
				var into := (q1 - q0).normalized().orthogonal()
				if into.dot((s.at as Vector2) - q) < 0.0:
					into = -into
				targets.append({"kind": "piazza", "at": q, "in": into, "y": float(s.pad_y), "of": s.at})
	for li in plots.lines.size():
		var pts: PackedVector2Array = plots.lines[li].pts
		if li >= lane_ys.size():
			continue
		for i in pts.size():
			if pts[i].distance_to(at) > within + plots.half_w or _on_pad(pts[i]):
				continue
			var n: Vector2 = plots.lines[li].nrm[i]
			if n.dot(at - pts[i]) < 0.0:
				n = -n
			var stepped := i > 0 and absf(lane_ys[li][i] - lane_ys[li][i - 1]) > 0.12
			if not stepped:
				targets.append({"kind": "lane", "at": pts[i] + n * plots.half_w, "in": -n, "y": float(lane_ys[li][i]), "of": pts[i]})
	var stand := ramp_stand(at, within, own)
	return RampJoin.find(at, dir, float(harbour_cfg().deck_above_water) - 0.05, targets,
		func(p: Vector2) -> float: return height_raw(p.x, p.y),
		func(p: Vector2) -> bool: return stand.any(func(b: Array) -> bool: return Geometry2D.is_point_in_polygon(p, b[2])), -1.0, out, float(harbour_cfg().slipway.out.flat), only_flat)


## The houses and buildings a stone way within so many metres of a spot has to keep clear of: [[middle, half its size, outline], ...]
func ramp_stand(at: Vector2, within: float, own := {}) -> Array:
	var shapes := []
	for h in _standing:
		if (h.poly[0] as Vector2).distance_to(at) < within + 25.0:
			shapes.append(PackedVector2Array(h.poly))
	for s in services:
		if (s.at as Vector2).distance_to(at) < within + 12.0 and (s.at as Vector2).distance_to(at) > 0.6 and not is_same(s, own) and not Towns.has_piazza(str(s.kind)) and not (str(s.kind) in ["dock", "pier", "breakwall", "quay"]):
			shapes.append(PackedVector2Array(service_shape(s)))
	var out := []
	for w: PackedVector2Array in shapes:
		var mid := Vector2.ZERO
		for q in w:
			mid += q / w.size()
		var far := 0.0
		for q in w:
			far = maxf(far, q.distance_to(mid))
		out.append([mid, far, w])
	return out


## The placed buildings as the household rules want them (a site serves nobody; each marked with its town).
func _hh_services() -> Array:
	_point_uses_here()
	var svs := []                                            # T2: a site serves nobody; everything is marked with its town
	for s in services:
		var c: Dictionary = s
		if s.has("site") or (not s.has("town")):
			c = s.duplicate()
		if s.has("site"):
			c.kind = "site"
		if not s.has("town"):
			c["town"] = 0
		if Towns.has_piazza(str(s.kind)) and not s.has("site"):    # issue 20: the well stands on its levelled piazza, and its edge can be walked to (B1: a piazzetta too)
			c = c.duplicate() if c == s else c
			if s.has("pad_y") and hill:
				c["y"] = float(s.pad_y)
			c["edge_r"] = Towns.radius_at(s.at)
			var rims := PackedFloat32Array()                       # follow-on B: the edge in 48 directions
			for k in 48:
				rims.append(Towns.rim(s.at, TAU * k / 48.0))
			c["rim"] = rims
			if StoneRun.on("walk"):
				c["blocks"] = ground_blocks(s.at, Towns.radius_at(s.at) + 8.0)
				c["stairs"] = pad_stairs(s)
		if str(s.kind) == "quay" and s.has("poly") and not s.has("site") and StoneRun.on("walk") and Quay.on():   # Q2: open ground
			c = c.duplicate() if c == s else c
			c["ground"] = quays().ground(s)
		svs.append(c)
	return svs


## Q2: the height somebody at a spot stands at: on a quay's edge, where a ramp or a pier begins, that is its deck.
func stand_y(p: Vector2) -> float:
	if not hill:
		return 0.0
	var q := quays().at(p, 0.8)
	return maxf(height(p.x, p.y), float(q.y_deck) if not q.is_empty() else -INF)


## W1: the flights of steps a levelled piazza has (_draw_pad draws them, walk_y walks on them): [[the foot, its height, the top, the way
## down, how many steps], ...]. R1: those the player made into ramps are not among them.
func pad_stairs(s: Dictionary) -> Array:
	return ramps().stairs_left(s, pad_flights_all(s))


## The same with every flight it would have.
var _stairs_kept := {}
func pad_flights_all(s: Dictionary) -> Array:
	if not (s.has("pad_y") and hill):
		return []
	var lines: Array = ramps().ramp_lines()
	var pins: Array = ramps().pins(s)                          # R2: flights the player made into ramps stay in their place, whatever lanes come beside them
	var key := hash([s.at, s.pad_y, s.get("lane_entries", []), Towns.shape_of(s.at), ramp_joins(), quays().standing().map(func(q): return q.at), pins, lines, stairs().tops(s)])
	if _stairs_kept.has(key):
		return _stairs_kept[key]
	var at: Vector2 = s.at
	var y := float(s.pad_y)
	var tops := _flight_tops(s, pins)
	tops = tops.filter(func(t): return not _ramp_takes(at, t[0], t[1]) and not pins.any(func(p): return (p[0] as Vector2).distance_to(t[0]) < float(Ramps.cfg.open.pin)))
	var out := []
	for t in tops + pins:
		var st := flight_down(y, t[0], t[1])
		if not pins.has(t) and lines.any(func(L): return Geometry2D.get_closest_points_between_segments(t[0], st[0], L[0], L[1])[0].distance_to(Geometry2D.get_closest_points_between_segments(t[0], st[0], L[0], L[1])[1]) < float(Ramps.cfg.open.off_steps)):
			continue                                               # R2 (try 2): not down on to a ramp
		out.append(st)
	if _stairs_kept.size() > 60:
		_stairs_kept.clear()
	_stairs_kept[key] = out
	return out


## KA3: where a piazza's flights of steps have their heads and which way they go down, whatever comes in there besides (a ramp's way takes the place of one:
## to know that, the lanes' heights are needed, and they need this): [[head, way], ...].
func pad_flight_places(s: Dictionary, rim := PackedVector2Array()) -> Array:
	if not (s.has("pad_y") and hill):
		return []
	var pins: Array = ramps().pins(s)
	return _flight_tops(s, pins, rim).filter(func(t): return not pins.any(func(p): return (p[0] as Vector2).distance_to(t[0]) < float(Ramps.cfg.open.pin))) + pins


func _flight_tops(s: Dictionary, pins: Array, edge := PackedVector2Array()) -> Array:
	var C: Dictionary = Levelling.cfg
	var at: Vector2 = s.at
	var y := float(s.pad_y)
	var margin := float(C.margin)
	var tops := []
	if edge.is_empty():
		edge = pad_of(at, y).get("poly", PackedVector2Array())
	for e in s.get("lane_entries", []):
		var ep := Vector2(float(e[0]), float(e[1]))
		var eo := Vector2(float(e[2]), float(e[3]))
		var q := ep + eo * (margin + 1.0)
		if Levelling.wants_steps(y - quays().land_y(q)):
			var top := ep + eo * margin
			for i in edge.size():                                  # G1: right at the paving's edge: the first step stood up to a metre out from it, with a gap to drop into
				var x = Geometry2D.segment_intersects_segment(ep - eo * 1.5, top + eo * 0.5, edge[i], edge[(i + 1) % edge.size()])
				if x != null and (top.is_equal_approx(ep + eo * margin) or (x - ep).dot(eo) > (top - ep).dot(eo)):
					top = x
			tops.append([top, eo])
	var his: Array = stairs().tops(s)                           # N5: those the player placed; the game makes none beside them
	if tops.is_empty() and pins.is_empty():
		var worst := -1
		var least := 0.0
		for k in 48:
			var g := INF
			var up := -INF
			for a in [TAU * k / 48.0, TAU * (k + 1) / 48.0]:
				var q := at + Vector2.from_angle(a) * (Towns.rim(at, a) + margin + 0.3)
				g = minf(g, height_raw(q.x, q.y))
				up = maxf(up, height_raw(q.x, q.y))
			if y - g > up - y and Levelling.wants_wall(y - g) and y - g > least:
				least = y - g
				worst = k
		if worst >= 0 and Levelling.wants_steps(least):
			var am := TAU * (worst + 0.5) / 48.0
			tops.append([at + Vector2.from_angle(am) * (Towns.rim(at, am) + margin), Vector2.from_angle(am)])
	return stairs().without(tops, his) + his


## A flight of steps from a piazza's edge at `top` down to the land, as pad_stairs gives them.
func flight_down(y: float, top: Vector2, way: Vector2) -> Array:
	var C: Dictionary = Levelling.cfg
	var q := top
	var n := 0
	for i in range(1, 80):
		n = i
		q = top + way * (i * float(C.step_tread))
		if y + 0.05 - i * float(C.step_rise) <= quays().land_y(q) + 0.02:
			break
	q += way * 0.4
	return [q, quays().land_y(q), top, way, n]


## W2: does a ramp's way come in where this piazza (at `at`) would have a flight of steps down to the shore?
func _ramp_takes(at: Vector2, top: Vector2, out: Vector2) -> bool:
	if not StoneRun.on("stone"):
		return false
	var J := ramp_joins()
	for k in J:
		if J[k].is_empty() or str(J[k].kind) != "piazza" or (J[k].end.of as Vector2).distance_to(at) > 0.5:
			continue
		for d: float in [0.0, 1.0, 2.0]:
			if RampJoin.beside(J[k], top + out * d)[1] < float(RampJoin.cfg().half) + float(Levelling.cfg.step_width) * 0.5:
				return true
	return false


## W1: what a new thing standing on a piazza would shut in ("" = nothing). Kept for the last spot asked about.
var _shut_for := 0
var _shut_word := ""
func shut_in_by(new: Dictionary, shape: Array) -> String:
	OpenGround.ready()
	var key := hash([shape, services.size(), plots.houses.size()])
	if key == _shut_for:
		return _shut_word
	_shut_for = key
	_shut_word = ""
	for s in services:
		if not Towns.has_piazza(str(s.kind)) or s.has("site") or (s.at as Vector2).distance_to(new.at) > Towns.radius_at(s.at) + 6.0:
			continue
		var rims := PackedFloat32Array()
		for k in 48:
			rims.append(Towns.rim(s.at, TAU * k / 48.0))
		var y := float(s.get("pad_y", s.get("y", 0.0)))
		var ground := {"at": s.at, "y": y, "rim": rims, "blocks": ground_blocks(s.at, Towns.radius_at(s.at) + 8.0)}
		var G := OpenGround.of(ground)
		var places := []
		var edge := float(OpenGround.cfg.reach)
		for o in services:
			if G.away(o.at) <= 1.0 and not Towns.is_piazzetta(str(o.kind)):
				places.append([o.at, str(Households.cfg.services[str(o.kind)].name)])
		for h in plots.houses:
			if str(h.get("kind", "")) != "annex" and G.away(h.m) <= edge and absf(float(h.get("floor_y", y)) - y) <= float(OpenGround.cfg.level):
				places.append([h.m, "door of a house"])
		for li in plots.lines.size():
			var pts: PackedVector2Array = plots.lines[li].pts
			for i in pts.size():
				if pts[i].distance_to(s.at) < 40.0 and G.away(pts[i]) <= float(OpenGround.cfg.touch) and (not hill or li >= lane_ys.size() or absf(float(lane_ys[li][i]) - y) <= float(OpenGround.cfg.level)):
					places.append([pts[i], "lane"])
					break
		for st in pad_stairs(s):
			places.append([st[2], "steps"])
		for r in ramps().on_ground(s):                            # R2
			places.append([r.was.head, "steps"])
		var J := ramp_joins()
		for k in J:
			if not J[k].is_empty() and str(J[k].kind) == "piazza" and (J[k].end.of as Vector2).distance_to(s.at) < 0.5:
				places.append([J[k].end.at, "steps"])
		places.append([new.at, "new one"])
		_shut_word = OpenGround.shut_by(ground, PackedVector2Array(shape), places)
		if _shut_word != "":
			break
	return _shut_word


## W1: everything that stands in a walker's way within `far` metres of a spot: wells, stalls, buildings (with the props beside them) and houses.
func ground_blocks(at: Vector2, far: float) -> Array:
	OpenGround.ready()
	var O := OpenGround.cfg
	var out := []
	for i in services.size():
		var s: Dictionary = services[i]
		var kind := str(s.kind)
		if s.has("site") or kind in ["dock", "pier", "breakwall", "slipway", "quay"] or (s.at as Vector2).distance_to(at) > far + maxf(4.0, float(s.get("far", 0.0)) if s.has("pools") else 0.0):
			continue
		if Towns.has_piazza(kind):
			if Towns.is_piazzetta(kind):
				continue
			var look := int(well_looks.get(Towns.well_of(int(s.get("town", 0)), services) if Towns.is_second(kind) else i, 1))
			var r := float(O.wells[clampi(look, 1, 5) - 1])
			var ring := []
			for k in 8:
				ring.append((s.at as Vector2) + Vector2.from_angle(TAU * k / 8.0) * r)
			out.append(ring)
			continue
		var yaw := svc_yaw(s)
		if is_nan(yaw):
			yaw = int(s.get("turn", 0)) * PI * 0.5
		if Towns.is_stall(kind) and not s.has("house"):
			out.append(turned_rect(s.at, float(O.stall[0]), float(O.stall[1]), yaw))
			continue
		if s.has("pools"):                                      # O14: nobody walks through a pool
			out.append_array(service_shapes(s))
			continue
		out.append(service_solid(s) if Stands.has(s) else service_shape(s))
		var S: Dictionary = Households.cfg.services.get(kind, {})
		var hf := svc_half(kind)
		for p in S.get("props", []):
			var off := Vector2(float(p.at[0]), float(p.at[2]))
			if absf(off.x) > float(hf[0]) or absf(off.y) > float(hf[1]):
				out.append(turned_rect((s.at as Vector2) + Vector2(cos(yaw), -sin(yaw)) * off.x + Vector2(sin(yaw), cos(yaw)) * off.y, float(O.prop), float(O.prop), yaw))
	for h in _standing:
		for v in h.poly:
			if (v as Vector2).distance_to(at) < far:
				var thin := Geometry2D.offset_polygon(PackedVector2Array(h.poly), -0.15)   # (a door stands just outside its wall)
				out.append(thin[0] if not thin.is_empty() else PackedVector2Array(h.poly))
				break
	return out


## ---- plan W1: the water line

var water_hh: Households = null          # its own lane graph, so the town's is not disturbed
var water_stopped := 0                   # plots the water line took away in the last plan
var water_gone := []                     # those plots: [{"at", "effort", "town"}]
var water_marks := []                    # the marking along the lanes: [{"a", "b", "ya", "yb", "band", "effort"}]
var water_marks_for := ""                # what the marking was worked out for
var _water_hover := Vector2(INF, INF)
var water_ms := 0                        # what the last working-out of the rule cost
var water_marks_ms := 0

## The effort from each spot to the nearest water of its town: the water need's own measure (households.gd
## house_efforts), asked for water alone. spots: [{"at": Vector2, "y": float, "town": int}]. Returns floats.
## W2: `held` = the houses that stand or are approved ([{at, y, town}]): they draw from a cistern
## before any suggested plot does. `free`: the spots only ask (lane marks): they take no place at a
## cistern. water_by = where each spot's water comes from ("well", "cistern", "full" or "").
var water_by := []

func water_efforts(spots: Array, held: Array = [], free := false) -> Array:
	if water_hh == null:
		water_hh = Households.new()
	var houses := []
	for i in held.size():
		houses.append({"id": "h%d" % i, "at": held[i].at, "y": float(held[i].get("y", 0.0)), "town": int(held[i].get("town", 0))})
	for i in spots.size():
		houses.append({"id": str(i), "at": spots[i].at, "y": float(spots[i].get("y", 0.0)), "town": int(spots[i].get("town", 0)), "spot": true, "free": free})
	var eff: Dictionary = water_hh.house_efforts(walk_facts().merged({"houses": houses}), ["water"])
	var out := []
	water_by = []
	for i in spots.size():
		out.append(float(eff.get("water", {}).get(str(i), INF)))
		water_by.append(str(water_hh.water_from.get(str(i), {}).get("by", "")))
	return out


## W2: the houses that stand or are approved in this list, as spots for water_efforts().
func _water_held(list: Array) -> Array:
	var held := []
	if not Cisterns.on() or not services.any(func(s): return str(s.kind) == Cisterns.KIND and not s.has("site")):
		return held
	walk_map()
	for h in list:
		if str(h.kind) != "annex" and not bool(h.get("bare", false)) and (Play.is_approved(h) or int(Play.homes.get(house_id(h), 0)) > 0):
			held.append({"at": h.m, "y": lane_y_at(h.m) if hill else 0.0, "town": int(h.town) if h.has("town") else town_on_map(h.m, true)})
	return held


## W1: the plan without the suggested plots that are beyond the water line. Built and approved plots stay.
var _watered_key := 0
var _watered_eff := []
var _watered_by := []
func _keep_watered(list: Array) -> Array:
	water_stopped = 0
	water_gone = []
	water_marks_for = ""
	_marks_hang = 0
	if not WaterLine.on() or not Towns.on:
		return list
	var t0 := Time.get_ticks_msec()
	var watered := WaterLine.towns_with_water(services)
	if watered.is_empty():
		return list
	var cand := []
	for i in list.size():
		var h: Dictionary = list[i]
		if str(h.kind) == "annex" or bool(h.get("bare", false)) or Play.is_approved(h) or int(Play.homes.get(house_id(h), 0)) > 0:
			continue
		cand.append(i)
	if cand.is_empty():
		return list
	var spots := []
	walk_map()
	for i in cand:
		var h: Dictionary = list[i]
		spots.append({"at": h.m, "y": lane_y_at(h.m) if hill else 0.0, "town": town_on_map(h.m, true)})
	# v1.273: the walk to water is only worked out again when a lane, a house, a plot or a water place is not as it was
	var held := _water_held(list)
	var svk := []
	var W := walk_facts()
	for s in W.services:
		svk.append([str(s.kind), s.at, s.get("y", 0.0), s.get("town", 0)])
	var wkey := hash([spots, held, W.walk_key, svk, Cisterns.cfg, WaterLine.cfg])
	if wkey != _watered_key or _watered_eff.size() != spots.size() or _f2_whole():
		var fresh := water_efforts(spots, held)
		if wkey == _watered_key and str(fresh) + str(water_by) != str(_watered_eff) + str(_watered_by):
			f2_faults.append("water line differs")
			print("Redraw check: the water line DIFFERS")
		_watered_key = wkey
		_watered_eff = fresh
		_watered_by = water_by
	water_by = _watered_by
	var eff := _watered_eff
	for k in spots.size():
		spots[k]["effort"] = eff[k]
	var gone := {}
	if Cottages.on() and Cisterns.on():                       # v1.217: round a cistern stand cottages, not plots along the lane
		for k in spots.size():
			if str(water_by[k]) == Cisterns.KIND and float(eff[k]) <= Cisterns.reach():
				gone[cand[k]] = true
	for k in WaterLine.beyond(spots, watered):
		gone[cand[k]] = true
		water_gone.append({"at": spots[k].at, "effort": float(spots[k].effort), "town": int(spots[k].town)})
	water_stopped = gone.size()
	water_ms = Time.get_ticks_msec() - t0
	if gone.is_empty():
		return list
	return _drop_plots(list, gone, false)


## The marking along the lanes (worked out when asked for, and only again after the plan changed).
var _marks_late := false
func _marks_key() -> String:
	return "%d|%d|%d|%s|%s|%d" % [plots.lines.size(), services.size(), track_tick, str(WaterLine.on()), str(Cisterns.on()), Play.homes.size() + Play.approved.size()]


func water_marks_now() -> Array:
	var key := _marks_key()
	if key == water_marks_for:
		return water_marks
	if soon() and not _tick_whole:                            # v1.278: the marks come last, when the town is drawn; 28 Dec 2026: and a little in each picture (0.8 s in a town of 271 families). Until then the old ones
		_marks_late = true
		return water_marks
	_marks_find(Callable())
	return water_marks


var _marks_hang := 0                       # what the marks were worked out from: the lanes, the wells and cisterns, who draws from them
var _marks_pace := Pace.new()
var _marks_on := false                     # they are being worked out now
## The marks, worked out. `breathe`: asked now and then, true = not wanted any more (nothing has changed then).
func _marks_find(breathe: Callable) -> void:
	var key := _marks_key()
	if not WaterLine.on() or not Towns.on:
		water_marks_for = key
		water_marks = []
		_marks_hang = 0
		return
	var t0 := Time.get_ticks_msec()
	var W := walk_facts()
	var held := _water_held(plots.houses)
	var hang := hash([W.walk_key, lane_ys, plots.half_w, W.services.map(func(s): return [str(s.kind), s.at, s.get("y", 0.0), s.get("town", 0)]),
		services.map(func(s): return s.has("site")), held, Cisterns.cfg, WaterLine.cfg])
	if hang == _marks_hang and not _f2_whole():
		water_marks_for = key
		return
	var watered := WaterLine.towns_with_water(services)
	var step := float(WaterLine.cfg.step)
	var spots := []
	var segs := []
	walk_map()
	for li in plots.lines.size():
		var pts: PackedVector2Array = plots.lines[li].pts
		var nrm: PackedVector2Array = plots.lines[li].nrm
		var last := -1
		var run := step
		for i in pts.size():
			if i > 0:
				run += pts[i].distance_to(pts[i - 1])
			if run < step and i < pts.size() - 1:
				continue
			run = 0.0
			for side in [-1.0, 1.0]:
				var at: Vector2 = pts[i] + nrm[i] * side * plots.half_w
				spots.append({"at": at, "y": float(lane_ys[li][i]) if hill and li < lane_ys.size() and i < lane_ys[li].size() else 0.0, "out": nrm[i] * side})
			if last >= 0:
				segs.append([spots.size() - 4, spots.size() - 2])
				segs.append([spots.size() - 3, spots.size() - 1])
			last = i
	for s in spots:
		s["town"] = town_on_map(s.at, true)
		if breathe.is_valid():
			households.hooks(s.at, s.y)                             # (kept: water_efforts asks for it)
			if await breathe.call():
				return
	var eff := []
	var by := []
	var most := 200 if breathe.is_valid() else maxi(1, spots.size())
	for from in range(0, spots.size(), most):                 # (each of them only asks and takes nobody's water, so it does not matter how many are asked for together)
		eff.append_array(water_efforts(spots.slice(from, from + most), held, true))
		by.append_array(water_by)
		if breathe.is_valid() and await breathe.call():
			return
	var found := []
	for sg in segs:
		var a: Dictionary = spots[sg[0]]
		var b: Dictionary = spots[sg[1]]
		if not watered.has(int(a.town)) or not watered.has(int(b.town)):
			continue
		var e := maxf(float(eff[sg[0]]), float(eff[sg[1]]))
		found.append({"a": a.at, "b": b.at, "ya": float(a.y), "yb": float(b.y), "out": a.out, "band": WaterLine.band(e), "effort": e,
			"by": Cisterns.KIND if WaterLine.in_reach(e) and (by[sg[0]] == Cisterns.KIND or by[sg[1]] == Cisterns.KIND) else "well"})
	water_marks = found
	water_marks_for = key
	_marks_hang = hang
	water_marks_ms = Time.get_ticks_msec() - t0


## The marks a little in each picture, when nothing else is waiting (_some_steps).
func _marks_ahead() -> void:
	_marks_on = true
	var me := _marks_pace.begin("marks")
	var key := _marks_key()
	await _marks_find(func() -> bool:
		return _marks_pace.over() and (await _marks_pace.gone("marks", me) or _marks_key() != key))
	if _marks_pace._turn["marks"] != me:
		return
	_marks_on = false
	if water_marks_for != _marks_key():                       # (the town has changed meanwhile: once more)
		_marks_late = water_shown()
		return
	_draw_water()
	if game_ui:
		game_ui.strip_hint.text = tool_hint()


## Which town a spot belongs to (F1): the town whose well is the least walking effort away
## along the lanes; if no lane joins the spot to any well, the nearest well in a straight line.
## `with_sites` counts towns still being founded (their plots wait for the founding).
func owner_town(at: Vector2, with_sites := false) -> int:
	walk_map()
	return town_on_map(at, with_sites)


## The same for a loop over many spots: call walk_map() once before it.
func town_on_map(at: Vector2, with_sites := false) -> int:
	var cands := []
	for s in services:
		if Towns.is_well(str(s.kind)) and (with_sites or not s.has("site")):
			cands.append(s)
	if cands.is_empty():
		return 0
	if cands.size() == 1:
		return int(cands[0].get("town", 0))
	if _own_maps.is_empty():                                  # worked out once for each map
		for s in services:
			if Towns.is_well(str(s.kind)):
				_own_maps[int(s.get("town", 0))] = households.effort_map([str(s.kind)], [s])
	var a: Array = households.hooks(at, height(at.x, at.y) if hill else 0.0)   # R3: on to every lane network in reach
	var best := -1
	var bd := INF
	if not a.is_empty():
		for s in cands:
			var m: PackedFloat64Array = _own_maps.get(int(s.get("town", 0)), PackedFloat64Array())
			var e := Households.over(m, a)
			if e < bd:
				bd = e
				best = int(s.get("town", 0))
	if best >= 0:
		return best
	var near := Towns.nearest_id(at, services, with_sites)
	return near if near >= 0 else 0


## The top bar follows the camera (F1): when the middle of the view comes nearer another town's
## well than the one it was by, that town is shown. A click on a house or building shows its town.
func _follow_camera() -> void:
	if cam == null or Towns.ids().size() < 2 or cam.get("target") == null:
		return
	var t3: Vector3 = cam.get("target")
	var near := Towns.nearest_id(Vector2(t3.x, t3.z), services)
	if near >= 0 and near != _cam_town:
		_cam_town = near
		show_town(near)


## {plot id: middle of its front} for every plot of a plan (no annexes).
func _plot_spots(plan: Array) -> Dictionary:
	var out := {}
	for h in plan:
		if str(h.get("kind", "")) != "annex":
			out[Play.plot_id(h)] = h.m
	return out


## Issue 12 (v1.142): after a replan, everything kept by plot id goes with its plot.
var last_moved := 0                         # how many plots the last replan moved (for the level test)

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


## G5: the ways on to the breakwalls that stand (scripts/breakwall_way.gd).
var _breakwalls: BreakwallWay = null
func breakwalls() -> BreakwallWay:
	if _breakwalls == null:
		_breakwalls = BreakwallWay.new(self)
	return _breakwalls


## Which side of a wall along these corners its harbour is on (BreakwallStone.harbour_side).
func wall_side(pts: PackedVector2Array) -> float:
	var walls := _calm_walls()                                  # (V3: asked once, not for every spot looked at)
	return BreakwallStone.harbour_side(pts, func(q: Vector2) -> float:
		if not quays().at(q).is_empty():                         # G5: boats lie at a quay, so that is the harbour (its paving is no shore)
			return 0.0
		return Calm.open_share(q, func(p: Vector2) -> bool: return height(p.x, p.y) > 0.0 or Mooring.within(walls, p)) + (0.0 if height(q.x, q.y) < 0.0 else 1.0))


## H1: when each fishing boat is out, and who is in it (scripts/fishing_day.gd).
var _fishing: FishingDay
func fishing_day() -> FishingDay:
	if _fishing == null:
		_fishing = FishingDay.new(self)
	return _fishing


## E3: how the boats keep out of each other's way (scripts/boat_ways.gd).
var _ways: BoatWays
func boat_ways() -> BoatWays:
	if _ways == null:
		_ways = BoatWays.new(self)
	return _ways


## One fishing boat at the place the harbour master gave it. hid: whose it is; big: a tartana; night: it fishes by lamplight; hull: its
## paint; pick: its number, for the way it goes out.
func _fishing_boat(key: String, sp: Dictionary, hid: String, big: bool, night: bool, hull: Array, pick: int) -> Node3D:
	var B: Dictionary = Trades.cfg.boats
	var hm := moorings()
	var model := str(B.get("tartana", {}).get("model", "tartana")) if big else "gozzo"
	var boat := PropKit.add(boats_node, model, Vector3(sp.at.x, 0.0, sp.at.y), rad_to_deg(float(sp.yaw)), "Afloat",
		{"HullPaint": Color(hull[0], hull[1], hull[2]), "HullTrim": Color(B.trim[0], B.trim[1], B.trim[2])})
	if boat == null:
		return null
	var plan := hm.day_of(key, pick)
	boat.position = Vector3(plan.home.x, 0.0, plan.home.y)
	boat.set_meta("t0", boat.transform)
	boat.set_meta("house", hid)
	boat.set_meta("home", plan.home)
	boat.set_meta("spot", plan.spot)
	boat.set_meta("way", plan.way)
	boat.set_meta("first", plan.first)
	boat.set_meta("sails", plan.ok)
	boat.set_meta("place", key)
	boat.set_meta("turn", pick)
	GozzoNew.board(boat, hash(key))                            # H1: who sails in it
	if night:
		_rig_lampara(boat)
	if float_boat.is_valid():
		float_boat.call(boat)
	if sp.how == "beach":
		_beach_boat(boat, sp)
	else:
		hm.tie(boat, sp)
	return boat


## E3: every route boat with its course and its berths, for boat_ways.gd: {"r", "course", "a", "b": its berths (or {}), "late"}.
func route_ends() -> Array:
	Routes.ready()
	var out := []
	for r in Routes.list:
		var da = _dock_of(int(r.from))
		var db = _dock_of(int(r.to))
		if da == null or Routes.is_land(r):
			continue
		if not r.has("go"):                                    # N34: (set up today, or from an older save)
			plan_routes(r)
		var pa := moorings().spot("route:%d" % int(r.id))
		var pb := moorings().spot("visit:%d" % int(r.id))
		var both := not pa.is_empty() and not pb.is_empty()
		out.append({"r": r, "course": moorings().course(int(r.id), pa, pb) if both else _route_course(r),
			"a": pa if both else {}, "b": pb if both else {}, "late": float(r.get("go", {}).get("late", 0.0))})
	return out


## L1: the ground heights under a piazza at `at`, as the land made them.
func level_heights(at: Vector2) -> Array:
	return Levelling.spots(at).map(func(p): return height_raw(p.x, p.y))


## L1: stone it takes to level a piazza at `at` (at the average height, or at `y`).
func level_cost(at: Vector2, y := NAN) -> int:
	if not hill:
		return 0
	var hs := level_heights(at)
	return Levelling.cost(hs, Levelling.default_y(hs) if is_nan(y) else y)


## L1: the platforms that stand, from the wells (called before anything reads the ground).
func sync_pads() -> void:
	Towns.set_radii(services)                                # L2: each well's piazza size
	_shape_piazzas()
	Levelling.ready()
	_walk_frame = -1
	Levelling.pads = []
	Levelling.stands = []
	_stands_at = {}
	fronts_changed()                                          # (KA7)
	for s in services:                                        # G3 (v1.356): a well stands on its piazza's level. (It kept the height of the ground it was placed on: raised three times, its piazza had buried it.)
		if s.has("pad_y") and Towns.has_piazza(str(s.kind)) and hill:
			s["y"] = float(s.pad_y)
	if not hill:
		return
	for s in services:
		if s.has("pad_y") and Towns.has_piazza(str(s.kind)):
			Levelling.pads.append(pad_of(s.at, float(s.pad_y)))
	for s in services:                                        # Q1: a quay's deck is flat ground too
		if str(s.kind) == "quay" and s.has("poly") and HarbourSite.is_one(s):   # W1: only where its paving is laid
			var laid := HarbourSiteView.bed(s)
			if not laid.is_empty():
				Levelling.pads.append({"at": s.at, "r": float(s.far) + 0.01, "y": float(s.y_deck), "poly": PackedVector2Array(laid.poly), "cut": 0.12, "back": float(Quay.cfg.look.cut_back), "begun": true})
		elif str(s.kind) == "quay" and s.has("poly"):
			Levelling.pads.append({"at": s.at, "r": float(s.far) + 0.01, "y": float(s.y_deck), "poly": PackedVector2Array(s.poly), "cut": 0.12, "back": float(Quay.cfg.look.cut_back)})
	for s in services:                                        # N26: and what a building on a slope stands on
		if Stands.has(s):
			Levelling.stands.append(Stands.pad(s))
			_stands_at[s.at] = s
	for m in gaps().Fills.made:                               # N14, N15: the floors of filled gaps
		Levelling.stands.append_array(gaps().Fills.pads(m))
	Levelling.pads_new()


## Follow-on B: the levelled platform of a piazza, for Levelling: a circle, or its own outline.
## (sh = its outline, if it is not to be as it is: the preview of a road)
func pad_of(at: Vector2, y: float, sh := PackedVector2Array()) -> Dictionary:
	if sh.is_empty():
		sh = Towns.shape_of(at)
	if sh.is_empty():
		return {"at": at, "r": Levelling.radius(at), "y": y}
	var g := PackedVector2Array()                             # the same 48 directions the walls are drawn in
	for k in 48:
		var a := TAU * k / 48.0
		g.append(at + Vector2.from_angle(a) * (PiazzaShape.rim(sh, at, a) + float(Levelling.cfg.margin)))
	var far := 0.0
	for q in g:
		far = maxf(far, at.distance_to(q))
	return {"at": at, "r": far + 0.01, "y": y, "poly": g}


## Plan P2: the fixed ways in to a model piazza: [{name, at, out, width, level, foot (where a road ends), drop}], or [].
func piazza_entrances(s: Dictionary) -> Array:
	var PM := piazza_model(s)
	if PM.is_empty() or not bool(PM.get("entrances_on", false)) or flag("--noentrances"):
		return []
	var out := []
	var y := float(PM.y)
	for E in PM.get("entrances", []):
		var at := Vector2(float(E.at[0]), float(E.at[1]))
		var o := Vector2(float(E.out[0]), float(E.out[1])).normalized()
		var foot := at
		var n := 0
		if not bool(E.level):                                   # steps down (or up) to the ground: the road ends at their foot
			var run := 0.0
			while n < 40:
				n += 1
				run = n * float(PM.steps.tread)
				var g := height_raw(at.x + o.x * (run + 0.4), at.y + o.y * (run + 0.4))
				if y - n * float(PM.steps.rise) <= g + 0.05:
					break
			foot = at + o * (run + 0.3)
		out.append({"name": str(E.name), "at": at, "out": o, "width": float(E.width), "level": bool(E.level), "foot": foot, "steps": n})
	return out


## Plan P2: a road point clicked at `p`: {} when it is not at a model piazza; {"point", "name"} when it is led to an
## entrance; {"refuse": words} when that side is closed (or, for a cart road, has only steps near).
func entrance_lead(p: Vector2, cart: bool) -> Dictionary:
	var foot := ramps().lead(p)                                # R2: near a ramp's foot: right to it
	if not foot.is_empty():
		return foot
	for s in services:
		var ents := piazza_entrances(s)
		if ents.is_empty() or not s.has("piazza_poly"):
			continue
		var PM := piazza_model(s)
		var poly: PackedVector2Array = s.piazza_poly
		var d := INF
		for i in poly.size():
			d = minf(d, Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()]).distance_to(p))
		var at_foot := false
		for E in ents:
			at_foot = at_foot or (E.foot as Vector2).distance_to(p) <= float(PM.snap)
		if not Geometry2D.is_point_in_polygon(p, poly) and d > float(PM.snap) and not at_foot:
			continue
		var best := {}
		var bd := float(PM.lead)
		for E in ents:
			if cart and not bool(E.level):
				continue
			var de := (E.at as Vector2).distance_to(p)
			if de < bd:
				bd = de
				best = E
		if best.is_empty():
			return {"refuse": str(PM.words.cart) if cart else str(PM.words.closed)}
		return {"point": best.foot, "name": str(best.name), "words": str(PM.words.led) % str(best.name)}
	return {}


## Where the lanes come in to a piazza (PiazzaShape.entries), without those that were only led to the foot of a ramp there (R2).
func piazza_ents(s: Dictionary, came := []) -> Array:      # (came: the lanes, if there is one more than there are: the road tool)
	var C: Dictionary = Towns.cfg.natural_piazza
	if came.is_empty():
		came = piazza_lanes()
	var ents := PiazzaShape.entries(s.piazza_base, came, float(C.get("entry_merge", 2.5)), float(C.get("entry_reach", 6.0)))   # v1.165
	return ents if Ramps.made.is_empty() else ents.filter(func(e): return not ramps().for_a_ramp(e, came))


func _shape_piazzas() -> void:
	if not hill:
		plots.joins = {}
		return
	var C: Dictionary = Towns.cfg.natural_piazza
	var joins := {}
	for s in services:
		if not Towns.has_piazza(str(s.kind)):
			continue
		var area := PI * pow(Towns.radius_at(s.at), 2.0)
		if Towns.is_piazzetta(str(s.kind)):                      # B1: drawn by the player; its outline is never made from the ground
			area = float(s.get("piazza_area", area))
		if not (s.has("piazza_poly") and absf(float(s.get("piazza_area", 0.0)) - area) < 0.5):
			s["piazza_base"] = PiazzaShape.make(s.at, area, func(x, z): return height_raw(x, z), C)
			s["piazza_area"] = area
			s.erase("lanes_sig")
		if not s.has("piazza_base"):                             # a save from before v1.165: its outline is the ground-made one
			s["piazza_base"] = PackedVector2Array(s.piazza_poly)
		var PM := piazza_model(s)
		if not PM.is_empty():                                    # P1: the model's own outline and height
			var opoly := PackedVector2Array()
			for q in JSON.parse_string(FileAccess.get_file_as_string(str(PM.outline))):
				opoly.append(Vector2(float(q[0]), float(q[1])))
			s["piazza_base"] = opoly
			s["piazza_poly"] = opoly
			s["lanes_sig"] = "[]"
			s["pad_y"] = float(PM.y)
			s["y"] = float(PM.y)
			Towns.set_shape(s.at, opoly)
			continue
		var base: PackedVector2Array = s.piazza_base
		var ents := piazza_ents(s)
		if not Ramps.made.is_empty():
			ents = ramps().with_came_in(s, ents)                   # R2 (try 3)
		var sig := str(ents.map(func(e): return [snappedf((e.p as Vector2).x, 0.1), snappedf((e.p as Vector2).y, 0.1), int(e.get("lane", -1)), int(e.get("end", 0))]))   # (R2, try 3: and which lane it is: when one was deleted, the next to get its number was drawn on to that corner)
		if not (s.has("piazza_poly") and str(s.get("lanes_sig", "")) == sig):
			var met := piazza_met(base, s.at, ents)
			s["piazza_poly"] = met[0]
			s["lane_entries"] = met[1]
			s["lanes_sig"] = sig
			Towns.set_shape(s.at, s.piazza_poly)
		for e in s.get("lane_entries", []):                      # a lane that stopped short is drawn on to its corner
			if e.size() > 5 and int(e[4]) >= 0:
				var jn: Dictionary = joins.get(int(e[4]), {})
				jn[-1 if int(e[5]) > 0 else 0] = Vector2(float(e[0]), float(e[1]))
				joins[int(e[4])] = jn
	plots.joins = joins


## Its outline with the lanes that come in to it, `ents`, and where each arrives: at the corner it got (or where it meets the edge).
func piazza_met(base: PackedVector2Array, at: Vector2, ents: Array) -> Array:
	var C: Dictionary = Towns.cfg.natural_piazza
	var poly := PiazzaShape.meet(base, at, ents, C) if not ents.is_empty() else base.duplicate()
	var kept := []
	for e in ents:
		var ep: Vector2 = e.p
		for v in poly:
			if ep.distance_to(v) < float(C.get("entry_bump", 1.0)) + 0.6:
				ep = v
		kept.append([ep.x, ep.y, (e.out as Vector2).x, (e.out as Vector2).y, int(e.get("lane", -1)), int(e.get("end", 0))])
	return [poly, kept]


## v1.169 (Adam, issue 5): every well's piazza, for the planner: its outline (natural or round) as a frontage
## that plots face onto, with the edges that open to the sea or fall away left without plots, and the
## piazza (grown by services.clear) as ground no plot may cover. Numbers: plots.json piazza_front.
func _set_piazza_fronts() -> void:
	plots.fronts = []
	plots.keep_out = []
	var PF: Dictionary = plots.cfg.get("piazza_front", {})
	Households.ready()
	plots.front_gap = maxf(float(PF.get("gap", 0.75)), float(Households.cfg.services.clear) + 0.15)   # clear of the keep-clear line houses are held to
	for s in services:
		if not Towns.has_piazza(str(s.kind)) or s.has("site"):
			continue
		var at: Vector2 = s.at
		var poly := Towns.shape_of(at)
		if poly.is_empty():
			var rr := Towns.radius_at(at) / cos(PI / float(int(PF.get("round_sides", 16))))
			for k in int(PF.get("round_sides", 16)):
				poly.append(at + Vector2.from_angle(TAU * k / float(int(PF.get("round_sides", 16)))) * rr)
		poly = PiazzaShape._ccw(poly.duplicate())
		var y := float(s.get("pad_y", height(at.x, at.y)))
		var open := []
		for i in poly.size():
			var a: Vector2 = poly[i]
			var b: Vector2 = poly[(i + 1) % poly.size()]
			var o := Vector2((b - a).y, -(b - a).x).normalized()
			var falls := false
			for f in [0.25, 0.5, 0.75]:
				var q: Vector2 = a.lerp(b, f) + o * float(PF.get("open_reach", 6.0))
				var g := height_raw(q.x, q.y)
				falls = falls or g < float(PF.get("sea_below", 0.3)) or y - g > float(PF.get("open_drop", 1.2))
				if flag("--piazzaplots"):
					print("Piazza plots: edge %d, 6 m out at %s the ground is %.1f m (piazza %.1f m)" % [i, str(q.snapped(Vector2(0.1, 0.1))), g, y])
			open.append(falls)
		plots.fronts.append({"poly": poly, "open": open, "at": at})
		plots.keep_out.append(Towns.piazza(at, float(Households.cfg.services.clear)))
		for E in piazza_entrances(s):                           # plan P2: no plot or house in front of an entrance
			var eo: Vector2 = E.out
			var es := Vector2(-eo.y, eo.x) * (float(E.width) * 0.5 + 0.6)
			var e0: Vector2 = (E.at as Vector2) - eo * 0.5
			var e1: Vector2 = (E.at as Vector2) + eo * float(piazza_model(s).clear)
			plots.keep_out.append(PackedVector2Array([e0 - es, e0 + es, e1 + es, e1 - es]))
	plots.keep_out.append_array(_ramp_ground())               # R2
	for s in services:                                        # plots are fitted round every placed building, not laid and then set aside
		if not Towns.has_piazza(str(s.kind)) and not Founding.is_site(s):   # (W1: nor on what is still being built)
			plots.keep_out.append_array(service_shapes(s, float(Households.cfg.services.clear)))
	plots.keep_out.append_array(terrace_works())              # N17


## R2: the ground that ramps from a piazza take, with room to come to their foot: no plot is laid there.
func _ramp_ground() -> Array:
	return ramps().on_ground().map(func(r): return Ramps.outer(r, 1.5, float(Ramps.cfg.open.beside))) + stairs().ground(float(stairs().Own.cfg.foot), 0.2)   # (N5)


## v1.165: every lane as it will be drawn (smoothed as Plots does), for the piazzas' corners.
func piazza_lanes() -> Array:
	var out := []
	var step := float(plots.cfg.lane.sample_step) if not plots.cfg.is_empty() else 1.0
	for p in plots.paths:
		out.append(Plots.smooth(p.pts, bool(p.closed) and p.pts.size() > 2, step))
	return out


## L2: make a town's piazza one size bigger. Houses that stand in the way stop it; approved
## plots with no house yet are given up (the second press agrees). Costs stone and coin, and
## any extra levelling. "" or why not.
var _grow_warn := Vector2.INF
func enlarge_piazza(s: Dictionary) -> String:
	var nx := Towns.next_size(Towns.radius_at(s.at))
	if nx.is_empty():
		return "The piazza is as large as a piazza gets."
	var clear := float(Households.cfg.services.clear)
	var ring := []
	for k in 16:
		ring.append((s.at as Vector2) + Vector2(cos(TAU * k / 16.0), sin(TAU * k / 16.0)) * (float(nx.r) + clear) / cos(PI / 16.0))
	var in_way := 0
	for h in plots.houses:
		if Plots._overlap(h.poly, ring):
			in_way += 1
	if in_way > 0:
		return "%d house%s in the way: a piazza can only grow over open ground and plots with no house yet." % [in_way, " stands" if in_way == 1 else "s stand"]
	for o in services:
		var d := (o.at as Vector2).distance_to(s.at)
		if o != s and not Towns.is_stall(str(o.kind)) and d < float(nx.r) + clear + 2.0 and not (Towns.fronts(str(o.kind)) and d >= float(Towns.cfg.fronting.from) + float(nx.r) - float(Towns.cfg.piazza_radius)):
			return "The %s is in the way." % str(Households.cfg.services[o.kind].name)
	var b := Towns.book(int(s.get("town", 0)))
	var stone := int(nx.stone)
	if hill and s.has("pad_y"):               # L1: the bigger platform's levelling, less what was paid
		var was := level_cost(s.at, float(s.pad_y))
		Towns.well_r[Towns._rkey(s.at)] = float(nx.r)
		stone += maxi(0, level_cost(s.at, float(s.pad_y)) - was)
		Towns.set_radii(services)
	if (stone > int(b.stock.get("stone", 0)) or int(nx.coin) > int(b.purse)):
		return "A piazza of %d m² takes %d stone and %d coin; %s has %d stone and %d coin." % [Towns.area_of(float(nx.r)), stone, int(nx.coin), str(b.name), int(b.stock.get("stone", 0)), int(b.purse)]
	var taken := approved_under(ring)
	if not taken.is_empty() and _grow_warn != s.at:
		_grow_warn = s.at
		return "That would take %d approved plot%s with no house yet. Press again to give %s up." % [taken.size(), "" if taken.size() == 1 else "s", "it" if taken.size() == 1 else "them"]
	_grow_warn = Vector2.INF
	for h in taken:
		Play.unapprove(h)
	Stock.take(b, "stone", stone, "piazza", true)
	b.purse = int(b.purse) - int(nx.coin)
	Records.note(int(b.id), "stone", "building", stone)
	Records.note(int(b.id), "coin", "building", int(nx.coin))
	s["piazza_r"] = float(nx.r)
	_save_services()
	refresh(true)
	return ""


## L1: raise or lower a founded town's piazza by one press; the extra levelling is paid in
## stone from the town's stock. "" or why not.
func nudge_piazza(s: Dictionary, up: bool) -> String:
	finish_rules()
	var hs := level_heights(s.at)
	var y := Levelling.clamp_y(hs, float(s.pad_y) + (1.0 if up else -1.0) * float(Levelling.cfg.nudge))
	if is_equal_approx(y, float(s.pad_y)):
		if not up and y > float(Levelling.spread(hs).lo) + 0.01:
			return "The piazza is already as low as it goes: lower, and the waves would wash over it."   # G3
		return "The piazza is already at the %s ground under it." % ("highest" if up else "lowest")
	var more := maxi(0, Levelling.cost(hs, y) - Levelling.cost(hs, float(s.pad_y)))
	var b := Towns.book(int(s.get("town", 0)))
	if more > int(b.stock.get("stone", 0)):
		return "That takes %d more stone and %s has %d." % [more, str(b.name), int(b.stock.get("stone", 0))]
	if more > 0:
		Stock.take(b, "stone", more, "piazza", true)
		Records.note(int(s.get("town", 0)), "stone", "building", more)
	Levelling.carry(services, float(s.pad_y), y, func(o): return o != s and Towns.on_piazza(s.at, o.at))   # G3: a shrine, a stall, an osteria's tables
	_floors_were = _floors_before(s, y - float(s.pad_y))          # N9: and the houses round it
	s["pad_y"] = y
	_save_services()
	refresh(true)
	_floors_were = {}
	return ""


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


## The trading ship's way in to a town, from out at sea to where it lies: {"way", "out": the way out to sea from there}, or {}.
func trade_ship_way(tid: int) -> Dictionary:
	var S: Dictionary = TradePost.cfg.ship.sail
	var post = null
	for s in services:
		if str(s.kind) == "trade_post" and not s.has("site") and int(s.get("town", 0)) == tid:
			post = s
	if post == null:
		return {}
	var dock = null
	for o in services:
		if str(o.kind) == "dock" and int(o.get("town", 0)) == tid and (dock == null or (o.at as Vector2).distance_to(post.at) < (dock.at as Vector2).distance_to(post.at)):
			dock = o
	if dock == null:
		dock = _dock_of(tid)                                    # H2: a town with only a pier
	if dock == null:
		return {}
	var out: Vector2 = (dock.get("dir", Vector2(1, 0)) as Vector2).normalized()
	var berth: Vector2 = sea_end_of(dock, float(S.lie_off))
	if _dockhouse_of(tid) != null and _dockhouse_of(tid).has("dir"):   # H3: the ship comes in to the dockhouse
		out = (_dockhouse_of(tid).dir as Vector2).normalized()
	elif Hoist.on():                                            # T3-hoist: near enough to the dock's end for its hoist, where the water is deep enough
		Hoist.ready()
		var near := sea_end_of(dock, float(Hoist.cfg.ship_off))
		var deep := true
		for i in 7:
			var q := near + out.orthogonal() * (i - 3) * 2.4
			deep = deep and height(q.x, q.y) < -float(Hoist.cfg.ship_deep)
		if deep:
			berth = near
	var way := sea_path(berth, berth + out * float(S.from_distance)).duplicate()
	way.reverse()
	return {"way": way, "out": out}


## The hours of a fishing boat's day (trades.json boats.sail, moved to the hours the catch aboard is counted by).
func fish_hours() -> Dictionary:
	var S: Dictionary = Trades.cfg.boats.sail
	if LiveFish.on():                             # L2: out at dawn, home between noon and half past two
		S = S.duplicate()
		var span := float(Coin.cfg.day.dusk_hour) - float(Coin.cfg.day.dawn_hour)
		var nf := float(Coin.cfg.day.night_from)
		var ph := func(hr: float) -> float: return clampf((hr - float(Coin.cfg.day.dawn_hour)) / span * nf, 0.0, 1.0)
		S.out_from = 0.0
		var FH := LiveFish.fishing_hours()                      # v1.280: the same hours the catch aboard is counted by
		S.out_to = ph.call(float(FH.from))
		S.back_from = ph.call(float(FH.to))
		S.back_to = ph.call(float(FH.home))
	return S


## M1: the same for one boat: neighbours do not leave or come home in the same minute.
## `ways` = false: before boat_ways.gd has had its say.
## H1: with the new gozzo each boat has hours of its own (fishing_day.gd), with "way" and "spot" beside them; {} = it does not sail today.
func boat_hours(boat: Node3D, S0: Dictionary, ways := true) -> Dictionary:
	if FishingDay.on():
		return fishing_day().hours(boat, S0, boat_ways().late(BoatWays.key_of(boat), "out", 0.0) if ways else 0.0, boat_ways().late(BoatWays.key_of(boat), "back", 0.0) if ways else 0.0)
	var e := boat_turn(boat)
	var key := BoatWays.key_of(boat)
	var S := S0.duplicate()
	S.out_from = minf(float(S0.out_from) + (boat_ways().late(key, "out", e) if ways else e), lerpf(float(S0.out_from), float(S0.out_to), 0.5))   # E3: or it waits until the way is clear
	S.back_to = maxf(float(S0.back_to) - (boat_ways().late(key, "back", e) if ways else e), lerpf(float(S0.back_from), float(S0.back_to), 0.6))   # never later than the rules say
	return S


func boat_turn(boat: Node3D) -> float:
	var L: Dictionary = HarbourMaster.cfg.sailing
	return float(L.gozzo_late) * (int(boat.get_meta("turn", 0)) % int(L.gozzo_turns))


func _site_for(id: String):
	for s in sites:
		if s.id == id:
			return s
	return null


## The building sites move on; a finished one gives way to its house (C1).


## The springs of this ground (data/households.json -> springs).
func springs() -> Array:
	Households.ready()
	var out := []
	for q in Households.cfg.springs.get(land, []):
		out.append(Vector2(q[0], q[1]))
	if land == "island":                                    # the sea's other islands list their own (J2)
		out.append_array(Island.springs())
	return out


## The place tool (v1.53): put the chosen service where the ground was clicked, if it may go
## there. Returns "" or the reason it may not.
## F3: `take_plots` = the player has been warned and still wants it there: approved plots in
## the way lose their approval. Without it nothing is placed where it would take one.
func place_service(kind: String, at: Vector2, take_plots := false, dry := false) -> String:
	var near: Array = gaps().Fills.made.filter(func(m): return (m.at as Vector2).distance_to(at) < 16.0)
	if near.is_empty():
		return _place_service(kind, at, take_plots, dry)
	gaps().lift(near)                                         # N14, N15: a filled gap gives way to a building: the ground is asked about as if it were not filled
	gaps().held = near
	var why := _place_service(kind, at, take_plots, dry)
	gaps().held = []
	if dry or why != "":
		gaps().put_back(near)
	return why


func _place_service(kind: String, at: Vector2, take_plots := false, dry := false) -> String:
	if not dry:
		FreezeLog.cause("a building placed")
	if PressYard.as_use(kind) != "":                          # O2: this one is a house's function
		PressYard.ready()
		return str(PressYard.cfg.words.no_house)
	var level := PlaceRules.picked(kind)                      # PL1: the level he has picked for it (1 for a kind without levels)
	dry_payer = -1
	dry_footing = 0
	dry_quay = OnQuay.fit(self, kind, at, place_turn)         # KA9: on a quay it goes to the nearest spot with room, its door towards the paving
	var on_quay := not dry_quay.is_empty()
	if on_quay:
		_quay_asked = at
		at = dry_quay.at
		dry_at = at
		if str(dry_quay.why) != "":
			return str(dry_quay.why)
	var clicked := at
	var turn := place_turn if can_turn(kind) or on_quay else 0            # issue 14: R / T turn a whole building a quarter at a time
	# R8: the facing place_spot worked out for this very spot (door to the lane), or none
	var face := place_face if (faces_lane(kind) and not is_nan(place_face) and at.distance_to(_face_spot) < 0.01) else NAN
	if on_quay:
		face = float(dry_quay.face)
	var as_placed := func(spot: Vector2, more: float) -> Array:
		if is_nan(face):
			return service_keep(kind, spot, more, turn)
		return service_shape({"kind": kind, "at": spot, "face": face, "turn": turn}, more)
	if (Towns.is_well(kind) or bool(Households.cfg.services[kind].get("outpost", false))) and not charted_at(at):   # X3
		return "That island is not charted yet: send a boat to explore it (click a dock, Boats)."
	var on_deck := {}
	if kind == "dockhouse" and land == "island":   # H3: it stands on a dock or pier, not on the shore
		on_deck = dockhouse_spot(clicked, level)
		dry_dir = on_deck.get("dir", Vector2.ZERO)
		dry_at = on_deck.get("at", at)
		if not bool(on_deck.ok):
			return str(on_deck.why)
	else:
		dry_dir = Vector2.ZERO
	var chk := Households.place_check(kind, at, springs(), services) if on_deck.is_empty() else {"ok": true, "at": on_deck.at, "why": ""}
	if not chk.ok:
		return chk.why
	at = chk.at
	var second_of := {}                                      # B4: a second well belongs to the town whose well is near
	if Towns.is_second(kind):
		second_of = second_town(at)
		if second_of.is_empty():
			return "A second well stands on a spring within %d m of its town's well." % int(Towns.cfg.second_well.near)
	if (Towns.is_well(kind) or Towns.is_second(kind)) and hill:       # follow-on B: its outline from the ground, before anything is measured against it
		Towns.set_shape(at, PiazzaShape.make(at, PI * pow(float(Towns.cfg.piazza_radius), 2.0), func(x, z): return height_raw(x, z), Towns.cfg.natural_piazza))
	var extra := {}
	if not on_deck.is_empty():                                # H3: on its dock or pier
		extra = {"dir": on_deck.dir, "level": level, "on": str(on_deck.get("on", "pier"))}
	elif bool(Households.cfg.services[kind].get("shore", false)):      # a harbour piece goes to the water's edge (B1)
		var snap := shore_snap(at)
		if not snap.ok:
			return "A %s stands at the water's edge: click on the shore." % str(Households.cfg.services[kind].name)
		at = snap.at
		extra = {"dir": snap.dir, "level": level}
		dry_way = snap.dir
		if kind == "slipway":                                   # KA5: its top stands out over the water
			at = ramp_spot(snap.at, snap.dir)
			extra["out"] = at.distance_to(snap.at)
		if kind == "dockhouse":                                # at the end of a dock, if one is clicked
			for s in services:
				if str(s.kind) == "dock":
					var end: Vector2 = (s.at as Vector2) + (s.dir as Vector2) * dock_length()
					if end.distance_to(chk.at) <= float(harbour_cfg().dockhouse.head_snap) or (s.at as Vector2).distance_to(at) < 3.0:
						at = end
						extra.dir = s.dir
			if extra.dir == snap.dir:
				at += (snap.dir as Vector2) * float(harbour_cfg().dockhouse.shore_out)
		for s in services:
			if Towns.is_piazzetta(str(s.kind)) and Trades.sells(kind):   # B2: a stall stands on a piazzetta
				continue
			if str(s.kind) != "quay" and (s.at as Vector2).distance_to(at) < float(Households.cfg.services.gap):
				return "Too close to the %s already there." % Households.cfg.services[s.kind].name
	var town_why := Towns.stall_check(kind, at, services, float(Households.cfg.services.pad)) if not on_quay or Towns.wells(services).is_empty() else ""   # (KA9: a quay is as good as a piazza)
	if town_why == "" and not on_quay:
		town_why = Towns.front_check(kind, at, services)       # the osteria fronts a piazza (G3)
	if town_why != "":
		return town_why
	if Towns.fronts(kind) and not on_quay:                    # and faces its well
		var fw: Dictionary = services[Towns.front_town(at, services)]
		extra = {"dir": ((fw.at as Vector2) - at).normalized()}
	if bool(Households.cfg.services[kind].get("outpost", false)):   # J5: a camp at a resource across the sea
		var res := outpost_resource(at)
		if res.is_empty():
			return "An outpost camp stands at a quarry rock or a wood: click on one, on an island other than the town's own."
		if Island.which(at.x, at.y) == Island.which((Towns.book(Towns.active).at as Vector2).x, (Towns.book(Towns.active).at as Vector2).y):
			return "An outpost is for a resource across the sea. On %s's own island give a house that trade." % str(Towns.book(Towns.active).name)
		if _dock_of(Towns.active) == null:
			return "%s needs a dock first: the outpost's boat sails from it." % str(Towns.book(Towns.active).name)
		var SS: Dictionary = Households.cfg.services[kind]
		if SS.has("sit") and hill:                              # K5: the camp goes to the flattest ground near the click
			var isl := Island.which(at.x, at.y)
			at = Sit.best(at, SS.sit, height, func(q: Vector2) -> bool:
				return Island.which(q.x, q.y) == isl and not outpost_resource(q).is_empty() and str(outpost_resource(q).kind) == str(res.kind) and height(q.x, q.y) > float(SS.get("min_y", 0.3)) + 0.5)
		extra = {"outpost": Outposts.blank(Towns.active, str(res.kind)), "town": Towns.active}
	var NK: Dictionary = Households.cfg.services[kind].get("near_kind", {})
	if not NK.is_empty():                                     # J6: the trade post stands by a dock of its own town, facing it
		var best := -1
		for i in services.size():
			var o: Dictionary = services[i]
			if str(o.kind) == str(NK.kind) and (o.at as Vector2).distance_to(at) <= float(NK.within) and (int(o.get("town", 0)) == Towns.nearest_id(at, services)):
				if best < 0 or (o.at as Vector2).distance_to(at) < (services[best].at as Vector2).distance_to(at):
					best = i
		if best < 0:
			return str(NK.why)
		extra = {"dir": ((services[best].at as Vector2) - at).normalized()}
	if on_quay and extra.has("dir"):                          # KA9: (a trade post) its door as on any quay
		extra.dir = door_dir(kind, face + turn * PI * 0.5)
	if at.distance_to(clicked) > 0.01:
		face = NAN                                               # it was moved by a rule of its own: not where the facing was worked out
	var own: Array = as_placed.call(at, 0.0) if on_deck.is_empty() else dockhouse_rect({"at": at, "dir": on_deck.dir, "level": level})
	if kind == "slipway" and extra.has("out"):                # KA5: with its flat part
		own = service_shape({"kind": kind, "at": at, "dir": extra.dir, "out": extra.out})
	dry_at = at
	var begun := site_under(kind, at, extra.get("dir", Vector2.ZERO), own) if on_deck.is_empty() else ""   # W1: what is still being built lays its paving there later
	if begun == "" and on_deck.is_empty() and bool(Households.cfg.services[kind].get("shore", false)):
		begun = site_busy(clicked) if site_busy(clicked) != "" else site_busy(at)
	if begun != "":
		return begun
	if on_deck.is_empty() and not on_quay and OnQuay.half_on(self, kind, own) != "":   # KA9
		return OnQuay.half_on(self, kind, own)
	for s in services:                                        # whole buildings (B1) keep their footprint free of other placed things
		if Towns.is_piazzetta(str(s.kind)) and Trades.sells(kind) or on_quay and str(s.kind) == "quay":   # B2: a stall stands on a piazzetta
			continue
		if on_deck.is_empty() and (whole_building(kind) or whole_building(str(s.kind))):
			if service_shapes(s).any(func(q): return Plots._overlap(own, q)):
				return "Too close to the %s already there." % Households.cfg.services[s.kind].name
	var over_water := {}                                       # X4: it stands out over the water on a footing
	var base := {}                                             # follow-on A: on a slope, its floor at the uphill side and a stone base below
	if whole_building(kind) and hill and on_deck.is_empty():  # and they want fairly level, dry ground
		var lo := 1e9
		var hi := -1e9
		var p_lo := at
		var p_hi := at
		var probe: Array = own + [at]
		for k in own.size():                                    # the middles of its sides too
			probe.append(((own[k] as Vector2) + (own[(k + 1) % own.size()] as Vector2)) * 0.5)
		for c in probe:
			var gc := height(c.x, c.y)
			if gc < lo:
				lo = gc
				p_lo = c
			if gc > hi:
				hi = gc
				p_hi = c
		var wb := WaterBuild.check(kind, lo, hi, float(Households.cfg.services[kind].get("min_y", Households.cfg.services.building_min_y)))   # X4
		if bool(wb.over):
			if str(wb.why) != "":
				return str(wb.why)
			over_water = wb
		else:
			if lo < float(Households.cfg.services[kind].get("min_y", Households.cfg.services.building_min_y)):
				return "Too close to the water for a %s." % Households.cfg.services[kind].name
			var SR: Dictionary = Households.cfg.services.get("slope_rule", {})
			var S0: Dictionary = Households.cfg.services[kind]
			if not S0.has("sit") and not bool(S0.get("terrace", false)) and not bool(S0.get("own_base", false)):
				var slope := (hi - lo) / maxf(0.5, p_hi.distance_to(p_lo))
				var steep_most := float(S0.get("too_steep", SR.get("too_steep", 0.42)))   # M1: a building made for steep ground has its own limit
				if slope > steep_most or hi - lo > float(SR.get("base_most", 4.5)):
					return "The ground is too steep there for a %s (%.2f m up per metre; at most %.2f): it needs a gentler spot." % [S0.name, slope, steep_most]
				if hi - lo > float(SR.get("base_from", 0.3)):
					base = {"y": hi, "low": lo}
			elif hi - lo > float(S0.get("drop", Households.cfg.services.building_drop)):
				return "The ground is too steep there for a %s: it needs a flatter spot." % S0.name
	if on_deck.is_empty() and ramps().in_way(own) != "":      # R2 (try 2): a ramp that stands gave way without a word
		return ramps().in_way(own)
	var sq: Array = (as_placed.call(at, float(Households.cfg.services.clear)) if on_deck.is_empty() else own)
	for h in plots.houses:
		if Plots._inside(h.poly, at) or Plots._overlap(h.poly, sq):
			if Towns.is_well(kind) or Towns.is_second(kind):
				return "Houses stand too close to this spring: the piazza needs %.0f m clear all round the well." % float(Towns.cfg.piazza_radius)
			return "There is a house there." if Plots._inside(h.poly, at) else "Too close to a house: it needs %.1f m clear all round." % float(Households.cfg.services.clear)
	var taken := approved_under(sq)        # F3: approved plots are never taken silently
	if not taken.is_empty() and not take_plots:
		if not dry:
			_take_warn = {"kind": kind, "at": _quay_asked if on_quay else clicked}
		return "That would take %d approved plot%s. Build on free ground, or click the same spot again to give %s up." % [taken.size(), "" if taken.size() == 1 else "s", "it" if taken.size() == 1 else "them"]
	var placed := {"kind": kind, "at": at, "y": height(at.x, at.y) if hill else 0.0}
	if not on_deck.is_empty():
		placed.y = 0.0
	dry_stand = {}
	if on_quay:                                                # KA9: its floor is the quay's paving, with nothing cut or built up under it
		placed.merge({"y": float(dry_quay.quay.y_deck), "on_quay": true, "own_stand": {}}, true)
	elif hill and on_deck.is_empty() and over_water.is_empty() and Stands.knows(placed):      # N26: halfway up the slope, on a terrace of its own
		placed["turn"] = turn
		if not is_nan(face):
			placed["face"] = face
		Stands.give(self, placed, taken)
		if turn == 0:
			placed.erase("turn")
		dry_stand = placed.own_stand
	if not base.is_empty() and not Stands.has(placed):        # follow-on A: level at the uphill side, on a stone base
		placed.y = float(base.y)
		placed["base_low"] = float(base.low)
	if not over_water.is_empty():                              # X4: on its footing, floor above the sea
		placed.y = float(over_water.floor)
		placed["over_water"] = {"depth": snappedf(float(over_water.depth), 0.1), "stone": int(over_water.stone), "bed": -float(over_water.depth)}
	if hill and bool(Households.cfg.services[kind].get("terrace", false)):   # G7: a church stands on a built terrace, its door at ground level
		var fz := float(Households.cfg.services[kind].half[1])
		var door_at := at + Vector2(0, fz)
		if not is_nan(face):                                    # R8: the door is where the building was turned to
			door_at = at + door_dir(kind, face + turn * PI * 0.5) * fz
		elif turn != 0:
			door_at = at + door_dir(kind, turn * PI * 0.5) * float(Households.cfg.services[kind].half[(turn + 1) % 2])
		placed.y = height(door_at.x, door_at.y)
		placed["low"] = placed.y
		for c in own:
			placed.low = minf(float(placed.low), height(c.x, c.y))
	if StoneRun.on("walk") and not Towns.has_piazza(kind):    # W1: nothing may shut in a door, the well, a stall or a lane
		var shuts := shut_in_by(placed, own if not Towns.is_stall(kind) else turned_rect(at, float(OpenGround.cfg.stall[0]), float(OpenGround.cfg.stall[1]), turn * PI * 0.5))
		if shuts != "":
			return str(OpenGround.cfg.words.shuts) % shuts
	# F1: every placed thing belongs to one town, which pays for it
	var later_well := Towns.is_well(kind) and bool(Towns.book(0).placed)
	well_spot = true                                          # N37c: the ground is right; what may still stop it is only how to get there
	var free_well := later_well                              # issue 21: a new town's well costs nothing; no town pays for another's
	var payer := Towns.active if (later_well or extra.has("outpost")) else owner_town(at)   # a new town is founded and paid for by the town shown in the top bar
	if (Towns.is_stall(kind) or Towns.fronts(kind)) and not on_quay:
		var tw := Towns.town_at(at, services) if Towns.is_stall(kind) else Towns.front_town(at, services)
		if tw >= 0:
			payer = int(services[tw].get("town", 0))
	if not second_of.is_empty():                            # B4: its own town pays, in coin and in stone for the levelling
		payer = int(second_of.town)
		if level_cost(at) + Coin.cost_stone(kind) > int(Towns.book(payer).stock.get("stone", 0)):
			return "Levelling this piazza takes %d stone and %s has %d." % [level_cost(at), str(Towns.book(payer).name), int(Towns.book(payer).stock.get("stone", 0))]
	if not bool(Towns.book(payer).founded):
		payer = 0
	dry_payer = payer
	dry_footing = int(over_water.get("stone", 0))
	var by_boat := later_well and bool(Founding.cfg().on) and sea_from >= 0   # J3, UI6: boats bring what it needs (found_fleet.gd)
	if by_boat:
		payer = sea_from
	elif later_well and bool(Founding.cfg().on) and Island.isles.size() > 1 and Island.which(at.x, at.y) != Island.which((Towns.book(payer).at as Vector2).x, (Towns.book(payer).at as Vector2).y):
		return str(Founding.cfg().how.sea)
	elif later_well and bool(Founding.cfg().on) and second_of.is_empty() and no_land_way(Towns.book(payer).at, at):   # N2: a spring beyond a cliff is reached like one across the sea
		return str(plots.cfg.lane.cliff.spring_words)
	if Towns.is_well(kind) and later_well and not bool(Founding.cfg().on) and level_cost(at) > int(Towns.book(payer).stock.get("stone", 0)):   # L1
		return "Levelling this piazza takes %d stone and %s has %d." % [level_cost(at), str(Towns.book(payer).name), int(Towns.book(payer).stock.get("stone", 0))]
	var poor := "" if free_well else PlaceRules.short(kind, level, payer)   # PL1: all the steps up to the level he has picked
	if poor == "" and not free_well:
		poor = Coin.cannot_afford(kind, payer)                  # it costs coin (v1.60)
	if poor != "":
		return poor
	if not over_water.is_empty() and int(Towns.book(payer).stock.get("stone", 0)) < int(PlaceRules.price(kind, level).get("stone", 0)) + int(over_water.stone):   # X4
		return "Its footing in the water takes %d stone more (%.1f m deep); %s has %d stone in all." % [int(over_water.stone), float(over_water.depth), str(Towns.book(payer).name), int(Towns.book(payer).stock.get("stone", 0))]
	if dry:                                                 # issue 14: the ghost asks "could it go here?" and changes nothing
		return ""
	if not free_well:
		Coin.pay(kind, payer)
		PlaceRules.pay_steps(kind, level, payer)
	else:
		Coin.last_stone = ""
	if not over_water.is_empty():
		var pb := Towns.book(payer)
		Stock.take(pb, "stone", int(over_water.stone), "footing")
		if Origins.on:
			Origins.spend(pb, int(over_water.stone))
		Records.note(payer, "stone", "building", int(over_water.stone))
	if Coin.last_stone != "":
		placed["stone"] = Coin.last_stone                    # M1: what it is built of
		placed["roof"] = Origins.roof_for(Towns.book(payer))   # M2: slate if the paying town holds slate
	placed["town"] = payer
	if Towns.is_second(kind):                               # B4: levelled and paid for at once; no site, no book
		var lv2 := level_cost(at)
		if hill:
			placed["pad_y"] = Levelling.default_y(level_heights(at))
		if lv2 > 0:
			Stock.take(payer, "stone", lv2, "levelling")
			Records.note(payer, "stone", "building", lv2)
	if Towns.is_well(kind):
		var as_site := later_well and bool(Founding.cfg().on)
		var lv_cost := level_cost(at) if later_well else 0     # L1: the first well of a game is levelled for nothing
		if hill:
			placed["pad_y"] = Levelling.default_y(level_heights(at))
		if lv_cost > 0 and not as_site:                       # founding switched off: the paying town pays at once
			Stock.take(payer, "stone", lv_cost, "levelling")
			Records.note(payer, "stone", "building", lv_cost)
		placed["town"] = Towns.open_book(at, Towns.name_for(at, _named_places(), Towns.books.size() + (0 if not later_well else 1)), not as_site, payer if later_well else -1)
		if as_site:
			placed["site"] = Founding.new_site()                # a later town starts as a construction site (T2)
			if lv_cost > 0:
				placed.site["level_stone"] = lv_cost              # L1: the site wants this much more stone
			placed.site["from"] = payer
			if by_boat:                                         # J3: its goods come by sea, not along a lane
				placed.site["boat"] = true
		elif not later_well:
			show_town(0)
	if dry:
		return ""
	if turn != 0:
		placed["turn"] = turn
	if not is_nan(face):
		placed["face"] = face
	placed.merge(extra)
	if level > 1:                                             # PL1
		placed["level"] = level
	if kind == "slipway" and ramp_secs() > 0.0:                # N11: the masons lay it stone by stone
		placed["site"] = HarbourSite.begin_timed({"coin": Coin.cost(kind), "stone": Coin.cost_stone(kind)}, ramp_secs())
	if placed.has("pad_y"):
		Levelling.pads.append(pad_of(at, float(placed.pad_y)))
		Levelling.pads_new()
	if Stands.has(placed):                                    # N26
		Levelling.stands.append(Stands.pad(placed))
		Levelling.pads_new()
	for h in taken:                                           # the player agreed: these plots lose their approval
		Play.unapprove(h)
	_take_warn = {}
	services.append(placed)
	gaps().stands_there(placed)                               # N14, N15
	LastActs.did("built: " + kind, placed.at)
	_save_services()
	if soon() and stands_plain(placed):
		refresh_soon()                                            # the houses' looks follow; a plot under it stays empty
		show_now(placed)
	else:
		refresh(false)
	if BuildLive.on() and Founding.is_site(placed) and not bool(placed.site.get("boat", false)) and site_connected(placed):
		found_ask(placed)                                        # O11 step 6: its first load leaves today, and is there in the evening
	return ""


## B4: the founded town whose well is near enough for a second well at `at` (on the same island): {} or
## {"index", "town", "dist"}.
func second_town(at: Vector2) -> Dictionary:
	return Towns.second_for(at, services, func(a: Vector2, b: Vector2) -> bool: return Island.which(a.x, a.y) == Island.which(b.x, b.y))


## Is this placed thing a whole building with its own footprint (B1's piazza-scene buildings,
## F4's Blender-made ones)? They keep clear of other placed things and want fairly level ground.
## Issue 14: the place tool's ghost follows the mouse: where a click would put the building, and
## whether it can go there (a dry run of place_service; nothing changes). Worked out again only
## when the mouse has moved a little or the building was turned.
func _update_ghost() -> void:
	if PressYard.as_use(place_kind) != "":                  # O2: a house is chosen, nothing is put on the ground
		_ghost = {}
		press_hover(house_under(_mouse_at))
		return
	if Towns.is_piazzetta(place_kind) or place_kind in ["pier", "breakwall", "quay"]:   # B1, H1, L4, Q1: drawn, not placed: it has no ghost
		_ghost = {}
		return
	var spot := place_spot(place_kind, _hover)
	if not _ghost.is_empty() and str(_ghost.kind) == place_kind and int(_ghost.turn) == place_turn and (_ghost.hover as Vector2).distance_to(_hover) < float(Play.cfg.get("place", {}).get("ghost_step", 0.4)):
		return
	dry_at = spot
	well_spot = false
	dry_stand = {}
	dry_way = Vector2.ZERO
	var why := place_service(place_kind, spot, false, true)
	_ghost = {"kind": place_kind, "at": dry_at, "turn": place_turn, "why": why, "hover": _hover}
	if not dry_stand.is_empty():
		_ghost["own_stand"] = dry_stand
	if place_kind == "dockhouse" and dry_dir != Vector2.ZERO:   # H3: its footprint on the pier
		_ghost["dir"] = dry_dir
		_ghost["level"] = PlaceRules.picked(place_kind)
	if not dry_quay.is_empty():                              # KA9
		_ghost["face"] = dry_quay.face
		_ghost["deck_y"] = float(dry_quay.quay.y_deck)
	elif faces_lane(place_kind) and not is_nan(place_face) and dry_at.distance_to(_face_spot) < 0.01:
		_ghost["face"] = place_face
	_ghost["town"] = dry_payer                               # PL1
	_ghost["footing"] = dry_footing
	if PlaceRules.most(place_kind) > 1 and dry_way != Vector2.ZERO:
		_ghost["way"] = dry_way
	note = why if why != "" else "Click to build here: %s." % PlaceRules.price_words(place_kind, PlaceRules.picked(place_kind), dry_footing)   # overnight 4: the cost, where it can go
	if why == "" and not dry_quay.is_empty() and OnQuay.warning(self, place_kind, dry_quay.quay) != "":
		note = OnQuay.warning(self, place_kind, dry_quay.quay) + " " + note
	if well_spot and second_town(dry_at).is_empty() and Founding.by_well(place_kind):   # N37c: what a new town wants at this very spot
		var wants := Founding.price_words(level_cost(dry_at))
		note = str(Founding.cfg().words.here) % wants if why == "" else why + " " + str(Founding.cfg().words.there) % wants
	if place_kind == "slipway" and why == "" and ramp_joins_on() and hill:   # W2: will it join?
		var snap := shore_snap(spot)
		if snap.ok:
			snap.at = dry_at                                       # (KA5: its place, as just worked out)
			var way := ramp_join_at(snap.at, snap.dir)
			var jk := str(way.get("kind", "ground"))
			_ghost["joins"] = way
			_ghost["ramp"] = [snap.at, snap.dir]
			note = str(RampJoin.cfg().words[jk]) + " " + note
	if game_ui:
		game_ui.update.call_deferred()


## FS1: the same, and snug: it slides a little along the lane (or, away from lanes, over open ground) to stand against a house, a building or a quay beside it.
func place_spot(kind: String, at: Vector2) -> Vector2:
	var spot := _place_spot(kind, at)
	var S: Dictionary = Households.cfg.services.get(kind, {})
	if not gaps().round.cfg.kinds.has(kind) or not S.has("half") or dry_quay_under(kind, at):
		return spot
	var face := place_face
	var turn := place_turn if can_turn(kind) else 0
	var own := func(q: Vector2) -> Array:
		return service_keep(kind, q, 0.0, turn) if is_nan(face) else service_shape({"kind": kind, "at": q, "face": face, "turn": turn})
	var way := Vector2.ZERO
	if plots.lines.size() > 0:
		var n := plots.nearest(at)
		if n.path >= 0 and float(n.dist) <= float(Play.cfg.get("place", {}).get("snap_m", 6.0)) and at.distance_to(n.point) > 0.01:
			way = (at - (n.point as Vector2)).normalized().orthogonal()
	var go: Vector2 = gaps().round.slide(spot, way, own)
	if go == Vector2.ZERO:
		return spot
	if way == Vector2.ZERO:
		return spot + go
	var there := _place_spot(kind, at + go)                       # (the lane may bend: it is put against it again there)
	face = place_face
	if gaps().round.free_at(there, own):
		return there
	return _place_spot(kind, at)


func dry_quay_under(kind: String, at: Vector2) -> bool:
	return not OnQuay.under(self, kind, at).is_empty()


## Issue 14: where a click with the Build tool puts a whole building: next to the nearest lane if
## one is within snap metres (its side against the lane's edge), else where the mouse is.
func _place_spot(kind: String, at: Vector2) -> Vector2:
	var S: Dictionary = Households.cfg.services.get(kind, {})
	var P: Dictionary = Play.cfg.get("place", {})
	place_face = NAN
	var facing := faces_lane(kind)
	if not OnQuay.under(self, kind, at).is_empty():           # KA9: place_service finds its spot on a quay
		return at
	if not (S.has("half") or facing) or Towns.is_well(kind) or bool(S.get("shore", false)) or plots.lines.is_empty():
		return at
	var n := plots.nearest(at)
	if n.path < 0 or float(n.dist) > float(P.get("snap_m", 6.0)):
		return at
	var q: Vector2 = n.point
	var dir := at - q
	if dir.length() < 0.01:
		return at
	dir = dir.normalized()
	var t := place_turn if can_turn(kind) else 0
	if facing:
		# R8: turned to the lane's own angle there, door towards it; R / T add quarter turns to that
		var d: Array = S.get("door", [0, 1])
		var yaw0 := atan2(-dir.x, -dir.y) - atan2(float(d[0]), float(d[1]))
		var yaw := yaw0 + t * PI * 0.5
		var hf := svc_half(kind)
		var deep := absf(dir.dot(Vector2(cos(yaw), -sin(yaw)))) * float(hf[0]) + absf(dir.dot(Vector2(sin(yaw), cos(yaw)))) * float(hf[1])
		place_face = yaw0
		_face_spot = q + dir * (plots.half_w + float(P.get("snap_gap", 0.6)) + deep)
		var s := {"kind": kind, "at": _face_spot, "face": yaw0, "turn": t}
		if hill and Stands.knows(s):                              # N26: on a slope room for the terrace before its door, as far as there is some
			_face_spot = Stands.set_back(self, s, dir, float(P.get("snap_gap", 0.6)))
		return _face_spot
	var hx := float(S.half[t % 2])
	var hz := float(S.half[(t + 1) % 2])
	var reach := absf(dir.x) * hx + absf(dir.y) * hz            # how far the footprint reaches towards the lane
	return q + dir * (plots.half_w + float(P.get("snap_gap", 0.6)) + reach)


static func whole_building(kind: String) -> bool:
	var S: Dictionary = Households.cfg.services.get(kind, {})
	return S.has("building") or bool(S.get("own_base", false)) or bool(S.get("whole", false))   # M1: `whole` = a model that follows the slope rule with the game's own base under it


## The approved plots with no house yet that a placed thing's kept-clear square would take (F3).
func approved_under(sq: Array) -> Array:
	var out := []
	for h in _usable:
		if h.kind != "annex" and Plots._overlap(h.poly, sq) and Play.is_approved(h):
			out.append(h)
	return out


## The named places of this ground, for naming towns (F1): [{"at", "label"}].
func _named_places() -> Array:
	var out := []
	if land == "island" and Island.ready():
		for st in Island.sites():                             # every island's coves (J2)
			out.append({"at": st.at, "label": str(st.town_name)})
	return out


## Placed things are kept while the scene is reloaded (a change of lighting, crookedness or
## colours rebuilds it), for the ground they were placed on.
func _save_services() -> void:
	if SaltPans.know(services) and terrace_view != null and is_instance_valid(terrace_view.main):   # O14: their icon on the map from far off
		terrace_view.main.terrace_icons()
	saved_services = []
	for s in services:
		var keep := {"land": land, "kind": s.kind, "at": s.at, "off": s.get("off", [])}
		for k in s:                                           # v1.141: every detail that can be written (was: dir, level, town, site)
			if not keep.has(k):
				var c: Variant = SaveGame._clean(s[k])
				if c != null:
					keep[k] = c
		saved_services.append(keep)


## Materials for kit pieces used by services (the shrine): its stone; other slots keep the
## model's own colours.
func _service_km() -> Dictionary:
	if not mats.has("service_stone"):
		var sm := StandardMaterial3D.new()
		sm.vertex_color_use_as_albedo = true
		sm.albedo_color = Color(0.72, 0.69, 0.63)
		sm.roughness = 0.9
		mats["service_stone"] = sm
	return {"Stone": mats["service_stone"]}


## The number in `services` of the placed thing nearest a spot, if one is within reach of the click (-1 = none). that (if given) = this very one
## (D3: a quay's panel took away the pier that starts from it, if that began near its middle).
func placed_at(at: Vector2, that := {}) -> int:
	var best := -1
	var bd := 3.0
	for i in services.size():
		if not that.is_empty():
			if is_same(services[i], that):
				best = i
			continue
		var d: float = (services[i].at as Vector2).distance_to(at)
		if str(services[i].kind) == "dockhouse" and services[i].has("dir") and Plots._inside(dockhouse_rect(services[i]), at):   # H3: anywhere on it
			d = 0.0
		if str(services[i].kind) == "pier":                      # H1: anywhere on its deck
			d = minf(d, Piers.dist(Piers.line_of(services[i], dock_length() - Piers.head()), at) + 1.0)
		if str(services[i].kind) == "breakwall" and services[i].has("pts"):   # L4: anywhere on it
			d = minf(d, Breakwall.dist(services[i].pts, at))
		if services[i].has("on_quay") and Plots._inside(service_shape(services[i]), at):   # KA9: before the quay it stands on
			d = minf(d, 1.0)
		if str(services[i].kind) == "quay" and services[i].has("poly"):   # Q1: anywhere on it, but what stands on it first
			d = 2.9 if Quay.away(services[i].poly, at) <= 0.0 else 9.0
		if services[i].has("pools"):                             # O14: anywhere on them
			d = 2.8 if SaltPans.covers(services[i], at) else 9.0
		if d < bd:
			bd = d
			best = i
	return best


## Why the placed thing number `i` cannot be deleted now, in words ("" = it can).
func cannot_remove(i: int) -> String:
	var gone: Dictionary = services[i]
	var why := Towns.remove_check(i, services)
	if why == "" and str(gone.kind) in ["dock", "pier"]:       # H1: not while a pier leaves from it
		var mine := Piers.line_of(gone, dock_length() - Piers.head())
		for o in services:
			if o != gone and str(o.kind) == "pier" and str(o.get("from", "shore")) == "pier" and Piers.dist(mine, o.at) <= float(Piers.cfg.joined_within):
				why = "Delete the pier that starts from it first."
			if str(o.kind) == "dockhouse" and str(o.get("on", "")) == "pier" and Piers.dist(mine, o.at) <= float(Piers.cfg.joined_within):   # H3
				why = "Delete the dockhouse that stands on it first."
	if why != "":
		return why
	var gt := int(gone.get("town", 0))
	if Towns.is_well(str(gone.kind)) and not gone.has("site"):   # F1: a town with people or buildings keeps its well
		if Play.families(gt) > 0 or services.any(func(s): return s != gone and int(s.get("town", 0)) == gt):
			return "A town's well cannot be deleted while families live there or its buildings stand."
	if Towns.is_piazzetta(str(gone.kind)):                     # B1: not while stalls stand on it
		for o in services:
			if o != gone and Towns.is_stall(str(o.kind)) and Towns.on_piazza(gone.at, o.at):
				return "Delete its stalls first: a piazzetta cannot go while stalls stand on it."
	if str(gone.kind) == "breakwall" and gone.has("pts") and not gone.has("site") and breakwalls().holds(gone) != "":   # BW1: not while a pier starts from it
		return breakwalls().holds(gone)
	if str(gone.kind) == "quay" and quays().holds(gone) != "":   # Q1
		return str(Quay.cfg.words.stands) % quays().holds(gone)
	return ""


## N32: delete the placed thing at a spot, as the player asks for it: with one question first for what is dear or a town cannot do without
## (ui.json ask.kinds). True if there was something to delete there. `after` is called once it is gone.
func ask_remove(at: Vector2, that := {}, after := Callable()) -> bool:
	var i := placed_at(at, that)
	if i < 0:
		return false
	var s: Dictionary = services[i]
	var go := func():
		if remove_service(s.at, s) and after.is_valid():
			after.call()
	if cannot_remove(i) != "" or game_ui == null or not (GameUI.cfg.ask.kinds as Array).has(str(s.kind)):
		go.call()                                                # (one that cannot go says why, without a question)
		return true
	var A: Dictionary = GameUI.cfg.ask
	var nm := str(Households.cfg.services[s.kind].name)
	AskBox.open(game_ui, str(A.delete_title) % nm, str(A.delete_words) % _back_words(s), [{"words": A.delete_yes}, {"words": A.delete_no}], func(n: int):
		if n == 0:
			go.call())
	return true


## Delete the service nearest a spot, if one is within reach of the click. True if one went. that (if given) = this very one.
func remove_service(at: Vector2, that := {}) -> bool:
	var best := placed_at(at, that)
	if best < 0:
		return false
	var why := cannot_remove(best)
	if why != "":
		note = why
		if game_ui:
			game_ui.toast(why)
		return false
	var gone: Dictionary = services[best]
	var gt := int(gone.get("town", 0))
	if str(gone.kind) == Cisterns.KIND:
		_drop_cottages(gone)
	var sq := service_shape(gone, float(Households.cfg.services.clear))
	if gone.has("site"):                                     # O11 step 6: what is set aside for it is free again, what is on its way or lies there comes back by carrier
		BuildLive.call_off(self, str((gone.site as Dictionary).get("key", "")))
	if HarbourSite.is_one(gone):                            # W1: the usual share of what was put in so far
		var sb := Towns.book(gt)
		var sback := HarbourSite.back(gone.site, float(Coin.cfg.refund_share))
		var parts := Origins.take(Origins.heap(gone.site), int(sback.stone))
		for g in HarbourSite.GOODS:
			Stock.put(sb, g, int(sback[g]), "back", parts)
			if int(sback[g]) > 0:
				Records.note(int(sb.id), g, "back", int(sback[g]))
		sb.purse = int(sb.purse) + int(sback.coin)
		if int(sback.coin) > 0:
			Records.note(int(sb.id), "coin", "back", int(sback.coin))
		note = "Gave the %s up: %s came back." % [str(Households.cfg.services[gone.kind].name), Piers.price(sback) if Piers.price(sback) != "free" else "nothing"]
	elif gone.has("site"):                                  # what was carried there goes back to the town that sent it
		if Towns.is_well(str(gone.kind)):                      # N37: and so do the loads on their way there: its routes are over
			for r in Routes.list.duplicate():
				if int(r.to) == gt:
					end_route(r)
		var fb := Towns.book(int(gone.site.get("from", 0)))
		fb.purse = int(fb.purse) + int(gone.site.coin)
		Stock.put(fb, "stone", int(gone.site.stone), "back", Origins.heap(gone.site))   # M1: it comes back as what it was
		Records.note(int(fb.id), "coin", "back", int(gone.site.coin))
		Records.note(int(fb.id), "stone", "back", int(gone.site.stone))
		Coin.refund(str(gone.kind), int(gone.site.get("from", 0)))
	elif str(gone.kind) == "quay":                          # Q1: part of its stone and coin comes back
		var qb := Towns.book(gt)
		var qback := Quay.back(gone.get("paid", {}), float(Coin.cfg.refund_share))
		Stock.put(qb, "stone", int(qback.stone), "back")
		qb.purse = int(qb.purse) + int(qback.coin)
		if int(qback.stone) > 0:
			Origins.gain(qb, str(qb.get("stone_origin", "plain")), int(qback.stone))
		Records.note(int(qb.id), "stone", "back", int(qback.stone))
		Records.note(int(qb.id), "coin", "back", int(qback.coin))
		note = str(Quay.cfg.words.back) % [int(qback.stone), int(qback.coin)]
	elif str(gone.kind) == "breakwall":                     # L4: part of its stone comes back
		var wb := Towns.book(gt)
		var wback := Breakwall.back(gone.get("paid", {}), float(Coin.cfg.refund_share))
		Stock.put(wb, "stone", int(wback.stone), "back")
		if int(wback.stone) > 0:
			Origins.gain(wb, str(wb.get("stone_origin", "plain")), int(wback.stone))
		Records.note(int(wb.id), "stone", "back", int(wback.stone))
		note = str(Breakwall.cfg.words.back) % int(wback.stone)
	elif str(gone.kind) == "pier":                          # H1: part of its wood and stone comes back
		var pb2 := Towns.book(gt)
		var back := Piers.back(gone.get("paid", {}), float(Coin.cfg.refund_share))
		Stock.put(pb2, "wood", int(back.wood), "back")
		Stock.put(pb2, "stone", int(back.stone), "back")
		pb2.purse = int(pb2.purse) + int(back.coin)
		if int(back.stone) > 0:
			Origins.gain(pb2, str(pb2.get("stone_origin", "plain")), int(back.stone))
		Records.note(int(pb2.id), "wood", "back", int(back.wood))
		Records.note(int(pb2.id), "stone", "back", int(back.stone))
		note = "Deleted the pier: %s came back." % Piers.price(back)
	else:
		Coin.refund(str(gone.kind), gt)                       # part of its price comes back to its town (v1.60)
	LastActs.did("deleted: " + str(gone.kind), gone.at)
	_place_gone(best)                                         # K3: the goods and loads of the later places move up with them
	services.remove_at(best)
	if str(gone.kind) == "quay":
		quays().forget()
		quays_changed()
	if str(gone.kind) in ["breakwall", "pier"]:                # L4: boats may sail where it stood
		_pier_sig = "-"
		_sync_pier_blocks()
	if Towns.is_well(str(gone.kind)):
		Towns.close_book(gt)
		Records.drop(gt)
		for i in Play.approved.size():                          # plots approved for it go to whichever town is nearest now
			if i < Play.approved_town.size() and int(Play.approved_town[i]) == gt:
				Play.approved_town[i] = owner_town(Play.approved[i], true)
	_save_services()
	refresh(false)                                             # a plot it stood on can be built again
	return true


# ---- B1 (v1.186): piazzettas, small squares the player draws ----


## Whether a piazzetta may be built on this outline, whose town it would be, and what it costs:
## {"why": "" or the reason, "poly", "at", "area", "town", "coin", "stone", "level_stone", "pad_y"}.
func piazzetta_plan(poly: PackedVector2Array) -> Dictionary:
	Towns.ready()
	Households.ready()
	var Z: Dictionary = Towns.cfg.piazzetta
	var out := {"why": "", "poly": poly, "coin": int(Z.coin), "stone": 0, "level_stone": 0, "town": Towns.active}
	if not bool(Z.get("on", true)):
		out.why = "Piazzettas are switched off (Test tools)."
		return out
	if poly.size() != 4:
		out.why = "Click two corners of one side, then how deep it goes."
		return out
	var w := poly[0].distance_to(poly[1])
	var d := poly[1].distance_to(poly[2])
	var at := (poly[0] + poly[1] + poly[2] + poly[3]) * 0.25
	out["at"] = at
	out["area"] = w * d
	if minf(w, d) < float(Z.side_min) - 0.01:
		out.why = "A piazzetta is at least %d m on each side." % int(Z.side_min)
		return out
	if Towns.wells(services).is_empty():
		out.why = "Found a town first: a piazzetta belongs to a town."
		return out
	var clear := float(Households.cfg.services.clear)
	var grown := PiazzaShape.grown(poly, clear)
	var lo := INF
	var hi := -INF
	for i in 4:                                                # the ground under it: corners, the middles of its sides, its middle
		for q in [poly[i], (poly[i] + poly[(i + 1) % 4]) * 0.5, at]:
			var gy := height_raw(q.x, q.y) if hill else 0.0
			lo = minf(lo, gy)
			hi = maxf(hi, gy)
	if hill and lo < float(Z.sea_above):
		out.why = "Part of it would be in the sea."
		return out
	if hill and hi - lo > float(Z.drop_max):
		out.why = "The ground falls %.0f m across it: too steep to level (at most %d m)." % [hi - lo, int(Z.drop_max)]
		return out
	for h in plots.houses:                                     # never over a house or an approved plot (issue 12, R1)
		if (h.has("pid") or h.has("of_pid")) and Plots._overlap(h.poly, Array(grown)):
			out.why = "A house or an approved plot stands there: a piazzetta goes beside houses, never over them."
			return out
	out.why = site_under("piazzetta", at, Vector2.ZERO, Array(grown))   # W1: nor on the ground of a quay still being built
	if out.why != "":
		return out
	for o in services:
		if Plots._overlap(service_shape(o, clear), Array(poly)):
			out.why = "Too close to the %s." % ("piazza" if Towns.is_well(str(o.kind)) else str(Households.cfg.services.get(str(o.kind), {}).get("name", o.kind)))
			return out
	var LP: Dictionary = plots.cfg.get("lane", {}).get("paving", {}) if not plots.cfg.is_empty() else {}
	var inner := PiazzaShape.grown(poly, -float(LP.get("edge", 1.0)) - plots.half_w)
	if inner.size() >= 3:
		for ln in plots.lines:
			for piece in Geometry2D.intersect_polyline_with_polygon(ln.pts, inner):
				var run := 0.0
				for i in piece.size() - 1:
					run += piece[i].distance_to(piece[i + 1])
				if run >= float(LP.get("least", 1.0)):
					out.why = "A lane runs across it. Draw it beside the lane, or up to the lane's edge."
					return out
	var tid := owner_town(at)
	if not bool(Towns.book(tid).founded):
		tid = 0
	out.town = tid
	out.stone = int(ceil(float(out.area) / 100.0 * float(Z.stone_per_100m2)))
	if hill:                                                   # the levelling, as the main piazza: the stone the slope asks for
		var key := Towns._rkey(at)
		var had = Towns.shapes.get(key)
		var had_r = Towns.well_r.get(key)
		Towns.shapes[key] = poly
		Towns.well_r[key] = sqrt(float(out.area) / PI)
		var hs := level_heights(at)
		out["pad_y"] = Levelling.default_y(hs)
		out.level_stone = Levelling.cost(hs, float(out.pad_y))
		if had == null:
			Towns.shapes.erase(key)
		else:
			Towns.shapes[key] = had
		if had_r == null:
			Towns.well_r.erase(key)
		else:
			Towns.well_r[key] = had_r
	var b := Towns.book(tid)
	var nm := str(b.name) if str(b.name) != "" else "the town"
	if int(out.coin) > int(b.purse):
		out.why = "It costs %d coin and %s has %d." % [int(out.coin), nm, int(b.purse)]
	elif int(out.stone) + int(out.level_stone) > int(b.stock.get("stone", 0)):
		out.why = "It takes %d stone (%d to pave it, %d to level the slope) and %s has %d." % [int(out.stone) + int(out.level_stone), int(out.stone), int(out.level_stone), nm, int(b.stock.get("stone", 0))]
	return out


## The price in words: "20 coin + 5 stone (2 of it to level the slope)".
static func piazzetta_price(plan: Dictionary) -> String:
	var st := int(plan.get("stone", 0)) + int(plan.get("level_stone", 0))
	var t := "%d coin" % int(plan.get("coin", 0))
	if st > 0:
		t += " + %d stone" % st
		if int(plan.get("level_stone", 0)) > 0:
			t += " (%d of it to level the slope)" % int(plan.level_stone)
	return t


## Build a piazzetta on this outline: paid for by its town, levelled, walled and paved by the next
## refresh, and the plots replanned round it (built houses stay as they are). "" or why not.
func place_piazzetta(poly: PackedVector2Array) -> String:
	var plan := piazzetta_plan(poly)
	if str(plan.why) != "":
		return str(plan.why)
	var at: Vector2 = plan.at
	var tid := int(plan.town)
	var placed := {"kind": str(Towns.cfg.piazzetta.kind), "at": at, "y": height(at.x, at.y) if hill else 0.0, "town": tid,
		"piazza_poly": poly, "piazza_base": poly.duplicate(), "piazza_area": float(plan.area), "piazza_r": sqrt(float(plan.area) / PI)}
	if plan.has("pad_y"):
		placed["pad_y"] = float(plan.pad_y)
		placed.y = float(plan.pad_y)
	var b := Towns.book(tid)
	var st := int(plan.stone) + int(plan.level_stone)
	b.purse = int(b.purse) - int(plan.coin)
	Records.note(int(b.id), "coin", "building", int(plan.coin))
	if st > 0:
		Stock.take(b, "stone", st, "building", true)
		Records.note(int(b.id), "stone", "building", st)
	placed["paid"] = {"coin": int(plan.coin), "stone": st}
	services.append(placed)
	LastActs.did("built: piazzetta", at)
	_save_services()
	refresh(true)
	return ""


# ---- Plan H1 (v1.198): piers drawn like paths. Rules in scripts/piers.gd ----


## B5: give up the corners clicked so far and start the piazzetta again. False when none was begun.
func piazzetta_again() -> bool:
	if tool != "place" or not Towns.is_piazzetta(place_kind) or pz_pts.is_empty():
		return false
	pz_pts = []
	pz_keep = true
	note = "Started again. Piazzetta: click one corner."
	_draw_preview()
	_status()
	return true


func _piazzetta_click() -> void:
	if pz_pts.size() < 2:
		if pz_pts.size() == 1 and (pz_pts[0] as Vector2).distance_to(_hover) < 0.5:
			return
		pz_pts.append(_hover)
		pz_keep = false
		note = "Now click the other end of that side." if pz_pts.size() == 1 else "Now click how deep it goes."
	else:
		var why := place_piazzetta(piazzetta_rect(pz_pts[0], pz_pts[1], _hover))
		pz_pts = []
		pz_keep = true
		note = why if why != "" else "Built a piazzetta. Stalls can stand on it."
		if why != "" and game_ui:
			game_ui.toast(why)
	_draw_preview()
	_status()


var place_face := NAN                       # R8: the facing place_spot last worked out (radians), or NAN
var _face_spot := Vector2.INF
var place_turn := 0                         # issue 14: quarter turns for the next building placed (R / T)
var dry_dir := Vector2.ZERO                 # H3: the way a dockhouse on a pier would run, from the last dry run
var well_spot := false                       # N37c: that run found the ground right for a well
var dry_quay := {}                          # KA9: and how it would stand on a quay there (OnQuay.fit)
var _quay_asked := Vector2.INF              # ... for a click at this spot
var dry_stand := {}                         # N26: and what it would stand on there (Stands.plan)
var _stands_at := {}                        # N26: the middle of each building on a terrace -> it, for who walks there
var dry_at := Vector2.ZERO                  # issue 14: where the last dry run of place_service put the thing
var track_tick := 0                         # goes up when the town's day was worked out again
var map_icon_query := Callable()            # overnight 5: (screen spot) -> the name of the map icon there (main.gd)


# ---------------------------------------------------------------- the hillside (v1.22)
#
# The plots are still worked out on the map (plots.gd knows nothing about height). Here the
# result is set on the ground: lanes follow it, each house gets a level floor at the height of
# the lane at its door, and a rubble base carries it down to the ground on the downhill side.


static func forget_heights() -> void:
	keep_heights = false
	_heights = {}


## K7: the player has built a wall or taken one away, and the ground inside `r` has another height. A wall keeps off everything that stands, so nothing is
## worked out anew; only where it is right beside a lane, a house or something placed, what is drawn at the edge of those is drawn again (over the next
## pictures). Who is walking there gets his heights again.
func on_new_ground(r: Rect2) -> void:
	if cart_shade != null and cart_shade.visible:             # N20: the shading follows while the Cart road tool is in hand
		_cart_shade_show()
	var walk := r.grow(float(Households.cfg.effort.max_off_lane) + 1.0)
	var by := r.grow(2.0)
	var placed: bool = services.any(func(s): return by.grow(8.0).has_point(s.at)) or Levelling.stands.any(func(q): return by.grow(float(q.r) + 2.0).has_point(q.at))   # (N26: its terrace)
	placed = placed or gaps().round.pads().any(func(q): return by.grow(float(q.r) + 2.0).has_point(q.at))      # (FS1: the ground round it)
	var near: bool = placed or plots.houses.any(func(h): return by.grow(6.0).has_point(h.m))
	var way := false
	for L in plots.lines:
		for p in L.pts:
			if walk.has_point(p):
				way = true
				near = near or by.has_point(p)
		if near and way:
			break
	if way:                                                   # over open ground beside a lane a cart may meet the wall now: the walking map asks how steep it is again. Working that out
		_walk_due = true                                      # takes 0.4 s in a late town: it is done with the next change of the town, which has to work out as much anyway, not at the click
		if movers:                                            # who is on his way gets the heights of his steps again
			movers.dirty = true
		if live_view != null:
			live_view._sig_ways = ""
	if near:
		walls_near += 1
		# Behind what is still waiting to be drawn, if anything is. The houses themselves are not among it: a wall never touches one.
		_steps.append([func():
			_lane_heights()
			_f2_begin()                                       # (what each step below is drawn from, asked again)
			var since := pace.drops()
			await _cut_out()                                  # KA3: the earth beside a lane goes up to the ground as it is now
			if since != pace.drops():                         # O4: the town has changed meanwhile: that change draws it all
				return
			if banks.made > 0 and not after_parts.is_empty():
				(after_parts[0] as Callable).call()            # (and the gravel there: the trodden ground)
			var todo := [
				[func(): _draw_empty(), "houses", "empty plots"],     # (a plot he has not approved may be built over: its outline lies on the new ground)
				[func():
					if not _f2_skip("lanes", _f2_key_lanes()):
						await _draw_lanes(), "lanes"],
				[func():
					if not _f2_skip("yards", _f2_key_yards()):
						await _draw_yards(), "yards"],
				[func(): await _draw_house_feet(), "houses", "grass at the walls"],
				[func():
					if not _f2_skip("life", _f2_key_life()):
						await _draw_life(), "town life", "yard things"]]
			if placed:
				todo.append([func():
					if not _f2_skip("buildings", _f2_key_buildings()):
						await services_changed(), "buildings"])
			for i in todo.size():
				_steps.insert(1 + i, todo[i]), "lanes", "a wall beside the town"])
		if not (spread and _frames_up > 5):
			finish_steps()


## The height of every lane's surface along its length. A lane is level from side to side, at the height of the highest ground under it (so it never
## sinks into the hill; on the low side a retaining wall is drawn), and comes level to what it joins: scripts/lane_heights.gd (KA3).
var _lane_ys_key := 0
var lane_ys_own := []                       # R2: the same as they would be without the ramps they come up to
var lane_ys_floor := []                     # KA3: the lanes' heights as they were before KA3 (_lane_heights_floor): _floor_today() alone reads them
func _lane_heights() -> void:
	if old_town() and lane_ys.size() == plots.lines.size():
		return
	var feet_ := ramps().lane_feet()                          # R2
	var A := outlines()
	var key := hash([plots.lines, Levelling.pads, hill, plots.half_w, feet_, walls_near, _outlines_key, Ramps.version])      # v1.274: only again when a lane or a levelled piazza changes
	if key == _lane_ys_key and lane_ys.size() == plots.lines.size() and not _f2_checking:
		return
	_lane_ys_key = key
	lane_tilt = {}
	lane_slid = {}
	lane_ys_floor = _lane_heights_floor(feet_)
	if not hill:
		lane_ys = lane_ys_floor
		lane_ys_own = lane_ys
		return
	var H := LaneHeights.find(self, A, feet_)
	lane_ys_own = H.ys
	lane_tilt = H.tilt
	lane_slid = H.slid
	lane_ys = _led_to_ramps(H.ys, feet_, lane_tilt)


## KA3: what lies where, for the lanes' heights: the first half of meets(), which needs none.
var _outlines: Meets = null
var _outlines_key := 0
func outlines() -> Meets:
	var key := Meets.key_of(self)
	if _outlines == null or key != _outlines_key:
		_outlines_key = key
		var _fn := FreezeLog.now()
		_outlines = Meets.new(self)
		FreezeLog.fine("record of outlines", _fn)
	return _outlines


## KA3: the record of every place where two things people walk on meet (scripts/meets.gd), as the town is now. A drawing step that waits between frames
## holds on to the one it began with. From the main thread only.
var _meets: Meets = null
var _meets_key := 0
func meets() -> Meets:
	assert(OS.get_thread_caller_id() == OS.get_main_thread_id(), "the record of meetings is asked from the main thread only")
	if old_town() and _meets != null:
		return _meets
	_lane_heights()
	outlines()
	var key := hash([_outlines_key, _lane_ys_key, hash(lane_ys), Ramps.version, _lanes_open(), _standing_no])
	if _meets == null or key != _meets_key:
		_meets_key = key
		var _fn := FreezeLog.now()
		_meets = Meets.new(self)
		FreezeLog.fine("record of meetings", _fn)
		if edge_memo[0].size() > _meets.surf.size():                # (not at every record: a redraw makes two or three before all edges are asked for, and forgot them each time)
			edge_memo = [{}, edge_memo[0]]
	return _meets


## KA3: the same sum as before KA3, word for word, for the floors of the houses alone (_floors): a floor is worked out anew from the lanes at every
## rebuild, and a house that stands never moves, whatever the lanes in front of it do.
func _lane_heights_floor(feet_: Array) -> Array:
	var ys_all := []
	var hw := plots.half_w
	for ln in plots.lines:
		var pts: PackedVector2Array = ln.pts
		var nrm: PackedVector2Array = ln.nrm
		var raw := PackedFloat32Array()
		var led := false                                          # R2 (try 2): one that is led to a ramp's foot runs beside the piazza at the ground's height, and does not climb to its paving where only its edge touches it
		for F in feet_:
			led = led or not ln.closed and pts.size() > 2 and minf(pts[0].distance_to(F[0]), pts[pts.size() - 1].distance_to(F[0])) < float(Ramps.cfg.open.led)
		var is_cart := bool(ln.get("cart", false))               # carts plan D1: a cart road rides the ground along its middle, smoothed over about 5 m
		for i in pts.size():
			var a := pts[i] - nrm[i] * hw
			var b := pts[i] + nrm[i] * hw
			if led and not is_cart and not _on_pad(pts[i]) and (_on_pad(a) or _on_pad(b)):
				raw.append(maxf(height(pts[i].x, pts[i].y), maxf(height_raw(a.x, a.y), height_raw(b.x, b.y))))
				continue
			raw.append(height(pts[i].x, pts[i].y) if is_cart else maxf(height(pts[i].x, pts[i].y), maxf(height(a.x, a.y), height(b.x, b.y))))
		var ys := PackedFloat32Array()
		var n := raw.size()
		var reach := 5 if is_cart else 3
		for i in n:
			var sum := 0.0
			var cnt := 0
			for j in range(i - reach, i + reach + 1):
				var jj := posmod(j, n - 1) if ln.closed else j
				if jj >= 0 and jj < n:
					sum += raw[jj]
					cnt += 1
			ys.append(sum / cnt if hill else 0.0)
		ys_all.append(ys)
	# where lanes meet, the joining lane takes the height of the lane it joins
	if hill:
		for li in plots.lines.size():
			var pts: PackedVector2Array = plots.lines[li].pts
			if plots.lines[li].closed or pts.size() < 8:
				continue
			for at_end in [false, true]:
				var e := pts[pts.size() - 1] if at_end else pts[0]
				var best := -1
				var bi := 0
				var bd := 1.6
				for lj in plots.lines.size():
					if lj == li:
						continue
					var q: PackedVector2Array = plots.lines[lj].pts
					for k in q.size():
						if q[k].distance_to(e) < bd:
							bd = q[k].distance_to(e)
							best = lj
							bi = k
				if best < 0:
					continue
				var want: float = ys_all[best][bi]
				var ys: PackedFloat32Array = ys_all[li]
				var n := ys.size()
				var blend := mini(12, n - 1)                 # eased in over 6 m
				for k in blend + 1:
					var idx := (n - 1 - k) if at_end else k
					var f := 1.0 - float(k) / blend
					f = f * f * (3.0 - 2.0 * f)
					ys[idx] = lerpf(ys[idx], want, f)
				ys_all[li] = ys
	return _led_to_ramps(ys_all, feet_, {})


## R2 (try 2): a lane that ends at a ramp's foot comes up to it, not the ramp to the lane. The heights with that; `tilts` gets how such a lane lies aslant.
func _led_to_ramps(ys_all: Array, feet_: Array, tilts: Dictionary, lines := plots.lines) -> Array:
	if not hill or feet_.is_empty():
		return ys_all
	var hw := plots.half_w
	ys_all = ys_all.duplicate()
	for li in lines.size():
		var pts: PackedVector2Array = lines[li].pts
		if lines[li].closed or pts.size() < 3:
			continue
		for at_end in [false, true]:
			var e := pts[pts.size() - 1] if at_end else pts[0]
			for F in feet_:
				if e.distance_to(F[0]) > float(Ramps.cfg.open.led):
					continue
				var ys: PackedFloat32Array = (ys_all[li] as PackedFloat32Array).duplicate()
				var n := ys.size()
				var own := ys.duplicate()
				var y := float(F[2])
				var most := float(Ramps.cfg.open.led_grade)
				for k in n:                                            # from the foot on no steeper than a cart takes (or than it is by itself), until it is back at its own height
					var idx := (n - 1 - k) if at_end else k
					if k > 0:
						var was := idx + 1 if at_end else idx - 1
						var d := pts[idx].distance_to(pts[was])
						var by := absf(own[idx] - own[was])
						by = most * d if by <= most * d else by + float(Ramps.cfg.open.led_more) * d
						y = clampf(own[idx], y - by, y + by)
					ys[idx] = y
					if k > 0 and is_equal_approx(y, own[idx]):
						break
				for turn in 2:                                         # (rounded off where it comes back to it)
					var sharp := ys.duplicate()
					for i in range(1, n - 1):
						ys[i] = sharp[i - 1] * 0.25 + sharp[i] * 0.5 + sharp[i + 1] * 0.25 if absf(sharp[i] - own[i]) + absf(sharp[i - 1] - own[i - 1]) + absf(sharp[i + 1] - own[i + 1]) > 0.001 else sharp[i]
				ys_all[li] = ys
				var tilt: PackedFloat32Array = tilts.get(li, PackedFloat32Array())
				tilt.resize(n)
				for i in n:                                            # lower than its uphill edge wants it, it lies aslant with the ground, as the ramp's foot does; else the ground covers half of it
					var a := height_raw(pts[i].x + lines[li].nrm[i].x * hw, pts[i].y + lines[li].nrm[i].y * hw)
					var b := height_raw(pts[i].x - lines[li].nrm[i].x * hw, pts[i].y - lines[li].nrm[i].y * hw)
					var down := own[i] - ys[i]
					if down > 0.01 and not _on_pad(pts[i]):
						var slant := float(Ramps.cfg.open.tilt)
						tilt[i] = clampf((a - b) / (2.0 * hw), -slant, slant) * clampf(down / maxf(0.05, absf(a - b) * 0.5), 0.0, 1.0)
				tilts[li] = tilt
	return ys_all


## The lane surface height near a spot (the ground height if no lane is near).
func lane_y_at(p: Vector2) -> float:
	if not hill:
		return 0.0
	var ns := plots.nearest_sample(p)
	if ns[0] < 0 or ns[0] >= lane_ys.size():
		return height(p.x, p.y)
	return lane_ys[ns[0]][ns[1]]


## N9 (27 Dec 2026): the height at one end of a house's front. li = its own lane, or -1; p = before its wall there, out = the way its front looks.
## old = by the lanes' heights from before KA3 (_floor_today says for which houses).
func _door_y(li: int, p: Vector2, out: Vector2, old := false) -> float:
	var all := lane_ys_floor if old else lane_ys
	var own := []
	if li >= 0 and li < all.size():
		var pts: PackedVector2Array = plots.lines[li].pts
		var best := -1
		for k in pts.size():
			if best < 0 or pts[k].distance_squared_to(p) < pts[best].distance_squared_to(p):
				best = k
		if best >= 0:
			own = [pts[best], all[li][best]]
	var near := []
	var ns := plots.nearest_sample(p)
	if ns[0] >= 0 and ns[0] < all.size():
		near = [plots.lines[ns[0]].pts[ns[1]], all[ns[0]][ns[1]]]
	return HouseFloor.at_door(p, out, own, near, height(p.x, p.y))


func walk_y(p: Vector2) -> float:
	return maxf(stand_height(p), breakwalls().y_at(p)) if hill else 0.0


## The height of what lies there without the quays' ways and the harbour: the ground, a piazza's paving, a lane.
func paved_y(p: Vector2, lanes := true) -> float:
	var y := _ground_y(p)
	var ap := apron_y(p)                                       # KA7: the piazza's paving goes on up to the house
	if is_finite(ap):
		return ap + 0.05
	for P in Levelling.pads:                                   # (a piazza's paving is drawn 5 cm over its level, as the lanes' is)
		if y == float(P.y) and not P.has("cut") and (P.at as Vector2).distance_squared_to(p) <= float(P.r) * float(P.r):
			y += 0.05
			break
	if not lanes:                                              # (R2: where the caller has looked at them already)
		return y
	var ns := plots.nearest_sample(p)
	if ns[0] >= 0 and ns[0] < lane_ys.size() and ns[2] < plots.half_w + 0.2:
		y = maxf(y, _on_lane_y(ns[0], ns[1], p))
	return y


## The same without the breakwalls, whose slopes are worked out from it.
func stand_height(p: Vector2) -> float:
	walk_steps = false
	if not hill:
		return 0.0
	var y := quays().steps_y(p, paved_y(p))
	if Engine.get_process_frames() != _walk_frame or services.size() != _walk_n:
		_walk_look()
	for W in _walk_ramps:                                      # R2: on one its own height (a lane may lie under it), behind its head no lower than that
		if (W[0] as Rect2).has_point(p):                           # (try 3: a plain box first, so that everybody else is asked one short question)
			var r: Dictionary = W[1]
			var up := Ramps.y_at(r, p)
			y = up if up > y or up > -INF and Ramps.on(r, p) else y
	for F in _walk_flights:
		var on := p - (F[0] as Vector2)
		var d := on.dot(F[1])
		if d > -0.1 and d < float(F[2]) and absf(on.dot((F[1] as Vector2).orthogonal())) < float(F[3]):
			walk_steps = true
			y = maxf(y, float(F[4]) - (floorf(maxf(0.0, d) / float(F[5])) + 1.0) * float(F[6]))
	for s in _walk_docks:
		if (s.at as Vector2).distance_squared_to(p) > (1600.0 if str(s.kind) == "slipway" else pow(float(s._line.len) + 4.0, 2.0)):
			continue
		var d: Vector2 = s.get("dir", Vector2(1, 0))
		var out := (p - (s.at as Vector2)).dot(d)
		var side := absf((p - (s.at as Vector2)).dot(Vector2(-d.y, d.x)))
		var deck := float(harbour_cfg().deck_above_water)
		if str(s.kind) == "slipway":
			var SL: Dictionary = harbour_cfg().slipway
			if ramp_joins_on():                                    # W2: on its landing and the way behind it, which may bend
				if not (BoatRamp.on() and out > 0.0 and side < BoatRamp.half()):   # (Y6: the slope begins right at the ramp's top)
					y = maxf(y, _ramp_way_y(s, p))
				if out < 0.0:
					continue
			if out > -float(SL.get("landing_max", 8.0)) - 3.0 and out < 7.0 and side < float(SL.get("landing_half", 2.5)):
				var back := -out - float(SL.get("landing_max", 8.0))
				y = maxf(y, deck - 0.03 - maxf(0.0, out) * tan(deg_to_rad(16.7)) - maxf(0.0, back) * float(SL.get("step_rise", 0.2)) / float(SL.get("step_tread", 0.35)))
		else:                                                  # P1: on its planks, and not beside or beyond them
			y = maxf(y, FootWays.deck_y(s._line, p))
	return y


## G1: the height of a lane's paving at a spot beside its point i, as _draw_lanes lays it: sloping, or in level treads where it is steps.
func _on_lane_y(li: int, i: int, p: Vector2) -> float:
	var L: Dictionary = plots.lines[li]
	var ys: PackedFloat32Array = lane_ys[li]
	var pts: PackedVector2Array = L.pts
	if i > 0 and (i + 1 >= pts.size() or (p - pts[i]).dot(pts[i + 1] - pts[i]) < 0.0):
		i -= 1
	if i + 1 >= pts.size():
		return ys[i] + 0.05
	var aside := 0.0
	if not lane_tilt.is_empty() and lane_tilt.has(li):        # R2: aslant, where it comes up to a ramp's foot
		aside = clampf((p - pts[i]).dot(L.nrm[i]), -plots.half_w, plots.half_w) * float(lane_tilt[li][i])
	var way := pts[i + 1] - pts[i]
	var long := maxf(way.length(), 0.01)
	var t := clampf((p - pts[i]).dot(way) / (long * long), 0.0, 1.0)
	var up := ys[i + 1] - ys[i]
	if absf(up) / long > STEP_GRADE and not bool(L.get("cart", false)) and not ramps().is_ramp(li, i):
		walk_steps = true
		var n := maxi(1, ceili(absf(up) / float(LaneStone.cfg.stairs.rise))) if StoneRun.on("stone") else 1
		t = (minf(floorf(t * n), n - 1) + 0.5) / n
	return ys[i] + up * t + aside + 0.05


## G1: what walk_y looks through, gathered once a frame (it is asked for thousands of spots at a time): the piazzas' flights of steps
## [[the top, the way down, how long, half its width, the paving's height, a tread, a rise], ...], and the docks, piers and boat ramps.
var _walk_flights := []
var _walk_docks := []
var _walk_ramps := []                       # R2: the ramps from piazzas to open ground: [[the box round all it says a height for, the ramp], ...]
var _walk_frame := -1                       # the frame they were gathered in, and how many things stood then
var _walk_n := -1
func _walk_look() -> void:
	_walk_frame = Engine.get_process_frames()
	if old_town() and _walk_n == services.size():
		return
	_walk_n = services.size()
	_walk_flights = []
	_walk_docks = services.filter(func(s): return str(s.kind) in ["dock", "pier", "slipway"]).map(func(s):
		return s if str(s.kind) == "slipway" else {"kind": s.kind, "at": s.at, "dir": s.get("dir", Vector2(1, 0)), "_line": Piers.line_of(s, dock_length() - Piers.head())})
	_walk_ramps = ramps().on_ground().map(func(r): return [Ramps.box(r), r])
	var C: Dictionary = Levelling.cfg
	ramp_joins()                                               # O15: once for all piazzas
	_joins_asked = ramp_joins_on() and hill
	for s in services:
		if s.has("pad_y"):
			for st in pad_stairs(s):
				_walk_flights.append([st[2], st[3], int(st[4]) * float(C.step_tread), float(C.step_width) * 0.5, float(s.pad_y) + 0.05, float(C.step_tread), float(C.step_rise)])
	_joins_asked = false
	_walk_flights.append_array(stairs().walked())               # N5
	_walk_flights.append_array(gaps().walked())                 # N14, N15
	for at in _stands_at:                                      # N26
		var fl := Stands.flight(_stands_at[at])
		if not fl.is_empty():
			_walk_flights.append(fl)


## G1: the heights along somebody's way (`cum` = how far along each point is), for Movers.where: {"ys": one for each point, "treads":
## [how far along, height], with more points where there are steps, or []}. A curb is taken over a stride, not in a jump.
func walk_heights(path: PackedVector2Array, cum: PackedFloat32Array) -> Dictionary:
	Movers.ready()
	var every := float(Movers.cfg.tread_every)               # on steps: about half a tread
	var ys := PackedFloat32Array()
	var on := PackedByteArray()
	var any := false
	var held := quays().hold()                                # (V3)
	var ground_round = gaps().round
	var step := func(q: Vector2) -> float:                     # X2: with the steps at the houses' doors
		var y := ground_round.y_at(q, walk_y(q))                  # (FS1)
		var up := door_steps.height(q)
		if up > y:
			walk_steps = true
			return up
		return y
	for q in path:
		ys.append(step.call(q))
		on.append(1 if walk_steps else 0)
		any = any or walk_steps
	var out := {"ys": _strides(ys), "treads": []}
	if not any:
		quays().hold(held)
		return out
	var at := PackedFloat32Array()
	var hs := PackedFloat32Array()
	for i in path.size():
		at.append(cum[i])
		hs.append(ys[i])
		if i + 1 < path.size() and (on[i] == 1 or on[i + 1] == 1):
			var n := ceili((cum[i + 1] - cum[i]) / every)
			for k in range(1, n):
				at.append(lerpf(cum[i], cum[i + 1], float(k) / n))
				hs.append(step.call(path[i].lerp(path[i + 1], float(k) / n)))
	out.treads = [at, _strides(hs)]
	quays().hold(held)
	return out


static func _strides(ys: PackedFloat32Array) -> PackedFloat32Array:
	var even := ys.duplicate()
	for i in range(1, ys.size() - 1):
		even[i] = (ys[i - 1] + 2.0 * ys[i] + ys[i + 1]) * 0.25
	return even


## The paving height at a spot: lane level beside a lane, the ground elsewhere.
func _pave_y(p: Vector2) -> float:
	if not hill:
		return 0.0
	var ap := apron_y(p)                                       # (KA7)
	if is_finite(ap):
		return ap
	var ns := plots.nearest_sample(p)
	if ns[0] >= 0 and ns[0] < lane_ys.size() and ns[2] < 4.5:
		return maxf(lane_ys[ns[0]][ns[1]], height(p.x, p.y))
	return height(p.x, p.y)


## What lies before a house's front today, at the two ends of it: [the spot at its a end, the height there, the spot at its b end, the height there].
func _front_ends(h: Dictionary, old := false) -> Array:
	var a: Vector2 = h.a
	var b: Vector2 = h.b
	var w := a.distance_to(b)
	var d_in := minf(1.45, w * 0.5)
	var dir := (b - a) / maxf(w, 0.01)
	var li: int = h.get("path", -1)
	var pa := a + dir * d_in - (h.back as Vector2) * 0.5
	var pb := b - dir * d_in - (h.back as Vector2) * 0.5
	return [pa, _door_y(li, pa, -(h.back as Vector2), old), pb, _door_y(li, pb, -(h.back as Vector2), old)]   # N9: never a lane behind it


## The floor a house would be given today (what HouseFloor.GIVES names).
## KA3: a house approved before the lanes got their new heights, whose floor was never written down, gets it by the old sum, once: so nothing that stands moves.
func _floor_today(h: Dictionary) -> Dictionary:
	var F: Dictionary = Play.fixed.get(str(h.get("pid", h.get("of_pid", ""))), {})
	var e := _front_ends(h, not F.is_empty() and not F.has("floor") and not F.has("by_lane"))
	var ya: float = e[1]
	var yb: float = e[3]
	var out := {"floor_y": maxf(ya, yb), "front_rise": absf(ya - yb), "door_at": ""}
	if absf(ya - yb) > 0.15 and h.kind != "wedge":
		# which end is "first" for the kit: the left end as seen from the lane
		var ax := Vector2(cos(h.yaw), -sin(h.yaw))
		var a_is_left: bool = ((h.a as Vector2) - (h.m as Vector2)).dot(ax) < 0.0
		var a_up := ya > yb
		out.door_at = "first" if a_up == a_is_left else "last"
	return out


## N9: just before the piazza s goes up by `by` metres (or down): what each approved house's floor is worked out from today, so that _floors() can tell what went up or down
## with the piazza from what stayed. "step" = how far the paving before its door goes, for a house whose whole front stands on it. A plot with no house on it has no floor to keep.
var _floors_were := {}                     # a stored plot's name -> {"floor_y", "front_rise", "door_at", "step"}
func _floors_before(s: Dictionary, by: float) -> Dictionary:
	var out := {}
	var on := func(p: Vector2) -> bool: return Towns.on_piazza(s.at, p, float(Levelling.cfg.margin) + 0.05) and absf(height(p.x, p.y) - float(s.pad_y)) < 0.001
	for h in plots.houses:
		if h.kind == "annex" or not h.has("pid") or not Play.fixed.has(str(h.pid)):
			continue
		var e := _front_ends(h)
		var t := _floor_today(h)
		t["step"] = by if on.call(e[0]) and on.call(e[2]) else 0.0
		out[str(h.pid)] = t
	for pid in Play.fixed:
		if not out.has(str(pid)):
			Play.fixed[pid].erase("floor")
	return out


## Each house's floor height, and which end of its front the door goes (the uphill end).
func _floors() -> void:
	fronts_changed()                                          # (KA7)
	for h in plots.houses:
		h["floor_y"] = 0.0
		h["door_at"] = ""
		h["low_y"] = 0.0
	if not hill:
		return
	for h in plots.houses:
		h.merge(_floor_today(h), true)
		if h.has("pid") and Play.fixed.has(str(h.pid)):          # N9: an approved house keeps the floor it was given
			var own: Dictionary = Play.fixed[str(h.pid)]
			if _floors_were.has(str(h.pid)) and own.has("floor"):   # (but goes up or down with its piazza)
				own["floor"] = HouseFloor.follow(own.floor, _floors_were[str(h.pid)], h)
				_floors_were.erase(str(h.pid))
			own["floor"] = HouseFloor.settle(own.get("floor", {}), h, int(Play.homes.get(house_id(h), 0)) > 0)
			h.merge(own.floor.gives, true)
	for h in plots.houses:
		if h.has("cottage"):                                    # v1.217: its yard is level, at a height of its own
			h.floor_y = float(h.cot_y)
			h.door_at = ""
			h["front_rise"] = 0.0
		if h.kind == "annex" and h.has("owner"):
			h.floor_y = plots.houses[h.owner].floor_y           # an added piece shares its house's floor
			h.door_at = ""
		var low := 1e9
		for q in h.poly:
			low = minf(low, height(q.x, q.y))
		h.low_y = minf(low, height(h.c.x, h.c.y))


## The height of the ground at a spot.
func _ground_y(p: Vector2) -> float:
	return height(p.x, p.y)


## Has this picture had enough work already? Then what can as well be done in the next one waits for it: two long pieces that fell in one picture were a stop
## which neither of them was alone. (play.json spread.crowded_ms) `waited`: how often who asks has waited already; not for ever (crowded_most).
var _picture_from := 0
func crowded(waited := 0) -> bool:
	var S: Dictionary = Play.cfg.get("spread", {})
	return spread and _frames_up > 5 and not Pace.old and waited < int(S.get("crowded_most", 20)) and Time.get_ticks_usec() - _picture_from > int(float(S.get("crowded_ms", 25.0)) * 1000.0)


## A family arrives every so often while growth is on (growth.gd keeps the count).
func _process(delta: float) -> void:
	_picture_from = Time.get_ticks_usec()
	if _steps.is_empty() and gaps().round.due:                # FS1: a house came to stand, whose door or stairs lie where a building's ground is
		gaps().round.due = false
		_rest_drawing(Time.get_ticks_msec(), Time.get_ticks_msec())
	_frame_time(delta)
	_some_steps()
	if tool == "zone":                                        # plot drawing: widths and buttons follow the camera
		_zd_watch_camera()
	marks_held = Input.is_key_pressed(KEY_SHIFT) and not FaultReport.asking   # N6 (FR1: not while he types a capital)
	if _ready_marks != null and _ready_marks.visible != marks_wanted():
		_ready_marks.visible = marks_wanted()
	if _paint_dragging and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		paint_flush()                                         # F1: let go outside the window
	var _fz := Time.get_ticks_usec()                          # O4: what each picture asks for, by name in the freeze log
	_play_tick(delta, true)
	_fz = FreezeLog.part("the game's rules", _fz)
	var _fn := FreezeLog.now()
	boat_ways().look()                                     # E3
	FreezeLog.fine("boats' ways", _fn)
	_fz = FreezeLog.part("the boats' ways", _fz)
	_sea_clock(delta)                                      # T2
	_sail_boats()
	_fz = FreezeLog.part("fishing boats", _fz)
	_show_catch(delta)
	_fz = FreezeLog.part("the catch at the landings", _fz)
	_fn = FreezeLog.now()
	_sail_trade_ships()
	_fn = FreezeLog.fine("trade ships", _fn)
	_sail_route_boats()
	_fn = FreezeLog.fine("route boats", _fn)
	_sail_voyages()
	_fn = FreezeLog.fine("voyages at sea", _fn)
	_sail_outposts()
	_fn = FreezeLog.fine("outposts' boats", _fn)
	_draw_courses()
	FreezeLog.fine("courses", _fn)
	_fz = FreezeLog.part("trading boats", _fz)
	_build_sites(delta)
	harbour_sites().look()                                 # K-quay
	stairs().works.look()                                  # ST1
	_fz = FreezeLog.part("building sites", _fz)
	_draw_moored(delta)                                    # overnight 3
	_fz = FreezeLog.part("boats at their moorings", _fz)
	MapLayers.set_quiet(tool == "select")                  # v1.282: the clean view
	_apply_layers()                                        # overnight 5
	track_view.sync(delta)                                 # plan T3
	FreezeLog.part("marks on the map", _fz)
	if water_shown() and _hover_ok and game_ui and _hover.distance_to(_water_hover) > 1.0:   # W1: the hover line follows the mouse, a metre at a time
		_water_hover = _hover
		var wt := tool_hint()
		if game_ui.strip_hint.text != wt:
			game_ui.strip_hint.text = wt
		return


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


## v1.141: save to a slot ("auto", "1" to "3"); the note says how it went.
func save_game(slot: String) -> void:
	FreezeLog.cause("a save")
	LastActs.did("saved: " + slot)
	SaveGame.save(self, slot)
	note = SaveGame.last_note
	print(SaveGame.last_note)
	if game_ui:
		game_ui.toast(SaveGame.last_note)
		game_ui.update()


## v1.141: load a slot: the saved state goes back and the scene is rebuilt from it.
func load_game(slot: String) -> void:
	FreezeLog.cause("a load")
	LastActs.did("loaded: " + slot.get_file())
	FreezeLog.loaded()
	close_picker()
	if not SaveGame.load_into_statics(slot):
		note = SaveGame.last_note
		if game_ui:
			game_ui.update()
		return
	if reload.is_valid():
		reload.call_deferred()


## A new game: no lanes, nothing placed, nobody living anywhere.
## Menu, New game: everything the old town left goes. What that is stands in one list: scripts/new_game.gd (A3).
func new_game() -> void:
	LastActs.did("new game")
	NewGame.start(self)


## S2: is this spot on a levelled piazza?
func _on_pad(p: Vector2) -> bool:
	return is_finite(_pad_at(p))


## S2: the height of the levelled piazza this spot is on, or INF.
func _pad_at(p: Vector2) -> float:
	for s in services:
		if s.has("pad_y") and (s.at as Vector2).distance_squared_to(p) < 1600.0 and Towns.on_piazza(s.at, p):
			return float(s.pad_y)
	return INF


## Switch what is shown: houses / boxes (v1.57) / plots / uses.
func set_view(v: String) -> void:
	view = v
	show_houses = view == "houses"
	_view_labels()
	refresh()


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
		var A := _cot_ask(s)
		if A.is_empty():
			continue
		_cot_sig[str(s.at)] = A.sig
		var _f0 := FreezeLog.now()
		var ahead: Array = _cot_ahead.get(str(s.at), [])
		var L: Array = ahead[1] if not ahead.is_empty() and ahead[0] == A.key else Cottages.plan(s.at, A.room, A.pts, plots.half_w, height, A.keep, A.wet)
		FreezeLog.fine("  cottages: planned", _f0)
		for c in L:
			var h := Cottages.plot(c, (P.tints as Array).size(), (P.trims as Array).size(), (P.shutters as Array).size())
			h["cist"] = s.at
			Play.fixed[str(h.pid)] = h
			Play.approved.append(h.c)
			Play.approved_town.append(int(s.get("town", 0)))
			n += 1
	_cot_ahead = {}
	cottages_ms = Time.get_ticks_msec() - t0
	return n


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


# ---------------------------------------------------------------- mouse and keys

var _mouse_at := Vector2.ZERO              # where on the screen the pointer was last looked under
func _ground_under(pos: Vector2) -> bool:
	_mouse_at = pos
	_ray = [cam.project_ray_origin(pos), cam.project_ray_normal(pos)]   # R1: (steps stand over the ground)
	var g = cam.call("ground_under", pos)          # the camera knows the shape of the ground
	if g == null:
		_hover_ok = false
		return false
	var p: Vector3 = g
	if tool == "place" and place_kind in ["pier", "breakwall", "quay", "dockhouse"] and p.y < 0.0:   # H1: over the sea the pointer is on the water, not on the sea bed under it
		var ro: Vector3 = cam.project_ray_origin(pos)
		var rd: Vector3 = cam.project_ray_normal(pos)
		if rd.y < -0.01:
			p = ro + rd * (ro.y / -rd.y)
	_hover = Vector2(p.x, p.z)
	_hover_ok = (absf(p.x) < 380.0 and absf(p.z) < 380.0) or (land == "island" and Island.which(p.x, p.z) >= 0)   # Adam's bug: Palmaria and Giannutri lie beyond 380 m
	return _hover_ok


func _unhandled_input(e: InputEvent) -> void:
	if deliver_view != null and deliver_view.takes(e):         # O12: he is choosing where the goods go
		return
	if zone_input(e):                                         # plot drawing: the tool "zone" has its own mouse and keys
		return
	if e is InputEventMouseMotion:
		if e.button_mask == 0:
			_ground_under(e.position)
			if tool == "place" and _hover_ok:                     # issue 14: the ghost follows the mouse
				_update_ghost()
			_draw_preview()
		elif tool == "approve" and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and not e.alt_pressed:
			_paint_dragging = true                            # F1
			_ground_under(e.position)                         # dragging the brush over the plots
			_paint(e.shift_pressed)
			_draw_preview()
		elif tool == "paint" and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and not e.alt_pressed:
			_ground_under(e.position)                         # dragging the function brush over the houses (A4)
			paint_use()
			_draw_preview()
		elif tool == "suggest" and ask_from != null and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_ground_under(e.position)                         # P1: dragging along the side of a lane
			if _hover_ok:
				ask_drag_to(_hover)
		elif tool == "edit" and edit_drag >= 0 and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_ground_under(e.position)                         # plan G1: dragging a corner of the picked plot
			if _hover_ok:
				edit_drag_to(_hover)
	elif e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if e.pressed:
			_press = e.position
			_press_button = e.button_index
			_double = e.double_click
			if tool == "edit" and e.button_index == MOUSE_BUTTON_LEFT:   # plan G1: take hold of a corner
				edit_grab(e.position)
			if tool == "suggest" and e.button_index == MOUSE_BUTTON_LEFT:   # P1: a drag starts here
				_ground_under(e.position)
				ask_from = _hover if _hover_ok else null
				ask_preview = {}
		elif tool == "suggest" and e.button_index == MOUSE_BUTTON_LEFT and ask_from != null and e.position.distance_to(_press) >= 6.0:
			_ground_under(e.position)
			ask_drop(_hover if _hover_ok else ask_from)
		elif tool == "approve" and e.button_index == MOUSE_BUTTON_LEFT and _paint_dragging:
			paint_flush()                                     # F1: the end of an approve drag: the town is drawn once
		elif tool == "paint" and e.button_index == MOUSE_BUTTON_LEFT:
			_ground_under(e.position)                         # the end of a stroke (or a single click)
			paint_use()
			end_stroke()
		elif e.button_index == _press_button and e.position.distance_to(_press) < 6.0:
			_ground_under(e.position)
			_click_pos = e.position
			if e.button_index == MOUSE_BUTTON_RIGHT and (wall_finish() or quays().finish() or terraces().finish()):
				pass                                                # L4: a right-click finishes the breakwall
			elif e.button_index == MOUSE_BUTTON_RIGHT and (gaps().closes() or piazzetta_again() or pier_again()):
				pass                                                # B5: a right-click starts the piazzetta (H1: the pier) again
			elif e.button_index == MOUSE_BUTTON_RIGHT:
				finish_path()
			elif _double and tool == "draw":
				finish_path()
			else:
				_click()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ENTER, KEY_KP_ENTER:
				if not wall_finish() and not quays().finish() and not terraces().finish():      # L4, Q1, K7
					finish_path()
			KEY_BACKSPACE:
				if not wall_undo() and not quays().undo() and not terraces().undo():          # L4, Q1, K7
					undo_point()
			KEY_ESCAPE:
				if gaps().closes() or wall_again() or quays().again() or terraces().again() or piazzetta_again() or pier_again():   # B5, H1, L4: the first Esc starts the piazzetta, pier or breakwall again, the next leaves the tool
					return
				cancel_path()
				close_picker()
				if tool == "suggest" and (ask_from != null or not ask_preview.is_empty()):   # P1: Esc gives the drag up
					ask_from = null
					ask_preview = {}
					_draw_edit()
					return
				if tool == "edit" and (edit_drag >= 0 or PlotEdit.clear_pick()):   # plan G1: Esc clears the pick first
					edit_drag = -1
					edit_ghost = []
					_draw_edit()
					_status()
					if game_ui:
						game_ui.update()
					return
				if fertility_view != null and fertility_view.put_away():      # O13: the first Esc puts the layer away, the next the tool
					return
				if tool == "select" and deliver_view != null and deliver_view.leave():   # O12: one house's arrow: back to what was shown before
					return
				if tool == "select" and Track.stop():               # plan T3: Esc also stops showing a good on the map
					return
				if tool == "spring" and spring_pick != null:        # UI6: back to the card it was opened from
					spring_pick.back()
					return
				if tool != "select":                    # issue 2: Esc always comes back to the neutral tool
					set_tool("select")
			KEY_SPACE:
				# U1
				pause_or_go()
				get_viewport().set_input_as_handled()
			KEY_B:
				set_view("houses" if view == "boxes" else "boxes")
			KEY_R, KEY_T:
				if tool == "place" and (can_turn(place_kind) or _ghost.has("face")) and not (e.ctrl_pressed or e.meta_pressed):   # issue 14: turn the building to be placed
					place_turn = (place_turn + (1 if e.keycode == KEY_R else 3)) % 4
					_ghost = {}
					if _hover_ok:
						_update_ghost()
					_draw_preview()
			KEY_V:
				if quays().drawing() or wall_drawing():               # D3, BW1: the next stretch of the quay or the breakwall straight or curved
					quays().bend(not quays().curved)
			KEY_Z:
				if (e.ctrl_pressed or e.meta_pressed) and not terraces().take_back() and not stairs().take_back() and not gaps().take_back():   # K7: the last wall
					undo_point()
			KEY_S:
				if (e.ctrl_pressed or e.meta_pressed):   # v1.141: quick save to slot 1
					save_game(str(Play.cfg.get("quick_save_slot", "1")))
					get_viewport().set_input_as_handled()
			_:
				if game_ui and not (e.ctrl_pressed or e.meta_pressed or e.alt_pressed) and game_ui.tool_key(e.keycode):   # build-bar plan B1: a tool by its letter
					get_viewport().set_input_as_handled()


func _click() -> void:
	if tool == "use" or tool == "select":                    # issue 2: the neutral tool opens what is clicked, like Functions
		_click_use()
		return
	if not _hover_ok:
		return
	if tool == "approve":
		_paint(Input.is_key_pressed(KEY_SHIFT))
		return
	if tool == "edit":                                        # plan G1
		edit_click(_hover)
		return
	if tool == "logistics":                                   # R1
		if ramps().on:
			ramps().click()
		elif stairs().on:                                        # N5
			stairs().click()
		return
	if tool == "gaps":                                        # N14, N15
		gaps().click()
		return
	if tool == "terrace":                                     # K7: a wall along a height line: where it begins, and where it ends
		terraces().click()
		return
	if tool == "suggest":                                     # P1: a plain click asks for that whole side
		ask_click(_hover)
		return
	if tool == "place" and Towns.is_piazzetta(place_kind):     # B1: drawn with three clicks
		_piazzetta_click()
		return
	if tool == "place" and place_kind == "pier":               # H1: drawn with two clicks
		_pier_click()
		return
	if tool == "place" and place_kind == "breakwall":          # L4: drawn corner by corner
		_wall_click()
		return
	if tool == "place" and place_kind == "quay":               # Q1: drawn corner by corner along the water
		quays().click()
		return
	if tool == "place" and PressYard.as_use(place_kind) != "":   # O2
		press_click(house_under(_click_pos))
		return
	if tool == "place":
		var spot := place_spot(place_kind, _hover)              # issue 14: against the nearest lane, as the ghost showed
		if not second_question(place_kind, spot).is_empty():    # B4: a spring near a town: a new town, or a second well for it?
			_ask_second(spot)
			return
		if _over_sea(spot):                                    # UI6: boats bring what it needs: the dock card's New town page, with this spring
			return
		var again: bool = not _take_warn.is_empty() and str(_take_warn.kind) == place_kind and (_take_warn.at as Vector2).distance_to(_hover) <= float(Play.cfg.approve.take_again)
		note = place_service(place_kind, spot, again)         # a second click on the same spot agrees to give the plots up (F3)
		_ghost = {}
		if note == "":
			note = "Placed a %s." % Households.cfg.services[place_kind].name if PlaceRules.picked(place_kind) == 1 else str(PlaceRules.cfg.words.placed) % [Households.cfg.services[place_kind].name, PlaceRules.picked(place_kind)]
		_status()
		return
	if tool == "spring":                                       # UI6
		if spring_pick != null and _hover_ok:
			spring_pick.near(_hover)
		return
	if tool == "delete" and stairs().delete_click():           # N5
		return
	if tool == "delete" and gaps().delete_click():             # N14, N15
		return
	if tool == "delete" and ask_remove(_hover):
		return
	if tool == "draw":
		var sn := roads().to(_hover)                           # KA3: the same answer as the preview shows
		if sn.kind == "close":
			var rc := route_round(drawing, true)                   # R2
			if not (rc.bad as Array).is_empty():
				note = _route_why(rc)
				_draw_preview()
				_status()
				return
			plots.add_path(rc.pts, true, cart_mode)
			if soon():
				_laid = (rc.pts as Array) + [rc.pts[0]]
			drawing = []
			refresh_soon(true)
			if not _laid.is_empty():
				_draw_preview()
			return
		if sn.has("refuse"):
			note = str(sn.refuse)
			if game_ui:
				game_ui.toast(note)
			_draw_preview()
			_status()
			return
		if sn.has("words"):
			note = str(sn.words)
		if not drawing.is_empty() and (drawing[-1] as Vector2).distance_to(sn.point) < float(plots.cfg.lane.min_point_gap):
			return                                    # a second click on the same spot
		if cart_mode:                                           # carts plan D1: a stretch too steep for a cart is refused where it is clicked
			var cw := cart_refusal(drawing, sn.point)
			if cw != "":
				note = cw
				if game_ui:
					game_ui.toast(cw)
				_draw_preview()
				_status()
				return
		drawing = sn.pts
		# ending on an existing lane, or on the edge of a piazza or quay (KA3), finishes the path there (a junction)
		if drawing.size() >= 2 and sn.kind != "free":
			finish_path()
			return
		_draw_preview()
		_status()
	elif tool == "delete":
		var n := plots.nearest(_hover)
		if n.path >= 0 and n.dist < 3.0:
			FreezeLog.cause("a lane deleted")
			plan_near = isle_at(n.point)                          # F4
			plots.remove_path(n.path)
			refresh_soon(true)
		else:                                                  # K7: a terrace wall of his
			var tw := Terraces.wall_at(_hover)
			if not tw.is_empty():
				terraces().pull_down(tw)


## The function tool (v1.33; a picker since v1.57): a click on a house opens a small list of
## what it can be, with its present function marked. The rules (uses.gd) say what it can take.
func _click_use() -> void:
	if deliver_view != null:                                  # O12: a click elsewhere: every arrow again
		deliver_view.leave()
	if marks_held:                                            # N6: Shift and a click on a ready house: it moves up at once
		var rid := ready_at(_click_pos)
		if rid != "":
			var why := approve_upgrade(rid)
			note = why if why != "" else str(Upgrades.cfg.words.started if BuildingWorks.has(rid) else Upgrades.cfg.words.moved)
			if game_ui:
				game_ui.toast(note)
			_status()
			return
	if RealCarry.on and live_view != null:         # RC5: a carrier on the lane: its small card
		var cr: Dictionary = live_view.carrier_under(_click_pos, cam)
		if not cr.is_empty():
			picked = null
			note = ""
			open_carrier(int(cr.tid), str(cr.carrier))
			_status()
			return
	carrier_open = {}
	var mb = moored_under(_click_pos)                          # overnight 4: a boat of the town's at its dock: the dock's boat page
	if mb != null:
		var dk = _dock_of(int(mb.town))
		if dk != null:
			picked = null
			dock_tab = "boats"
			note = ""
			_fill_service_popup(dk)
			_status()
			return
	var h = house_under(_click_pos)
	if h == null:
		var near = service_under(_click_pos)                  # a click anywhere on a drawn building opens it (13 Dec 2026)
		if near == null and _hover_ok:
			for s in services:
				if (s.at as Vector2).distance_to(_hover) < 3.5 and (near == null or (s.at as Vector2).distance_to(_hover) < (near.at as Vector2).distance_to(_hover)):
					near = s
		if near != null:
			picked = null
			note = ""
			_fill_service_popup(near)
			_status()
			return
		if _hover_ok and land == "island" and not charted_at(_hover):   # overnight 4: the old chart of an island no boat has reached
			note = str(Founding.cfg().get("how", {}).get("uncharted", "Not charted: send a boat from a dock (Boats page)."))
			var dk2 = _dock_of(Towns.active)
			if dk2 != null:                                    # and the dock's Boats page, where the explorers are sent from
				dock_tab = "boats"
				_fill_service_popup(dk2)
			if game_ui:
				game_ui.toast(note)
			_status()
			return
		var tw := Terraces.wall_at(_hover) if _hover_ok else {}   # K7: a terrace wall of his, or its flat ground
		if not tw.is_empty():
			picked = null
			note = ""
			open_terrace(tw)
			_status()
			return
		note = "No house or building there."
		close_picker()
		_status()
		return
	picked = h.m
	note = ""
	show_town(int(h.get("town", 0)))                       # the top bar shows the town of the house clicked (F1)
	_fill_picker()
	_draw_preview()
	_status()


## What comes back when a thing is taken away. D3: a quay, pier or breakwall gives back part of what was paid for it (its button said
## "0 coin back").
func _back_words(s: Dictionary) -> String:
	var share := float(Coin.cfg.refund_share)
	var back := {"coin": int(floor(Coin.cost(s.kind) * share))}
	match str(s.kind):
		"quay" when HarbourSite.is_one(s): back = HarbourSite.back(s.site, share)   # W1
		"pier" when HarbourSite.is_one(s): back = HarbourSite.back(s.site, share)
		"breakwall" when HarbourSite.is_one(s): back = HarbourSite.back(s.site, share)
		"quay": back = Quay.back(s.get("paid", {}), share)
		"pier": back = Piers.back(s.get("paid", {}), share)
		"breakwall": back = Breakwall.back(s.get("paid", {}), share)
	if s.has("site"):                                        # O11 step 8: and all that was put by for it, is on its way or lies there
		var rest := CarryNow.given_up(str((s.site as Dictionary).get("key", "")))
		for g in rest:
			back[g] = int(back.get(g, 0)) + int(rest[g])
	var words := Piers.price(back)
	return words if words != "free" else "0 coin"


## The house the mouse is on: the first house the line of sight enters, walls and roof
## included, or failing that the house whose plot the ground point lies in.
## The placed building whose drawn shape the line of sight through `pos` meets first, or null.
## Each building's box is taken from its drawn meshes, grown by a little so thin pieces are easy to hit.
## Where boxes nest (stalls on a piazza), the smallest one hit is taken.
func service_under(pos: Vector2):
	if cam == null or services_node == null:
		return null
	var from := cam.project_ray_origin(pos)
	var dir := cam.project_ray_normal(pos)
	if dir.y < -0.01:                                         # H3: a click on a dockhouse's own floor is the dockhouse, not the pier it stands on
		var deck3: Vector3 = from + dir * ((from.y - float(harbour_cfg().deck_above_water)) / -dir.y)
		for sv in services:
			if str(sv.kind) == "dockhouse" and sv.has("dir") and not sv.has("site") and Plots._inside(dockhouse_rect(sv), Vector2(deck3.x, deck3.z)):
				return sv
	var best = null
	var bd := INF
	for root in services_node.get_children():
		if not (root is Node3D) or not root.has_meta("svc_at"):
			continue
		var box := _drawn_box(root)
		if Towns.is_well(str(root.get_meta("svc_kind", ""))) or Towns.is_second(str(root.get_meta("svc_kind", ""))):                     # a well: the well itself, not its whole piazza (the piazza's paving falls back to the ground test)
			box = AABB(root.global_position + Vector3(-2.5, -0.5, -2.5), Vector3(5.0, 5.0, 5.0))
		if box.size == Vector3.ZERO:
			continue
		var hit = box.grow(0.4).intersects_ray(from, dir)
		if hit == null:
			continue
		var d := box.get_volume() + from.distance_to(hit) * 0.001   # the smallest box hit wins: a stall on the piazza before the piazza's well
		if d < bd:
			var at: Vector2 = root.get_meta("svc_at")
			for sv in services:
				if (sv.at as Vector2).is_equal_approx(at):
					if _click_on_it(sv, from, dir):
						best = sv
						bd = d
					break
	return best


## D3, G5: a drawn quay or breakwall bends, so the box round it takes in much water and whatever stands beside it: is the click on the thing
## itself, on its top or on its side down to the sea? Anything else: yes, its box is enough.
func _click_on_it(s: Dictionary, from: Vector3, dir: Vector3) -> bool:
	if s.has("pools") and dir.y < -0.01:                      # O14: between two arms of the pools is not on them
		var on := from + dir * ((from.y - float(s.y)) / -dir.y)
		return SaltPans.covers(s, Vector2(on.x, on.z), 0.5)
	if not (str(s.kind) in ["quay", "breakwall"]) or not (s.has("poly") or s.has("pts")) or dir.y > -0.01:
		return true
	for y: float in [float(s.y_deck) if s.has("y_deck") else float(Breakwall.cfg.above_water), 0.0]:
		var hit := from + dir * ((from.y - y) / -dir.y)
		var p := Vector2(hit.x, hit.z)
		if s.has("poly"):
			if Quay.away(s.poly, p) < 0.4:
				return true
		elif Breakwall.dist(s.pts, p) < float(Breakwall.cfg.width) * 0.5 + 1.0 or not (s.get("land", []) as Array).is_empty() and Geometry2D.is_point_in_polygon(p, PackedVector2Array(s.land)):
			return true
	return false


## RC5: does a house stand between the camera and this point?
func house_between(to: Vector3) -> bool:
	if cam == null:
		return false
	var from := cam.global_position
	var far := from.distance_to(to) - 0.8
	var dir := (to - from).normalized()
	var t := 0.0
	while t < far:
		var p := from + dir * t
		var q := Vector2(p.x, p.z)
		for h in plots.houses:
			if (h.c as Vector2).distance_squared_to(q) <= 400.0 and p.y <= float(h.get("floor_y", 0.0)) + float(h.get("floors", 2)) * 3.0 + 1.0 \
					and p.y >= float(h.get("low_y", 0.0)) - 0.5 and Plots._inside(h.poly, q):
				return true
		t += 0.5
	return false


func house_under(pos: Vector2):
	if cam != null:
		var from := cam.project_ray_origin(pos)
		var dir := cam.project_ray_normal(pos)
		var t := 0.0
		while t < 600.0:
			var p := from + dir * t
			if p.y < -8.0:
				break
			var q := Vector2(p.x, p.z)
			for h in plots.houses:
				if (h.c as Vector2).distance_squared_to(q) > 400.0:
					continue
				var fy: float = h.get("floor_y", 0.0)
				if p.y <= fy + float(h.get("floors", 2)) * 3.0 + 1.0 and p.y >= float(h.get("low_y", 0.0)) - 0.5 and Plots._inside(h.poly, q):
					return plots.houses[h.owner] if h.kind == "annex" and h.has("owner") else h
			t += 0.4
	return null


## O2: the olive press: a house is chosen for it with the place tool (scripts/press_yard.gd).
var _presses: PressYard = null
func presses() -> PressYard:
	if _presses == null:
		_presses = PressYard.new(self)
	return _presses


func press_hover(h) -> void:
	if h == null:
		press_house = null
		note = ""
	else:
		var why := presses().why_not(h)
		press_house = [h, why]
		note = why if why != "" else str(PressYard.cfg.words.price) % Coin.price(place_kind)
	if game_ui:
		game_ui.update.call_deferred()


func press_click(h) -> void:
	var why := presses().make(h)
	press_house = null
	note = why if why != "" else str(PressYard.cfg.words.done) % int(Trades.cfg.trades.olive_grower.press.each)
	if game_ui:
		game_ui.toast(note)
	_draw_preview()
	_status()


## KA3: the road tool: where a road joins what stands, and its preview (scripts/road_tool.gd).
var _roads: RoadTool = null
func roads() -> RoadTool:
	if _roads == null:
		_roads = RoadTool.new(self)
	return _roads


func finish_path() -> void:
	if drawing.size() < 2:                                    # F1: nothing to finish: only the drawing is cleared
		drawing = []
		_draw_preview()
		_status()
		return
	if drawing.size() >= 2:
		FreezeLog.cause("a lane drawn (finished)")
		var r := route_round(drawing)                           # R2: round the houses and buildings in its way
		if not (r.bad as Array).is_empty():
			note = _route_why(r)
			_draw_preview()
			_status()
			return
		plots.add_path(r.pts, false, cart_mode)
		if soon():
			_laid = r.pts
		plan_near = isle_at((r.pts as Array)[0])               # F4: plan again only on the island the road is on
	drawing = []
	refresh_soon(true)
	if not _laid.is_empty():
		_draw_preview()


## R2 (v1.174): the lane as it will really run through the clicked points `pts`: round every approved or
## built plot and every placed building in its way (rules: lane_route.gd). {"pts", "bad", "round"}.
var _route_lanes := []
var _route_shapes := []
var _route_obs = null                       # what a lane may not cross, worked out when first asked for after a change

func route_round(pts: Array, closed := false) -> Dictionary:
	var _fr := Time.get_ticks_usec()
	var out := _cart_rule(_no_cliff(_no_ramp(_no_paving(_no_sea(_route_round(pts, closed), closed), closed), closed), closed), closed)
	FreezeLog.part("lane route", _fr)
	return out


## KA3: nor through the sea (what lies on a quay is no sea).
func _no_sea(r: Dictionary, closed: bool) -> Dictionary:
	if not hill or (r.pts as Array).size() < 2:
		return r
	var low := float(plots.cfg.lane.get("round", {}).get("min_height", 0.0))
	var run := []
	var line := Plots.smooth(r.pts, closed, 0.5)
	for i in line.size() + 1:
		if i < line.size() and height_raw(line[i].x, line[i].y) < low and not roads().on_quay(line[i]):
			run.append(line[i])
			continue
		if run.size() > float(Meets.cfg.sea_least) * 2.0:
			(r.bad as Array).append([run[0], run[-1]])
			r["sea"] = true
		run = []
	return r


## R2 (try 2): nor over a ramp down to open ground: where it would still run over one, that stretch is bad. (Its end at the ramp's foot is not.)
func _no_ramp(r: Dictionary, closed: bool) -> Dictionary:
	if (r.pts as Array).size() < 2:
		return r
	for g in ramps().on_ground():
		var S := Ramps.shape(g)
		var bad := Array(Plots.smooth(r.pts, closed, 0.5)).filter(func(q): return (q - (g.o as Vector2)).dot(g.e) < float(g.s2) - float(Ramps.cfg.open.lane_in) - 0.2 and Geometry2D.is_point_in_polygon(q, S))
		if not bad.is_empty():
			(r.bad as Array).append([bad[0], bad[-1]])
			r["ramp"] = true
	return r


## N2 (v1.210): a lane cannot be drawn over a cliff. Ground steeper than plots.json lane.round.max_grade
## (the same number that says where a lane cannot go round) for lane.cliff.least metres or more along the
## path is a bad stretch: shown red, the path not kept. So Gorgona's mountains cannot be crossed by a lane.
func is_cliff(q: Vector2) -> bool:
	var steep := float(plots.cfg.lane.get("round", {}).get("max_grade", 1.2))
	var gx := (height(q.x + 1.0, q.y) - height(q.x - 1.0, q.y)) * 0.5
	var gz := (height(q.x, q.y + 1.0) - height(q.x, q.y - 1.0)) * 0.5
	return Vector2(gx, gz).length() > steep


func _no_cliff(r: Dictionary, closed: bool) -> Dictionary:
	var C: Dictionary = plots.cfg.lane.get("cliff", {})
	if not hill or (r.pts as Array).size() < 2:
		return r
	var line := Plots.smooth(r.pts, closed, 0.5)
	var run_from := -1
	var run_len := 0.0
	for i in line.size() + 1:
		var bad: bool = i < line.size() and is_cliff(line[i])
		if bad:
			if run_from < 0:
				run_from = i
				run_len = 0.0
			elif i > 0:
				run_len += line[i].distance_to(line[i - 1])
		elif run_from >= 0:
			if run_len >= float(C.get("least", 4.0)):
				(r.bad as Array).append([line[run_from], line[i - 1]])
				r["cliff"] = true
			run_from = -1
	return r


## D1: with the Cart road tool, every stretch of the route that breaks a check is added to its "bad"
## stretches (shown red, the path not kept) and "cart" holds the words.
func _cart_rule(r: Dictionary, closed: bool) -> Dictionary:
	if not cart_mode or (r.pts as Array).size() < 2:
		return r
	var pts: Array = (r.pts as Array).duplicate()
	if closed:
		pts.append(pts[0])
	var c := CartRoads.check_line(pts)
	if not bool(c.ok):
		r = r.duplicate()
		r["bad"] = (r.bad as Array) + (c.bad as Array)
		if not r.has("paving") or not bool(r.paving):
			r["cart"] = CartRoads.words(c)
	return r


func _path_len(pts: Array) -> float:
	var d := 0.0
	for i in range(1, pts.size()):
		d += (pts[i - 1] as Vector2).distance_to(pts[i])
	return d


## D1: why a cart road cannot go on from the points drawn so far to `to` ("" = it can).
func cart_refusal(so_far: Array, to: Vector2) -> String:
	CartRoads.ready()
	if so_far.is_empty():
		var kind := CartRoads.klass(to)
		return str(CartRoads.cfg.words.sea) if kind == 0 else (str(CartRoads.cfg.words.start) if kind == 3 else "")
	var c := CartRoads.check(so_far[-1], to)
	return "" if bool(c.ok) else CartRoads.words(c)


## D1: pick the Cart road tool (true) or the plain lane tool (false).
func set_cart_mode(v: bool) -> void:
	cart_mode = v and CartRoads.on and land == "island"      # the rule reads the islands' own ground
	drawing = []
	_cart_shade_show()


## What to tell the player when a path cannot be finished.
func _route_why(r: Dictionary) -> String:
	if r.has("cart"):                                         # carts plan D1
		return str(r.cart)
	if bool(r.get("cliff", false)):                            # N2
		return str(plots.cfg.lane.get("cliff", {}).get("words", "A lane cannot climb a cliff (the red stretch)."))
	if bool(r.get("ramp", false)):                             # R2
		return str(RampTool.words().no_lane)
	if bool(r.get("quay", false)):
		return str(Meets.cfg.quay_words)
	if bool(r.get("sea", false)):
		return str(Meets.cfg.sea_words)
	if bool(r.get("paving", false)):
		return "A lane cannot cross the piazza (the red stretch): its paving is already open ground to walk and carry across. End the path at the piazza's edge."
	return "No room to take the lane round what stands there (the red stretch). Undo the last point (Ctrl+Z) or click another way."


func _route_round(pts: Array, closed := false) -> Dictionary:
	var R: Dictionary = plots.cfg.lane.get("round", {})
	if pts.size() < 2:
		return {"pts": pts.duplicate(), "bad": [], "round": 0}
	if _route_obs == null:
		var shapes := []
		for id in Play.fixed:
			shapes.append(Play.fixed[id].poly)
			for x in Play.fixed[id].get("annexes", []):
				shapes.append(x.poly)
		if zd_on():                                            # plot drawing D4 (Adam, 16 Dec): a new road bends round planned houses too
			for h in PlotDraw.all_houses():
				shapes.append(h.poly)
				for x in h.get("annexes", []):
					shapes.append(x.poly)
		for s in services:
			var kind := str(s.kind)
			var S: Dictionary = Households.cfg.services.get(kind, {})
			if Towns.has_piazza(kind) or Towns.is_stall(kind) or bool(S.get("shore", false)):
				continue                                            # a piazza and its stalls are R4's; a lane may run up to a dock
			shapes.append_array(service_shapes(s) if s.has("pools") else [service_shape(s)])
		shapes.append_array(terrace_works())                    # N17: a lane goes round a terrace that is still being built
		var lanes := []
		for ln in plots.lines:
			var thin := PackedVector2Array()
			for i in range(0, (ln.pts as PackedVector2Array).size(), 4):
				thin.append(ln.pts[i])
			if (ln.pts as PackedVector2Array).size() > 0 and thin[-1] != ln.pts[-1]:
				thin.append(ln.pts[-1])
			lanes.append(thin)
		_route_shapes = shapes.duplicate()
		var free := lanes.duplicate()
		var on_ground := ramps().on_ground()
		if not on_ground.is_empty():                               # (what of a lane lies under a ramp or close beside it opens no way there)
			free = []
			for L: PackedVector2Array in lanes:
				var bit := PackedVector2Array()
				for q in L:
					if on_ground.any(func(r): return (r.top as Vector2).distance_to(q) < 25.0 and Quay.away(Ramps.shape(r), q) < plots.half_w + float(R.get("gap", 0.6)) + 0.1):
						free.append(bit)
						bit = PackedVector2Array()
					else:
						bit.append(q)
				free.append(bit)
		shapes.append_array(stairs().ground())                     # N5: nor over his own steps
		for r in on_ground:                             # R2 (try 2): nor over a ramp; but up to its foot, also where that is near a wall
			shapes.append(Ramps.shape(r))
			var mid := (r.f as Vector2) * float(r.wide) * 0.5
			var gap := plots.half_w + float(R.get("gap", 0.6)) + 0.1
			var at := Ramps._line(r, float(r.s2) + gap - float(Ramps.cfg.open.lane_in) - 0.1) - mid        # (a round spot of open ground that just takes in its foot, and out from there to the side that is open)
			free.append(PackedVector2Array([at + (r.e as Vector2) * 0.5, at, at + mid + (r.f as Vector2) * (gap + 0.5)]))
		_route_obs = LaneRoute.obstacles(shapes, plots.half_w + float(R.get("gap", 0.6)), free, plots.half_w + float(R.get("gap", 0.6)) + 0.1)
		_route_lanes = lanes
	var ok_at := Callable()
	if hill:
		var low := float(R.get("min_height", 0.0))
		var steep := float(R.get("max_grade", 1.2))
		ok_at = func(q: Vector2) -> bool:
			if height(q.x, q.y) < low:
				return false
			var gx := (height(q.x + 1.0, q.y) - height(q.x - 1.0, q.y)) * 0.5
			var gz := (height(q.x, q.y + 1.0) - height(q.x, q.y - 1.0)) * 0.5
			return Vector2(gx, gz).length() <= steep
	var r := LaneRoute.route(pts + [pts[0]] if closed else pts, _route_obs, ok_at, _route_lanes, plots.half_w + float(R.get("gap", 0.6)) + 0.4)
	if int(r.round) > 0:                                       # the smooth curve must not clip a wall either
		r.pts = LaneRoute.relax(r.pts, _route_shapes, _route_lanes, plots.half_w, plots.half_w + float(R.get("gap", 0.6)))
	if closed and (r.pts as Array).size() > 2:
		(r.pts as Array).pop_back()
	return r


func undo_point() -> void:
	if not drawing.is_empty():
		drawing.pop_back()
		_draw_preview()
		_status()


func cancel_path() -> void:
	_close_second()                                         # B4: Esc also closes the question
	drawing = []
	pz_pts = []
	pier_pts = []
	_draw_preview()
	_status()


## E1: whatever is half drawn or half placed goes when a tool or a card of the Build menu is picked, the same one again too: a lane, a
## quay, a breakwall, a pier, a piazzetta, the question about a second well, the outline of the building to be placed, the stretch asked
## for with Suggest plots, the corner being pulled with Change plots, and the leave a first click asked to build on approved plots.
## A new tool that is drawn in steps adds itself here.
func drop_half_done() -> void:
	drawing = []
	quays().drop()                                            # Q1
	terraces().drop()                                         # K7
	gaps().closes()                                           # N14, N15
	wall_pts = []
	wall_bent = []
	wall_tint = []
	wall_why = ""
	pier_pts = []
	pier_keep = false
	pz_pts = []
	pz_keep = false
	ask_from = null
	ask_preview = {}
	edit_drag = -1
	edit_ghost = []
	edit_last_ok = []
	edit_ghost_why = ""
	_ghost = {}
	_take_warn = {}
	_close_second()                                           # B4


func set_tool(t: String) -> void:
	if tool == "edit" and t != "edit":                        # plan G1: the pick and the undo steps last while the tool is open
		PlotEdit.clear_pick()
		PlotEdit.undo = []
	if _paint_dragging or _paint_pending:                     # F1: the tool changed in the middle of an approve drag
		paint_flush()
	if tool == "zone" and t != "zone":                        # plot drawing: a shape half drawn is dropped (Undo brings it back)
		if not PlotDraw.drawing.is_empty():
			PlotDraw.snapshot()
			PlotDraw.drawing = []
		zd_drag = -1
		zd_hover = {}
		_zd_cursor(false)
	drop_half_done()                                          # E1
	if spring_pick != null:                                   # UI6: its bar and signs go with it
		spring_pick.queue_free()
		spring_pick = null
	LastActs.did("tool: %s" % ("place, " + place_kind if t == "place" else t))   # FR1
	tool = t
	press_house = null                                        # O2
	stairs().on = false                                       # N5
	gaps().last = []                                          # N14, N15
	if tool == "gaps":
		gaps().ground.know_doors()
	ramps().on = tool == "logistics"                          # R1: the one thing to do there is picked at once
	terraces().held(tool == "terrace")                        # K7: the height lines on the hill come and go with it
	if zd_fill_mi != null or t == "zone":
		_zd_draw_all()
	_draw_edit()
	_draw_water()
	draw_btn.text = " » Draw paths " if tool == "draw" else " Draw paths "
	delete_btn.text = " » Delete a path " if tool == "delete" else " Delete a path "
	use_btn.text = " » Choose a function " if tool == "use" else " Choose a function "
	if approve_btn:
		approve_btn.text = " » Approve plots (brush) " if tool == "approve" else " Approve plots (brush) "
	if tool != "use" and tool != "select":
		close_picker()
	_brush_set = 0
	_brush_skip = {}
	if place_btn:
		place_btn.text = (" » Place: %s " if tool == "place" else " Place: %s ") % place_text()
	note = ""
	_cart_shade_show()
	_draw_preview()
	_status()


func load_example(name: String) -> void:
	drawing = []
	if plots.load_example(name):
		refresh()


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
		for q in (service_shapes(s) if s.has("pools") else []):   # O14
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
	return PlotDraw.snap(_hover, zd_rings(), PlotDraw.reach(ppm), Callable(self, "_zd_in_lane"), PlotDraw.reach(ppm, true))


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
			zd_click(e.position)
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
## anywhere else adds a point.
func zd_click(sp: Vector2) -> void:
	PlotDraw.ready()
	var d := PlotDraw.drawing
	if d.size() >= int(PlotDraw.cfg.min_points) and _zd_screen(d[0].p).distance_to(sp) <= float(PlotDraw.cfg.close_px):
		zd_finish()
		return
	if not _hover_ok:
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
	_zd_draw_lines()


func _zd_drop() -> void:
	var zid := zd_drag_zone
	var moved := zd_drag_moved
	var which := zd_drag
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
	var d := PlotDraw.drawing
	if d.size() < int(PlotDraw.cfg.min_points):
		_zd_say(PlotDraw.say("need"))
		return
	var t0 := Time.get_ticks_msec()
	var _fn := FreezeLog.now()
	var rings := zd_rings()
	zd_ms["t_rings"] = Time.get_ticks_msec() - t0
	var shape := PlotDraw.outline(d, rings)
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
	if tool != "zone" or not zd_on():
		return {}
	var pts := PackedVector2Array()
	var what := ""
	if not PlotDraw.drawing.is_empty():
		if PlotDraw.drawing.size() < int(PlotDraw.cfg.min_points):   # A9: nothing to tick yet (a right-click takes a point back, Esc drops the shape)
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
	return "%d|%d|%d|%s|%d|%d" % [PlotDraw.version, PlotDraw.picked, PlotDraw.drawing.size(), str(PlotDraw.snap_on), PlotDraw.undo.size(), PlotDraw.redo.size()]


## Where a planned house's small buttons go on the screen ({} = hidden: not shown, or too small on the screen).
func zd_house_spot(pid: String) -> Dictionary:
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
		for pid in z.houses:
			var h: Dictionary = z.houses[pid]
			if bool(h.get("road", true)):
				continue
			if zd_reached(h):
				h["road"] = true
				changed = true
			elif zd_reached(h, true) and (h.poly as Array).size() == 4:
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
