class_name PlotField
extends "res://scripts/field/field_plots.gd"
## The town (at first, v1.18, a field for trying out paths): draws the lanes, yards and houses that scripts/plots.gd
## works out, and turns mouse clicks and buttons into calls on it. All the rules are in
## plots.gd and data/plots.json; this file only draws and listens.
##
## Mouse: a click (press and release without dragging) adds a point; the camera is turned with
## the middle button or Q/E (v1.21). Double-click, right-click or Enter finishes the path; Backspace takes back the last
## point; Esc gives up the path being drawn.

const RoadTool := preload("res://scripts/road_tool.gd")       # KA3

var at_start := {}                          # A3 (v1.342): variable -> what it is in a game just opened (NewGame.FIELD)


var _click_pos := Vector2.ZERO
var rebuild_hook: Callable                   # main.gd: rebuild the whole scene (L3: the terraces switch)
var _settler_stage := false
var _stage_came := false                     # V3: a rebuild in parts was for a family that came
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
	add_child(Ahead.new(self))                                 # tool stops: what a click will ask for, before the click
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
	helm = Helm.new(self)                                      # EXPLORE1: a boat steered by points on the water
	add_child(helm)
	finds_view = FindsView.new(self)                           # EXPLORE1: the small finds
	add_child(finds_view)
	who_pills = WhoPills.new(self)
	add_child(who_pills)
	place_help = PlaceHelp.new(self)                          # PL1: the level beside the building in hand, and the arrows to the others of its kind
	add_child(place_help)
	one_day = OneDayView.new(self)                            # DAY1: the camera goes with somebody who is clicked
	add_child(one_day)
	feast = FeastView.new(self)                                # FEAST1: one evening a year, lights on the water
	add_child(feast)
	add_child(RedFlags.new(self))                             # ROUGH1
	add_child(LighthouseView.new(self))                       # LH1: the lighthouses' light, and the lamps of the boats that wait outside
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
	TownBookFacts.begin_late(self)                            # BOOK1: a save from before the town's book: the book begins here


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
		var were: Array = plots.lines.duplicate()
		var ys := lane_ys
		_apart(_re_plan.bind(true))                             # at once, so that the lanes and what is known of them are never two different things
		if is_same(ys, lane_ys):                                # REV1: ... nor their heights
			lanes_moved_up(were)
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
	if await breathe.call():
		return
	var W := walk_facts()
	if await breathe.call():
		return
	await Households.lanes_ahead(W.lanes, W.piazzas, int(W.walk_key), breathe)     # SMOOTH1
	for c: Callable in [walk_map, meets]:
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
	Goats.know(services)                                       # GOAT1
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
		[_edges_ahead, "the uphill map", "the lanes' edges"],     # FPS2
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
		[func(): await gaps().view.ahead(), "lanes", "plots of buildings"],      # YARD1
		[func(): gaps().view.draw(), "lanes", "filled gaps"],            # N14, N15
		[func():
			if not _f2_skip("yards", _f2_key_yards()):
				await _draw_yards(), "yards"],
		[func():
			if hill and (_bases_sig != _bases_key() or base_kit.visible != show_houses):     # V3: a step of its own, so that it can wait too (H2)
				await _draw_bases(), "houses", "bases"],
		[func():
			var _fh := FreezeLog.now()
			_draw_plots()
			_fh = FreezeLog.fine("  slabs", _fh)
			var me := pace.begin("slabs")
			if not show_houses and pace.over() and await pace.gone("slabs", me):     # (tool stops: the boxes stand; the houses go in the next picture)
				return
			_fh = FreezeLog.now()
			await _sync_houses()
			FreezeLog.fine("  houses", _fh), "houses"],
		[fit_fronts, "the uphill map", "houses at a piazza"],            # KA7
		[func(): _draw_steps(), "houses", "door steps"],
		[func(): await _draw_house_feet(), "houses", "grass at the walls"],
		[func(): _draw_dressing(), "houses", "shop fronts"],
		[func(): await _life_step(), "town life", "yard things"],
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
		[func(): decor().after(), "buildings", "decorations"],            # DECO1: last: the walls they hang on stand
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


