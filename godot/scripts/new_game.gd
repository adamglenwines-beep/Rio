class_name NewGame
extends RefCounted
## A3 (v1.342): the ONE list of what a new game clears. "New game" in the Menu runs through it (start), and loading a save clears the same
## things first (forget), before it puts back what the save holds.
##
## A new feature that remembers something about the town adds itself HERE, in one of the three parts:
##   forget()   what the rules scripts remember: call the script's own reset()
##   FIELD      the town's own variables in plot_field.gd, by name: each goes back to what it is in a game just opened
##   strip()    what stands in the scene, or is kept elsewhere, and was made for the old town
## Not in the list: settings (the speed, the map layers, the Test tools' switches), loaded models and numbers, and things kept by what they
## look like, which are looked up again by themselves.
## The check is tests/qa/new_game.gd: it plays a town with every tool, starts a new game and names whatever was left behind.


## 1. What the rules scripts remember.
static func forget() -> void:
	GameStart.reset()                                         # START1: as this game was asked for, never as the last one (first: the first town's store hangs on it)
	Play.reset()                                              # families, homes, approved and stored plots (and the cottages' own list)
	Coin.reset()                                              # every town's book: its name, purse, stock, level and points
	Uses.choices = []                                         # the trades the player gave
	Upgrades.reset()
	SaveGame.settle()                                         # (tool stops: a save still being written is the old game's)
	SaveGame.mine = ""                                        # N32: the slot this game was last saved to
	Trades.reset()
	Records.reset()
	TownBook.reset()                                          # BOOK1
	TownWindow.reset()                                        # WINDOW1
	Routes.reset()
	Voyages.reset()
	LieOff.reset()                                            # LH1
	Lighthouse.reset()
	RoughSea.reset()                                          # ROUGH1: a number of its own: which days are rough
	Chart.reset(str(Island.sea.get("home", "")) if PlotField.land == "island" else "")   # X3: only the home island is charted
	UnknownSea.reset()                                        # FOG1: nothing of the sea has been seen yet
	preload("res://scripts/news.gd").reset()                   # AHOY1: the good news at the edge of the screen
	BuildingWorks.reset()                                     # U1: houses being made bigger
	LiveFish.reset()                                          # L2
	PlaceSound.forget()                                       # SOUND1: which bells have rung
	CarryNow.forget()                                         # O11 step 8: the waiting it last looked up
	Suggest.reset()                                           # P1: a new game has asked for no plots yet
	PlotDraw.reset()                                          # the drawn shapes, and the steps of Undo and Redo
	DoorSteps.reset()                                         # X1X2: the steps each house was given
	PlotEdit.reset()                                          # Change plots: ground cleared, plots joined or changed by hand
	SeaRocks.reset()                                          # K1: the rocks cleared for the old town's piers and quays
	WorksYard.reset()                                         # HARB1
	HarbourSite.reset()                                       # K-quay
	SeaLanes.reset()                                          # the boats' map of the water, with the old piers and breakwalls in it
	Trodden.reset()                                           # GROUND5: the pictures of where people walk on each piazza
	KeptWays.reset()                                          # LD1
	SailPace.forget()                                         # SAIL1: the legs worked out for the old town's boats
	ComesIn.reset()                                           # N35: the boats' ways into their berths
	NetShow.reset()                                           # H2: the rings where nets fell
	OpenGround.walled = {}
	WindowRooms.forget()                                      # V11: the lights in front of the old town's windows
	preload("res://scripts/gap_fills.gd").reset()              # N14, N15
	Gardens.reset()                                            # VEG1: who tends which garden
	preload("res://scripts/own_stairs.gd").reset()             # N5
	preload("res://scripts/decor.gd").reset()                  # DECO1
	preload("res://scripts/goal_box.gd").forget()              # GOAL1: how many planned homes the hammer reached
	Hints.reset()                                             # HELP1: every hint may come once more
	preload("res://scripts/step_works.gd").reset()             # ST1
	preload("res://scripts/stair_round.gd").forget()           # ST3
	Ramps.reset()                                             # R1: the steps made into ramps
	SaltPans.list = []                                        # O14
	Goats.list = []                                           # GOAT1
	Terraces.reset()                                          # K7: the walls the player built on the hill
	Plots.saved = []                                          # the lanes
	Levelling.stands = []                                     # N26
	StandView.kept = {}
	OnQuay.reset()                                            # KA9
	PlaceRules.reset()                                        # PL1: the level picked for the next one
	PlotField.saved_services = []                             # what was placed
	SaveGame.pending = {}
	SaveGame.spots = {}
	SaveGame.moved = {}
	SaveGame.last_note = ""