## FPS2: what lies along each lane's edges (Meets.edge_key): asked for by all that is drawn next, and then it was worked out for the whole town in one go. Here a few lanes in each picture;
## the record keeps what it has worked out.
func _edges_ahead() -> void:
	if not hill or old_town() or Pace.old:
		return
	var me := pace.begin("edges")
	var met: Meets = meets()
	for li in plots.lines.size():
		if pace.over() and await pace.gone("edges", me):
			return
		met.edge_key(met.number(li))


## The trodden ground, the plants, rocks and trees: each its own step (after_parts), or all in one (after_refresh).
func _ground_steps() -> void:
	if not after_refresh.is_valid() or _f2_skip("ground", _f2_key_ground()):
		return
	if after_parts.is_empty():
		after_refresh.call()
		return
	for i in range(after_parts.size() - 1, -1, -1):
		_steps.insert(1, [after_parts[i], "town life", "ground %d" % i])   # (behind this step itself, which is still first)


var _water_hover := Vector2(INF, INF)


## Which town a spot belongs to (F1): the town whose well is the least walking effort away
## along the lanes; if no lane joins the spot to any well, the nearest well in a straight line.
## `with_sites` counts towns still being founded (their plots wait for the founding).
func owner_town(at: Vector2, with_sites := false) -> int:
	walk_map()
	return town_on_map(at, with_sites)


## The same for a loop over many spots: call walk_map() once before it.
func town_on_map(at: Vector2, with_sites := false, hks = null) -> int:      # (hks: its ways on to the lanes, if they are known already)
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
	var a: Array = hks if hks != null else households.hooks(at, height(at.x, at.y) if hill else 0.0)   # R3: on to every lane network in reach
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


## Issue 12 (v1.142): after a replan, everything kept by plot id goes with its plot.
var last_moved := 0                         # how many plots the last replan moved (for the level test)


func _site_for(id: String):
	for s in sites:
		if s.id == id:
			return s
	return null


var map_icon_query := Callable()            # overnight 5: (screen spot) -> the name of the map icon there (main.gd)


## Has this picture had enough work already? Then what can as well be done in the next one waits for it: two long pieces that fell in one picture were a stop
## which neither of them was alone. (play.json spread.crowded_ms) `waited`: how often who asks has waited already; not for ever (crowded_most).
var _picture_from := 0


func crowded(waited := 0) -> bool:
	var S: Dictionary = Play.cfg.get("spread", {})
	return spread and _frames_up > 5 and not Pace.old and waited < int(S.get("crowded_most", 20)) and Time.get_ticks_usec() - _picture_from > int(float(S.get("crowded_ms", 25.0)) * 1000.0)


## SMOOTH1 (30 Dec 2026): after a load, and after a change to the lanes, three look for ways at once: the day's plan, the carriers, and the people of the streets. Each kept to its own 20 to 24 ms a picture,
## and together they held up picture after picture for ten seconds (0.14 to 0.2 s each on Adam's PC in a town of 271 families). Now they share one purse (play.json spread.purse_ms):
## who has ways to look for says so, and gets an even part of it, or all he asks for when he is alone. The same ways are found, a little later.
var _hungry := {}                          # who -> the last picture in which he had ways to look for


func hungry(who: String) -> void:
	_hungry[who] = Engine.get_process_frames()


## How many ms of this picture one of them may take, who would take `want`.
func purse(want: float) -> float:
	if not spread or Pace.old:
		return want
	var n := 0
	for who in _hungry:
		if Engine.get_process_frames() - int(_hungry[who]) <= 2:
			n += 1
	return minf(want, float(Play.cfg.get("spread", {}).get("purse_ms", 26.0)) / maxi(1, n))