## 2. The town's own variables in plot_field.gd.
const FIELD := [
	# half done with a tool, and what the pointer was on
	"drawing", "_road_said", "cart_mode", "place_kind", "place_turn", "place_rest", "place_face", "_face_spot", "dry_dir", "dry_way", "dry_payer", "dry_footing", "dry_at", "dry_quay", "_quay_asked", "well_spot", "_ghost", "press_house", "_presses", "_mouse_at", "_hover", "_hover_ok",
	"_water_hover", "pz_pts", "pz_keep", "pier_pts", "pier_keep", "wall_pts", "wall_bent", "wall_why", "wall_tint", "edit_drag", "edit_ghost",
	"edit_ghost_why", "edit_last_ok", "ask_from", "ask_preview", "zd_hover", "zd_drag", "zd_drag_zone", "zd_drag_moved", "_zd_planning",
	"_zd_spot_shown", "_zd_spot_ms", "_zd_spot_at", "brush_use", "brush_add", "_brush_set", "_brush_skip", "_brush_why", "_paint_dragging", "_paint_pending", "_take_warn",
	"_grow_warn",
	# open cards and what was said
	"picked", "popup_at", "popup_half", "_card_for", "well_tab", "market_at", "carrier_open", "_carrier_said", "fleet_plan", "route_pick",
	"dock_tab", "dock_pick", "dock_box", "store_side", "dock_boat", "dock_one", "dock_isle", "order_pick", "note", "left_note", "ship_note", "reach_note",
	# the town
	"services", "last_fams", "fams_by", "fam_by_house", "house_town", "house_fn", "town_sum", "hh", "trade", "trade_by", "use_counts",
	"approval_by", "home_short", "upgrade_short", "upgrades_today", "level_log", "well_looks", "osteria_looks", "live_parking",
	"explore_metres", "blocked", "last_moved", "_arrivals", "_stock_fed", "_arrive_refresh", "_settler_stage", "_stage_new", "_stage_came", "_built",
	"_works_done", "_camps_said", "_night_trade", "_trade_ahead", "_turn", "_levels_were", "ahead_hits", "night_hits", "night_runs",
	# worked out from the old lanes, houses and piazzas, and kept until something changes
	"_planned", "_empty", "_usable", "_plan_key_was", "plan_near", "_walk", "_walk_seen", "_standing", "_standing_no", "_own_maps", "_cam_t", "_cam_town", "_shore", "_shore_at",
	"_shore_pads", "_joins", "_joins_for", "_joins_quick", "_joins_kept", "_runs", "_lanes_joins", "_outlines", "_outlines_key", "_meets", "_meets_key", "_roads", "edge_memo", "_stairs_kept", "_walk_flights", "_walk_docks", "_walk_rounds", "_walk_frame", "_walk_n", "_shut_for", "_shut_word", "_cot_sig",
	"_recut_memo", "_haul_spot_memo", "_way_cache", "_led_near", "_way_ends", "_way_unsure", "_land_effort", "_land_ways",
	"_cart_ways", "_carts_for", "_outpost_ab", "_route_lanes", "_route_shapes", "_route_obs", "_blocks", "_blocks_for", "_walls",
	"_walls_for", "_calm_cache", "_calm_sig", "_live_sig", "_looking", "_fish_berths_for", "_fish_berths_are", "_plans_for", "_plans_left", "_plan_ways", "_dawn_out", "_dawn_half", "_plan_waits", "_part_waits", "_plan_looks", "_ways_wanted", "_ways_on", "_efforts", "_efforts_for", "_hops_of", "_ways_busy", "_aside", "_calm_segs", "_calm_spots",
	"water_hh", "water_stopped", "water_gone", "water_marks", "water_marks_for", "water_by", "_watered_key", "_watered_eff", "_watered_by",
	"_marks_late", "_marks_on", "_marks_hang", "_behind", "lanes_behind", "_re", "_laid", "_cot_ahead", "pad_flights", "pad_walls", "_pad_cells", "_lane_cells", "_fronts", "_fronts_for", "_cut_fronts", "_cut_done", "_cutting", "_stood", "_fronts_memo", "_aprons", "_aprons_known", "_hang_kept", "_lane_looks", "_f2_uphill_keep", "_uphill_of", "_lane_mats_of", "_day_parts", "_day_told", "_day_note",
	# what the drawings were last made from: empty, so all of it is drawn afresh
	"_spots", "_spots_for", "_spots_frame", "_spots_no", "_spots_n", "_spots_lanes",   # (FPS2: the heights kept for the ways)
	"_f2_keys", "_f2_sig", "_f2_this", "_feet_sig", "_works_sig", "_courses_sig", "_boats_sig", "_moored_sig", "_angling",
	"_pier_sig", "_layers_v", "_ready_seen", "_ready_lack", "_ready_told", "_zd_rings_key", "_zd_rings_c", "_zd_obst_c",
	"_zd_cam_key", "_zd_fill_ver", "_zd_prev_key", "_zd_prev_pieces", "zd_ms",
]