## A family arrives every so often while growth is on (growth.gd keeps the count).
func _process(delta: float) -> void:
	_picture_from = Time.get_ticks_usec()
	var said := SaveGame.done()
	if said != "":
		_save_said(said)
	if _steps.is_empty() and gaps().round.due:                # FS1: a house came to stand, whose door or stairs lie where a building's ground is
		gaps().round.due = false
		_rest_drawing(Time.get_ticks_msec(), Time.get_ticks_msec())
	_frame_time(delta)
	_some_steps()
	if tool == "zone":                                        # plot drawing: widths and buttons follow the camera
		_zd_watch_camera()
		singles().tick()                                         # PLOT1
	elif _singles != null:
		_singles.away()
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
	stairs().seek()                                        # STAIRSHOW1
	_fz = FreezeLog.part("building sites", _fz)
	_draw_moored(delta)                                    # overnight 3
	_fz = FreezeLog.part("boats at their moorings", _fz)
	MapLayers.set_quiet(tool == "select")                  # v1.282: the clean view
	MapLayers.in_hand(tool, place_kind, brush_use)         # RINGS1: and what this tool needs to be seen
	_apply_layers()                                        # overnight 5
	track_view.sync(delta)                                 # plan T3
	FreezeLog.part("marks on the map", _fz)
	if water_shown() and _hover_ok and game_ui and _hover.distance_to(_water_hover) > 1.0:   # W1: the hover line follows the mouse, a metre at a time
		_water_hover = _hover
		var wt := tool_hint()
		if game_ui.strip_hint.text != wt:
			game_ui.strip_hint.text = wt
		return


## v1.141: save to a slot ("auto", "1" to "3"); the note says how it went.
func save_game(slot: String) -> void:
	FreezeLog.cause("a save")
	LastActs.did("saved: " + slot)
	if soon() and not slot.contains("/"):                     # (tool stops: written beside the game; what became of it is said when it is known)
		SaveGame.save_aside(self, slot, true)
		return
	SaveGame.save(self, slot)
	_save_said(SaveGame.last_note)


func _save_said(what: String) -> void:
	note = what
	print(what)
	if game_ui:
		game_ui.toast(what)
		game_ui.update()


## v1.141: load a slot: the saved state goes back and the scene is rebuilt from it.
func load_game(slot: String) -> void:
	FreezeLog.cause("a load")
	LastActs.did("loaded: " + slot.get_file())
	FreezeLog.loaded()
	close_picker()
	var home := SaveGame.home_of(slot)
	if home != "" and home != Lands.home:                    # CT1: that town stands on another land: the game opens again there, with this save
		Lands.go(get_tree(), home, slot)
		return
	if not SaveGame.load_into_statics(slot):
		note = SaveGame.last_note
		if game_ui:
			game_ui.update()
		return
	if reload.is_valid():
		LoadingScreen.due = true                               # LOAD1
		reload.call_deferred()


## A new game: no lanes, nothing placed, nobody living anywhere.
## Menu, New game: everything the old town left goes. What that is stands in one list: scripts/new_game.gd (A3).
func new_game() -> void:
	LastActs.did("new game")
	FreezeLog.cause("a new game")
	FreezeLog.loaded()
	NewGame.start(self)


## Switch what is shown: houses / boxes (v1.57) / plots / uses.
func set_view(v: String) -> void:
	view = v
	show_houses = view == "houses"
	_view_labels()
	if soon():                                                # (tool stops: the town itself does not hang on how it is shown: only its picture is made, a little at a time)
		show_again()
	else:
		refresh()


## Nothing in the town has changed, only how it is shown. Where something has, which was not worked out yet, that is done as after any click.
func show_again() -> void:
	if town_behind() or not _steps.is_empty() or _owed or plan_stale() or households == null:
		refresh_soon(plan_stale())
		return
	_replanned = false
	_rest_drawing(Time.get_ticks_msec(), Time.get_ticks_msec())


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
	_hover_ok = (absf(p.x) < 380.0 and absf(p.z) < 380.0) or (land == "island" and Island.which(p.x, p.z) >= 0 and not UnknownSea.hides(_hover))   # Adam's bug: Palmaria and Giannutri lie beyond 380 m
	return _hover_ok


# ---------------------------------------------------------------- mouse and keys


func _unhandled_input(e: InputEvent) -> void:
	if deliver_view != null and deliver_view.takes(e):         # O12: he is choosing where the goods go
		return
	if helm != null and helm.takes(e):                         # EXPLORE1: he is setting a boat's course
		get_viewport().set_input_as_handled()
		return
	if zone_input(e):                                         # plot drawing: the tool "zone" has its own mouse and keys
		return
	if e is InputEventMouseMotion:
		if e.button_mask == 0:
			_ground_under(e.position)
			if tool == "place" and _hover_ok:                     # issue 14: the ghost follows the mouse
				_update_ghost()
			elif tool == "select":
				one_day.points(e.position)                           # DAY1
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
	elif e is InputEventMouseButton and e.pressed and e.shift_pressed and _wheel_way(e.button_index) != 0 and hand_turns():
		turn_in_hand(_wheel_way(e.button_index))                 # DEMO-ROTATE: Shift + wheel turns what is in hand (the camera does not zoom then)
		get_viewport().set_input_as_handled()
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
			elif e.button_index == MOUSE_BUTTON_RIGHT and (own_plots().undo() or gaps().closes() or decor().closes() or piazzetta_again() or pier_again()):      # (YARD1: the last corner back)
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
				if not own_plots().undo() and not wall_undo() and not quays().undo() and not terraces().undo():          # YARD1, L4, Q1, K7
					undo_point()
			KEY_ESCAPE:
				if one_day.let_go():                                  # DAY1: the camera stays, they go their way
					return
				if own_plots().again() or gaps().closes() or decor().closes() or stairs().plan.closes() or wall_again() or quays().again() or terraces().again() or piazzetta_again() or pier_again():   # B5, H1, L4: the first Esc starts the piazzetta, pier or breakwall again, the next leaves the tool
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
			KEY_V:
				if quays().drawing() or wall_drawing():               # D3, BW1: the next stretch of the quay or the breakwall straight or curved
					quays().bend(not quays().curved)
			KEY_Z:
				if (e.ctrl_pressed or e.meta_pressed) and not own_plots().take_back() and not terraces().take_back() and not stairs().take_back() and not gaps().take_back() and not decor().take_back():   # K7: the last wall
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
	if tool == "decor":                                       # DECO1
		decor().click()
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
	if own_plots().on():                                       # YARD1: drawn with four clicks
		own_plots().click()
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
			note = "Placed a %s." % Households.cfg.services[place_kind].name if PlaceRules.picked(place_kind) == 1 and PlaceRules.looks(place_kind).is_empty() else str(PlaceRules.cfg.words.placed_look) % [Households.cfg.services[place_kind].name, PlaceRules.looks(place_kind)[PlaceRules.picked(place_kind) - 1].name] if not PlaceRules.looks(place_kind).is_empty() else str(PlaceRules.cfg.words.placed) % [Households.cfg.services[place_kind].name, PlaceRules.picked(place_kind)]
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
	if tool == "delete" and decor().delete_click():            # DECO1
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
			elif FlatFields.any():                                 # DEMO-TERR3: a flat field of his
				terraces().delete_field(_hover)


## The function tool (v1.33; a picker since v1.57): a click on a house opens a small list of
## what it can be, with its present function marked. The rules (uses.gd) say what it can take.
func _click_use() -> void:
	if deliver_view != null:                                  # O12: a click elsewhere: every arrow again
		deliver_view.leave()
	if marks_held:                                            # N6: Shift and a click on a ready house: it moves up at once
		var rid := ready_at(_click_pos)
		if rid != "":
			var why := approve_upgrade(rid)
			note = why if why != "" else Upgrades.said(rid)
			if game_ui:
				game_ui.toast(note)
			_status()
			return
	if tool == "select" and one_day.click(_click_pos):         # DAY1: somebody who walks: the camera goes with them
		close_picker()
		picked = null
		note = ""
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
	var out_ = helm.at_mouse(_click_pos) if helm != null else null      # EXPLORE1: one of the boats out exploring: he takes her in hand
	if out_ != null:
		picked = null
		helm.take_trip(out_)
		_status()
		return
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
		if near == null and _hover_ok:                         # GOAT1: anywhere in a goat pen
			near = Goats.at(_hover)
		var gd := Gardens.at(_hover) if near == null and _hover_ok else {}      # VEG1: a vegetable garden, his own filled gap or a cottage's
		if not gd.is_empty():
			picked = null
			note = ""
			open_garden(gd)
			_status()
			return
		var fd := Finds.at(_hover) if near == null else ""      # EXPLORE1: one of the small finds
		if fd != "":
			picked = null
			note = str(Finds.cfg.words[fd])
			close_picker()
			if game_ui:
				game_ui.toast(note)
			_status()
			return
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
		if cam.call("ground_under", _click_pos) != null and land == "island" and not charted_at(_hover):   # (FOG1: anywhere in the fog) overnight 4: the old chart of an island no boat has reached
			note = str(UnknownSea.cfg.quarters.note) if UnknownSea.on() else str(Founding.cfg().get("how", {}).get("uncharted", "Not charted: send a boat from a dock (Boats page)."))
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
	if Founding.is_site(s):                                  # START1: a new town's site gives back all that was brought, and nothing else
		for g in Founding.GOODS:
			back[g] = int(s.site.get(g, 0))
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