## 3. What stands in the scene, or is kept elsewhere, and was made for the old town.
static func strip(f: PlotField) -> void:
	f.dry_stand = {}                                          # N26
	for boats in [f._voyage_boats, f._route_boats, f._outpost_boats, f._trade_ships]:
		for id in boats:
			if is_instance_valid(boats[id]):
				(boats[id] as Node).queue_free()
		boats.clear()
	if f.anglers != null:                                     # N1: the men with rods
		f.anglers.forget()
	for s in f.sites:                                         # houses going up
		(s.root as Node).queue_free()
	f.sites = []
	for n in ["works_node", "_ready_marks", "house_feet", "moored_node"]:   # scaffolding, words by a boat, marks, wall feet, moored boats
		if f.get(n) != null:
			(f.get(n) as Node).queue_free()
			f.set(n, null)
	if f.deliver_view != null:                                # O12: a choice half made, and one house's arrow
		f.deliver_view.forget()
	if f.helm != null:                                        # EXPLORE1
		f.helm.forget()
	if f.finds_view != null:
		f.finds_view.forget()
	if f.one_day != null:                                     # DAY1
		f.one_day.forget()
	if f.feast != null:                                       # FEAST1
		f.feast.forget()
	f.decor().forget()                                        # DECO1
	if f.place_help != null:                                  # PL1
		f.place_help.forget()
	f.own_plots().with_plot = {}                              # YARD1: (its corners went with the tool)
	f.own_plots().rules.forget()
	f.singles().away()                                        # PLOT1
	if f.who_pills != null:
		f.who_pills.put_away()
	if f.live_view != null:                                   # O4: the ways of the old town's carriers
		f.live_view.forget()
	if f._moorings != null and is_instance_valid(f._moorings.buoy_node):
		f._moorings.buoy_node.queue_free()
	f._moorings = null
	f._ways = null                                              # E3: the ways its boats kept to
	f._fishing = null                                           # H1: their hours at sea
	f.quays().drop()
	f.terraces().drop()                                       # TH1: a wall that is a plan, with its buttons
	f.marks.forget()                                          # V3: what each island was last drawn from
	f._zd_ys = {}                                             # PLOT1: the heights of the ground under drawn outlines (another land may lie under the next game)
	f._zd_ys_of = 0
	f._route_walls = []                                       # LEVELS: the terraces' walls that no road goes through
	f._route_walls_for = -1
	f._beside_kept.clear()                                    # Y3: what lay beside its lanes
	f.stone_floors_reset()                                    # the kept stonework of quays, breakwalls and ramps, and each piazza's own worn floor
	f._breakwalls = null
	if f.is_inside_tree():
		for wk in f.get_tree().root.find_children("Wakes", "Node3D", true, false):   # O11 step 9: the foam behind a boat that was under way: on pause it wears away no more
			(wk as Wakes).clear()
		for g in f.get_tree().root.find_children("Gulls", "Node3D", true, false):   # GULL1: they were behind the old town's boats
			(g as GullsView).clear()
		for g in f.get_tree().root.find_children("Goats", "Node3D", true, false):   # GOAT1
			(g as GoatsView).clear()
	f.walk_steps = false                                      # (whether the last one asked about stood on steps: whoever walked last)
	f.feet().forget()                                          # P1: the ways over the old piers
	f.stairs_gone()                                           # N5
	f._ramps = null                                           # R1
	f._ship_ways = {}                                         # FPS2: the trading ships' ways
	RampWinch.clear()                                         # P2
	f.door_steps.clear()                                       # X1, X2: the steps at the old doors, and what stood in their way
	f.door_steps.forget()
	f._salts = null                                           # O14
	f._terraces = null                                        # K7: a half-drawn wall, and what Ctrl+Z remembers
	f._quays = null                                           # (the Quay tool, with the ways and things along the old quays)
	f.plots.clear()                                           # the lanes, and all that was planned along them
	f.households = Households.new()                           # each family's level
	if f.trees != null:
		f.trees.new_town()                                     # T2: the date palms by the old piazzas and docks
	if f.game_ui != null:
		f.game_ui.new_town()                                   # open windows and the last message


## A game just opened: what FIELD's variables are before anything has happened.
static func remember(f: PlotField) -> void:
	for n in FIELD:
		f.at_start[n] = _copy(f.get(n))


## "New game": the old town goes, and the empty island is worked out and drawn.
static func start(f: PlotField) -> void:
	f._drop_steps()                                           # drawing of the old town that was still waiting
	f._marks_pace.drop()                                       # and the marks along its lanes
	f._dawn_pace.drop()                                        # DAYEND1: and a plan of the old town that is half made
	f._dawn_pace = f._dawn_pace.get_script().new()
	forget()
	strip(f)
	for n in FIELD:
		f.set(n, _copy(f.at_start[n]))
	if f.fertility_view != null:
		f.fertility_view.put_away()       # (O13)
	if f.well_view != null:                                    # COT2: the old town's ground goes
		f.well_view.queue_free()
		f.well_view = null
	f.set_tool("select")               # the tool a game opens with
	f.close_picker()
	f.refresh()


static func _copy(v):
	return v.duplicate(true) if v is Array or v is Dictionary else v