func route_round(pts: Array, closed := false) -> Dictionary:
	var _fr := Time.get_ticks_usec()
	var L: Dictionary = stairs().joins.led(pts) if not closed and not cart_mode else {"pts": pts, "first": [], "last": []}      # TERR1: an end near the foot or head of stairs goes to their first step
	var r := _route_round(L.pts, closed)
	if not (L.first as Array).is_empty() or not (L.last as Array).is_empty():
		var to: Array = r.pts
		if to.size() < 2 or (not (L.first as Array).is_empty() and (to[0] as Vector2).distance_to(L.pts[0]) > 0.6) or (not (L.last as Array).is_empty() and (to[-1] as Vector2).distance_to(L.pts[-1]) > 0.6):
			r = _route_round(pts, closed)                          # (something stands straight before them, as beside stairs that come back along themselves: from where the road can end, the last bit across)
			var over: Array = stairs().joins.across(r.pts, L)
			if not over.is_empty():
				r.pts = over
				r["led"] = true
		else:
			r.pts = (L.first as Array) + to + (L.last as Array)
			r["led"] = true
	var out := _cart_rule(_no_wall(_no_cliff(_no_ramp(_no_paving(_no_sea(r, closed), closed), closed), closed), closed), closed)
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
	if bool(r.get("wall", false)):                             # LEVELS
		return str(Terraces.cfg.levels.words)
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
	if _route_obs == null or _route_walls_for != Terraces.version:
		_route_walls_for = Terraces.version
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
			shapes.append_array(service_shapes(s) if s.has("pools") or s.has("own_plot") else [service_shape(s)])      # (YARD1: round the whole plot)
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
		_route_walls = Terraces.standing_lines() if land == "island" else []
		var keep := plots.half_w + float(R.get("gap", 0.6))
		if _route_walls.is_empty():
			_route_obs = LaneRoute.obstacles(shapes, keep, free, keep + 0.1)
		else:                                                      # LEVELS: nor through a terrace's wall; along it, on the flat or at its foot, it may run closer than along a house
			var grown := []
			for q in shapes:
				var one := PackedVector2Array(q)
				if one.size() > 2:
					if Geometry2D.is_polygon_clockwise(one):
						one.reverse()
					grown.append_array(Geometry2D.offset_polygon(one, keep, Geometry2D.JOIN_MITER).filter(func(o): return not Geometry2D.is_polygon_clockwise(o)))
			var cores := []
			for L: PackedVector2Array in _route_walls:
				grown.append_array(_round_wall(L, plots.half_w + float(Terraces.cfg.levels.road)))
				cores.append_array(_round_wall(L, 0.5))
			_route_obs = LaneRoute.obstacles(grown, 0.0, free, keep + 0.1) + cores      # (the walls themselves once more: a road that runs along one opens no way through it)
		_route_lanes = lanes
	if not _route_walls.is_empty() and not closed:
		pts = _off_walls(pts)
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


var _route_walls := []                     # LEVELS: the terraces' walls that no road goes through (Terraces.standing_lines)
var _route_walls_for := -1


static func _round_wall(L: PackedVector2Array, by: float) -> Array:
	var thin := PackedVector2Array([L[0]])                     # (its line has a point every half a metre or less)
	for i in range(1, L.size()):
		if L[i].distance_to(thin[-1]) > 1.5 or i == L.size() - 1:
			thin.append(L[i])
	return Geometry2D.offset_polyline(thin, by, Geometry2D.JOIN_MITER, Geometry2D.END_BUTT).filter(func(o): return not Geometry2D.is_polygon_clockwise(o))


## LEVELS: a road that begins or ends right at a terrace's wall begins on the flat or at the foot, whichever side it goes on to.
func _off_walls(pts: Array) -> Array:
	var out := pts.duplicate()
	var by := plots.half_w + float(Terraces.cfg.levels.road) + 0.05
	for e in [[0, 1], [pts.size() - 1, pts.size() - 2]]:
		var p: Vector2 = pts[e[0]]
		var to: Vector2 = pts[e[1]]
		for L: PackedVector2Array in _route_walls:
			var bd := by
			var at := -1
			for i in L.size() - 1:
				var d := Geometry2D.get_closest_point_to_segment(p, L[i], L[i + 1]).distance_to(p)
				if d < bd:
					bd = d
					at = i
			if at < 0:
				continue
			var c := Geometry2D.get_closest_point_to_segment(p, L[at], L[at + 1])
			var n := (L[at + 1] - L[at]).normalized().orthogonal()
			out[e[0]] = c + n * by * (1.0 if (to - c).dot(n) >= 0.0 else -1.0)
			break
	return out


## LEVELS: where a road would still go through a terrace's wall, that stretch is bad.
func _no_wall(r: Dictionary, closed: bool) -> Dictionary:
	if not hill or not Terraces.some or land != "island" or (r.pts as Array).size() < 2:
		return r
	var line := Plots.smooth(r.pts, closed, 0.5)
	for i in line.size() - 1:
		if Terraces.wall_between(line[i], line[i + 1]):
			(r.bad as Array).append([line[maxi(0, i - 3)], line[mini(line.size() - 1, i + 4)]])
			r["wall"] = true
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
	own_plots().drop()                                        # YARD1
	stairs().plan.close()                                     # ST2: (one plan at a time: a terrace's and that of his stairs are never open together)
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


## Is there something in hand that Shift + wheel turns: a building, a house or a plot being drawn, a decoration, stairs? The camera does not zoom on
## Shift + wheel then (orbit_camera.gd). DEMO-ROTATE (2 Jan 2027): R is the camera's again, always.
func hand_turns() -> bool:
	return decor().turns() or own_plots().on() or singles().turns() or _placing_turns() or (tool == "logistics" and stairs().on)


## DEMO-ROTATE: +1 for the wheel turned up (or to the left), -1 down (or to the right), 0 for any other button.
static func _wheel_way(b: int) -> int:
	return 1 if b in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT] else -1 if b in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT] else 0


## DEMO-ROTATE: one notch of Shift + wheel (`by` = +1 or -1) turns what is in hand. A building turns by Play.cfg.place.turn_step_deg degrees, to any
## angle; a decoration, stairs, a house's front or a plot's front go on to the next of their own ways. true = something was turned.
func turn_in_hand(by: int) -> bool:
	if decor().turned(by):                                    # DECO1
		return true
	if tool == "logistics" and stairs().on:                   # STAIRSHOW1
		stairs().plan.turn(by)
		return true
	if singles().turns():                                     # PLOT1: another front
		return singles().turn_by(by)
	if own_plots().on():                                      # YARD1: another side in front
		own_plots().turn_by(1 if by > 0 else 3)
		return true
	if not _placing_turns():
		return false
	var t := PlaceRules.turned(place_turn, place_rest, by, float(Play.cfg.get("place", {}).get("turn_step_deg", 15.0)))
	place_turn = int(t[0])
	place_rest = float(t[1])
	_ghost = {}
	if _hover_ok:
		_update_ghost()
	_draw_preview()
	return true


func _placing_turns() -> bool:
	return tool == "place" and (can_turn(place_kind) or _ghost.has("face"))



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
	own_plots().last = []                                     # YARD1
	decor().picked(t)                                         # DECO1
	if tool == "gaps":
		gaps().ground.know_doors()
	ramps().on = tool == "logistics"                          # R1: the one thing to do there is picked at once
	terraces().held(tool == "terrace")                        # K7: the height lines on the hill come and go with it
	if zd_fill_mi != null or t == "zone":
		_zd_draw_all()
	_draw_edit()
	_draw_water()
	if well_view == null and well_shown() != "" and game_ui:   # COT2
		well_view = WellGroundView.new()
		well_view.setup(self)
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
